/// Properties that several classes set together, such as `filter` by `blur-sm` and `invert`. Those work side by side.
enum SharedProperties {
    private static let properties: Set = [
        "", "backdrop-filter", "background-image", "border-block-width", "border-color", "border-inline-width", "border-spacing", "border-style",
        "box-shadow", "contain", "filter", "font-variant-numeric", "margin-block", "margin-inline", "mask-image", "mask-image, radial shape", "outline-style",
        "position; width; height", "scale", "touch-action", "transform", "transition-duration", "transition-property", "transition-timing-function", "translate",
    ]
    /// These set only the property, and so replace all others.
    private static let alone: Set = [
        "bg-", "bg-none", "contain-content", "contain-none", "contain-strict", "mask-", "mask-none", "normal-nums", "scale-", "scale-3d", "scale-none",
        "touch-auto", "touch-manipulation", "touch-none", "transform", "transform-cpu", "transform-gpu", "transform-none", "transition-none",
        "translate-3d", "translate-none",
    ]
    private static let groups = [
        "bg-linear-": "bg-conic", "bg-radial": "bg-conic", "mask-circle": "mask-ellipse", "contain-inline-size": "contain-size",
        "diagonal-fractions": "fractions", "stacked-fractions": "fractions",
        "lining-nums": "figures", "oldstyle-nums": "figures", "proportional-nums": "spacing", "tabular-nums": "spacing",
        "touch-pan-left": "touch-pan-x", "touch-pan-right": "touch-pan-x", "touch-pan-up": "touch-pan-y", "touch-pan-down": "touch-pan-y",
        // These have less in them than others with the same start.
        "divide-x-reverse": "divide-x-reverse", "divide-y-reverse": "divide-y-reverse", "drop-shadow-none": "drop-shadow-none",
        "duration-initial": "duration-initial", "ease-initial": "ease-initial", "outline-hidden": "outline-hidden",
        "space-x-reverse": "space-x-reverse", "space-y-reverse": "space-y-reverse", "via-none": "via-none",
    ]
    /// The longest first.
    private static let starts = [
        "backdrop-blur", "backdrop-brightness", "backdrop-contrast", "backdrop-grayscale", "backdrop-hue-rotate", "backdrop-invert",
        "backdrop-opacity", "backdrop-saturate", "backdrop-sepia", "bg-conic", "bg-linear", "bg-radial", "blur", "border-spacing-x", "border-spacing-y",
        "border-spacing", "border-x", "border-y", "brightness", "contrast", "divide-x", "divide-y", "divide", "drop-shadow", "duration", "ease",
        "grayscale", "hue-rotate", "inset-ring", "inset-shadow", "invert", "mask-conic", "mask-linear", "mask-radial-at", "mask-radial", "outline", "ring",
        "rotate-x", "rotate-y", "rotate-z", "saturate", "scale", "sepia", "shadow", "skew-x", "skew-y", "skew", "space-x", "space-y", "transition", "translate",
    ]

    static func name(for properties: String, of text: String, isColor: Bool) -> String {
        let text = text.hasPrefix("-") ? String(text.dropFirst()) : text
        if alone.contains(text) { return properties }
        if let group = groups[text] { return properties + " " + group }
        if properties.hasPrefix("gradient ") || properties.hasPrefix("mask-image, ") && !properties.hasSuffix("shape") {
            return properties + (isColor ? " color" : " position")
        }
        guard self.properties.contains(properties) else { return properties }
        // The class with only this property can also be written like `[margin-inline:4px]`.
        if ["mx-", "my-", "border-"].contains(where: text.hasPrefix), !text.hasPrefix("border-spacing") { return properties }
        return properties + " " + (starts.first { text.hasPrefix($0) && (text.count == $0.count || text.dropFirst($0.count).first == "-") } ?? text)
    }
}
