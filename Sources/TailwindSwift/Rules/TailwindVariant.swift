import Foundation

/// What can stand before a class, such as `hover:` or `md:`.
struct TailwindVariant: Hashable {
    let name: String
    /// The selector or the media query it adds.
    let css: String

    /// The variants of Tailwind itself, from `TailwindVariants.txt`.
    private static let builtIn = Bundle.module.lines(of: "TailwindVariants").compactMap { line -> TailwindVariant? in
        guard let bar = line.range(of: " | ") else { return nil }
        return TailwindVariant(name: String(line[..<bar.lowerBound]), css: String(line[bar.upperBound...]))
    }

    /// All variants there are with this theme.
    static func all(theme: TailwindTheme, custom: [TailwindVariant]) -> [TailwindVariant] {
        let customNames = Set(custom.map(\.name))
        let plain = custom + builtIn.filter { !customNames.contains($0.name) }
        let screens = sizes("breakpoint", in: theme, of: "media")
        let containers = sizes("container", in: theme, of: "container", prefix: "@")
        return screens + plain + containers + plain.filter(\.isState).flatMap(\.combined)
    }

    // MARK: Sizes

    /// Such as `md`, `max-md` and `min-md`.
    private static func sizes(_ group: String, in theme: TailwindTheme, of query: String, prefix: String = "") -> [TailwindVariant] {
        theme.keys(in: group).flatMap { name in
            let width = theme.resolve("var(--\(group)-\(name))")
            return [("", ">="), ("max-", "<"), ("min-", ">=")].map { start, comparison in
                TailwindVariant(name: prefix + start + name, css: "@\(query) (width \(comparison) \(width))")
            }
        }
    }

    // MARK: States

    /// True for what an element can be, such as hovered, and false for its parts and for media queries.
    private var isState: Bool { css.hasPrefix("&:") && !css.hasPrefix("&::") || css.hasPrefix("&[") }

    /// The same state of another element, or its opposite.
    private var combined: [TailwindVariant] {
        let state = css.dropFirst()
        return [
            TailwindVariant(name: "group-" + name, css: "&:is(.group\(state) *)"),
            TailwindVariant(name: "peer-" + name, css: "&:is(.peer\(state) ~ *)"),
            TailwindVariant(name: "has-" + name, css: "&:has(*\(state))"),
            TailwindVariant(name: "in-" + name, css: "*\(state) &"),
            TailwindVariant(name: "not-" + name, css: "&:not(*\(state))"),
        ]
    }
}
