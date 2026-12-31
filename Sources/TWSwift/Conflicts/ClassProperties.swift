import Foundation

extension Tailwind {
    /// What a class without variants sets, such as `padding`. Classes with the same answer replace each other. Nil when it isn't a class.
    func properties(of text: String) -> String? {
        let parts = UtilityParts(text)
        switch parts.value {
        case .property(let property, _):
            // The classes for these also set a style.
            let isWidth = property.hasSuffix("-width") && (property.hasPrefix("border") || property.hasPrefix("outline"))
            return property + (isWidth ? " alone" : "")
        case .written(let value, let type): return writtenProperties(parts, value, type: type)
        case nil:
            let name = RenamedClasses.name(for: text) ?? text
            guard let item = classNamed(name) ?? classNamed(RenamedClasses.name(for: parts.root) ?? parts.root) else { return nil }
            let rule = rules[item.rule]
            // Only colors and font sizes can have something after a slash.
            guard parts.modifier == nil || item.name == name || rule.isColor || rule.isFontSize else { return nil }
            guard !rule.isFontSize else { return fontProperties(of: item, hasLineHeight: item.name != name) }
            let isPosition = item.value.hasSuffix("%") || item.value.hasPrefix("calc") || item.value.first?.isNumber == true
            return SharedProperties.name(for: rule.propertyNames(in: rule.css), of: item.name, isColor: !isPosition)
        }
    }

    private func writtenProperties(_ parts: UtilityParts, _ value: String, type: String?) -> String? {
        let root = RenamedClasses.start(parts.root) ?? parts.root
        if root == "bg-" || root == "mask-" { return pictureProperty(root, value, type: type) }
        // The list only has these with words, not with a start for other values.
        if root == "align-" { return "vertical-align" }
        if ["backdrop-filter-", "contain-", "content-", "cursor-", "filter-", "transform-", "will-change-"].contains(root) {
            return String(root.dropLast())
        }
        if root == "bg-radial-" { return "background-image bg-conic" }
        guard hasRule(root) else { return nil }
        // A variable is a color for most, but the whole shadow for shadows.
        let isShadow = value.hasPrefix("var(") && root.hasSuffix("shadow-") && type == nil
        let found = isShadow ? ruleIndex[root]!.map { rules[$0] }.first { !$0.isColor } : rule(root, for: value, type: type)
        let rule = found ?? rules[ruleIndex[root]![0]]
        guard !rule.isFontSize else { return parts.modifier == nil ? "font-size" : "font-size; line-height" }
        let isColor = type == "color" || (value.hasPrefix("var(") ? !root.hasPrefix("mask-") : theme.isColor(value))
        return SharedProperties.name(for: rule.propertyNames(in: rule.writtenCSS), of: root, isColor: isColor)
    }

    /// A background or mask can be a color, a picture, a place or a size.
    private func pictureProperty(_ root: String, _ value: String, type: String?) -> String {
        let property = root == "bg-" ? "background" : "mask"
        let isLength = value.contains(/^([-+.\d]|calc\(|min\(|max\(|clamp\()/)
        switch type {
        case "color": return property + "-color"
        case "image", "url": return property + "-image"
        case "length", "size", "bg-size": return property + "-size"
        case "position", "percentage": return property + "-position"
        default: break
        }
        if value.contains(/^(url|image|image-set|cross-fade|element|(repeating-)?(linear|radial|conic)-gradient)\(/) { return property + "-image" }
        if value.contains(/^(auto|cover|contain)\b/) { return property + "-size" }
        if isLength && value != "0" || value.contains(/^(center|top|right|bottom|left)\b/) { return property + "-position" }
        return property + (root == "bg-" ? "-color" : "-image")
    }

    /// The theme says what a font size sets besides the size.
    private func fontProperties(of item: Class, hasLineHeight: Bool) -> String {
        (["font-size"] + ["line-height", "letter-spacing", "font-weight"].filter { property in
            theme.value("--\(item.name)--\(property)") != nil || property == "line-height" && hasLineHeight
        }).joined(separator: "; ")
    }
}

private extension TailwindRule {
    func propertyNames(in css: String) -> String {
        CSSFunction.split(css, at: ";").compactMap { declaration in
            declaration.firstIndex(of: ":").map { declaration[..<$0].trimmingCharacters(in: .whitespaces) }
        }.joined(separator: "; ")
    }
}
