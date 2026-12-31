import Testing
@testable import TWSwift

@Suite struct ClassNameTests {
    @Test(arguments: [
        ("tsx", #"<p className="w-4 md:h-2">Don't class="no"</p>"#, "w-4 md:h-2"),
        ("tsx", #"const a = <T,>(x: T) => cn("a", x && 'b c', { d: x }, `e ${x} f g-${x} ${x}h`)"#, "a b c e f"),
        ("tsx", #"<a title="no" className={x === "no" ? "a" : `b`} />"#, "no a b"),
        ("tsx", #"<p className="a">{t("no")}<b>{f("no")}</b></p>"#, "a"),
        ("tsx", "cn(/[\"'] no/, \"a\") // cn('no')\n/* cn('no') */", "a"),
        ("tsx", "const s = cva(\"a\", { variants: { size: { sm: \"b\" } } }); f(\"no\")", "a b"),
        ("ts", "const x = tw`a b`; const y = `no`", "a b"),
        ("html", #"<!-- <p class="no"> --><p class='a b' id="no">it's</p><script>const x = "no"; el.className = "c"</script>"#, "a b c"),
        ("vue", #"<p :class="{ 'a': x, 'b': y }" class="c">{{ "no" }}</p><style>.x { @apply d e; }</style>"#, "a b c d e"),
        ("svelte", #"<p class="a {x ? 'b' : 'c'} d" id="no" class:active={x}>it's</p>"#, "a b c d"),
        ("astro", "---\nconst c = cn('a')\n---\n<p class=\"b\" class:list={['c', { d: x }]}>it's</p>", "a b c"),
        ("css", "@import \"no\"; .a { @apply b hover:c; color: red; /* @apply no; */ @apply d /* no */ e }", "b hover:c d e"),
        ("scss", "// @apply no;\n.a { @apply b }", "b"),
        ("php", #"<?php $class = "a"; ?><p class="b">it's</p>"#, "a b"),
    ])
    func findsClassNames(fileExtension: String, text: String, names: String) {
        let found = ClassName.all(in: text, fileExtension: fileExtension)
        #expect(found.map(\.name).joined(separator: " ") == names)
        let characters = Array(text.utf16)
        #expect(found.allSatisfy { String(decoding: characters[$0.range], as: UTF16.self) == $0.name })
    }

    /// Text that ends in the middle of something, at every place.
    @Test func readsUnfinishedText() {
        let text = #"---\n<p :class="{ 'a': `b ${x}` }" {y}>{{ /x/ }}<!-- c --><style>/* */ "d\"" </style><script>'\\"# + "\\"
        for fileExtension in ["tsx", "ts", "html", "vue", "svelte", "astro", "css", "scss"] {
            for length in 0...text.count { _ = ClassName.all(in: String(text.prefix(length)), fileExtension: fileExtension) }
        }
    }

    @Test func replacesOnlyTheNames() {
        let text = "<p className=\"w-[16px] 👋 w-[16px]\">w-[16px]</p>\r\n"
        let names = ClassName.all(in: text, fileExtension: "tsx")
        #expect(ClassName.replace(names, in: text, with: ["w-[16px]": "w-4"]) == "<p className=\"w-4 👋 w-4\">w-[16px]</p>\r\n")
    }
}
