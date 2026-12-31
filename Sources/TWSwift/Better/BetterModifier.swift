import Foundation

/// Finds the best way to write what comes after the slash.
struct BetterModifier {
    let tailwind: Tailwind

    func name(_ name: String, modifier: String) -> String {
        guard let percentage = percentage(modifier) else { return name + "/" + (lineHeight(modifier, of: name) ?? modifier) }
        guard isColor(name) else { return name + "/" + modifier }
        return percentage == 100 ? name : name + "/" + CSSNumber(percentage).exact
    }

    /// Of an opacity such as `50`, `[50%]` or `[0.5]`.
    private func percentage(_ modifier: String) -> Double? {
        let isWritten = modifier.hasPrefix("[")
        guard let number = CSSNumber(isWritten ? String(modifier.dropFirst().dropLast()) : modifier),
              isWritten ? number.unit.isEmpty || number.unit == "%" : number.text == modifier && number.unit.isEmpty else { return nil }
        let value = isWritten && number.unit.isEmpty ? number.value * 100 : number.value
        return (value * 4).rounded() == value * 4 && (0...100).contains(value) ? value : nil
    }

    private func isColor(_ name: String) -> Bool {
        let parts = UtilityParts(name)
        guard case .written(let value, let type)? = parts.value else { return tailwind.classNamed(name).map { tailwind.rules[$0.rule].isColor } ?? false }
        return tailwind.rule(parts.root, for: value, type: type)?.isColor ?? false
    }

    /// `text-base/normal` for `text-base/[1.5]`
    private func lineHeight(_ modifier: String, of name: String) -> String? {
        guard modifier.hasPrefix("["), tailwind.classNamed(name).map({ tailwind.rules[$0.rule].isFontSize }) == true else { return nil }
        let value = CSSText.meaning(String(modifier.dropFirst().dropLast()))
        let same = tailwind.theme.keys(in: "leading").filter { CSSText.meaning(tailwind.theme.filled("var(--leading-\($0))")) == value }
        return same.count == 1 ? same[0] : nil
    }
}
