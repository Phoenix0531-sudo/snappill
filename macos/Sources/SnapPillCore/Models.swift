import Foundation

public enum AppLanguage: String, Codable, CaseIterable {
    case vietnamese = "Vietnamese"
    case english = "English"
}

public enum AppTheme: String, Codable, CaseIterable {
    case dark = "Dark"
    case light = "Light"
}

public enum AiProviderKind: String, Codable, CaseIterable {
    case ollama = "Ollama"
    case gemini = "Gemini"
    case openAI = "OpenAI"
    case deepSeek = "DeepSeek"
    case openRouter = "OpenRouter"
    case custom = "Custom"
}

public enum AiActionType {
    case translate
    case summarize
    case fixGrammar
    case rewriteProfessional
    case explain
}

public struct TranslateLanguageOption: Equatable {
    public let code: String
    public let labelVi: String
    public let labelEn: String
    public let englishPromptName: String

    public init(code: String, labelVi: String, labelEn: String, englishPromptName: String) {
        self.code = code
        self.labelVi = labelVi
        self.labelEn = labelEn
        self.englishPromptName = englishPromptName
    }

    public func displayLabel(language: AppLanguage) -> String {
        language == .vietnamese ? labelVi : labelEn
    }
}

public struct ModelOption: Equatable {
    public let id: String
    public let noteVi: String
    public let noteEn: String

    public init(id: String, noteVi: String, noteEn: String) {
        self.id = id
        self.noteVi = noteVi
        self.noteEn = noteEn
    }

    public func displayLabel(language: AppLanguage) -> String {
        let note = language == .vietnamese ? noteVi : noteEn
        return note.isEmpty ? id : "\(id) (\(note))"
    }
}

public struct AiProviderPreset {
    public let kind: AiProviderKind
    public let displayName: String
    public let defaultEndpoint: String
    public let defaultModel: String
    public let requiresApiKey: Bool
    public let suggestedModels: [ModelOption]
}

public struct AppConfig: Codable, Equatable {
    public var enabled: Bool = true
    public var language: AppLanguage = .vietnamese
    public var theme: AppTheme = .dark
    public var targetTranslateLanguage: String = "auto"
    public var preserveClipboard: Bool = true
    public var minSelectionChars: Int = 2
    public var maxSelectionChars: Int = 6000

    public var aiProvider: AiProviderKind = .ollama
    public var aiEndpoint: String = "http://localhost:11434/v1/chat/completions"
    public var aiModel: String = "qwen2.5:7b"
    public var aiApiKey: String = ""
    public var customSystemPrompt: String = ""

    public var excludedBundleIds: [String] = [
        "com.1password.1password",
        "com.bitwarden.desktop",
        "org.keepassxc.keepassxc",
        "com.apple.keychainaccess"
    ]

    public init() {}

    public var hasConfiguredAi: Bool {
        if aiProvider == .ollama {
            return !aiEndpoint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                   !aiModel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        return !aiApiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
               !aiEndpoint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
               !aiModel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

public struct SmartChipInfo: Equatable {
    public let label: String
    public let copyValue: String
    public let hexColorPreview: String?
    public let tooltip: String?

    public init(label: String, copyValue: String, hexColorPreview: String? = nil, tooltip: String? = nil) {
        self.label = label
        self.copyValue = copyValue
        self.hexColorPreview = hexColorPreview
        self.tooltip = tooltip
    }
}

public struct SmartAnalysisResult: Equatable {
    public let originalText: String
    public let cleanText: String
    public let isUrl: Bool
    public let normalizedUrl: String?
    public let isEmail: Bool
    public let isVietnamese: Bool
    public let looksLikeCode: Bool
    public let instantChip: SmartChipInfo?
}

public enum L {
    public static var current: AppLanguage = .vietnamese

    public static func t(_ vi: String, _ en: String) -> String {
        current == .vietnamese ? vi : en
    }

    public static var copyClean: String { t("Copy sạch", "Plain Copy") }
    public static var translate: String { t("Dịch", "Translate") }
    public static var search: String { t("Tìm", "Search") }
    public static var openUrl: String { t("Mở link", "Open") }
    public static var qrCode: String { t("Mã QR", "QR") }
    public static var aiSummarize: String { t("Tóm tắt", "Summarize") }
    public static var aiFixGrammar: String { t("Sửa văn", "Fix") }
    public static var aiExplain: String { t("Giải thích", "Explain") }
    public static var replace: String { t("Thay thế", "Replace") }
    public static var copy: String { t("Sao chép", "Copy") }
    public static var copied: String { t("Đã copy!", "Copied!") }
    public static var loading: String { t("Đang xử lý...", "Thinking...") }
    public static var settings: String { t("Cài đặt", "Settings") }
    public static var save: String { t("Lưu cài đặt", "Save Settings") }
    public static var cancel: String { t("Hủy", "Cancel") }
    public static var testAi: String { t("Kiểm tra AI", "Test AI") }
    public static var aiNotConfiguredTitle: String { t("Chưa cấu hình AI", "AI Not Configured") }
    public static var aiNotConfiguredHint: String {
        t(
            "Nút Dịch nhanh miễn phí luôn chạy sẵn không cần API key. Để dùng Tóm tắt / Sửa văn / Giải thích AI, hãy bật Ollama local hoặc nhập API key (Gemini, OpenAI, DeepSeek, OpenRouter) trong Cài đặt.",
            "Free Quick Translate works out of the box with no API key. For AI Summarize / Fix / Explain, start local Ollama or enter your BYOK API key (Gemini, OpenAI, DeepSeek, OpenRouter) in Settings."
        )
    }
}
