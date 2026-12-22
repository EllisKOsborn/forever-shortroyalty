// Builds Data/Loot.lua: the loot each raid can drop, for Reserve+ (v0.9.0),
// from warcraft.wiki.gg and softres.it, checked against WoW Forever's own
// item data.
//
// Usage:
//   node tools/loot.js                    every raid in RAIDS below
//   node tools/loot.js --check            print what would change, write nothing
//
// How:
//   1. For each raid, find its loot page on warcraft.wiki.gg through the
//      wiki's public API (the pages listed in RAIDS, else a search). The
//      wiki's text may be reused with credit (CC BY-SA); we take only facts
//      (which items, their IDs). Wowhead is NOT read: its terms forbid it.
//   2. Take the items in the page's "Loot" section: every {{loot|...}}
//      template and every [[link]] in it.
//   3. Look each one up on the wiki: an item page links to its database
//      entry ("item=12345") and has a tooltip box with its ID. Pages with
//      neither are not items (bosses, classes, tiers) and are dropped.
//      (v0.18.4) An ID is used only when the item's NAME confirms it
//      (Forever's data, or the page's own tooltip box): wiki links can be
//      wrong. Anything unconfirmed, two items on one ID, or an item that
//      leaves a list is reported (the Loot lists workflow opens a GitHub
//      issue), and a list is never replaced by an empty one.
//   4. Check every ID against Forever's own ItemSparse (wago.tools, product
//      "wowf", newest build): same ID and name = "in Forever's data".
//      Items Forever's data doesn't hold yet (raid loot is often held back
//      until the raid opens) are kept, marked as such.
//   5. (v0.14.1) What the item looks like, for the Loot page: name, quality,
//      icon, slot and type, from the item page's tooltip box ({{#data:
//      Itemtip}}), with Forever's own name and quality winning when its data
//      has the item. The game can't name an item its data doesn't hold, so
//      without this the page showed "item 17068".
//   6. (v0.18.22) Forever's new raids (Barrow Deeps, Hyjal Summit, and
//      Forever's Onyxia) have no wiki loot pages: their lists come from
//      softres.it (used with its owner's permission), each ID checked
//      against Forever's Item table (see SOFTRES). A wiki page for Forever
//      still wins once one exists.
// A raid with no loot page yet keeps the list it has. The addon also learns
// every item that drops and officers can add items, so a wrong or missing
// list is never a dead end. Rerun this after a Forever patch or when the
// wiki gets a raid's loot (or let the weekly GitHub workflow do it).
const fs = require("fs");
const os = require("os");
const path = require("path");
const { execFileSync } = require("child_process");

const ROOT = path.join(__dirname, "..");
const OUT = path.join(ROOT, "Data", "Loot.lua");
const API = "https://warcraft.wiki.gg/api.php";
const AGENT = "ShortRoyaltyLootTool/1.0 (guild addon data script; github.com/EllisKOsborn/forever-shortroyalty)";

// Our raid keys (Data/Attunements.lua) -> where to look, in order:
//   pages:    the wiki's pages for Forever's raid;
//   softres:  (v0.18.22) the raid's name on softres.it (see SOFTRES below);
//   fallback: other wiki pages (the original game's raid), then a search.
const RAIDS = {
  barrow: { name: "Barrow Deeps", pages: ["Barrow Deeps loot", "Barrow Deeps loot (Forever)", "Barrow Deeps (instance)"], softres: "Barrow Deeps", search: "Barrow Deeps loot" },
  // "Hyjal Summit (instance)" is the Burning Crusade raid: last resort only.
  hyjal: { name: "Hyjal Summit", pages: ["Hyjal Summit loot (Forever)", "Hyjal Summit (Forever) loot"], softres: "Hyjal Summit", fallback: ["Hyjal Summit (instance)"], search: "Hyjal Summit Forever loot" },
  // v0.18.4: the Classic loot page is now a table of [[links]] (no {{loot}}
  // templates), so the list hadn't been checked since; read it like UBRS.
  // v0.18.22: Forever's Onyxia drops new items (Corrupted Helms, Black
  // Court Bindings): softres.it's Forever list before the Classic page.
  ony: { name: "Onyxia's Lair", pages: ["Onyxia's Lair loot (Forever)"], softres: "Onyxia's Lair", fallback: ["Onyxia's Lair loot (Classic)"], minQ: 2 },
  // v0.18.3: dungeon groups (owner, 7 Dec: test reserves in a UBRS run). No
  // loot page: the instance page's Loot table of [[links]], uncommon and
  // better only (minQ 2).
  ubrs: { name: "Upper Blackrock Spire", pages: ["Upper Blackrock Spire loot (Forever)", "Upper Blackrock Spire (Forever)", "Upper Blackrock Spire (Classic)"], minQ: 2 },
};

// v0.18.22 (owner, 10 Dec: "softres.it has been updated with the new loot
// from Forever raids"; softres.it's owner gave us permission the same day,
// its terms otherwise forbid copying): the Forever raids' lists come from
// softres.it until the wiki has pages for them. One public raid page there
// lists every item of its raids (id, name, quality, slot, boss); only those
// facts are read, never anyone's reserves. One request per run. Every ID is
// checked against Forever's own item data (softresList): the Item table
// must hold it with the same slot, and ItemSparse's name must agree when it
// has one (it holds most raid loot back, names included).
const SOFTRES = "https://softres.it/raid/" + (process.env.SOFTRES_RAID || "mbk5VMEe");

