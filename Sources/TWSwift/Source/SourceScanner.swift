/// Tells strings and comments from code. That takes some knowledge of the language, as in `<p>Don't</p>` or `/["']/`.
struct SourceScanner {
    enum Kind: UInt8 {
        case code, string, comment
        /// The `>` of a tag. What comes after it has nothing to do with the last attribute.
        case tagEnd
        /// In a stylesheet, or in the `<style>` of a page.
        case style, styleComment
    }

    enum Context {
        /// Between an opening and a closing tag, where text is plain.
        case children
        case tag, doubleQuotes, singleQuotes, template, brace
        /// Between the quotes of an attribute with code for a value, such as `:class` in Vue.
        case doubleQuotedCode, singleQuotedCode
        /// The code above an Astro page.
        case header
        /// The contents of `<script>` and `<style>`.
        case script, style
    }

    let language: SourceLanguage
    let text: UnsafeBufferPointer<UInt16>
    /// What each character is.
    private(set) var kinds: [Kind]
    var i = 0
    /// What this is inside of, the outermost first. Empty at the top level.
    var contexts: [Context] = []
    /// True where a value can start. There `<` opens a tag and `/` a regular expression.
    var expectsValue = true
    var expectsCodeInQuotes = false

    static func kinds(of text: [UInt16], in language: SourceLanguage) -> [Kind] {
        text.withUnsafeBufferPointer { text in
            var scanner = SourceScanner(language: language, text: text)
            scanner.scan()
            return scanner.kinds
        }
    }

    private init(language: SourceLanguage, text: UnsafeBufferPointer<UInt16>) {
        self.language = language
        self.text = text
        kinds = Array(repeating: .code, count: text.count)
    }

    private mutating func scan() {
        while i < text.count {
            switch contexts.last {
            case .children: scanText()
            case .tag: scanTag()
            case .doubleQuotes: scanAttributeValue(quote: .doubleQuote)
            case .singleQuotes: scanAttributeValue(quote: .singleQuote)
            case .doubleQuotedCode: scanQuotedCode(quote: .doubleQuote)
            case .singleQuotedCode: scanQuotedCode(quote: .singleQuote)
            case .template: scanTemplate()
            case .brace, .script: scanCode()
            case .header: scanHeader()
            case .style: scanStyle()
            case nil: scanTopLevel()
            }
        }
    }

    private mutating func scanTopLevel() {
        if language.isStyle { return scanStyle() }
        guard language.isPage else { return scanCode() }
        guard language == .astro, isHeaderRule else { return scanText() }
        i += 3
        contexts.append(.header)
        expectsValue = true
    }

    private mutating func scanHeader() {
        guard isHeaderRule else { return scanCode() }
        i += 3
        contexts = []
    }

    /// `---` on a line of its own.
    private var isHeaderRule: Bool {
        guard current == .minus, i == 0 || self[i - 1] == .newline, has("---") else { return false }
        var end = i + 3
        while end < text.count, self[end] != .newline {
            guard self[end].isWhitespace else { return false }
            end += 1
        }
        return true
    }

    // MARK: Looking around

    /// The character at an index, or zero outside of the text.
    subscript(index: Int) -> UInt16 { index >= 0 && index < text.count ? text[index] : 0 }

    var current: UInt16 { self[i] }
    var next: UInt16 { self[i + 1] }

    func has(_ word: StaticString, at index: Int? = nil) -> Bool {
        let index = index ?? i
        guard index >= 0, index + word.utf8CodeUnitCount <= text.count else { return false }
        return (0..<word.utf8CodeUnitCount).allSatisfy { text[index + $0] == UInt16(word.utf8Start[$0]) }
    }

    func endOfWord(at index: Int) -> Int {
        var end = index
        while self[end].isWordPart { end += 1 }
        return end
    }

    func firstVisible(from index: Int) -> Int {
        var index = index
        while self[index].isWhitespace { index += 1 }
        return index
    }

    // MARK: Marking

    mutating func mark(_ kind: Kind, from start: Int) {
        for index in start..<i { kinds[index] = kind }
    }

    /// Goes behind the next place that has this, or to the end.
    mutating func skip(past word: StaticString) {
        while i < text.count, !has(word) { i += 1 }
        i = min(i + word.utf8CodeUnitCount, text.count)
    }

    mutating func skipLine() {
        while i < text.count, current != .newline { i += 1 }
    }
}
