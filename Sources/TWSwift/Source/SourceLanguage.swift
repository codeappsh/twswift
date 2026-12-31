/// How a file is read, by its extension.
enum SourceLanguage {
    case script, scriptWithTags
    case html, vue, svelte, astro
    case style, styleWithLineComments

    init(fileExtension: String) { self = Self.known[fileExtension.lowercased()] ?? .script }

    /// Templates of other languages, such as PHP, are read as HTML.
    static let known: [String: SourceLanguage] = {
        let extensions: [(SourceLanguage, String)] = [
            (.script, "ts mts cts"),
            (.scriptWithTags, "js jsx mjs cjs tsx"),
            (.html, "html htm xhtml php erb ejs hbs handlebars mustache njk twig liquid heex eex leex cshtml razor jinja jinja2 j2 templ gohtml tmpl"),
            (.html, "md markdown svg xml"),
            (.vue, "vue"), (.svelte, "svelte"), (.astro, "astro mdx"),
            (.style, "css pcss postcss"), (.styleWithLineComments, "scss less"),
        ]
        return Dictionary(uniqueKeysWithValues: extensions.flatMap { language, names in names.split(separator: " ").map { (String($0), language) } })
    }()

    /// Tags and text, with code in `<script>`.
    var isPage: Bool { [.html, .vue, .svelte, .astro].contains(self) }
    var isStyle: Bool { self == .style || self == .styleWithLineComments }
    /// `<>` is a tag too.
    var hasFragments: Bool { self != .html }
    /// `{value}` is code, between tags and in them.
    var hasBraces: Bool { [.scriptWithTags, .svelte, .astro].contains(self) }
    /// `//` starts a comment in a stylesheet.
    var hasLineCommentsInStyles: Bool { [.styleWithLineComments, .vue, .svelte, .astro].contains(self) }
    /// Tags can be a value in code.
    var hasTagsInCode: Bool { self == .scriptWithTags || self == .astro }
}
