import Foundation

public enum SmartTextAnalyzer {
    private static let ratesToVnd: [String: Double] = [
        "usd": 25450, "$": 25450,
        "eur": 27500, "€": 27500,
        "gbp": 32200, "£": 32200,
        "jpy": 165, "¥": 165,
        "krw": 18.2, "₩": 18.2,
        "cny": 3520, "rmb": 3520,
        "sgd": 19000, "aud": 16500
    ]

    private static let vietnameseDiacritics: Set<Character> = Set(
        "ăâđêôơưàáảãạằắẳẵặầấẩẫậèéẻẽẹềếểễệìíỉĩịòóỏõọồốổỗộờớởỡợùúủũụừứửữựỳýỷỹỵ" +
        "ĂÂĐÊÔƠƯÀÁẢÃẠẰẮẲẴẶẦẤẨẪẬÈÉẺẼẸỀẾỂỄỆÌÍỈĨỊÒÓỎÕỌỒỐỔỖỘỜỚỞỠỢÙÚỦŨỤỪỨỬỮỰỲÝỶỸỴ"
    )

    public static func analyze(_ rawText: String) -> SmartAnalysisResult {
        let trimmed = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        let clean = collapseWhitespace(trimmed)
        let (isUrl, normalizedUrl) = detectUrl(trimmed)
        let isEmail = !isUrl && matches(trimmed, pattern: #"^[^@\s]+@[^@\s]+\.[^@\s]+$"#)
        let isVi = detectVietnamese(trimmed)
        let looksLikeCode = detectCode(trimmed)

        let chip = tryDetectColor(trimmed)
            ?? tryDetectCurrency(trimmed)
            ?? tryDetectUnit(trimmed)
            ?? tryDetectMath(trimmed)

        return SmartAnalysisResult(
            originalText: rawText,
            cleanText: clean,
            isUrl: isUrl,
            normalizedUrl: normalizedUrl,
            isEmail: isEmail,
            isVietnamese: isVi,
            looksLikeCode: looksLikeCode,
            instantChip: chip
        )
    }

    public static func collapseWhitespace(_ text: String) -> String {
        guard !text.isEmpty else { return "" }
        let normalized = text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        let lines = normalized.components(separatedBy: "\n").map { line -> String in
            let t = line.trimmingCharacters(in: .whitespaces)
            return t.replacingOccurrences(of: #"[ \t]{2,}"#, with: " ", options: .regularExpression)
        }
        return lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func detectUrl(_ text: String) -> (Bool, String?) {
        guard !text.contains(" "), !text.contains("\n"), text.count <= 2048 else { return (false, nil) }
        if let url = URL(string: text), let scheme = url.scheme?.lowercased(), (scheme == "http" || scheme == "https"), url.host != nil {
            return (true, url.absoluteString)
        }
        if matches(text, pattern: #"^(?:www\.)?[a-zA-Z0-9-]{2,}\.(?:com|net|org|io|dev|app|vn|ai|me|co|edu|gov)(?:/[^\s]*)?$"#, caseInsensitive: true) {
            return (true, "https://" + text)
        }
        return (false, nil)
    }

    private static func detectVietnamese(_ text: String) -> Bool {
        var viChars = 0
        var letters = 0
        for c in text where c.isLetter {
            letters += 1
            if vietnameseDiacritics.contains(c) { viChars += 1 }
        }
        return viChars >= 2 || (letters > 0 && letters <= 12 && viChars >= 1)
    }

    private static func detectCode(_ text: String) -> Bool {
        guard text.count >= 10 else { return false }
        var hits = 0
        if text.contains("=>") || text.contains("->") || text.contains("==") { hits += 1 }
        if text.contains("{") && text.contains("}") { hits += 1 }
        if text.contains("();") || text.contains("const ") || text.contains("func ") ||
           text.contains("def ") || text.contains("function ") || text.contains("public ") || text.contains("import ") { hits += 1 }
        if text.contains("</") && text.contains(">") { hits += 1 }
        return hits >= 2
    }

    private static func tryDetectColor(_ text: String) -> SmartChipInfo? {
        if let g = captureGroups(text, pattern: #"^#([0-9a-fA-F]{3}|[0-9a-fA-F]{6})$"#), g.count == 2 {
            var hex = g[1].uppercased()
            if hex.count == 3 {
                hex = hex.map { "\($0)\($0)" }.joined()
            }
            if let num = Int(hex, radix: 16) {
                let r = (num >> 16) & 0xFF
                let gVal = (num >> 8) & 0xFF
                let b = num & 0xFF
                let rgb = "rgb(\(r), \(gVal), \(b))"
                return SmartChipInfo(label: "#\(hex) · \(rgb)", copyValue: rgb, hexColorPreview: "#\(hex)", tooltip: "Click to copy RGB")
            }
        }

        if let g = captureGroups(text, pattern: #"^rgb\(\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})\s*\)$"#, caseInsensitive: true),
           g.count == 4,
           let r = Int(g[1]), let gVal = Int(g[2]), let b = Int(g[3]),
           r <= 255, gVal <= 255, b <= 255 {
            let hex = String(format: "#%02X%02X%02X", r, gVal, b)
            return SmartChipInfo(label: hex, copyValue: hex, hexColorPreview: hex, tooltip: "Click to copy HEX")
        }
        return nil
    }

    private static func tryDetectCurrency(_ text: String) -> SmartChipInfo? {
        guard text.count <= 40 else { return nil }

        // Prefix: $29.99, €19, ¥5000
        if let g = captureGroups(text, pattern: #"^([$€£¥₩])\s*([0-9][0-9,]*(?:\.[0-9]+)?)$"#),
           g.count == 3,
           let rate = ratesToVnd[g[1].lowercased()],
           let amount = parseAmount(g[2]) {
            return buildVndChip(amount * rate)
        }

        // Suffix: 2347$, 2347 $, 50€, 249 USD, 5000 JPY
        if let g = captureGroups(text, pattern: #"^([0-9][0-9,]*(?:\.[0-9]+)?)\s*(USD|EUR|GBP|JPY|KRW|CNY|RMB|SGD|AUD|[$€£¥₩])$"#, caseInsensitive: true),
           g.count == 3,
           let rate = ratesToVnd[g[2].lowercased()],
           let amount = parseAmount(g[1]) {
            return buildVndChip(amount * rate)
        }

        // VND -> USD: 500k, 500,000 VND, 1.5tr
        if let g = captureGroups(text, pattern: #"^([0-9][0-9,]*(?:\.[0-9]+)?)\s*(vnd|vnđ|đ|k|tr|triệu)$"#, caseInsensitive: true),
           g.count == 3,
           var vnd = parseAmount(g[1]) {
            let unit = g[2].lowercased()
            if unit == "k" { vnd *= 1_000 }
            else if unit == "tr" || unit == "triệu" { vnd *= 1_000_000 }
            let usd = vnd / (ratesToVnd["usd"] ?? 25450)
            let formatted = String(format: "$%.2f", usd)
            return SmartChipInfo(label: "≈ \(formatted)", copyValue: formatted, tooltip: "Approximate USD (click to copy)")
        }

        return nil
    }

    private static func buildVndChip(_ vnd: Double) -> SmartChipInfo {
        let formatted = MathEvaluator.formatNumber(vnd.rounded())
        return SmartChipInfo(label: "≈ \(formatted) ₫", copyValue: "\(formatted) VND", tooltip: "Approximate VND (click to copy)")
    }

    private static func tryDetectUnit(_ text: String) -> SmartChipInfo? {
        guard text.count <= 32,
              let g = captureGroups(text, pattern: #"^([0-9][0-9,]*(?:\.[0-9]+)?)\s*(inches|inch|in|feet|ft|miles|mile|mi|lbs|lb|oz|°f)$"#, caseInsensitive: true),
              g.count == 3,
              let val = parseAmount(g[1]) else {
            return nil
        }

        let unit = g[2].lowercased()
        let fmt: (Double) -> String = { v in
            let r = (v * 100).rounded() / 100
            return MathEvaluator.formatNumber(r)
        }

        switch unit {
        case "inch", "inches", "in":
            let s = "\(fmt(val * 2.54)) cm"
            return SmartChipInfo(label: "= \(s)", copyValue: s)
        case "ft", "feet":
            let s = "\(fmt(val * 0.3048)) m"
            return SmartChipInfo(label: "= \(s)", copyValue: s)
        case "mi", "mile", "miles":
            let s = "\(fmt(val * 1.60934)) km"
            return SmartChipInfo(label: "= \(s)", copyValue: s)
        case "lb", "lbs":
            let s = "\(fmt(val * 0.453592)) kg"
            return SmartChipInfo(label: "= \(s)", copyValue: s)
        case "oz":
            let s = "\(fmt(val * 28.3495)) g"
            return SmartChipInfo(label: "= \(s)", copyValue: s)
        case "°f":
            let s = "\(fmt((val - 32) * 5 / 9)) °C"
            return SmartChipInfo(label: "= \(s)", copyValue: s)
        default:
            return nil
        }
    }

    private static func tryDetectMath(_ text: String) -> SmartChipInfo? {
        guard let val = MathEvaluator.tryEvaluate(text) else { return nil }
        let formatted = MathEvaluator.formatNumber(val)
        return SmartChipInfo(label: "= \(formatted)", copyValue: formatted, tooltip: "Click to copy result")
    }

    private static func parseAmount(_ raw: String) -> Double? {
        let cleaned = raw.replacingOccurrences(of: ",", with: "").replacingOccurrences(of: " ", with: "")
        guard let val = Double(cleaned), val > 0 else { return nil }
        return val
    }

    private static func matches(_ text: String, pattern: String, caseInsensitive: Bool = false) -> Bool {
        captureGroups(text, pattern: pattern, caseInsensitive: caseInsensitive) != nil
    }

    private static func captureGroups(_ text: String, pattern: String, caseInsensitive: Bool = false) -> [String]? {
        let options: NSRegularExpression.Options = caseInsensitive ? [.caseInsensitive] : []
        guard let regex = try? NSRegularExpression(pattern: pattern, options: options) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: range) else { return nil }
        var results: [String] = []
        for idx in 0..<match.numberOfRanges {
            let r = match.range(at: idx)
            if r.location != NSNotFound, let swiftRange = Range(r, in: text) {
                results.append(String(text[swiftRange]))
            } else {
                results.append("")
            }
        }
        return results
    }
}
