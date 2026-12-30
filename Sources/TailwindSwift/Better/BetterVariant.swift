import Foundation

/// Finds the best name for a variant, such as `data-open` for `data-[open]` and `sm` for `min-[640px]`.
struct BetterVariant {
    /// By what they do.
    private let names: [String: String]
    private static let combining = ["group-", "peer-", "has-", "not-", "in-"]

    init(variants: [TailwindVariant]) {
        // Of `sm` and `min-sm` the first is the better one.
        // These do more than their selectors: hover asks for a mouse, and the others come with content.
        names = Dictionary(variants.filter { !["hover", "before", "after"].contains($0.name) }.map { (Self.meaning($0.css), $0.name) }) { first, _ in first }
    }

    /// One variant can become two: `[&>[data-open]]` is `*:data-open`.
    func names(for text: String) -> [String] {
        guard text.contains("]") else { return [text] }
        if text.hasPrefix("[") { return selector(CSSText.spaced(String(text.dropFirst().dropLast()))) ?? [text] }
        return [attribute(text) ?? size(text) ?? combined(text) ?? text]
    }

    // MARK: Named ones

    /// `data-[open]`, `aria-[busy=true]` and `supports-[gap]`
    private func attribute(_ text: String) -> String? {
        if let match = text.wholeMatch(of: /data-\[([^=\]]+)\]/) { return "data-" + match.1 }
        if let match = text.wholeMatch(of: /aria-\[([\w-]+)=["']?true["']?\]/) { return "aria-" + match.1 }
        if let match = text.wholeMatch(of: /supports-\[([a-zA-Z-][\w-]*)\]/) { return "supports-" + match.1 }
        return nil
    }

    /// `min-[640px]` and `@max-[28rem]`
    private func size(_ text: String) -> String? {
        guard let match = text.wholeMatch(of: /(@?)(min-|max-|)\[(.+)\]/) else { return nil }
        let comparison = match.2 == "max-" ? "<" : ">="
        return names[Self.meaning("@\(match.1.isEmpty ? "media" : "container") (width \(comparison) \(match.3))")]
    }

    /// `group-data-[open]/item` and `has-[:checked]`
    private func combined(_ text: String) -> String? {
        guard let start = Self.combining.first(where: text.hasPrefix) else { return nil }
        let parts = ClassParts.split(String(text.dropFirst(start.count)), at: "/")
        let inner = parts[0]
        let better = inner.hasPrefix("[") ? simple(CSSText.spaced(String(inner.dropFirst().dropLast()))) : names(for: inner).first
        guard let better else { return nil }
        return ([start + better] + parts.dropFirst()).joined(separator: "/")
    }

    // MARK: Selectors

    private func selector(_ selector: String) -> [String]? {
        switch selector {
        case "&>*", "& > *": return ["*"]
        case "& *": return ["**"]
        case _ where selector.hasPrefix("@"): return names[Self.meaning(selector)].map { [$0] }
        default: break
        }
        if let match = selector.wholeMatch(of: /& ?> ?(.+)/) { return child(String(match.1), "*") }
        if let match = selector.wholeMatch(of: /& (.+)/) { return child(String(match.1), "**") }
        if let match = selector.wholeMatch(of: /(\S+) &/), Self.isSimple(match.1) { return names(for: "in-[\(match.1)]") }
        if let match = selector.wholeMatch(of: /&:has\((.+)\)/), Self.isSimple(match.1) { return names(for: "has-[\(CSSText.inBrackets(String(match.1)))]") }
        guard selector.hasPrefix("&") else { return nil }
        return simple(String(selector.dropFirst())).map { [$0] }
    }

    private func child(_ selector: String, _ variant: String) -> [String]? {
        guard Self.isSimple(selector[...]), "[:".contains(selector.prefix(1)) else { return nil }
        return [variant, simple(selector) ?? "[\(CSSText.inBrackets(selector))]"]
    }

    /// The name for one attribute or one state, without `&`.
    private func simple(_ selector: String) -> String? {
        let selector = selector.wholeMatch(of: /&?:is\(([^(),]+)\)/).map { String($0.1) } ?? (selector.hasPrefix("&") ? String(selector.dropFirst()) : selector)
        if Self.isAttribute(selector) { return attributeName(selector.dropFirst().dropLast()) }
        if let match = selector.wholeMatch(of: /:not\((:.+)\)/) { return opposite(String(match.1)) }
        return names[Self.meaning("&" + selector)] ?? position(selector)
    }

    private func opposite(_ selector: String) -> String? {
        switch simple(selector) {
        case "odd": "even"
        case "even": "odd"
        case let name?: "not-" + name
        case nil: nil
        }
    }

    /// `[data-side=top]` and `[aria-busy="true"]`
    private func attributeName(_ text: Substring) -> String? {
        if text.hasPrefix("data-") {
            let name = text.dropFirst(5)
            return name.contains("=") ? "data-[\(CSSText.inBrackets(String(name)))]" : "data-" + name
        }
        guard text.hasPrefix("aria-") else { return nil }
        let name = "aria-[\(CSSText.inBrackets(String(text.dropFirst(5))))]"
        return attribute(name) ?? name
    }

    /// `:nth-child(3)`
    private func position(_ selector: String) -> String? {
        guard let match = selector.wholeMatch(of: /:(nth-child|nth-last-child|nth-of-type|nth-last-of-type)\((.+)\)/) else { return nil }
        let name = switch match.1 {
        case "nth-child": "nth"
        case "nth-last-child": "nth-last"
        case "nth-of-type": "nth-of-type"
        default: "nth-of-last-type"
        }
        return name + "-" + (Int(match.2) == nil ? "[\(CSSText.inBrackets(String(match.2)))]" : String(match.2))
    }

    private static func isAttribute(_ selector: String) -> Bool { selector.wholeMatch(of: /\[[^\[\]]+\]/) != nil }

    /// One name, attribute or state, without anything in parentheses.
    private static func isSimple(_ selector: Substring) -> Bool {
        isAttribute(String(selector)) || selector.wholeMatch(of: /[.:#]?[\w-]+|::[\w-]+/) != nil
    }

    // MARK: Comparing

    private static func meaning(_ css: String) -> String {
        guard css.hasPrefix("@") else { return css }
        return css.replacing(/[\d.]+rem/) { CSSText.meaning(String($0.0)) }.replacing(" ", with: "")
    }
}
