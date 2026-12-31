import Foundation

/// Finds the best name for a class without variants.
struct BetterClass {
    let tailwind: Tailwind
    let meanings: ClassMeanings
    /// By the one property they set.
    private let rules: [String: TailwindRule]
    /// Larger ones read better in pixels.
    private static let largestSpacing = 1536.0

    init(tailwind: Tailwind, meanings: ClassMeanings) {
        self.tailwind = tailwind
        self.meanings = meanings
        let single = tailwind.rules.filter { !$0.isNegative && $0.writtenCSS.hasSuffix(": {}") }
        rules = Dictionary(single.map { (String($0.writtenCSS.dropLast(4)), $0) }) { first, _ in first }
    }

    /// The same name when there is nothing better, and nil when it isn't a class.
    func name(for text: String) -> String? {
        let parts = UtilityParts(text)
        let name = switch parts.value {
        case .property(let property, let value): self.name(property: property, value: value)
        case .written(let value, let type): self.name(root: parts.root, value: value, type: type)
        case nil: plainName(text) ?? plainName(parts.root)
        }
        guard let name else { return nil }
        // The slash of `w-1/2` was part of the name.
        guard let modifier = parts.modifier, parts.value != nil || plainName(text) == nil else { return name }
        return BetterModifier(tailwind: tailwind).name(name, modifier: modifier)
    }

    // MARK: Without brackets

    private func plainName(_ text: String) -> String? {
        if let new = RenamedClasses.name(for: text) { return new }
        if isMinusZero(text) {
            let positive = String(text.dropFirst())
            return tailwind.classNamed(positive) == nil ? nil : positive
        }
        guard let item = tailwind.classNamed(text) else { return nil }
        guard !tailwind.isListed(text), let meaning = tailwind.meaning(of: item) else { return text }
        return meanings.onlyClass(meaning) ?? text
    }

    /// `-m-0` is the same as `m-0`.
    private func isMinusZero(_ text: String) -> Bool {
        text.hasPrefix("-") && text.hasSuffix("-0") && !text.hasPrefix("-scale") && !text.hasPrefix("-bg")
    }

    // MARK: Values in brackets

    private func name(root: String, value: String, type: String?) -> String? {
        let root = RenamedClasses.start(root) ?? root
        guard tailwind.hasRule(root) else { return nil }
        // Shadows and masks mix their colors, and then a variable can do something else.
        let mixesColors = value.contains("var(") && (root.contains("shadow-") || root.hasPrefix("mask-"))
        guard let rule = tailwind.rule(root, for: value, type: type), !mixesColors else { return bracketed(root, value, type: type) }
        if !isDifferent(rule, value), let short = shortName(rule, value) { return short }
        let needsType = tailwind.rule(root, for: value, type: nil)?.css != rule.css
        return bracketed(root, value, type: needsType ? type : nil)
    }

    /// These put what is in brackets in their CSS as it is, while the class with that name also does something else.
    private func isDifferent(_ rule: TailwindRule, _ value: String) -> Bool {
        if rule.name == "scale-" { return true }
        return ["none", "auto"].contains(value) && Self.wordsDiffer.contains(rule.name)
    }

    private static let wordsDiffer: Set = [
        "col-span-", "row-span-", "line-clamp-", "shadow-", "inset-shadow-", "transition-", "translate-", "via-",
    ]

    private func shortName(_ rule: TailwindRule, _ value: String) -> String? {
        let meaning = tailwind.meaning(of: rule, written: value)
        return listedClass(meaning, value) ?? spacing(rule, value) ?? number(rule, value, meaning) ?? signed(rule, value)
    }

    /// The one class in the list that does this with the same variables.
    private func listedClass(_ meaning: String, _ value: String) -> String? {
        guard let name = meanings.onlyClass(meaning) else { return nil }
        return tailwind.uses(name, variablesOf: value) ? name : nil
    }

