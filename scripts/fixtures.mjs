// Writes what Tailwind itself says into the fixtures of the tests, to check a new version:
//   node scripts/fixtures.mjs <project>/node_modules/tailwindcss
import { copyFileSync, readFileSync, writeFileSync } from 'node:fs'
import { resolve } from 'node:path'

const tailwind = resolve(process.argv[2])
const fixtures = new URL('../Tests/TailwindSwiftTests/Fixtures/', import.meta.url)
const { __unstable__loadDesignSystem: load } = await import(tailwind + '/dist/lib.mjs')
const theme = readFileSync(tailwind + '/theme.css', 'utf8')
const design = await load(theme + '\n@tailwind utilities;\n@custom-variant dark (&:is(.dark *));', {})

copyFileSync(tailwind + '/theme.css', new URL('project/node_modules/tailwindcss/theme.css', fixtures))
writeFileSync(new URL('classes.txt', fixtures), design.getClassList().map(([name]) => name).join('\n') + '\n')

// Keeps the classes that are there, and asks again for their best names.
const canonical = new URL('canonical.txt', fixtures)
const written = readFileSync(canonical, 'utf8').trim().split('\n').map((line) => line.split(' ')[0])
const lines = written.map((name) => `${name} ${design.canonicalizeCandidates([name], { rem: 16 })[0] ?? name}`)
writeFileSync(canonical, lines.join('\n') + '\n')