function htmlDecode(s) {
  return s.replace(/&quot;/g, '"').replace(/&#0?39;/g, "'").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&amp;/g, "&");
}
// The raid page's HTML -> { [raid name]: [{ id, name, quality, slot, from }] },
// {} when the page isn't what we expect. Pure.
function softresInstances(html) {
  const m = /data-page="([^"]*)"/.exec(html || "");
  if (!m) return {};
  let d;
  try { d = JSON.parse(htmlDecode(m[1])); } catch (e) { return {}; }
  const out = {};
  for (const inst of (d && d.props && d.props.raid && d.props.raid.instances) || []) {
    if (typeof inst.name !== "string" || !Array.isArray(inst.items)) continue;
    out[inst.name] = inst.items
      .filter((it) => it && Number.isInteger(it.id) && it.id > 0 && typeof it.name === "string")
      .map((it) => ({ id: it.id, name: it.name, quality: it.quality, slot: it.slot, from: it.from }));
  }
  return out;
}
function softresFetch() {
  const file = path.join(os.tmpdir(), "sr-softres.html");
  try { curl(SOFTRES, file); } catch (e) { console.log("softres.it: couldn't load the page; lists from it are kept"); return {}; }
  const got = softresInstances(fs.readFileSync(file, "utf8"));
  fs.unlinkSync(file); // read the facts, keep no copy
  return got;
}

// Forever's InventoryType (Blizzard_APIDocumentationGenerated
// ItemConstantsDocumentation.lua) -> the slot words the lists use.
const INV_SLOT = { 1: "Head", 2: "Neck", 3: "Shoulder", 4: "Shirt", 5: "Chest", 6: "Waist", 7: "Legs", 8: "Feet", 9: "Wrist", 10: "Hands", 11: "Finger", 12: "Trinket", 13: "One-Hand", 14: "Off Hand", 15: "Ranged", 16: "Back", 17: "Two-Hand", 18: "Bag", 19: "Tabard", 20: "Chest", 21: "Main Hand", 22: "Off Hand", 23: "Held In Off-hand", 25: "Thrown", 26: "Ranged", 28: "Relic" };
// ItemClass 2 = weapon (ItemWeaponSubclass), 4 = armour (ItemArmorSubclass), 1 = bag.
const WEAPON = { 0: "Axe", 1: "Axe", 2: "Bow", 3: "Gun", 4: "Mace", 5: "Mace", 6: "Polearm", 7: "Sword", 8: "Sword", 10: "Staff", 13: "Fist Weapon", 15: "Dagger", 16: "Thrown", 18: "Crossbow", 19: "Wand", 20: "Fishing Pole" };
const ARMOUR = { 1: "Cloth", 2: "Leather", 3: "Mail", 4: "Plate", 6: "Shield", 7: "Libram", 8: "Idol", 9: "Totem" };
function typeOf(row) {
  if (!row) return undefined;
  if (row.cls === 2) return WEAPON[row.sub];
  if (row.cls === 4) return ARMOUR[row.sub];
  if (row.cls === 1) return "Bag";
  return undefined;
}
// softres.it says "Shield" where the game's slot is the off hand.
function sameSlot(said, inv) {
  const mine = INV_SLOT[inv];
  if (!said || !mine) return true; // tokens (no slot of their own) and unknown words
  const a = said.toLowerCase(), b = mine.toLowerCase();
  return a === b || (a === "shield" && b === "off hand") || (a === "off hand" && b === "held in off-hand");
}

// One softres.it raid -> the same shape as fromPage's result, or null.
// forever = { names, quality, items: { [id]: { inv, cls, sub, icon } } }. Pure.
function softresList(raidName, items, forever) {
  const ids = [], names = {}, looks = {}, inForever = {}, problems = [];
  for (const it of items || []) {
    const id = it.id;
    if (looks[id]) continue;
    const row = forever.items[id];
    const fn = forever.names[id];
    const label = clean(it.name, 80) || String(id);
    if (fn && normName(fn) !== normName(it.name)) {
      problems.push(`${raidName}: softres.it's ${label} (${id}) is ${fn} in Forever's data; left out`);
      continue;
    }
    if (!row) problems.push(`${raidName}: ${label} (${id}) isn't in Forever's item data; check softres.it`);
    else if (!sameSlot(it.slot, row.inv)) problems.push(`${raidName}: ${label} (${id}): softres.it says ${it.slot}, Forever's data ${INV_SLOT[row.inv]}`);
    const look = { name: (fn && clean(fn, 80)) || label };
    const q = fn && forever.quality[id] !== undefined ? forever.quality[id] : QUALITY[String(it.quality || "").toLowerCase()];
    if (q !== undefined) look.q = q;
    if (row && row.icon > 0) look.icon = row.icon; // the game's file ID: a real icon for items the game can't name yet
    look.slot = (row && INV_SLOT[row.inv]) || clean(it.slot, 24);
    const t = typeOf(row);
    if (t) look.type = t;
    if (t && t === look.slot) delete look.slot; // a bag: "Bag", not "Bag, Bag"
    if (fn) { look.f = true; inForever[id] = true; }
    ids.push(id); names[id] = look.name; looks[id] = look;
  }
  if (!ids.length) return null;
  for (const p of sameNames(ids, looks)) problems.push(`${raidName}: ${p}`);
  return { ids, status: "forever", source: "softres.it", names, inForever, looks, problems };
}

