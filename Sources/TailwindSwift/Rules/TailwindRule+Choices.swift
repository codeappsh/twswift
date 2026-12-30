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
            case .theme(let group): theme.choices(in: group)
            }
        }
    }

    /// Values the list leaves out because there are endless ones, such as `p-13` and `w-5/7`.
    func choice(typed text: Substring) -> Choice? {
        let parts = text.split(separator: "/", omittingEmptySubsequences: false).map { Int($0) }
        let quarters = Double(text).map { $0 * 4 }
        for value in values {
            switch value {
            case .spacing: if let quarters, quarters >= 0, quarters == quarters.rounded() { return Self.spacing(quarters / 4) }
            case .fraction: if parts.count == 2, let top = parts[0], let bottom = parts[1], bottom > 0 { return Self.fraction(top, bottom) }
            default: break
            }
        }
        return takesNumbers && text.allSatisfy(\.isNumber) && !text.isEmpty ? Choice(name: String(text), css: String(text)) : nil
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
