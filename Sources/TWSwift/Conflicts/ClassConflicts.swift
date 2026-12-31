/// Finds classes that set the same CSS, such as `p-2` next to `p-4`, where only one of them can count.
///
/// Finds what Tailwind's own check for editors does. Which one to keep is up to who wrote them.
public struct ClassConflicts: Sendable {
    private let tailwind: Tailwind
    private let variants: BetterVariant
    /// Projects use the same classes and variants in many places.
    private var effects: [String: String?] = [:]
    private var variantNames: [String: [String]] = [:]

    public init(_ tailwind: Tailwind) {
        self.tailwind = tailwind
        variants = BetterVariant(variants: tailwind.variants)
    }

    /// The classes that conflict with each other, together. The names are those of `ClassName.all` in the same text.
    public mutating func find(among names: [ClassName], in text: String) -> [[ClassName]] {
        var found: [[ClassName]] = []
        for list in Self.lists(of: names, in: Array(text.utf16)) where list.count > 1 { found += conflicts(in: list) }
        return found
    }

    /// Names with only spaces between them are always used together. Those in other strings may not be.
    private static func lists(of names: [ClassName], in text: [UInt16]) -> [[ClassName]] {
        names.reduce(into: []) { lists, name in
            if let last = lists.last?.last, text[last.range.upperBound..<name.range.lowerBound].allSatisfy({ [32, 9, 10, 13].contains($0) }) {
                lists[lists.count - 1].append(name)
            } else {
                lists.append([name])
            }
        }
    }

    private mutating func conflicts(in list: [ClassName]) -> [[ClassName]] {
        Dictionary(grouping: list) { knownEffect(of: $0.name) }
            .filter { $0.key != nil && $0.value.count > 1 }
            .values.sorted { $0[0].range.lowerBound < $1[0].range.lowerBound }
    }

    private mutating func knownEffect(of name: String) -> String? {
        if let known = effects[name] { return known }
        let effect = effect(of: name)
        effects[name] = .some(effect)
        return effect
    }

    /// What a class sets, and when. Nil when it isn't a class.
    private mutating func effect(of name: String) -> String? {
        let parts = ClassParts(name)
        if let prefix = tailwind.prefix, parts.variants.first != prefix { return nil }
        guard let properties = tailwind.properties(of: parts.name) else { return nil }
        return (parts.variants.flatMap { knownNames(for: $0) } + [properties]).joined(separator: ":")
    }

    private mutating func knownNames(for variant: String) -> [String] {
        if let known = variantNames[variant] { return known }
        let names = variants.names(for: variant)
        variantNames[variant] = names
        return names
    }
}
