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

// v0.18.22: softres.it's lists, checked against Forever's Item table.
const { softresInstances, softresList, itemTable, sameSlot, typeOf } = require("./loot.js");

test("softres.it: the raid page's instances, facts only", () => {
  const page = { component: "Raid", props: { raid: { reserves: [{ name: "Someone", item: 1 }], instances: [
    { name: "Hyjal Summit", items: [
      { id: 278209, name: "Bandalar's Grasp", quality: "Epic", slot: "One-Hand", from: "Bandalar", tags: [] },
      { id: "x", name: "bad" }, { id: 5, name: 7 },
    ] },
  ] } } };
  const attr = JSON.stringify(page).replace(/&/g, "&amp;").replace(/"/g, "&quot;").replace(/'/g, "&#039;");
  const got = softresInstances(`<div id="app" data-page="${attr}"></div>`);
  assert.deepStrictEqual(Object.keys(got), ["Hyjal Summit"]);
  assert.deepStrictEqual(got["Hyjal Summit"], [{ id: 278209, name: "Bandalar's Grasp", quality: "Epic", slot: "One-Hand", from: "Bandalar" }]);
  assert.deepStrictEqual(softresInstances("<html>no app</html>"), {});
  assert.deepStrictEqual(softresInstances('<div data-page="{broken"></div>'), {});
});

test("softres.it: Forever's Item table CSV", () => {
  const t = itemTable("ID,ClassID,SubclassID,Material,InventoryType,SheatheType,ItemPetFoodID,Sound_override_subclassID,IconFileDataID\n278209,2,13,1,13,7,0,-1,7957629\n278607,4,2,8,3,0,0,-1,0\n");
  assert.deepStrictEqual(t[278209], { inv: 13, cls: 2, sub: 13, icon: 7957629 });
  assert.deepStrictEqual(t[278607], { inv: 3, cls: 4, sub: 2, icon: 0 });
  assert.strictEqual(typeOf(t[278209]), "Fist Weapon");
  assert.strictEqual(typeOf(t[278607]), "Leather");
  assert.strictEqual(typeOf({ cls: 15, sub: 0 }), undefined);
  assert.ok(sameSlot("Shield", 14) && sameSlot("Head", 0) && sameSlot("Head", 1));
  assert.ok(!sameSlot("Feet", 1));
});

test("softres.it: every ID checked against Forever's data", () => {
  const forever = {
    names: { 17068: "Deathbringer", 99: "Something Else" },
    quality: { 17068: 4 },
    items: {
      278209: { inv: 13, cls: 2, sub: 13, icon: 7957629 },
      278607: { inv: 3, cls: 4, sub: 2, icon: 0 },
      17068: { inv: 13, cls: 2, sub: 0, icon: 132400 },
      99: { inv: 1, cls: 4, sub: 1, icon: 1 },
      17966: { inv: 18, cls: 1, sub: 0, icon: 133655 },
    },
  };
  const r = softresList("Hyjal Summit", [
    { id: 278209, name: "Bandalar's Grasp", quality: "Epic", slot: "One-Hand" },
    { id: 278209, name: "Bandalar's Grasp", quality: "Epic", slot: "One-Hand" }, // twice: once
    { id: 278607, name: "Auroral Epaulets", quality: "Epic", slot: "Feet" }, // slot disagrees: kept, reported
    { id: 17068, name: "Deathbringer", quality: "Rare", slot: "One-Hand" }, // Forever's quality wins
    { id: 99, name: "Wrong Item", quality: "Epic", slot: "Head" }, // Forever names it otherwise: left out
    { id: 424242, name: "Mystery", quality: "Epic", slot: "Head" }, // not in Forever's data: kept, reported
    { id: 17966, name: "Onyxia Hide Backpack", quality: "Uncommon", slot: "Bag" },
  ], forever);
  assert.deepStrictEqual(r.ids, [278209, 278607, 17068, 424242, 17966]);
  assert.strictEqual(r.status, "forever");
  assert.strictEqual(r.source, "softres.it");
  assert.deepStrictEqual(r.looks[278209], { name: "Bandalar's Grasp", q: 4, icon: 7957629, slot: "One-Hand", type: "Fist Weapon" });
  assert.deepStrictEqual(r.looks[278607], { name: "Auroral Epaulets", q: 4, slot: "Shoulder", type: "Leather" }); // no icon file: none
  assert.deepStrictEqual(r.looks[17068], { name: "Deathbringer", q: 4, icon: 132400, slot: "One-Hand", type: "Axe", f: true });
  assert.deepStrictEqual(r.looks[17966], { name: "Onyxia Hide Backpack", q: 2, icon: 133655, type: "Bag" });
  assert.deepStrictEqual(r.inForever, { 17068: true });
  assert.strictEqual(r.problems.length, 3);
  assert.ok(r.problems.some((p) => /Auroral Epaulets.*says Feet.*Shoulder/.test(p)));
  assert.ok(r.problems.some((p) => /Wrong Item.*Something Else.*left out/.test(p)));
  assert.ok(r.problems.some((p) => /Mystery.*isn't in Forever's item data/.test(p)));
  assert.strictEqual(softresList("Hyjal Summit", [], forever), null);
});

// v0.18.28: an item that leaves every list keeps its look in LOOT_OLD.
test("items that leave the lists keep their names (LOOT_OLD)", () => {
  const { parseLooks, goneLooks, render } = require("./loot.js");
  const src = [
    'SK.Data.LOOT_ITEMS = {',
    '\t[16914] = { name = "Netherwind Crown", q = 4, icon = "inv_helmet_70", slot = "Head", type = "Cloth" },',
    '\t[18423] = { name = "Head of Onyxia", q = 4, f = true },',
    '}',
    'SK.Data.LOOT_OLD = {',
    '\t[16900] = { name = "Stormrage Cover", q = 4 },',
    '}',
  ].join("\n");
  const looks = parseLooks(src);
  assert.strictEqual(looks[16914].name, "Netherwind Crown");
  assert.strictEqual(looks[18423].f, true);
  assert.deepStrictEqual(goneLooks(looks, new Set([18423])).map(([id]) => id), [16900, 16914]);
  const lua = render({ ony: { ids: [18423], status: "forever", names: {}, inForever: { 18423: true },
    looks: { 18423: looks[18423] } } }, "1.60.1.1", looks);
  const old = lua.split("SK.Data.LOOT_OLD = {")[1];
  assert.ok(/\[16914\] = \{ name = "Netherwind Crown", q = 4, icon = "inv_helmet_70", slot = "Head", type = "Cloth" \}/.test(old));
  assert.ok(/\[16900\] = \{ name = "Stormrage Cover", q = 4 \}/.test(old));
  assert.ok(!/18423/.test(old));
  // Rendering its own output again changes nothing.
  assert.strictEqual(render({ ony: { ids: [18423], status: "forever", names: {}, inForever: { 18423: true },
    looks: { 18423: looks[18423] } } }, "1.60.1.1", parseLooks(lua)).replace(/^-- Generated.*$/m, ""), lua.replace(/^-- Generated.*$/m, ""));
});

// v0.18.34: class spell books come off the lists; plans and off-hands stay.
test("class spell books are left out", () => {
  const { isSpellBook, dropSpellBooks } = require("./loot.js");
  assert.strictEqual(isSpellBook({ cls: 9, sub: 0 }, "Codex: Prayer of Fortitude II"), true);
  assert.strictEqual(isSpellBook({ cls: 9, sub: 4 }, "Plans: Lionheart Helm"), false);
  assert.strictEqual(isSpellBook({ cls: 4, sub: 0 }, "Ancient Cornerstone Grimoire"), false);
  assert.strictEqual(isSpellBook(undefined, "Tome of Frost Ward V"), true);
  assert.strictEqual(isSpellBook(undefined, "Tome of the Lost", "Held In Off-hand"), false);
  assert.strictEqual(isSpellBook(undefined, "Libram of the Wild Sky", "Relic"), false);
  const got = { ids: [1, 2, 3], names: { 1: "Book: Gift of the Wild II", 2: "Plans: Greenhammer", 3: "Tablet of Flame Shock VI" },
    looks: { 1: {}, 2: {}, 3: {} }, inForever: { 1: true, 2: true } };
  const out = dropSpellBooks(got, { items: { 1: { cls: 9, sub: 0 }, 2: { cls: 9, sub: 4 } } });
  assert.deepStrictEqual(got.ids, [2]);
  assert.deepStrictEqual([...out].sort(), [1, 3]);
  assert.deepStrictEqual(got.inForever, { 2: true });
});

// 22 Dec: one slow or broken answer from a site no longer fails the run.
test("curl tries again before giving up", () => {
  const { curl, CURL_TRIES } = require("./loot.js");
  const waits = [];
  let calls = 0;
  const flaky = () => { calls++; if (calls < 3) throw new Error("timed out"); };
  assert.strictEqual(curl("https://example.invalid/x?y=1", "/dev/null", flaky, (ms) => waits.push(ms)), 3);
  assert.deepStrictEqual(waits, [20000, 60000]);
  calls = 0;
  const broken = () => { calls++; throw new Error("504"); };
  assert.throws(() => curl("https://example.invalid/x", "/dev/null", broken, () => {}), /504/);
  assert.strictEqual(calls, CURL_TRIES);
});
