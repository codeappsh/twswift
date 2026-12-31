import Foundation

extension TailwindRule {
    /// The end of a class name, and the CSS value it stands for.
    struct Choice {
        let name: String
        let css: String
    }

    private static let spacings = [
        0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5, 4, 5, 6, 7, 8, 9, 10, 11, 12, 14, 16, 20, 24, 28, 32, 36, 40, 44, 48, 52, 56, 60, 64, 72, 80, 96,
    ].map(spacing)
    private static let fractions = [2, 3, 4, 5, 6, 12].flatMap { bottom in (1..<bottom).map { fraction($0, bottom) } }

    /// Everything the list and the theme offer after the name.
    func choices(from theme: inout ThemeChoices) -> [Choice] {
        guard !values.isEmpty else { return [Choice(name: "", css: "")] }
        return values.flatMap { value in
            switch value {
            case .word(let name, let css): [Choice(name: name, css: css)]
            case .spacing: Self.spacings + theme.choices(in: "spacing")
            case .fraction: Self.fractions
            case .ratio: [Choice]()
            case .theme(let group): theme.choices(in: group)
            }
        }
    }

    /// Values the list leaves out because there are endless ones, such as `p-13` and `w-5/7`.
    func choice(typed text: Substring) -> Choice? {
        let parts = text.split(separator: "/", omittingEmptySubsequences: false).map(Self.number)
        for value in values {
            switch value {
            case .spacing: if let steps = Self.number(text) { return Self.spacing(steps) }
            case .fraction: if parts.count == 2, let top = parts[0].flatMap(Int.init(exactly:)), let bottom = parts[1].flatMap(Int.init(exactly:)), bottom > 0 { return Self.fraction(top, bottom) }
            case .ratio: if parts.count == 2, !parts.contains(nil) { return Choice(name: String(text), css: String(text)) }
            default: break
            }
        }
        return takesNumbers && Self.number(text).flatMap(Int.init(exactly:)) != nil ? Choice(name: String(text), css: String(text)) : nil
    }

    /// A multiple of a quarter. Tailwind doesn't know other ways to write it, such as `4.0` and `04`.
    private static func number(_ text: Substring) -> Double? {
        guard let number = CSSNumber(text), number.unit.isEmpty, number.value >= 0, number.value.remainder(dividingBy: 0.25) == 0, number.text == text else { return nil }
        return number.value
    }

    private static func spacing(_ steps: Double) -> Choice {
        let name = CSSNumber(steps).text
        return Choice(name: name, css: steps == 0 ? "0px" : "calc(var(--spacing) * \(name))")
    }

    private static func fraction(_ top: Int, _ bottom: Int) -> Choice {
        Choice(name: "\(top)/\(bottom)", css: "calc(\(top) / \(bottom) * 100%)")
    }
}

/// What the theme offers in each of its groups. Many rules share a group, such as the colors, so it looks only once.
struct ThemeChoices {
    private let theme: TailwindTheme
    private var known: [String: [TailwindRule.Choice]] = [:]

    init(_ theme: TailwindTheme) { self.theme = theme }

    mutating func choices(in group: String) -> [TailwindRule.Choice] {
        if let choices = known[group] { return choices }
        let choices = theme.keys(in: group).map { TailwindRule.Choice(name: $0, css: "var(--\(group)-\($0))") }
        known[group] = choices
        return choices
    }
}
