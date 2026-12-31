import AppKit
import SnapPillCore

final class SettingsWindowController: NSWindowController {
    private var config: AppConfig
    private var modelOptions: [ModelOption] = []

    private let langLabel = NSTextField(labelWithString: "")
    private let themeLabel = NSTextField(labelWithString: "")
    private let translateLangLabel = NSTextField(labelWithString: "")
    private let aiSectionLabel = NSTextField(labelWithString: "")
    private let providerLabel = NSTextField(labelWithString: "")
    private let endpointLabel = NSTextField(labelWithString: "")
    private let modelLabel = NSTextField(labelWithString: "")
    private let customModelLabel = NSTextField(labelWithString: "")
    private let apiKeyLabel = NSTextField(labelWithString: "")
    private let customPromptLabel = NSTextField(labelWithString: "")

    private let langPopup = NSPopUpButton()
    private let themePopup = NSPopUpButton()
    private let translateLangPopup = NSPopUpButton()
    private let enabledCheck = NSButton(checkboxWithTitle: "", target: nil, action: nil)
    private let preserveCheck = NSButton(checkboxWithTitle: "", target: nil, action: nil)
    private let providerPopup = NSPopUpButton()
    private let endpointField = NSTextField()
    private let modelPopup = NSPopUpButton()
    private let customModelField = NSTextField()
    private let refreshBtn = NSButton(title: "↻", target: nil, action: nil)
    private let apiKeyField = NSSecureTextField()
    private let customPromptField = NSTextField()
    private let testBtn = NSButton(title: "", target: nil, action: nil)
    private let cancelBtn = NSButton(title: "", target: nil, action: nil)
    private let saveBtn = NSButton(title: "", target: nil, action: nil)
    private let statusLabel = NSTextField(labelWithString: "")

    var onSave: ((AppConfig) -> Void)?

