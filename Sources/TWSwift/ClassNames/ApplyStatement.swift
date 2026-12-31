/// Follows a stylesheet, to know what is written after `@apply`.
struct ApplyStatement {
    private var firstWord: [UInt16] = []
    private var isFirstWord = true
    private static let apply = Array(ClassPlaces.apply.utf16)

    mutating func read(_ character: UInt16, isComment: Bool) -> ClassNameReader.Part {
        if isComment { return .space }
        if [.semicolon, .openBrace, .closeBrace].contains(character) {
            self = ApplyStatement()
            return .space
        }
        if isInApply { return character.isWhitespace ? .space : .name }
        if !character.isWhitespace { if isFirstWord { firstWord.append(character) } } else if !firstWord.isEmpty { isFirstWord = false }
        return .space
    }

    private var isInApply: Bool { !isFirstWord && firstWord == Self.apply }
}
