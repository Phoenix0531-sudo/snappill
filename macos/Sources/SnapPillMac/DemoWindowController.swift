import AppKit
import SnapPillCore

final class DemoWindowController: NSWindowController {
    var onOpenSettings: (() -> Void)?

    init() {
        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 600, height: 480),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        win.title = L.t(
            "SnapPill — Thử nhanh (Highlight bất kỳ dòng nào bên dưới)",
            "SnapPill — Quick Playground (Highlight any line below)"
        )
        win.center()
        super.init(window: win)
        setupUI()
    }

    required init?(coder: NSCoder) { fatalError() }

    private func setupUI() {
        guard let contentView = window?.contentView else { return }

        let header = NSTextField(labelWithString: L.t(
            "SnapPill đang chạy trên thanh Menu Bar",
            "SnapPill is running in your Menu Bar"
        ))
        header.font = NSFont.systemFont(ofSize: 18, weight: .bold)

        let subtitle = NSTextField(labelWithString: L.t(
            "Hãy dùng chuột BÔI ĐEN thử bất kỳ dòng nào bên dưới (nhớ cấp quyền Accessibility trong System Settings):",
            "Drag to HIGHLIGHT any line below (enable Accessibility in System Settings -> Privacy & Security):"
        ))
        subtitle.font = NSFont.systemFont(ofSize: 12.5)
        subtitle.textColor = .secondaryLabelColor

        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.borderType = .bezelBorder

        let tv = NSTextView()
        tv.isEditable = true
        tv.isSelectable = true
        tv.font = NSFont.systemFont(ofSize: 14)
        tv.textContainerInset = NSSize(width: 12, height: 12)
        tv.string = L.current == .vietnamese ? """
1. Dịch miễn phí (bôi đen câu này):
   SnapPill brings a clean, lightweight PopClip experience to macOS & Windows with zero subscriptions.

2. Tính nhanh ngay trên thanh Pill (bôi đen biểu thức):
   (125,000 * 3) + 45,000

3. Đổi tiền tự động sang VND (bôi đen giá tiền):
   $29.99    hoặc    2347$    hoặc    5000 JPY

4. Xem trước mã màu HEX & copy RGB:
   #6366F1

5. Mở link nhanh hoặc tạo mã QR:
   https://github.com/hoangquocviet-dev/snappill
""" : """
1. Instant Free Translation (highlight this line):
   Xin chào mọi người, SnapPill là công cụ mã nguồn mở miễn phí cho Windows và macOS.

2. Instant Math right on the Pill (highlight expression):
   (125,000 * 3) + 45,000

3. Automatic Currency Conversion (highlight price):
   $29.99    or    2347$    or    5000 JPY

4. Color Swatch Preview & RGB Copy:
   #6366F1

5. Quick Open Link or Generate QR Code:
   https://github.com/hoangquocviet-dev/snappill
"""
        scroll.documentView = tv

        let settingsBtn = NSButton(title: L.t("Mở Cài đặt Ngôn ngữ / AI", "Open Language & AI Settings"), target: self, action: #selector(openSettingsClicked))
        settingsBtn.bezelStyle = .rounded

        let closeBtn = NSButton(title: L.t("Thu gọn xuống Menu Bar", "Minimize to Menu Bar"), target: self, action: #selector(closeClicked))
        closeBtn.bezelStyle = .rounded

        let footer = NSStackView(views: [NSView(), settingsBtn, closeBtn])
        footer.orientation = .horizontal
        footer.spacing = 8

        let stack = NSStackView(views: [header, subtitle, scroll, footer])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 12
        stack.edgeInsets = NSEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
        stack.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            stack.topAnchor.constraint(equalTo: contentView.topAnchor),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            scroll.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -40),
            footer.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -40)
        ])
    }

    @objc private func openSettingsClicked() { onOpenSettings?() }
    @objc private func closeClicked() { close() }
}
