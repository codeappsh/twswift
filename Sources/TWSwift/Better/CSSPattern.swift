import Foundation

/// The CSS of a rule, taken apart once so that many values can be put in quickly.
struct CSSPattern {
    /// What is around the values.
    private let parts: [String]
    /// The same without the unit, for values that are numbers.
    private let number: (parts: [String], unit: String)?

    private static let units = ["px", "%", "ms", "deg"]

    init(_ css: String) {
        // `translate, x` and `translate,x` are the same.
        let css = CSSText.tight(css)
        guard css.contains("{}") else {
            (parts, number) = ([css.contains(";") ? css : Self.meaning(ofDeclaration: css)], nil)
            return
        }
        parts = css.components(separatedBy: "{}")
        number = Self.units.first { css.contains("{}" + $0) }.map { (css.components(separatedBy: "{}" + $0), $0) }
    }

    /// The value has to be one that can be compared already.
    func meaning(_ value: String) -> String {
        guard let number, let amount = CSSNumber(value) else { return parts.joined(separator: value) }
        return number.parts.joined(separator: CSSNumber(amount.value, number.unit).inBaseUnit.exact)
    }

    private static func meaning(ofDeclaration css: String) -> String {
        guard let colon = css.range(of: ": ") else { return css }
        return css[..<colon.upperBound] + CSSText.meaning(String(css[colon.upperBound...]))
    }
}
