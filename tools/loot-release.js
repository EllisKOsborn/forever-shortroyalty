#!/usr/bin/env node
// v0.18.3 (owner, 7 Dec: "I don't want to be pasting lines in every time
// they add new items to the game. You need to find a way of automating
// this."): turns a changed Data/Loot.lua into a release, for the Loot lists
// workflow (.github/workflows/loot.yml). No network, no dependencies.
//
//   node tools/loot-release.js --top
//       prints the version of CHANGELOG.md's top heading when it is a dated
//       release ("v0.18.2"), or nothing when it says "not released".
//   node tools/loot-release.js --bump OLD_LOOT_FILE
//       adds a new dated patch version at the top of CHANGELOG.md listing
//       how each list changed (OLD_LOOT_FILE = Data/Loot.lua before the
//       run), bumps the README badge, and prints the new version.
//
// release.yml then tags and builds it like any release (zip, GitHub
// release, CurseForge), and an officer's addon on it shares the new items
// with everyone through the History (Core/Reserves.lua R:PublishBundled).
"use strict";
const fs = require("fs");
const path = require("path");

const ROOT = path.join(__dirname, "..");
const MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

function topHeading(changelog) {
  const line = changelog.split("\n").find((l) => l.startsWith("## ")) || "";
  const m = line.match(/^## (v\d+\.\d+\.\d+)( |$)/);
  if (!m || /not released/i.test(line)) return null;
  return m[1];
}

function bumpPatch(v) {
  const [a, b, c] = v.slice(1).split(".").map(Number);
  return `v${a}.${b}.${c + 1}`;
}

// { key: count } from a Data/Loot.lua text (the SK.Data.LOOT block only).
function counts(lua) {
  const out = {};
  const block = (lua.split("SK.Data.LOOT = {")[1] || "").split("\nSK.Data.LOOT_ITEMS")[0];
  let key = null;
  for (const line of block.split("\n")) {
    const k = line.match(/^\t(\w+) = \{/);
    if (k) { key = k[1]; out[key] = 0; continue; }
    if (key && /^\t\t\t\d+,/.test(line)) out[key]++;
  }
  return out;
}

const NAMES = { barrow: "Barrow Deeps", hyjal: "Hyjal Summit", ony: "Onyxia's Lair", ubrs: "Upper Blackrock Spire" };

function changes(oldLua, newLua) {
  const before = counts(oldLua), after = counts(newLua);
  const lines = [];
  for (const key of Object.keys(after)) {
    const a = before[key] || 0, b = after[key];
    const name = NAMES[key] || key;
    if (a !== b) lines.push(`${name}: ${a} → ${b} items`);
  }
  return lines;
}

function dateText(d) {
  return `${d.getUTCDate()} ${MONTHS[d.getUTCMonth()]} ${d.getUTCFullYear()}`;
}

function entry(version, when, lines) {
  const body = lines.length
    ? lines.map((l) => `- ${l}.`).join("\n")
    : "- Item details (names, icons, which items Forever's data holds) brought up to date.";
  return `## ${version} (${dateText(when)}): loot lists updated\n\n` +
    "Made automatically by the Loot lists job from warcraft.wiki.gg and\n" +
    "Forever's item data. An officer's addon on this version shares the new\n" +
    "items with everyone, so players on an older version can reserve them too.\n\n" +
    body + "\n\n";
}

function bump(oldLuaPath, when) {
  const clPath = path.join(ROOT, "CHANGELOG.md");
  const cl = fs.readFileSync(clPath, "utf8");
  const top = topHeading(cl);
  if (!top) throw new Error("top of CHANGELOG.md is not a released version");
  const version = bumpPatch(top);
  const oldLua = fs.existsSync(oldLuaPath) ? fs.readFileSync(oldLuaPath, "utf8") : "";
  const newLua = fs.readFileSync(path.join(ROOT, "Data", "Loot.lua"), "utf8");
  const at = cl.indexOf("\n## ") + 1;
  fs.writeFileSync(clPath, cl.slice(0, at) + entry(version, when, changes(oldLua, newLua)) + cl.slice(at));
  const rmPath = path.join(ROOT, "README.md");
  const rm = fs.readFileSync(rmPath, "utf8");
  fs.writeFileSync(rmPath, rm.replace(/version-\d+\.\d+\.\d+%20alpha/, `version-${version.slice(1)}%20alpha`));
  return version;
}

if (require.main === module) {
  const arg = process.argv[2];
  if (arg === "--top") {
    process.stdout.write(topHeading(fs.readFileSync(path.join(ROOT, "CHANGELOG.md"), "utf8")) || "");
  } else if (arg === "--bump") {
    process.stdout.write(bump(process.argv[3], new Date()));
  } else {
    console.error("usage: node tools/loot-release.js --top | --bump OLD_LOOT_FILE");
    process.exit(1);
  }
}

module.exports = { topHeading, bumpPatch, counts, changes, entry, dateText };
