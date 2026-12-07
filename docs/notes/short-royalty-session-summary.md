---
title: Short Royalty addon: session summary (v0.17.0 to v0.18.5)
date: 2026-12-07
tags:
  - wow-forever
  - short-royalty
  - addon
  - project-log
aliases:
  - Short Royalty session log
---

# Short Royalty addon: session summary

> [!info] What this covers
> One long working session on the **Short Royalty** World of Warcraft: Forever addon, from **v0.17.0 (3 Dec)** to **v0.18.5 (7 Dec 2026)**. Every version below is released: on GitHub, CurseForge and `main`.
> Repo: `EllisKOsborn/forever-shortroyalty`.

> [!warning] Nothing here is confirmed in game yet
> Each version passed the automated tests (a fake copy of the WoW API), but **only playing it confirms it works**. What to check is in `TESTING.md` (numbers given per version below).

## At a glance

| Version | Date | What it did |
|---|---|---|
| v0.17.0 | 3 Dec | Roll-outs the officers' way (roll + bonus = total), raiders' roll window, hand out loot |
| v0.18.0 | 3 Dec | Complete new look: plum glass, gold accent, new fonts |
| v0.18.1 | 5 Dec | Officers see raiders who haven't answered; sign-up reminder |
| v0.18.2 | 7 Dec | No reserve reminders for raids with no loot list yet |
| v0.18.3 | 7 Dec | Soft reserves for UBRS, reserves inside instances, self-updating loot lists |
| v0.18.4 | 7 Dec | Search when reserving; every loot item checked by name |
| v0.18.5 | 7 Dec | Reminder's Reserve button fixed; pop-ups never cut text off |

---

## v0.17.0: Roll-outs, roll window, hand-out (3 Dec)

**Ask:** the officers' "How I use Gargul" doc. Raid chat should read like "Name rolls 100 + 20 = 120".

**Decisions (owner, 3 Dec)**
- Bonus points count on **MS rolls only**. Winning on OS resets points too.
- Only the first roll counts; a second shows as `[2]`.
- Chat shows all rolls best first, top 10 plus "and N more".

**Built**
- **Rolls:** `/roll` = main spec, `/roll 99` = off spec. Order is MS+reserve, MS, OS+reserve, OS.
- **Loot night:** a Start/Stop countdown, a **Post results** button, and a **Copy loot** history.
- **Roll window:** raiders get a small bar with MS / OS / Pass and a countdown. It's sent over the raid channel, the only message allowed inside instances.
- **Hand out:** master loot or trade helper, a disenchanter, and loot rules for cheap items.

**Unverified:** whether Forever allows master loot at all, and whether chat sending works from a button.

## v0.18.0: The redesign (3 Dec)

**Ask:** a "complete redesign from scratch". Four mock-up rounds before building.

**Look**
- One glass sheet in plum, taken from the crest's pink, with the sidebar kept on the left.
- **Gold** accent by default; red for alerts.
- Fonts: **Michroma** for titles, **Hanken Grotesk** for text.

**Pages:** big figures in each page header (roster, raids, loot, professions); cleaner roster cells.

## v0.18.1: Who hasn't signed up (5 Dec)

**Ask (officers):**
- "which people with Trial Raider rank haven't signed yet?"
- Nudge Raiders and Trial Raiders who haven't signed about 10 days ahead.

**Built**
- Raids page (officers only): **No answer** rows for raiders, Trial Raiders first.
- **Sign-up reminder box:** Sign up / Tentative / Can't come. It shows **once per login**, about 90 s after logging in, never in combat or inside an instance.

## v0.18.2: Raids with no known loot (7 Dec)

**Question:** Thursday's raids open with no known drops. "How do we do this without knowing the items?"

**Answer**
- **Week 1:** plain MS/OS rolls. The roll window works without reserves.
- Every looted drop joins the list automatically.
- **Reserves start from week 2.**

**Built:** no reserve reminders until a raid has a loot list.

