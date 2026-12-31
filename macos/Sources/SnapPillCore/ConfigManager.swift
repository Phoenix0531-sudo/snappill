import Foundation

public enum ConfigManager {
    public static let translateLanguages: [TranslateLanguageOption] = [
        TranslateLanguageOption(code: "auto", labelVi: "Tự động (Anh ↔ Việt)", labelEn: "Auto (English ↔ Vietnamese)", englishPromptName: "Auto"),
        TranslateLanguageOption(code: "vi", labelVi: "Tiếng Việt (Vietnamese)", labelEn: "Vietnamese (Tiếng Việt)", englishPromptName: "Vietnamese"),
        TranslateLanguageOption(code: "en", labelVi: "Tiếng Anh (English)", labelEn: "English", englishPromptName: "English"),
        TranslateLanguageOption(code: "ja", labelVi: "Tiếng Nhật (Japanese)", labelEn: "Japanese (日本語)", englishPromptName: "Japanese"),
        TranslateLanguageOption(code: "ko", labelVi: "Tiếng Hàn (Korean)", labelEn: "Korean (한국어)", englishPromptName: "Korean"),
        TranslateLanguageOption(code: "zh-CN", labelVi: "Tiếng Trung (Chinese)", labelEn: "Chinese Simplified (简体中文)", englishPromptName: "Simplified Chinese"),
        TranslateLanguageOption(code: "fr", labelVi: "Tiếng Pháp (French)", labelEn: "French (Français)", englishPromptName: "French"),
        TranslateLanguageOption(code: "de", labelVi: "Tiếng Đức (German)", labelEn: "German (Deutsch)", englishPromptName: "German"),
        TranslateLanguageOption(code: "es", labelVi: "Tiếng Tây Ban Nha (Spanish)", labelEn: "Spanish (Español)", englishPromptName: "Spanish")
    ]

    public static func translateLanguage(for code: String) -> TranslateLanguageOption {
        translateLanguages.first(where: { $0.code.caseInsensitiveCompare(code) == .orderedSame }) ?? translateLanguages[0]
    }

