import Foundation

public enum MathEvaluator {
    public static func tryEvaluate(_ input: String) -> Double? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if looksLikeDateOrPhone(trimmed) { return nil }

        var expr = trimmed
        while expr.hasSuffix("=") { expr.removeLast() }
        expr = expr.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "×", with: "*")
            .replacingOccurrences(of: "÷", with: "/")
            .replacingOccurrences(of: "−", with: "-")
            .replacingOccurrences(of: "–", with: "-")
            .replacingOccurrences(of: " ", with: "")

        let ops: Set<Character> = ["+", "-", "*", "/", "^", "%"]
        guard expr.contains(where: { ops.contains($0) }) else { return nil }

        expr = normalizeThousandsSeparators(expr)
        guard expr.count <= 120 else { return nil }

        let allowed: Set<Character> = Set("0123456789.+-*/^%()")
        guard expr.allSatisfy({ allowed.contains($0) }) else { return nil }

        var parser = Parser(Array(expr))
        guard let value = try? parser.parseExpression(),
              parser.isAtEnd,
              value.isFinite else {
            return nil
        }
        return value
    }

    public static func formatNumber(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = true
        formatter.groupingSeparator = ","
        formatter.decimalSeparator = "."
        if abs(value - value.rounded()) < 1e-9 && abs(value) < 1e15 {
            formatter.maximumFractionDigits = 0
            return formatter.string(from: NSNumber(value: Int64(value.rounded()))) ?? "\(Int64(value.rounded()))"
        }
        formatter.maximumFractionDigits = 6
        formatter.minimumFractionDigits = 0
        let rounded = (value * 1_000_000).rounded() / 1_000_000
        return formatter.string(from: NSNumber(value: rounded)) ?? "\(rounded)"
    }

    private static func looksLikeDateOrPhone(_ raw: String) -> Bool {
        let patterns = [
            #"^\d{4}[-/]\d{1,2}[-/]\d{1,2}$"#,
            #"^\d{1,2}[-/]\d{1,2}[-/]\d{2,4}$"#,
            #"^0\d{2,3}-\d{3,4}-\d{3,4}$"#
        ]
        for p in patterns {
            if raw.range(of: p, options: .regularExpression) != nil {
                return true
            }
        }
        return false
    }

    private static func normalizeThousandsSeparators(_ expr: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: #"(?<=\d),(?=\d{3}(?!\d))"#) else {
            return expr
        }
        let range = NSRange(expr.startIndex..., in: expr)
        return regex.stringByReplacingMatches(in: expr, range: range, withTemplate: "")
    }

    private enum ParseError: Error { case invalid, divideByZero }

    private struct Parser {
        private let chars: [Character]
        private var pos: Int = 0

        init(_ chars: [Character]) { self.chars = chars }
        var isAtEnd: Bool { pos >= chars.count }

        mutating func parseExpression() throws -> Double {
            var left = try parseTerm()
            while !isAtEnd && (chars[pos] == "+" || chars[pos] == "-") {
                let op = chars[pos]; pos += 1
                let right = try parseTerm()
                left = op == "+" ? left + right : left - right
            }
            return left
        }

        private mutating func parseTerm() throws -> Double {
            var left = try parsePower()
            while !isAtEnd && (chars[pos] == "*" || chars[pos] == "/" || chars[pos] == "%") {
                let op = chars[pos]; pos += 1
                let right = try parsePower()
                if op == "*" {
                    left *= right
                } else if op == "/" {
                    if abs(right) < 1e-15 { throw ParseError.divideByZero }
                    left /= right
                } else {
                    if abs(right) < 1e-15 { throw ParseError.divideByZero }
                    left = left.truncatingRemainder(dividingBy: right)
                }
            }
            return left
        }

        private mutating func parsePower() throws -> Double {
            let base = try parseUnary()
            if !isAtEnd && chars[pos] == "^" {
                pos += 1
                let exp = try parsePower()
                return pow(base, exp)
            }
            return base
        }

        private mutating func parseUnary() throws -> Double {
            if !isAtEnd && chars[pos] == "+" {
                pos += 1
                return try parseUnary()
            }
            if !isAtEnd && chars[pos] == "-" {
                pos += 1
                return -(try parseUnary())
            }
            return try parsePrimary()
        }

        private mutating func parsePrimary() throws -> Double {
            guard !isAtEnd else { throw ParseError.invalid }
            if chars[pos] == "(" {
                pos += 1
                let val = try parseExpression()
                guard !isAtEnd && chars[pos] == ")" else { throw ParseError.invalid }
                pos += 1
                return val
            }

            let start = pos
            var hasDot = false
            while !isAtEnd && (chars[pos].isNumber || (chars[pos] == "." && !hasDot)) {
                if chars[pos] == "." { hasDot = true }
                pos += 1
            }
            guard pos > start, let num = Double(String(chars[start..<pos])) else {
                throw ParseError.invalid
            }
            return num
        }
    }
}
