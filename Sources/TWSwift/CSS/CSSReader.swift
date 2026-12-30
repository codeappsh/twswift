import Foundation

/// A statement of a stylesheet: a declaration, or a rule with statements inside it.
struct CSSStatement {
    /// What is before the braces, or the whole statement when there are none.
    let text: String
    let body: [CSSStatement]?

    /// The name and the value, when this is a declaration.
    var declaration: (name: String, value: String)? {
        guard body == nil, let colon = text.firstIndex(of: ":") else { return nil }
        let value = text[text.index(after: colon)...]
        return (text[..<colon].trimmingCharacters(in: .whitespaces), value.trimmingCharacters(in: .whitespaces))
    }
}

/// Splits CSS into statements, without knowing what they mean.
struct CSSReader {
    private let bytes: [UInt8]
    private var position = 0

    static func read(_ text: String) -> [CSSStatement] {
        var reader = CSSReader(bytes: Array(text.utf8))
        return reader.readStatements()
    }

    private init(bytes: [UInt8]) { self.bytes = bytes }

    private mutating func readStatements() -> [CSSStatement] {
        var statements: [CSSStatement] = []
        var text: [UInt8] = []
        var depth = 0

        func add(_ body: [CSSStatement]? = nil) {
            let words = String(decoding: text, as: UTF8.self).split(whereSeparator: \.isWhitespace).joined(separator: " ")
            if !words.isEmpty || body != nil { statements.append(CSSStatement(text: words, body: body)) }
            text = []
        }

        while position < bytes.count {
            let byte = bytes[position]
            switch byte {
            case UInt8(ascii: "/") where isComment: skipComment(); continue
            case UInt8(ascii: "\""), UInt8(ascii: "'"): text += readString(); continue
            case UInt8(ascii: "("): depth += 1
            case UInt8(ascii: ")"): depth -= 1
            case UInt8(ascii: ";") where depth <= 0: position += 1; add(); continue
            case UInt8(ascii: "{"): position += 1; add(readStatements()); depth = 0; continue
            case UInt8(ascii: "}"): position += 1; add(); return statements
            default: break
            }
            text.append(byte)
            position += 1
        }
        add()
        return statements
    }

    private var isComment: Bool { position + 1 < bytes.count && bytes[position + 1] == UInt8(ascii: "*") }

    private mutating func skipComment() {
        // One after the start, so that `/*/` doesn't end where it begins.
        position += 3
        while position < bytes.count, !(bytes[position] == UInt8(ascii: "/") && bytes[position - 1] == UInt8(ascii: "*")) { position += 1 }
        position += 1
    }

    private mutating func readString() -> ArraySlice<UInt8> {
        let start = position
        position += 1
        while position < bytes.count, bytes[position] != bytes[start] { position += bytes[position] == UInt8(ascii: "\\") ? 2 : 1 }
        position = min(position + 1, bytes.count)
        return bytes[start..<position]
    }
}
