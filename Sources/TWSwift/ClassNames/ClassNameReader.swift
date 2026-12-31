/// Reads a file from its start and collects the class names.
struct ClassNameReader {
    /// What a character is to the reader.
    enum Part {
        /// A letter of a class name.
        case name
        /// Between class names.
        case space
        /// Something else. A name that touches it, as in `w-${size}`, isn't complete.
        case code
    }

    private var found: [ClassName] = []
    private var strings = ClassStrings()
    private var statement = ApplyStatement()
    private var word: [UInt16] = []
    private var isIncomplete = false

    mutating func read(_ text: [UInt16], in language: SourceLanguage) -> [ClassName] {
        let kinds = SourceScanner.kinds(of: text, in: language)
        for (index, character) in text.enumerated() { read(character, kinds[index], at: index) }
        endWord(at: text.count)
        return found
    }

    private mutating func read(_ character: UInt16, _ kind: SourceScanner.Kind, at index: Int) {
        let part = switch kind {
        case .style, .styleComment: statement.read(character, isComment: kind == .styleComment)
        case .code, .string, .comment, .tagEnd: strings.read(character, kind)
        }
        switch part {
        case .name: word.append(character)
        case .space: endWord(at: index)
        case .code: isIncomplete = true
        }
    }

    private mutating func endWord(at end: Int) {
        if !word.isEmpty, !isIncomplete { found.append(ClassName(name: String(decoding: word, as: UTF16.self), range: end - word.count..<end)) }
        word = []
        isIncomplete = false
    }
}
