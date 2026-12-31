import Foundation

public enum AiClient {
    public struct AiError: LocalizedError {
        public let message: String
        public var errorDescription: String? { message }
    }

    public static func runAction(config: AppConfig, action: AiActionType, text: String, isVietnamese: Bool) async throws -> String {
        guard config.hasConfiguredAi else {
            throw AiError(message: L.aiNotConfiguredHint)
        }
        let systemPrompt = buildSystemPrompt(action: action, isVietnamese: isVietnamese, uiLang: config.language, targetTranslateLang: config.targetTranslateLanguage, customExtra: config.customSystemPrompt)
        return try await sendChatCompletion(config: config, systemPrompt: systemPrompt, userContent: text)
    }

    public static func testConnection(config: AppConfig) async throws -> String {
        guard config.hasConfiguredAi else {
            throw AiError(message: L.aiNotConfiguredHint)
        }
        return try await sendChatCompletion(config: config, systemPrompt: "Reply with exactly: OK - SnapPill AI Connected.", userContent: "Ping")
    }

    public static func fetchModels(config: AppConfig) async -> [String] {
        let endpoint = config.aiEndpoint.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !endpoint.isEmpty else { return [] }

        let modelsUrlStr: String
        if endpoint.lowercased().hasSuffix("/chat/completions") {
            modelsUrlStr = String(endpoint.dropLast("/chat/completions".count)) + "/models"
        } else {
            modelsUrlStr = endpoint.trimmingCharacters(in: CharacterSet(charactersIn: "/")) + "/models"
        }

        guard let url = URL(string: modelsUrlStr) else { return [] }
        var req = URLRequest(url: url, timeoutInterval: 15)
        let key = config.aiApiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if !key.isEmpty {
            req.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        }

        guard let (data, resp) = try? await URLSession.shared.data(for: req),
              let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let arr = root["data"] as? [[String: Any]] else {
            return []
        }

        var result: [String] = []
        var seen: Set<String> = []
        for item in arr {
            guard var id = item["id"] as? String else { continue }
            if id.lowercased().hasPrefix("models/") {
                id = String(id.dropFirst("models/".count))
            }
            let lower = id.lowercased()
            if !id.isEmpty && isLikelyChatModel(lower) && !seen.contains(lower) {
                seen.insert(lower)
                result.append(id)
                if result.count >= 60 { break }
            }
        }
        return result
    }

    private static func isLikelyChatModel(_ lower: String) -> Bool {
        let markers = ["-tts", "-image", "imagen", "veo", "embedding", "whisper", "transcribe", "audio", "moderation", "dall-e", "nano-banana"]
        return !markers.contains(where: { lower.contains($0) })
    }

    private static func buildSystemPrompt(action: AiActionType, isVietnamese: Bool, uiLang: AppLanguage, targetTranslateLang: String, customExtra: String) -> String {
        let uiOut = uiLang == .vietnamese ? "Vietnamese" : "English"
        var core: String
        switch action {
        case .translate:
            let pref = targetTranslateLang.trimmingCharacters(in: .whitespacesAndNewlines)
            if pref.isEmpty || pref.caseInsensitiveCompare("auto") == .orderedSame {
                core = isVietnamese
                    ? "Translate the user's Vietnamese text into natural, idiomatic English. Return ONLY the translated text."
                    : "Translate the user's text into natural, clear Vietnamese. Return ONLY the translated text."
            } else {
                let opt = ConfigManager.translateLanguage(for: pref)
                core = "Translate the user's text into natural, idiomatic \(opt.englishPromptName). Return ONLY the translated text."
            }
        case .summarize:
            core = "Summarize the user's text concisely in \(uiOut) using 2-4 crisp bullet points. Return ONLY the summary."
        case .fixGrammar:
            core = "Fix spelling, grammar, and punctuation while preserving the original language and tone. Return ONLY the corrected text."
        case .rewriteProfessional:
            core = "Rewrite the text to be clearer, more polished, and natural in its original language. Return ONLY the rewritten text."
        case .explain:
            core = "Explain the selected text (or code snippet/term) clearly and concisely in \(uiOut) in 2-5 sentences."
        }
        let extra = customExtra.trimmingCharacters(in: .whitespacesAndNewlines)
        if !extra.isEmpty { core += "\nAdditional preference: \(extra)" }
        return core
    }

    private static func sendChatCompletion(config: AppConfig, systemPrompt: String, userContent: String) async throws -> String {
        let endpoint = config.aiEndpoint.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: endpoint) else {
            throw AiError(message: "Invalid endpoint URL.")
        }

        let payload: [String: Any] = [
            "model": config.aiModel.trimmingCharacters(in: .whitespacesAndNewlines),
            "temperature": 0.2,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": userContent]
            ]
        ]

        var req = URLRequest(url: url, timeoutInterval: 45)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let key = config.aiApiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if !key.isEmpty {
            req.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        }
        if config.aiProvider == .openRouter {
            req.setValue("https://github.com/hoangquocviet-dev/snappill", forHTTPHeaderField: "HTTP-Referer")
            req.setValue("SnapPill", forHTTPHeaderField: "X-Title")
        }
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let data: Data
        let resp: URLResponse
        do {
            (data, resp) = try await URLSession.shared.data(for: req)
        } catch {
            if endpoint.lowercased().contains("localhost") || endpoint.contains("127.0.0.1") {
                throw AiError(message: L.t(
                    "Chưa bật Ollama trên máy (localhost:11434).\nHãy mở Ollama, hoặc bấm nút Cài đặt bên dưới để nhập API key cá nhân (Google Gemini / OpenRouter / OpenAI / DeepSeek).",
                    "Local Ollama is not running (localhost:11434).\nStart Ollama, or click Settings below to add your own API key (Gemini / OpenRouter / OpenAI / DeepSeek)."
                ))
            }
            throw AiError(message: error.localizedDescription)
        }

        let body = String(data: data, encoding: .utf8) ?? ""
        if let http = resp as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            let snippet = body.count > 260 ? String(body.prefix(260)) + "..." : body
            throw AiError(message: "AI API (\(http.statusCode)): \(snippet)")
        }

        if let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let choices = root["choices"] as? [[String: Any]],
           let msg = choices.first?["message"] as? [String: Any],
           let content = msg["content"] as? String {
            return content.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        throw AiError(message: "Unexpected AI response format.")
    }
}
