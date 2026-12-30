// Renders the README pictures (docs/images/*.png) from the browser preview,
// preview/index.html, which draws the windows from UI/Theme.lua's values.
// Usage: node docs/mockups/render.js
// Uses Playwright when installed (cloud sessions), otherwise Google Chrome's
// headless mode. Pictures are 2x PNG. Run
// `node tools/preview-tokens.js` first if Theme.lua changed.
const path = require("path");
const fs = require("fs");
const { execFileSync } = require("child_process");

const ROOT = path.join(__dirname, "..", "..");
const OUT = path.join(ROOT, "docs", "images");
const PAGE = "file://" + path.join(ROOT, "preview", "index.html");
const W = 960, H = 600; // Theme.SIZES.window (v0.6.0)
const LWW = 340, LWH = 360; // v0.18.12 the small loot window (UI/LootWindow.lua LW.Size)

// name -> [query, width, height]
const SHOTS = {
  banner: ["shot=banner", 1200, 300],
  overview: ["shot=1&screen=overview&data=full", W, H],
  roster: ["shot=1&screen=roster&data=full", W, H],
  attunement: ["shot=1&screen=roster&data=full&raid=ony", W, H],
  character: ["shot=1&screen=character&data=full", W, H],
  crafters: ["shot=1&screen=crafters&data=full", W, H],
  professions: ["shot=1&screen=professions&data=full", W, H],
  "professions-one": ["shot=1&screen=professions&data=full&prof=171", W, H],
  "professions-crafter": ["shot=1&screen=professions&data=full&prof=171&crafter=Brambletoe", W, H],
  cooldowns: ["shot=1&screen=professions&data=full&profView=cooldowns", W, H],
  "all-recipes": ["shot=1&screen=professions&data=full&profView=recipes", W, H],
  "getting-started": ["shot=1&screen=overview&data=full&start=1", W, H],
  reminder: ["shot=1&screen=overview&data=full&start=1&remind=1", W, H + 52],
  settings: ["shot=1&screen=settings&data=full", W, H],
  "settings-advanced": ["shot=1&screen=settings&data=full&setView=advanced", W, H],
  "accent-gold": ["shot=1&screen=roster&data=full&accent=gold", W, H],
  "accent-class": ["shot=1&screen=overview&data=full&accent=class", W, H],
  tooltips: ["shot=tooltip", W, 440],
  "short-words": ["shot=1&screen=words&data=full", W, H],
  "short-words-done": ["shot=1&screen=words&data=full&wordsDone=1&wordsBoard=today", W, H],
  "short-words-colourblind": ["shot=1&screen=words&data=full&wordsDone=1&wordsCB=1", W, H],
  "short-words-flight": ["shot=flight", 840, 180],
  "short-words-free": ["shot=1&screen=words&data=full&wordsView=free&wordsBoard=all", W, H],
  raids: ["shot=1&screen=raids&data=full", W, H],
  "raids-signed": ["shot=1&screen=raids&data=full&officer=1", W, H],
  "raids-invite": ["shot=1&screen=raids&data=full&officer=1&invite=1", W, H],
  "raids-groups": ["shot=1&screen=raids&data=full&officer=1&raidsView=groups", W, H],
  "raids-assign": ["shot=1&screen=raids&data=full&officer=1&raidsView=assign", W, H],
  "raids-calendar": ["shot=1&screen=raids&data=full&raidsView=calendar", W, H],
  "roster-planner": ["shot=1&screen=roster&data=full&officer=1&rosterView=planner&planRole=T&planMenu=1", W, H],
  "roster-planner-all": ["shot=1&screen=roster&data=full&officer=1&rosterView=planner&planRole=A", W, H],
  "roster-planner-away": ["shot=1&screen=roster&data=full&officer=1&rosterView=planner&planRole=T&planAway=1", W, H],
  "roster-planner-note": ["shot=1&screen=roster&data=full&officer=1&rosterView=planner&planRole=H&noteOpen=1", W, H],
  "roster-planner-character": ["shot=1&screen=character&data=full&officer=1&offCard=1", W, H],
  "raids-calendar-day": ["shot=1&screen=raids&data=full&officer=1&raidsView=calendar&dayBox=1", W, H],
  "raids-calendar-move": ["shot=1&screen=raids&data=full&officer=1&raidsView=calendar&dayBox=1&moving=1", W, H],
  "raids-calendar-dungeon": ["shot=1&screen=raids&data=full&raidsView=calendar&dayBox=1", W, H],
  "raids-multi": ["shot=1&screen=raids&data=full&officer=1&multi=1", W, H],
  "raids-groups-multi": ["shot=1&screen=raids&data=full&officer=1&raidsView=groups&multi=1", W, H],
  "raids-groups-runs": ["shot=1&screen=raids&data=full&officer=1&raidsView=groups&runs=1", W, H],
  "raids-groups-member": ["shot=1&screen=raids&data=full&raidsView=groups&runs=1", W, H],
  "raids-attendance": ["shot=1&screen=raids&data=full&officer=1&raidsView=attendance", W, H],
  "raids-players": ["shot=1&screen=raids&data=full&officer=1&raidsView=attendance&attView=players", W, H],
  "raids-totals": ["shot=1&screen=raids&data=full&officer=1&raidsView=attendance&attView=totals", W, H],
  loot: ["shot=1&screen=loot&data=full", W, H],
  "loot-points": ["shot=1&screen=loot&data=full&lootView=points", W, H],
  "loot-points-officer": ["shot=1&screen=loot&data=full&officer=1&lootView=points&lootMode=all", W, H],
  "loot-history": ["shot=1&screen=loot&data=full&officer=1&lootView=history", W, H],
  "loot-night": ["shot=1&screen=loot&data=full&officer=1&lootView=night", W, H],
  "loot-window": ["shot=lootwin&data=full", LWW, LWH],
  "loot-rules": ["shot=1&screen=loot&data=full&officer=1&lootView=rules", W, H],
  "loot-reminder": ["shot=reminder", 1060, 180],
  "signup-reminder": ["shot=signup", 1000, 130],
  "rank-notice": ["shot=rank", 800, 170],
  "loot-tooltip": ["shot=loottip", 800, 250],
  "loot-night-end": ["shot=1&screen=loot&data=full&officer=1&lootView=night&lootMode=end", W, H],
  "loot-night-handout": ["shot=1&screen=loot&data=full&officer=1&lootView=night&lootMode=give", W, H],
  "loot-rollbar": ["shot=rollbar", 1160, 220],
  "loot-trade-timers": ["shot=trade", 1040, 220],
  "before-after": ["shot=compare&screen=overview&data=full", 880 + W + 72, H + 84],
  "before-after-professions": ["shot=compare&screen=professions&data=full", 880 + W + 72, H + 84],
  palette: ["shot=palette", 1200, 484],
};

