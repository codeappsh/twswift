// Usage: node npm/build.mjs
//
// Builds twswift and puts it into the two npm packages next to this file. `npm publish` and `bun publish` run it first, in
// either folder, so what they upload is always up to date. Publish twswift-darwin-arm64 before twswift, which needs it.
// The version is the one in twswift/package.json. It is copied to the other places that have it.
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";

const root = path.resolve(import.meta.dirname, "..");
const command = path.join(root, "npm/twswift");
const mac = path.join(root, "npm/twswift-darwin-arm64");
// What the tools say goes to stderr, as stdout can be the output of `npm publish --json`.
const run = (program, ...args) => execFileSync(program, args, { cwd: root, stdio: ["ignore", 2, 2] });

const { version } = JSON.parse(fs.readFileSync(path.join(command, "package.json"), "utf8"));
function setVersion(folder, line) {
  const file = path.join(folder, "package.json");
  const text = fs.readFileSync(file, "utf8");
  if (!line.test(text)) throw new Error(`${file} has no version to set`);
  const updated = text.replace(line, `$1"${version}"`);
  if (updated !== text) fs.writeFileSync(file, updated);
}
setVersion(mac, /^(  "version": )".*"/m);
setVersion(command, /^(    "@codeappsh\/twswift-darwin-arm64": )".*"/m);

const build = ["build", "-c", "release", "--arch", "arm64", "--product", "twswift"];
run("swift", ...build);
const built = execFileSync("swift", [...build, "--show-bin-path"], { cwd: root, encoding: "utf8" }).trim();
const program = path.join(mac, "twswift");
// A new file, as macOS remembers the signature of the old one.
fs.rmSync(program, { force: true });
fs.copyFileSync(path.join(built, "twswift"), program);
fs.chmodSync(program, 0o755);
run("strip", program);
// Apple silicon only runs signed programs, and strip changes what was signed.
run("codesign", "--force", "--sign", "-", program);

// The lists of classes and variants. The program looks for them next to itself.
const lists = "twswift_TWSwift.bundle";
fs.rmSync(path.join(mac, lists), { recursive: true, force: true });
fs.cpSync(path.join(built, lists), path.join(mac, lists), { recursive: true });
for (const folder of [mac, command]) {
  for (const file of ["LICENSE", "NOTICE.md"]) fs.copyFileSync(path.join(root, file), path.join(folder, file));
}
console.error(`twswift ${version} is built, in npm/`);
