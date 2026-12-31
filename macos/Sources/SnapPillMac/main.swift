import AppKit
import SnapPillCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var config = AppConfig()
    private var statusItem: NSStatusItem?
    private var toggleMenuItem: NSMenuItem?
    private var demoMenuItem: NSMenuItem?
    private var settingsMenuItem: NSMenuItem?
    private var accessMenuItem: NSMenuItem?
    private var quitMenuItem: NSMenuItem?
    private var monitor: SelectionMonitor?
    private var pillPanel: PillPanel?
    private var resultPanel: ResultPanel?
    private var settingsController: SettingsWindowController?
    private var demoController: DemoWindowController?
    private var lastSourceApp: NSRunningApplication?
    private var activeTask: Task<Void, Never>?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let isFirstRun = !FileManager.default.fileExists(atPath: ConfigManager.defaultConfigURL.path)
        config = ConfigManager.load()
        L.current = config.language

        pillPanel = PillPanel()
        pillPanel?.onCommand = { [weak self] kind, analysis in
            self?.handlePillCommand(kind, analysis: analysis)
        }

        resultPanel = ResultPanel()
        resultPanel?.onOpenSettings = { [weak self] in
            self?.openSettings()
        }

        monitor = SelectionMonitor(
            configProvider: { [weak self] in self?.config ?? AppConfig() },
            isOverlayWindow: { [weak self] win in
                guard let win else { return false }
                return win == self?.pillPanel || win == self?.resultPanel
            }
        )
        monitor?.onSelectionCaptured = { [weak self] event in
            guard let self, self.config.enabled else { return }
            self.lastSourceApp = event.sourceApp
            let analysis = SmartTextAnalyzer.analyze(event.text)
            self.resultPanel?.hidePopup()
            self.pillPanel?.showForSelection(analysis, at: event.screenPoint, theme: self.config.theme)
        }
        monitor?.onDismissRequested = { [weak self] in
            self?.pillPanel?.hidePill()
            self?.resultPanel?.hidePopup()
        }

        setupMenuBar()
        _ = SelectionMonitor.ensureAccessibilityPermission(prompt: true)
        monitor?.start()

        if isFirstRun || CommandLine.arguments.contains("--demo") {
            ConfigManager.save(config)
            openDemo()
        }
    }

    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        updateStatusIcon()

        let menu = NSMenu()
        let toggle = NSMenuItem(title: toggleTitle(), action: #selector(toggleEnabled), keyEquivalent: "p")
        toggle.target = self
        toggleMenuItem = toggle
        menu.addItem(toggle)

        let demoItem = NSMenuItem(title: L.t("Mở khung thử nhanh", "Open Demo / Test"), action: #selector(openDemo), keyEquivalent: "")
        demoItem.target = self
        demoMenuItem = demoItem
        menu.addItem(demoItem)

        let settingsItem = NSMenuItem(title: L.t("Cài đặt...", "Settings..."), action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        settingsMenuItem = settingsItem
        menu.addItem(settingsItem)

        let accessItem = NSMenuItem(title: L.t("Kiểm tra quyền Accessibility", "Check Accessibility Permission"), action: #selector(checkAccessibility), keyEquivalent: "")
        accessItem.target = self
        accessMenuItem = accessItem
        menu.addItem(accessItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: L.t("Thoát SnapPill", "Quit SnapPill"), action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        quitMenuItem = quitItem
        menu.addItem(quitItem)

        statusItem?.menu = menu
    }

    private func toggleTitle() -> String {
        config.enabled ? L.t("Đang bật SnapPill", "SnapPill Enabled") : L.t("Đang tạm tắt SnapPill", "SnapPill Paused")
    }

    private func updateStatusIcon() {
        let symbol = config.enabled ? "capsule.fill" : "capsule"
        statusItem?.button?.image = NSImage(systemSymbolName: symbol, accessibilityDescription: "SnapPill")
        toggleMenuItem?.title = toggleTitle()
        demoMenuItem?.title = L.t("Mở khung thử nhanh", "Open Demo / Test")
        settingsMenuItem?.title = L.t("Cài đặt...", "Settings...")
        accessMenuItem?.title = L.t("Kiểm tra quyền Accessibility", "Check Accessibility Permission")
        quitMenuItem?.title = L.t("Thoát SnapPill", "Quit SnapPill")
    }

    private func handlePillCommand(_ kind: PillCommandKind, analysis: SmartAnalysisResult) {
        let anchor = pillPanel?.frame.origin ?? NSEvent.mouseLocation
        pillPanel?.hidePill()

        switch kind {
        case .copyChip:
            if let chip = analysis.instantChip {
                copyToPasteboard(chip.copyValue)
            }
        case .copyClean:
            copyToPasteboard(analysis.cleanText)
        case .openUrl:
            if let urlStr = analysis.normalizedUrl, let url = URL(string: urlStr) {
                NSWorkspace.shared.open(url)
            }
        case .searchWeb:
            if let q = analysis.cleanText.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
               let url = URL(string: "https://www.google.com/search?q=\(q)") {
                NSWorkspace.shared.open(url)
            }
        case .qrCode:
            let content = String((analysis.normalizedUrl ?? analysis.cleanText).prefix(1000))
            resultPanel?.showQrResult(title: L.qrCode, content: content, anchorOrigin: anchor, theme: config.theme)
        case .translateFree:
            let targetPref = config.targetTranslateLanguage
            runAsyncResult(title: L.translate, initialBadge: "FREE", anchor: anchor, canReplace: true) {
                let res = try await FreeTranslator.translateAuto(text: analysis.cleanText, looksVietnamese: analysis.isVietnamese, targetPreference: targetPref)
                return (res.translatedText, res.directionLabel)
            }
        case .aiSummarize:
            runAi(title: L.aiSummarize, action: .summarize, analysis: analysis, anchor: anchor, canReplace: false)
        case .aiFixGrammar:
            runAi(title: L.aiFixGrammar, action: .fixGrammar, analysis: analysis, anchor: anchor, canReplace: true)
        case .aiExplain:
            runAi(title: L.aiExplain, action: .explain, analysis: analysis, anchor: anchor, canReplace: false)
        }
    }

    private func runAi(title: String, action: AiActionType, analysis: SmartAnalysisResult, anchor: NSPoint, canReplace: Bool) {
        guard config.hasConfiguredAi else {
            resultPanel?.showLoading(title: L.aiNotConfiguredTitle, badge: "BYOK", anchorOrigin: anchor, sourceApp: lastSourceApp, theme: config.theme)
            resultPanel?.showTextResult(title: L.aiNotConfiguredTitle, badge: "BYOK / Ollama", text: L.aiNotConfiguredHint, canReplace: false, showSettings: true, hideCopy: true)
            return
        }
        let badge = config.aiProvider == .ollama ? "Ollama" : config.aiModel
        let cfg = config
        runAsyncResult(title: title, initialBadge: badge, anchor: anchor, canReplace: canReplace) {
            let res = try await AiClient.runAction(config: cfg, action: action, text: analysis.cleanText, isVietnamese: analysis.isVietnamese)
            return (res, badge)
        }
    }

    private func runAsyncResult(title: String, initialBadge: String, anchor: NSPoint, canReplace: Bool, work: @escaping () async throws -> (String, String)) {
        activeTask?.cancel()
        resultPanel?.showLoading(title: title, badge: initialBadge, anchorOrigin: anchor, sourceApp: lastSourceApp, theme: config.theme)

        activeTask = Task {
            do {
                let (text, badge) = try await work()
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    self.resultPanel?.showTextResult(title: title, badge: badge, text: text, canReplace: canReplace, showSettings: false)
                }
            } catch {
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    self.resultPanel?.showTextResult(title: title, badge: L.t("Chưa kết nối AI", "AI Notice"), text: error.localizedDescription, canReplace: false, showSettings: true, hideCopy: true)
                }
            }
        }
    }

    private func copyToPasteboard(_ text: String) {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(text, forType: .string)
    }

    @objc private func toggleEnabled() {
        config.enabled.toggle()
        ConfigManager.save(config)
        updateStatusIcon()
        if !config.enabled {
            pillPanel?.hidePill()
            resultPanel?.hidePopup()
        }
    }

    @objc private func openSettings() {
        NSApp.activate(ignoringOtherApps: true)
        if let ctrl = settingsController, ctrl.window?.isVisible == true {
            ctrl.window?.makeKeyAndOrderFront(nil)
            return
        }
        let ctrl = SettingsWindowController(config: config)
        ctrl.onSave = { [weak self] updated in
            self?.config = updated
            L.current = updated.language
            self?.updateStatusIcon()
        }
        settingsController = ctrl
        ctrl.showWindow(nil)
    }

    @objc private func openDemo() {
        NSApp.activate(ignoringOtherApps: true)
        if let ctrl = demoController, ctrl.window?.isVisible == true {
            ctrl.window?.makeKeyAndOrderFront(nil)
            return
        }
        let ctrl = DemoWindowController()
        ctrl.onOpenSettings = { [weak self] in self?.openSettings() }
        demoController = ctrl
        ctrl.showWindow(nil)
    }

    @objc private func checkAccessibility() {
        let granted = SelectionMonitor.ensureAccessibilityPermission(prompt: true)
        let alert = NSAlert()
        alert.messageText = granted ? "Accessibility: OK" : "Cần cấp quyền Accessibility"
        alert.informativeText = granted
            ? "SnapPill đã được cấp quyền Accessibility và sẵn sàng hoạt động."
            : "Vào System Settings -> Privacy & Security -> Accessibility -> bật SnapPill để đọc văn bản bôi đen ở mọi ứng dụng."
        alert.runModal()
    }

    @objc private func quitApp() {
        monitor?.stop()
        NSApp.terminate(nil)
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
