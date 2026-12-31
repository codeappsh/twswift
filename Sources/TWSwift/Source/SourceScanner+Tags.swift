/// Tags, the text between them, and stylesheets.
extension SourceScanner {
    /// Tags in code have to be closed. Pages don't keep track of that, because some closing tags are optional.
    private var tracksChildren: Bool { language == .scriptWithTags || (language == .astro && contexts.contains(.brace)) }

    mutating func scanText() {
        switch current {
        case .less: scanTagStart()
        case .openBrace where language.hasBraces || (language == .vue && next == .openBrace):
            openBrace()
            if language == .vue { openBrace() }
        default: i += 1
        }
    }

    private mutating func scanTagStart() {
        let start = i
        if language.isPage, has("<!--") {
            skip(past: "-->")
            mark(.comment, from: start)
        } else if next == .slash {
            if contexts.last == .children { contexts.removeLast() }
            i += 2
            while i < text.count, current != .greater { i += 1 }
            finishTag()
        } else if next.isWordStart || next == .greater || next == .exclamation || next == .question {
            startElement()
        } else {
            i += 1
        }
    }

    /// At the `<` of an opening tag, or of `<>`.
    mutating func startElement() {
        if tracksChildren { contexts.append(.children) }
        i += 1
        if language.hasFragments, current == .greater { return finishTag() }
        let start = i
        while current.isWordPart || [.dot, .minus, .colon, .exclamation, .question].contains(current) { i += 1 }
        if language.isPage {
            switch String(decoding: text[start..<i], as: UTF16.self).lowercased() {
            case "script": contexts.append(.script)
            case "style": contexts.append(.style)
            default: break
            }
        }
        contexts.append(.tag)
    }

    mutating func scanTag() {
        switch current {
        case .greater:
            contexts.removeLast()
            finishTag()
        case .slash where next == .greater:
            contexts.removeLast()
            if let contents = contexts.last, [.children, .script, .style].contains(contents) { contexts.removeLast() }
            i += 1
            finishTag()
        case .slash where language.hasTagsInCode && (next == .slash || next == .star): scanSlash()
        case .doubleQuote, .singleQuote: startAttributeValue()
        case .backtick where language == .astro:
            i += 1
            mark(.string, from: i - 1)
            contexts.append(.template)
        case .equals where startsUnquotedValue:
            i = firstVisible(from: i + 1)
            while i < text.count, !current.isWhitespace, current != .greater { i += 1 }
        case .openBrace where language.hasBraces: openBrace()
        case .less where endOfTypeArguments != nil: i = endOfTypeArguments ?? i + 1
        case let c where c.isWordStart || startsCodeAttribute:
            expectsCodeInQuotes = startsCodeAttribute
            i += 1
            while isPartOfAttribute(current) { i += 1 }
        default: i += 1
        }
    }

    /// At the last `>` of a tag, already out of its context.
    private mutating func finishTag() {
        guard i < text.count else { return }
        i += 1
        mark(.tagEnd, from: i - 1)
        expectsValue = contexts.last == .script
    }

    /// The index after the `>` of `<List<string> items={…}>`, when it is on this line.
    private var endOfTypeArguments: Int? {
        var depth = 0
        var end = i
        while end < text.count, self[end] != .newline, self[end] != .semicolon {
            if self[end] == .less { depth += 1 }
            if self[end] == .greater, self[end - 1] != .equals { depth -= 1 }
            end += 1
            if depth == 0 { return end }
        }
        return nil
    }

    // MARK: Attributes

    /// The names Vue reads as code: `:class`, `@click`, `#item` and `v-if`.
    private var startsCodeAttribute: Bool {
        language == .vue && ([.colon, .at, .pound].contains(current) && next.isWordStart || has("v-"))
    }

    /// `v-on:click.prevent` and `on:click|once`.
    private func isPartOfAttribute(_ c: UInt16) -> Bool {
        c.isWordPart || c == .minus || c == .colon || (c == .dot && language == .vue) || (c == .pipe && language == .svelte)
    }

    /// `width=100` in HTML.
    private var startsUnquotedValue: Bool {
        let value = self[firstVisible(from: i + 1)]
        return language.isPage && value != .doubleQuote && value != .singleQuote && !(value == .openBrace && language.hasBraces)
            && !(value == .backtick && language == .astro)
    }

    private mutating func startAttributeValue() {
        let isDouble = current == .doubleQuote
        contexts.append(expectsCodeInQuotes ? (isDouble ? .doubleQuotedCode : .singleQuotedCode) : isDouble ? .doubleQuotes : .singleQuotes)
        expectsValue = true
        expectsCodeInQuotes = false
        i += 1
        mark(.string, from: i - 1)
    }

    /// Unlike a string in code, this can go on for several lines.
    mutating func scanAttributeValue(quote: UInt16) {
        let start = i
        while i < text.count, current != quote, !(language == .svelte && current == .openBrace) { i += 1 }
        let isOver = current == quote
        if isOver {
            i += 1
            contexts.removeLast()
        }
        mark(.string, from: start)
        if !isOver { openBrace() }
    }

    mutating func scanQuotedCode(quote: UInt16) {
        guard current == quote else { return scanCode() }
        i += 1
        mark(.string, from: i - 1)
        contexts.removeLast()
    }

    // MARK: Styles

    mutating func scanStyle() {
        let start = i
        if current == .slash, next == .star {
            i += 2
            skip(past: "*/")
            mark(.styleComment, from: start)
        } else if current == .slash, next == .slash, language.hasLineCommentsInStyles {
            skipLine()
            mark(.styleComment, from: start)
        } else if current == .less, next == .slash, contexts.last == .style {
            contexts.removeLast()
        } else {
            if current == .doubleQuote || current == .singleQuote { skipStyleString() } else { i += 1 }
            mark(.style, from: start)
        }
    }

    private mutating func skipStyleString() {
        let quote = current
        i += 1
        while i < text.count, current != quote, current != .newline { i += current == .backslash ? 2 : 1 }
        i = min(i + 1, text.count)
    }
}
