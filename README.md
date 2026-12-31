# twswift

[Tailwind CSS](https://tailwindcss.com) 4 for Mac apps and code editors, in native Swift.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/speed-dark.svg">
  <img alt="Milliseconds, lower is better. List every class: Tailwind 40, twswift 14. Show the CSS of every class: Tailwind 237, twswift 91. Find better names for 11,000 classes: Tailwind 1,157, twswift 293." src="docs/speed-light.svg">
</picture>

## What it does

- **Suggests classes** while you type, with their CSS and their color.
- **Fixes classes** that have a better name, such as `w-4` for `w-[16px]`.
- **Knows your project:** its own colors, sizes, classes and variants.
- **Works on its own**, without Node.

It doesn't build stylesheets. That stays Tailwind's job.

## Fix your project

In a project that uses Tailwind CSS 4:

```bash
npx @codeappsh/twswift        # shows what could be better
npx @codeappsh/twswift --fix  # replaces it in your files
```

<sub>Runs on Macs with Apple silicon and macOS 13 or later.</sub>

## Use it in your app

Add the Swift package:

```swift
.package(url: "https://github.com/codeappsh/twswift.git", branch: "main")
```

Then point it at the CSS file that imports Tailwind:

```swift
import TWSwift

let tailwind = Tailwind(TailwindStylesheet(URL(filePath: "/path/to/app.css")))
tailwind.suggestions(for: "p-4").first?.css  // padding: 1rem (16px)

let betterNames = BetterNames(tailwind)
betterNames.name(for: "md:mt-[4px]")  // md:mt-1
```

## More

[Guide for editors](docs/editor.md) · [Updating to a new Tailwind](docs/updating.md) · [Benchmarks](docs/benchmarks.md) · [Publishing](docs/publishing.md)

[MIT](LICENSE). Used in [Code](https://github.com/codeappsh/code), a code editor for the Mac. Not affiliated with Tailwind Labs, see [NOTICE](NOTICE.md).
