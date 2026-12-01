#!/usr/bin/env node
// Usage: node scripts/npm-publish.mjs <version> [--dry-run]
// Publishes the single launcher package. The binaries are NOT bundled: the
// package downloads them from the GitHub release v<version> on install.
import { mkdirSync, cpSync, copyFileSync, writeFileSync, readFileSync, rmSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { join, resolve } from "node:path";

const [version, ...flags] = process.argv.slice(2);
if (!version) { console.error("usage: npm-publish.mjs <version> [--dry-run]"); process.exit(2); }
const root = resolve(import.meta.dirname, "..");
const out = join(root, "npm-out");
rmSync(out, { recursive: true, force: true });
mkdirSync(out, { recursive: true });
cpSync(join(root, "npm/bin"), join(out, "bin"), { recursive: true });
copyFileSync(join(root, "npm/install.js"), join(out, "install.js"));
copyFileSync(join(root, "npm/README.md"), join(out, "README.md"));
copyFileSync(join(root, "LICENSE"), join(out, "LICENSE"));
const meta = JSON.parse(readFileSync(join(root, "npm/package.json"), "utf8"));
writeFileSync(join(out, "package.json"), JSON.stringify({ ...meta, version }, null, 2));
// Pre-releases (vX.Y.Z-rc.N) go under the "beta" dist-tag, so "latest" keeps the last stable version.
const tag = version.includes("-") ? "beta" : "latest";
execFileSync("npm", ["publish", "--access", "public", "--tag", tag, ...(flags.includes("--dry-run") ? ["--dry-run"] : [])], { cwd: out, stdio: "inherit" });
