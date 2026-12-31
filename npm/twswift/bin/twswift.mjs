#!/usr/bin/env node
import { spawnSync } from "node:child_process";
import { createRequire } from "node:module";
import os from "node:os";
import path from "node:path";

const require = createRequire(import.meta.url);
const { version, optionalDependencies } = require("../package.json");
const words = process.argv.slice(2);

function fail(message) {
  console.error(`twswift: ${message}`);
  process.exit(2);
}

if (words.includes("-v") || words.includes("--version")) {
  console.log(version);
  process.exit(0);
}
// Darwin 22 is macOS 13.
if (process.platform !== "darwin" || process.arch !== "arm64" || parseInt(os.release(), 10) < 22) {
  fail("this only runs on Macs with Apple silicon and macOS 13 or later, with an arm64 version of Node");
}

const [native] = Object.keys(optionalDependencies);
let folder;
try {
  folder = path.dirname(require.resolve(`${native}/package.json`));
} catch {
  fail(`the package ${native} is missing. Install again, with optional dependencies.`);
}
const result = spawnSync(path.join(folder, "twswift"), words, { stdio: "inherit" });
if (result.error) fail(result.error.message);
// A program that a signal ended has no status. It must not count as a success.
process.exit(result.status === null ? 128 + (os.constants.signals[result.signal] || 0) : result.status);
