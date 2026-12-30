import Foundation

/// The CSS of every class in the list, to find a class by what it does.
struct ClassMeanings {
    private var names: [String: [String]] = [:]

    init(_ tailwind: Tailwind) {
        var reader = MeaningReader(tailwind)
        names.reserveCapacity(tailwind.classes.count)
        for item in tailwind.classes {
            // `-m-0` does the same as `m-0`.
            guard !(item.name.hasPrefix("-") && item.name.hasSuffix("-0")), RenamedClasses.name(for: item.name) == nil,
                  let meaning = reader.meaning(of: item) else { continue }
            names[meaning, default: []].append(item.name)
        }
    }

    /// Every class that does this.
    func classes(_ meaning: String) -> [String] { names[meaning] ?? [] }

    /// The class that does this. Nil when there are more, as none is better than the others.
    func onlyClass(_ meaning: String) -> String? {
        let found = classes(meaning)
        if found.count == 1 { return found[0] }
        let positive = found.filter { !$0.hasPrefix("-") }
        return positive.count == 1 ? positive[0] : nil
    }
}

/// Works out what classes do. Many share their rule and their values, such as the colors, so it remembers those.
private struct MeaningReader {
    private let tailwind: Tailwind
    private var values: [String: String] = [:]
    /// Nil for rules that the list only has a short form of.
    private var patterns: [CSSPattern?]

    init(_ tailwind: Tailwind) {
        self.tailwind = tailwind
        patterns = tailwind.rules.map(\.pattern)
    }

    mutating func meaning(of item: Tailwind.Class) -> String? {
        guard let pattern = patterns[item.rule] else { return nil }
        let rule = tailwind.rules[item.rule]
        guard !rule.values.isEmpty else { return pattern.meaning("") }
        let written = rule.signed(item.value)
        let value = values[written] ?? CSSText.meaning(tailwind.theme.filled(written))
        values[written] = value
        return tailwind.meaning(of: item, value: value, in: pattern)
    }
}

extension Tailwind {
    /// The CSS of a class, written so it can be compared. Nil when the list only has a short form of it.
    func meaning(of item: Class) -> String? {
        let rule = rules[item.rule]
        guard let pattern = rule.pattern else { return nil }
        return rule.values.isEmpty ? pattern.meaning("") : meaning(of: item, value: CSSText.meaning(theme.filled(rule.signed(item.value))), in: pattern)
    }

    /// The same for a value the class isn't in the list with, such as `w-[37px]`.
    func meaning(of rule: TailwindRule, written value: String) -> String {
        CSSPattern(rule.writtenCSS).meaning(CSSText.meaning(theme.filled(rule.signed(value))))
    }

    /// A font size can set more than the size, and then it isn't the same as the size alone.
    fileprivate func meaning(of item: Class, value: String, in pattern: CSSPattern) -> String {
        guard rules[item.rule].isFontSize else { return pattern.meaning(value) }
        return "font-size: " + value + ["line-height", "letter-spacing", "font-weight"].compactMap { property in
            theme.value("--\(item.name)--\(property)").map { "; \(property): \($0)" }
        }.joined()
    }
}

extension TailwindRule {
    var isFontSize: Bool { css.contains("{line-height}") }

    var isColor: Bool { values.contains { if case .theme("color") = $0 { true } else { false } } }

    var hasSpacing: Bool { values.contains { if case .spacing = $0 { true } else { false } } }

    func signed(_ value: String) -> String { isNegative ? "calc(\(value) * -1)" : value }

    /// Nil when the list only has a short form of the CSS.
    fileprivate var pattern: CSSPattern? {
        css.contains("…") || css.isEmpty ? nil : CSSPattern(values.isEmpty ? css : CSSText.tight(css))
    }
}
