import Foundation

/// Everything Tailwind offers in one project: its classes with their CSS, and its variants.
///
/// Reads the project once, so keep it and make a new one when `TailwindStylesheet.isCurrent` is false.
public final class Tailwind: Sendable {
    let theme: TailwindTheme
    let rules: [TailwindRule]
    let classes: [Class]
    let variants: [TailwindVariant]
    /// Comes before every class when the project asks for it, such as `tw:`.
    let prefix: String?
    let classNames: NameList
    /// Where each class is in the list.
    let classIndex: [String: Int]
    /// The rules for what a name starts with, such as `mt-`.
    let ruleIndex: [String: [Int]]
    let variantNames: NameList

    struct Class {
        let name: String
        let rule: Int
        /// The CSS value, which still can have variables.
        let value: String
    }

    public init(_ stylesheet: TailwindStylesheet) {
        theme = stylesheet.theme
        rules = stylesheet.utilities + TailwindRule.all
        variants = TailwindVariant.all(theme: theme, custom: stylesheet.variants)
        prefix = stylesheet.prefix
        (classes, classIndex) = Self.classes(of: rules, theme: theme)
        ruleIndex = Dictionary(grouping: rules.indices.filter { [rules] in !rules[$0].values.isEmpty }) { [rules] in rules[$0].name }
        classNames = NameList(classes.map(\.name))
        variantNames = NameList(variants.map { $0.name + ":" })
    }

    /// Of two classes with the same name, the first one counts.
    private static func classes(of rules: [TailwindRule], theme: TailwindTheme) -> (list: [Class], index: [String: Int]) {
        var classes: [Class] = []
        var index: [String: Int] = [:]
        var themeChoices = ThemeChoices(theme)
        for (rule, content) in rules.enumerated() {
            for choice in content.choices(from: &themeChoices) {
                let name = content.name + choice.name
                guard index.updateValue(index[name] ?? classes.count, forKey: name) == nil else { continue }
                classes.append(Class(name: name, rule: rule, value: choice.css))
            }
        }
        return (classes, index)
    }

    // MARK: CSS

    /// What the class does, in short, such as `padding: 1rem (16px)`.
    func css(of item: Class, color: CSSColor?) -> String {
        let rule = rules[item.rule]
        let value = color?.text ?? theme.resolve(rule.signed(item.value))
        var css = rule.css.replacing("{}", with: value)
        if rule.isFontSize { css = css.replacing("{line-height}", with: lineHeight(of: item)) }
        return theme.resolve(css) + pixels(of: value, in: rule)
    }

    func color(of item: Class) -> CSSColor? { rules[item.rule].values.isEmpty ? nil : theme.color(item.value) }

    /// Font sizes come with a line height.
    private func lineHeight(of item: Class) -> String {
        theme.resolve(theme.value("--" + item.name + "--line-height") ?? "normal")
    }

    /// Most themes measure in rem, but designs in pixels.
    private func pixels(of value: String, in rule: TailwindRule) -> String {
        guard rule.css.hasSuffix(": {}"), !rule.css.contains(";"),
              let number = CSSNumber(value), number.unit == "rem", number.value != 0 else { return "" }
        return " (\(CSSNumber(number.value * 16, "px").text))"
    }
}
