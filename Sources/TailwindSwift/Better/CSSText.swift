import Foundation

/// Rewrites CSS values so two that mean the same also read the same.
enum CSSText {
    // MARK: Class names

    /// Class names have underscores where CSS has spaces.
    static func spaced(_ text: String) -> String {
        guard text.contains("_"), !text.contains("url(") else { return text }
        return text.replacing("\\_", with: "\u{0}").replacing("_", with: " ").replacing("\u{0}", with: "_")
    }

    /// The shortest way to write a value in a class name.
    static func inBrackets(_ text: String) -> String {
        tight(text).replacing("_", with: text.contains("url(") || text.contains("--") ? "_" : "\\_").replacing(" ", with: "_")
    }

    // MARK: Meaning

    /// The same for `1rem`, `16px` and `calc(8px * 2)`. Theme variables have to be filled in already.
    static func meaning(_ value: String) -> String {
        if let number = CSSNumber(value) { return number.inBaseUnit.exact }
        // Tailwind doesn't work out fractions such as `1 / 2 * 100%`.
        guard !value.hasSuffix(" * 100%)") else { return value }
        let spaced = value.contains("calc(") ? withSpaces(value) : value
        return tight(calculated(words(of: spaced).map(comparable).joined()))
    }

    private static func comparable(_ word: Substring) -> String {
        CSSNumber(word)?.inBaseUnit.exact ?? (word.hasPrefix("#") ? word.lowercased() : String(word))
    }

    /// With the arithmetic done where that is possible.
    static func calculated(_ value: String) -> String {
        CSSFunction.replacingCalculations(in: value) { CSSNumber.calculate(withSpaces($0))?.exact }
    }

    /// Without the spaces that change nothing.
    static func tight(_ text: String) -> String {
        guard text.contains(" ") else { return text }
        // Most values have neither, and looking for a pattern takes a while.
        let text = text.contains { $0 == "," || $0 == "/" } ? text.replacing(/\s*([,\/])\s*/) { $0.1 } : text
        return text.contains("calc(") ? text.replacing(/\s([-+*])\s/) { $0.1 } : text
    }

    /// `calc(1rem*2)` can be written without spaces in a class name.
    private static func withSpaces(_ expression: String) -> String {
        expression.replacing(/([\w%)])\s*([-+*\/])\s*(?=[-\w.(])/) { "\($0.1) \($0.2) " }
    }

    /// Numbers and names, and what is between them.
    private static func words(of text: String) -> [Substring] {
        var words: [Substring] = []
        var start = text.startIndex
        for index in text.indices where " ,/()*+".contains(text[index]) {
            words += [text[start..<index], text[index...index]]
            start = text.index(after: index)
        }
        return words + [text[start...]]
    }
}

extension CSSNumber {
    /// All digits, without a unit for zero.
    var exact: String {
        guard value != 0 else { return ["%", "deg", "s", "fr"].contains(unit) ? "0" + unit : "0" }
        let rounded = (value * 1e8).rounded() / 1e8
        return (rounded == rounded.rounded() && abs(rounded) < 1e15 ? String(Int(rounded)) : String(rounded)) + unit
    }

    /// Lengths in pixels, angles in degrees and times in seconds.
    var inBaseUnit: CSSNumber {
        switch unit {
        case "rem": CSSNumber(value * 16, "px")
        case "pt": CSSNumber(value * 96 / 72, "px")
        case "in": CSSNumber(value * 96, "px")
        case "ms": CSSNumber(value / 1000, "s")
        case "turn": CSSNumber(value * 360, "deg")
        default: self
        }
    }
}
