import Foundation

/// A class name taken apart, such as `md:hover:mt-[4px]!`.
struct ClassParts {
    /// In the order they were written, without their colons.
    var variants: [String]
    /// The class itself.
    var name: String
    var isImportant: Bool

    init(_ text: String) {
        var parts = Self.split(text, at: ":")
        var name = parts.removeLast()
        isImportant = name.hasPrefix("!") || name.hasSuffix("!")
        name = name.trimmingCharacters(in: ["!"])
        self.name = name
        variants = parts
    }

    var text: String { (variants + [name]).joined(separator: ":") + (isImportant ? "!" : "") }

    /// Splits where the character isn't inside brackets.
    static func split(_ text: String, at separator: Character) -> [String] {
        text.split(outside: "[(", "])", at: separator)
    }
}

/// A class without its variants, such as `bg-red-500/50`, `mt-[4px]` or `[display:flex]`.
struct UtilityParts {
    /// What comes before the brackets, or the whole name when there are none.
    var root: String
    var value: Value?
    /// What comes after the slash.
    var modifier: String?

    /// What is in the brackets.
    enum Value {
        /// `[4px]`, or `[length:4px]` with what it is.
        case written(String, type: String?)
        /// `[display:flex]`
        case property(String, String)
    }

    init(_ text: String) {
        var parts = ClassParts.split(text, at: "/")
        // `w-1/2` has no modifier, but nothing in the name says so. Who reads it has to know.
        modifier = parts.count == 2 ? parts.removeLast() : nil
        let name = parts.joined(separator: "/")
        guard let open = name.firstIndex(where: { "[(".contains($0) }), let last = name.last, "])".contains(last) else {
            root = name
            return
        }
        root = String(name[..<open])
        value = Self.value(name[name.index(after: open)...].dropLast(), isVariable: last == ")", isProperty: root.isEmpty)
    }

    private static func value(_ text: Substring, isVariable: Bool, isProperty: Bool) -> Value? {
        let parts = text.split(separator: ":", maxSplits: 1).map(String.init)
        if isProperty { return parts.count == 2 ? .property(parts[0], CSSText.spaced(parts[1])) : nil }
        let hasType = parts.count == 2 && parts[0].allSatisfy { $0.isLetter || $0 == "-" }
        let written = hasType ? parts[1] : String(text)
        return .written(isVariable ? "var(\(written))" : CSSText.spaced(written), type: hasType ? parts[0] : nil)
    }
}
