import Foundation

/// The CSS file Tailwind starts from, with everything it imports.
public struct TailwindStylesheet: Sendable {
    private(set) var theme = TailwindTheme()
    /// From `@utility`.
    private(set) var utilities: [TailwindRule] = []
    /// From `@custom-variant`.
    private(set) var variants: [TailwindVariant] = []
    private(set) var prefix: String?
    /// Every file that was read, and when it was last changed.
    private(set) var files: [URL: Date] = [:]
    /// Imports that weren't found, such as those of a package that isn't installed yet.
    private var missing: [Import] = []

    private struct Import {
        let path: String
        let file: URL
        var target: URL? { StylesheetLocation.find(path, from: file) }
    }

    /// Reads the file, which has `@import "tailwindcss"` in it. Packages are looked up in `node_modules`.
    public init(_ url: URL) { read(url) }

    /// False when one of the files was changed since, or when one that was missing can be there now.
    public var isCurrent: Bool {
        !files.isEmpty && files.allSatisfy { Self.date(of: $0.key) == $0.value } && !missing.contains { $0.target.flatMap(Self.date) != nil }
    }

    /// The imports that weren't found. With `tailwindcss` among them, the project's packages aren't installed.
    public var missingImports: [String] { missing.map(\.path) }

    private static func date(of url: URL) -> Date? {
        (try? FileManager.default.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date
    }

    // MARK: Reading

    private mutating func read(_ url: URL) {
        let url = url.resolvingSymlinksInPath()
        guard files[url] == nil, let date = Self.date(of: url), let text = try? String(contentsOf: url, encoding: .utf8) else { return }
        files[url] = date
        for statement in CSSReader.read(text) { add(statement, from: url) }
    }

    private mutating func add(_ statement: CSSStatement, from url: URL) {
        let words = statement.text.split(separator: " ", maxSplits: 1).map(String.init)
        guard let kind = words.first else { return }
        let rest = words.count > 1 ? words[1] : ""
        switch (kind, statement.body) {
        case ("@import", nil), ("@reference", nil): addImport(rest, from: url)
        case ("@layer", let body?): body.forEach { add($0, from: url) }
        case ("@theme", let body?): body.compactMap(\.declaration).forEach { theme.set($0.name, to: $0.value) }
        case ("@utility", let body?): addUtility(rest, body)
        case ("@custom-variant", let body): addVariant(rest, body)
        case (_, let body?) where kind.hasPrefix(":root"): body.compactMap(\.declaration).forEach { theme.setVariable($0.name, to: $0.value) }
        // Themes also keep their colors in selectors of their own, such as `[data-scheme="light"]`.
        case (_, let body?): body.compactMap(\.declaration).forEach { theme.setVariable($0.name, to: $0.value, replacing: false) }
        default: break
        }
    }

    private mutating func addImport(_ text: String, from url: URL) {
        if let function = CSSFunction.first(["prefix"], in: text) { prefix = function.arguments[0] }
        let quoted = text.split(whereSeparator: { $0 == "\"" || $0 == "'" })
        let path = quoted.first { $0 != "url(" }.map(String.init)
        guard let path else { return }
        let found = Import(path: path, file: url)
        if let target = found.target, Self.date(of: target) != nil { read(target) } else { missing.append(found) }
    }

    private mutating func addUtility(_ name: String, _ body: [CSSStatement]) {
        // A star stands for values only Tailwind can work out.
        guard !name.hasSuffix("*") else { return }
        let css = body.filter { $0.body == nil }.map(\.text) + (body.contains { $0.body != nil } ? ["…"] : [])
        utilities.append(TailwindRule(name: name, values: [], css: css.joined(separator: "; "), isNegative: false))
    }

    /// `@custom-variant dark (&:is(.dark *))`, or with a body in braces.
    private mutating func addVariant(_ text: String, _ body: [CSSStatement]?) {
        let parts = text.split(separator: " ", maxSplits: 1).map(String.init)
        guard let name = parts.first else { return }
        let selector = parts.count > 1 ? String(parts[1].dropFirst().dropLast()) : body?.first?.text ?? ""
        variants.append(TailwindVariant(name: name, css: selector))
    }
}
