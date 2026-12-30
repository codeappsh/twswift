import Foundation

/// Finds the best way to place the letters of a word, in order, in a path.
/// Letters next to each other and letters that start a word score higher; gaps cost a little.
struct Matcher {
    private static let none = Int32.min / 2
    /// For each letter of the word, a row with the best score when it is placed at each position.
    private var table: [Int32] = []
    private var width = 0
    /// The first and last place each letter can have, so most of the table is never touched.
    private var earliest: [Int] = []
    private var latest: [Int] = []
    private var start = 0
    private var end = 0

    /// Nil when the word doesn't match. Prefers a match in the name over one across the path.
    mutating func score(
        _ word: [UInt8], in text: UnsafeBufferPointer<UInt8>, _ bonus: UnsafeBufferPointer<UInt8>, path: Range<Int>, nameStart: Int
    ) -> Int? {
        if let score = place(word, in: text, bonus, range: nameStart..<path.upperBound) { return score + 4 * word.count }
        return place(word, in: text, bonus, range: path)
    }

    private mutating func place(
        _ word: [UInt8], in text: UnsafeBufferPointer<UInt8>, _ bonus: UnsafeBufferPointer<UInt8>, range: Range<Int>
    ) -> Int? {
        if earliest.count != word.count {
            earliest = Array(repeating: 0, count: word.count)
            latest = earliest
        }
        start = range.lowerBound
        width = range.count
        guard findPlaces(of: word, in: text, range: range) else { return nil }
        if table.count < word.count * width { table = Array(repeating: 0, count: word.count * width * 2) }
        fillFirstRow(word[0], in: text, bonus)
        for row in 1..<max(1, word.count) { fill(row, with: word[row], in: text, bonus) }
        return chooseEnd(of: word, in: text, rangeEnd: range.upperBound)
    }

    private mutating func fillFirstRow(_ letter: UInt8, in text: UnsafeBufferPointer<UInt8>, _ bonus: UnsafeBufferPointer<UInt8>) {
        for column in earliest[0]...latest[0] {
            // The bonus counts twice, so that a match starts at the start of a word.
            table[column] = text[start + column] == letter ? 16 + 2 * Int32(bonus[start + column]) : Self.none
        }
    }

    private mutating func fill(
        _ row: Int, with letter: UInt8, in text: UnsafeBufferPointer<UInt8>, _ bonus: UnsafeBufferPointer<UInt8>
    ) {
        let current = row * width
        let previous = current - width
        let places = earliest[row - 1]...latest[row - 1]
        var afterGap = Self.none
        var next = places.lowerBound
        for column in earliest[row]...latest[row] {
            while next <= column - 2 {
                afterGap = max(afterGap - 1, next <= places.upperBound ? table[previous + next] - 3 : Self.none)
                next += 1
            }
            guard text[start + column] == letter else { table[current + column] = Self.none; continue }
            let adjacent = places.contains(column - 1) ? table[previous + column - 1] + 8 : Self.none
            let best = max(adjacent, afterGap)
            table[current + column] = best < Self.none / 2 ? Self.none : best + 16 + Int32(bonus[start + column])
        }
    }

    private mutating func chooseEnd(of word: [UInt8], in text: UnsafeBufferPointer<UInt8>, rangeEnd: Int) -> Int {
        let row = word.count - 1
        var best = Self.none
        for column in earliest[row]...latest[row] where text[start + column] == word[row] {
            // A match that reaches the end of the name, or its extension, is more exact.
            let after = start + column + 1
            let score = table[row * width + column] + (after == rangeEnd || text[after] == UInt8(ascii: ".") ? 6 : 0)
            if score > best { best = score; end = column }
        }
        return max(0, Int(best))
    }

    /// Finds where each letter can be at the earliest and at the latest. False when the word doesn't fit.
    private mutating func findPlaces(of word: [UInt8], in text: UnsafeBufferPointer<UInt8>, range: Range<Int>) -> Bool {
        var letter = 0
        for position in range where letter < word.count && text[position] == word[letter] {
            earliest[letter] = position - start
            letter += 1
        }
        guard letter == word.count else { return false }
        for position in range.reversed() where letter > 0 && text[position] == word[letter - 1] {
            letter -= 1
            latest[letter] = position - start
        }
        return true
    }

    /// Where the letters of the word scored last were placed.
    func positions(of word: [UInt8]) -> [Int] {
        var column = end
        var positions = [start + column]
        for row in stride(from: word.count - 1, to: 0, by: -1) {
            let previous = (row - 1) * width
            func value(_ from: Int) -> Int32 {
                table[previous + from] + (from == column - 1 ? 8 : -3 - Int32(column - from - 2))
            }
            let places = earliest[row - 1]...min(latest[row - 1], column - 1)
            column = places.max { value($0) < value($1) } ?? places.lowerBound
            positions.append(start + column)
        }
        return positions
    }
}
