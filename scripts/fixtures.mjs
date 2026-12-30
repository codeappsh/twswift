// Writes what Tailwind itself says into the fixtures of the tests, to check a new version:
//   node scripts/fixtures.mjs <project>/node_modules/tailwindcss
import { copyFileSync, readFileSync, writeFileSync } from 'node:fs'
import { resolve } from 'node:path'

const tailwind = resolve(process.argv[2])
const fixtures = new URL('../Tests/TWSwiftTests/Fixtures/', import.meta.url)
const { __unstable__loadDesignSystem: load } = await import(tailwind + '/dist/lib.mjs')
const theme = readFileSync(tailwind + '/theme.css', 'utf8')
const design = await load(theme + '\n@tailwind utilities;\n@custom-variant dark (&:is(.dark *));', {})

const write = (name, lines) => writeFileSync(new URL(name, fixtures), [...new Set(lines)].join('\n') + '\n')
const inBrackets = (text) => text.replaceAll(' ', '_')

// Every class there is.
const names = design.getClassList().map(([name]) => name)
copyFileSync(tailwind + '/theme.css', new URL('project/node_modules/tailwindcss/theme.css', fixtures))
write('classes.txt', names)

// Their CSS. Classes that only differ in a color or a number do the same, so one of them is enough.
const css = design.candidatesToCss(names).map((text) => {
  const rule = text.split(/^@property/m)[0]
  return rule.slice(rule.indexOf('{') + 1, rule.lastIndexOf('}')).replace(/\s+/g, ' ').trim()
})
const shapes = new Set()
const isNew = (shape) => !shapes.has(shape) && shapes.add(shape)
const shape = (text) => text.replace(/var\(--color-[\w-]+\)/g, 'color').replace(/-?\d+(\.\d+)?/g, '0')
const examples = names.map((name, i) => [name, css[i]]).filter(([, text]) => isNew(shape(text)))
write('css.txt', examples.map((example) => example.join(' | ')))

// What the variants do. Some need a value, and then there is nothing to compare.
const variants = design.getVariants().flatMap(({ name, values, hasDash, selectors }) =>
  (values.length ? values : ['']).map((value) => {
    const full = value && value !== 'DEFAULT' ? name + (hasDash ? '-' : '') + value : name
    return [full, selectors({ value: value || undefined })]
  })
).filter(([, selectors]) => selectors.length)
write('variants.txt', variants.map(([name, selectors]) => `${name} | ${selectors.join(' ')}`))

// Better names: for those in better-names.txt, and for many made from the classes and variants above.
const values = {
  4: ['16px', '37px', '1.5rem', '-8px', '50%', '10vw', 'calc(1rem*2)', '2', 'var(--size)'],
  50: ['50', '75%', '150ms', '45deg', '0.5'],
  none: ['8px', '1rem', '100%', 'auto', 'none', '0'],
  full: ['8px', '1rem', '100%', 'auto', 'none', '0'],
  'red-500': ['#fff', 'red', 'var(--color-red-500)', 'var(--own)', '#FB2C36'],
}
const made = names.flatMap((name) => {
  const end = Object.keys(values).find((value) => name.endsWith('-' + value) && value !== '4' || name.endsWith('-4') && value === '4')
  if (!end) return []
  const start = name.slice(0, -end.length)
  const faded = end === 'red-500' ? ['[50%]', '[0.33]', '100'].map((opacity) => `${name}/${opacity}`) : []
  return values[end].map((value) => `${start}[${value}]`).concat(faded)
})
const properties = examples.filter(([, text]) => /^[a-z][\w-]*: [^;{]+;$/.test(text)).map(([, text]) => `[${inBrackets(text.slice(0, -1).replace(': ', ':'))}]`)
const selectors = variants.filter(([, all]) => all.length === 1 && !all[0].includes('{')).map(([, [selector]]) => `[${inBrackets(selector)}]:flex`)
const written = readFileSync(new URL('better-names.txt', fixtures), 'utf8').trim().split('\n')
const better = (name) => design.canonicalizeCandidates([name], { rem: 16 })[0] ?? name
write('canonical.txt', [...written, ...made, ...properties, ...selectors].map((name) => `${name} ${better(name)}`))
