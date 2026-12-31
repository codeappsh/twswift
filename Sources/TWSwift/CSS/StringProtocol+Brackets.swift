extension StringProtocol {
    /// Splits where the separator isn't inside brackets. All of these have to be ASCII.
    func split(outside opening: String, _ closing: String, at separator: Character) -> [String] {
        let separator = separator.asciiValue
        var parts: [String] = []
        var depth = 0
        var start = startIndex
        for index in utf8.indices {
            let byte = utf8[index]
            if opening.utf8.contains(byte) { depth += 1 } else if closing.utf8.contains(byte) { depth -= 1 }
            guard byte == separator, depth == 0 else { continue }
            parts.append(String(self[start..<index]))
            start = utf8.index(after: index)
        }
        return parts + [String(self[start...])]
    }
}