// v0.18.34 (owner, 14 Dec: "Codex's and books, grimoires, tomes etcetc
// should be removed from the loot list. Only BoEs from trash and raid boss
// drops … should show."): class spell books (Book:, Codex:, Grimoire of,
// Tome of, Tablet of, Libram:) aren't reservable loot. Forever's Item table: ClassID 9
// (Recipe), SubclassID 0 (Book). Profession plans (SubclassID 1-11) and
// off-hands named "Grimoire"/"Tome" (ClassID 4) stay. Items Forever's data
// doesn't hold yet: by name, when they have no slot (a relic "Libram of
// …" has one). Pure.
const BOOK_NAME = /^(Book|Codex|Grimoire|Tome|Tablet|Libram)\b/i;
function isSpellBook(row, name, slot) {
  if (row && row.cls !== undefined) return row.cls === 9 && row.sub === 0;
  return BOOK_NAME.test(String(name || "")) && !slot;
}
// Takes them out of a list (fromPage's or softresList's shape). Returns
// the IDs taken out.
function dropSpellBooks(got, forever) {
  const out = new Set();
  if (!got) return out;
  got.ids = got.ids.filter((id) => {
    const look = (got.looks && got.looks[id]) || {};
    if (!isSpellBook(forever.items && forever.items[id], (got.names && got.names[id]) || look.name, look.slot)) return true;
    out.add(id);
    for (const t of [got.names, got.looks, got.inForever]) if (t) delete t[id];
    return false;
  });
  return out;
}

// Links that are never items.
const NOT_ITEMS = /^(File|Category|Template|Special|Help|User|Image):|^(Priest|Warlock|Mage|Rogue|Druid|Hunter|Shaman|Warrior|Paladin|Tier \d+|Patch .*|World of Warcraft.*)$/;

// 22 Dec: two runs failed on one bad answer from a site (wago.tools timed
// out, the wiki gave a 504). Try each request up to CURL_TRIES times, with
// a wait in between, before giving up.
const CURL_TRIES = 3;
const CURL_WAIT = [20000, 60000]; // ms before the 2nd and 3rd try
function curl(url, file, run = execFileSync, wait = (ms) => sleep(ms)) {
  for (let n = 1; ; n++) {
    try {
      run("curl", ["-sSfL", "-m", "120", "-A", AGENT, "-o", file, url], { stdio: ["ignore", "ignore", "inherit"] });
      return n;
    } catch (e) {
      if (n >= CURL_TRIES) throw e;
      const ms = CURL_WAIT[n - 1] || CURL_WAIT[CURL_WAIT.length - 1];
      console.log("Couldn't load " + url.replace(/\?.*/, "") + " (try " + n + " of " + CURL_TRIES + "), trying again in " + ms / 1000 + " s");
      wait(ms);
    }
  }
}
function getJSON(params) {
  const q = Object.entries(Object.assign({ format: "json", formatversion: "2" }, params))
    .map(([k, v]) => k + "=" + encodeURIComponent(v)).join("&");
  const tmp = path.join(os.tmpdir(), "sr-wiki.json");
  curl(API + "?" + q, tmp);
  return JSON.parse(fs.readFileSync(tmp, "utf8"));
}
const sleep = (ms) => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms); // be gentle with the wiki

// The wikitext of a page, or null.
function wikitext(title) {
  const d = getJSON({ action: "parse", page: title, prop: "wikitext", redirects: "1" });
  sleep(500);
  return d.parse ? { title: d.parse.title, text: d.parse.wikitext } : null;
}

function searchTitle(q) {
  const d = getJSON({ action: "query", list: "search", srsearch: q, srlimit: "5" });
  sleep(500);
  const hit = (d.query && d.query.search || []).find((s) => /loot/i.test(s.title));
  return hit ? hit.title : null;
}

