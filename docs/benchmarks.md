# Benchmarks

| Job | Tailwind | TWswift | |
| --- | ---: | ---: | ---: |
| Fix the 5,403 classes in [shadcn/ui](https://github.com/shadcn-ui/ui) | 2,166 | **418** | 5.2× |
| Fix the 4,542 classes in [Cal.com](https://github.com/calcom/cal.com) | 4,545 | **308** | 14.8× |
| Suggest classes | 40 | **15** | 2.7× |

<sub>Milliseconds, the middle one of 11 rounds. Every round is a new process, so both start cold.</sub><br>
<sub>Apple M5. Tailwind 4.3.5 in Node 25.8.1.</sub>

What is measured:

- **Fix classes:** reads the project's CSS and works out what every class should be, on one core. It doesn't include finding the classes in the files or changing those files.
- **Suggest classes:** reads the theme and lists every class, which an editor does once when it opens a project.

Tailwind has no command like `npx twswift --fix`. Its editor extension suggests the same fixes one by one, with a function called `canonicalizeCandidates`, and that function is what is measured here. Tailwind's upgrade command is for moving to a new version, and leaves `w-[16px]` as it is.

In the chart of the README, every job has its own scale.

Both give the same answer for 99.6% of the classes in shadcn/ui and 97.4% in Cal.com. TWswift leaves most of the others as they are. In Cal.com they are mostly shorter names from a plugin written in JavaScript, which TWswift can't read.

Cal.com has four CSS files. Tailwind loads its theme and plugins again for each one, which is why it takes longer there.

To measure it yourself, which also draws the chart of the README:

```bash
node scripts/speed.mjs <folder with tailwindcss and @tailwindcss/node installed> "shadcn/ui=<its folder>" "Cal.com=<its folder>"
```