    init(config: AppConfig) {
        self.config = config
        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 540, height: 610),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        win.center()
        super.init(window: win)
        setupUI()
        loadValues()
    }

    required init?(coder: NSCoder) { fatalError() }

    private func setupUI() {
        guard let contentView = window?.contentView else { return }

        langPopup.addItems(withTitles: ["Tiếng Việt", "English"])
        langPopup.target = self
        langPopup.action = #selector(languageChanged)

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

        cancelBtn.bezelStyle = .rounded
        cancelBtn.target = self
        cancelBtn.action = #selector(cancelClicked)

        saveBtn.bezelStyle = .rounded
        saveBtn.keyEquivalent = "\r"
        saveBtn.target = self
        saveBtn.action = #selector(saveClicked)

        aiSectionLabel.font = NSFont.systemFont(ofSize: 13.5, weight: .semibold)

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
            makeRow(langLabel, langPopup),
            makeRow(themeLabel, themePopup),
            makeRow(translateLangLabel, translateLangPopup),
            enabledCheck,
            preserveCheck,
            aiSectionLabel,
            makeRow(providerLabel, providerPopup),
            makeRow(endpointLabel, endpointField),
            makeRow(modelLabel, modelRow),
            makeRow(customModelLabel, customModelField),
            makeRow(apiKeyLabel, apiKeyField),
            makeRow(customPromptLabel, customPromptField),
            testRow,
            footer
        ])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 9
        stack.edgeInsets = NSEdgeInsets(top: 16, left: 20, bottom: 16, right: 20)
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
            providerPopup.widthAnchor.constraint(equalToConstant: 490),
            translateLangPopup.widthAnchor.constraint(equalToConstant: 490)
        ])
    }

    private func makeRow(_ lbl: NSTextField, _ control: NSView) -> NSView {
        lbl.font = NSFont.systemFont(ofSize: 12)
        lbl.textColor = .secondaryLabelColor
        let v = NSStackView(views: [lbl, control])
        v.orientation = .vertical
        v.alignment = .leading
        v.spacing = 3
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

        applyLocalizedLabels(config.language, selectedTranslateCode: config.targetTranslateLanguage, selectedModelId: config.aiModel)
    }

    private func applyLocalizedLabels(_ lang: AppLanguage, selectedTranslateCode: String, selectedModelId: String) {
        L.current = lang
        window?.title = lang == .vietnamese ? "SnapPill — Cài đặt" : "SnapPill — Settings"
        langLabel.stringValue = L.t("Ngôn ngữ ứng dụng:", "App Language:")
        themeLabel.stringValue = L.t("Giao diện thanh Pill:", "Pill Theme:")
        translateLangLabel.stringValue = L.t("Ngôn ngữ phiên dịch khi bôi đen:", "Translate Selected Text To:")
        enabledCheck.title = L.t("Bật SnapPill", "Enable SnapPill")
        preserveCheck.title = L.t("Giữ nguyên Clipboard cũ sau khi đọc vùng bôi đen", "Preserve previous Clipboard after reading selection")
        aiSectionLabel.stringValue = L.t("AI Tùy chọn (Ollama Local hoặc BYOK API Key)", "Optional AI (Local Ollama or BYOK API Key)")
        providerLabel.stringValue = L.t("Nhà cung cấp AI:", "AI Provider:")
        endpointLabel.stringValue = L.t("Endpoint URL:", "Endpoint URL:")
        modelLabel.stringValue = L.t("Chọn Model (có ghi chú mức tốn token — bấm ↻ tải thêm):", "Select Model (with token-cost hints — click ↻ to fetch):")
        customModelLabel.stringValue = L.t("Custom Model ID (chỉ dùng cho Custom):", "Custom Model ID (for Custom provider):")
        apiKeyLabel.stringValue = L.t("API Key (để trống nếu dùng Ollama):", "API Key (leave blank for Ollama):")
        customPromptLabel.stringValue = L.t("Ghi chú thêm cho AI (tuỳ chọn):", "Extra AI Instructions (optional):")
        testBtn.title = L.testAi
        cancelBtn.title = L.cancel
        saveBtn.title = L.save

        translateLangPopup.removeAllItems()
        translateLangPopup.addItems(withTitles: ConfigManager.translateLanguages.map { $0.displayLabel(language: lang) })
        let tIdx = ConfigManager.translateLanguages.firstIndex(where: { $0.code.caseInsensitiveCompare(selectedTranslateCode) == .orderedSame }) ?? 0
        translateLangPopup.selectItem(at: tIdx)

        let preset = ConfigManager.presets[max(0, providerPopup.indexOfSelectedItem)]
        populateModels(preset: preset, selectedId: selectedModelId, language: lang)
    }

    private func populateModels(preset: AiProviderPreset, selectedId: String, language: AppLanguage) {
        modelOptions = preset.suggestedModels
        if !selectedId.isEmpty && !modelOptions.contains(where: { $0.id.caseInsensitiveCompare(selectedId) == .orderedSame }) {
            modelOptions.insert(ModelOption(id: selectedId, noteVi: "Đã lưu", noteEn: "Saved"), at: 0)
        }
        modelPopup.removeAllItems()
        modelPopup.addItems(withTitles: modelOptions.map { $0.displayLabel(language: language) })
        let matchIdx = modelOptions.firstIndex(where: { $0.id.caseInsensitiveCompare(selectedId) == .orderedSame }) ?? 0
        modelPopup.selectItem(at: matchIdx)

        let isCustom = preset.kind == .custom
        customModelField.isEnabled = isCustom
        customModelField.stringValue = isCustom ? selectedId : ""
    }

    private func currentSelectedModelId() -> String {
        let preset = ConfigManager.presets[max(0, providerPopup.indexOfSelectedItem)]
        if preset.kind == .custom {
            let custom = customModelField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if !custom.isEmpty { return custom }
        }
        let mIdx = max(0, min(modelPopup.indexOfSelectedItem, modelOptions.count - 1))
        return modelOptions.isEmpty ? preset.defaultModel : modelOptions[mIdx].id
    }

    private func currentSelectedTranslateCode() -> String {
        let idx = max(0, min(translateLangPopup.indexOfSelectedItem, ConfigManager.translateLanguages.count - 1))
        return ConfigManager.translateLanguages[idx].code
    }

    private func buildDraftConfig() -> AppConfig {
        var draft = config
        draft.language = langPopup.indexOfSelectedItem == 0 ? .vietnamese : .english
        draft.theme = themePopup.indexOfSelectedItem == 0 ? .dark : .light
        draft.targetTranslateLanguage = currentSelectedTranslateCode()
        draft.enabled = enabledCheck.state == .on
        draft.preserveClipboard = preserveCheck.state == .on

        let preset = ConfigManager.presets[max(0, providerPopup.indexOfSelectedItem)]
        draft.aiProvider = preset.kind
        draft.aiEndpoint = endpointField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        draft.aiApiKey = apiKeyField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        draft.customSystemPrompt = customPromptField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        draft.aiModel = currentSelectedModelId()
        return draft
    }

    @objc private func languageChanged() {
        let lang: AppLanguage = langPopup.indexOfSelectedItem == 0 ? .vietnamese : .english
        applyLocalizedLabels(lang, selectedTranslateCode: currentSelectedTranslateCode(), selectedModelId: currentSelectedModelId())
    }

    @objc private func providerChanged() {
        let lang: AppLanguage = langPopup.indexOfSelectedItem == 0 ? .vietnamese : .english
        let preset = ConfigManager.presets[max(0, providerPopup.indexOfSelectedItem)]
        endpointField.stringValue = preset.defaultEndpoint
        populateModels(preset: preset, selectedId: preset.defaultModel, language: lang)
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
        L.current = config.language
        close()
    }
}
