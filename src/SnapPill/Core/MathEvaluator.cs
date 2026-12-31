using System.Globalization;

namespace SnapPill.Core;

/// <summary>
/// Safe recursive-descent arithmetic expression evaluator (no dynamic code execution).
/// Supports +, -, *, /, %, ^, parentheses, decimal numbers, and thousands separators.
/// </summary>
public static class MathEvaluator
{
    public static bool TryEvaluate(string input, out double result)
    {
        result = 0;
        if (string.IsNullOrWhiteSpace(input))
            return false;

        string expr = input.Trim();
        // Strip leading/trailing '=' if user selected "2 + 2 ="
        expr = expr.TrimEnd('=').Trim();

        // Normalize common unicode math symbols
        expr = expr.Replace('×', '*')
                   .Replace('÷', '/')
                   .Replace('−', '-')
                   .Replace('–', '-')
                   .Replace(" ", "");

        // Must contain at least one arithmetic operator so plain numbers like "2026" aren't treated as math
        if (!expr.Any(c => c is '+' or '-' or '*' or '/' or '^' or '%'))
            return false;

        // Avoid matching dates like 2026-12-31 or phone numbers like 090-123-4567
        if (LooksLikeDateOrPhone(input.Trim()))
            return false;

        // Normalize thousands commas (e.g., 125,000 * 3 -> 125000*3) when commas group 3 digits
        expr = NormalizeThousandsSeparators(expr);

        // Reject any unexpected characters
        if (expr.Length > 120 || expr.Any(c => !char.IsDigit(c) && c is not ('.' or '+' or '-' or '*' or '/' or '^' or '%' or '(' or ')')))
            return false;

        try
        {
            var parser = new Parser(expr);
            double value = parser.ParseExpression();
            if (!parser.IsAtEnd || double.IsNaN(value) || double.IsInfinity(value))
                return false;

            result = value;
            return true;
        }
        catch
        {
            return false;
        }
    }

    public static string FormatNumber(double value)
    {
        if (Math.Abs(value - Math.Round(value)) < 1e-9 && Math.Abs(value) < 1e15)
        {
            return ((long)Math.Round(value)).ToString("N0", CultureInfo.InvariantCulture);
        }

        double rounded = Math.Round(value, 6);
        string formatted = rounded.ToString("#,##0.######", CultureInfo.InvariantCulture);
        return formatted;
    }

    private static bool LooksLikeDateOrPhone(string raw)
    {
        // ISO date: 2026-12-31 or 31/12/2026
        if (System.Text.RegularExpressions.Regex.IsMatch(raw, @"^\d{4}[-/]\d{1,2}[-/]\d{1,2}$"))
            return true;
        if (System.Text.RegularExpressions.Regex.IsMatch(raw, @"^\d{1,2}[-/]\d{1,2}[-/]\d{2,4}$"))
            return true;
        // Phone / ID with dashes: 0912-345-678 or 123-456-7890
        if (System.Text.RegularExpressions.Regex.IsMatch(raw, @"^0\d{2,3}-\d{3,4}-\d{3,4}$"))
            return true;
        return false;
    }

    private static string NormalizeThousandsSeparators(string expr)
    {
        // Replace commas that are followed by exactly 3 digits (and not another digit)
        return System.Text.RegularExpressions.Regex.Replace(expr, @"(?<=\d),(?=\d{3}(?!\d))", "");
    }

    private ref struct Parser
    {
        private readonly string _text;
        private int _pos;

        public Parser(string text)
        {
            _text = text;
            _pos = 0;
        }

        public bool IsAtEnd => _pos >= _text.Length;

        public double ParseExpression()
        {
            double left = ParseTerm();
            while (!IsAtEnd && (_text[_pos] == '+' || _text[_pos] == '-'))
            {
                char op = _text[_pos++];
                double right = ParseTerm();
                left = op == '+' ? left + right : left - right;
            }
            return left;
        }

        private double ParseTerm()
        {
            double left = ParsePower();
            while (!IsAtEnd && (_text[_pos] == '*' || _text[_pos] == '/' || _text[_pos] == '%'))
            {
                char op = _text[_pos++];
                double right = ParsePower();
                if (op == '*') left *= right;
                else if (op == '/')
                {
                    if (Math.Abs(right) < 1e-15) throw new DivideByZeroException();
                    left /= right;
                }
                else
                {
                    if (Math.Abs(right) < 1e-15) throw new DivideByZeroException();
                    left %= right;
                }
            }
            return left;
        }

        private double ParsePower()
        {
            double baseVal = ParseUnary();
            if (!IsAtEnd && _text[_pos] == '^')
            {
                _pos++;
                double exp = ParsePower();
                return Math.Pow(baseVal, exp);
            }
            return baseVal;
        }

        private double ParseUnary()
        {
            if (!IsAtEnd && _text[_pos] == '+')
            {
                _pos++;
                return ParseUnary();
            }
            if (!IsAtEnd && _text[_pos] == '-')
            {
                _pos++;
                return -ParseUnary();
            }
            return ParsePrimary();
        }

        private double ParsePrimary()
        {
            if (IsAtEnd) throw new FormatException("Unexpected end");

            if (_text[_pos] == '(')
            {
                _pos++;
                double val = ParseExpression();
                if (IsAtEnd || _text[_pos] != ')')
                    throw new FormatException("Missing ')'");
                _pos++;
                return val;
            }

            int start = _pos;
            bool hasDot = false;
            while (!IsAtEnd && (char.IsDigit(_text[_pos]) || (_text[_pos] == '.' && !hasDot)))
            {
                if (_text[_pos] == '.') hasDot = true;
                _pos++;
            }

            if (_pos == start)
                throw new FormatException("Expected number");

            string token = _text[start.._pos];
            return double.Parse(token, CultureInfo.InvariantCulture);
        }
    }
}
