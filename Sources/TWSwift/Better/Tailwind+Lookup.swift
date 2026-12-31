import Foundation

extension Tailwind {
    func isListed(_ name: String) -> Bool { classIndex[name] != nil }

    /// Also those that aren't in the list because there are endless ones, such as `p-13`.
    func classNamed(_ name: String) -> Class? {
        if let index = classIndex[name] { return classes[index] }
        // The longest start is the group it belongs to.
        for end in name.indices.reversed() where name[end] == "-" {
            let start = name[...end]
            for index in ruleIndex[String(start)] ?? [] {
                if let choice = rules[index].choice(typed: name.dropFirst(start.count)) { return Class(name: name, rule: index, value: choice.css) }
            }
        }
        return nil
    }

    func hasRule(_ start: String) -> Bool { ruleIndex[start] != nil }

    /// The rule for a value in brackets. Names such as `text-` have one for colors and one for sizes.
    func rule(_ start: String, for value: String, type: String?) -> TailwindRule? {
        let found = (ruleIndex[start] ?? []).map { rules[$0] }
        guard found.count > 1 else { return found.first }
        if let type { return found.first { $0.takes(type) } }
        let isColor = value.hasPrefix("var(") || theme.isColor(value)
        return isColor ? found.first(where: \.isColor) ?? found.first { $0.fits(value) } : found.first { !$0.isColor && $0.fits(value) }
    }

    /// In a class with other variables the value could change on its own.
    func uses(_ name: String, variablesOf value: String) -> Bool {
        guard value.contains("var("), let item = classNamed(name) else { return true }
        let css = item.value + rules[item.rule].css
        return value.matches(of: /var\((--[\w-]+)/).allSatisfy { css.contains($0.0 + ")") }
    }

    func pixels(_ value: String) -> Double? {
        guard let number = CSSNumber(CSSText.meaning(theme.filled(value))), number.unit == "px" || number.value == 0 else { return nil }
        return number.value
    }

    /// `[2rem]` for `[calc(1rem*2)]`, and `[--spacing(3)]` for `[calc(var(--spacing)*3)]`
    func simplified(_ value: String) -> String {
        // Looking for a pattern takes a while.
        guard value.contains("calc(") else { return value }
        if let match = value.wholeMatch(of: /calc\(var\(--spacing\) ?\* ?([^\s()]+)\)/) { return "--spacing(\(match.1))" }
        return CSSText.calculated(value)
    }
}

private extension TailwindRule {
    /// Whether this is what `[length:…]` or `[color:…]` asks for.
    func takes(_ type: String) -> Bool {
        switch type {
        case "color": isColor
        case "length", "percentage", "line-width", "absolute-size", "relative-size": isFontSize || css.contains("-width: {}") || css.contains("thickness")
        case "family-name", "generic-name": css.hasPrefix("font-family")
        case "number", "weight": css.hasPrefix("font-weight")
        default: false
        }
    }

    /// Some names have a rule for lengths and one for words.
    func fits(_ value: String) -> Bool {
        let number = CSSNumber(value)
        if css.contains("-width: {}") || css.contains("thickness") { 
            return number != nil || value.contains(/^(calc|min|max|clamp)\(|^(thin|medium|thick)$/)
        }
        if css.hasPrefix("font-weight") { return number?.unit.isEmpty == true || value.hasPrefix("var(") }
        if css.hasPrefix("font-family") { return number == nil }
        return true
    }
}
