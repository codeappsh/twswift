# TWswift

Tailwind linter and autocomplete, written in Swift.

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

## What it does

- **Cleaner code:** turns `w-[16px]` into `w-4`, and old names such as `flex-grow` into `grow`.
- **Conflicting classes:** warns when two classes clash, such as `p-2 p-4`.
- **Your own theme:** includes the colors, sizes and classes from your CSS files.
- **Small and native:** 0.5 MB of pure Swift, with no dependencies.

MIT. Not affiliated with Tailwind Labs. See LICENSE and NOTICE.
