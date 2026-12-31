# Guide for editors

## Keep what you made

Making a `Tailwind` reads the whole project, and making its `BetterNames` works out what every class does. Keep both, and use them away from the main thread.

```swift
let stylesheet = TailwindStylesheet(file)
let tailwind = Tailwind(stylesheet)
let betterNames = BetterNames(tailwind)
```

When `stylesheet.isCurrent` is false, a file has changed or a package was installed, and it's time for new ones.

The project's packages have to be installed, because the theme comes from `node_modules/tailwindcss`.

## Suggestions

Give `suggestions` only the part after the last variant: `p-4` of `hover:p-4`. Each suggestion says which of its letters matched, and `isVariant` tells that a class still has to follow.

## Better names

`name(for:)` takes a whole class with its variants. It gives nil when the class is fine as it is, or when it isn't one.

## Class names in a file

`ClassName.all` finds the classes in a file, with their places. It knows JSX, HTML, Vue, Svelte, Astro, stylesheets and most templates. `ClassName.replace` puts other names in their place.

```swift
let classes = ClassName.all(in: text, fileExtension: "tsx")
let better = Dictionary(classes.compactMap { item in betterNames.name(for: item.name).map { (item.name, $0) } }) { first, _ in first }
let fixed = ClassName.replace(classes, in: text, with: better)
```

In a project with several stylesheets, `TailwindStylesheet.nearest(to:among:)` says which one a file belongs to.

## What it doesn't know

- Plugins written in JavaScript.
- Utilities with a star, such as `@utility tab-*`.
- Values in brackets get better names, but no suggestions.
