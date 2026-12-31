# Benchmarks

| Job | Tailwind | twswift | |
| --- | ---: | ---: | ---: |
| List all 23,286 classes, from reading the theme on | 40 | **14** | 2.9× |
| Show the CSS of all of them | 237 | **91** | 2.6× |
| Find better names for 11,003 classes | 1,157 | **293** | 4.0× |

<sub>Milliseconds, the middle one of 11 rounds. Every round is a new process, so both start cold.</sub><br>
<sub>Apple M5. Tailwind 4.3.5 in Node 25.8.1.</sub>

The jobs aren't exactly the same amount of work:

- Tailwind writes the full CSS of a class. twswift shows it in short, with variables and colors filled in.
- twswift gives the same better name as Tailwind for 97.3% of these classes. Most of the others keep their name or get one that does the same.
- Tailwind remembers its answers, so asking again for the same class is faster there.

To measure it yourself, which also draws the graph of the README:

```bash
node scripts/speed.mjs <project>/node_modules/tailwindcss
```
