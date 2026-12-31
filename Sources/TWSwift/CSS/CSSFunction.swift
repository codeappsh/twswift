import Foundation

/// A function in a CSS value, such as `var(--radius, 4px)`.
struct CSSFunction {
    let name: String
    /// What is between the commas.
    let arguments: [String]
    let range: Range<String.Index>

    /// The first of these functions in a value.
    static func first(_ names: [String], in value: String) -> CSSFunction? {
        let bytes = value.utf8
        var rest = bytes[...]
        while let open = rest.firstIndex(of: UInt8(ascii: "(")) {
            let before = bytes[..<open]
            rest = bytes[bytes.index(after: open)...]
            guard let name = names.first(where: { before.hasSuffix($0.utf8) }) else { continue }
            guard let end = closing(after: rest.startIndex, in: value) else { return nil }
            let start = bytes.index(open, offsetBy: -name.utf8.count)
            return CSSFunction(name: name, arguments: split(value[rest.startIndex..<end], at: ","), range: start..<bytes.index(after: end))
        }
        return nil
    }

    /// The function, when it is the whole value.
    static func whole(_ value: String) -> CSSFunction? {
        guard value.last == ")", let open = value.firstIndex(of: "("), let function = first([String(value[..<open])], in: value),
              function.range == value.startIndex..<value.endIndex else { return nil }
        return function
    }

    /// Puts the result in the place of every `calc()` that `calculate` has one for.
    static func replacingCalculations(in value: String, with calculate: (String) -> String?) -> String {
        guard let function = first(["calc"], in: value) else { return value }
        let expression = String(value[function.range])
        let after = replacingCalculations(in: String(value[function.range.upperBound...]), with: calculate)
        return value[..<function.range.lowerBound] + (calculate(expression) ?? expression) + after
    }

    /// Splits at a character that isn't inside parentheses.
    static func split(_ text: some StringProtocol, at separator: Character) -> [String] {
        text.split(outside: "(", ")", at: separator).map(\.withoutOuterSpaces)
    }

    private static func closing(after start: String.Index, in text: String) -> String.Index? {
        var depth = 1
        return text.utf8[start...].indices.first { index in
            switch text.utf8[index] {
            case UInt8(ascii: "("): depth += 1
            case UInt8(ascii: ")"): depth -= 1
            default: break
            }
            return depth == 0
        }
    }
}

private extension Substring.UTF8View {
    func hasSuffix(_ end: String.UTF8View) -> Bool { suffix(end.count).elementsEqual(end) }
}

private extension String {
    var withoutOuterSpaces: String {
        func isSpace(_ byte: UInt8?) -> Bool { byte == UInt8(ascii: " ") || byte == UInt8(ascii: "\t") }
        guard isSpace(utf8.first) || isSpace(utf8.last) else { return self }
        return trimmingCharacters(in: .whitespaces)
    }
}
