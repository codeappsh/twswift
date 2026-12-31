# twswift

Finds [Tailwind CSS](https://tailwindcss.com) 4 classes that have a better name, such as `w-4` for `w-[16px]`, and fixes them. Built for Mac.

## Get started

In a project that uses Tailwind CSS 4:

```bash
npx @codeappsh/twswift        # shows what could be better
npx @codeappsh/twswift --fix  # replaces it in your files
```

It knows your project's own colors and sizes, and leaves out what git ignores. Name files or folders to only look there.

<sub>Runs on Macs with Apple silicon and macOS 13 or later.</sub>

MIT. Not affiliated with Tailwind Labs, see NOTICE.md.
