# Publishing on npm

There are two packages: `@codeappsh/twswift-darwin-arm64` has the program, and `@codeappsh/twswift` starts it. Publish the program first, because the other one needs it:

```bash
cd npm/twswift-darwin-arm64 && bun publish
cd ../twswift && bun publish
```

Both build the program first, so what is uploaded is always up to date. Add `--dry-run` to see what would be uploaded.

The version is set in `npm/twswift/package.json`. The build copies it to the other places.
