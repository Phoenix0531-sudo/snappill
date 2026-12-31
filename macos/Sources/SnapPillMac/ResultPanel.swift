import AppKit
import CoreImage
import SnapPillCore

final class ResultPanel: NSPanel {
    private let effectView = NSVisualEffectView()
    private let titleLabel = NSTextField(labelWithString: "SnapPill")
    private let badgeLabel = NSTextField(labelWithString: "")
    private let textView = NSTextView()
    private let scrollView = NSScrollView()
    private let qrImageView = NSImageView()
    private let settingsButton = NSButton(title: "", target: nil, action: nil)
    private let replaceButton = NSButton(title: "", target: nil, action: nil)
    private let copyButton = NSButton(title: "", target: nil, action: nil)

    private var currentText = ""
    private var sourceApp: NSRunningApplication?

    var onOpenSettings: (() -> Void)?

    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 390, height: 220),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        level = .floating
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        hidesOnDeactivate = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        setupLayout()
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    private func setupLayout() {
        effectView.wantsLayer = true
        effectView.blendingMode = .behindWindow
        effectView.state = .active
        effectView.layer?.cornerRadius = 16
        effectView.layer?.masksToBounds = true
        effectView.layer?.borderWidth = 1

        titleLabel.font = NSFont.systemFont(ofSize: 13, weight: .semibold)
        badgeLabel.font = NSFont.systemFont(ofSize: 11, weight: .semibold)
        badgeLabel.textColor = NSColor(calibratedRed: 0.58, green: 0.77, blue: 0.99, alpha: 1)

        let closeBtn = NSButton(title: "✕", target: self, action: #selector(closeClicked))
        closeBtn.isBordered = false
        closeBtn.font = NSFont.systemFont(ofSize: 13, weight: .medium)

        let header = NSStackView(views: [titleLabel, badgeLabel, NSView(), closeBtn])
        header.orientation = .horizontal
        header.alignment = .centerY
        header.spacing = 8

        textView.isEditable = false
        textView.isSelectable = true
        textView.drawsBackground = false
        textView.font = NSFont.systemFont(ofSize: 13.5)
        textView.textContainerInset = NSSize(width: 2, height: 4)

        scrollView.documentView = textView
        scrollView.drawsBackground = false
        scrollView.hasVerticalScroller = true
        scrollView.heightAnchor.constraint(lessThanOrEqualToConstant: 240).isActive = true
        scrollView.heightAnchor.constraint(greaterThanOrEqualToConstant: 64).isActive = true

        qrImageView.imageScaling = .scaleProportionallyUpOrDown
        qrImageView.isHidden = true
        qrImageView.widthAnchor.constraint(equalToConstant: 190).isActive = true
        qrImageView.heightAnchor.constraint(equalToConstant: 190).isActive = true

        settingsButton.bezelStyle = .rounded
        settingsButton.target = self
        settingsButton.action = #selector(settingsClicked)

        replaceButton.bezelStyle = .rounded
        replaceButton.target = self
        replaceButton.action = #selector(replaceClicked)

        copyButton.bezelStyle = .rounded
        copyButton.keyEquivalent = ""
        copyButton.target = self
        copyButton.action = #selector(copyClicked)

        let footer = NSStackView(views: [NSView(), settingsButton, replaceButton, copyButton])
        footer.orientation = .horizontal
        footer.spacing = 8

        let root = NSStackView(views: [header, scrollView, qrImageView, footer])
        root.orientation = .vertical
        root.alignment = .leading
        root.spacing = 10
        root.edgeInsets = NSEdgeInsets(top: 14, left: 16, bottom: 14, right: 16)
        root.translatesAutoresizingMaskIntoConstraints = false

        effectView.addSubview(root)
        NSLayoutConstraint.activate([
            root.leadingAnchor.constraint(equalTo: effectView.leadingAnchor),
            root.trailingAnchor.constraint(equalTo: effectView.trailingAnchor),
            root.topAnchor.constraint(equalTo: effectView.topAnchor),
            root.bottomAnchor.constraint(equalTo: effectView.bottomAnchor),
            header.widthAnchor.constraint(equalTo: root.widthAnchor, constant: -32),
            scrollView.widthAnchor.constraint(equalTo: root.widthAnchor, constant: -32),
            footer.widthAnchor.constraint(equalTo: root.widthAnchor, constant: -32)
        ])

        contentView = effectView
    }

    func showLoading(title: String, badge: String, anchorOrigin: NSPoint, sourceApp: NSRunningApplication?, theme: AppTheme) {
        self.sourceApp = sourceApp
        currentText = ""
        applyTheme(theme)

        titleLabel.stringValue = title
        badgeLabel.stringValue = badge
        textView.string = L.loading
        qrImageView.isHidden = true
        scrollView.isHidden = false
        settingsButton.isHidden = true
        replaceButton.isHidden = true
        copyButton.isHidden = true

        positionAndShow(near: anchorOrigin, height: 150)
    }

    func showTextResult(title: String, badge: String, text: String, canReplace: Bool, showSettings: Bool, hideCopy: Bool = false) {
        currentText = text
        titleLabel.stringValue = title
        badgeLabel.stringValue = badge
        textView.string = text
        qrImageView.isHidden = true
        scrollView.isHidden = false

        settingsButton.title = L.settings
        replaceButton.title = L.replace
        copyButton.title = L.copy

        settingsButton.isHidden = !showSettings
        replaceButton.isHidden = !canReplace || text.isEmpty
        copyButton.isHidden = hideCopy || text.isEmpty

        let estLines = max(3, min(11, text.count / 42 + text.components(separatedBy: "\n").count))
        let h = CGFloat(100 + estLines * 20)
        setContentSize(NSSize(width: 390, height: min(350, h)))
    }

    func showQrResult(title: String, content: String, anchorOrigin: NSPoint, theme: AppTheme) {
        currentText = content
        sourceApp = nil
        applyTheme(theme)

        titleLabel.stringValue = title
        badgeLabel.stringValue = "QR"
        textView.string = content.count > 120 ? String(content.prefix(120)) + "..." : content
        qrImageView.image = Self.generateQrImage(from: content)
        qrImageView.isHidden = false
        scrollView.isHidden = false

        settingsButton.isHidden = true
        replaceButton.isHidden = true
        copyButton.title = L.copy
        copyButton.isHidden = false

        positionAndShow(near: anchorOrigin, height: 340)
    }

    func hidePopup() {
        orderOut(nil)
    }

    private func applyTheme(_ theme: AppTheme) {
        if theme == .dark {
            appearance = NSAppearance(named: .darkAqua)
            effectView.material = .hudWindow
            effectView.layer?.borderColor = NSColor.white.withAlphaComponent(0.20).cgColor
            textView.textColor = NSColor.white.withAlphaComponent(0.92)
        } else {
            appearance = NSAppearance(named: .aqua)
            effectView.material = .popover
            effectView.layer?.borderColor = NSColor.black.withAlphaComponent(0.14).cgColor
            textView.textColor = NSColor.labelColor
        }
    }

    private func positionAndShow(near anchor: NSPoint, height: CGFloat) {
        let width: CGFloat = 390
        setContentSize(NSSize(width: width, height: height))
        let screen = NSScreen.screens.first(where: { NSMouseInRect(anchor, $0.frame, false) }) ?? NSScreen.main
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        let x = max(visible.minX + 8, min(anchor.x, visible.maxX - width - 8))
        let y = max(visible.minY + 8, min(anchor.y - height - 8, visible.maxY - height - 8))
        setFrameOrigin(NSPoint(x: x, y: y))
        orderFrontRegardless()
    }

    private static func generateQrImage(from string: String) -> NSImage? {
        guard let filter = CIFilter(name: "CIQRCodeGenerator"),
              let data = string.data(using: .utf8) else { return nil }
        filter.setValue(data, forKey: "inputMessage")
        filter.setValue("M", forKey: "inputCorrectionLevel")
        guard let ciImage = filter.outputImage else { return nil }
        let scaled = ciImage.transformed(by: CGAffineTransform(scaleX: 8, y: 8))
        let rep = NSCIImageRep(ciImage: scaled)
        let img = NSImage(size: rep.size)
        img.addRepresentation(rep)
        return img
    }

    @objc private func copyClicked() {
        guard !currentText.isEmpty else { return }
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(currentText, forType: .string)
        copyButton.title = L.copied
    }

    @objc private func replaceClicked() {
        guard !currentText.isEmpty else { return }
        let text = currentText
        let app = sourceApp
        hidePopup()
        SelectionMonitor.replaceSelection(targetApp: app, replacement: text)
    }

    @objc private func settingsClicked() {
        hidePopup()
        onOpenSettings?()
    }

    @objc private func closeClicked() {
        hidePopup()
    }
}
