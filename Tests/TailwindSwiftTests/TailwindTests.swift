import Foundation
import Testing
@testable import TailwindSwift

/// Compares with what Tailwind itself says, which `scripts/fixtures.mjs` writes.
struct TailwindTests {
    private static let fixtures = Bundle.module.resourceURL!.appending(path: "Fixtures")
    private static let stylesheet = TailwindStylesheet(fixtures.appending(path: "project/app.css"))
    private static let tailwind = Tailwind(stylesheet)
    private static let betterNames = BetterNames(tailwind)

    private static func lines(of name: String) throws -> [String] {
        try String(contentsOf: fixtures.appending(path: name), encoding: .utf8).split(separator: "\n").map(String.init)
    }

    @Test func hasEveryClass() throws {
        let expected = Set(try Self.lines(of: "classes.txt"))
        let own: Set = ["card"]
        let names = Set(Self.tailwind.classes.map(\.name)).subtracting(own).filter { !$0.contains("brand") }
        #expect(expected.subtracting(names).sorted() == [])
        #expect(names.subtracting(expected).sorted() == [])
    }

    @Test func findsTheSameBetterNames() throws {
        for line in try Self.lines(of: "canonical.txt") {
            let names = line.split(separator: " ").map(String.init)
            #expect(Self.betterNames.name(for: names[0]) ?? names[0] == names[1], "\(names[0])")
        }
    }

    @Test func suggestsTheClosestFirst() throws {
        let padding = try #require(Self.tailwind.suggestions(for: "p-4").first)
        #expect(padding.name == "p-4")
        #expect(padding.css == "padding: 1rem (16px)")
        #expect(Self.tailwind.suggestions(for: "hov").first?.isVariant == true)
    }

    @Test func knowsClassesThatAreNotListed() {
        #expect(Self.tailwind.suggestions(for: "p-13").first?.css == "padding: 3.25rem (52px)")
        #expect(Self.tailwind.suggestions(for: "bg-red-500/33").first?.name == "bg-red-500/33")
    }

    @Test func readsTheProject() {
        #expect(Self.tailwind.suggestions(for: "bg-brand").first?.color?.text == "#ff6600")
        #expect(Self.tailwind.suggestions(for: "card").first?.css == "padding: 1rem; container-type: size")
        #expect(Self.stylesheet.isCurrent)
    }
}
