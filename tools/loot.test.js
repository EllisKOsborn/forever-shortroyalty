// node --test tools/loot.test.js (no network: only the pure parts of loot.js)
"use strict";
const test = require("node:test");
const assert = require("node:assert");
const { checkIDs, itemTips } = require("./loot.js");

test("a wrong wiki link loses to the page's own tooltip ID (Leggings of Torment, 7 Dec)", () => {
  const ids = {
    "Draconian Aegis of the Legion": { ids: [22336], forever: null },
    "Leggings of Torment": { ids: [22336], forever: null },
    "Ironweave Cowl": { ids: [22302, 228681], forever: 22302 },
  };
  const tips = {
    "Draconian Aegis of the Legion": [{ itemid: 22336 }],
    "Leggings of Torment": itemTips("{{#data:Itemtip\n|name=Leggings of Torment\n|quality=rare\n|itemid=22342\n}}"),
    "Ironweave Cowl": [{ itemid: 22302 }, { itemid: 228681 }],
    "No Links Item": [{ itemid: 12345 }],
  };
  const log = console.log;
  console.log = () => {};
  const out = checkIDs(ids, tips, Object.keys(tips).concat("Lord Valthalak"));
  console.log = log;
  assert.deepStrictEqual(out["Leggings of Torment"], { ids: [22342], forever: null });
  assert.deepStrictEqual(out["Draconian Aegis of the Legion"], ids["Draconian Aegis of the Legion"]);
  assert.deepStrictEqual(out["Ironweave Cowl"], ids["Ironweave Cowl"]);
  assert.deepStrictEqual(out["No Links Item"], { ids: [12345], forever: null });
  assert.strictEqual(out["Lord Valthalak"], undefined);
});
