import Foundation

/// Finds shorter or newer ways to write the classes of a project, such as `w-4` for `w-[16px]`.
///
/// Gives what Tailwind's own `canonicalizeCandidates` does.
public struct BetterNames: Sendable {
    private let prefix: String?
    private let classes: BetterClass
    private let variants: BetterVariant

    /// Works out what every class does, so this is best kept.
    public init(_ tailwind: Tailwind) {
        prefix = tailwind.prefix
        classes = BetterClass(tailwind: tailwind, meanings: ClassMeanings(tailwind))
        variants = BetterVariant(variants: tailwind.variants)
    }

    /// Nil when the class is fine as it is, or isn't one.
    public func name(for text: String) -> String? {
        var parts = ClassParts(text)
        guard let name = classes.name(for: parts.name) else { return nil }
        let first = prefix != nil && parts.variants.first == prefix ? [parts.variants.removeFirst()] : []
        parts.variants = first + parts.variants.flatMap(variants.names)
        parts.name = name
        return parts.text == text ? nil : parts.text
    }
}
