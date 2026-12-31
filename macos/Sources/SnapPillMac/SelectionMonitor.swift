import AppKit
import ApplicationServices
import SnapPillCore

struct SelectionCapturedEvent {
    let text: String
    let screenPoint: NSPoint
    let sourceApp: NSRunningApplication?
}

final class SelectionMonitor {
    private let configProvider: () -> AppConfig
    private let isOverlayWindow: (NSWindow?) -> Bool

    private var globalMouseDownMonitor: Any?
    private var globalMouseUpMonitor: Any?
    private var globalDismissMonitor: Any?
    private var localMouseDownMonitor: Any?
    private var localMouseUpMonitor: Any?

    private var mouseDownPoint: NSPoint = .zero
    private var mouseDownTime: TimeInterval = 0
    private var isMouseDown = false
    private var pendingWorkItem: DispatchWorkItem?

    var onSelectionCaptured: ((SelectionCapturedEvent) -> Void)?
    var onDismissRequested: (() -> Void)?

    init(configProvider: @escaping () -> AppConfig, isOverlayWindow: @escaping (NSWindow?) -> Bool) {
        self.configProvider = configProvider
        self.isOverlayWindow = isOverlayWindow
    }

    static func ensureAccessibilityPermission(prompt: Bool) -> Bool {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        let options = [key: prompt] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    func start() {
        stop()

        globalMouseDownMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown]) { [weak self] _ in
            self?.handleMouseDown(location: NSEvent.mouseLocation, localWindow: nil)
        }
        globalMouseUpMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseUp]) { [weak self] event in
            self?.handleMouseUp(location: NSEvent.mouseLocation, clickCount: event.clickCount, localWindow: nil)
        }
        globalDismissMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.rightMouseDown, .scrollWheel]) { [weak self] _ in
            self?.pendingWorkItem?.cancel()
            self?.onDismissRequested?()
        }

        localMouseDownMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown]) { [weak self] event in
            if let self, !self.isOverlayWindow(event.window) {
                self.handleMouseDown(location: NSEvent.mouseLocation, localWindow: event.window)
            }
            return event
        }
        localMouseUpMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseUp]) { [weak self] event in
            if let self, !self.isOverlayWindow(event.window) {
                self.handleMouseUp(location: NSEvent.mouseLocation, clickCount: event.clickCount, localWindow: event.window)
            }
            return event
        }
    }

    func stop() {
        pendingWorkItem?.cancel()
        if let m = globalMouseDownMonitor { NSEvent.removeMonitor(m); globalMouseDownMonitor = nil }
        if let m = globalMouseUpMonitor { NSEvent.removeMonitor(m); globalMouseUpMonitor = nil }
        if let m = globalDismissMonitor { NSEvent.removeMonitor(m); globalDismissMonitor = nil }
        if let m = localMouseDownMonitor { NSEvent.removeMonitor(m); localMouseDownMonitor = nil }
        if let m = localMouseUpMonitor { NSEvent.removeMonitor(m); localMouseUpMonitor = nil }
    }

    private func handleMouseDown(location: NSPoint, localWindow: NSWindow?) {
        if isOverlayWindow(localWindow) { return }
        pendingWorkItem?.cancel()
        onDismissRequested?()

        isMouseDown = true
        mouseDownPoint = location
        mouseDownTime = Date().timeIntervalSinceReferenceDate
    }

    private func handleMouseUp(location: NSPoint, clickCount: Int, localWindow: NSWindow?) {
        guard isMouseDown else { return }
        isMouseDown = false

        let cfg = configProvider()
        guard cfg.enabled else { return }
        if isOverlayWindow(localWindow) { return }

        let dx = location.x - mouseDownPoint.x
        let dy = location.y - mouseDownPoint.y
        let dist = hypot(dx, dy)
        let duration = Date().timeIntervalSinceReferenceDate - mouseDownTime

        let isDrag = dist >= 12 && duration >= 0.04 && duration <= 12.0
        let isMultiClick = (clickCount == 2 || clickCount == 3) && dist < 12

        guard isDrag || isMultiClick else { return }

        let frontApp = NSWorkspace.shared.frontmostApplication
        if let bundleId = frontApp?.bundleIdentifier,
           cfg.excludedBundleIds.contains(where: { $0.caseInsensitiveCompare(bundleId) == .orderedSame }) {
            return
        }

        let anchor = isDrag
            ? NSPoint(x: (mouseDownPoint.x + location.x) / 2.0, y: max(mouseDownPoint.y, location.y))
            : location

        scheduleCapture(anchor: anchor, sourceApp: frontApp, config: cfg)
    }

    private func scheduleCapture(anchor: NSPoint, sourceApp: NSRunningApplication?, config: AppConfig) {
        pendingWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            var selected = Self.tryGetSelectionViaAccessibility()
            if selected == nil || selected!.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                selected = Self.captureSelectionViaCopy(preserveClipboard: config.preserveClipboard)
            }
            guard let raw = selected else { return }
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard trimmed.count >= config.minSelectionChars && trimmed.count <= config.maxSelectionChars else { return }

            DispatchQueue.main.async {
                self.onSelectionCaptured?(SelectionCapturedEvent(text: trimmed, screenPoint: anchor, sourceApp: sourceApp))
            }
        }
        pendingWorkItem = work
        DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + 0.08, execute: work)
    }

    private static func tryGetSelectionViaAccessibility() -> String? {
        guard AXIsProcessTrusted() else { return nil }
        let systemWide = AXUIElementCreateSystemWide()
        var focusedObj: CFTypeRef?
        guard AXUIElementCopyAttributeValue(systemWide, kAXFocusedUIElementAttribute as CFString, &focusedObj) == .success,
              let focused = focusedObj else {
            return nil
        }

        var selectedObj: CFTypeRef?
        let element = focused as! AXUIElement
        if AXUIElementCopyAttributeValue(element, kAXSelectedTextAttribute as CFString, &selectedObj) == .success,
           let text = selectedObj as? String,
           !text.isEmpty {
            return text
        }
        return nil
    }

    private static func captureSelectionViaCopy(preserveClipboard: Bool) -> String? {
        guard AXIsProcessTrusted() else { return nil }
        let pb = NSPasteboard.general
        let previousText = preserveClipboard ? pb.string(forType: .string) : nil
        let beforeCount = pb.changeCount

        sendCommandKey(virtualKey: 0x08) // Cmd+C

        var changed = false
        for _ in 0..<12 {
            Thread.sleep(forTimeInterval: 0.015)
            if pb.changeCount != beforeCount {
                changed = true
                break
            }
        }
        guard changed else { return nil }

        let captured = pb.string(forType: .string)
        if preserveClipboard, let prev = previousText, prev != captured {
            Thread.sleep(forTimeInterval: 0.03)
            pb.clearContents()
            pb.setString(prev, forType: .string)
        }
        return captured
    }

    static func replaceSelection(targetApp: NSRunningApplication?, replacement: String) {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(replacement, forType: .string)
        targetApp?.activate(options: [])
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.07) {
            sendCommandKey(virtualKey: 0x09) // Cmd+V
        }
    }

    private static func sendCommandKey(virtualKey: CGKeyCode) {
        let src = CGEventSource(stateID: .combinedSessionState)
        if let down = CGEvent(keyboardEventSource: src, virtualKey: virtualKey, keyDown: true),
           let up = CGEvent(keyboardEventSource: src, virtualKey: virtualKey, keyDown: false) {
            down.flags = .maskCommand
            up.flags = .maskCommand
            down.post(tap: .cghidEventTap)
            up.post(tap: .cghidEventTap)
        }
    }
}
