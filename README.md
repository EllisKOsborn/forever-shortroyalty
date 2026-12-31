<p align="center">
  <img src="docs/images/banner.png" alt="Short Royalty: Height is not a stat." width="100%">
</p>

<p align="center">
  <a href="https://github.com/EllisKOsborn/forever-shortroyalty/actions/workflows/ci.yml"><img alt="Tests" src="https://github.com/EllisKOsborn/forever-shortroyalty/actions/workflows/ci.yml/badge.svg?branch=main"></a>
  <img alt="WoW Forever 1.60.1" src="https://img.shields.io/badge/WoW%20Forever-1.60.1%20%C2%B7%2016001-FFC000?labelColor=000000">
  <img alt="Version" src="https://img.shields.io/badge/version-0.19.17%20alpha-EBBD51?labelColor=000000">
  <img alt="Licence MIT" src="https://img.shields.io/badge/licence-MIT-FF6A1A?labelColor=000000">
</p>

<p align="center">
  <b>The guild addon for the Short Royalty of World of Warcraft: Forever.</b><br>
  Everyone's gear, talents, professions, recipes and raid readiness in one window.<br>
  No website, no server, no uploads: it all travels over the guild's addon channel.
</p>

<p align="center">
  <a href="#install">Install</a> ·
  <a href="#whats-inside">What's inside</a> ·
  <a href="#commands">Commands</a> ·
  <a href="#faq">FAQ</a> ·
  <a href="#roadmap">Roadmap</a> ·
  <a href="#the-look">The look</a>
</p>

> [!NOTE]
> **Used by the guild in game since launch (4 Nov 2026).** Each version is
> built against Blizzard's own Forever 1.60.1 interface code and tested
> against a simulated WoW client before it's released; what still needs
> checking in game is in [TESTING.md](TESTING.md). The pictures here are
> drawn by the [browser preview](preview/index.html) from the addon's real
> colours, fonts and layout. Item icons are placeholders; in game you see
> the real ones.

---

<a id="whats-inside"></a>

## 🧨 What's inside