    public static let presets: [AiProviderPreset] = [
        AiProviderPreset(
            kind: .ollama,
            displayName: "Ollama (Local - Free)",
            defaultEndpoint: "http://localhost:11434/v1/chat/completions",
            defaultModel: "qwen2.5:7b",
            requiresApiKey: false,
            suggestedModels: [
                ModelOption(id: "llama3.2:1b", noteVi: "Siêu nhẹ · ~1GB RAM", noteEn: "Ultra Light · ~1GB RAM"),
                ModelOption(id: "llama3.2:3b", noteVi: "Tiết kiệm nhất · ~2GB RAM", noteEn: "Lightest · ~2GB RAM"),
                ModelOption(id: "gemma3:4b", noteVi: "Nhanh · Nhẹ · ~3GB RAM", noteEn: "Fast · Light · ~3GB RAM"),
                ModelOption(id: "qwen2.5:7b", noteVi: "Vừa vừa · Khuyên dùng · ~5GB RAM", noteEn: "Balanced · Recommended · ~5GB RAM"),
                ModelOption(id: "mistral:7b", noteVi: "Vừa vừa · ~5GB RAM", noteEn: "Balanced · ~5GB RAM"),
                ModelOption(id: "deepseek-r1:8b", noteVi: "Suy luận · ~6GB RAM", noteEn: "Reasoning · ~6GB RAM"),
                ModelOption(id: "qwen2.5:14b", noteVi: "Nặng nhất · Mạnh nhất · ~10GB RAM", noteEn: "Heaviest · Strongest · ~10GB RAM")
            ]
        ),
        AiProviderPreset(
            kind: .gemini,
            displayName: "Google Gemini (BYOK)",
            defaultEndpoint: "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions",
            defaultModel: "gemini-2.5-flash",
            requiresApiKey: true,
            suggestedModels: [
                ModelOption(id: "gemini-flash-lite-latest", noteVi: "Tiết kiệm nhất · Ít tốn token", noteEn: "Cheapest · Lowest token cost"),
                ModelOption(id: "gemini-3.5-flash-lite", noteVi: "Nhanh · Tiết kiệm token", noteEn: "Fast · Low token cost"),
                ModelOption(id: "gemini-3.1-flash-lite", noteVi: "Nhanh · Tiết kiệm token", noteEn: "Fast · Low token cost"),
                ModelOption(id: "gemini-2.5-flash", noteVi: "Vừa vừa · Khuyên dùng", noteEn: "Balanced · Recommended"),
                ModelOption(id: "gemini-flash-latest", noteVi: "Vừa vừa · Bản Flash mới nhất", noteEn: "Balanced · Latest Flash"),
                ModelOption(id: "gemini-3-flash-preview", noteVi: "Cân bằng · Thế hệ mới", noteEn: "Balanced · Preview"),
                ModelOption(id: "gemini-3.5-flash", noteVi: "Cân bằng · Thế hệ mới", noteEn: "Balanced · Next-gen"),
                ModelOption(id: "gemini-pro-latest", noteVi: "Mạnh nhất · Tốn nhiều token", noteEn: "Strongest · High token cost"),
                ModelOption(id: "gemini-3.1-pro-preview", noteVi: "Nặng nhất · Rất tốn token", noteEn: "Heaviest · Very high token cost")
            ]
        ),
        AiProviderPreset(
            kind: .openAI,
            displayName: "OpenAI (BYOK)",
            defaultEndpoint: "https://api.openai.com/v1/chat/completions",
            defaultModel: "gpt-4o-mini",
            requiresApiKey: true,
            suggestedModels: [
                ModelOption(id: "gpt-4.1-nano", noteVi: "Tiết kiệm nhất · Ít tốn token", noteEn: "Cheapest · Lowest token cost"),
                ModelOption(id: "gpt-4o-mini", noteVi: "Vừa vừa · Khuyên dùng", noteEn: "Balanced · Recommended"),
                ModelOption(id: "gpt-4.1-mini", noteVi: "Vừa vừa · Nhanh", noteEn: "Balanced · Fast"),
                ModelOption(id: "gpt-4o", noteVi: "Mạnh · Tốn nhiều token", noteEn: "Strong · High token cost"),
                ModelOption(id: "gpt-4.1", noteVi: "Mạnh · Tốn nhiều token", noteEn: "Strong · High token cost"),
                ModelOption(id: "o4-mini", noteVi: "Suy luận · Tốn nhiều token", noteEn: "Reasoning · High token cost"),
                ModelOption(id: "o3", noteVi: "Nặng nhất · Rất tốn token", noteEn: "Heaviest · Very high token cost")
            ]
        ),
        AiProviderPreset(
            kind: .deepSeek,
            displayName: "DeepSeek (BYOK)",
            defaultEndpoint: "https://api.deepseek.com/v1/chat/completions",
            defaultModel: "deepseek-chat",
            requiresApiKey: true,
            suggestedModels: [
                ModelOption(id: "deepseek-chat", noteVi: "Tiết kiệm · Vừa vừa · Khuyên dùng", noteEn: "Cheapest · Balanced · Recommended"),
                ModelOption(id: "deepseek-reasoner", noteVi: "Nặng nhất · Tốn nhiều token suy luận", noteEn: "Heaviest · High reasoning token cost")
            ]
        ),
        AiProviderPreset(
            kind: .openRouter,
            displayName: "OpenRouter (BYOK)",
            defaultEndpoint: "https://openrouter.ai/api/v1/chat/completions",
            defaultModel: "openai/gpt-4o-mini",
            requiresApiKey: true,
            suggestedModels: [
                ModelOption(id: "google/gemini-2.5-flash-lite", noteVi: "Tiết kiệm nhất · Ít tốn token", noteEn: "Cheapest · Lowest token cost"),
                ModelOption(id: "deepseek/deepseek-chat-v3-0324:free", noteVi: "Miễn phí · Nhanh", noteEn: "Free · Fast"),
                ModelOption(id: "meta-llama/llama-3.3-70b-instruct:free", noteVi: "Miễn phí · Ổn định", noteEn: "Free · Reliable"),
                ModelOption(id: "openai/gpt-4o-mini", noteVi: "Vừa vừa · Khuyên dùng", noteEn: "Balanced · Recommended"),
                ModelOption(id: "google/gemini-2.5-flash", noteVi: "Vừa vừa · Nhanh", noteEn: "Balanced · Fast"),
                ModelOption(id: "anthropic/claude-3.5-haiku", noteVi: "Nhanh · Ít tốn token", noteEn: "Fast · Low token cost"),
                ModelOption(id: "anthropic/claude-3.5-sonnet", noteVi: "Mạnh nhất · Tốn nhiều token", noteEn: "Strongest · High token cost"),
                ModelOption(id: "openai/gpt-4o", noteVi: "Nặng nhất · Tốn nhiều token", noteEn: "Heaviest · High token cost")
            ]
        ),
        AiProviderPreset(
            kind: .custom,
            displayName: "Custom OpenAI-Compatible",
            defaultEndpoint: "http://localhost:1234/v1/chat/completions",
            defaultModel: "local-model",
            requiresApiKey: false,
            suggestedModels: [
                ModelOption(id: "local-model", noteVi: "Tự chọn / Custom", noteEn: "Custom Model")
            ]
        )
    ]

    public static func preset(for kind: AiProviderKind) -> AiProviderPreset {
        presets.first(where: { $0.kind == kind }) ?? presets[0]
    }

    public static var defaultConfigURL: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return appSupport.appendingPathComponent("SnapPill", isDirectory: true).appendingPathComponent("config.json")
    }

    public static func load(from url: URL? = nil) -> AppConfig {
        let target = url ?? defaultConfigURL
        guard let data = try? Data(contentsOf: target),
              let decoded = try? JSONDecoder().decode(AppConfig.self, from: data) else {
            return AppConfig()
        }
        return decoded
    }

    public static func save(_ config: AppConfig, to url: URL? = nil) {
        let target = url ?? defaultConfigURL
        let dir = target.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? encoder.encode(config) {
            try? data.write(to: target, options: .atomic)
        }
    }
}