// node docs/mockups/render.js loot  -> only the pictures whose name starts with "loot"
const ONLY = process.argv[2];
const CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";

// Pages of their own (not the preview window): name -> [file?query, width, height]
const PAGES = {
  "discord-bot": ["docs/mockups/discord-bot.html?shot=flow", 1200, 680],
  "discord-bot-post": ["docs/mockups/discord-bot.html?shot=post", 760, 830],
  "discord-bot-officers": ["docs/mockups/discord-bot.html?shot=officers", 1200, 560],
};

async function withPlaywright(chromium) {
  const browser = await chromium.launch();
  for (const [name, [file, w, h]] of Object.entries(PAGES)) {
    if (ONLY && !name.startsWith(ONLY)) continue;
    const [p, q] = file.split("?");
    const page = await browser.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: 2 });
    await page.goto("file://" + path.join(ROOT, p) + (q ? "?" + q : ""));
    await page.evaluate(() => document.fonts.ready);
    await page.screenshot({ path: path.join(OUT, name + ".png") });
    console.log("wrote", name + ".png");
  }
  for (const [name, [q, w, h]] of Object.entries(SHOTS)) {
    if (ONLY && !name.startsWith(ONLY)) continue;
    const page = await browser.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: 2 });
    await page.goto(PAGE + "?" + q);
    await page.evaluate(() => document.fonts.ready);
    await page.screenshot({ path: path.join(OUT, name + ".png") });
    console.log("wrote", name + ".png");
  }
  await browser.close();
}

function withChrome() {
  for (const [name, [q, w, h]] of Object.entries(SHOTS)) {
    const png = path.join(OUT, name + ".png");
    execFileSync(CHROME, ["--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=2",
      `--window-size=${w},${h}`, "--virtual-time-budget=1500", `--screenshot=${png}`, PAGE + "?" + q], { stdio: "ignore" });
    console.log("wrote", name + ".png");
  }
}

fs.mkdirSync(OUT, { recursive: true });
let chromium = null;
try { ({ chromium } = require("playwright")); } catch (e) { /* not installed */ }
if (chromium) withPlaywright(chromium);
else if (fs.existsSync(CHROME)) withChrome();
else { console.error("Needs Playwright or Google Chrome."); process.exit(1); }
