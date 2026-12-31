import Foundation

/// A number with its unit, such as `1.5rem`, and the arithmetic of `calc()`.
struct CSSNumber: Equatable {
    var value: Double
    var unit: String

    init(_ value: Double, _ unit: String = "") {
        self.value = value
        self.unit = unit
    }

    init?(_ text: some StringProtocol) {
        // Most text isn't a number, which the first character tells.
        guard let first = text.utf8.first, Self.isNumberPart(first) else { return nil }
        let end = text.utf8.firstIndex { !Self.isNumberPart($0) } ?? text.endIndex
        guard let value = Double(text[..<end]), text[end...].allSatisfy({ $0.isLetter || $0 == "%" }) else { return nil }
        self.init(value, String(text[end...]))
    }

    private static func isNumberPart(_ byte: UInt8) -> Bool { UInt8(ascii: "0")...UInt8(ascii: "9") ~= byte || ".-+".utf8.contains(byte) }

    /// With four digits after the point at most.
    var text: String { Self.digits(value, scale: 1e4) + unit }

    /// All digits that matter, without `.0`.
    static func digits(_ value: Double, scale: Double) -> String {
        let rounded = (value * scale).rounded(.toNearestOrEven) / scale
        return rounded == rounded.rounded() && abs(rounded) < 1e15 ? String(Int(rounded)) : String(rounded)
    }

    /// What `calc()` gives. Nil when it needs something only the browser knows.
    static func calculate(_ expression: String) -> CSSNumber? {
        var parts = tokens(of: expression)[...]
        let result = sum(&parts)
        return parts.isEmpty ? result : nil
    }

    // MARK: Arithmetic

    private static func sum(_ parts: inout ArraySlice<String>) -> CSSNumber? {
        guard var result = product(&parts) else { return nil }
        while let sign = parts.first, sign == "+" || sign == "-" {
            parts.removeFirst()
            guard let next = product(&parts), next.unit == result.unit else { return nil }
            result.value += sign == "+" ? next.value : -next.value
        }
        return result
    }

    private static func product(_ parts: inout ArraySlice<String>) -> CSSNumber? {
        guard var result = operand(&parts) else { return nil }
        while let sign = parts.first, sign == "*" || sign == "/" {
            parts.removeFirst()
            guard let next = operand(&parts), let combined = sign == "*" ? result.times(next) : result.divided(by: next) else { return nil }
            result = combined
        }
        return result
    }

    private static func operand(_ parts: inout ArraySlice<String>) -> CSSNumber? {
        guard let part = parts.popFirst() else { return nil }
        guard part == "(" else { return CSSNumber(part) }
        let result = sum(&parts)
        return parts.popFirst() == ")" ? result : nil
    }

    private func times(_ other: CSSNumber) -> CSSNumber? {
        unit.isEmpty || other.unit.isEmpty ? CSSNumber(value * other.value, unit + other.unit) : nil
    }

    private func divided(by other: CSSNumber) -> CSSNumber? {
        guard other.value != 0, other.unit.isEmpty || unit == other.unit else { return nil }
        return CSSNumber(value / other.value, other.unit.isEmpty ? unit : "")
    }

    private static func tokens(of expression: String) -> [String] {
        expression.replacing("calc(", with: "(").replacing("(", with: " ( ").replacing(")", with: " ) ")
            .split(separator: " ").map(String.init)
    }
}
