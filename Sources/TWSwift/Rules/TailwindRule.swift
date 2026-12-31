import Foundation

/// A line of `TailwindClasses.txt`: one class, or a group of classes such as `p-*`, and the CSS they make.
struct TailwindRule {
    /// The class, or what a class of the group starts with.
    let name: String
    /// What can come after the name. Empty for a single class.
    let values: [Value]
    /// `{}` stands for the value.
    let css: String
    let isNegative: Bool
    /// The CSS for a value in brackets, which comes with a unit of its own.
    let writtenCSS: String
    /// Font sizes come with a line height.
    let isFontSize: Bool

    init(name: String, values: [Value], css: String, isNegative: Bool) {
        self.name = name
        self.values = values
        self.css = css
        self.isNegative = isNegative
        isFontSize = css.contains("{line-height}")
        writtenCSS = values.isEmpty ? css : Self.withoutUnits(css)
    }

    private static func withoutUnits(_ css: String) -> String {
        let css = ["{}px", "{}%", "{}ms", "{}deg", "repeat({}, minmax(0, 1fr))"].reduce(css) { $0.replacingOccurrences(of: $1, with: "{}") }
        return css.replacingOccurrences(of: "; line-height: {line-height}", with: "")
    }

    enum Value {
        case word(name: String, css: String)
        /// The spacing scale: any multiple of a quarter.
        case spacing
        case fraction
        /// Any two numbers, such as `3/4`.
        case ratio
        /// From the theme, such as `color` or `radius`.
        case theme(String)
    }

    /// Whole numbers that aren't in the list work too, such as `z-60`.
    var takesNumbers: Bool {
        values.contains { if case .word(let name, _) = $0 { Int(name) != nil } else { false } }
    }

    static let all: [TailwindRule] = Bundle.module.lines(of: "TailwindClasses").flatMap(rules)

    /// `±` makes a second group for negative values.
    private static func rules(of line: Substring) -> [TailwindRule] {
        let parts = line.split(separator: " | ").map(String.init)
        guard parts.count == 3 else { return [TailwindRule(name: parts[0], values: [], css: parts[1], isNegative: false)] }
        let values = parts[1].split(separator: "; ").flatMap(values)
        let start = String(parts[0].dropLast())
        guard start.hasPrefix("±") else { return [TailwindRule(name: start, values: values, css: parts[2], isNegative: false)] }
        let name = String(start.dropFirst())
        return [
            TailwindRule(name: name, values: values, css: parts[2], isNegative: false),
            TailwindRule(name: "-" + name, values: values.filter(\.hasNegative), css: parts[2], isNegative: true),
        ]
    }

    private static func values(_ text: Substring) -> [Value] {
        switch text {
        case "{spacing}": [.spacing]
        case "{fraction}": [.fraction]
        case "{ratio}": [.ratio]
        case "{colors}": [.theme("color"), word("current=currentcolor"), word("inherit"), word("transparent")]
        case "{percent}": percentages.map { .word(name: "\($0)%", css: "\($0)%") }
        case "{opacity}": percentages.map { .word(name: "\($0)", css: "\($0)") }
        case _ where text.hasPrefix("{"): [.theme(String(text.dropFirst().dropLast()))]
        default: [word(text)]
        }
    }

    static let percentages = Array(stride(from: 0, through: 100, by: 5))

    /// `full=100%`, or only the name when the CSS is the same.
    private static func word(_ text: Substring) -> Value {
        guard let equals = text.firstIndex(of: "=") else { return .word(name: String(text), css: String(text)) }
        return .word(name: String(text[..<equals]), css: String(text[text.index(after: equals)...]))
    }
}

private extension TailwindRule.Value {
    var hasNegative: Bool {
        if case .word(let name, _) = self { Int(name) != nil } else { true }
    }
}
