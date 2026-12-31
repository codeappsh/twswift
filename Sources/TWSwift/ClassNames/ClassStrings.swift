/// Follows code from its start, to know which strings hold class names.
struct ClassStrings {
    private struct Bracket {
        let isForClasses: Bool
        /// The string that code in braces interrupts, as in `` `w-4 ${size}` ``.
        let quote: UInt16?
    }

    /// True where strings are for classes, such as inside `cn(…)`.
    private var isForClasses = false
    /// What it was outside of each open bracket.
    private var brackets: [Bracket] = []
    /// What it was before each template that is still open.
    private var outsideTemplates: [Bool] = []
    /// The last name in the code, to know what a bracket or `=` is for.
    private var name: [UInt16] = []
    private var isNameComplete = false
    private var isAfterEquals = false
    private var beforeEquals: UInt16 = 0
    private var last: UInt16 = 0
    /// Nil outside of strings.
    private var quote: UInt16?
    private var interruptedQuote: UInt16?

    mutating func read(_ character: UInt16, _ kind: SourceScanner.Kind) -> ClassNameReader.Part {
        if kind == .comment { return .code }
        if kind == .string { return readString(character) }
        if let quote { interruptedQuote = quote }
        quote = nil
        readCode(character)
        if kind == .tagEnd { isForClasses = false }
        return .code
    }

    // MARK: Strings

    private mutating func readString(_ character: UInt16) -> ClassNameReader.Part {
        decideEquals(before: character)
        if quote == nil {
            guard last == .closeBrace, let interruptedQuote else { return open(with: character) }
            quote = interruptedQuote
            self.interruptedQuote = nil
            last = 0
        }
        if character == quote { return close() }
        return isForClasses && !character.isWhitespace ? .name : .space
    }

    private mutating func open(with character: UInt16) -> ClassNameReader.Part {
        quote = character
        interruptedQuote = nil
        if character == .backtick {
            outsideTemplates.append(isForClasses)
            if isFunction { isForClasses = true }
        }
        name = []
        return .space
    }

    private mutating func close() -> ClassNameReader.Part {
        if quote == .backtick, let before = outsideTemplates.popLast() { isForClasses = before }
        quote = nil
        last = .doubleQuote
        return .space
    }

    // MARK: Code

    private mutating func readCode(_ character: UInt16) {
        decideEquals(before: character)
        switch character {
        case .openParen, .openBracket, .openBrace:
            brackets.append(Bracket(isForClasses: isForClasses, quote: character == .openBrace ? interruptedQuote : nil))
            interruptedQuote = nil
            if character == .openParen, isFunction { isForClasses = true }
        case .closeParen, .closeBracket, .closeBrace:
            let bracket = brackets.popLast()
            isForClasses = bracket?.isForClasses ?? false
            interruptedQuote = bracket?.quote
        case .semicolon: isForClasses = false
        case .equals:
            isAfterEquals = true
            beforeEquals = last
        default: break
        }
        readName(character)
        last = character
    }

    private mutating func readName(_ character: UInt16) {
        if character.isWhitespace {
            isNameComplete = true
        } else if Self.isNamePart(character) {
            if isNameComplete { name = [] }
            isNameComplete = false
            name.append(character)
        } else if character != .equals {
            name = []
        }
    }

    /// Can be in the name of an attribute, such as `class:list`.
    private static func isNamePart(_ character: UInt16) -> Bool { character.isWordPart || character == .minus || character == .colon }

    /// Only the character after it tells `=` from `==` and `=>`.
    private mutating func decideEquals(before character: UInt16) {
        guard isAfterEquals else { return }
        isAfterEquals = false
        guard ClassPlaces.isAssignment(before: beforeEquals, after: character) else { return }
        isForClasses = ClassPlaces.isAttribute(String(decoding: name, as: UTF16.self))
        name = []
    }

    private var isFunction: Bool {
        guard !isNameComplete, !name.isEmpty else { return false }
        let word = name.suffix { $0 != .minus && $0 != .colon }
        return ClassPlaces.functions.contains(String(decoding: word, as: UTF16.self))
    }
}

private extension BidirectionalCollection {
    /// The end, as long as this is true.
    func suffix(while condition: (Element) -> Bool) -> SubSequence {
        var start = endIndex
        while start > startIndex, condition(self[index(before: start)]) { start = index(before: start) }
        return self[start...]
    }
}
