import Foundation

/// Safe recursive-descent arithmetic evaluator supporting +, -, *, /, ^, %, parentheses, and comma decimals.
/// Never crashes on arbitrary user input (unlike NSExpression).
public enum QuickMathEvaluator {
    public static func evaluate(_ rawInput: String) -> Double? {
        let normalized = rawInput
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
            .replacingOccurrences(of: "×", with: "*")
            .replacingOccurrences(of: "÷", with: "/")
            .replacingOccurrences(of: "−", with: "-")
            .replacingOccurrences(of: " ", with: "")

        guard !normalized.isEmpty else { return nil }
        // Require at least one binary/postfix math operator so plain numbers don't trigger calculator row
        let operators = CharacterSet(charactersIn: "+-*/^%")
        guard normalized.unicodeScalars.contains(where: { operators.contains($0) }) else {
            return nil
        }

        var parser = Parser(chars: Array(normalized))
        guard let value = parser.parseExpression(), parser.isAtEnd, value.isFinite else {
            return nil
        }
        return value
    }

    public static func format(_ value: Double) -> String {
        if value == 0 { return "0" }
        let absVal = abs(value)
        if absVal >= 1_000_000_000 || absVal < 0.000001 {
            return String(format: "%.6g", value)
        }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 6
        formatter.minimumFractionDigits = 0
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.string(from: NSNumber(value: value)) ?? String(format: "%.4f", value)
    }

    private struct Parser {
        let chars: [Character]
        var index: Int = 0

        var isAtEnd: Bool { index >= chars.count }
        var current: Character? { isAtEnd ? nil : chars[index] }

        mutating func parseExpression() -> Double? {
            guard var left = parseTerm() else { return nil }
            while let ch = current, ch == "+" || ch == "-" {
                index += 1
                guard let right = parseTerm() else { return nil }
                left = (ch == "+") ? (left + right) : (left - right)
            }
            return left
        }

        mutating func parseTerm() -> Double? {
            guard var left = parsePower() else { return nil }
            while let ch = current, ch == "*" || ch == "/" {
                index += 1
                guard let right = parsePower() else { return nil }
                if ch == "/" {
                    guard right != 0 else { return nil }
                    left /= right
                } else {
                    left *= right
                }
            }
            return left
        }

        mutating func parsePower() -> Double? {
            guard let base = parseUnary() else { return nil }
            if current == "^" {
                index += 1
                guard let exponent = parsePower() else { return nil }
                return pow(base, exponent)
            }
            return base
        }

        mutating func parseUnary() -> Double? {
            if current == "+" {
                index += 1
                return parseUnary()
            }
            if current == "-" {
                index += 1
                guard let v = parseUnary() else { return nil }
                return -v
            }
            return parsePostfix()
        }

        mutating func parsePostfix() -> Double? {
            guard var value = parsePrimary() else { return nil }
            while current == "%" {
                index += 1
                value /= 100.0
            }
            return value
        }

        mutating func parsePrimary() -> Double? {
            if current == "(" {
                index += 1
                guard let inner = parseExpression(), current == ")" else { return nil }
                index += 1
                return inner
            }
            return parseNumber()
        }

        mutating func parseNumber() -> Double? {
            let start = index
            var seenDot = false
            while let ch = current {
                if ch.isNumber {
                    index += 1
                } else if ch == "." && !seenDot {
                    seenDot = true
                    index += 1
                } else {
                    break
                }
            }
            guard index > start else { return nil }
            let raw = String(chars[start..<index])
            return Double(raw)
        }
    }
}
