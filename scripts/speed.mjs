// Compares the speed with Tailwind itself, and draws the graph of the README:
//   node scripts/speed.mjs <folder with tailwindcss and @tailwindcss/node installed> "shadcn/ui=<its folder>" "Cal.com=<its folder>"
// Every round is a new process, so both start cold. Close other work first, and copy the times to `docs/benchmarks.md` and the README.
import { execFileSync } from 'node:child_process'
import { mkdtempSync, readFileSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'

const rounds = 11
const root = new URL('../', import.meta.url)
const [folder, ...projects] = process.argv.slice(2)

if (process.env.SPEED_CLASSES) await measureTailwind(resolve(folder, 'node_modules'))
else compare(projects.map((project) => project.split('=')))

/** The same jobs as in `SpeedTests.swift`. */
async function measureTailwind(modules) {
  const { __unstable__loadDesignSystem: load } = await import(modules + '/@tailwindcss/node/dist/index.mjs')
  const projects = JSON.parse(readFileSync(process.env.SPEED_CLASSES, 'utf8'))
  const measure = async (job, work) => {
    const start = performance.now()
    await work()
    console.log('speed', performance.now() - start, job)
  }
  await measure('Suggest classes', async () => (await load('@import "tailwindcss";', { base: dirname(modules) })).getClassList())
  for (const project of Object.keys(projects).sort()) {
    await measure(`Fix classes in ${project}`, async () => {
      for (const { css, names } of projects[project]) {
        const design = await load(readFileSync(css, 'utf8'), { base: dirname(css) })
        names.map((name) => design.canonicalizeCandidates([name], { rem: 16 }))
      }
    })
  }
}

function compare(projects) {
  const classes = join(mkdtempSync(join(tmpdir(), 'twswift-speed-')), 'classes.json')
  const run = (command, args) => execFileSync(command, args, { cwd: fileURLToPath(root), env: { ...process.env, SPEED_CLASSES: classes }, encoding: 'utf8', stdio: ['ignore', 'pipe', 'inherit'] })
  const swift = (test, ...options) => run('swift', ['test', '-c', 'release', '-Xswiftc', '-enable-testing', '--filter', `SpeedTests/${test}`, ...options])
  const files = (project) => run('git', ['-C', resolve(project), 'ls-files', '-z']).split('\0').filter(Boolean).map((path) => join(resolve(project), path))
  writeFileSync(classes, JSON.stringify(Object.fromEntries(projects.map(([title, project]) => [title, files(project)]))))
  swift('gather')
  for (const [project, used] of Object.entries(JSON.parse(readFileSync(classes, 'utf8')))) {
    console.log(project, used.map(({ names }) => names.length).join(' + '), 'classes')
  }

  const times = { tailwind: {}, twswift: {} }
  for (let round = 0; round < rounds; round++) {
    add(times.tailwind, run(process.execPath, [fileURLToPath(import.meta.url), folder]))
    add(times.twswift, swift('speed', '--skip-build'))
  }
  const median = (list) => list.sort((a, b) => a - b)[Math.floor(list.length / 2)]
  const jobs = [...projects.map(([title]) => `Fix classes in ${title}`), 'Suggest classes']
    .map((title) => ({ title, tailwind: median(times.tailwind[title]), twswift: median(times.twswift[title]) }))
  console.table(jobs)
  writeFileSync(new URL('docs/speed-light.svg', root), graph(jobs, { text: '#1f2328', note: '#59636e', tailwind: '#8B90A0', twswift: '#01884F' }))
  writeFileSync(new URL('docs/speed-dark.svg', root), graph(jobs, { text: '#f0f6fc', note: '#9198a1', tailwind: '#747A8B', twswift: '#00DE75' }))
}

function add(times, output) {
  for (const [, time, job] of output.matchAll(/speed ([\d.]+) (.+)/g)) (times[job] ??= []).push(Number(time))
}

/** Looks like the graph of tswift. Every job has its own scale, because some take a hundred times longer than others. */
function graph(jobs, colors) {
  const bar = (name, time, longest, y) => {
    const width = Math.max(4, (time / longest) * 660)
    const style = `fill="${colors[name]}" font-size="14"${name === 'twswift' ? ' font-weight="600"' : ''}`
    return `<text x="0" y="${y}" ${style}>${name}</text><path d="M72 ${y - 14}h${(width - 4).toFixed(1)}a4 4 0 0 1 4 4v10a4 4 0 0 1 -4 4h-${(width - 4).toFixed(1)}z" fill="${colors[name]}"/><text x="${(width + 82).toFixed(1)}" y="${y}" ${style}>${Math.round(time).toLocaleString('en-US')}</text>`
  }
  const note = jobs.length * 92 + 18
  const groups = jobs.map((job, i) => {
    const y = 28 + i * 92
    return `<text x="0" y="${y}" fill="${colors.text}" font-size="16" font-weight="600">${job.title}</text>\n${bar('tailwind', job.tailwind, job.tailwind, y + 26)}\n${bar('twswift', job.twswift, job.tailwind, y + 48)}`
  })
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 840 ${note + 8}" width="840" height="${note + 8}" font-family="-apple-system, BlinkMacSystemFont, 'Segoe UI', Helvetica, Arial, sans-serif">
<title>Milliseconds for three jobs with Tailwind and twswift</title>
${groups.join('\n')}
<text x="0" y="${note}" fill="${colors.note}" font-size="13">Milliseconds, lower is better</text>
</svg>
`
}