    /// `w-9.25` for `w-[37px]`
    private func spacing(_ rule: TailwindRule, _ value: String) -> String? {
        guard rule.hasSpacing || rule.name.hasPrefix("auto-"), !value.contains("var(") else { return nil }
        guard let length = tailwind.pixels(rule.signed(value)), abs(length) <= Self.largestSpacing,
              let step = tailwind.pixels("var(--spacing)"), step > 0 else { return nil }
        let steps = abs(length) / step
        guard (steps * 4).rounded() == steps * 4 else { return nil }
        let root = rule.isNegative ? String(rule.name.dropFirst()) : rule.name
        let name = (length < 0 ? "-" : "") + root + CSSNumber(steps).exact
        return tailwind.classNamed(name) == nil && !root.hasPrefix("auto-") ? nil : name
    }

    /// `z-60` for `z-[60]`, and `duration-250` for `duration-[250ms]`
    private func number(_ rule: TailwindRule, _ value: String, _ meaning: String) -> String? {
        // A scale in brackets skips the variables that the listed ones set.
        guard !rule.name.contains("scale-") || rule.name.contains("grayscale-") else { return nil }
        let numbers = value.matches(of: /\d+\/\d+|\d+\.?\d+/).map { String($0.0) }.sorted { $0.count < $1.count }
        let withoutPercent = value.hasSuffix("%") ? [String(value.dropLast())] : []
        return ([value] + withoutPercent + numbers).lazy.map { rule.name + $0 }.first { name in
            tailwind.classNamed(name).flatMap { tailwind.meaning(of: $0) } == meaning
        }
    }

    /// Minus belongs in front of variables, and in the brackets for everything else.
    private func signed(_ rule: TailwindRule, _ value: String) -> String? {
        if rule.isNegative {
            guard !value.contains("/"), let number = CSSNumber.calculate("calc(\(CSSText.calculated(value)) * -1)") else { return nil }
            return bracketed(String(rule.name.dropFirst()), number.exact)
        }
        guard value.hasPrefix("calc("), let match = value.wholeMatch(of: /calc\((.+?) ?\* ?-1\)|calc\(-1 ?\* ?(.+)\)/), tailwind.hasRule("-" + rule.name) else { return nil }
        return bracketed("-" + rule.name, String(match.1 ?? match.2 ?? ""))
    }

    /// `(--size)` for a variable alone.
    private func bracketed(_ root: String, _ value: String, type: String? = nil) -> String {
        let type = type.map { $0 + ":" } ?? ""
        if let function = CSSFunction.whole(value), function.name == "var" {
            return root + "(" + type + CSSText.inBrackets(String(value.dropFirst(4).dropLast())) + ")"
        }
        return root + "[" + type + CSSText.inBrackets(tailwind.simplified(value)) + "]"
    }

    // MARK: Properties in brackets

    /// Classes that only take values in brackets.
    private static let writtenOnly = [
        "transform": "transform-", "filter": "filter-", "background-size": "bg-size-", "background-position": "bg-position-", "background-image": "bg-",
    ]

    /// Classes set these together with others, so a property alone is something else. Also all widths of borders.
    private static let sharedProperties: Set = [
        "-moz-osx-font-smoothing", "-webkit-line-clamp", "backdrop-filter", "border-spacing", "box-shadow", "font-variant-numeric", "scale",
        "scroll-snap-strictness", "touch-action", "transition-property", "translate", "user-select",
    ]

    private func canStandAlone(_ property: String) -> Bool {
        !Self.sharedProperties.contains(property) && !property.contains(" ") && (!property.hasSuffix("-width") || property == "stroke-width")
    }

    private func name(property: String, value: String) -> String {
        let meaning = "\(property): " + CSSText.meaning(tailwind.theme.filled(value))
        if let start = Self.writtenOnly[property] { return listedClass(meaning, value) ?? bracketed(start, value) }
        let written = "[\(property):\(CSSText.inBrackets(value))]"
        guard canStandAlone(property) else { return written }
        guard meanings.classes(meaning).count < 2 else { return listedClass(meaning, value) ?? written }
        if let listed = listedClass(meaning, value) { return listed }
        guard let rule = rules[property], tailwind.rule(rule.name, for: value, type: nil)?.css == rule.css else { return written }
        return name(root: rule.name, value: value, type: nil) ?? written
    }
}
