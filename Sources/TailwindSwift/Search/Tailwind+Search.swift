import Foundation

extension Tailwind {
    public struct Suggestion: Sendable {
        public let name: String
        /// What it does, in short, such as `padding: 1rem (16px)`.
        public let css: String
        public var color: CSSColor?
        /// Which letters of the name matched.
        public var matched: [Int] = []
        /// A class comes after it.
        public var isVariant = false
    }

    /// What can stand where this word is, the best first. Variants before the word have to be left out.
    public func suggestions(for word: String, limit: Int = 100) -> [Suggestion] {
        // Tailwind 4 has it at the end, but at the start it can still be typed.
        let isImportant = word.hasPrefix("!")
        let word = isImportant ? String(word.dropFirst()) : word
        guard !word.contains(where: { "[(".contains($0) }) else { return [] }
        let found = typedClass(word) ?? opacities(of: word) ?? search(word, limit: limit)
        return isImportant ? found.filter { !$0.isVariant }.map(\.important) : found
    }

    // MARK: The list

    private func search(_ word: String, limit: Int) -> [Suggestion] {
        let classes = classNames.search(word, limit: limit).map { (match: $0, isVariant: false) }
        let variants = variantNames.search(word, limit: limit).map { (match: $0, isVariant: true) }
        let matches = (classes + variants).sorted { $0.match.rank > $1.match.rank }
        // Letters scattered over a name are only worth showing when nothing fits better.
        let lowest = (matches.first?.match.rank ?? 0) / 2
        return matches
            .prefix { $0.match.rank >= lowest }
            .prefix(limit)
            .map { $0.isVariant ? variant($0.match.index, word) : listedClass($0.match.index, word) }
    }

    private func suggestion(_ item: Class, matched: [Int] = []) -> Suggestion {
        let color = color(of: item)
        return Suggestion(name: item.name, css: css(of: item, color: color), color: color, matched: matched)
    }

    private func listedClass(_ index: Int, _ word: String) -> Suggestion {
        suggestion(classes[index], matched: classNames.positions(of: word, at: index))
    }

    private func variant(_ index: Int, _ word: String) -> Suggestion {
        let variant = variants[index]
        return Suggestion(name: variant.name + ":", css: variant.css, matched: variantNames.positions(of: word, at: index), isVariant: true)
    }

    // MARK: Endless ones

    /// `p-13` is a class too, but not one in the list.
    private func typedClass(_ word: String) -> [Suggestion]? {
        guard word.last?.isNumber == true, !isListed(word) else { return nil }
        let typed = rules.indices.compactMap { index -> Suggestion? in
            let rule = rules[index]
            guard !rule.values.isEmpty, word.hasPrefix(rule.name),
                  let choice = rule.choice(typed: word.dropFirst(rule.name.count)) else { return nil }
            return suggestion(Class(name: word, rule: index, value: choice.css), matched: Array(0..<word.count))
        }
        return typed.isEmpty ? nil : typed + search(word, limit: 20)
    }

    /// `bg-red-500/50`
    private func opacities(of word: String) -> [Suggestion]? {
        guard let slash = word.lastIndex(of: "/"),
              let index = classIndex[String(word[..<slash])], let color = color(of: classes[index]) else { return nil }
        let item = classes[index]
        let typed = word[word.index(after: slash)...]
        let listed = TailwindRule.percentages.map(String.init).filter { $0.hasPrefix(typed) }
        let all = Int(typed).map { $0 <= 100 && !listed.contains(String(typed)) } == true ? [String(typed)] + listed : listed
        return all.map { opacity in
            let faded = color.opacity(Double(opacity)! / 100)
            let css = rules[item.rule].css.replacing("{}", with: faded.text)
            return Suggestion(name: item.name + "/" + opacity, css: css, color: faded, matched: Array(0..<word.count))
        }
    }
}

private extension Tailwind.Suggestion {
    var important: Self { Self(name: name + "!", css: css, color: color, matched: matched, isVariant: isVariant) }
}
