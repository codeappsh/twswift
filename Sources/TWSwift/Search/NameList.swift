import Foundation

/// Many names, stored end to end so a search reads memory in order.
struct NameList: Sendable {
    private var bytes: [UInt8] = []
    private var bonus: [UInt8] = []
    private var ends: [Int] = []
    private var letters: [UInt64] = []

    struct Match: Comparable {
        let index: Int
        let rank: Int

        /// Of equal ranks, the first in the list is the better one.
        static func < (a: Match, b: Match) -> Bool { (a.rank, b.index) < (b.rank, a.index) }
    }

    init(_ names: [String]) {
        for name in names {
            let folded = FoldedText(name: Array(name.utf8))
            bytes += folded.bytes
            bonus += folded.bonus
            ends.append(bytes.count)
            letters.append(folded.letters)
        }
    }

    /// The names with these letters in this order, the best first.
    func search(_ word: String, limit: Int) -> [Match] {
        let word = FoldedText.fold(Array(word.utf8))
        guard !word.isEmpty, word.count < 100 else { return ends.indices.prefix(limit).map { Match(index: $0, rank: 0) } }
        let wanted = FoldedText.letterSet(word)
        var matcher = Matcher()
        var matches: [Match] = []
        for index in ends.indices where letters[index] & wanted == wanted {
            if let score = score(word, at: index, with: &matcher) { matches.append(Match(index: index, rank: rank(score, of: word, at: index))) }
        }
        return Array(matches.sorted(by: >).prefix(limit))
    }

    /// Which letters of a name matched.
    func positions(of word: String, at index: Int) -> [Int] {
        let word = FoldedText.fold(Array(word.utf8))
        var matcher = Matcher()
        guard !word.isEmpty, score(word, at: index, with: &matcher) != nil else { return [] }
        return matcher.positions(of: word).map { $0 - range(of: index).lowerBound }.sorted()
    }

    private func range(of index: Int) -> Range<Int> { (index == 0 ? 0 : ends[index - 1])..<ends[index] }

    private func score(_ word: [UInt8], at index: Int, with matcher: inout Matcher) -> Int? {
        let range = range(of: index)
        return bytes.withUnsafeBufferPointer { text in
            bonus.withUnsafeBufferPointer { bonus in
                matcher.score(word, in: text, bonus, path: range, nameStart: range.lowerBound)
            }
        }
    }

    /// Names that start with the word come first, and shorter ones win a tie.
    private func rank(_ score: Int, of word: [UInt8], at index: Int) -> Int {
        let range = range(of: index)
        return (score + (bytes[range].starts(with: word) ? 40 : 0)) << 10 - range.count
    }
}
