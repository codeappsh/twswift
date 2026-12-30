import Foundation

/// A function in a CSS value, such as `var(--radius, 4px)`.
struct CSSFunction {
    let name: String
    /// What is between the commas.
    let arguments: [String]
    let range: Range<String.Index>

    /// The first of these functions in a value.
    static func first(_ names: [String], in value: String) -> CSSFunction? {
        let starts = names.compactMap { name in value.range(of: name + "(").map { (name, $0) } }
        guard let (name, start) = starts.min(by: { $0.1.lowerBound < $1.1.lowerBound }),
              let end = closing(after: start.upperBound, in: value) else { return nil }
        return CSSFunction(name: name, arguments: split(value[start.upperBound..<end], at: ","), range: start.lowerBound..<value.index(after: end))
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
        text.split(outside: "(", ")", at: separator).map { $0.trimmingCharacters(in: .whitespaces) }
    }

    private static func closing(after start: String.Index, in text: String) -> String.Index? {
        var depth = 1
        return text[start...].indices.first { index in
            if text[index] == "(" { depth += 1 } else if text[index] == ")" { depth -= 1 }
            return depth == 0
        }
    }
}
