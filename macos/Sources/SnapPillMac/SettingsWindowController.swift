import AppKit
import SnapPillCore

final class SettingsWindowController: NSWindowController {
    private var config: AppConfig
    private var modelOptions: [ModelOption] = []

    private let langPopup = NSPopUpButton()
    private let themePopup = NSPopUpButton()
    private let enabledCheck = NSButton(checkboxWithTitle: "Bật SnapPill", target: nil, action: nil)
    private let preserveCheck = NSButton(checkboxWithTitle: "Giữ nguyên Clipboard cũ sau khi đọc vùng bôi đen", target: nil, action: nil)
    private let providerPopup = NSPopUpButton()
    private let endpointField = NSTextField()
    private let modelPopup = NSPopUpButton()
    private let customModelField = NSTextField()
    private let refreshBtn = NSButton(title: "↻", target: nil, action: nil)
    private let apiKeyField = NSSecureTextField()
    private let customPromptField = NSTextField()
    private let testBtn = NSButton(title: "Kiểm tra AI", target: nil, action: nil)
    private let statusLabel = NSTextField(labelWithString: "")

    var onSave: ((AppConfig) -> Void)?

    init(config: AppConfig) {
        self.config = config
        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 540, height: 560),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        win.title = "SnapPill — Settings"
        win.center()
        super.init(window: win)
        setupUI()
        loadValues()
    }

    required init?(coder: NSCoder) { fatalError() }

    private func setupUI() {
        guard let contentView = window?.contentView else { return }

        langPopup.addItems(withTitles: ["Tiếng Việt", "English"])
        themePopup.addItems(withTitles: ["Dark", "Light"])
        providerPopup.addItems(withTitles: ConfigManager.presets.map { $0.displayName })
        providerPopup.target = self
        providerPopup.action = #selector(providerChanged)

        refreshBtn.bezelStyle = .rounded
        refreshBtn.target = self
        refreshBtn.action = #selector(refreshModelsClicked)

        testBtn.bezelStyle = .rounded
        testBtn.target = self
        testBtn.action = #selector(testAiClicked)

        statusLabel.font = NSFont.systemFont(ofSize: 12)
        statusLabel.textColor = .secondaryLabelColor
        statusLabel.lineBreakMode = .byTruncatingTail

        let cancelBtn = NSButton(title: L.cancel, target: self, action: #selector(cancelClicked))
        cancelBtn.bezelStyle = .rounded
        let saveBtn = NSButton(title: L.save, target: self, action: #selector(saveClicked))
        saveBtn.bezelStyle = .rounded
        saveBtn.keyEquivalent = "\r"

        let modelRow = NSStackView(views: [modelPopup, refreshBtn])
        modelRow.orientation = .horizontal
        modelRow.spacing = 6

        let testRow = NSStackView(views: [testBtn, statusLabel])
        testRow.orientation = .horizontal
        testRow.spacing = 10

        let footer = NSStackView(views: [NSView(), cancelBtn, saveBtn])
        footer.orientation = .horizontal
        footer.spacing = 8

        let stack = NSStackView(views: [
            makeRow("Ngôn ngữ giao diện:", langPopup),
            makeRow("Giao diện thanh Pill:", themePopup),
            enabledCheck,
            preserveCheck,
            makeSectionTitle("AI Tùy chọn (Ollama Local hoặc BYOK API Key)"),
            makeRow("Nhà cung cấp AI:", providerPopup),
            makeRow("Endpoint URL:", endpointField),
            makeRow("Chọn Model (có ghi chú mức tốn token):", modelRow),
            makeRow("Custom Model ID (chỉ dùng cho Custom):", customModelField),
            makeRow("API Key (để trống nếu dùng Ollama):", apiKeyField),
            makeRow("Ghi chú thêm cho AI (tuỳ chọn):", customPromptField),
            testRow,
            footer
        ])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 10
        stack.edgeInsets = NSEdgeInsets(top: 18, left: 20, bottom: 18, right: 20)
        stack.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            stack.topAnchor.constraint(equalTo: contentView.topAnchor),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor),
            footer.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -40),
            endpointField.widthAnchor.constraint(equalToConstant: 490),
            apiKeyField.widthAnchor.constraint(equalToConstant: 490),
            customPromptField.widthAnchor.constraint(equalToConstant: 490),
            customModelField.widthAnchor.constraint(equalToConstant: 490),
            modelRow.widthAnchor.constraint(equalToConstant: 490),
            providerPopup.widthAnchor.constraint(equalToConstant: 490)
        ])
    }

    private func makeSectionTitle(_ title: String) -> NSTextField {
        let lbl = NSTextField(labelWithString: title)
        lbl.font = NSFont.systemFont(ofSize: 13.5, weight: .semibold)
        return lbl
    }

    private func makeRow(_ label: String, _ control: NSView) -> NSView {
        let lbl = NSTextField(labelWithString: label)
        lbl.font = NSFont.systemFont(ofSize: 12)
        lbl.textColor = .secondaryLabelColor
        let v = NSStackView(views: [lbl, control])
        v.orientation = .vertical
        v.alignment = .leading
        v.spacing = 4
        return v
    }

    private func loadValues() {
        langPopup.selectItem(at: config.language == .vietnamese ? 0 : 1)
        themePopup.selectItem(at: config.theme == .dark ? 0 : 1)
        enabledCheck.state = config.enabled ? .on : .off
        preserveCheck.state = config.preserveClipboard ? .on : .off

        let idx = ConfigManager.presets.firstIndex(where: { $0.kind == config.aiProvider }) ?? 0
        providerPopup.selectItem(at: idx)
        endpointField.stringValue = config.aiEndpoint
        apiKeyField.stringValue = config.aiApiKey
        customPromptField.stringValue = config.customSystemPrompt

        let preset = ConfigManager.presets[idx]
        populateModels(preset: preset, selectedId: config.aiModel)
    }

    private func populateModels(preset: AiProviderPreset, selectedId: String) {
        modelOptions = preset.suggestedModels
        if !selectedId.isEmpty && !modelOptions.contains(where: { $0.id.caseInsensitiveCompare(selectedId) == .orderedSame }) {
            modelOptions.insert(ModelOption(id: selectedId, noteVi: "Đã lưu", noteEn: "Saved"), at: 0)
        }
        modelPopup.removeAllItems()
        modelPopup.addItems(withTitles: modelOptions.map { $0.displayLabel(language: config.language) })
        let matchIdx = modelOptions.firstIndex(where: { $0.id.caseInsensitiveCompare(selectedId) == .orderedSame }) ?? 0
        modelPopup.selectItem(at: matchIdx)

        let isCustom = preset.kind == .custom
        customModelField.isEnabled = isCustom
        customModelField.stringValue = isCustom ? selectedId : ""
    }

    private func buildDraftConfig() -> AppConfig {
        var draft = config
        draft.language = langPopup.indexOfSelectedItem == 0 ? .vietnamese : .english
        draft.theme = themePopup.indexOfSelectedItem == 0 ? .dark : .light
        draft.enabled = enabledCheck.state == .on
        draft.preserveClipboard = preserveCheck.state == .on

        let preset = ConfigManager.presets[max(0, providerPopup.indexOfSelectedItem)]
        draft.aiProvider = preset.kind
        draft.aiEndpoint = endpointField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        draft.aiApiKey = apiKeyField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        draft.customSystemPrompt = customPromptField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)

        if preset.kind == .custom, !customModelField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            draft.aiModel = customModelField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        } else {
            let mIdx = max(0, min(modelPopup.indexOfSelectedItem, modelOptions.count - 1))
            draft.aiModel = modelOptions.isEmpty ? preset.defaultModel : modelOptions[mIdx].id
        }
        return draft
    }

    @objc private func providerChanged() {
        let preset = ConfigManager.presets[max(0, providerPopup.indexOfSelectedItem)]
        endpointField.stringValue = preset.defaultEndpoint
        populateModels(preset: preset, selectedId: preset.defaultModel)
    }

    @objc private func refreshModelsClicked() {
        refreshBtn.isEnabled = false
        statusLabel.stringValue = L.t("Đang tải danh sách model...", "Fetching models...")
        let draft = buildDraftConfig()
        Task {
            let fetched = await AiClient.fetchModels(config: draft)
            await MainActor.run {
                self.refreshBtn.isEnabled = true
                if !fetched.isEmpty {
                    let preset = ConfigManager.preset(for: draft.aiProvider)
                    var merged = preset.suggestedModels
                    for id in fetched where !merged.contains(where: { $0.id.caseInsensitiveCompare(id) == .orderedSame }) {
                        merged.append(ModelOption(id: id, noteVi: "", noteEn: ""))
                    }
                    self.modelOptions = merged
                    self.modelPopup.removeAllItems()
                    self.modelPopup.addItems(withTitles: merged.map { $0.displayLabel(language: draft.language) })
                    if let selIdx = merged.firstIndex(where: { $0.id.caseInsensitiveCompare(draft.aiModel) == .orderedSame }) {
                        self.modelPopup.selectItem(at: selIdx)
                    }
                    self.statusLabel.stringValue = L.t("Đã tải \(fetched.count) model!", "Loaded \(fetched.count) models!")
                } else {
                    self.statusLabel.stringValue = L.t("Không tải được model (kiểm tra API key / Ollama).", "Failed to load models.")
                }
            }
        }
    }

    @objc private func testAiClicked() {
        testBtn.isEnabled = false
        statusLabel.stringValue = L.loading
        let draft = buildDraftConfig()
        Task {
            do {
                let reply = try await AiClient.testConnection(config: draft)
                await MainActor.run {
                    self.testBtn.isEnabled = true
                    self.statusLabel.stringValue = String(reply.prefix(60))
                }
            } catch {
                await MainActor.run {
                    self.testBtn.isEnabled = true
                    self.statusLabel.stringValue = String(error.localizedDescription.prefix(80))
                }
            }
        }
    }

    @objc private func saveClicked() {
        let updated = buildDraftConfig()
        ConfigManager.save(updated)
        onSave?(updated)
        close()
    }

    @objc private func cancelClicked() {
        close()
    }
}