// Item titles in the page's Loot section (everything if there's no such
// heading). The {{loot|quality|Title}} entries when the page has them
// (common and poor ones, like quest books, are left out); otherwise every
// [[link]] in the section (non-items are dropped later: they have no ID).
function itemTitles(text) {
  const m = text.match(/==\s*Loot\s*==([\s\S]*?)(\n==[^=]|$)/i);
  const section = m ? m[1] : text;
  const titles = new Set();
  for (const t of section.matchAll(/\{\{\s*loot\s*\|\s*([^|}]*)\|([^|}]+)/gi)) {
    if (!/^(common|poor|junk)$/i.test(t[1].trim())) titles.add(t[2].trim());
  }
  if (titles.size) return [...titles];
  // v0.18.4: links the page marks "(quest)" are quest items (Draconic for
  // Dummies only drops for someone on its quest): nothing to reserve.
  const quest = new Set();
  for (const t of section.matchAll(/\[\[([^\]|#]+)(?:[|#][^\]]*)?\]\]\s*'*\(\s*quest\s*\)/gi)) quest.add(t[1].trim());
  for (const t of section.matchAll(/\[\[([^\]|#]+)(?:[|#][^\]]*)?\]\]/g)) {
    const title = t[1].trim();
    if (!NOT_ITEMS.test(title) && !quest.has(title)) titles.add(title);
  }
  if (quest.size) console.log(`  left out (marked quest): ${[...quest].join("; ")}`);
  return [...titles];
}

// One ID per item: a Forever link wins; else IDs Forever's data holds;
// else the lowest (the original item, not a later copy such as Season of
// Discovery's 228xxx versions).
function pickIDs(ids, forever, foreverNames) {
  if (forever) return [forever];
  const known = ids.filter((id) => foreverNames[id]);
  if (known.length) return known;
  return ids.length ? [Math.min(...ids)] : [];
}

// title -> item IDs, from the external links on each item page.
function itemIDs(titles) {
  // -> { [title] = { ids, forever } }
  const out = {};
  for (let i = 0; i < titles.length; i += 40) {
    const batch = titles.slice(i, i + 40);
    const d = getJSON({ action: "query", prop: "extlinks", titles: batch.join("|"), ellimit: "max", redirects: "1" });
    sleep(500);
    const back = {}; // redirect target -> original title
    for (const r of (d.query && d.query.redirects) || []) back[r.to] = r.from;
    for (const n of (d.query && d.query.normalized) || []) back[n.to] = n.from;
    for (const p of (d.query && d.query.pages) || []) {
      const ids = new Set();
      let forever = null;
      for (const l of p.extlinks || []) {
        const url = l.url || l["*"] || "";
        const m = url.match(/wowhead\.com\/(?:([a-z-]+)\/)?item[=/](\d+)/i);
        if (m) {
          ids.add(Number(m[2]));
          if (m[1] === "forever") forever = Number(m[2]);
        }
      }
      if (ids.size) out[back[p.title] || p.title] = { ids: [...ids], forever };
    }
  }
  return out;
}

// v0.18.4 (owner, 7 Dec: "I'm not seeing Leggings of Torment" ... "make
// sure this doesn't happen for any other item"): a wiki page's links can be
// wrong. On 7 Dec the pages for Leggings of Torment, Handguards of Savagery
// and Shroud of Domination all linked to 22336 (Draconian Aegis of the
// Legion), so they were taken as duplicates and silently dropped. Now an ID
// is only used when the item's NAME confirms it:
//   - Forever's item data has that ID under the same name, or
//   - the item's own wiki page has a tooltip box with that ID (and the same
//     name, when the box names it).
// Candidates, in order: the page's Forever link, its tooltip IDs, its other
// links, and every ID Forever's data holds under that exact name. Among the
// confirmed ones: the Forever link, else the ones Forever's data holds,
// else the lowest (the original item, not a later copy such as Season of
// Discovery's 228xxx versions). Nothing is dropped quietly: an item with no
// confirmed ID keeps its best guess and is reported as a problem, and so is
// one ID claimed by two different items.

// "Plans: Arcanite Champion#Classic" / "Felstriker (Classic)" / curly
// quotes / double spaces -> "plans: arcanite champion" / "felstriker".
function normName(v) {
  return String(v || "").replace(/#.*$/, "").replace(/\s*\([^)]*\)\s*$/, "")
    .replace(/[‘’`]/g, "'").replace(/\s+/g, " ").trim().toLowerCase();
}

// Forever's names -> { [normName]: [ids] }.
function namesIndex(names) {
  const out = {};
  for (const [id, n] of Object.entries(names)) {
    const k = normName(n);
    if (k) (out[k] = out[k] || []).push(Number(id));
  }
  return out;
}

// One title: { ids, confirmed, problem }. links = { ids, forever } or
// undefined; tips = the page's tooltip boxes; forever = { names };
// byName = namesIndex(forever.names). Pure.
function resolveItem(title, links, tips, forever, byName) {
  const want = normName(title);
  tips = tips || [];
  const tipIDs = tips.map((x) => x.itemid).filter((n) => Number.isInteger(n) && n > 0);
  const linkIDs = links ? links.ids : [];
  const seen = new Set();
  const cands = [];
  for (const id of [links && links.forever, ...tipIDs, ...linkIDs]) {
    if (Number.isInteger(id) && id > 0 && !seen.has(id)) { seen.add(id); cands.push(id); }
  }
  const confirmed = (id) => {
    const fn = forever.names[id];
    if (fn !== undefined && fn !== "") return normName(fn) === want;
    return tips.some((x) => x.itemid === id && (!x.name || normName(x.name) === want));
  };
  const ok = cands.filter(confirmed);
  if (ok.length) {
    if (links && links.forever && ok.includes(links.forever)) return { ids: [links.forever], confirmed: true };
    const known = ok.filter((id) => forever.names[id]);
    if (known.length) return { ids: known, confirmed: true };
    return { ids: [Math.min(...ok)], confirmed: true };
  }
  // The page itself confirms nothing: Forever's data by name, but only
  // when exactly one item has that name ("Draconic for Dummies (6)" is one
  // of 8 chapters with the same name: never all of them).
  const named = (byName[want] || []).filter((id) => !seen.has(id));
  if (named.length === 1) return { ids: named, confirmed: true };
  for (const id of named) { seen.add(id); cands.push(id); }
  if (!cands.length) return { ids: [], confirmed: false }; // a boss, a class, a quest: not an item
  // Nothing confirms it: keep the old pick (never drop an item quietly), report it.
  const guess = linkIDs.length ? pickIDs(linkIDs, links.forever, forever.names) : [Math.min(...cands)];
  return { ids: guess, confirmed: false, problem: `${title}: no ID confirmed by its name (tried ${cands.join(", ")}); using ${guess.join("/")}` };
}

// Two IDs with the same name in one list are a problem unless Forever's
// data holds both (Head of Onyxia: one for each faction). Pure.
function sameNames(ids, looks) {
  const by = {};
  for (const id of ids) {
    const k = normName(looks[id] && looks[id].name);
    if (k) (by[k] = by[k] || []).push(id);
  }
  const out = [];
  for (const list of Object.values(by)) {
    if (list.length > 1 && !list.every((id) => looks[id].f)) out.push(`${looks[list[0]].name}: ${list.length} IDs (${list.join(", ")}) with one name`);
  }
  return out;
}

// Every title of a raid -> { picks: [{ title, id }], problems, notItems }.
// Pure. One ID for two different items is a problem (the second keeps
// nothing rather than the wrong item).
function resolveItems(titles, links, tips, forever, mustBeItems) {
  const byName = namesIndex(forever.names);
  const picks = [], problems = [], notItems = [];
  const owner = {};
  for (const t of titles) {
    const r = resolveItem(t, links[t], tips[t], forever, byName);
    if (r.problem) problems.push(r.problem);
    if (!r.ids.length) {
      if (mustBeItems) problems.push(`${t}: no item ID found`);
      else notItems.push(t);
      continue;
    }
    for (const id of r.ids) {
      if (owner[id] !== undefined) {
        if (normName(owner[id]) !== normName(t)) problems.push(`${t}: same ID ${id} as ${owner[id]}; check the wiki`);
        continue;
      }
      owner[id] = t;
      picks.push({ title: t, id });
    }
  }
  return { picks, problems, notItems };
}

// What each item looks like: title -> [{ itemid, name, quality, icon, slot,
// type }], from the {{#data:Itemtip ...}} boxes on its wiki page (one per
// version of the item). Only plain facts are kept, cleaned for Lua.
const QUALITY = { poor: 0, common: 1, uncommon: 2, rare: 3, epic: 4, legendary: 5, artifact: 6, heirloom: 7 };
function clean(v, max) {
  if (typeof v !== "string") return undefined;
  v = v.replace(/\[\[(?:[^\]|]*\|)?([^\]]*)\]\]/g, "$1") // [[link|text]] -> text
    .replace(/<[^>]*>/g, "").replace(/'{2,}/g, "")          // html, bold/italic
    .replace(/[^\x20-\x7eÀ-ɏ]/g, "").trim();       // letters, digits, punctuation
  return v ? v.slice(0, max || 60) : undefined;
}
function itemTips(text) {
  const out = [];
  for (const m of text.matchAll(/\{\{\s*#data:Itemtip([\s\S]*?)\n\s*\}\}/gi)) {
    const f = {};
    for (const l of m[1].split("\n")) {
      const kv = l.match(/^\s*\|\s*(\w+)\s*=\s*(.*)$/);
      if (kv) f[kv[1].toLowerCase()] = kv[2];
    }
    const icon = (f.icon || "").trim().toLowerCase();
    out.push({
      itemid: Number(f.itemid) || null,
      name: clean(f.name, 80),
      quality: QUALITY[(f.quality || "").trim().toLowerCase()],
      icon: /^[a-z0-9_-]{3,80}$/.test(icon) ? icon : undefined,
      slot: clean(f.slot, 24),
      type: clean(f.type, 24),
    });
  }
  return out;
}
function itemPages(titles) {
  const out = {};
  for (let i = 0; i < titles.length; i += 40) {
    const batch = titles.slice(i, i + 40);
    const d = getJSON({ action: "query", prop: "revisions", rvprop: "content", rvslots: "main", titles: batch.join("|"), redirects: "1" });
    sleep(500);
    const back = {};
    for (const r of (d.query && d.query.redirects) || []) back[r.to] = r.from;
    for (const n of (d.query && d.query.normalized) || []) back[n.to] = n.from;
    for (const p of (d.query && d.query.pages) || []) {
      const rev = p.revisions && p.revisions[0];
      const text = rev && ((rev.slots && rev.slots.main && rev.slots.main.content) || rev.content);
      if (text) out[back[p.title] || p.title] = itemTips(text);
    }
  }
  return out;
}
// The look of one item: its own tooltip box (same item ID), else the
// page's first; Forever's name and quality win when its data has the item.
function lookOf(id, title, tips, forever) {
  const list = tips[title] || [];
  const t = list.find((x) => x.itemid === id) || list[0] || {};
  const info = { name: t.name || clean(title.replace(/ \((Classic|tier \d+|Forever)\)$/i, ""), 80), q: t.quality, icon: t.icon, slot: t.slot, type: t.type };
  if (forever.names[id]) {
    info.name = clean(forever.names[id], 80) || info.name;
    if (forever.quality[id] !== undefined) info.q = forever.quality[id];
    info.f = true;
  }
  return info;
}

// Forever's item data: id -> name, quality (newest build).
function foreverItems() {
  const tmp = path.join(os.tmpdir(), "sr-builds.json");
  curl("https://wago.tools/api/builds", tmp);
  const build = JSON.parse(fs.readFileSync(tmp, "utf8")).wowf[0].version;
  const csv = path.join(os.tmpdir(), "sr-itemsparse.csv");
  curl("https://wago.tools/db2/ItemSparse/csv?build=" + build, csv);
  const lines = fs.readFileSync(csv, "utf8").split(/\r?\n/);
  const head = lines[0].split(",");
  const iId = head.indexOf("ID"), iName = head.indexOf("Display_lang"), iQ = head.indexOf("OverallQualityID");
  const names = {}, quality = {};
  const last = Math.max(iId, iName, iQ);
  for (const line of lines.slice(1)) {
    // Names come before most commas we care about only when quoted; a small CSV reader is enough here.
    const cells = [];
    let cur = "", q = false;
    for (let i = 0; i < line.length; i++) {
      const c = line[i];
      if (q) { if (c === '"' && line[i + 1] === '"') { cur += '"'; i++; } else if (c === '"') q = false; else cur += c; }
      else if (c === '"') q = true;
      else if (c === ",") { cells.push(cur); cur = ""; if (cells.length > last) break; }
      else cur += c;
    }
    cells.push(cur);
    if (cells[iId]) {
      names[Number(cells[iId])] = cells[iName];
      if (iQ >= 0 && cells[iQ] !== undefined && cells[iQ] !== "") quality[Number(cells[iId])] = Number(cells[iQ]);
    }
  }
  // v0.18.22: the Item table holds every item, even those ItemSparse holds
  // back: slot (InventoryType), class/subclass and icon file ID.
  const icsv = path.join(os.tmpdir(), "sr-item.csv");
  curl("https://wago.tools/db2/Item/csv?build=" + build, icsv);
  const items = itemTable(fs.readFileSync(icsv, "utf8"));
  return { build, names, quality, items };
}

// Forever's Item table CSV (numbers only) -> { [id]: { inv, cls, sub, icon } }. Pure.
function itemTable(text) {
  const lines = text.split(/\r?\n/);
  const head = lines[0].split(",");
  const col = (n) => head.indexOf(n);
  const iId = col("ID"), iCls = col("ClassID"), iSub = col("SubclassID"), iInv = col("InventoryType"), iIcon = col("IconFileDataID");
  const out = {};
  for (const line of lines.slice(1)) {
    const c = line.split(",");
    const id = Number(c[iId]);
    if (!Number.isInteger(id) || id <= 0) continue;
    out[id] = { inv: Number(c[iInv]), cls: Number(c[iCls]), sub: Number(c[iSub]), icon: Number(c[iIcon]) || 0 };
  }
  return out;
}

// v0.18.28: every look in the current file (LOOT_ITEMS and LOOT_OLD), so
// an item that leaves a list keeps its name for reserves and history made
// while it was on it (owner's screenshot, 13 Dec: "item 16914").
function parseLooks(src) {
  const looks = {};
  for (const m of (src || "").matchAll(/^\t\[(\d+)\] = \{ (.*) \},$/gm)) {
    const info = {};
    for (const f of m[2].matchAll(/(\w+) = ("(?:[^"\\]|\\.)*"|\d+|true)/g)) {
      info[f[1]] = f[2] === "true" ? true : /^\d+$/.test(f[2]) ? Number(f[2]) : JSON.parse(f[2]);
    }
    looks[m[1]] = info;
  }
  return looks;
}
function currentLooks() {
  return fs.existsSync(OUT) ? parseLooks(fs.readFileSync(OUT, "utf8")) : {};
}
// The looks of items on no list any more, by ID. Pure.
function goneLooks(oldLooks, listed) {
  return Object.keys(oldLooks || {}).map(Number).filter((id) => !listed.has(id) && oldLooks[id] && oldLooks[id].name)
    .sort((a, b) => a - b).map((id) => [id, oldLooks[id]]);
}

// The current file's lists (kept for raids the wiki has nothing for yet).
function currentLists() {
  if (!fs.existsSync(OUT)) return {};
  const src = fs.readFileSync(OUT, "utf8");
  const out = {};
  for (const m of src.matchAll(/^\t(\w+) = \{\n([\s\S]*?)\n\t\},/gm)) {
    const ids = [...m[2].matchAll(/^\t\t\t(\d+),/gm)].map((x) => Number(x[1]));
    const st = (m[2].match(/status = "(\w+)"/) || [])[1];
    const src2 = (m[2].match(/source = "([^"]*)"/) || [])[1];
    out[m[1]] = { ids, status: st, source: src2, names: Object.fromEntries([...m[2].matchAll(/^\t\t\t(\d+), -- (.*?)(?: \(not in Forever's data yet\))?$/gm)].map((x) => [x[1], x[2]])), looks: {} };
  }
  // A kept list keeps its looks (the LOOT_ITEMS lines) and its "not in
  // Forever's data yet" marks (from f).
  const looks = parseLooks(src);
  for (const r of Object.values(out)) {
    r.inForever = {};
    for (const id of r.ids) {
      if (looks[id]) r.looks[id] = looks[id];
      if (looks[id] && looks[id].f) r.inForever[id] = true;
    }
  }
  return out;
}

function main() {
  const check = process.argv.includes("--check");
  const forever = foreverItems();
  const old = currentLists();
  const result = {};
  const problems = [];
  // One page's list, or null when it has no items (a Loot section that
  // only points elsewhere). v0.18.4: any page may use {{loot}} templates
  // (every entry is an item) or a table of [[links]] (bosses and the like
  // are dropped, uncommon and better only), whatever RAIDS says, so a new
  // Forever page works in either format.
  function fromPage(key, raid, page) {
    const templates = /\{\{\s*loot\s*\|/i.test(page.text);
    const minQ = raid.minQ !== undefined ? raid.minQ : (templates ? undefined : 2);
    const titles = itemTitles(page.text);
    if (!titles.length) return null;
    const tips = itemPages(titles);
    const found = resolveItems(titles, itemIDs(titles), tips, forever, templates);
    const items = [];
    const names = {};
    const looks = {};
    const lowQ = [];
    for (const { title: t, id } of found.picks) {
      const look = lookOf(id, t, tips, forever);
      // No quest items or junk. Only a KNOWN low quality is left out; an
      // item whose quality nobody states stays in.
      if (minQ !== undefined && look.q !== undefined && look.q < minQ) { lowQ.push(look.name || t); continue; }
      items.push(id); looks[id] = look; names[id] = look.name;
    }
    if (!items.length) return null;
    if (lowQ.length) console.log(`  left out (quest items and junk): ${lowQ.join("; ")}`);
    if (found.notItems.length) console.log(`  not items (no ID): ${found.notItems.join("; ")}`);
    const found2 = [];
    for (const p of sameNames(items, looks)) found2.push(`${raid.name}: ${p}`);
    for (const p of found.problems) found2.push(`${raid.name}: ${p}`);
    const gone = (old[key] && old[key].source === page.title ? old[key].ids : []).filter((id) => !items.includes(id));
    for (const id of gone) found2.push(`${raid.name}: ${old[key].names[id] || id} (${id}) is no longer on the list; check the wiki`);
    const inForever = {};
    for (const id of items) if (forever.names[id]) inForever[id] = true;
    const status = /Forever/i.test(page.title) ? "forever" : "classic";
    return { ids: items, status, source: page.title, names, inForever, looks, build: forever.build, problems: found2 };
  }
  let softres = null; // loaded once, only when a raid needs it
  for (const [key, raid] of Object.entries(RAIDS)) {
    let got = null;
    const tried = new Set();
    const books = new Set(); // class spell books taken out (v0.18.34)
    const tryPages = (list) => {
      for (const t of list) {
        if (got || tried.has(t)) continue;
        tried.add(t);
        const page = wikitext(t);
        if (page && (/\{\{\s*loot\s*\|/i.test(page.text) || /==\s*Loot\s*==/i.test(page.text))) got = fromPage(key, raid, page);
        if (got) { for (const id of dropSpellBooks(got, forever)) books.add(id); if (!got.ids.length) got = null; }
      }
    };
    tryPages(raid.pages);
    if (!got && raid.softres) {
      if (!softres) softres = softresFetch();
      if (softres[raid.softres]) got = softresList(raid.name, softres[raid.softres], forever);
      for (const id of dropSpellBooks(got, forever)) books.add(id);
      if (got && !got.ids.length) got = null;
      if (got) {
        const gone = (old[key] && old[key].source === got.source ? old[key].ids : []).filter((id) => !got.ids.includes(id) && !books.has(id));
        for (const id of gone) got.problems.push(`${raid.name}: ${old[key].names[id] || id} (${id}) is no longer on softres.it's list`);
      }
    }
    if (!got) {
      const rest = (raid.fallback || []).slice();
      if (raid.search) { const t = searchTitle(raid.search); if (t) rest.push(t); }
      tryPages(rest);
    }
    // Never swap a list for nothing: no page with items keeps the old list.
    if (!got) {
      console.log(`${raid.name}: no loot page on the wiki yet; keeping ${old[key] ? old[key].ids.length : 0} items`);
      result[key] = old[key] || { ids: [], status: "todo", names: {} };
      continue;
    }
    for (const p of got.problems) problems.push(p);
    console.log(`${raid.name}: ${got.source}: ${got.ids.length} items, ${Object.keys(got.inForever).length} in Forever's data (build ${forever.build})`);
    result[key] = got;
  }
  // Problems go to the log, and on GitHub to the run's summary page as
  // warnings, so a person can fix the wiki or the list.
  for (const p of problems) console.log(process.env.GITHUB_ACTIONS ? `::warning title=Loot list::${p}` : `PROBLEM: ${p}`);
  if (process.env.GITHUB_STEP_SUMMARY && problems.length) {
    fs.appendFileSync(process.env.GITHUB_STEP_SUMMARY, "## Loot list problems\n\n" + problems.map((p) => `- ${p}`).join("\n") + "\n");
  }
  if (!problems.length) console.log("Every item's ID is confirmed by its name.");
  // For the Loot lists workflow: it opens a GitHub issue when this isn't empty.
  if (process.env.LOOT_PROBLEMS) fs.writeFileSync(process.env.LOOT_PROBLEMS, problems.map((p) => `- ${p}\n`).join(""));
  const lua = render(result, forever.build, currentLooks());
  const before = fs.existsSync(OUT) ? fs.readFileSync(OUT, "utf8") : "";
  const changed = strip(before) !== strip(lua);
  if (check) { console.log(changed ? "Data/Loot.lua would change" : "Data/Loot.lua is up to date"); process.exit(changed ? 2 : 0); }
  if (changed) { fs.writeFileSync(OUT, lua); console.log("wrote", OUT); } else console.log("no change");
}

// The header has the date and build; compare without it.
function strip(s) { return s.replace(/^-- Generated .*$/m, "").replace(/^-- Forever item data: .*$/m, ""); }

function render(result, build, oldLooks) {
  const L = [];
  L.push("-- Raid loot lists for Reserve+ (v0.9.0). GENERATED by tools/loot.js: don't edit by hand.");
  L.push("-- Generated " + new Date().toISOString().slice(0, 10) + " from warcraft.wiki.gg (CC BY-SA; facts only: which items, their IDs)");
  L.push("-- and softres.it (Forever's new raids; used with its owner's permission, 10 Dec 2026).");
  L.push("-- Forever item data: wago.tools build " + build + ".");
  L.push("--");
  L.push("-- status: \"forever\" = a list for Forever (the wiki's page or softres.it); \"classic\" = the original game's");
  L.push("-- loot (Forever may change it); \"todo\" = no loot page yet. Every item is");
  L.push("-- marked whether Forever's own item data holds it yet: raid loot is often");
  L.push("-- held back until the raid opens. The addon also learns every item that");
  L.push("-- drops, and officers can add items (Loot > Rules), so the lists fix");
  L.push("-- themselves after a kill.");
  L.push("local _, SK = ...");
  L.push("SK.Data = SK.Data or {}");
  L.push("");
  L.push("SK.Data.LOOT = {");
  for (const key of Object.keys(RAIDS)) {
    const r = result[key] || { ids: [], status: "todo", names: {} };
    L.push(`\t${key} = {`);
    L.push(`\t\tstatus = "${r.status || "todo"}",`);
    if (r.source) L.push(`\t\tsource = "${r.source.replace(/"/g, "'")}",`);
    L.push("\t\titems = {");
    for (const id of r.ids) {
      const name = (r.names && r.names[id]) || "";
      const note = r.inForever && !r.inForever[id] ? " (not in Forever's data yet)" : "";
      L.push(name || note ? `\t\t\t${id}, -- ${name}${note}` : `\t\t\t${id},`);
    }
    L.push("\t\t},");
    L.push("\t},");
  }
  L.push("}");
  L.push("");
  L.push("-- What each listed item looks like (v0.14.1), so the Loot page can show");
  L.push("-- items the game can't name yet: name, q = quality (0 poor .. 5");
  L.push("-- legendary), icon (a file in Interface\\Icons, or the game's file ID as a");
  L.push("-- number), slot and type, from the item's wiki tooltip or Forever's Item");
  L.push("-- table; f = Forever's own data has the item (its name and quality are used then).");
  L.push("SK.Data.LOOT_ITEMS = {");
  // JSON's string escapes (\" and \\) are Lua's too; clean() left no control characters.
  const line = (id, info) => {
    const parts = [`name = ${JSON.stringify(info.name)}`];
    if (Number.isInteger(info.q) && info.q >= 0 && info.q <= 7) parts.push(`q = ${info.q}`);
    if (info.icon) parts.push(`icon = ${JSON.stringify(info.icon)}`);
    if (info.slot) parts.push(`slot = ${JSON.stringify(info.slot)}`);
    if (info.type) parts.push(`type = ${JSON.stringify(info.type)}`);
    if (info.f) parts.push("f = true");
    return `\t[${id}] = { ${parts.join(", ")} },`;
  };
  const seen = new Set();
  for (const key of Object.keys(RAIDS)) {
    const r = result[key] || { ids: [] };
    for (const id of r.ids) {
      const info = r.looks && r.looks[id];
      if (seen.has(id) || !info || !info.name) continue;
      seen.add(id);
      L.push(line(id, info));
    }
  }
  L.push("}");
  L.push("");
  L.push("-- v0.18.28: items that were on a list and left it (e.g. Onyxia's Classic tier");
  L.push("-- helms), kept so reserves and history from then still show a name.");
  L.push("-- Not reservable: the addon only offers the lists above.");
  L.push("SK.Data.LOOT_OLD = {");
  const listed = new Set();
  for (const key of Object.keys(RAIDS)) for (const id of (result[key] || { ids: [] }).ids) listed.add(id);
  for (const [id, info] of goneLooks(oldLooks, listed)) L.push(line(id, info));
  L.push("}");
  return L.join("\n") + "\n";
}

if (require.main === module) main();

module.exports = { isSpellBook, dropSpellBooks, parseLooks, goneLooks, render, resolveItem, resolveItems, sameNames, namesIndex, normName, itemTitles, itemTips, pickIDs, softresInstances, softresList, itemTable, sameSlot, typeOf, curl, CURL_TRIES };