| | What you get |
|---|---|
| 🏰 **Overview** | The guild at a glance: four numbers, what needs a look, raid readiness and recent milestones |
| 👥 **Roster** | The whole guild in one sortable, searchable list, with alts folded under mains and a raid-attunement view; for officers the **raid roster planner**: Raider, Backup or Social, Main or Off per role, level, gear, attunement and notes from every officer in one table |
| 🛡️ **Character** | Anyone's gear, talents, professions, cooldowns, attunements and reputations |
| 📅 **Raids** | Guild raids made in the addon by officers and raid leaders, from the **Calendar** (one or several instances a night, or "to be decided" until later), and **groups** anyone can make (UBRS, an alt run in any raid, or **Other**: a dungeon world tour, a quest run, with its own name); sign up with your role and see who's coming, with readiness and who's **In** or on the **Bench**; **Groups** of five (drag and drop, **Auto-fill**, **Invite & arrange**), **boss assignments**, **away days** on a calendar; **Copy for Discord** and **Import sign-ups from Discord**, and our own **Discord bot** with sign-up buttons; for officers (`/sr officer`) automatic **attendance**: signed up and online at the start (on time, late, no-show, tentative, can't come, bench), who was actually **in the raid group** (pugs counted) and **changed sign-ups**, with totals, shared between all officers |
| 🎲 **Loot** (Reserve+) | Soft reserves with **bonus points**: reserve items for a raid night, and every night you don't get one it gains points (no cap) that are added to your roll next time; your points, everyone's, and a history of every change; for officers a **Loot night** screen (Alt-click an item, Start with a roll timer and raid warning, MS / OS rolls ranked, the rolls that count in raid chat, a line each with the item linked, "SR Roll - 130 (90+40) for [Item] by Bob", award, raid check, end-of-night bonus, hand out by master loot or trade, disenchanter, loot rules); raiders get a **roll window** (MS / OS / Pass) and **Rules** (reserves per raid, bonus, loot lists) |
| ⚒️ **Find a crafter** | Search an item or recipe and see who in the guild can make it, online first, with its reagents and your bag counts |
| 🧪 **Professions** | Three page tabs: **Guild** (every profession in the guild, then each profession's crafters and recipes), **Recipes** (**every recipe in the game**, by name, group or material) and **Cooldowns**; specialisations, favourites, skill-up colours from Forever's own data, and where to learn each recipe |
| 🔤 **Short Words** | A five-letter word game: **Daily** (one word a day for the whole guild) and **Free for all** (keep going), each with **Today** and **All time** guild leaderboards; today's word offered on flight paths |
| ⚙️ **Settings** | Sharing and privacy switches, accent colour, font, window width and size, and reminders; tools and a live status read-out under **Advanced** |
| 🧨 **Everywhere** | A sidebar window in your pick of accent colour, `/sr`, a minimap button, short guild lines on item tooltips, chat reminders and a copyable debug report |

### 🏰 Overview
<p align="center"><img src="docs/images/overview.png" alt="Overview page" width="100%"></p>

The first page. The line under its title says your guild, members, players
(alts counted once) and who's online.

- **Four numbers** across the top: **members** (point at it for levels in bands and players), **online now** (and how many with Short Royalty), **have Short Royalty** out of everyone (point at it for **everyone not seen with it yet**, online first; click to see them in the Roster), and **days until raids** open on 9 Dec (in the accent colour). Characters in the guild's **Alt rank** (any rank named "Alt" or "Alts") are left out.
- **Needs a look**: only what's actually missing or out of date: members not seen with the addon yet, anyone on an old Short Royalty, members who have the addon but whose data hasn't reached you, profession windows not opened, profiles older than a week. Each row opens the Roster with those people on top; point at it for names or an explanation. "All good" when there's nothing to fix, and a line when a newer Short Royalty is out.
- **Raids**: the **next guild raid** first (when, how many signed up and your own answer; click to sign up), then Onyxia's Lair (40) with a bar of attuned / not yet / unknown, and how many have the quest done but the Drakefire Amulet out of their bags; Barrow Deeps and Hyjal Summit (no attunement) on one line with how many are ready. Rows and *Attunement list* open the Roster's raid view.
- **Getting started** (new players, in place of milestones): open your profession windows (it names which), check your Character tab, choose what you share, and how many guildmates have Short Royalty. Ticks itself off and goes away when done, or click **Hide**.

<p align="center"><img src="docs/images/getting-started.png" alt="Getting started" width="100%"></p>

- **Milestones**: level-ups (every 10 levels), profession 75/150/225/300, Onyxia attunement and new recipes. Hover for when, click to open the character.

The professions summary and the recipe numbers moved to the Professions
page (v0.6.0). Milestones are worked out by **your own addon** and kept on
your computer only (the last 50); nothing extra is sent. Turn them off in
Settings.

### 👥 Roster
<p align="center"><img src="docs/images/roster.png" alt="Roster tab" width="100%"></p>

- **Every guild member**, including people without the addon.
- **Six columns:** **Name** with a status dot, in class colour (*(you)* in the accent colour on your characters, **+2** when alts are folded in, an orange **!** when their addon is out of date or their data is over a week old), **Lvl**, **Spec** (main tree), **Professions**, **iLvl** and **Seen** (*online*, *on alt* or how long ago). Rank, talent points, addon version and how fresh their data is are in the name's tooltip (v0.6.0).
- **Status dots:** 🟢 online with Short Royalty · ⚪ online without it · ⚫ offline.
- **Sort** by clicking a column (an arrow marks the sorted one). Online members come first.
- **Search** by name, profession, spec, class, rank, a word from their note, or an alt's name. A search with no matches says so.
- **The ··· menu:** *Group alts under their main* (on by default: each player once) and *Copy the list as text* (exactly as shown, for Discord; notes are never included).
- **Counter**: characters, how many have data, and how many need an update.
- **Hover a row** for rank, online status, talent points, every profession, missing enchants, the public note (and officer note if you're an officer), their alts, their addon version and how old their data is. **Click** to open the character.

**Raid view.** Pick a raid from the menu (Barrow Deeps, Hyjal Summit or
Onyxia's Lair, Forever's first wave) to see who's attuned:

<p align="center"><img src="docs/images/attunement.png" alt="Roster with Onyxia's Lair picked: Attuned column and filters" width="100%"></p>

- Barrow Deeps and Hyjal Summit need no attunement, so they just say so.
- For Onyxia, an **Attuned** column: *yes* (quest done, or the amulet in their bags), *no*, or *unknown* (no data, or gear hidden). An orange **!** means the quest is done but the amulet isn't in their bags, and you need it there to enter.
- Filters **All / Attuned / Not attuned / Unknown**, a count such as "23 attuned · 9 not · 6 unknown", and **Max level only** (on by default).
- Every character gets its own row, alts included, with "alt of X" in the tooltip. Your choices are remembered.

**Officers view: the raid roster planner** (v0.13.0; from the officers' feedback). Officers and raid leaders with `/sr officer` get an **Officers** chip next to the ··· menu: the static raid roster as one table, one row per player (alts folded into their main), with level, gear and attunement filled in by the addon.

<p align="center"><img src="docs/images/roster-planner-all.png" alt="Roster planner: one row per player with status, Tank/Healer/DPS, level, item level, attunement, enchants, data age and notes" width="100%"></p>

- **Chips with counts**: All, **Tanks 2+3** (mains + backups), Healers, DPS, **Not sorted** (no status or roles yet: the people to get to know), plus Raider, Backup, **Social** (v0.14.0: neither, but sorted) and **Needs a look** (not 60, not attuned, missing enchants, no addon, or data a week old). "All" shows the whole guild in one line: players at 60, at 55-59, attuned to Onyxia, missing enchants, without the addon.
- **Columns**: name (+2 = alts), spec, **Status** (Raider, Backup or Social; not the guild rank), **Tank / Healer / DPS** (Main in semibold, Off quiet, a dash for no), **Away** in words ("9-15 Dec", "Every Tue"; red when it clashes with a raid on the calendar; click it for a **mini calendar** like Raids → Calendar, with raid days marked and the player's own away days outlined, and click days to mark them away), level, item level, Onyxia attunement, missing enchants, **Seen** (how old their data is; orange after a week), and **Note**. Click a column title to sort.
- **Click a status or role cell** for a small menu (Main / Off / No): no accidental changes. **Click a note cell** to read every officer's note (who wrote it and when) and write or remove your own. **Click a name** for their full Character page.
- A role chip shows its **mains**, then its **backups**, then **unsorted players whose spec fits** (an unsorted Prot warrior under Tanks); each group's line reads like a sentence ("2 main tanks  All at 60 and attuned.") and says who's **away this reset week** in red.
- **Sign-ups** (menu, optional): pick a raid and the Seen column shows who signed up for it.
- The Character page gets an **Officers** section (status, roles, away days, attendance, notes) and **Alt of** at the top right. The Main and Backup marks decide the invite order and Auto-fill on the Raids page (v0.19.0), so mark who can tank as a *Backup* tank.
- **Raider check** (v0.16.7; the officers' full rules since v0.19.0). Over the last two months, out of *all* counted raids since they joined the guild (see Attendance credit below; alts count for their main): a **Trial Raider** with **80% or more** should be promoted to **Raider**; a **Raider below 80%** should go back to **Member**. Nobody is judged before there are two months of records and at least 8 raids, or before they've been in the guild two months (v0.19.9), and a player with a character in an officer rank never is. Their Status cell reads **Ready** (gold) or **Low** (red), the line above the table counts both, and the Character page's Officers section shows "13 of 16 raids (81%)". Click the cell:
  - **Make Raider (status and guild rank)** sets Raider in the planner and asks the game to promote them one rank per press.
  - **Make Member** asks first, then takes Raider off in the planner and asks the game to demote them one rank per press. If Trial Raider sits in between, they stay listed until you press again.
  - It only works if your own rank may promote or demote; otherwise use the guild window. Nothing changes without an officer's press.
- **Rank changes box** (v0.19.0): everyone in an officer rank, with or without `/sr officer`, gets a small box with who to promote or demote, about 3 minutes after login or after leaving a raid group; never in combat, an instance or a raid group. Each change shows once; **Open list** goes to Attendance → Players.

<p align="center"><img src="docs/images/rank-notice.png" alt="Rank changes to look at: promote Quillon to Raider, demote Plopper to Member, with an Open list button" width="100%"></p>
- **Taller window** in the ··· menu for long lists.
- Shared only between officers and raid leaders, by whisper: changes reach the others online within a minute, and the rest when they log in. Members never receive any of it.

<p align="center"><img src="docs/images/roster-planner.png" alt="Roster planner, Tanks: mains, backups and unsorted tanks, with a role menu open" width="100%"></p>
<p align="center"><img src="docs/images/roster-planner-away.png" alt="Roster planner: the away calendar on an Away cell" width="100%"></p>
<p align="center"><img src="docs/images/roster-planner-note.png" alt="Roster planner: the notes box on a note cell" width="100%"></p>

### 🛡️ Character
<p align="center"><img src="docs/images/character.png" alt="Character tab" width="100%"></p>

- **Top:** *Back to roster*, *My character*, *Whisper* and *Ask for latest*.
- **Ask for latest** asks them (or their online alt) for their newest data. It works while they're online with Short Royalty, at most every 30 seconds; otherwise it's greyed out and says why.
- **Header:** name in class colour, level, race, class and rank, plus how old the data is and where it came from (*this account*, *from them*, *relayed by a guildmate*). Old data says *may be out of date*.
- **Paperdoll:** all 19 slots with item-quality borders. Hover for the **real item tooltip**, Shift-click to link it, Ctrl-click for the dressing room. The middle shows **average item level** in the accent colour, the main talent tree, and how many enchants are missing (an orange **!** marks each slot).
- **Character model** (the **Model** chip, on by default) in the middle of the paperdoll: drag to turn it, scroll to zoom. When they're your **target** or in your **group** it's their real look. Otherwise it's **their gear on your character**, switched to their race where the game allows (face, hair, gender and build stay yours: the game only lets addons show players who are actually there). Shows their item level underneath. Click **Model** again for the item level, talents and missing enchants instead.
- **Details** in two columns:
  - **Alts** and **notes**; **talents** per tree; **professions** with skill, recipe count or *not scanned yet*; **cooldowns** (transmutes, Mooncloth: time left or *ready*).
  - **Attunements** for the first raid wave (with the amulet warning) and **reputations**: raid and crafting factions first, then everything at Friendly or above.
- **Privacy:** hidden gear or recipes say *hidden by this player*.
- **No data yet?** The panel says so and explains why, instead of showing empty boxes.

### 📅 Raids
<p align="center"><img src="docs/images/raids.png" alt="Raids page: upcoming raids, sign-up buttons and the line-up" width="100%"></p>
<p align="center"><img src="docs/images/raids-signed.png" alt="Raid line-up with Rank and Signed columns" width="100%"></p>

Guild raids are made **in the addon** by officers and raid leaders (no
Blizzard calendar). Everyone with Short Royalty sees them within a minute;
people who were offline get them when they log in. `/sr raids` opens the page.

- **Upcoming raids** on the left (when, which raid, how many signed up out of its size; a dot shows your own answer; a night with several raids can read "Hyjal +1", with every name on the hover).
- **Sign up**, **Tentative** or **Can't come** with one click, and your **role** (Tank, Healer or DPS: remembered, and guessed from your talents until you pick; Feral counts as DPS, so bears pick Tank).
- **Who's coming:** name (green dot = online; a very long one is shortened to "Mazhoka P.", with the full name on the hover), answer, role (greyed when guessed), **rank** (Raider, Trial or Member) and **when they signed up** (v0.18.14; the day, and the time too in a Wide window), in invite order (below). Hover a name for their answer and role in full, the weekday and time they signed up, whether they're away that day, and their real guild rank. **Role counts** ("Tanks 3 · Healers 6 · DPS 13 · 22 / 40") and a **readiness** line: no tanks or healers yet, tentatives, more sign-ups than the raid holds, not attuned, amulet not in bags, item-level range, missing enchants, old data, and anyone signed up on two characters.
- **Invite order** (v0.19.0; for everyone since v0.19.4): the sign-ups are numbered in the order they should be invited, by the rules for the selected raid:
  1. **What the raid needs.** 10 players: a main tank, a DPS who can tank, 2 healers, 6 DPS, one of each class (Shaman included since v0.19.17) and a DPS Priest. 20 players: 2 tanks, 4 healers, 14 DPS, one of each class, a second Paladin, a DPS Druid and a DPS Priest. Onyxia: 4 tanks, 10 healers and a DPS Priest. **The DPS Priest spot** (every raid since v0.19.8, one per group) can't be used up by healer Priests; it's only skipped when filling it would cost the group a class, a tank or a healer. Main spec comes first: what officers marked *Main* in the roster planner, or else the role signed up as. **A DPS who can tank** is *DPS: Main, Tank: Off* in the planner. With several groups (Barrow Deeps, v0.19.5), the first 10 in the list make a whole group with one of each class, and the first 20 have two of each.
  2. **Guild rank**, for sign-ups at least 72 hours before the start: Officer, Raider, Trial Raider, Member.
  3. **Who signed up first.** Sign-ups in the last 72 hours go by time alone, after the early ones; Tentative comes last.

  A bright number has a spot, a faint one would wait, and a gold line shows where the raid is full. For officers (`/sr officer`), the line above says what's missing ("Missing: 1 healer, no Mage"); members don't see that (v0.19.9). Hover a name for why they're there. Sort by any column and press **Invite order** to go back. On a night with two raids, the buttons above the list (**Barrow**, **Hyjal**) choose whose rules it follows; hover the line for those rules. Members' games don't have the roster planner's main and backup marks, so they go by the role each player signed up as, and their numbers can differ from the officers'.

<p align="center"><img src="docs/images/raids-invite.png" alt="The invite order for two Barrow Deeps groups: numbered sign-ups with a gold line where the raid is full" width="100%"></p>

- **In or Bench** (v0.10.0): officers pick the raid from the sign-ups on the **Groups** page, and once they **lock** the groups (v0.19.15) **everyone sees it**: "You're in" or "You're on the bench" under the buttons and on the Overview, In or Bench on a name's hover, and the counts switch to the people In ("18/40 In", then its tanks, healers, DPS and Bench). Until then the Raids page says nothing about In or Bench, to officers either (v0.19.17); officers see and change it on Groups. Click a name to open their character. Groups made by members (UBRS, alt runs) have no lock and show it at once.
- **Discord, without any program** (v0.10.0): addons can't reach the internet, so it's copy and paste. The ··· menu has **Copy for Discord**: a ready announcement (raid, time shown in each reader's own time zone, who's signed up by role, In and Bench) to paste into a Discord channel. Officers also get **Import sign-ups from Discord**: paste the sign-up list from Discord (any bot's list, or names typed by hand) and the addon signs those players up, by role and tentative / can't come. Names must match characters in the guild (a full name, or a first name only one member has); lines it can't match are listed. A sign-up a player made themselves in game is never overwritten.
- The ··· menu also copies the line-up as plain text.
- **Our own Discord bot** (v0.12.0, `docs/DISCORD-BOT.md`): officers pick **Post with the Discord bot** in the raid's ··· menu and paste the code into `/raid-post` in Discord. The bot posts the raid with **sign-up buttons** (Tank, Healer, DPS, Tentative, Can't come; `/link` your character once) and updates the post as people sign up, or when an officer posts it again. **Copy for the addon** on the post gives the Discord sign-ups to paste into *Import sign-ups from Discord*. The bot runs free on Cloudflare; the addon itself still never goes online.

<p align="center"><img src="docs/images/discord-bot.png" alt="Short Royalty and Discord: post the raid from the addon, sign up with buttons in Discord, import the sign-ups back into the game" width="100%"></p>
<p align="center"><img src="docs/images/discord-bot-post.png" alt="The bot's raid post in Discord with sign-up buttons" width="62%"></p>
- **Calendar** (v0.10.2): a month view with each raid on its day, coloured by your answer (green signed up or in, pink bench). Click a raid to open it. **<** / **>** change month, **Today** comes back.
- **Click a day** (v0.14.0) for the day box: that day's raids and **I'm away this day** for everyone. Officers also make a raid there: start time, and the night's instances (Barrow, Hyjal, Onyxia, one or several; none = **to be decided**), any time ahead (v0.15.1). The **New raid** tab is gone.

<p align="center"><img src="docs/images/raids-calendar-day.png" alt="Raids calendar: the day box with I'm away this day and New raid (time and instances)" width="100%"></p>

- **Move a raid** (v0.18.37): the raid's ··· menu → **Move to another day or time** (or **Move this and the N later** for a weekly series) opens the Calendar on its day; click the new day, pick the time, **Move here**. Sign-ups, In / Bench, groups, assignments and reserves stay. Everyone sees "moved from …" on the raid, and anyone signed up gets one chat line saying it moved; if it lands on one of your away days, your game answers *Can't come* for you. Officers move any raid, a group's maker their own group, only before it starts.

<p align="center"><img src="docs/images/raids-calendar-move.png" alt="Moving a raid: the Calendar's day box with Move Onyxia here, the time, Move here and Don't move" width="100%"></p>

- **Weekly raids** (v0.16.0): the day box's **Repeat** menu makes the same raid every week, up to 12 at once; each can be changed or cancelled on its own, and the raid's ··· menu cancels the rest of the series.
- **Mandatory or voluntary** (v0.18.21): officers mark each raid **Mandatory** (the default) or **Voluntary: come if you want** in the day box, or later from the raid's ··· menu (one raid or the rest of its series). Only mandatory raids get the sign-up and reserve pop-ups, the *No answer* rows, attendance and the Raider check; voluntary ones say so on their page, read "vol" in the Raids list and show dimmer on the calendar until you answer. Dungeon and members' groups are always voluntary.
- **Soft reserves off** (v0.18.23): officers turn soft reserves off for a raid (or the rest of its series) from its ··· menu, for example for the first weeks of a new raid. Nobody can reserve, there's no reserve pop-up, loot is rolled MS / OS and the night gives no bonus points; the raid reads "SR off". Turning them back on brings back any reserves made before.
- **Who hasn't answered** (v0.18.1, officers): at the end of a raid's list, everyone with a **Raider** or **Trial Raider** rank (any rank with the word "raider", on any of their characters) who hasn't answered it yet and isn't away that day, Trial ranks first, marked *No answer*; the line under the figures counts them ("4 raiders not answered"). Not for dungeon groups.
- **Sign-up reminder** (v0.18.1, officers asked): players with a Raider or Trial Raider rank who haven't answered a **mandatory** raid (v0.18.21) in the next **10 days** get a box in their own game with **Sign up**, **Tentative** and **Can't come**: one press answers, then the next raid shows. **View raid** (v0.19.16) opens the Raids page on that raid instead. It appears once per login, about 90 seconds after it (or as soon as they're out of combat or an instance); never in combat or inside an instance, no sound, nothing sent to chat. An answer on any of their characters, or an away day, counts. Needs this version on their side.

<p align="center"><img src="docs/images/signup-reminder.png" alt="Sign-up reminder: Sign up: Onyxia, Thu 10 Dec 20:00, with View raid, Sign up, Tentative and Can't come" width="100%"></p>

- **Dungeon groups** (v0.16.8): anyone can make an **Upper Blackrock Spire** group (10 players) from the Calendar: click a day, pick the time, **Create group**. It works like a raid (sign-ups, In/Bench, two groups of five, Auto-fill, Invite & arrange, assignments), and its maker runs it as an officer would; officers can change or cancel any of them. Each member can have 3 coming up at once. Dungeon groups don't count for attendance or the Raider check; since v0.18.3 they have soft reserves and Loot night like a raid (UBRS has its own reserves per player on Loot → Rules). Officers see a **UBRS** chip beside Repeat in the day box and next to a raid's title; a night is raids or a dungeon group, never both. Members on older versions don't see dungeon groups until they update.
- **Members' groups** (v0.18.8): anyone can also pick a **raid instance** (an alt run) or **Other** (a dungeon world tour, a quest run…) in the day box, and give it a **name** ("Alt Ony", "Dungeon world tour"), shown instead of the instance. A member's group in a raid instance is a group, not a guild raid: no attendance, Raider check, sign-up reminders, soft reserves or Loot night; an Other group has none either. Members' UBRS groups keep their reserves. Officers' raids are unchanged. Older versions don't show members' raid-instance groups or Other groups.

<p align="center"><img src="docs/images/raids-calendar-dungeon.png" alt="The Calendar's day box for a member: New group, Onyxia picked, named Alt Ony, Create group" width="100%"></p>

- **Reserve loot** (v0.16.0): once you've signed up and the raid's instances are picked, a button on the raid shows your reserves and opens the Loot page on it.
- **Several instances a night, or to be decided** (v0.14.0): officers change a night's instances any time with the **Officers** chips under its title on the Raids page. A night with Hyjal and Onyxia shows "Hyjal + Onyxia (40)", has **groups per instance** on the Groups page (chips pick which), and one reserve list on the Loot page with both raids' loot. Since v0.18.29 each raid keeps its own number of reserves (1 for Barrow + 1 for Onyxia = 2, at most 1 from each).

<p align="center"><img src="docs/images/raids-multi.png" alt="A raid night with Hyjal and Onyxia; officers' instance chips under the title" width="100%"></p>

- **Remove from a raid** (v0.16.4): right-click a name in a raid's list → *Remove from this raid*; officers can remove anyone, everyone can remove their own characters (e.g. an alt signed up by mistake).
- **Away days** (v0.11.0): click the first day you're away on the Calendar, pick the last one under **Until** (e.g. 10-14 Dec; v0.16.0) and press **I'm away**; right-click marks a single day. It counts for all your characters and answers *Can't come* for you to every raid on those days, including raids made later (v0.16.4; signing up again afterwards sticks). Officers see "away" on the calendar, in the line-up, in the groups and in the planner's Away column (the next three months, as date ranges).
- **Groups** (v0.11.0): the raid as groups of five, with **Available** and **Bench** beside them, each player with their answer (**Signed up**, **Tentative**, **Can't come**; since v0.19.4). Since v0.19.15 members see who's in a group (and "You're in group 3") once an officer **locks** it, run by run: **Lock run 1** and **Lock run 2** for two Barrow Deeps groups, **Lock raid** for the rest. Until then they read "Not final yet"; the Bench shows once every run is locked. Officers can still move people in a locked run, and everyone sees it at once; Auto-fill and Reset order leave it alone. Groups made by members (UBRS, alt runs) have no lock. Officers drag a name into a group, onto the Bench or back to Available (or click, then click where it goes); a full group swaps the two players; right-click marks **late**, **leaving early** or **absent**. Since v0.18.35 players no longer in the guild drop off every raid's line-up, groups and counts, even if they signed up before they left; since v0.18.36 their raid entries are deleted, and every game re-checks the raids every 15 minutes and after combat or a loading screen, so a missed change catches up by itself. Since v0.19.14 a move shows for everyone else in about a second (every 2 seconds while an officer keeps moving people); it waits while you're in combat or inside an instance.
  - **Auto-fill** fills the empty spots in **invite order** (v0.19.0, see *Who's coming* above): what the raid needs first, then guild rank, then who signed up first. Healers, tanks and classes are spread over the groups, nobody marked away, and what's already placed stays. When the raid is full, the rest go on the Bench; while there's room they stay Available. The line above the groups says what's missing.
  - **Reset order** (v0.19.0) undoes everything moved by hand: it asks first, clears these groups and the Bench, and fills them in invite order again. Late / leaving early / absent marks stay, and so does the night's other instance.
  - **Invite & arrange** (while leading the group) invites everyone in the groups who's online (since v0.19.4 nobody else: not the Bench, not Available, not someone In without a group), makes it a raid, invites the rest and moves everyone into their group. Press it again after each step: the game only makes a raid on a button press.
  - **Runs** (v0.18.15): two teams for the same raid on one night (two Barrow Deeps tens, say). Officers press **+ Run** and pick *2 runs*: the page shows Run 1 and Run 2, each with its own groups; Auto-fill gives each run its tanks and healers; Invite & arrange sets up the run you lead (it asks once, or uses the run you're in). Up to 4 runs of a ten, 2 of Hyjal. Since v0.19.0 a new **Barrow Deeps** raid starts with 2 runs (its size shows as "2 x 10").

<p align="center"><img src="docs/images/raids-groups.png" alt="Groups: eight groups of five, Available and Bench" width="100%"></p>
<p align="center"><img src="docs/images/raids-groups-multi.png" alt="Groups on a Hyjal + Onyxia night: chips choose the instance" width="100%"></p>
<p align="center"><img src="docs/images/raids-groups-runs.png" alt="Groups for Barrow Deeps run by two teams: Run 1 is locked, Run 2 only officers see" width="100%"></p>
<p align="center"><img src="docs/images/raids-groups-member.png" alt="The same night for a member: Run 1 is shown, Run 2 is not final yet" width="100%"></p>

- **Assignments** (v0.11.0): officers add a boss (a name they type, or "Trash") and jobs from a list (Main tank, Off tank, Tank healer, Raid healer, Interrupt, Dispel, Decurse, Kite, Cooldowns, Soak, Marks, Pull), each with up to five players; **Copy last raid** brings the last raid's jobs over. Everyone sees them, and your own jobs show on the Raids page.

<p align="center"><img src="docs/images/raids-assign.png" alt="Assignments: bosses, jobs and who does them" width="100%"></p>

**Officer tools.** Officers, raid leaders, loot masters (v0.16.6), Guild
Bank (v0.19.0) and the Guild Master (any rank whose name has "Officer", "Raid
Leader", "Loot Master" or "Guild Bank" in it, and the rank "Addon Jesus") type
`/sr officer` to switch on the officer tools (per character; type it again to
switch them off): making raids on the Calendar, Attendance, and the Roster's
Officers view. For anyone else the command just prints the help. Every
player's game checks the rank of whoever made a raid, so nobody else can
make or cancel one.

- **Making a raid:** click a day on the Calendar (above). Move or cancel a raid from its ··· menu.

<p align="center"><img src="docs/images/raids-attendance.png" alt="Attendance for one raid: online at the start, in the raid group, on time, late, no-show, tentative, can't come, bench and changed sign-ups" width="100%"></p>

- **Attendance credit** (v0.19.0, the officers' rules) is all or nothing: you have it when you **signed up and were online at the start** of a mandatory raid, on the character you signed up with, invited or not. **Tentative** counts only if you were also in the raid group. Late, not signed up, or on another character: no credit. The sign-up that counts is the one you had at the start. Voluntary raids and groups give none.
- It's taken **automatically at each raid's start time** (v0.14.0): online at the start is **On time**, online within 15 minutes is **Late** (shown, no credit), signed up and not online by then is a **No-show**. Hover a name to see whether they got credit, and why not. Any officer's or raid leader's game that's online at the start does it (the more of them, the surer); a game that logs in later never overrules one that saw the start, and a raid nobody saw start says "start not seen". **Bench** is a note only; click a name to tick or untick it.
- **Players** (v0.19.0): one row per player, alts folded into their main: attendance over the **last two months** and **all time** ("14 of 17  82%", green from 80%), and their **Next step**: *Promote to Raider* or *Demote to Member* (the Raider check above). Percentages are out of **all** raids that count, signed up or not, **since they joined the guild** (v0.19.9). Hover a name for when they joined (if the guild log still showed it), their lates and no-shows. Click a name for their character, or to change their rank when there's a next step; click a header to sort.
- **Which raids count** (v0.19.9): mandatory raids on the guild's raid days, **Monday and Thursday**. A raid on another day is still recorded, but shown faint and left out of every percentage.
- **Doesn't count** (v0.19.0): a button on *By raid* that takes a raid out of everyone's attendance (called off, a test). Press it again to put the raid back, or to count one on another day. Officers share it. A raid officers take out by hand also gives no reserve bonus; one that's only on another day still does.
- **Since they joined** (v0.19.9): someone new is measured only on the raids since they joined the guild, read from the game's guild log and kept from then on. Alts count from the player's first character. For someone who joined before the log starts, every raid counts.

<p align="center"><img src="docs/images/raids-players.png" alt="Attendance per player: last two months, all time and the next step" width="100%"></p>

- **Changed sign-ups:** when someone changes from *Signed up* to *Tentative* or *Can't come*, the addon remembers when. The raid's list shows how long before the start ("5h before", orange within 24 hours).
- Raids recorded before v0.14.0 (in the raid group) still show as they were.

<p align="center"><img src="docs/images/raids-totals.png" alt="Attendance totals per person" width="100%"></p>

- **Totals** per person over 30, 60 or 90 days, or all: raids, on time, late, **no-shows**, bench, **changed** (sign-ups changed away from Signed up, out of the raids they signed up for), **<24h** (of those, changed in the last 24 hours) and attended % (since v0.19.0: raids with credit out of all counted raids in the period since they joined). Hover a row for the full name and the raids behind the percentage.
- **Every officer sees it** (v0.8.1): when a raid's check ends, or Bench is ticked or unticked, the record goes by whisper to the officers and raid leaders online with the addon; officers who were offline get it when they log in (since v0.19.0 everything saved, up to 200 raids, not just 90 days), and since v0.19.6 an officer already online also gets what the one logging in brings. The tab says who recorded each raid. Members never receive attendance. Everything stays in the addon: there's no spreadsheet export.

### 🎲 Loot (Reserve+)
<p align="center"><img src="docs/images/loot.png" alt="Loot page: tonight's raid, its loot with your points, and who reserved what" width="100%"></p>

The guild's TBC loot system, built in (v0.9.0). You
**soft reserve** items for a raid night. Every mandatory raid you signed up for
and were online at the start of (invited or not) where you didn't get a
reserved item, that item gains **bonus points** (+10 to start; officers set it). Your
points are added to your `/roll` the next time you reserve it. **No cap**:
reserve the same trinket for months and nobody new can take it from you.
`/sr loot` opens the page.

- **Points belong to one character and one item.** Switch to another item and it starts from 0; your old item keeps its points for when you go back to it. Only tonight's reserves count. Winning an item sets its points to 0. Alts don't share.
- **Reserves:** pick tonight's raid, click an item (your points on each are shown; the ones you have points on are at the top, most first, then the rest A–Z, v0.19.10; click **Item** for plain A–Z), **Reserve this**. A **search box** (v0.18.4) above the list finds items by name, slot or type ("neck", "dagger") or item ID, and a **kind menu** beside it (v0.18.24) shows only Tier tokens (v0.19.3: the Corrupted pieces of the Warden, Sentinel and Harbinger), Cloth, Leather, Mail, Plate, Rings, Necks, Cloaks, Trinkets, Weapons, Off-hand (shields too), Relics or Other (the rest), with how many of each the raid has; it remembers your choice. On a night with several instances (say Barrow Deeps and Onyxia), an **instance menu** beside the raid menu (v0.18.31) shows one instance's loot and reserves, and how many of that instance's reserves you've used. **Shift-click** any item in the addon's lists (v0.18.24) to link it in chat. Officers set how many reserves each raid allows (1 until set); two on the same item give double points, still one roll. Everyone sees who reserved what, until and after an officer locks reserves: listed by player A–Z with each player's reserves together (v0.18.40); click **Reserve** or **Points** at the top to sort by item or by points instead.
- **Points:** yours, with *why* each number is what it is (night by night), and everyone's (searchable).
- **History:** every change, who made it and why: night bonuses, wins, changes by hand, moves, rule changes. Kept by everyone. **Loot** (v0.17.0) shows only what was given, with the winning roll ("MS 90 + 40 = 130, SR"; hover for everyone's rolls), a **search** by player or item, and **Copy loot** (every item given as plain text).
- **Rolls** (v0.17.0, the officers' rules): `/roll` is **main spec (MS)**, `/roll 99` **off spec (OS)**. The order is MS with a reserve, then MS, then OS with a reserve, then OS. Your points are added to **MS rolls only**; within each group the highest *roll + points* wins; equal totals go to whoever has more points, then a re-roll. Only your first roll counts (a second one shows as "[2]").
- **Items by name** (v0.14.1), with their icon and quality colour, in name order, also while the game doesn't hold an item yet (Forever adds raid loot when the raid opens): the loot list carries each item's name, icon and slot. Hover an item for the game's own tooltip, or for its slot and a note that details may still change.
- **Item tooltips** on a raid night: "Reserve+: Reserved by 3: Cat 120, Bob 30, Dan" (in your bags, the loot window, AtlasLoot…).
- **Roll window** (v0.17.0): when the loot officer starts a roll-out, a small bar shows the item, whether you reserved it (and your points), and a countdown; since v0.18.49 three big buttons under the item say what each does: **Main spec** (gold, "/roll 100", your points when you reserved it), **Off spec** ("/roll 99") and **Pass** ("don't want it"). Since v0.19.12 a reserved item's window only comes up for the players who reserved it (everyone when nobody in the raid did, or when none of them rolled and the officer opens it). Players without the addon /roll as usual. Since v0.18.8 the item's picture shows (it was blank), and the officer who presses Start gets the window too. Settings → "Roll window in raids" turns it off. Since v0.18.16 you can drag it anywhere and it stays there; `/sr rollbar` shows a sample to place it before a roll.
- **Reminders** (v0.9.1), with a **Reserve** button: a calm one at login when you're signed up for a raid this week without your reserves, and an orange one on raid day (from 00:01 until the raid starts; v0.18.20: never after the start). Only mandatory raids get them (v0.18.21). Since v0.18.18 they only show at your **first login of the day**, once (never on a timer or when you join the raid group). Both stop once you've reserved or an officer locks reserves, and neither shows while a raid has no loot list yet (v0.18.2, a new raid's first week) or none of its items can be named yet (v0.18.17). Reserving inside the instance works too (v0.18.3): your reserve goes straight to the raid or party, so the officer running Loot night has it. **Reserve** opens the Loot page on that raid's reserves even when the window is closed (v0.18.5), and the box widens to fit a long raid name (it wraps onto more lines past a limit, never cut off).

<p align="center"><img src="docs/images/loot-reminder.png" alt="Reserve reminder boxes" width="80%"></p>

<p align="center"><img src="docs/images/loot-rollbar.png" alt="Roll window: the item, your reserve, big Main spec, Off spec and Pass buttons and a countdown" width="80%"></p>

<p align="center"><img src="docs/images/loot-night.png" alt="Loot night: drops, rolls ranked by roll plus points, raid check" width="100%"></p>

**Officers** (with `/sr officer`; raid leaders, the Guild Master and the addon's creator count too) also get:

- **The loot window** (v0.18.12): a small, movable **Loot master** window for rolling loot out in the raid: pick the drop, **Start** / **Stop**, **Clear**, the rolls ranked (click one to pick the winner), **Award** (posts the winner and, with the item in your bags, opens the trade), **Disenchant**, and (v0.18.25) **Take all** while you master loot an open loot window. Since v0.18.13 the results go to raid chat **by themselves when the roll timer runs out**, and once a roll is over Start reads **Re-roll** (the old rolls are cleared); a **Next line** button appears only if the game refuses an automatic line. It opens by itself on Alt-click or "Roll with Short Royalty", or with `/sr lm`, so the Short Royalty window can stay closed; **Full view** opens the whole Loot night below. Esc closes it, it remembers where you put it (`/sr reset` centres it), and if you leave it open it comes back after a /reload or your next login.

<p align="center"><img src="docs/images/loot-window.png" alt="The small loot window: the item, Start, the rolls ranked, Award" width="340"></p>

- **Loot night:** lock reserves, drops from the loot windows you open (or paste a link, or **Alt-click** an item in your bags, the loot window or chat), and as master looter the game's own loot popup (Master Looter / Assign Loot / Request Roll) has **Roll with Short Royalty** (v0.18.6), which picks the item and presses Start for you, and **Take all to my bags** (v0.18.11), which assigns everything in the loot window to you in one click so you can roll items out from your bags later (Alt-click) and trade them before their trade time runs out (since v0.18.25 it's there for whoever is master looter, in a raid or a party, even when the game hides the item's link; also as **Take all** on the Loot master window and `/sr takeall`) (the game's **Request Roll** is its own Need/Greed roll: it ignores reserves and points, so don't use it for reserved loot), **Start** (a raid warning "Roll for … /roll for MS or /roll 99 for OS", who reserved it, and a **roll timer**; rolls after it don't count; since v0.19.12 a reserved item is rolled for by its reservers only, "Roll for …, reservers only: …", rolls by anyone else are greyed out as "Not reserved", and if none of them rolls the button reads **Open to all**), **Stop** / **Post results** in raid chat (one press sends every line; only if the game refuses one does it wait for **Next chat line**), a line per roll like the game's own Need rolls, best first, the item linked (since v0.19.2): if the item was reserved only the reservers' rolls, "SR Roll - 130 (90+40) for [Item] by Bob" (the total, then the roll and the points when there are any), otherwise only the MS rolls, "MS Roll - 95 for [Item] by Cat" (no reserver rolled: the MS rolls; nobody rolled MS: the OS rolls; top 10, then "+N more"; a tie names who re-rolls), the rolls read from chat and ranked, **Award** ("[Item] goes to Bob (MS 130: 90+40 SR)."; every line links the item since v0.18.49; the win and the rolls go in the history), a **raid check** (reservers not in the raid, raiders without a reserve, raiders who **can't get the roll window** because their Short Royalty is too old or missing, and **Remind in raid chat** with their names), and **End of night**: who gets the bonus and why, leave anyone out, **Save the bonus** once. Since v0.18.32 **Lock reserves** adds tonight's bonus, so tonight's rolls count it (an officer's change after the lock gets it too). Since v0.19.0 it goes to everyone with a reserve and **attendance credit** (signed up and online at the start, invited or not); locked before the start, it's added just after it; voluntary raids add none; and if your game has no attendance for the raid, the lock says so and End of night lets you check and save it by the old rule (in the raid, or online on the bench); **Unlock** takes it back off and the next lock adds it fresh, and End of night only saves a night that was never locked. The same item reserved twice reads **×2** everywhere. Raiders with Short Royalty get the **roll window** when you press Start.
- **Change someone's reserve** (v0.18.29): on Loot → Reserves, click a row in **Who reserved what**: **Change to** the item you picked on the left, **Remove this reserve**, or **Remove all of their reserves**. It works after the lock too (the change counts that night without locking again) and reaches the raid inside the instance. The player gets a chat line saying who changed it, their reserve line says "changed by Name", and hovering the row shows it to everyone. Officers on older versions running the loot still use the reserves as locked.
- **Only the raid's loot** (v0.18.16): you can only reserve items on that night's loot list. Any other item ID is refused, and a reserve on one that arrives from someone else's game never counts (no reserve, no roll bonus, no points).
- **Save the bonus later** (v0.18.17): for a night that was never locked (a lock adds the bonus at once since v0.18.32), the bonus only reaches reserves once an officer presses **Save the bonus**. The officer who ran the loot can still do it up to 7 days later (Loot night page, with no raid tonight), and gets a "Bonus not saved" box after the raid until it's done. Since v0.18.36 that box only goes to the officer whose game ran the loot that night (pressed Start, Award or Lock), not to every officer who was in the raid. A raid's bonus is saved only once.
- **Fresh start** (v0.18.17): points, wins and reserves from before 8 Dec 2026 were cleared for the first real raid week. Loot lists and settings were kept.
- **Loot off** (v0.18.16): the panic switch. Something going wrong in a raid? Press **Loot off** (Loot page, right of the tabs, or the Loot master window) or type `/sr loot off`: on your game, a running roll stops without posting results (raiders' roll pop-ups close), and nothing reads rolls, sends chat lines, shows roll pop-ups, trades, whispers or reminds until you press **Loot on** (`/sr loot on`). Reserves, points and the history stay. Loot to yourself never opens a trade or a whisper.
- **Loot master tools** (v0.18.10): one switch, Settings → Display → **Loot master tools (officers)** (on by default), for Alt-click to roll, the popup entry, Hand out and loot rules, the trade timers and the epic announcement. They only wake up when you're the **master looter in a raid group**, never in a dungeon party. Switched off, Loot night still reads rolls and records wins. **Announce loot in raid chat** (Loot → Rules → Rolling): epic loot that lands in your bags goes in raid chat as "Looted to my bags: [item]", and since v0.18.12 every item that reaches its winner (master loot or a finished trade) as "I gave [item] to Name.". **Award with the item in your bags** (after Take all) opens the trade with the winner at once; if they're out of range, or no trade window opens within a few seconds, they get a whisper: "I tried to trade you [item], but it didn't work. Open a trade with me for it as soon as you can." When a chat line has to be typed in instead of sent, chat says why, and so does `/sr debug`.
- **Hand out** (v0.17.0, on Loot night): everything awarded and still to hand out. With **master loot**, Award puts anything still tradeable afterwards (bind on equip or on use; inside a raid since v0.18.48 bind on pickup too, which trades for 4 hours there) in **your bags** to trade them (v0.18.7), and gives the rest (quest and account items, and bind on pickup outside a raid) to the winner from the loot window; otherwise **Trade** opens a trade and puts the winner's items in (you press Trade), or whispers them that they're out of range; any trade they open with you fills in the same way. A **disenchanter** picked once a night (Enchanters first) and a **Disenchant** button, any time, even after people rolled (it asks who disenchants the first time; no points change). **Loot rules** for master loot: green and lower / blue and better to round robin, you or the disenchanter, and item rules that beat them; never an item someone reserved tonight. **Mark as given** for the rest.
- **Points → Everyone → Change points:** add or take points with a reason (a penalty can go below 0), or **move** points to another character and item (someone asked to main an alt). Type part of a name in the Character and Item menus to find it fast (v0.18.30). Right-click a change in the History to undo it.
- **Rules:** reserves per player for each raid (0 to 8; since v0.18.33 **0** means nothing can be reserved there; since v0.18.34 lowering the number takes reserves already over it off, the newest first, and each player's game tells them), the bonus per night, adding items to a raid's loot list (one item, or since v0.18.3 **Paste a list**: item addresses such as `wowhead.com/forever/item=12345`, item links or IDs, many at once; everyone's addon gets the list from the History, no update needed), and **Rolling** (v0.17.0): the roll timer (10 seconds to start), and whether chat lines are sent on the button press or typed into the chat box for you to press Enter.

**Loot lists fill themselves in**, from four places:
1. **The game's Encounter Journal**, if Forever turns it on for its raids: every player's addon reads the loot from it. `/sr debug` says whether it's on.
2. **warcraft.wiki.gg**: `tools/loot.js` reads each raid's loot page, finds the item IDs and checks them against Forever's own item data. It also saves each item's name, quality, icon and slot from the item's wiki tooltip (Forever's own name and quality win once its data has the item). A GitHub job reruns it **every 2 hours** and, when a list changed, **releases a new version by itself** (v0.18.3). An officer's addon on that version then shares the new items with everyone through the History, so players on an older version get them too; nobody pastes anything. Every item's ID must be confirmed by its name (v0.18.4: Forever's item data or the item's own wiki tooltip), because wiki links are sometimes wrong; anything it can't confirm opens a GitHub issue rather than being dropped. Upper Blackrock Spire's list comes from the original game for now (v0.18.3, from the instance page's loot table).
3. **[softres.it](https://softres.it)** (v0.18.22, used with its owner's permission): the full lists for Forever's new raids, **Barrow Deeps** and **Hyjal Summit**, and Forever's **Onyxia** (with its new items, such as the Corrupted Helms), until the wiki has pages for them. The same job reads them, and every item must exist in Forever's own item data with the same slot (and the same name, where Forever's data shows it). Items the game can't show yet get their real icon from Forever's data. When an item leaves a list (since v0.18.28), an officer's addon takes it off the raid's reservable items again, a reserve on it stops counting, and it keeps its name in old reserves and the history.
   Since v0.18.34 **class spell books** (Book:, Codex:, Grimoire of, Tome of, Tablet of, Libram:) are never on a loot list, from any source, also when looted or added by hand: only gear, tokens and BoE drops such as profession plans. Off-hands called Grimoire or Tome (Ancient Cornerstone Grimoire, Tome of the Lost) stay.
4. **Drops:** on an officers' raid night, the officer's addon adds new epics it sees in a loot window inside the raid, for everyone. Since v0.19.11 it checks where the officer is, and never adds an item that's on another instance's list; drops older versions filed under the wrong raid (a UBRS run on a Hyjal evening) come off by themselves. Since v0.18.30 dungeon groups (UBRS) and members' groups don't add drops, and the UBRS drops added before are hidden in the History (search still finds them).

<p align="center"><img src="docs/images/loot-night-handout.png" alt="Hand out: disenchanter, loot rules, items still to hand out" width="100%"></p>

- **Trade timers** (v0.18.7, officers, like Gargul's): a small window lists the loot in your bags you still have to trade, who it's for, and how long the game still lets you trade it (shortest first, red under 20 minutes); click a row to open the trade. The × in the corner hides it until something new arrives, and each row has its own × for an item already given out or not yours to hand out (v0.18.10). It only reads your bags as master looter in a raid, and afterwards keeps just the items it saw then. Since v0.18.9 the hours are read correctly (v0.18.7–v0.18.8 always showed "4 h"), and `/sr debug` shows the game's own trade-time words.

<p align="center"><img src="docs/images/loot-trade-timers.png" alt="Trade timers: loot in your bags, who it's for, time left to trade" width="70%"></p>

<p align="center"><img src="docs/images/loot-rules.png" alt="Rules: reserves per raid, bonus per night, loot lists" width="100%"></p>

Only officers and raid leaders can change points, and every game checks
the **sender's** rank against its own guild roster, so nobody can fake a
change. Nothing here has been tried in a real raid yet.

### ⚒️ Find a crafter
<p align="center"><img src="docs/images/crafters.png" alt="Find a crafter page" width="100%"></p>

- **Search** at least 3 letters of an item or recipe: "arcanite", "mooncloth", "enchant boots".
- **Results** (up to 200): the item's icon, its name in quality colour, the profession, and how many crafters there are (and how many online). Hover for a short tooltip (who can make it, what it needs; hold **Shift** for the full item); click to pick it.
- **Side panel:** every crafter, online first, then by skill, with a status dot, their skill, *on Gillybean* when they're on an alt (Whisper goes there) or *alt of X*, and a **Whisper** button. Long item names wrap rather than being cut off.
- **Post to guild chat** (the one filled button) types "[Item] can be made by: A, B, C" into your chat box; you press Enter. **Copy** gives the list as plain text.
- **Wowhead** gives you the recipe's [Wowhead](https://www.wowhead.com/forever) page as a link to copy. **Star** (top right) adds it to your favourites.
- **Reagents** under the crafter list: icon, name, how many, and how many you have in your bags (green when you have enough). From your own game when it can say, otherwise from the built-in recipe list, so they show even for recipes nobody knows. Never sent to anyone.
- **Favourites:** right-click a result or a crafter to star it (a pink star). The **Favourites** chip lists only starred recipes; starred crafters come first among the same status. Saved on your computer only.
- Recipes come from each crafter's last visit to their profession window. While item names load from the game, placeholder rows show where results will appear.

### 🧪 Professions
<p align="center"><img src="docs/images/professions.png" alt="Professions page, Guild tab" width="100%"></p>

Three page tabs under the title: **Guild**, **Recipes** and **Cooldowns**
(v0.6.0; Levelling will get its own tab when it comes back). The line on
the right says how many recipes the guild knows, how many **only one
character** knows (no backup), and which professions nobody has.

- **Guild:** one row per profession (crafting first, then gathering, then Cooking, First Aid and Fishing), including ones **nobody** has. Crafters, how many are at 300, how many online, the top skill and when recipes were last updated (orange after a week). Point at a row for its specialisations; click it to open that profession.
- **A slim reminder bar** when your skill has gone up 15 or more since you last opened that profession's window ("Your Tailoring went from 240 to 262…"), with an **Open** button for that window. In chat it says it at most once every three days; you can turn that off in Settings.

<p align="center"><img src="docs/images/professions-one.png" alt="One profession" width="100%"></p>

- **Gathering professions too:** in Forever, Herbalism and others have recipes (camping items like the Seed Hybridizer); they're recorded and listed like crafting ones.
- **Recipes:** every profession recipe in Forever (about 2,250), learned or not. Type at least 3 letters: a recipe or item ("mooncloth"), a group from the profession window ("camping", "transmutes") or a **material** ("thorium bar" shows everything that uses it). Or pick a profession to see all of its recipes. Each row shows the profession, group and how many guildmates can make it (**nobody** in orange). Click for crafters, reagents and a Wowhead link.

<p align="center"><img src="docs/images/all-recipes.png" alt="Recipes tab: every recipe in the game" width="100%"></p>

- **One profession** (under Guild, with *All professions* to go back): everyone with it (status dot, star, *alt of X*, skill, "recipes recorded 3d ago" in orange after a week, a quiet **Whisper**; specialisations in the tooltip) and every recipe known in the guild with its crafter count (a lone crafter in orange). Filters: **All**, **Only one crafter**, **Favourites**, and **Nobody knows** (every recipe of that profession in the game that nobody in the guild has learned). Hover a recipe for who can make it and its reagents; click to open it in Find a crafter; right-click to star it.
- **One crafter's recipes:** click a crafter to see only **their** recipes in that profession (the crafter count still shows who else can make each one; **Only they know** lists the ones nobody else has). **Character** opens their character sheet; **Everyone** (or clicking them again) goes back to the whole guild. If the list is empty it says why: recipes kept private, or they haven't opened that profession window with the addon yet.

<p align="center"><img src="docs/images/professions-crafter.png" alt="One crafter's recipes" width="100%"></p>

<p align="center"><img src="docs/images/cooldowns.png" alt="Cooldown board" width="100%"></p>

- **Short recipe tooltips (v0.6.0):** the name, who can make it (named when there's only one), what it needs, and "Shift: …". Hold **Shift** for the full item, the skill-up colours, where to learn it and the click hints.

<p align="center"><img src="docs/images/tooltips.png" alt="Recipe tooltip before and after: 17 lines, now 4 with the rest on Shift" width="100%"></p>

- **Where to learn a recipe** (hold Shift): for recipes you don't know, the recipe item that teaches it (pattern, plan, formula…, from Forever's own data) and the skill it needs, and what a trainer charges (remembered when you open a trainer).
- **Who wears it:** item tooltips say which guildmates wear the item (from the gear they share), and `/sr who` followed by a Shift-clicked item or part of its name lists them in chat.
- **Recipes → Show:** only recipes you can learn now, ones from recipe items or trainers, or ones that still give you points.
- **Skill-up colours in tooltips** (hold Shift): every recipe tooltip (Professions, Recipes, Find a crafter) says where it turns yellow, green and grey, and, if you've learned it, its colour for you now. The numbers come from **WoW Forever's own game data** (not Classic or Retail), and Short Royalty checks them against your profession window each time you open it (`/sr debug` shows the result). The Find a crafter panel shows the same line under the reagents.

- **Cooldowns:** everyone's profession cooldowns (transmutes, Mooncloth…: only recipes that have a cooldown in WoW Forever's own data), ready first, then soonest. Shows who, how long, and **as of** when we last heard from them (orange after a day: a cooldown only updates while its owner is online). **Whisper** when they're on.
- **Specialisations** (Gnomish/Goblin Engineer, Dragonscale/Elemental/Tribal Leatherworking, Armorsmith/Weaponsmith and the master smiths) are read from your spellbook. A spell only counts when the game's own name for it matches, so a wrong ID can never mislabel anyone.

### 🔤 Short Words
<p align="center"><img src="docs/images/short-words-done.png" alt="Short Words, daily word solved, with today's guild leaderboard" width="100%"></p>

Guess the five-letter word in six tries. After each guess the tiles show
**green** (right letter, right place), **yellow** (in the word, somewhere
else) or **red** (not in the word); the keyboard keeps track.

- **Daily:** the same word for the whole guild, a new one every day at
  midnight UTC (Short Words #1 was 13 Nov 2026). One go per account: once
  you've started it, your alts see that game too. **Share in guild chat**
  types "Short Words #12: 4/6 (streak 3)" into the chat box (no letters, so
  no spoilers); you press Enter.
- **No extra tries by quitting** (v0.9.1): guildmates' addons remember the
  colours of your daily guesses (never the letters), so guesses lost by
  quitting without saving (Alt-F4) come back as coloured rows when you log
  in again. Needs someone with the addon online at both times.
- **Guild streak** (top right of the Daily page): days in a row on which at
  least 3 guildmates played the daily word, won or not. Today counts once 3
  have played ("2 of 3 played today" until then), so it never breaks while
  the day is still going. The Share line adds it too.
- **Free for all:** a new random word as soon as you finish (**Next word**),
  as many as you like. Never today's daily word.
- **Leaderboards** for each mode, **Today** and **All time**:
  - *Daily, today:* fewest guesses first, then who finished first. Point at a
    name for their colour pattern (never their letters).
  - *Daily, all time:* words won, win %, average guesses, current and best
    streak.
  - *Free for all:* words solved, games played (today) or win % and best run
    of wins (all time), average guesses.
- **Colour-blind colours:** the toggle under the keyboard swaps to orange
  (right place), blue (in the word) and grey (not in it). Only on your
  screen.
- **Typing:** click the board and type, Enter to guess, Esc to stop typing
  (your movement keys work again). The on-screen keys work too. Made-up
  words ("Not in the word list") don't use a turn.
- Scores reach guildmates with the rest of your data: within about a minute
  for the daily word, every couple of minutes at most for free play. Turn
  sharing off in Settings → *Share my Short Words results*. Scores are on
  trust: it's for fun.
- **On flights:** when you take a flight path and haven't played today's
  word yet, a small box offers it. Once you've played it, the box doesn't
  come back that day (v0.8.0). **Play** opens Short Words; landing closes it
  again if the box opened it. Turn it
  off in Settings → Display → *Short Words on flights*.

<p align="center"><img src="docs/images/short-words-flight.png" alt="The box shown on a flight path: Flying? Play Short Words" width="100%"></p>

<p align="center"><img src="docs/images/short-words-free.png" alt="Short Words, free for all, all-time leaderboard" width="100%"></p>

### ⚙️ Settings
<p align="center"><img src="docs/images/settings.png" alt="Settings page, General" width="100%"></p>

Two page tabs. **General** is rows of switches, each with one line saying
what it does:

- **Sharing:** *Share and receive guild data* (sync on or off), *Share my gear and talents*, *Share my recipes* (recipes, skill levels and cooldowns), *Share my Short Words results*. Notes and officer notes are never shared.
- **Display:** **Accent colour** (gold like the crown, pink like the beard, or your class colour: it changes at once), **Font** (Hanken Grotesk, Inter or the game's Arial Narrow, after a reload: a *Reload now* button appears), **Window width** (v0.15.0: Normal, Wide or Extra wide, after a reload; every page uses the extra room, so names and notes aren't cut off), **Window size** (a slider, 70% to 130%: makes everything bigger, text included), *Minimap button*, **Reduce motion**, *Short Words on flights*.
- **Professions and tooltips:** *Guild lines in item tooltips*, *Remind me to reopen profession windows*, *Record guild milestones*.

**Advanced** holds the rest:

<p align="center"><img src="docs/images/settings-advanced.png" alt="Settings page, Advanced" width="100%"></p>

- **Tools:** *Rescan my character*, *Sync now*, *Window position* (reset), *Debug report*, and *Debug logging in chat*.
- **Status:** version, guild, whether sync is running or paused (and why), whether you may send, message counts, Lua errors caught, when your data last updated, and which profession windows you still need to open.
- **What guildmates see from you:** a read-only list of exactly what you share, what stays private, and what's never shared.

### 🧨 Everywhere
- **Open it** with `/sr` (or `/shortroyalty`, `/sk`) or the **minimap button** (our crest): left-click opens the window, right-click opens Settings, drag to move it.
- **The window (v0.6.0):** a **sidebar** on the left with the crest, the sections (**Guild**: Overview, Roster, Character; **Crafting**: Find a crafter, Professions; then Settings) and, at the bottom, the sync status (a green dot when synced, the guild and who's online, or "Update: 0.6.1 is out" when a guildmate has a newer version; point at it for details). Each page has its title and one sentence saying what it's for. One **accent colour** (gold by default since v0.18.0) marks where you are, what you picked and the one main button; red is only for what needs fixing. Since v0.18.0 the sidebar is plum glass.
- **Profession reminder bar:** until you've opened each of your crafting profession windows once (that's when your recipes are recorded), an orange bar sits under the page title on **every** page: "Your guild can't see your recipes yet. Open your Alchemy and Tailoring windows once." Its **Open Alchemy** button opens that window for you (not in combat), then the next one, and the bar goes away by itself when all are done. The window grows by the bar's height, so nothing on the pages moves. No bar if you chose not to share recipes.

<p align="center"><img src="docs/images/reminder.png" alt="Profession reminder bar" width="100%"></p>

- **The window** opens on the Overview the first time, then on your last page. Drag it by the crest or the page title; it remembers where you left it. **Esc** closes it.
- **Automatic collection** on every character you play: gear, item level, talents, reputations, professions, recipes (when you open the profession window), cooldowns, attunements and your other characters.
- **"Crafted by" on item tooltips:** hover any item to see "Short Royalty: Bramble (online), Dabble +2 more". Online crafters first, at most three names. Two lines at most, with who wears it, plus who reserved it on a raid night (v0.9.0).
- **A welcome line** the first time Short Royalty loads, pointing to *Getting started*.
- **Chat reminders** for profession windows still to open (and, rarely, ones to reopen after your skill went up), a newer Short Royalty, and trial accounts that can't share.
- **`/sr debug`** opens a copyable report of what the addon can see, starting with the live-client checks and the profession checks for v0.3 (unlearned recipes, recipe categories, reagents, specialisations), and ending with the last Lua errors it caught. Failed sends are listed by kind (channel, message, the game's reason) with the last few and who they were for. Since v0.18.5 it also lists any text the game had to cut short ("…") on a page or pop-up you opened, so those can be fixed. **Send it when something looks wrong.**

### 🔒 Under the hood
- **Your own data always wins.** A copy relayed by someone else never overwrites a newer copy from the character themselves.
- **Light on the network.** Only small fingerprints are broadcast; full profiles are whispered to whoever needs them, rate-limited so nobody is disconnected.
- **Careful with what it receives.** Nothing received is ever run as code. Messages from people outside the guild aren't even opened; oversized ones (over 32 KB, or over 256 KB unpacked) are refused; every field of every profile is checked before it's stored; a stranger can't pass themselves off as a guildmate who shares their first name; and no guildmate can flood you (60 messages a minute each, and senders of repeated bad messages are ignored until `/reload`). Details: [docs/SECURITY-REVIEW.md](docs/SECURITY-REVIEW.md).
- **Built from pinned sources.** The release zip is built by GitHub Actions pinned to exact commits, and the bundled libraries are byte-for-byte the upstream files.
- **Stays out of your way.** Sync pauses in combat, in every kind of instance and whenever the game locks addon chat. It stops messaging guildmates who have logged off, and hides the game's "No player named … is currently playing" when the addon caused it (v0.8.2). The window is safe to open in combat.
- **Private where it matters.** Notes, officer notes, gold, bags and chat are never sent. You choose whether gear and recipes are shared.
- **Tidies up.** Members who leave are forgotten 30 days later.
- **Leaving the guild clears it** (v0.18.19). When you leave or are kicked, your addon deletes that guild's saved data from your computer about 2 minutes later (unless another of your characters is still in it). From then on you get nothing new: only guild members are sent anything.

---

<a id="install"></a>

## 📦 Install

1. Download **`ShortRoyalty-vX.Y.Z-forever.zip`** from
   [**Releases**](https://github.com/EllisKOsborn/forever-shortroyalty/releases)
   (the first file under *Assets*).

   > [!WARNING]
   > **Not "Source code (zip)".** GitHub adds those links to every release.
   > They unzip to a folder like `forever-shortkings-0.2.4` and are missing
   > two libraries. Renaming that folder doesn't fix it.
2. Unzip it. You get a folder called **`ShortRoyalty`**. (Tried an early
   test build called `ShortKings`? Delete that old folder.)
3. Move that folder into your Forever **AddOns** folder:

   🍎 **Mac**
   ```
   /Applications/World of Warcraft/_forever_/Interface/AddOns/
   ```
   🪟 **Windows**
   ```
   C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\
   ```

4. Restart the game. *Short Royalty* is listed under **AddOns** on the character screen.

> [!TIP]
> **Can't find the folder?** In the Battle.net app, pick **WoW Forever**,
> click the **⚙** next to Play, then **Show in Finder** (Mac) or **Show in
> Explorer** (Windows). Open `Interface`, then `AddOns`. If there's no
> `AddOns` folder, create one, spelled exactly like that.

> [!IMPORTANT]
> The result must be `AddOns/ShortRoyalty/ShortRoyalty.toc`. A `ShortRoyalty`
> folder inside another `ShortRoyalty` folder won't load.

**First time in game:** open each of your **profession windows once** so your
recipes are recorded (the addon reminds you), and log in on each **alt** once.

---

<a id="commands"></a>

## ⌨️ Commands

| Type this | To |
|---|---|
| `/sr` | open or close the window (the minimap button does the same) |
| `/sr debug` | get a copyable report of what the addon can see. **Send this when something's wrong** |
| `/sr log` | the same report plus the recent log |
| `/sr scan` | re-read your character now |
| `/sr sync` | share your data now and ask for anything missing |
| `/sr who <item>` | list the guildmates who wear an item (Shift-click it, or type part of its name) |
| `/sr words` | play Short Words |
| `/sr raids` | guild raids: sign up and see who's coming |
| `/sr loot` | Reserve+: reserve items, see your points, loot nights |
| `/sr lm` | officers: the small loot window (roll out, award) |
| `/sr takeall` | master looter: every item in the open loot window to your bags |
| `/sr officer` | officers and raid leaders: switch the officer tools on or off (making raids on the Calendar, Attendance, the Roster's Officers view, Loot night, Rules) |
| `/sr reset` | put the window back in the middle of the screen |

`/shortroyalty` and `/sk` work too. Since v0.18.28, if another addon also uses `/sr`, Short Royalty keeps it and says once in chat which addon that is; a command that hits an error says so in chat instead of doing nothing.

---

<a id="faq"></a>

## ❓ FAQ

<details>
<summary><b>Can someone we kicked still see our data?</b></summary>

Nothing new reaches them: only guild members are sent anything, and officer
data only ever goes to officers. Since v0.18.19 their own addon also deletes
the guild's saved data once it's sure they've left (about 2 minutes after
they log in without a guild). That only works if they run v0.18.19 or later;
someone who keeps an older version or a copy of the saved file keeps what
they had at the time of the kick. Notes and officer notes were never shared.
</details>

<details>
<summary><b>Someone shows no data. Why?</b></summary>

They don't have Short Royalty, haven't logged in since installing it, or are on
a **trial account** (trial accounts can't send addon messages). From the
outside the addon can't tell these apart, so it says all three.
</details>

<details>
<summary><b>My alt is missing, or isn't grouped under my main.</b></summary>

The game only lets an addon read the character you're logged in as, so log in
on each alt once. Alts are linked only when **both** characters have done
that (so nobody can claim someone else as their alt). Your highest-level
character is shown first as the main.
</details>

<details>
<summary><b>Can I keep my gear or recipes private?</b></summary>

Yes. In **Settings**, untick *Share my gear and talents* or *Share my recipes
and cooldowns*. Guildmates then see "hidden by this player"; you still see
your own. Name, level and profession levels are always shared, as the guild
roster shows them anyway. Notes and officer notes are never sent.
</details>

<details>
<summary><b>My recipes aren't showing.</b></summary>

Open that profession's window once. Until then the Character tab says "not
scanned yet". After that your full recipe list is shared, you appear in
**Crafters**, and your name shows on tooltips of items you can make. Open it
again after learning new recipes.
</details>

<details>
<summary><b>How quickly do changes show up for guildmates?</b></summary>

The data comes from players' own games, not Blizzard's armory. While you're
both online, a change reaches guildmates in about **30–60 seconds**; **Ask for
latest** gets it sooner. Offline members show what they had when they last
played. Nothing is sent in combat or instances, so changes made there arrive
once you're out.
</details>

<details>
<summary><b>How do I sign up for a raid?</b></summary>

Open **Raids** (`/sr raids`, or click the next raid on the Overview), pick
the raid on the left and press **Sign up**, **Tentative** or **Can't come**.
Pick your role in the menu next to them. Officers and raid leaders see your
answer within a minute. You need Short Royalty to see guild raids.
Once officers pick the raid, the same page says **You're in** or **You're
on the bench**.
</details>

<details>
<summary><b>Can sign-ups sync with Discord?</b></summary>

Not by themselves: WoW addons can't reach the internet. Officers copy a
ready announcement from the raid's ··· menu (**Copy for Discord**) into
Discord, and paste sign-ups made in Discord back with **Import sign-ups
from Discord**. No extra program needed.
</details>

<details>
<summary><b>How does attendance work?</b></summary>

At each mandatory raid's start time, the game of every officer and raid
leader who's online looks at the guild roster. Signed up and online at the
start, on that character = attendance credit, invited or not. Tentative also
needs to be in the raid group. Late or not signed up = no credit. Only raids
on Mondays and Thursdays count (officers can count another one by hand), and
only those since you joined the guild. The same
credit decides who gets the reserve bonus that night. It also notes sign-ups changed from Signed up to Tentative or Can't
come, and when. Every officer and raid leader sees it
on the Attendance tab; members don't.
</details>

<details>
<summary><b>The animations bother me.</b></summary>

Settings → tick **Reduce motion**. Everything then happens instantly.
</details>

<details>
<summary><b>The titles look like the normal game font.</b></summary>

The game may have refused the bundled font. Nothing breaks: Short Royalty falls
back to the game font. Type `/sr debug` and send the text so we can check.
</details>

<details>
<summary><b>It says "out of date" on the AddOns screen.</b></summary>

Tick **Load out of date AddOns** for now and tell an officer. The addon needs
a new interface number for the latest patch.
</details>

<details>
<summary><b>Will it get me disconnected or slow my game down?</b></summary>

It shouldn't. Messages are small, compressed and rate-limited through
ChatThrottleLib, nothing is sent in combat or instances, and recipe scans are
spread over several frames.
</details>

<details>
<summary><b>How does syncing actually work?</b></summary>

```mermaid
sequenceDiagram
    participant You
    participant Guild as Guild channel
    participant Bob
    You->>Guild: HI: my characters (hash + timestamp)
    Bob->>Bob: compare with what I have
    Bob->>You: RQ (whisper): please send Pip's profile
    You->>Bob: PR (whisper): Pip's profile, compressed
    Note over You,Bob: On login, one random member also offers<br/>copies of anyone who is offline (SQ / SO)
```

The full design, data format and merge rules are in [PLAN.md](PLAN.md).
</details>

---

<a id="roadmap"></a>

## 🗺️ Roadmap

- [x] **v0.1**: data collection, guild sync, Roster, Character and Settings tabs, `/sr debug`
- [x] **v0.1.1**: status dots, alts under mains, notes, version column, missing-enchant markers, cooldowns, privacy switches
- [x] **v0.1.2**: raid attunement view, "Ask for latest", faster updates (30–60 s)
- [x] **v0.2.0**: **Crafters** tab and "Crafted by" on item tooltips
- [x] **v0.2.1**: launch readiness: Forever's real raid attunements, live-client checks, sync safety limits, sharing preview, Copy as text
- [x] **v0.2.2**: **Overview** dashboard with milestones and Grats
- [x] **v0.2.3**: the **new look**: black and gold, pink-beard crest, Chakra Petch titles, motion with Reduce motion, empty and loading states ([before and after](#the-look))
- [x] **v0.2.4**: new tagline, *Height is not a stat.*
- [x] **v0.2.5**: first in-game test (5 Nov): sync switched back on, enchant check at level 60, security fixes
- [x] **v0.2.6**: hotfix, no more false "send errors"
- [x] **v0.2.7**: `/sr debug` profession checks (what the game shows, before v0.3 is built)
- [x] **v0.3.3**: fix: guildmates can see each other's data (big messages sent as numbered pieces)
- [x] **v0.3.6**: fewer people wrongly listed as "doesn't have it" (old versions, alts, never online together)
- [x] **v0.3.5**: point at "Don't have it yet" on the Overview for the full list
- [x] **v0.3.4**: click a crafter for their recipes; Overview shows who has Short Royalty and who doesn't; orange "open your profession windows" bar with an Open button
- [x] **v0.3.2**: every recipe in the game with search (name, group, material), Wowhead links, Getting started, on CurseForge
- [x] **v0.3.0 Professions**: guild coverage, crafters and recipes per profession, cooldown board, specialisations, reagents, favourites, reminders
- [x] **v0.3.1**: renamed to **Short Royalty** (window, folder, download and `/sr`)
- [x] **In-game test round** with guildmates: sync, professions, the redesign, the character model and alts confirmed; a few checks left in [TESTING.md](TESTING.md)
- [x] **v0.4.0**: Raids tab (read-only, removed again in v0.4.1), simpler "who has the addon", Alt rank left out of the Overview
- [x] **v0.4.2**: fixes from the first big in-game report (a Lua error, lost profession recipes, false send errors)
- [x] **v0.4.3**: character model on the Character tab
- [x] **v0.4.4**: **Levelling** helper (step 1 of the levelling tools): skill-up colours from Forever's data, crest icon, tagline gone from the game
- [x] **v0.4.5**: **Shopping list** (step 2 of the levelling tools)
- [x] **v0.4.6**: shopping list prices (TSM and vendors); drop-down menus readable on hover
- [x] **v0.4.7**: fix for the skill-up colour check in `/sr debug`
- [x] **v0.4.8**: **cheapest levelling route** (step 4 of the levelling tools)
- [x] **v0.5.5**: professions upgrade: where to learn each recipe (recipe items, trainers), shopping list upgrades (tooltips, make or buy, raw materials, Copy for TSM), route with recipes to learn, panel beside the profession window, recipe filters, who wears it
- [x] **v0.5.6**: Levelling, Route, Shopping list, Profit and the panel beside the profession window removed for now (to be reworked)
- [x] **v0.6.0**: the calmer redesign: a sidebar window, one accent colour (pink, gold or your class), Inter, short tooltips with details on Shift, page tabs, Settings as switches ([before and after](#the-look))
- [x] **v0.4.1**: Raids tab taken out again for now (it wasn't set up right yet); the focus stays on crafting and professions
- [x] **v0.8.0**: **Raids** made in the addon: sign-ups with roles, who's coming, and for officers New raid and automatic attendance (v0.8.1: shared between officers, no spreadsheet)
- [ ] **Raids, next**: reminders before a raid, "invite everyone signed up"
- [ ] **Ideas for later**: craft requests, a short status line, lockout board
- [ ] **Later**: guild bank viewer and more in the [plan](PLAN.md#later-in-rough-priority-order)
- [x] CurseForge release (every release uploads automatically)
- [x] **v0.7.0**: **Short Words**, a daily and free-for-all word game with guild leaderboards (v0.7.1: guild streak, colour-blind colours; v0.7.2: offered on flight paths)

Testing it in game? Work through [TESTING.md](TESTING.md). The plan for launch
week is in [PLAN.md section 10](PLAN.md#10-once-forever-is-live-from-4-nov-2026).

---

<a id="the-look"></a>

## 👑 The look

<p align="center"><img src="docs/images/before-after.png" alt="The Overview before (v0.5.7) and now" width="100%"></p>

v0.18.0 reads like a supercar's spec sheet: a few numbers set large, and
everything else quiet. The **sidebar** is a sheet of **plum glass** made
from the crest's pink, the page carries a fainter wash of the same glass,
and two colours carry meaning: **gold** for what's chosen and the one main
button, **red** for what needs fixing. The mascot stays on top: a gnome with
a **pink beard** and a gold crown. (v0.6.0 brought the sidebar and the calm
layout, inspired by FojjiCore, EllesmereUI and Polestar without copying any
of their code, art or layouts.)

<p align="center"><img src="docs/images/before-after-professions.png" alt="Professions before (v0.5.7) and now" width="100%"></p>

<p align="center"><img src="docs/images/palette.png" alt="Colour roles: lacquer, surface, gold accent, plum glass, red, text, good, bad" width="100%"></p>

- **One accent colour.** Gold like the crown by default (pink or your class colour in Settings) shows where you are, what you've picked and the one main button on a page, which has one corner cut off. Red appears only where something needs fixing (old data, a missing enchant, an update). Green means yes.

<p align="center"><img src="docs/images/accent-gold.png" alt="The Roster with the gold accent" width="49%"> <img src="docs/images/accent-class.png" alt="The Overview with a class-colour accent" width="49%"></p>

- **Less at once.** Names, explanations and rarely-needed columns moved into tooltips; recipe tooltips show the details only while you hold Shift; each page has one row of tabs at most.
- **Clear type.** Wide, squared **Michroma** for titles and the big numbers; **Hanken Grotesk** for everything you read (both bundled, SIL OFL), or **Inter** or the game's own **Arial Narrow** if you prefer, with Blizzard's Korean and Chinese fallbacks (and Arial Narrow for Russian) so every name shows. Section headings are plain words, not capitals; buttons are small capitals.
- **Quick, quiet motion.** The window fades in, rows light up under the mouse, menus drop from their button, and the sync dot sends out a ring when new data arrives. All of it is under a fifth of a second and turns off with **Reduce motion**. Opening with `/sk` and closing with Esc are always instant.
- **Honest states.** Lists explain themselves when they're empty ("Nobody matches…", "You're not in a guild…"), item names show placeholders while they load, missing values are a dash, and Lua errors are counted at the bottom of the sidebar.
- **Fits your screen.** The window shrinks itself if your UI scale and screen size would push it off the edge.

The full design system is in [DESIGN.md](DESIGN.md).

---

<details>
<summary><b>🛠️ For developers</b></summary>

```sh
luacheck .                      # lint
busted                          # unit tests: Lua 5.1, stubbed WoW API in tests/helpers/
node tools/preview-tokens.js    # copy UI/Theme.lua's values into the browser preview
node docs/mockups/render.js     # regenerate the README pictures from preview/index.html
node tools/textures.js          # redraw the crest and icons (power-of-two .tga)
```

Open [`preview/index.html`](preview/index.html) in a browser to click through
every window with full, empty, loading, error and worst-case data, or to see
any page before and after the v0.6.0 redesign.

| Folder | What lives there |
|---|---|
| `Core/` | start-up, events, saved data, guild roster, alts, the crafter index, Overview numbers, milestones, text export; `Compat.lua` is the **only** file that touches client-specific APIs |
| `Collect/` | reads gear, talents, professions, recipes, reputation and attunements |
| `Sync/` | encoding (LibSerialize + LibDeflate), merge rules, the HI/RQ/PR/SQ/SO protocol |
| `UI/` | `Theme.lua` (**every** colour, font, size, spacing step and motion timing; a test fails if one is hard-coded elsewhere), `Motion.lua`, widgets, tabs, the item-tooltip line |
| `Media/` | Michroma, Hanken Grotesk and Inter (all SIL OFL, with their licences), the font families, the crest, sidebar icons, the glass sheen, the cut corner and a few small glyphs |
| `Data/` | profession, attunement and faction tables (IDs verified or marked TODO, never guessed), Short Words' word lists (made by `tools/words.js`) |
| `preview/`, `tools/`, `docs/` | the browser preview, the texture and token scripts, mock-up renderer and design notes |

**Releasing:** push a tag like `v0.2.3` on `main`. The *Release* workflow runs
the BigWigs packager, builds `ShortRoyalty-0.2.3.zip` and attaches it to a GitHub
Release with notes from CHANGELOG.md. Every push also produces an unpublished
**test build** (Actions → Tests → `ShortRoyalty-test-build`).

**Design:** [DESIGN.md](DESIGN.md) (the system), [PRODUCT.md](PRODUCT.md) (who it's for),
[docs/design/lamborghini-reference.md](docs/design/lamborghini-reference.md) (the starting reference).
</details>

## 🙏 Credits

No code was copied from other guild-sync addons. API facts come from
Blizzard's own UI source (mirrored at
[Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source), `forever`
branch), [warcraft.wiki.gg](https://warcraft.wiki.gg/wiki/Patch_1.60.1/API_changes),
and public notes in the [Everloot](https://github.com/Everloot/everloot/pull/49)
and [bff-wow](https://github.com/Shtian/bff-wow/issues/3) projects.
Reserve+ (v0.9.0) follows the guild's TBC loot rules, which used
Kerath Raidcheck and Gargul (features only, no code; v0.17.0's roll-outs
follow the officers' description of how they used Gargul); Onyxia's item IDs
were checked on [warcraft.wiki.gg](https://warcraft.wiki.gg/wiki/Onyxia%27s_Lair_loot_(Classic)).
The loot lists for Barrow Deeps, Hyjal Summit and Forever's Onyxia (v0.18.22)
come from [softres.it](https://softres.it), with its owner's permission.

Libraries: Ace3 (AceComm, CallbackHandler, LibStub, ChatThrottleLib),
[LibSerialize](https://github.com/rossnichols/LibSerialize) by Ross Nichols,
[LibDeflate](https://github.com/SafeteeWoW/LibDeflate) by Haoqian He,
LibDataBroker and LibDBIcon. Licences are in [Libs/README.md](Libs/README.md).

The built-in recipe list (`Data/Recipes.lua`) is generated by
`tools/recipes.js` from the game's own data tables for the Forever build, as
published by [wago.tools](https://wago.tools). Only IDs are stored; every name
comes from your own game. Recipe links point to [Wowhead](https://www.wowhead.com/forever).
Auction prices are read through the public addon APIs of
[Auctionator](https://www.curseforge.com/wow/addons/auctionator) and
[TradeSkillMaster](https://tradeskillmaster.com) when you have them installed;
no code from either is included.

Short Words' answers come from [SCOWL / the English Speller Database](https://github.com/en-wl/wordlist)
by Kevin Atkinson (MIT-like licence; notice in `Data/Words.lua`), and every
word you may guess from ENABLE (public domain). It's an original game in a
well-known style; it isn't affiliated with Wordle or The New York Times.

Titles and big numbers use [Michroma](https://fonts.google.com/specimen/Michroma)
by Vernon Adams (SIL Open Font License 1.1, `Media/Fonts/Michroma-OFL.txt`).
Text uses [Hanken Grotesk](https://fonts.google.com/specimen/Hanken+Grotesk)
by Hanken Design Co. (SIL Open Font License 1.1, Regular and SemiBold cut
from the variable font, `Media/Fonts/HankenGrotesk-OFL.txt`), or
[Inter](https://rsms.me/inter/) by Rasmus Andersson (SIL Open Font License
1.1, `Media/Fonts/Inter-OFL.txt`). Chakra Petch was used up to v0.17.0. The v0.6.0 layout was inspired by the look of
FojjiCore, EllesmereUI and Polestar; none of their code, art or layouts is
used. The black-and-gold direction started from the Lamborghini-inspired
DESIGN.md by [getdesign](https://www.npmjs.com/package/getdesign). The crest
is drawn from simple shapes by `tools/textures.js`.

Released under the [MIT licence](LICENSE). Made with 💖 and 🧨 by the Short Royalty.
