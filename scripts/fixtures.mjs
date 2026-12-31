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

// Conflicts: the first class in this list that sets the same properties. Tailwind's own check for editors compares them like this.
const others = `
  bg-[url(/a.png)] bg-[url(/a.png),url(/b.png)] bg-[linear-gradient(red,blue)] bg-[repeating-linear-gradient(45deg,red,blue_10px)] bg-[center_top] bg-[10px_20px]
  bg-[length:var(--own)] bg-[image:var(--own)] bg-[position:var(--own)] bg-[color:var(--own)] bg-(--own) bg-(image:--own) bg-[size:200%_100%]
  mask-[url(/a.png)] mask-[linear-gradient(red,blue)] mask-[radial-gradient(red,blue)] mask-[center_top] mask-(--own)
  text-[clamp(1rem,2vw,3rem)] text-[calc(1rem+2px)] text-[larger] text-[length:var(--own)] text-[color:var(--own)] text-(--own) text-(length:--own)
  border-[thin] border-[clamp(1px,1vw,3px)] border-[length:var(--own)] border-(--own) border-t-[calc(1px+1px)] border-b-(--own)
  font-[600] font-[Inter] font-(--own) font-[family-name:var(--own)] shadow-[0_0_2px_red] inset-shadow-[0_0_2px_red] drop-shadow-[0_0_2px_red]
  ring-[3px] ring-(--own) outline-[3px] outline-(--own) decoration-[3px] decoration-(--own) stroke-[1.5] stroke-(--own) fill-(--own) fill-[red]
  cursor-[url(/a.cur),_pointer] transform-[rotate(3deg)] transform-(--own) content-['a'] content-(--own) contain-[layout_paint]
  grid-cols-[1fr_auto] grid-rows-[1fr_auto] col-[1/3] row-[1/3] auto-cols-[1fr] basis-[20%] flex-[1_1_0%] order-[3] z-[100] grow-[2] shrink-[2]
  transition-[width,height] transition-(--own) duration-[250ms] delay-[250ms] ease-[cubic-bezier(0,0,1,1)] animate-[spin_1s] will-change-[width]
  rotate-[3deg] rotate-x-[3deg] scale-[1.1] scale-x-[1.1] skew-x-[3deg] translate-x-[3px] translate-[3px] origin-[10%_20%] perspective-[500px]
  blur-[2px] backdrop-blur-[2px] brightness-[1.2] filter-[blur(2px)] backdrop-filter-[blur(2px)] opacity-[.33] accent-[red] caret-[red]
  from-[10%] from-[red] via-[10%] to-(--own) bg-linear-[45deg,red,blue] bg-linear-(--own) bg-radial-[at_50%_50%] bg-conic-[from_45deg]
  size-[3px] min-w-[3px] max-h-[3px] inset-[3px] inset-x-[3px] gap-[3px] gap-x-[3px] space-x-[3px] divide-x-[3px] divide-[red] rounded-[3px] rounded-t-[3px]
  leading-[1.3] tracking-[.1em] indent-[3px] align-[3px] list-[upper-roman] list-image-[url(/a.png)] columns-[3] aspect-[3/2] object-[10%_20%] line-clamp-[3]
`.trim().split(/\s+/)
const sets = [...names, ...written, ...made, ...properties, ...others].filter((name) => !/[!:]/.test(name.replace(/\[[^\]]*\]/g, '')))
const same = new Map()
const escaped = (name) => '.' + name.replace(/[^\w-]/g, '\\$&').replace(/^(-?)(\d)/, '$1\\3$2 ')
const propertiesOf = (nodes, name, path = []) => nodes.flatMap((node) => {
  if (!node.nodes || node.name === '@property') return []
  const inside = [...path, node.selector?.replaceAll(escaped(name), '&') ?? node.name + node.params].filter((part) => part !== '&')
  const own = node.nodes.filter((child) => child.kind === 'declaration').map((child) => child.property)
  return [...(own.length ? [[own, inside].join(' in ')] : []), ...propertiesOf(node.nodes, name, inside)]
})
write('conflicts.txt', design.candidatesToAst(sets).flatMap((nodes, i) => {
  const key = propertiesOf(nodes, sets[i]).join('\n')
  if (!key) return []
  if (!same.has(key)) same.set(key, sets[i])
  // Enough to have one of each shape, and all that were written.
  return i >= names.length || examples.some(([name]) => name === sets[i]) ? [`${sets[i]} ${same.get(key)}`] : []
}))
