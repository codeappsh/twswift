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

## What it doesn't know

- Plugins written in JavaScript.
- Utilities with a star, such as `@utility tab-*`.
- Values in brackets get better names, but no suggestions.
