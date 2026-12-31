import Foundation

public enum FreeTranslator {
    public struct TranslationResult {
        public let translatedText: String
        public let directionLabel: String
    }

    public enum TranslationError: LocalizedError {
        case unavailable
        public var errorDescription: String? {
            L.t(
                "Không thể kết nối dịch vụ dịch miễn phí. Kiểm tra mạng hoặc bật AI BYOK trong Cài đặt.",
                "Could not reach free translation service. Check your internet or configure BYOK AI in Settings."
            )
        }
    }

    public static func translateAuto(text: String, looksVietnamese: Bool, targetPreference: String = "auto") async throws -> TranslationResult {
        let trimmedPref = targetPreference.trimmingCharacters(in: .whitespacesAndNewlines)
        let targetLang: String
        let dirLabel: String
        let sourceHint = looksVietnamese ? "vi" : "en"

        if trimmedPref.isEmpty || trimmedPref.caseInsensitiveCompare("auto") == .orderedSame {
            targetLang = looksVietnamese ? "en" : "vi"
            dirLabel = looksVietnamese ? "VI → EN" : "AUTO → VI"
        } else {
            targetLang = trimmedPref
            dirLabel = "AUTO → \(trimmedPref.uppercased())"
        }

        if let gtx = await tryGoogleGtx(text: text, targetLang: targetLang), !gtx.isEmpty {
            return TranslationResult(translatedText: gtx.trimmingCharacters(in: .whitespacesAndNewlines), directionLabel: dirLabel)
        }
        if let mm = await tryMyMemory(text: text, sourceLang: sourceHint, targetLang: targetLang), !mm.isEmpty {
            return TranslationResult(translatedText: mm.trimmingCharacters(in: .whitespacesAndNewlines), directionLabel: dirLabel)
        }
        throw TranslationError.unavailable
    }

    private static func tryGoogleGtx(text: String, targetLang: String) async -> String? {
        guard let encoded = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=\(targetLang)&dt=t&q=\(encoded)") else {
            return nil
        }
        var req = URLRequest(url: url, timeoutInterval: 10)
        req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")

        guard let (data, resp) = try? await URLSession.shared.data(for: req),
              let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode),
              let root = try? JSONSerialization.jsonObject(with: data) as? [Any],
              let segments = root.first as? [Any] else {
            return nil
        }

        var output = ""
        for item in segments {
            if let arr = item as? [Any], let piece = arr.first as? String {
                output += piece
            }
        }
        return output
    }

    private static func tryMyMemory(text: String, sourceLang: String, targetLang: String) async -> String? {
        guard text.count <= 500,
              let encoded = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://api.mymemory.translated.net/get?q=\(encoded)&langpair=\(sourceLang)|\(targetLang)") else {
            return nil
        }
        guard let (data, resp) = try? await URLSession.shared.data(from: url),
              let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let responseData = root["responseData"] as? [String: Any],
              let translated = responseData["translatedText"] as? String else {
            return nil
        }
        return translated
    }
}
