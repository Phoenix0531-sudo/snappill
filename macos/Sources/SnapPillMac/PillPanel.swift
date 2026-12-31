import AppKit
import SnapPillCore

enum PillCommandKind {
    case copyChip
    case copyClean
    case openUrl
    case translateFree
    case searchWeb
    case qrCode
    case aiSummarize
    case aiFixGrammar
    case aiExplain
}

final class PillPanel: NSPanel {
    private let effectView = NSVisualEffectView()
    private let stackView = NSStackView()
    private var currentAnalysis: SmartAnalysisResult?

    var onCommand: ((PillCommandKind, SmartAnalysisResult) -> Void)?

    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 420, height: 42),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        level = .floating
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        hidesOnDeactivate = false
        becomesKeyOnlyIfNeeded = true
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        effectView.wantsLayer = true
        effectView.blendingMode = .behindWindow
        effectView.state = .active
        effectView.layer?.cornerRadius = 16
        effectView.layer?.masksToBounds = true
        effectView.layer?.borderWidth = 1

        stackView.orientation = .horizontal
        stackView.alignment = .centerY
        stackView.spacing = 4
        stackView.edgeInsets = NSEdgeInsets(top: 6, left: 8, bottom: 6, right: 8)
        stackView.translatesAutoresizingMaskIntoConstraints = false

        effectView.addSubview(stackView)
        NSLayoutConstraint.activate([
            stackView.leadingAnchor.constraint(equalTo: effectView.leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: effectView.trailingAnchor),
            stackView.topAnchor.constraint(equalTo: effectView.topAnchor),
            stackView.bottomAnchor.constraint(equalTo: effectView.bottomAnchor)
        ])
        contentView = effectView
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func showForSelection(_ analysis: SmartAnalysisResult, at screenPoint: NSPoint, theme: AppTheme) {
        currentAnalysis = analysis
        applyTheme(theme)
        rebuildButtons(analysis: analysis, theme: theme)

        stackView.layoutSubtreeIfNeeded()
        let size = stackView.fittingSize
        setContentSize(size)

        let screen = NSScreen.screens.first(where: { NSMouseInRect(screenPoint, $0.frame, false) }) ?? NSScreen.main
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        var x = screenPoint.x - size.width / 2.0
        var y = screenPoint.y + 14.0
        if y + size.height > visible.maxY - 6 {
            y = screenPoint.y - size.height - 18.0
        }
        x = max(visible.minX + 6, min(x, visible.maxX - size.width - 6))
        y = max(visible.minY + 6, min(y, visible.maxY - size.height - 6))

        setFrameOrigin(NSPoint(x: x, y: y))
        alphaValue = 0
        orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.12
            self.animator().alphaValue = 1.0
        }
    }

    func hidePill() {
        orderOut(nil)
    }

    private func applyTheme(_ theme: AppTheme) {
        if theme == .dark {
            appearance = NSAppearance(named: .darkAqua)
            effectView.material = .hudWindow
            effectView.layer?.borderColor = NSColor.white.withAlphaComponent(0.20).cgColor
        } else {
            appearance = NSAppearance(named: .aqua)
            effectView.material = .popover
            effectView.layer?.borderColor = NSColor.black.withAlphaComponent(0.14).cgColor
        }
    }

    private func rebuildButtons(analysis: SmartAnalysisResult, theme: AppTheme) {
        for v in stackView.arrangedSubviews {
            stackView.removeArrangedSubview(v)
            v.removeFromSuperview()
        }

        if let chip = analysis.instantChip {
            stackView.addArrangedSubview(makeChipButton(chip: chip, theme: theme))
            stackView.addArrangedSubview(makeDivider(theme: theme))
        }

        if analysis.isUrl {
            stackView.addArrangedSubview(makeActionButton(symbol: "safari", title: L.openUrl, command: .openUrl, accent: true, theme: theme))
        }

        stackView.addArrangedSubview(makeActionButton(symbol: "doc.on.doc", title: L.copyClean, command: .copyClean, accent: false, theme: theme))
        stackView.addArrangedSubview(makeActionButton(symbol: "character.book.closed", title: L.translate, command: .translateFree, accent: !analysis.isUrl, theme: theme))

        if !analysis.isUrl {
            stackView.addArrangedSubview(makeActionButton(symbol: "magnifyingglass", title: L.search, command: .searchWeb, accent: false, theme: theme))
        }
        stackView.addArrangedSubview(makeActionButton(symbol: "qrcode", title: L.qrCode, command: .qrCode, accent: false, theme: theme))

        stackView.addArrangedSubview(makeDivider(theme: theme))
        if analysis.looksLikeCode {
            stackView.addArrangedSubview(makeActionButton(symbol: "chevron.left.forwardslash.chevron.right", title: L.aiExplain, command: .aiExplain, accent: false, theme: theme))
            stackView.addArrangedSubview(makeActionButton(symbol: "text.alignleft", title: L.aiSummarize, command: .aiSummarize, accent: false, theme: theme))
        } else {
            stackView.addArrangedSubview(makeActionButton(symbol: "text.alignleft", title: L.aiSummarize, command: .aiSummarize, accent: false, theme: theme))
            stackView.addArrangedSubview(makeActionButton(symbol: "pencil", title: L.aiFixGrammar, command: .aiFixGrammar, accent: false, theme: theme))
            stackView.addArrangedSubview(makeActionButton(symbol: "sparkles", title: L.aiExplain, command: .aiExplain, accent: false, theme: theme))
        }
    }

    private func makeChipButton(chip: SmartChipInfo, theme: AppTheme) -> NSButton {
        let btn = ActionTagButton(command: .copyChip)
        btn.isBordered = false
        btn.wantsLayer = true
        btn.layer?.cornerRadius = 10
        btn.layer?.backgroundColor = (theme == .dark
            ? NSColor.systemGreen.withAlphaComponent(0.22)
            : NSColor.systemGreen.withAlphaComponent(0.15)).cgColor

        let textColor = theme == .dark ? NSColor(calibratedRed: 0.53, green: 0.94, blue: 0.67, alpha: 1) : NSColor.systemGreen
        btn.attributedTitle = NSAttributedString(
            string: "  \(chip.label)  ",
            attributes: [.font: NSFont.systemFont(ofSize: 12, weight: .semibold), .foregroundColor: textColor]
        )
        btn.toolTip = chip.tooltip ?? L.copy
        btn.target = self
        btn.action = #selector(handleButtonClick(_:))
        btn.heightAnchor.constraint(equalToConstant: 28).isActive = true
        return btn
    }

    private func makeActionButton(symbol: String, title: String, command: PillCommandKind, accent: Bool, theme: AppTheme) -> NSButton {
        let btn = ActionTagButton(command: command)
        btn.isBordered = false
        btn.wantsLayer = true
        btn.layer?.cornerRadius = 9

        let color: NSColor
        if accent {
            color = theme == .dark ? NSColor(calibratedRed: 0.58, green: 0.77, blue: 0.99, alpha: 1) : NSColor.systemBlue
        } else {
            color = theme == .dark ? NSColor.white.withAlphaComponent(0.92) : NSColor.labelColor
        }

        if let img = NSImage(systemSymbolName: symbol, accessibilityDescription: title) {
            let cfg = NSImage.SymbolConfiguration(pointSize: 11.5, weight: .medium)
            btn.image = img.withSymbolConfiguration(cfg)
            btn.imagePosition = .imageLeading
            btn.contentTintColor = color
        }

        btn.attributedTitle = NSAttributedString(
            string: " \(title) ",
            attributes: [.font: NSFont.systemFont(ofSize: 12, weight: accent ? .semibold : .regular), .foregroundColor: color]
        )
        btn.target = self
        btn.action = #selector(handleButtonClick(_:))
        btn.heightAnchor.constraint(equalToConstant: 28).isActive = true
        return btn
    }

    private func makeDivider(theme: AppTheme) -> NSView {
        let v = NSView(frame: NSRect(x: 0, y: 0, width: 1, height: 16))
        v.wantsLayer = true
        v.layer?.backgroundColor = (theme == .dark ? NSColor.white.withAlphaComponent(0.18) : NSColor.black.withAlphaComponent(0.14)).cgColor
        v.widthAnchor.constraint(equalToConstant: 1).isActive = true
        v.heightAnchor.constraint(equalToConstant: 16).isActive = true
        return v
    }

    @objc private func handleButtonClick(_ sender: Any?) {
        guard let btn = sender as? ActionTagButton, let analysis = currentAnalysis else { return }
        onCommand?(btn.command, analysis)
    }
}

private final class ActionTagButton: NSButton {
    let command: PillCommandKind
    init(command: PillCommandKind) {
        self.command = command
        super.init(frame: .zero)
    }
    required init?(coder: NSCoder) { fatalError() }
}
