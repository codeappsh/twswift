/// Source files are read as UTF-16, because text views on the Mac count that way.
extension UInt16 {
    init(ascii character: Unicode.Scalar) { self = UInt16(truncatingIfNeeded: character.value) }

    static let newline = UInt16(ascii: "\n"), doubleQuote = UInt16(ascii: "\""), singleQuote = UInt16(ascii: "'"), backtick = UInt16(ascii: "`")
    static let backslash = UInt16(ascii: "\\"), slash = UInt16(ascii: "/"), star = UInt16(ascii: "*"), dot = UInt16(ascii: "."), comma = UInt16(ascii: ",")
    static let colon = UInt16(ascii: ":"), semicolon = UInt16(ascii: ";"), equals = UInt16(ascii: "="), minus = UInt16(ascii: "-"), plus = UInt16(ascii: "+")
    static let at = UInt16(ascii: "@"), pound = UInt16(ascii: "#"), dollar = UInt16(ascii: "$"), pipe = UInt16(ascii: "|")
    static let exclamation = UInt16(ascii: "!"), question = UInt16(ascii: "?"), less = UInt16(ascii: "<"), greater = UInt16(ascii: ">")
    static let openParen = UInt16(ascii: "("), closeParen = UInt16(ascii: ")"), openBracket = UInt16(ascii: "["), closeBracket = UInt16(ascii: "]")
    static let openBrace = UInt16(ascii: "{"), closeBrace = UInt16(ascii: "}")

    var isWhitespace: Bool { self == 32 || (9...13).contains(self) }
    var isDigit: Bool { (48...57).contains(self) }
    /// Letters outside ASCII count too.
    var isWordStart: Bool { (97...122).contains(self) || (65...90).contains(self) || self == 95 || self == .dollar || self > 127 }
    var isWordPart: Bool { isWordStart || isDigit }
}
