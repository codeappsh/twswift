import Foundation

/// Text without case and accents, with what the matcher needs to know about each letter.
struct FoldedText: Sendable {
    var bytes: [UInt8] = []
    /// How much more each letter is worth because it starts a word.
    var bonus: [UInt8] = []
    /// One bit per letter. A path missing a letter of the query is skipped without looking at its text.
    var letters: UInt64 = 0

    init() {}

    init(name: [UInt8]) {
        bytes = Self.fold(name)
        // Folding an accent can change the length, and then capitals can't be told apart anymore.
        bonus = Self.wordStarts(in: bytes.count == name.count ? name : bytes)
        letters = Self.letterSet(bytes)
    }

    /// This path with a folder's name and a slash added.
    func appending(_ name: FoldedText) -> FoldedText {
        var path = self
        path.bytes += name.bytes + [UInt8(ascii: "/")]
        path.bonus += name.bonus + [0]
        path.letters |= name.letters | Self.letterSet([UInt8(ascii: "/")])
        return path
    }

    static func fold(_ bytes: [UInt8]) -> [UInt8] {
        if bytes.allSatisfy({ $0 < 128 }) { return bytes.map { isCapital($0) ? $0 + 32 : $0 } }
        let text = String(decoding: bytes, as: UTF8.self)
        return Array(text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).utf8)
    }

    static func letterSet(_ bytes: [UInt8]) -> UInt64 {
        bytes.reduce(0) { set, byte in
            switch byte {
            case UInt8(ascii: "a")...UInt8(ascii: "z"): set | 1 << UInt64(byte - UInt8(ascii: "a"))
            case UInt8(ascii: "0")...UInt8(ascii: "9"): set | 1 << UInt64(byte - UInt8(ascii: "0") + 26)
            default: set | 1 << UInt64(byte % 28 + 36)
            }
        }
    }

    private static func wordStarts(in name: [UInt8]) -> [UInt8] {
        var previous = UInt8(ascii: "/")
        return name.map { byte in
            defer { previous = byte }
            return wordStartBonus(byte, after: previous)
        }
    }

    private static func wordStartBonus(_ byte: UInt8, after previous: UInt8) -> UInt8 {
        switch previous {
        case UInt8(ascii: "/"): 10
        case UInt8(ascii: "_"), UInt8(ascii: "-"), UInt8(ascii: "."), UInt8(ascii: " "): 8
        case _ where isCapital(byte) && !isCapital(previous): 7
        case _ where isDigit(byte) && !isDigit(previous): 7
        default: 0
        }
    }

    private static func isCapital(_ byte: UInt8) -> Bool { byte >= UInt8(ascii: "A") && byte <= UInt8(ascii: "Z") }
    private static func isDigit(_ byte: UInt8) -> Bool { byte >= UInt8(ascii: "0") && byte <= UInt8(ascii: "9") }
}
