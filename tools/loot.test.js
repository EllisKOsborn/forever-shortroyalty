// node --test tools/loot.test.js (no network: only the pure parts of loot.js)
"use strict";
const test = require("node:test");
const assert = require("node:assert");
const { resolveItem, resolveItems, sameNames, namesIndex, normName, itemTips } = require("./loot.js");

const forever = { names: {
  22336: "Draconian Aegis of the Legion",
  22302: "Ironweave Cowl",
  18422: "Head of Onyxia", 18423: "Head of Onyxia",
  21103: "Draconic for Dummies", 21104: "Draconic for Dummies", 21108: "Draconic for Dummies",
  15410: "Scale of Onyxia",
} };
const byName = namesIndex(forever.names);

test("names: links, versions, curly quotes and double spaces", () => {
  assert.strictEqual(normName("Plans: Arcanite Champion#Classic"), "plans: arcanite champion");
  assert.strictEqual(normName("Halo of Transcendence (tier 2)"), "halo of transcendence");
  assert.strictEqual(normName("Schematic:  Hyper-Radiant Flame Reflector"), "schematic: hyper-radiant flame reflector");
  assert.strictEqual(normName("Eskhandar\u2019s Collar"), "eskhandar's collar");
});

test("a wrong wiki link loses to the page's own tooltip ID (Leggings of Torment, 7 Dec)", () => {
  const tips = itemTips("{{#data:Itemtip\n|name=Leggings of Torment\n|quality=rare\n|itemid=22342\n}}");
  const r = resolveItem("Leggings of Torment", { ids: [22336], forever: null }, tips, forever, byName);
  assert.deepStrictEqual(r, { ids: [22342], confirmed: true });
});

test("a link to another Forever item is never used, even with no tooltip", () => {
  const r = resolveItem("Shroud of Domination", { ids: [22336], forever: 22336 }, [], forever, byName);
  assert.strictEqual(r.confirmed, false);
  assert.ok(r.problem.includes("Shroud of Domination"));
});

test("Forever's data by name, only when one item has that name", () => {
  assert.deepStrictEqual(resolveItem("Scale of Onyxia", undefined, [], forever, byName), { ids: [15410], confirmed: true });
  // 'Draconic for Dummies (6)': the page's own tooltip says which chapter.
  const tips = [{ itemid: 21108, name: "Draconic for Dummies" }];
  assert.deepStrictEqual(resolveItem("Draconic for Dummies (6)", { ids: [], forever: null }, tips, forever, byName), { ids: [21108], confirmed: true });
  // Without it: not all eight chapters, but a problem for a person.
  const r = resolveItem("Draconic for Dummies (6)", undefined, [], forever, byName);
  assert.strictEqual(r.confirmed, false);
  assert.ok(r.problem);
});

test("versions: the original over later copies; both faction copies in Forever's data", () => {
  const cowl = resolveItem("Ironweave Cowl", { ids: [22302, 228681], forever: 22302 }, [{ itemid: 22302 }, { itemid: 228681 }], forever, byName);
  assert.deepStrictEqual(cowl.ids, [22302]);
  const head = resolveItem("Head of Onyxia (Classic)", { ids: [18422, 18423], forever: null }, [], forever, byName);
  assert.deepStrictEqual(head.ids, [18422, 18423]);
  const old = resolveItem("Felstriker", { ids: [12590, 228000] }, [{ itemid: 12590 }, { itemid: 228000 }], forever, byName);
  assert.deepStrictEqual(old.ids, [12590]);
});

test("a whole list: bosses aren't items; one ID for two items is reported", () => {
  const links = {
    "Draconian Aegis of the Legion": { ids: [22336], forever: null },
    "Leggings of Torment": { ids: [22336], forever: null },
    "Mystery Belt": { ids: [22336], forever: null },
  };
  const tips = {
    "Leggings of Torment": [{ itemid: 22342, name: "Leggings of Torment" }],
    "Mystery Belt": [{ itemid: 22336, name: "Mystery Belt" }],
  };
  const r = resolveItems(["Lord Valthalak", "Draconian Aegis of the Legion", "Leggings of Torment", "Mystery Belt"], links, tips, forever, false);
  assert.deepStrictEqual(r.picks.map((p) => p.id), [22336, 22342]);
  assert.deepStrictEqual(r.notItems, ["Lord Valthalak"]);
  assert.ok(r.problems.some((p) => p.startsWith("Mystery Belt")));
  // In a {{loot}} list every title is an item: no ID is a problem.
  assert.ok(resolveItems(["Lord Valthalak"], {}, {}, forever, true).problems.length === 1);
});

test("one name twice in a list is reported unless Forever's data holds both", () => {
  assert.deepStrictEqual(sameNames([18422, 18423], { 18422: { name: "Head of Onyxia", f: true }, 18423: { name: "Head of Onyxia", f: true } }), []);
  assert.strictEqual(sameNames([1, 2], { 1: { name: "X" }, 2: { name: "X" } }).length, 1);
});

test("links the page marks (quest) aren't reservable", () => {
  const { itemTitles } = require("./loot.js");
  const log = console.log;
  console.log = () => {};
  const t = itemTitles("==Loot==\n[[Onyxia]]\n[[Deathbringer]]<br/>\n[[Draconic for Dummies (6)]] (quest)\n[[Ember of Emberseer]] ''(Quest)''<br/>\n==Notes==");
  console.log = log;
  assert.deepStrictEqual(t, ["Onyxia", "Deathbringer"]);
});
