# tailwind-swift

What an editor needs to know about [Tailwind CSS](https://tailwindcss.com) 4, in Swift. It runs without Node.

- Suggests classes and variants for what is typed so far, with their CSS and their color
- Reads the project's own theme, utilities and variants from its stylesheet
- Finds shorter or newer names, such as `w-4` for `w-[16px]`, like Tailwind's `canonicalizeCandidates`

It doesn't generate stylesheets. [Code](https://github.com/codeappsh/code), a code editor for the Mac, uses it.

## Use

```swift
.package(url: "https://github.com/codeappsh/tailwind-swift.git", exact: "0.1.0")
```

```swift
import TailwindSwift

// The CSS file with `@import "tailwindcss"` in it. The project's packages have to be installed.
let stylesheet = TailwindStylesheet(URL(filePath: "/path/to/app.css"))
let tailwind = Tailwind(stylesheet)

tailwind.suggestions(for: "p-4").first?.css  // padding: 1rem (16px)
tailwind.suggestions(for: "bg-red").first?.color

let betterNames = BetterNames(tailwind)
betterNames.name(for: "md:mt-[4px]")  // md:mt-1
betterNames.name(for: "flex")         // nil, it is fine as it is
```

Making a `Tailwind` and its `BetterNames` reads everything once, so keep both. When `stylesheet.isCurrent` is false, a file has changed and it's time for new ones.

Give `suggestions` only the part after the last variant: `p-4` of `hover:p-4`.

## Limits

- Plugins written in JavaScript are not read, and neither are utilities with a star, such as `@utility tab-*`.
- Values in brackets get better names, but no suggestions.

## Tests

`swift test` compares the class list and the better names with those of Tailwind 4.3.5. For a new version, write its answers with `node scripts/fixtures.mjs <project>/node_modules/tailwindcss`, and change `Rules/TailwindClasses.txt` until the tests pass.

## License

[MIT](LICENSE). The lists come from Tailwind CSS, which has [the same license](NOTICE.md).
