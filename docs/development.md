# Working on TWswift

Run the tests with `swift test`.

## Updating to a new Tailwind

The tests compare this package with what Tailwind says itself. It follows Tailwind 4.3.5 now.

1. Install the new version in any project, and write down its answers:

   ```bash
   node scripts/fixtures.mjs <project>/node_modules/tailwindcss
   ```

2. Run `swift test`. It lists every class, CSS, variant and fix that differs.
3. Fix them. A new class is usually one line in `Rules/TailwindClasses.txt`.
4. Some differences are fine, such as CSS that is shown in short. When only those are left, keep them and look through what changed in `differences.txt`:

   ```bash
   ACCEPT_DIFFERENCES=1 swift test
   git diff Tests/TWSwiftTests/Fixtures/differences.txt
   ```

5. Change the version on this page and in `NOTICE.md`.

Colors and sizes need no update. They come from the version that a project has installed.

### Where to look

| Here | In [Tailwind](https://github.com/tailwindlabs/tailwindcss/tree/v4.3.5/packages/tailwindcss/src) |
| --- | --- |
| `Rules/TailwindClasses.txt` | `utilities.ts` |
| `Rules/TailwindVariants.txt`, `TailwindVariant.swift` | `variants.ts` |
| `Rules/TailwindTheme.swift` | `theme.ts` |
| `Stylesheet/` | `at-import.ts`, and the start of `index.ts` |
| `CSS/` | `css-parser.ts`, `value-parser.ts` |
| `Better/` | `canonicalize-candidates.ts` |
| `Search/` | `intellisense.ts`, but with a search of our own |

The files aren't copies. Tailwind builds stylesheets, and this package only has to know what the classes mean.

## Publishing on npm

There are two packages: `@codeappsh/twswift-darwin-arm64` has the program, and `twswift` starts it. Publish the program first, because the other one needs it:

```bash
cd npm/twswift-darwin-arm64 && bun publish
cd ../twswift && bun publish
```

Both build the program first, so what is uploaded is always up to date. Add `--dry-run` to see what would be uploaded.

The version is set in `npm/twswift/package.json`. The build copies it to the other places. The README has it in a picture too, so also change it in `docs/badges/npm-light.svg` and `npm-dark.svg`.
