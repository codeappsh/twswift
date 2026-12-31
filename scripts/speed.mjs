// Compares the speed with Tailwind itself, and draws the graph of the README:
//   node scripts/speed.mjs <project>/node_modules/tailwindcss
// Every round is a new process, so both start cold. Close other work first, and copy the times to `docs/benchmarks.md` and the README.
import { execFileSync } from 'node:child_process'
import { readFileSync, writeFileSync } from 'node:fs'
import { resolve } from 'node:path'
import { fileURLToPath } from 'node:url'

const rounds = 11
const root = new URL('../', import.meta.url)
const fixtures = new URL('Tests/TWSwiftTests/Fixtures/', root)

if (process.argv[3] === '--round') await measureTailwind(process.argv[2])
else compare(resolve(process.argv[2]))

/** The same jobs as in `SpeedTests.swift`. */
async function measureTailwind(tailwind) {
  const { __unstable__loadDesignSystem: load } = await import(tailwind + '/dist/lib.mjs')
  const names = readFileSync(new URL('canonical.txt', fixtures), 'utf8').trim().split('\n').map((line) => line.split(' ')[0])
  let start = performance.now()
  const done = (job) => {
    console.log('speed', job, performance.now() - start)
    start = performance.now()
  }
  const design = await load(readFileSync(tailwind + '/theme.css', 'utf8') + '\n@tailwind utilities;', {})
  const classes = design.getClassList().map(([name]) => name)
  done('list')
  design.candidatesToCss(classes)
  done('css')
  names.map((name) => design.canonicalizeCandidates([name], { rem: 16 }))
  done('names')
}

function compare(tailwind) {
  const swift = ['test', '-c', 'release', '-Xswiftc', '-enable-testing']
  const run = (command, args) => execFileSync(command, args, { cwd: fileURLToPath(root), env: { ...process.env, MEASURE_SPEED: '1' }, encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] })
  run('swift', ['build', '--build-tests', ...swift.slice(1)])
  const times = { tailwind: {}, twswift: {} }
  for (let round = 0; round < rounds; round++) {
    add(times.tailwind, run(process.execPath, [fileURLToPath(import.meta.url), tailwind, '--round']))
    add(times.twswift, run('swift', [...swift, '--skip-build', '--filter', 'speed']))
  }
  const median = (list) => list.sort((a, b) => a - b)[Math.floor(list.length / 2)]
  const jobs = [['List every class', 'list'], ['Show the CSS of every class', 'css'], ['Find better names for 11,000 classes', 'names']]
    .map(([title, job]) => ({ title, tailwind: median(times.tailwind[job]), twswift: median(times.twswift[job]) }))
  console.table(jobs)
  writeFileSync(new URL('docs/speed-light.svg', root), graph(jobs, { text: '#1f2328', note: '#59636e', tailwind: '#8B90A0', twswift: '#01884F' }))
  writeFileSync(new URL('docs/speed-dark.svg', root), graph(jobs, { text: '#f0f6fc', note: '#9198a1', tailwind: '#747A8B', twswift: '#00DE75' }))
}

function add(times, output) {
  for (const [, job, time] of output.matchAll(/speed (\w+) ([\d.]+)/g)) (times[job] ??= []).push(Number(time))
}

/** Looks like the graph of tswift. */
function graph(jobs, colors) {
  const longest = Math.max(...jobs.map((job) => job.tailwind))
  const bar = (name, time, y) => {
    const width = Math.max(4, (time / longest) * 660)
    const style = `fill="${colors[name]}" font-size="14"${name === 'twswift' ? ' font-weight="600"' : ''}`
    return `<text x="0" y="${y}" ${style}>${name}</text><path d="M72 ${y - 14}h${(width - 4).toFixed(1)}a4 4 0 0 1 4 4v10a4 4 0 0 1 -4 4h-${(width - 4).toFixed(1)}z" fill="${colors[name]}"/><text x="${(width + 82).toFixed(1)}" y="${y}" ${style}>${Math.round(time).toLocaleString('en-US')}</text>`
  }
  const height = jobs.length * 92 + 4
  const groups = jobs.map((job, i) => {
    const y = 28 + i * 92
    return `<text x="0" y="${y}" fill="${colors.text}" font-size="16" font-weight="600">${job.title}</text>\n${bar('tailwind', job.tailwind, y + 26)}\n${bar('twswift', job.twswift, y + 48)}`
  })
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 840 ${height + 16}" width="840" height="${height + 16}" font-family="-apple-system, BlinkMacSystemFont, 'Segoe UI', Helvetica, Arial, sans-serif">
<title>Milliseconds for three jobs with Tailwind and twswift</title>
${groups.join('\n')}
<text x="0" y="${height + 8}" fill="${colors.note}" font-size="13">Milliseconds, lower is better</text>
</svg>
`
}