**Also:** a **Raid-night guide** written for the officers (Claude Docs).

## v0.18.3: UBRS reserves and automatic loot lists (7 Dec)

**Asks**
- "Is this SR functionality set up for UBRS? We're testing it tonight."
- "Reserve should work inside the dungeon too."
- "I don't want to be pasting lines in every time they add new items… find a way of automating this."

**Built**
- **Dungeon groups (UBRS)** now get soft reserves and Loot night, in a party too.
- **Reserves inside instances:** your reserve goes straight to the raid or party.
- **Paste a list:** officers can paste item addresses as a fallback.
- **Automatic loot lists:**
  - A GitHub job checks the wiki every 2 hours.
  - When a list changes, it **releases a new version by itself**.
  - Officers' addons then share new items with everyone.
  - Sources are the wiki, Forever's own game data and actual drops. **Never Wowhead** (its terms forbid it).

## v0.18.4: Search and correct item lists (7 Dec)

**Asks**
- "A way to search for items specifically when reserving."
- "I'm not seeing Leggings of Torment."
- "Make sure this doesn't happen for any other item… push to main only when future-proofed."

**Built**
- **Search box** on Loot → Reserves: by name, slot or type ("neck", "dagger"), or item ID.
- **Cause of the missing items:** the wiki linked three different items to the same ID, so two were dropped as duplicates.
- **Future-proofing:**
  - An item ID is only used when the item's **name confirms it** (Forever's data or the wiki's own tooltip).
  - Anything doubtful **opens a GitHub issue** ("Loot lists: items to check") instead of silently going wrong.
  - A list is never replaced by an empty one.
- **Results:**
  - UBRS: 83 items, including Leggings of Torment, Handguards of Savagery and Shroud of Domination.
  - Onyxia: 21 items, now including Scale of Onyxia.

## v0.18.5: Reserve button and cut-off text (7 Dec)

**Asks**
- "The reserve button does nothing when clicked."
- "The text is all cramped and cut off. Fix that; it should never happen on any window or pop-up."

**Causes**
- The button switched the addon window's page but never **opened** the window.
- Pop-ups were a fixed width, so a long raid name was cut short.

**Built**
- **Reserve** opens Loot → Reserves on that raid, even in combat. Alt-clicking an item for Loot night had the same bug and is fixed too.
- **Pop-ups fit their words:** the reserve reminder, sign-up reminder, flight box and roll window. They widen to fit, and past 900 px the text wraps and the box grows taller.
- **Buttons** re-measure their label when it changes.
- **`/sr debug`** now lists any text the game had to cut short, so stragglers can be found.
- The tests now measure text width, so a cut-off pop-up fails the tests.

---

## Things to test in game

- [ ] `TESTING.md` 108–118: roll-outs, roll window, hand-out (especially master loot)
- [ ] `TESTING.md` 119–127: the new look (glass, fonts, cut corner on buttons)
- [ ] `TESTING.md` 128–129: sign-up reminder, No answer rows
- [ ] `TESTING.md` 130–136: UBRS reserves, reserving inside the dungeon, Paste a list
- [ ] `TESTING.md` 137–139: item search; "torment" finds Leggings of Torment; the Loot lists job runs green
- [ ] `TESTING.md` 140–142: Reserve button with the window closed; full titles in pop-ups; `/sr debug` "Cut-off text"

## Ground rules that came up

- Release only when told "push to main". Every push to `main` with a dated changelog heading releases automatically.
- The loot-list bot may release patch versions itself, so check the latest version number before releasing.
- **No personal names or details** in docs or guides.
- Loot data never comes from Wowhead.
- Nothing counts as working in game until it's been played.

## Links

- Raid-night guide: https://claude.ai/artifact/6jL9wACyGgofGU6YaVtxTy
- Officer guide: https://claude.ai/artifact/GaQGQPCgpAQZrz6HTXBnSs
- Full history for Claude: `CLAUDE.md` in the repo
