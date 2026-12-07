// node --test tools/loot-release.test.js (v0.18.3)
"use strict";
const test = require("node:test");
const assert = require("node:assert");
const L = require("./loot-release.js");

const LUA = (n) => "SK.Data.LOOT = {\n\tbarrow = {\n\t\tstatus = \"todo\",\n\t\titems = {\n" +
  Array.from({ length: n }, (_, i) => `\t\t\t${300000 + i}, -- Item ${i}\n`).join("") +
  "\t\t},\n\t},\n\tony = {\n\t\titems = {\n\t\t\t17068, -- Deathbringer\n\t\t},\n\t},\n}\n\nSK.Data.LOOT_ITEMS = {\n\t[17068] = { name = \"x\" },\n}\n";

test("top heading: a dated release, or nothing", () => {
  assert.strictEqual(L.topHeading("# Changelog\n\n## v0.18.2 (7 Dec 2026): x\n"), "v0.18.2");
  assert.strictEqual(L.topHeading("# Changelog\n\n## v0.18.3 (not released yet): x\n## v0.18.2 (7 Dec 2026)\n"), null);
  assert.strictEqual(L.topHeading("# Changelog\n"), null);
});

test("bumps the patch number", () => {
  assert.strictEqual(L.bumpPatch("v0.18.2"), "v0.18.3");
  assert.strictEqual(L.bumpPatch("v1.9.19"), "v1.9.20");
});

test("counts items per list and says what changed", () => {
  assert.deepStrictEqual(L.counts(LUA(3)), { barrow: 3, ony: 1 });
  assert.deepStrictEqual(L.changes(LUA(0), LUA(45)), ["Barrow Deeps: 0 → 45 items"]);
  assert.deepStrictEqual(L.changes(LUA(2), LUA(2)), []);
});

test("the CHANGELOG entry is a dated heading release.yml accepts", () => {
  const e = L.entry("v0.18.3", new Date(Date.UTC(2026, 11, 9, 20)), ["Hyjal Summit: 0 → 40 items"]);
  assert.match(e, /^## v0\.18\.3 \(9 Dec 2026\): loot lists updated\n/);
  assert.match(e, /- Hyjal Summit: 0 → 40 items\./);
  assert.strictEqual(L.topHeading("# Changelog\n\n" + e), "v0.18.3");
});
