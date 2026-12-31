# TWswift

<p>
<a href="https://www.npmjs.com/package/twswift"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/badges/npm-dark.svg"><img alt="npm package" src="docs/badges/npm-light.svg"></picture></a>
<a href="#get-started"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/badges/macos-dark.svg"><img alt="macOS 13 or later" src="docs/badges/macos-light.svg"></picture></a>
<a href="LICENSE"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/badges/license-dark.svg"><img alt="License: MIT" src="docs/badges/license-light.svg"></picture></a>
</p>

Tailwind linter and autocomplete, written in Swift.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/speed-dark.svg">
  <img alt="Milliseconds, lower is better. Fix classes in shadcn/ui: Tailwind 2,166, TWswift 418. Fix classes in Cal.com: Tailwind 4,545, TWswift 308. Suggest classes: Tailwind 40, TWswift 15." src="docs/speed-light.svg">
</picture>

## What it does

- **Cleaner code:** turns `w-[16px]` into `w-4`, and old names such as `flex-grow` into `grow`.
- **Conflicting classes:** warns when two classes clash, such as `p-2 p-4`.
- **Suggestions as you type:** shows matching classes with their CSS and color.
- **Your own theme:** includes the colors, sizes and classes from your CSS files.
- **Small and native:** 0.5 MB of pure Swift, with no dependencies.

## Get started

```bash
npm install twswift
npx twswift
```

Shows which classes can be fixed, and which ones conflict.

### Fix classes in your files

```bash
npx twswift --fix
```

<sub>Runs on Macs with Apple silicon and macOS 13 or later. Works with Tailwind CSS 4.</sub>

## Fully native for Mac apps

Add TWswift to your Mac app or code editor as a Swift package for suggestions, fixes and conflict warnings. It runs without Node or a
language server.

```swift
import TWSwift

let tailwind = Tailwind(TailwindStylesheet(cssFile))
let suggestions = tailwind.suggestions(for: "p-4")
```

[See editor guide](docs/editor.md)

## More

[Benchmarks](docs/benchmarks.md) · [Editor guide](docs/editor.md) · [Working on TWswift](docs/development.md)

MIT. Not affiliated with Tailwind Labs. See [LICENSE](LICENSE) and [NOTICE](NOTICE.md).
