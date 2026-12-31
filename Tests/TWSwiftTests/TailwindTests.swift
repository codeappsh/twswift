import Testing
@testable import TWSwift

struct TailwindTests {
    @Test func suggestsTheClosestFirst() throws {
        let padding = try #require(Fixtures.tailwind.suggestions(for: "p-4").first)
        #expect(padding.name == "p-4")
        #expect(padding.css == "padding: 1rem (16px)")
        #expect(Fixtures.tailwind.suggestions(for: "hov").first?.isVariant == true)
    }

    @Test func knowsClassesThatAreNotListed() {
        #expect(Fixtures.tailwind.suggestions(for: "p-13").first?.css == "padding: 3.25rem (52px)")
        #expect(Fixtures.tailwind.suggestions(for: "bg-red-500/33").first?.name == "bg-red-500/33")
    }

    @Test func suggestsTheOppositeOfScreens() {
        #expect(Fixtures.tailwind.suggestions(for: "not-s").contains { $0.name == "not-sm:" && $0.css == "@media not (width >= 40rem)" })
    }

    @Test func readsTheProject() {
        #expect(Fixtures.tailwind.suggestions(for: "bg-brand").first?.color?.text == "#ff6600")
        #expect(Fixtures.tailwind.suggestions(for: "card").first?.css == "padding: 1rem; container-type: size")
        #expect(Fixtures.stylesheet.isCurrent)
    }
}
