/// JavaScript and TypeScript. Good enough for other languages with quotes.
extension SourceScanner {
    mutating func scanCode() {
        switch current {
        case let c where c.isWhitespace: i += 1
        case let c where c.isWordStart: scanWord()
        case let c where c.isDigit: scanNumber()
        case .doubleQuote, .singleQuote: scanString()
        case .backtick:
            i += 1
            mark(.string, from: i - 1)
            contexts.append(.template)
        case .slash: scanSlash()
        case .less: scanLess()
        default: scanSymbol()
        }
    }

    private mutating func scanWord() {
        let start = i
        i = endOfWord(at: i)
        let isMember = self[start - 1] == .dot && self[start - 2] != .dot
        let isKey = self[i] == .colon || has("?:")
        expectsValue = !isMember && !isKey && Self.wordsBeforeValues.contains(String(decoding: text[start..<i], as: UTF16.self))
    }

    /// After these comes a value, and not an operator.
    private static let wordsBeforeValues: Set = [
        "await", "case", "default", "delete", "do", "else", "extends", "in", "instanceof", "new", "return", "throw", "typeof", "void", "yield",
    ]

    private mutating func scanNumber() {
        while current.isWordPart || current == .dot { i += 1 }
        expectsValue = false
    }

    private mutating func scanSymbol() {
        switch current {
        case .openBrace: if !contexts.isEmpty { contexts.append(.brace) }
            expectsValue = true
        case .closeBrace: if contexts.last == .brace { contexts.removeLast() }
            expectsValue = true
        case .closeParen, .closeBracket: expectsValue = false
        case .exclamation where !expectsValue && next != .equals: break // The "!" in `name!`.
        case .plus, .minus: if next != current, self[i - 1] != current { expectsValue = true } // `i++` is still a value.
        default: expectsValue = true
        }
        i += 1
    }

    // MARK: Strings

    private mutating func scanString() {
        let start = i
        let quote = current
        i += 1
        while i < text.count, current != quote, current != .newline { i += current == .backslash ? 2 : 1 }
        i = min(current == quote ? i + 1 : i, text.count)
        mark(.string, from: start)
        expectsValue = false
    }

    mutating func scanTemplate() {
        let start = i
        while i < text.count, current != .backtick, !has("${") { i += current == .backslash ? 2 : 1 }
        i = min(i, text.count)
        if current == .backtick {
            i += 1
            contexts.removeLast()
            expectsValue = false
            mark(.string, from: start)
        } else {
            mark(.string, from: start)
            i += 1
            openBrace()
        }
    }

    /// Code inside of a template string or a tag.
    mutating func openBrace() {
        contexts.append(.brace)
        expectsValue = true
        i = min(i + 1, text.count)
    }

    // MARK: Slashes

    /// A comment, a regular expression or a division.
    mutating func scanSlash() {
        let start = i
        if next == .slash {
            skipLine()
            mark(.comment, from: start)
        } else if next == .star {
            i += 2
            skip(past: "*/")
            mark(.comment, from: start)
        } else if expectsValue, let end = endOfRegularExpression {
            i = end
            mark(.comment, from: start) // Its quotes and brackets mean nothing here either.
            expectsValue = false
        } else {
            i += 1
            expectsValue = true
        }
    }

    private var endOfRegularExpression: Int? {
        var end = i + 1
        var isInSet = false
        while end < text.count, self[end] != .newline {
            switch self[end] {
            case .backslash: end += 1
            case .openBracket: isInSet = true
            case .closeBracket: isInSet = false
            case .slash where !isInSet: return endOfWord(at: end + 1)
            default: break
            }
            end += 1
        }
        return nil
    }

    // MARK: Tags in code

    private mutating func scanLess() {
        if language.isPage, has("</script"), let index = contexts.lastIndex(of: .script) {
            contexts.removeSubrange(index...)
        } else if language.hasTagsInCode, !contexts.contains(.script), expectsValue, startsElement {
            startElement()
        } else {
            i += 1
            expectsValue = true
        }
    }

    /// Tells `<div>` from the type parameters of `<T,>(value: T) => …`.
    private var startsElement: Bool {
        guard next.isWordStart || next == .greater else { return false }
        let afterName = firstVisible(from: endOfWord(at: i + 1))
        if self[afterName] == .comma || has("extends ", at: afterName) { return false }
        guard has(">(", at: afterName) else { return true }
        // `<b>(text)</b>` closes on the same line.
        var end = afterName
        while end < text.count, self[end] != .newline {
            if has("</", at: end) { return true }
            end += 1
        }
        return false
    }
}
