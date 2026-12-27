# Short Royalty on CurseForge

**Uploads are automatic.** Project **1788068** is in `ShortRoyalty.toc`
(`## X-Curse-Project-ID`) and the `CF_API_KEY` secret is set on GitHub.
Every release Claude puts on `main` (a dated top heading in CHANGELOG.md) is
tagged, built, published on GitHub and uploaded to CurseForge by itself. The
upload API only carries files: the name, summary, description, pictures and
categories are edited by hand on the website, once, with the text below.

**Listing rewritten 3 Dec 2026** (owner: "The curseforge listing needs a
whole new description, images, features etc etc. rewrite it."). The old
text described v0.3 (Professions only).

---

## Your steps (about 15 minutes, on a computer)

Go to authors.curseforge.com → **Projects** → the project.

1. **Settings / Edit project**
   - **Name:** `Short Royalty` (if it still says Short Kings).
   - **Summary:** copy it from [Summary](#summary).
   - **Description:** switch the editor to **Markdown** if it offers it,
     delete the old text and paste the box under [Description](#description).
     The pictures in it load from GitHub by themselves (the v0.18 look),
     so there's nothing to upload for them.
   - **Categories:** **Guild** as the main one; add **Professions**,
     **Raid** or **Boss Encounters** (whichever the list has), **Tooltip**
     and **Minigames** if they're offered.
   - **Logo:** keep the crest (`preview/img/crest-large.png`, 512 × 512, if
     it's missing).
   - Save.
2. **Images** (the gallery): upload the pictures in [Gallery](#gallery) in
   that order, each with its title and line. Download them from GitHub:
   open the link, then **Download raw file**. Delete the old screenshots.
   All of them show the new v0.18 look.
3. **Files:** archive `ShortKings-v0.3.0` and anything older than v0.3.3 if
   they're still there (they can't sync with current versions).

---

## Summary

```text
Your guild's gear, crafters, raid sign-ups and soft reserves, shared in game. Built for WoW Forever.
```

## Description

```markdown
![Short Royalty](https://raw.githubusercontent.com/EllisKOsborn/forever-shortroyalty/c6f9c9290a76d283eb6bfeea5aa3abb9c4c0ffbc/docs/images/banner.png)

**Short Royalty** is a guild addon for **WoW Forever**. Everyone in your guild who runs it can look up each other's gear, talents, professions and recipes, sign up for raids, reserve loot and play a daily word game, all inside the game. It was made for the guild Short Royalty and works for any guild.

Everything travels over your guild's own addon channel. There's no website to log in to, no server and no uploads, and the addon never goes online.

![Overview](https://raw.githubusercontent.com/EllisKOsborn/forever-shortroyalty/c6f9c9290a76d283eb6bfeea5aa3abb9c4c0ffbc/docs/images/overview.png)

## For everyone

**Overview.** Members, who's online, how many have the addon, days until raids, what needs a look (old versions, missing data) and recent milestones such as level 60, a profession at 300 or a new attunement.

**Roster.** The whole guild in one list you can sort and search, with alts folded under their main, and a view of who is attuned to Onyxia's Lair (including who has the Drakefire Amulet in their bags).

**Character.** Anyone's gear with real item tooltips, talents, professions, cooldowns, attunements and reputations, as they last shared them.

**Find a crafter.** Type an item or a recipe and see who in the guild can make it, online players first, with the reagents and how many you already carry. Whisper them from the list. Item tooltips show the guild's crafters, who wears the item and who reserved it.

**Professions.** Every profession in the guild with its crafters and their recipes, every recipe in the game (searchable), shared cooldowns such as transmutes and Mooncloth, specialisations, skill-up colours from Forever's own data, and where to learn a recipe.

![Raids](https://raw.githubusercontent.com/EllisKOsborn/forever-shortroyalty/c6f9c9290a76d283eb6bfeea5aa3abb9c4c0ffbc/docs/images/raids.png)

**Raids.** Officers make raids on a calendar: one or several instances a night, weekly series, or "to be decided" until later. You sign up with your role or say you can't come, mark the days you're away, and see who is In or on the Bench, your group and your boss jobs. Anyone can make a UBRS group. Raids can be copied out for Discord, and sign-ups pasted back in.

**Loot (soft reserves with bonus points).** Reserve items for a raid night. Every night you don't get one, it gains bonus points that are added to your roll next time, with no cap. A small roll window opens when the loot officer starts a roll: **MS**, **OS** or **Pass**. Everyone can see the reserves, the points and a history of every change.

**Short Words.** A five-letter word game: one word a day for the whole guild, or as many as you like, with Today and All time leaderboards and a guild streak. Today's word is offered on flight paths. It's an original game in a well-known style, not affiliated with Wordle or The New York Times.

![Loot night](https://raw.githubusercontent.com/EllisKOsborn/forever-shortroyalty/c6f9c9290a76d283eb6bfeea5aa3abb9c4c0ffbc/docs/images/loot-night.png)

## For officers

Officer tools appear for the Guild Master and for ranks named Officer, Raid Leader or Loot Master, after typing `/sr officer`.

- **Roster planner:** Raider, Backup or Social; Main or Off per role; level, item level, attunement, enchants, away dates and a note from every officer, in one table. A **Raider check** flags who has attended 80% of raids over two months.
- **Groups:** drag players into groups of five, **Auto-fill** by role and attendance, then **Invite & arrange** the raid group in game.
- **Boss assignments:** tanks, healers, interrupts, kiting and more per boss.
- **Attendance:** recorded at the raid's start time (on time, late, no-show, bench, changed sign-ups) and shared between officers, with totals.
- **Loot night:** Alt-click a drop, start a timed roll with a raid warning, see MS and OS rolls ranked with each player's points, post the rolls that count to raid chat, a line each ("SR Roll - 130 (90+40) for [Item] by Bob"), award, then hand the item out by master loot or trade. Pick a disenchanter, and set loot rules so lower-quality items go out by themselves. Bonus points are given at the end of the night.

![Roster planner](https://raw.githubusercontent.com/EllisKOsborn/forever-shortroyalty/c6f9c9290a76d283eb6bfeea5aa3abb9c4c0ffbc/docs/images/roster-planner-all.png)

## Privacy

Notes, officer notes, gold, bags and chat are never shared. Settings lets you stop sharing your gear and talents, your recipes or your Short Words results, or turn sharing off completely. The officers' roster planner and attendance only ever go to other officers.

## Light on the game

Messages are small and rate-limited. Sharing pauses in combat, in instances and during chat lockdown (the roll window is the one small exception, from the loot officer to the raid). Everything received is checked before it's stored.

## Good to know

- **Everyone should run the same version.** Different versions may not see each other's raids or data. When the addon says a newer version is out, update.
- Changes reach guildmates in about a minute while they're online. Offline members show what they last shared. Recipes update when the profession window is opened.
- Alts link themselves once each one has logged in with the addon.
- Your choice of accent colour (gold, pink or your class colour), font and window size are in Settings.

## Commands

`/sr` (or `/shortroyalty`, `/sk`) opens the window. `/sr raids`, `/sr loot` and `/sr words` open those pages. `/sr who <item>` lists who wears an item. `/sr debug` gives a report to send if something looks wrong.

## Upgrading from Short Kings?

The addon was renamed. After updating, delete the old `ShortKings` folder from your AddOns folder if it's still there.

Source code, the full feature list and the changelog: https://github.com/EllisKOsborn/forever-shortroyalty (MIT licence)
```

## Gallery

Upload in this order. Each link opens the picture on GitHub, pinned to the
commit with the v0.18 look (so it never changes, even after the branch
goes).

| # | File | Title | Line |
|---|---|---|---|
| 1 | [overview.png](https://github.com/EllisKOsborn/forever-shortroyalty/blob/c6f9c9290a76d283eb6bfeea5aa3abb9c4c0ffbc/docs/images/overview.png) | Overview | The guild at a glance: who's online, who has the addon, what needs a look |
| 2 | [raids.png](https://github.com/EllisKOsborn/forever-shortroyalty/blob/c6f9c9290a76d283eb6bfeea5aa3abb9c4c0ffbc/docs/images/raids.png) | Raids | Sign up with your role and see who's In or on the Bench |
| 3 | [raids-calendar.png](https://github.com/EllisKOsborn/forever-shortroyalty/blob/c6f9c9290a76d283eb6bfeea5aa3abb9c4c0ffbc/docs/images/raids-calendar.png) | Raid calendar | Every raid on its day; mark the days you're away |
| 4 | [loot.png](https://github.com/EllisKOsborn/forever-shortroyalty/blob/c6f9c9290a76d283eb6bfeea5aa3abb9c4c0ffbc/docs/images/loot.png) | Soft reserves | Reserve items; every night without them adds bonus points |
| 5 | [loot-night.png](https://github.com/EllisKOsborn/forever-shortroyalty/blob/c6f9c9290a76d283eb6bfeea5aa3abb9c4c0ffbc/docs/images/loot-night.png) | Loot night | Rolls ranked with points: roll + bonus = total |
| 6 | [loot-rollbar.png](https://github.com/EllisKOsborn/forever-shortroyalty/blob/c6f9c9290a76d283eb6bfeea5aa3abb9c4c0ffbc/docs/images/loot-rollbar.png) | Roll window | MS, OS or Pass when the loot officer starts a roll |
| 7 | [roster-planner-all.png](https://github.com/EllisKOsborn/forever-shortroyalty/blob/c6f9c9290a76d283eb6bfeea5aa3abb9c4c0ffbc/docs/images/roster-planner-all.png) | Roster planner | Officers: Raider or Backup, roles, gear, attunement and notes in one table |
| 8 | [raids-groups.png](https://github.com/EllisKOsborn/forever-shortroyalty/blob/c6f9c9290a76d283eb6bfeea5aa3abb9c4c0ffbc/docs/images/raids-groups.png) | Raid groups | Drag players into groups, Auto-fill, then invite and arrange in game |
| 9 | [crafters.png](https://github.com/EllisKOsborn/forever-shortroyalty/blob/c6f9c9290a76d283eb6bfeea5aa3abb9c4c0ffbc/docs/images/crafters.png) | Find a crafter | Who can make it, online first, with the reagents you carry |
| 10 | [professions.png](https://github.com/EllisKOsborn/forever-shortroyalty/blob/c6f9c9290a76d283eb6bfeea5aa3abb9c4c0ffbc/docs/images/professions.png) | Professions | Every profession in the guild, with crafters, recipes and cooldowns |
| 11 | [character.png](https://github.com/EllisKOsborn/forever-shortroyalty/blob/c6f9c9290a76d283eb6bfeea5aa3abb9c4c0ffbc/docs/images/character.png) | Character | Anyone's gear, talents, professions and attunements |
| 12 | [short-words-done.png](https://github.com/EllisKOsborn/forever-shortroyalty/blob/c6f9c9290a76d283eb6bfeea5aa3abb9c4c0ffbc/docs/images/short-words-done.png) | Short Words | A daily five-letter word for the whole guild, with leaderboards |
| 13 | [tooltips.png](https://github.com/EllisKOsborn/forever-shortroyalty/blob/c6f9c9290a76d283eb6bfeea5aa3abb9c4c0ffbc/docs/images/tooltips.png) | Item tooltips | Who in the guild can make it and who wears it |
| 14 | [settings.png](https://github.com/EllisKOsborn/forever-shortroyalty/blob/c6f9c9290a76d283eb6bfeea5aa3abb9c4c0ffbc/docs/images/settings.png) | Settings | Choose what you share, your accent colour, font and window size |

---

## Reference: how it was set up (6–7 Nov)
1. Project created at authors.curseforge.com (World of Warcraft → Addons,
   category Guild, MIT licence, source on GitHub).
2. API token (authors.curseforge.com → avatar → **API tokens**) saved as the
   GitHub secret **`CF_API_KEY`** (repo → Settings → Secrets and variables →
   Actions). Never paste it in chat or in a file.
3. Project ID **1788068** added to `ShortRoyalty.toc`.
4. `.github/workflows/release.yml` (BigWigs packager) builds the zip on each
   release and uploads it to GitHub and CurseForge as a **WoW Forever
   1.60.1** file. Plain tags (`v0.3.3`) go up as **Release**; a tag with
   "beta" in it (`v0.3.3-beta`) goes up as **Beta**.

## Things to know
- **Anyone can install it.** Data is kept per guild and only shared over
  that guild's addon channel. The crest and the "Short Royalty" name stay
  ours. The Discord bot is ours too; other guilds would need their own
  (`docs/DISCORD-BOT.md`), so the description doesn't advertise it.
- **Licences are fine for publishing:** our code is MIT, the bundled
  libraries are BSD/MIT/zlib (licence files included), the fonts are SIL
  OFL (licence files in `Media/Fonts/`), and the crest is drawn by
  `tools/textures.js`.
- **The description's pictures** load from
  `raw.githubusercontent.com/…/<commit>/docs/images/`, pinned to the commit
  with the v0.18 look (`c6f9c92`, redesign step 2), so they never change by themselves. When
  a later redesign changes the pictures, swap the commit in the links.
- **WoWInterface** isn't possible yet (the packager has no Forever category
  there). **Wago** is possible later with a `WAGO_API_TOKEN` and
  `## X-Wago-ID`, the same way.
