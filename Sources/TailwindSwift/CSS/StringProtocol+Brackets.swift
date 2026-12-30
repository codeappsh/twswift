extension StringProtocol {
    /// Splits where the separator isn't inside brackets.
    func split(outside opening: String, _ closing: String, at separator: Character) -> [String] {
        var parts = [""]
        var depth = 0
        for character in self {
            if opening.contains(character) { depth += 1 } else if closing.contains(character) { depth -= 1 }
            if character == separator, depth == 0 { parts.append("") } else { parts[parts.count - 1].append(character) }
        }
        return parts
    }
}
