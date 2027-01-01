import Testing
@testable import TWSwift

struct ClassConflictTests {
    @Test func forgetsNamesWhenThereAreTooMany() {
        var known = KnownAnswers<String?>()
        let limit = KnownAnswers<String?>.limit
        for number in 0..<limit { known.remember(nil, for: "p-\(number)") }
        #expect(known.count == limit)
        known.remember("padding", for: "p-4.5")
        #expect(known.count == 1)
        #expect(known["p-4.5"] == "padding")
    }

    @Test(arguments: [
        ("p-2 flex p-4", "p-2+p-4"),
        ("p-2 w-4 p-[3px] h-4 w-8", "p-2+p-[3px] w-4+w-8"),
        ("p-4 p-4", "p-4+p-4"),
        ("p-2! p-4", "p-2!+p-4"),
        ("hover:p-2 p-4 md:p-6", ""),
        ("md:hover:p-2 md:hover:p-4", "md:hover:p-2+md:hover:p-4"),
        ("data-[open]:p-2 data-open:p-4", "data-[open]:p-2+data-open:p-4"),
        ("flex hidden", "flex+hidden"),
        ("px-2 p-4 pt-1", ""),
        ("text-sm text-red-500 text-center", ""),
        ("text-sm text-[13px]", ""),
        ("text-sm/6 text-lg", "text-sm/6+text-lg"),
        ("text-red-500/50 text-[#fff]", "text-red-500/50+text-[#fff]"),
        ("blur-sm invert rotate-x-2 rotate-y-2 shadow ring-2 ordinal tabular-nums", ""),
        ("from-red-500 from-50% to-blue-500", ""),
        ("mx-2 space-x-2 border-red-500 divide-red-500 border-2 border-dashed", ""),
        ("transition-colors transition duration-200 ease-in", "transition-colors+transition"),
        ("bg-red-500 [background-color:blue]", "bg-red-500+[background-color:blue]"),
        ("bg-muted bg-red-500 bg-[repeating-linear-gradient(45deg,red,blue)] bg-[url(/a.png)] bg-[center_top]", "bg-[repeating-linear-gradient(45deg,red,blue)]+bg-[url(/a.png)]"),
        ("border-[clamp(1px,1vw,3px)] border-2 border-red-500", "border-[clamp(1px,1vw,3px)]+border-2"),
        ("notaclass notaclass", ""),
    ])
    func findsConflicts(classes: String, expected: String) {
        #expect(Self.find("<p className=\"\(classes)\" />") == expected)
    }

    @Test func leavesOtherStringsAlone() {
        #expect(Self.find(#"<p className={cn("p-2", big && "p-4", `m-2 ${x} m-4`)} />"#) == "")
        #expect(Self.find("<p className=\"\n  p-2\n  p-4\n\" />") == "p-2+p-4")
    }

    private static func find(_ text: String) -> String {
        var conflicts = ClassConflicts(Fixtures.tailwind)
        return conflicts.find(among: ClassName.all(in: text, fileExtension: "tsx"), in: text)
            .map { $0.map(\.name).joined(separator: "+") }.joined(separator: " ")
    }
}
