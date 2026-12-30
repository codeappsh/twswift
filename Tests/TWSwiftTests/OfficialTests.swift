import Foundation
import Testing
@testable import TWSwift

/// Compares with what Tailwind itself says, which `scripts/fixtures.mjs` writes.
///
/// Some answers differ on purpose, such as CSS that is shown in short. Those lines are in `differences.txt`,
/// so when Tailwind changes one of them, it has to be looked at again.
struct OfficialTests {
    private static let known = Set((try? lines(of: "differences.txt")) ?? [])

    @Test func hasEveryClass() throws {
        let expected = Set(try Self.lines(of: "classes.txt"))
        let names = Set(Fixtures.tailwind.classes.map(\.name)).subtracting(["card"]).filter { !$0.contains("brand") }
        #expect(expected.subtracting(names).sorted() == [])
        #expect(names.subtracting(expected).sorted() == [])
    }

    @Test(arguments: Subject.allCases)
    func saysTheSame(_ subject: Subject) throws {
        #expect(try Self.differences(in: subject).filter { !Self.known.contains($0) } == [])
    }

    /// Lines that are the same by now, or that Tailwind doesn't say anymore, would hide the next change.
    @Test func hasNoOldDifferences() throws {
        #expect(Self.known.subtracting(try Subject.allCases.flatMap(Self.differences)).sorted() == [])
    }

    /// `ACCEPT_DIFFERENCES=1 swift test` keeps the differences there are now, after you looked at them.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["ACCEPT_DIFFERENCES"] != nil))
    func acceptDifferences() throws {
        let lines = try Subject.allCases.flatMap(Self.differences)
        let file = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "Fixtures/differences.txt")
        try Data((lines.joined(separator: "\n") + "\n").utf8).write(to: file)
    }

    // MARK: Comparing

    enum Subject: String, CaseIterable { case css, variants, canonical }

    /// The lines of Tailwind that say something else than this package.
    private static func differences(in subject: Subject) throws -> [String] {
        let isSame = switch subject {
        case .css: hasSameCSS
        case .variants: hasSameSelector
        case .canonical: hasSameBetterName
        }
        return try lines(of: subject.rawValue + ".txt").filter { !isSame($0) }
    }

    private static func hasSameCSS(_ line: String) -> Bool {
        let (name, css) = parts(of: line)
        guard let item = Fixtures.tailwind.classNamed(name) else { return false }
        let shown = Fixtures.tailwind.css(of: item, color: Fixtures.tailwind.color(of: item)).replacing(/\s\(-?[\d.]+px\)$/, with: "")
        let ours = comparable(shown), official = comparable(css)
        return ours == official || ours == official.filter { !$0.hasPrefix("--tw-") }
    }

    private static func hasSameSelector(_ line: String) -> Bool {
        let (name, selector) = parts(of: line)
        return Fixtures.tailwind.variants.first { $0.name == name }?.css == selector
    }

    private static func hasSameBetterName(_ line: String) -> Bool {
        let names = line.split(separator: " ").map(String.init)
        return Fixtures.betterNames.name(for: names[0]) ?? names[0] == names[1]
    }

    // MARK: Helpers

    private static func lines(of name: String) throws -> [String] {
        try String(contentsOf: Fixtures.folder.appending(path: name), encoding: .utf8).split(separator: "\n").map(String.init)
    }

    private static func parts(of line: String) -> (name: String, css: String) {
        let parts = line.split(separator: " | ", maxSplits: 1).map(String.init)
        return (parts[0], parts.last ?? "")
    }

    /// The declarations, with variables filled in and written the same way.
    private static func comparable(_ css: String) -> Set<String> {
        Set(CSSFunction.split(css, at: ";").filter { !$0.isEmpty }.map { declaration in
            guard let colon = declaration.firstIndex(of: ":") else { return declaration }
            let value = Fixtures.tailwind.theme.resolve(declaration[declaration.index(after: colon)...].trimmingCharacters(in: .whitespaces))
            return declaration[..<colon] + ": " + (CSSColor(value)?.text ?? CSSText.meaning(value))
        })
    }
}
