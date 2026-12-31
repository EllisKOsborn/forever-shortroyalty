# Short Royalty: project notes for Claude

Read this first in every session. Keep it current: if you change a decision,
the status or a convention, update this file in the same commit.

## Names (7 Nov 2026)
- The guild and the addon are now **Short Royalty** (was "Short Kings"). Use
  that name everywhere a person can read it: titles, chat, tooltips, docs.
- **Technical names were renamed too (v0.3.1)**, because the addon hadn't
  been rolled out yet (no saved data to lose): folder and TOC
  `ShortRoyalty/ShortRoyalty.toc`, SavedVariables `ShortRoyaltyDB`, addon
  message prefix `ShortRoyalty`, frame names, media paths
  `Interface\AddOns\ShortRoyalty\Media\`, release zip
  `ShortRoyalty-vX.Y.Z-forever.zip` (`.pkgmeta` package-as). Releases up to
  v0.3.0 were `ShortKings`; v0.3.1 can't talk to them (different prefix).
  Still unchanged: the Lua namespace variable `SK` (invisible). The owner
  renamed the repo to `forever-shortroyalty` (11 Nov; GitHub redirects the
  old `forever-shortkings` URL; links updated in v0.4.4).
  **From now on** the folder, SavedVariables and prefix are fixed: changing
  them after rollout would wipe saved data or split the guild.
- Slash commands: `/sr`, `/shortroyalty`, and `/sk` (kept, short).
- The CHANGELOG's past entries and the outside proposal files keep the old
  name (they're history).

## What this is
A World of Warcraft: **Forever** addon for the guild **Short Royalty**
(Alliance, PvE, about 50 members). Members browse each other's gear,
talents, professions, recipes, attunements and reputations in game. Data is
shared only over the guild **addon channel**: no website, no server, no uploads.
The addon itself never goes online. The one exception outside the game is
our own **Discord bot** (v0.12.0, `discord-bot/`, a Cloudflare Worker),
bridged to the addon only by copy and paste.

## Start here (handover, 14 Nov 2026)
- **v0.19.17 (released 31 Dec on `main`, owner: "Release v0.19.17"; owner, 31 Dec: "Remove the 'raid' column that
  displays 'In' on the raids tab, it's not needed. We don't want people
  seeing 'in' either until we've 'locked' the groups."):** `place` column gone
  from `RT.INVITE_COLUMNS` (its 49 px went to Name: 193 at Normal).
  `RefreshUpcoming` and `CopyLineUp` use `RT.Ctx(ev, true)` for officers too,
  so figures, hover and copy say In / Bench only once locked; Groups and
  Assignments keep the officers' view (`RT.Ctx(ev)`). `RT:CyclePlace` /
  `NEXT_PLACE` removed: a click opens the character for everyone (my call:
  it would have changed something nobody can see), so In / Bench is set on
  Groups only (a TBD night has none until its raid is picked). Members'
  groups have no lock and still show it at once.
  Also (owner: "Nymo is the only Shaman signed for the raid on Monday so he
  should be higher up in the list (currently on spot 19)"): `IO.CLASSES`
  had only the 8 Alliance classes; **SHAMAN added (the guild does have
  Shamans**, so never assume 8 classes). Officers read "no Shaman" when one is
  missing. Only the officers' document's class rule: Onyxia (40) has none.
  Tests `tests/v01917_no_in_before_lock_spec.lua`,
  `tests/v01917_shaman_spec.lua`; pictures raids, raids-signed, raids-invite,
  raids-multi. TESTING 282–284. The officer guide needs the click change on
  release. Unverified in game.
- **v0.19.16 (released 30 Dec on `main`, owner: "Release v0.19.16"; a request via the owner, 30 Dec: "if we get
  pop-ups for 'sign up to X raid' there should be a button to take them to
  that event"):** `SR.box.view` "View raid" (left of the answers, not in
  `f.buttons`) → `SR:Open()` = hide the box (it lies over the window) and
  `RT:ShowRaid(raidID)`, which now uses `MainFrame:Open` (Select did nothing
  with the window closed). The box isn't shown again until the next login,
  also with more raids unanswered (my call). Tests
  `tests/v01916_view_raid_spec.lua`; picture signup-reminder. TESTING 281.
  Unverified in game.
- **v0.19.15 (released 30 Dec on `main`, owner: "Release v0.19.15"; owner, 30 Dec: "A 'lock this raid group'
  needs to be created … members don't see themselves as being in the raid
  group until we select lock the raid. Needs to be PER GROUP on barrows
  deep"):** a lock per **run** (the ten, not the five): event field `lk =
  { [key] = "12" }` = locked runs' digits, "" = unlocked (written down on
  purpose: no `lk` = an older version's copy, `MergeEvent` keeps ours via
  `RG.KeepLocks`); synced like `ru` (Digest "L", HandleRB answers a copy
  without it). Pure `RG.NeedsLock` (not `Board.IsGroup`), `IsLocked`,
  `RunShown`, `AllShown`, `ValidLocks`, `LockedIn`, **`SeenPlace` /
  `SeenGroup` = what everyone sees: use these, not `Board.PlaceOf` /
  `SlotOf`, for anything a member reads.** `RT.Ctx(ev, public)` sets
  `ctx.hide` (not `Board.ManageView(ev)`, or public = Discord text and bot
  code) → `Board.LineUp` rows and `sum.partly` (no Bench numbers);
  `RG.Layout(…, hide)`. Your own line, Calendar and Overview follow the lock
  for officers too. Owner: "locked group can be changed, only by
  officers": moves work as before and show at once (don't freeze it).
  `SetRuns` drops a removed run's lock. My calls, not asked: `AutoFill`
  counts a locked run as full and `reset` leaves it, Bench only once every run is locked, member groups have no
  lock, existing raids start unlocked. It hides in the UI only: `gs`/`pk`
  still go to every game, and older versions show them. UI: `RT.grpLocks`,
  `RT.GroupSpots` (box and lock places), `RT.LockText`, `RT.RunWords` ("In
  run 2, group 1"). Tests `tests/v01915_lock_groups_spec.lua`; pictures
  raids-groups*, raids-groups-member (new). TESTING 277–280. The officer
  guide needs the lock on release. Unverified in game.
- **v0.19.14 (released 30 Dec on `main`, owner: "Release v0.19.14"; owner, 30 Dec: "When we move people around
  in the group maker, we really need it to update quicker"):** cause:
  `RS:Queue` was a trailing 3 s debounce that every further move restarted,
  then Sync's 2 s tick, then a trailing 1 s "raidsui" debounce. Now own
  changes sit in `RS.mine` (answers stay in `RS.pending`): `RS.CHANGE_DELAY`
  0.3 (`SK:Soon` = once after the FIRST call), `RS:SendMine` → `SendPending
  (true)` + `Sync:FlushNow(item)`, then `RS.resting` for `RS.SEND_GAP` 2 s
  (30 messages a minute; receivers drop beyond `Sync.RATE_MAX` 60 and the
  game allows an addon about one a second, so **don't lower the gap**).
  Paused: they stay in `mine`, OnLogin's ticker sends the latest state.
  `RS.SHOW_DELAY` 0.2. `SK:Batch(message, fn, …)` = one Fire at the end:
  `RG:Move/Fill/Reset` (Auto-fill redrew 58 times). RAIDS_UPDATED doesn't
  redraw the Raids page while `RT.dragging`. Tests: `helpers/load.lua` has a
  quiet transport; `tests/v01914_faster_groups_spec.lua`. TESTING 274–276.
  No new picture. (v0.19.13 was the Loot lists bot's release, 29 Dec.)
  Unverified in game: the real delay.
- **v0.19.12 (released 28 Dec on `main`, owner: "Release v0.19.12"; owner, 28 Dec: "why can people roll on the
  item as MS if someone has soft reserved it? doesn't make sense for it to
  even come up with the pop-up for them right?"):** a reserved item is rolled
  for by its reservers only. Pure `LN.RollFor(reservers, here, awards, item,
  undone)` → only (reservers in the group without their copies yet, nil =
  everyone), used (won theirs tonight); kept as `night.timer.only/used`
  (`LN:Start(…, only, used)`); `LN.AddRoll` marks `out` / `used`; `R.Rank`
  ignores `out` (why "out", "Not reserved") and treats `used` as no reserve.
  LR gets `r` (nil = everyone, ≤ `RO.MAX_NAMED` 8 GUIDs without "Player-", or
  true = whoever reserved it by their own game; older clients ignore it and
  still show the box). `Bar.ForMe(r, me, count)`. Nobody rolled:
  `LN.Unanswered(night)` → `LT.StartLabel(left, done, open)` "Open to all",
  `night.open[item]` (also via Re-roll) keeps it open for the evening.
  Chat: StartText(…, only) "reservers only", `LN.OpenText`, ResultMessages(…,
  only). My calls, not asked: rolls by others don't count, Open to all, the
  second copy. Tests `tests/v01912_reserved_roll_spec.lua`; pictures
  loot-night, loot-window, loot-rollbar. TESTING 271–273. Unverified in game.
- **v0.19.11 (released 28 Dec on `main`, owner: "Release v0.19.11"; owner, 28 Dec, History screenshot: "on loot, why is it
  showing UBRS loot in hyjal?"):** cause: `LN:OnLootOpened` filed any rare
  drop an officer in a raid group saw under `LN.Tonight` (-3 h … +8 h)
  without looking where they were (UBRS on a Hyjal evening). Now
  `LN.Elsewhere(ev)` (in a pausing instance that isn't kind "raid", for a
  raid event) skips drops, kills and NoteRaid; learning also needs
  `Compat.InRaidInstance()` and pure `R.Belongs(key, item, quality, data)`
  (own list yes; another instance's list no; raid with a "forever" list:
  epics only, `LEARN_QUALITY` 4; nil = quality unknown). kind l entries now
  carry `r`: `R.LEARN_REASON` / `R.HAND_REASON` / AUTO_REASON; **no r =
  added by an older version**, and `R.ToRetire(…, qualityOf)` → ids, unknown
  takes those off when they don't belong (`PublishBundled`, a second look
  after `RETIRE_AGAIN` 20 s for items still loading). HistoryRows hides an l
  entry undone with RETIRE_REASON unless searching. A rare an officer added
  by hand on an older version goes too (add it again). Older versions keep
  learning wrong ones until updated; they're taken off again at an updated
  officer's login. Tests `tests/v01911_wrong_place_spec.lua`. TESTING
  269–270. No new picture. Unverified in game: that UBRS reads as "party".
- **v0.19.10 (released 28 Dec on `main`, owner: "Release v0.19.10"; owner, 28 Dec, Loot → Reserves screenshot: "the
  ones with points that I've reserved before should be at the top, then
  alphabetical"):** `LT.ByMyPoints(a, b)` (pure: my points > 0, most first,
  then by name; penalties count as none) sorts the item list and is the
  Points header; the list opens with it (`itemList.sortCol` 2; Item = plain
  A–Z). `LT.ITEM_PAD` 4, columns 194 / 60 / 64 ("Points" and "Reserved" ran
  together; measured with `tests/helpers/ttf.lua`). Set a list's `sortCol`
  and `sortDesc` together (the stub returns a function for unset fields).
  Tests `tests/v01910_my_points_first_spec.lua`; picture loot. TESTING 268.
- **v0.19.9 (released 28 Dec on `main`, owner: "Release v0.19.9"; an officer's list via the owner, 28 Dec:
  "Only calculate attendance for ordinary raids after the person joined the
  guild", "only … on ordinary raid days and times … Thursday and Monday",
  "remove this bit [Missing: …] from the non-officer view"):**
  `Att.RAID_DAYS` {2, 5} (`date("*t").wday`, local time; days only, no times
  were given), `IsRaidDay`; `Att.NotCounted(rec)` = `nc.v` if officers said,
  else not a raid day (so `nc = {v = false}` counts another day);
  `Att.MarkedOut(rec)` = by hand only, used by `Att.Credit`, so **the reserve
  bonus doesn't depend on the day** (my call: only attendance was asked for,
  and 30 Dec's Barrow is on a Wednesday). Raids on other days are still
  recorded. `Core/GuildLog.lua` (`SK.GuildLog`): lead ranks' games ask for
  the guild log on ROSTER_UPDATED (≤ every 1800 s; `Compat.AskGuildLog`,
  `GuildJoins` = QueryGuildEventLog / GetNumGuildEvents / GetGuildEventInfo as
  in Blizzard_Communities/GuildInfo.lua, times by the hour) and keep the
  newest join as `guild.members[guid].joinedAt` (local, not synced; no date =
  joined before the log = every raid counts). `Att.Joined(members)`,
  `JoinedFirst(chars, joined)` (a player = their first character; nil if one
  is unknown), new last argument `joined` on `Rates`, `Totals`, `PlayerRows`,
  `Pr.Check`; `JOIN_SLACK` 2 h for credit. `Pr.Check` `new` = in the guild
  less than FULL_DAYS: not judged. `RT.InviteText(…, officer)`,
  `InviteTip(inv, lead, officer)`: missing only for `OfficerView`; members
  read "Listed in invite order." Old specs run with every day a raid day
  (`tests/helpers/load.lua`, `REAL_RAID_DAYS`). Tests
  `tests/v0199_attendance_days_spec.lua`; pictures raids, raids-attendance,
  raids-players, raids-totals. TESTING 264–267. Unverified in game: the guild
  log.
- **v0.19.8 (released 28 Dec on `main`, owner: "Release v0.19.8"; owner, 28 Dec, plays a Shadow Priest: "Add
  DPS Priest spot to it all"):** `IO.COMP` 10 and 40 get `dps = { PRIEST =
  1 }` (20 had it), × runs, so two Barrow groups keep two. A DPS-of-a-class
  need is filled first (mains; others once nobody else is needed), unless
  `costsClass` (pure matching `coverage(pool)`: class → player → spot, the
  most class needs still possible) or `neededElsewhere` (too few others to
  tank / heal). Every other pick also prefers one that costs no class: the
  first 10 missed a possible class in 35 of 6000 random lists, now 0. One of
  each class beats the DPS Priest (my call, from the officers' document;
  43 of 3495 lists with one had none in the first 10). `missing` "n more DPS
  Priest"; so "Raid full. Missing: …" shows often with one Shadow Priest for
  two groups. `RG.AutoFill` picks DPS Priests' runs first (`fixed`, `kept`).
  Tests `tests/v0198_dps_priest_spec.lua`. TESTING 253–255. The officers'
  document only asks for a DPS Priest in the 20-player raid: the owner knows.
- **v0.19.8 also (from two other chats, merged here; an officer's Raids screenshot at
  Normal width: "Heal…", "25 Nov, 00:…", "Etay Summe…", "Wed 30 Dec 20:…"):**
  Raids view columns measured with the real fonts: `tests/helpers/ttf.lua`
  (`load(path)` → width(text, size) from the .ttf) × `GAME` 1.11 (from that
  screenshot the game draws about 1.09–1.10 × the font file's widths). **Use
  it for any new column**, not only the stub's 7 px a letter. `RT.LEFT_W` 276,
  `RT.GAP` `SP.xs` (the left list keeps its scroll bar's 12 px free),
  `RT.EVENT_PAD` 4, INVITE_COLUMNS n 26 / name 144 / status 73 / place 49 /
  role 41 / rank 63 / signed 56: no px to spare at Normal. `RT.ROLE_SHORT`
  Heal, `RT.STATUS_SHORT` Can't / No reply, `RT.SignedDay(at, time)` (day;
  with the time when `RT.signedTime` = wider than Normal), `RT.RaidWords(r)`
  + `fitCell` ("Hyjal +1"), pure `RT.RowStatus(r)` (hover: role, away).
  Names over about 16 letters: pure `RT.ShortName(name)` → "Mazhoka P."
  (owner, 28 Dec: "Shorten to Mazhoka P."); with "2x" and "away" both, the
  first name alone. Also used by the
  three Attendance lists (`RT.SetName`). Tests
  `tests/v0198_raid_columns_spec.lua`; pictures raids, raids-signed,
  raids-invite, raids-multi. TESTING 256–259.
  Also the **Attendance view**, measured the same way: `RT.ATT_PAD` 4 (By
  raid, Totals), `RT.PLAYER_PAD` 8 (Players: already fitted, unchanged), the
  gap between the By raid lists is `RT.GAP`. Name = the rest: 140 By raid,
  137 Totals (room for "Mazhoka Plumpfoot", no px to spare). No words
  shortened. `RT.ShortRaids(ev)` ("Hyjal +1", shared with RaidWords),
  `RT.RecordWords(rec, checking)`, `RT.TotalTipLines(r)` (Totals had no
  hover). A right-aligned header's sort arrow needs title + 12 px ≤ width.
  Pictures raids-attendance, raids-totals. TESTING 260–261.
  **Raid header (v0.19.8, from the 22 Dec chat; owner: "no text may ever be cut off"):** the
  officers' `keyChips` + `officerLabel` moved from the date line to the
  "Your answer" row (`RT.CHIPS_Y` = `SIGN_Y` - xs - chip height; buttons
  still at `SIGN_Y` 66), so `RT.sub` has all of `RT.RIGHT_W`. A moved raid
  (up to 592 px, Normal has 454) puts "Moved from …" in `RT.movedText` below
  it when `W.TextWidth` says one line is too short (then no gap under the
  title). Don't anchor texts TOPLEFT + RIGHT here: it pins the height. Test
  stub remembers anchors (`f.anchors`); `tests/v0198_raid_header_spec.lua`
  works out rectangles and checks cut and overlap at all three widths.
  Preview `moved=1`. TESTING 262–263.
- **v0.19.7 (released 28 Dec on `main`, owner: "Release v0.19.6", renumbered because another chat had just released that number; owner, 28 Dec: "Plopparn isn't actually a tank, I
  don't know why he's showing as tank. He's feral - DPS."):** three causes.
  `ROLE_GUESS.DRUID` Feral was TANK → DPS (never guess a tank).
  `Board:SignUp(id, status, role, guess)`: a guess (MyRole's 2nd result) is
  sent as `r = nil` and not saved in `SK.DB.raidRole`, unless
  `settings.share.gear` is false (talents hidden); `LineUp` guesses it,
  greyed. `InviteOrder` rolesOf: with a planner main, signing up as TANK adds
  no backup tank (only Tank: Off does); Healer/DPS still do. Old sign-ups
  and `raidRole` keep a baked-in TANK: can't be told from a pick, so the
  player picks DPS on each raid. Tests `tests/v0197_feral_spec.lua`.
  TESTING 250–252.
- **v0.19.6 (released 28 Dec on `main`, owner: "Release v0.19.6"): attendance catches up both ways** (the OQ gap
  fixed in v0.19.5, now for AQ): `AS:HandleAQ` asks back with our own AQ
  when pure `AS.TheyHaveNewer(store, theirs, now)` (a record we lack, or
  more `s` or a later `u`; future and malformed entries ignored). At most
  once per `AS.ASK_BACK` 600 s per officer via `AS.asked`, which the login
  AQ sets too (unlike the OQ: its answer is still on the way, and records
  are big). Store full (`Att.MAX_RECORDS`): a record last changed before our
  oldest raid's start isn't asked for (`u` is never before `at`, so no wire
  change). Tests `tests/v0196_attendance_ask_back_spec.lua`. TESTING 249.
- **v0.19.5 (released 28 Dec on `main`, owner: "Release v0.19.5"; an officer, 28 Dec, screenshot of the 30 Dec Barrow
  list: "both Dawn and Mazhoka should be higher in the list than Etay"; the
  document now says one of each class in the first 10, a grand total of two
  of each among the first 20):** `IO.Needs(key, runs).stages[i]` = needs of
  the first i groups together (only runs > 1; the last is the table itself);
  `IO.Build` picks and lists stage by stage (`setStage`, `used` counts), so
  "In" seeds and Tentative fill the earliest open stage; `invite.upto` →
  Why "The first 10 need: …"; `invite.offMark` (OFFTANK by a planner "Off")
  → a second line. Mazhoka is only 2nd tank in the first 10 while no DPS
  main signed up has Tank: Off (the officer thinks Joe / Plopparn still have
  an old mark: check their hover). Sync gap fixed: `OS:HandleOQ` asks back
  (`OS.TheyHaveNewer`, `ASK_BACK` 600 s) when the asker holds newer
  entries; before, an officer already online never got them. Tests
  `tests/v0195_first_ten_spec.lua`. TESTING 246–248.
- **v0.19.4 (released 28 Dec on `main`, owner: "Release v0.19.4"; owner, 28 Dec, Groups screenshot: "it would be
  nice to see in the available list who signed up and who clicked
  tentative", then "It should show the status of them in the
  available/bench - that only shows D or H or T?"):** every row on Available
  and Bench has the answer on the right: pure `RT.SideText(r)` ("H  Signed
  up", "T  Tentative", "D  Can't come", "No group" = In without a group, +
  late / away) in `row.stat` (micro); name small, in the space left. Pure
  `RT.ByAnswer(rows…)` orders by answer. (Headings per answer were tried
  first; the owner wanted it on each player.) `RT.GRP_SIDE_W` 220 (was 200),
  gap `SP.s`. Cut-off texts in the same screenshot: `RT.GroupTitle` "Run 2 ·
  Grp 1", shorter `GroupsHint`. In-game text is about 10 % wider than the
  preview's. Tests `tests/v0194_available_status_spec.lua`; pictures
  raids-groups*. TESTING 242.
  Also (owner, 28 Dec: "when clicking invite to raid it should only invite
  those that are in the groups, not benched or available"): bench/available
  never were; `RG.InvitePlan` no longer adds `L.unplaced` (In without a
  group), returns `out, without` and Setup's sentence says how many. Tests in
  `v0110_groups_spec.lua`. TESTING 243.
  Also (owner, 28 Dec: "It should be visible to all members and … updated
  based on the selected raid?"; an officer: "doesn't automatically update
  when I change the raid (the rules are different for 20 man and 10 man"):
  one line-up list for everyone, `RT.lineup` with `RT.INVITE_COLUMNS`
  (`lineupPlain`, `lineupInvite`, `LINEUP_COLUMNS` gone). `RG.PlanFor` is {}
  unless `Board.IsLeadSelf()` (members: signed-up roles, numbers can
  differ; the owner knows). Single raids did recalculate; a night with two
  kept the first one's rules. Now `RT.inviteKeys` chips (share `RT.grpKey`
  with Groups; adding an instance picks it), `RT:PlaceInvite()` (chips,
  Invite order button and text room; run by the list's onSorted), sort reset
  per raid + instance, `IO.NeedsText(key, runs)` first in `RT.InviteTip(inv,
  lead)`, `RT.InviteText` picks a wording that fits; "Other group" has no
  needs. Tests `tests/v0194_invite_order_all_spec.lua`. TESTING 244–245.
- **v0.19.3 (released 28 Dec on `main`, owner: "Release v0.19.3"; owner, 28 Dec: "Add a drop-down option for
  'tier tokens' into the soft reserves section on Loot > Reserves"):**
  `LT.ITEM_KINDS` "tier" (second row), pure `LT.IsTierToken(name)`
  ("Corrupted … of the Warden/Sentinel/Harbinger", the list's English name
  first so any client language works), checked first in `LT.KindOf`. The
  Corrupted … Shards (Barrow) aren't tokens: Other. If a new raid names its
  tokens differently, extend `TIER_SETS`/the pattern. `W.Menu` opts `rows`
  (kind menu shows all its rows). Tests `tests/v0193_tier_tokens_spec.lua`.
  TESTING 241. No new picture (the menu's closed look is the same).
- **v0.19.2 (released 27 Dec on `main`, owner: "Release v0.19.2"; owner, 27 Dec, screenshot of the game's "Need Roll
  - 89 for [item] by Name" lines: "Can we display it like this once the timer
  runs out? If someone soft reserves an item, it should only announce the SR
  rolls and not the MS/OS. If the item is not SR'd then it should only
  announce the MS rolls"):** `LN.ResultMessages` = a message per roll:
  `LN.DecidingRolls(rows)` (everyone with the top row's spec + reserved, so
  the winner is always listed: no reserver rolled MS → MS rolls, no MS rolls
  → OS rolls; my call), `LN.ResultLine` "SR Roll - 106 (86+20) for [Item] by
  Bob" / "MS Roll - 89 …" / "OS Roll - 70 (SR) …", ≤ `RESULTS_SHOWN` 10 then
  "+N more SR rolls for …", tie line with names. `LN.RollShort` and v0.18.49's
  one-line results are gone; AwardText unchanged. `LT.autoLines`: automatic
  lines the game refused go out together on one Next line press (then typed
  in one by one if refused again). TESTING 238–240. The officer guide needs
  the new wording on release if it quotes the results. (v0.19.1 was the Loot
  lists bot's release, 23 Dec.)
- **v0.19.0 (released 22 Dec on `main`, owner: "Release v0.19.0"; all 3 steps of
  `docs/proposals/attendance-and-invites-plan.md`, from the officers' Google
  Doc; owner's answers 22 Dec: Tentative + online "no unless they're in the
  raid"; Guild Bank = full officer powers; voluntary raids "should not give
  bonus points or attendance credit"; rank changes wait two full months):**
  attendance credit = pure `Att.Credit(rec)` (signed y + online at the start
  on that character; signed t also needs `gs`; never gs/Bench/late alone).
  Everything uses it: `Att.Rates(records, players)` (out of all counted
  raids), `Totals.pct`, `Promotion.Check`, the reserve bonus. `AddCheck`
  freezes the sign-up at `at + ON_TIME`; group members no longer count as
  online (`row.otherChar`). `Att.StartSeen(rec)` (`began` ≤ at + ON_TIME):
  in `merge2` a copy that missed the start can only say "late" next to one
  that saw it, and its sign-ups don't win (was: late players marked on time).
  Record field `nc = {v, u, by}` = "Doesn't count" (`Att.NotCounted`,
  `Att:SetCounts`, newest u wins; v0.18 games drop it). AttendanceSync offers
  every stored record (no 90-day cut). **Bonus:** pure `LN.WhoGets(ev, night,
  lock, rec, now)` → where, kind (voluntary / wait / credit / none),
  `LN:NightRows(id)` for End of night, UnsavedNights, SaveNight;
  `R:GrantLocked` grants only on "credit"; locked before the check is over →
  `SK.DB.bonusWaiting[id]`, `R:GrantWaiting` (2 min and 15 min after the
  start, only the lock's own officer, cleared by unlock/undo);
  `R.LockWhere` removed; "none" = no record here: the old rule, by hand at
  End of night only. UI: Attendance opens on **Players** (`Att.PlayerRows`,
  `RT.PLAYER_COLUMNS`, `RT.RateText`; `settings.attPlayers` moves everyone
  there once), `RT.countChip`, `Att.CreditText` on hover. Test helper
  `H.startRaid(SK, W, id, guids)`. Tests
  `tests/v0190_attendance_credit_spec.lua`; pictures raids-players (new),
  raids-attendance, raids-totals, loot-night*, loot-rules. TESTING 222–227.
  All officers should update the same day; the officer guide needs the new
  rules on release.
  **Step 2 (same version; owner, 22 Dec: "Build step 2 first"):**
  `Board.IsLeadRank` + "guild bank(s)". Promotion: `Pr.Check` → covered /
  ready / low; pure `Pr.NextStep(c, m, officer, ranks, move, now)` =
  "promote" (main's rank Trial Raider, ready) / "demote" (Raider, low) / nil
  (any character in an officer rank = never judged); `Pr.Annotate(rows,
  records, now, members, moves)` → rows with a change (`r.promo.next/steps`;
  `todo`, `promoReady`, `NoticeText`, `Pr:Notice` gone; Roster
  `rankChanges`), `Pr.ChangeText/STEP_TEXT/MemberRank`, `Pr:MakeMember`
  (planner status r off, one `Compat.GuildDemote` per press, untested in
  game). `SK.DB.rankMoves[guid]` = a two-press change started here, listed
  while the rank is in between (≤ 7 days). `UI/RankNotice.lua`
  (`SK.RankNotice`, `ShortRoyaltyRankNotice`, `SIZES.rankBox`): box for
  every `IsLeadSelf`, login +200 s / after leaving a raid group, waits out
  combat, instances, raid groups; `SK.DB.rankSeen` = each change once;
  Open list switches /sr officer on. `RN.StepItem(r, menu, anchor)` = the
  Make Raider / Make Member (asks first) items for the planner Status cell
  (words Ready / Low) and `RT.PlayerItems` (Players column Next step).
  `W.PopMenu(…, fit)`, `W.TextWidth/TextHeight/FitBox` handle line breaks,
  `RP.SummaryText(s, short)`. `/sr debug` "Rank changes" line. Tests
  `tests/v0190_rank_changes_spec.lua`; pictures rank-notice (new),
  raids-players, roster-planner*. TESTING 228–231.
  **Step 3 (same version; owner, 22 Dec: "Build step 3 first"):**
  `Core/InviteOrder.lua` (`SK.InviteOrder`, all pure): `IO.COMP` per size,
  `IO.Needs(key, runs)`, `IO.EARLY` 72 h, `IO.Before(a, b, at)` (early,
  tier 0 officer via `r.lead`, time, name, guid), `IO.Build(rows, needs, at,
  plan, seeds)` → list (each `r.invite` = n, picked, spot TANK / OFFTANK /
  HEALER / DPS, late, need, only, reason), missing, full, spots; hardest
  need first (fewest spare candidates), main before backup (`plan[guid].
  tiers`; no main marked = the signed-up role), hybrids don't use up the DPS
  spots pure DPS classes need, one spot per `r.player`, all of "y" before
  "t"; `IO.Why(r)`. `RG.AutoFill(L, key, at, plan)` → moves, result (was
  pct; `RG.TARGETS`, attendance and Raider/Backup status no longer count);
  bench only when full; In without room stays In; `RG:Reset(id, key)`
  (only the differences), `RG.PlanFor`. LineUp rows `lead`, `player`.
  `Board.DefaultRuns` (Attunements `runs = 2` for Barrow; officers' new
  raids and instances added later), `EventSize` = size × runs,
  `Board.SizeText` "2 x 10". UI: `RT.lineup` is `lineupInvite`
  (`RT.INVITE_COLUMNS`, `W.List` opts `pad`, gold `fullRule`) for
  OfficerView, else `lineupPlain`; `RT.inviteText/inviteBtn`,
  `RT.InviteText/InviteTip/InviteKey`; Groups `grpReset`, `RT.FillText`,
  counts on their own line. Tests `tests/v0190_invite_order_spec.lua`;
  pictures raids-invite (new), raids-signed, raids-groups*. TESTING
  232–237. **Next:** the owner's in-game test (TESTING 222–237).
- **22 Dec, Loot lists job (tools only, no addon change, no version):**
  the 19 Dec and 22 Dec scheduled runs failed on one bad answer from a
  site (warcraft.wiki.gg 504, wago.tools timeout). `tools/loot.js` `curl`
  now tries `CURL_TRIES` 3 times (waits `CURL_WAIT` 20 s, 60 s); test at
  the end of `tools/loot.test.js`. GitHub also skips many of the 2-hourly
  scheduled runs (about 3 a day ran): that's GitHub, not us.
- **v0.18.49 (released 21 Dec on `main`, owner: "Release v0.18.49"; owner, 21 Dec, raid chat screenshot: "this is a
  cluster fuck to read and also, why doesn't it link the item when it
  'goes to' or 'nobody reserved it' message"):** pure `LN.ScoreParts(row)`
  (total, detail "86+20 SR" / "SR" / nil), `LN.RollShort(name, row)`
  ("Bob 106 (86+20 SR)"); `LN.ResultMessages(item, rows, nameFn, max)` =
  "[Item] MS: a, b. OS: c." (",+N more", tie line, split at CHAT_MAX with
  no leading ", "); `LN.AwardText` "[Item] goes to Bob (MS 106: 86+20
  SR)." (RollText kept for the History tooltip). LootTab `chatItem(id)` =
  `HO.ChatItem` (game link, else "[Name]") for StartText, PostText,
  results, Award and Disenchant lines. Owner's v0.17.0 "+ 0 shown" dropped.
  Tests `tests/v0170_rolls_spec.lua` (+ link stub). TESTING 220.
  Also (owner: "make the MS > OS > Pass on the pop-up more obvious. Show me
  the design first", picked A of A/B/C): `UI/RollBar.lua` box
  `S.rollBar` 520×112, `S.rollIcon` 36, item row on top ("8 s left" right),
  `Bar.BigButton(f, kind, look, subColor)` = W.Button (fixed width,
  `S.rollButton` 44, label role strong) + `b.sub` (micro): Main spec
  primary, Off spec new look `outline` (border text), Pass `muted`
  (Widgets BUTTON_LOOK); pure `Bar.ButtonSub(kind, points)`,
  `Bar.ButtonWidths(inner, gap)` (`MS_SHARE` 1.35), `Bar.Fit(f)` (replaces
  W.FitBox here); `Bar.LeftText` "n s left"; `info.points`. Tests
  `tests/v01849_rollbar_spec.lua`; picture `loot-rollbar.png`. TESTING 221.
- **v0.18.48 (released 21 Dec on `main`, owner: "Release v0.18.48"; owner, 21 Dec: "in raid environment, you have
  4 hours to trade, so they're not soulbound straight away - but they
  won't loot straight to bags for the loot master"):** `HO.ViaBags(bind,
  inRaid)`: 0/2/3 always to my bags; inside a raid instance
  (`Compat.InRaidInstance` = IsInInstance kind "raid") also 1 (BoP,
  `HO.RAID_TRADEABLE_BIND`) and nil (not cached); 4 quest and 7–9
  account still straight to the winner; dungeons unchanged. v0.18.47 was
  the Loot lists bot's release. Tests at the end of
  `tests/v0170_handout_spec.lua`. TESTING 219.
- **v0.18.46 (released 21 Dec on `main`, owner: "Release v0.18.46"; owner, 21 Dec: "why does it say 20 ppl for BD
  last week when we had to take 2 pugs?", "weren't we 19 ppl last hyjal?
  Since we pugged the warlock", then "do both" = rename Came + count the
  raid group):** v2 records may carry `gs = { [guid] = "s"|"l" }` (guild
  members seen in the checking officer's raid group) and `pn = { [name] =
  true }` (pugs, ≤ `Att.MAX_PUGS` 40, no "|"); `validV2` checks both,
  `Att.Copy`/`merge2` carry and union them (older clients drop them).
  Pure `Att.ReadGroup(raidMembers, members, signups, groupOf, resolve)`
  (alt → the linked character that signed up via `Absences.Players`; nil
  when not in a raid or fewer than `GROUP_SHARE` 0.5 of its guild members
  signed up for this raid = another raid's group), `Att.AddCheck(…,
  group)`, rows `inGroup` (nil = no group data) and `noSignup` rows (in
  the group, not signed: full/late, count in Totals), `Att.GroupCounts`
  {has, online, guild, pugs, total, notIn, noSignup, pugNames}.
  `Att.lastGroupWhy` → `/sr debug` "Attendance raid group". Attendance
  rule unchanged (a Can't come who's online still reads On time; kept on
  purpose, v0.14.0 test). UI: `RT.RECORD_COLUMNS` Date ("11 Dec") /
  Raid / Online / Group, records tooltip `RT.GroupLines`; people columns
  Name / Signed up / Result / Group (`RT.GroupCell` yes/Bench/no/–,
  replaces the Bench column) / Changed; `RecordingText` adds "in the
  group: N (n pugs)". Tests `tests/v01846_attendance_group_spec.lua`;
  picture `raids-attendance.png`. TESTING 217–218.
- **v0.18.45 (released 21 Dec on `main`, owner: "Release v0.18.45"; owner, 20 Dec, Totals screenshot: "how can
  someone have signed for 3 raids … turned up to 1, but not have another
  reason in the other columns for why?"):** `Att.Totals` already counted
  `maybe` (Tentative, not online) and `declined` (Can't come); only the
  columns were missing. `RT.TOTAL_COLUMNS` adds Tentative / Can't come
  after No-show (narrower widths; Name 100 at Normal, the extra goes to
  it; Attended takes the rest of `BASE_CONTENT_W`). Removed sign-ups were
  already left out (`Att.Counted`, v0.16.4). Tests
  `tests/v01845_attendance_columns_spec.lua`; picture `raids-totals.png`.
  TESTING 216.
- **v0.18.44 (released 20 Dec on `main`, owner: "Release v0.18.44"; owner, 20 Dec: "For someone it says what
  the raids are tomorrow and Tuesday, but, for me - it's displaying as TBD.
  They can also see the groups, I can't."):** cause found in the code (the
  owner hasn't confirmed which raid's maker lost the rank): `MergeEvent`
  needed BOTH `by` (maker) and `eb` (editor) to be lead rank now, so once
  a raid's maker was demoted or left, every officer's later change
  (SetRaids, Reschedule, cancel…) was refused in every game but the
  editor's own (local CanManage only checks the editor). Slots were
  already accepted (MayManage checks `s.by`), hidden behind the TBD night.
  Now `officerEdit` (eb ≠ by and isLead(eb)) is taken whoever made it,
  raids and groups alike, and skips the member-group cap. Still refused:
  an edit whose eb lost the rank (security_spec: a member's forged
  cancel), and a raid with no other editor whose maker lost it. Older
  clients keep refusing. Digest unchanged (u differs), so the 15-min
  re-check heals it. Tests `tests/v01844_officer_edit_spec.lua`. TESTING 215.
- **v0.18.40 (released 17 Dec on `main`, owner: "push"; owner, 17 Dec: "Everyone's names are all
  over the place in the soft reserves … Sorting by name instead?"):** Loot
  → Reserves Who reserved what sorts by player: pure `LT.WhoByPlayer`
  (name, guid, item name, id), `LT.WhoByItem` (the old order), `LT.WhoByPoints`
  are the three columns' sorts (`whoList.sortCol` 1 at build; a header
  click persists across refreshes, RefreshReserves no longer sorts).
  `LT.MarkRepeats(rows, byPlayer)` sets `repeatName` (name cell blank; the
  top visible row shows it dim). `W.List` opts gain `onSorted(items, col)`
  and `update(row, item, shown)`. Tests `tests/v01840_who_by_player_spec.lua`.
  TESTING 214. Picture `loot.png` (preview: players with two reserves).
- **v0.18.37 (released 15 Dec on `main`, owner: "push"; owner,
  15 Dec: "Create a new feature where you can reschedule a calendar event
  that's already available"):** event field `mv` = start time before the
  last move (`ValidEvent` finite; MergeEvent copies it and adopts it at
  equal u like ru/vo/ns; RaidSync RB carries it, HandleRB answers a copy
  without it; Digest "M<mv>"). Older clients take the new `at`, drop `mv`.
  Pure `Board.ShiftStart(from, to, other)` (days moved + new time of day),
  `Board.CanMove(ev, at, now)` (not cancelled, not started, at ≥ now, ≤
  AHEAD), `Board:Reschedule(id, at, series)` (CanManage; series = the rest
  of the series shifted, all checked first; sets mv/at/eb/u),
  `Board.MovedText(ev)`, `Board.MovedNotice(ev, oldAt, su, now)` →
  `RS:TellMoved` prints for my y/t sign-up. `Abs.DeclineClashes` also
  answers Can't come when `e.mv` and my y/t sign-up is older than `e.u`.
  UI: ··· `RT.MoveItems(ev, later, now)` → `RT:StartMove(id, series)`
  (`RT.moving` {id, series}, `RT.moveMinutes`, Calendar on its month, day
  box on its day); `RT:DrawMove` (label, `box.time` with `RT.TimeItems
  (extra)`, `RT.MoveWhat`, `box.moveBtn` → `RT:DoMove(dayAt)`,
  `box.stopMove` → `RT:StopMove`); leaving the Calendar clears it; sub
  line and `EventTipLines`/calendar tips show moved. Tests
  `tests/v01837_reschedule_spec.lua`; picture `raids-calendar-move.png`
  (preview `moving=1`). TESTING 212–213.
- **v0.18.36 (released 14 Dec on `main`, owner: "push"; owner, 14 Dec: "yes add them
  obviously" to the raid re-check and deleting kicked players' raid
  data):** `RS:Recheck(gap)` = `SendDigest` unless `Sync:IsPaused` or the
  last digest was under `RS.RECHECK_GAP` 300 s ago; ticker every
  `RS.RECHECK_EVERY` 900 s, and `RS.RECHECK_WAIT` 5 s after
  PLAYER_REGEN_ENABLED / PLAYER_ENTERING_WORLD (debounce "raidrecheck",
  only once the first digest went). Pure `Board.PruneLeft(board, guild)`
  deletes signups/places/slots of guids not `StillMember` (0 with no
  roster members), run in `SendDigest` once `Identity.loaded`; stats
  `rechecks`, `prunedLeft`, `/sr debug` line. Tests
  `tests/v01836_raid_recheck_spec.lua`. TESTING 209–210.
  Also (owner, 14 Dec: the GM got "Bonus not saved" for a raid he was only
  in; "only appears for the officer who ran loot … generally 'loot master'
  rank - Nuhra"): `night.ran` set by `LN:Start`, `LN:Award` and `R:Lock`
  (lock, not unlock); pure `LN.RanLoot(night, lock, me)` (ran, timer, a win,
  or lock.by == me for older nights); `LN:UnsavedNights(skipID, ranOnly)`,
  BonusReminder passes ranOnly; LootTab's End of night still lists all.
  Tests at the end of `tests/v01817_fresh_bonus_spec.lua`. TESTING 211.
- **v0.18.35 (released 14 Dec on `main`, owner: "push"; owner, 14 Dec: "someone on the newest
  version is still seeing people we've removed from the roster a while
  back", "Quashy was removed from the guild but is still showing"):** a
  sign-up accepted while they were a member stayed stored. Pure
  `Board.StillMember(guild, guid)` (in `guild.members`, no `leftAt`; nil
  guild = true). `Board.LineUp` skips others (so Groups/Layout, Auto-fill,
  Discord/bot text follow); `Board.Counts(board, id, guild)` (RaidsTab
  list, Overview next raid pass the guild). Stored sign-ups untouched (no
  sync change; rejoining brings them back). Tests
  `tests/v01835_left_signups_spec.lua`. TESTING 208.
- **v0.18.34 (released 14 Dec on `main`, owner: "push"; owner, 14 Dec, screenshot: Key to the
  Kingdom still in "Your reserves (2 of 2)" after Onyxia went to 0: "This
  should remove any SRs that are already there if we change the reserves
  to 0 for that raid"):** pure `R.TrimToLimits(items, allowed, limits)` →
  kept, dropped (order reserved, same as PicksOf; items off the list kept).
  `R:MyPicks` applies it. `R:TrimMine()` (my logged-in character only;
  raids with `at + 8 h > now`, not cancelled, not locked, not
  `ReservesOff`) sends the kept list via SetPicksFor and prints per item;
  run `R.TRIM_DELAY` 3 s after RESERVES_UPDATED / RAIDS_UPDATED
  (debounce "trimpicks") and 40 s after login. Tests
  `tests/v01834_trim_reserves_spec.lua`. TESTING 206.
  Also (owner: "Codex's and books, grimoires, tomes etcetc should be
  removed from the loot list. Only BoEs from trash and raid boss drops"):
  class spell books = item class 9 subclass 0. tools/loot.js
  `isSpellBook(row, name, slot)` (Forever's Item row, else name
  Book/Codex/Grimoire/Tome/Tablet/Libram with no slot) and
  `dropSpellBooks(got, forever)` after fromPage and softresList (not
  reported as "no longer on the list"); in game `R.IsSpellBook(id)`
  (`Compat.ItemEquipInfo` class, else `R.BOOK_NAME` patterns when the look
  has no slot) filters `R.LootList` (so learned drops and kind l too).
  Lists 14 Dec: Barrow 66, Hyjal 210, Ony 26, UBRS 81. TESTING 207.
- **v0.18.33 (released 13 Dec on `main`, owner: "push"; owner, 13 Dec: "Make it so I can go to 0
  on soft reserves in the rules tab"):** kind p `n` may be 0
  (`R.ValidEntry`, Rules stepper `math.max(0, …)`, card note "0 = no
  reserves there"); `R.EventLimits` gives 0 for that key, so OverLimit
  refuses ("allows 0 reserves"), `EventPicks` 0 = no reminder (have <
  limit fails), LootTab `LT.NO_PICKS_TEXT` + Reserve this disabled, Raids
  `reserveBtn` hidden when EventPicks is 0. Older clients reject n = 0
  ("bad setting") and keep the old number. Tests
  `tests/v01833_zero_reserves_spec.lua` (+ v090 "officers set how many"
  now refuses -1). TESTING 205. Also: v0.18.32's GitHub release first
  failed (CurseForge upload fine): the packager posts the whole
  CHANGELOG.md as notes and it passed GitHub's 125,000-character limit;
  release.yml step "Shorten the release notes" keeps the newest 15 `## `
  sections in the build's copy (fix pushed straight to main, which re-ran
  the v0.18.32 build: CurseForge may hold v0.18.32 twice).
- **v0.18.32 (released 13 Dec on `main`, owner: "push"; owner, 13 Dec: "they want points to be
  added straight away, not at end of night", then "just change it to be as
  soon as the reserves are locked"):** `R:Lock` (not unlocking) calls
  `R:GrantLocked(raidID)`: grants = `R.NightGrants(PicksOf(…, EventLimits,
  EventLootSet), R.LockWhere(lock, night.seen), night.won)` minus
  `R.Granted(store, st, raidID)` (copies per player/item from non-undone n
  entries of that raid) via pure `R.NewGrants` → one kind n entry
  (`R:Night`), sets `night.saved` so `LN:SaveNight` refuses ("already
  saved"). `R.LockWhere`: lock.b (bench/offline), else in lock.s or seen =
  "raid". Relock never pays twice; `R:SetPicksFor` by an officer on a
  locked night grants the new item (the old item's bonus stays). A night
  never locked still saves at End of night. LootTab lockBtn tooltip and
  endSum "Added at the lock." Then (owner: "yes" to unlock taking it back):
  `R:Lock(id, true)` → `R:TakeBackNight(id)` undoes every
  `R.NightEntries(store, st, id)` (kind n, not undone) with
  `R.UNLOCK_REASON` and clears `night.saved`, so relock grants fresh (a
  swap while unlocked never keeps two bonuses). Owner: same item twice
  shows "×2": pure `LT.TimesText(n)`, Who reserved what one row per
  player+item with `copies` (item cell "×n"), `LT.WhoItems` "Change one
  to …" / "Remove one of the n", `LN.PostText` reservers' `count`
  (`LT:Reservers` passes it), `RV.ChangedText` groups; the tooltip and
  `LT.PicksText` already did. Tests `tests/v01832_bonus_at_lock_spec.lua`
  (+ v090 "saves the bonus once" updated). TESTING 203–204.
- **v0.18.31 (released 13 Dec on `main`, owner: "push"; owner, 13 Dec: "add a filter to the soft
  reserves so we can choose e.g. Barrow Deeps or Onyxia and choose
  reserves on that specifically"):** Loot → Reserves `LT.instMenu`
  (W.Menu, `LT.INST_W` 220, right of `raidMenu`, shown only when
  `#Board.Keys(ev) > 1`), choice `LT.resInst` (session). Pure
  `LT.InstanceItems(keys, loot, inList, nameFn)` ("All instances (n)",
  "Onyxia's Lair (n)"), `LT.ResInst(keys, chosen)` ("all" unless one of
  several keys), `LT.UsedIn(mine, set, key)` (counted like R.OverLimit,
  via `R.EventLootSet`); `LT.InList(st)` (key, item → on that instance's
  `R.LootList`; an item on two lists shows under both). RefreshReserves
  filters the item list and Who reserved what; with an instance chosen
  `resNote` "Onyxia: 1 of 1 reserved." and Reserve this disabled once
  full. Tests `tests/v01831_instance_filter_spec.lua`. TESTING 202. No new
  picture (loot.png's night has one instance).
- **v0.18.30 (released 13 Dec on `main`, owner: "push"; owner, 13 Dec: "loot > points - why can't
  I just type someone's name in and select rather than only having a
  drop-down list?"):** `W.Menu` opts `search = true` (+ `searchHint`): an
  EditBox at the top of the open menu (`pop.search`, focused on Open,
  cleared each Open), rows below it filtered by pure `W.MenuMatch(items,
  query)` (every word, plain find, any case); Enter = `b:PickFirst()`,
  Escape closes; `b:Search(text)` for tests; `pop.count` = rows matching.
  `pop.search/query/count` are set at creation (the stub returns a
  function for unset fields). Used by the Points form's fWho/fItem/fWho2/
  fItem2. Tests `tests/v01830_menu_search_spec.lua`. TESTING 200.
  Also (owner's History screenshot, 13 Dec: "super messy, just including
  all my UBRS runs … should only do it for our raid events"):
  `LN:OnLootOpened` learns drops (kind l) only when not
  `Board.IsGroup(ev)` (dungeon and members' groups still roll);
  `LT.HistoryRows` hides kind l with `Board.IsDungeonKey(e.raid)` unless
  searching (they stay on UBRS's list). TESTING 201. Also told
  Nuhra (13 Dec): a reserve counts only for its own night: rolling on
  week 1's item in week 2 without reserving it = no SR, no points added,
  loses to anyone who reserved it; winning it still resets that item's
  points; its points stay if it's not won.
- **v0.18.29 (released 13 Dec on `main`, owner: "push"; Nuhra (officer), 13 Dec:
  "Give me the option as officer to remove/change someone's SR"):** picks
  may carry `b` = the officer who changed them (`ValidPick`: guid;
  `MergePick` keeps b only when `ctx.officer`, i.e. the sender is lead
  rank). `R.PicksOf` with a lock: a live pick with `b` and `u > lock.u`
  replaces the lock copy (no new lock needed: locks travel only on GUILD,
  paused inside instances; picks reach the group via LP). `R:SetMyPicks` =
  `R:SetPicksFor(raidID, me, items)`; SetPicksFor: others' only for
  `CanLead`, same limit/list/off checks, officer's u ≥ lock.u + 1 and b =
  me (also on their own). Pure `R.ChangePick(items, itemID, to)` (first
  copy), `R.PickBy(store, raidID, g)` (b when ≠ g). ReserveSync sends `b`
  (GUILD and group LP); `RV:TellChanged` prints `RV.ChangedText(officer,
  char, raid, items, nameFn)` when one of my account's picks arrives
  changed by someone else. UI: Who reserved what rows (officers) click →
  `LT:OpenWhoMenu` (`LT.whoMenu` W.PopMenu, width from `LT.whoProbe`),
  pure `LT.WhoItems(r, selected, nameFn)` (Change to <left item> / Remove
  this reserve / Remove all of Name's reserves / Open their character),
  `LT.WhoChange(r, act, to)`, `LT:ChangeReserve`; rows carry `list` and
  `by` ("Changed by" tooltip, `LT.WHO_HINT`); mine line "changed by Name".
  Tests `tests/v01829_officer_reserves_spec.lua`. TESTING 197–198. No new
  picture (a click menu).
  Also (owner, 13 Dec: a Barrow + Onyxia event "only giving 1 SR"):
  reverses v0.14.0's "largest limit": `R.EventLimits(st, ev)` = {key = n}
  (0s when off), `R.EventPicks` = their sum; `R.EventLootSet` values = the
  instance key (first instance listing the item); `R.PicksOf(…, limit)`
  takes a number (old) or the limits table (counts per allowed[i] key);
  every caller passes `R.EventLimits`. Pure `R.OverLimit(items, allowed,
  limits)` → SetPicksFor refuses "<Raid> allows n reserve(s)". Pure
  `LT.LimitText(limits, keys)` "1 Barrow + 1 Onyxia" in the Who label.
  `/sr debug` Tonight line uses them. TESTING 199.
  Also explained to Nuhra (13 Dec) the officer's night: open list = each
  raid's reserves, big list = points; Lock → roll (points of tonight's
  reserved item on MS) → Award resets → End of night → Save the bonus.
  And to the owner: Gargul's roll window only reaches Gargul users; the
  window non-users saw is the game's own Need/Greed (group loot or Request
  Roll), which can't carry our points.
- **v0.18.28 (released 13 Dec on `main`, owner: "push"; owner, 13 Dec: "is there a bug? /sr does
  nothing", and "Recheck all of the items again for the soft reserve";
  then: "/sr wasn't actually broken I don't think, I just needed to reload
  UI"):** kept as hardening; cause then (stub: `/sr` opens the window; the v0.18.27 zip is complete,
  syntax-checks and matches the branch; no new Forever build since 9 Dec,
  so the TOC isn't out of date). Handled the two likely causes:
  `Commands.Slash` (registered handler) pcalls `Commands.Run` and prints
  "That command hit an error: …" (`Commands.ShortError`, path stripped,
  `|` escaped, ≤ 160) + `SK:RecordError`; `Commands:OnLogin` → after
  `SLASH_CHECK` 8 s `Commands:CheckSlash()`: `Compat.SlashOwners(cmd,
  mine)` (walks `_G` for other SLASH_<KEY>n), `Compat.IsSecureSlash`
  (IsSecureCmd, the game's protected commands win), `Compat.KeepSlash
  ("/sr", fn, onTaken)` = hooksecurefunc on `ChatFrameUtil.
  ImportAllListsToHash` (ChatFrameEditBox.lua calls it as you type; it
  fills the global `hash_SlashCmdList` in pairs order) putting our handler
  back on "/SR" (`Compat.slash` {hooked, taken}); first take-back prints
  `Commands.TakenText(others)` once. `/sr debug` `Commands.SlashLine()`.
  We take /sr from another addon on purpose (it's the guild's command);
  /sk clashes are only reported. Loot lists: tools/loot.js run 13 Dec = no
  change (softres.it Barrow 69, Hyjal 195, Ony 28: the bot released them as
  **v0.18.26 and v0.18.27 on 12 Dec**, its pushes don't run Tests); loot.yml
  now loads Data/Loot.lua in lua5.1 before committing. The v0183 publish
  test advances an hour between PublishBundled calls (over 300 bundled
  items hit `R.MAX_FUTURE`). Tests `tests/v01828_slash_spec.lua`. TESTING 195.
  Also (owner's screenshot: "item 16914", "item 16939" in Who reserved
  what): Classic T2 helms shared as kind l `AUTO_REASON` by officers'
  v0.18.3–21 addons stayed in `st.loot.ony` after v0.18.22's softres list.
  Pure `R.ToRetire(store, st, data, keys, max)` (AUTO entries, not undone,
  raid list status "forever" and non-empty, item not in it) →
  `R:PublishBundled` adds `{k="x", x=id, r=R.RETIRE_REASON}` (same
  MAX_PASTE budget); `LT.HistoryRows` hides those undos unless searching.
  `SK.Data.LOOT_OLD` (tools/loot.js `parseLooks/currentLooks/goneLooks`,
  render keeps looks of items on no list; seeded from git history: the 9
  Classic Ony T2 helms); `R.ItemLook` falls back to it (`old = true`,
  `listed = false`), LootTab tooltip says so. Tests
  `tests/v01828_old_items_spec.lua`, `tools/loot.test.js`. TESTING 196.
- **v0.18.25 (released 11 Dec on `main`, owner: "Check through and then push when you're happy"; owner, 11 Dec, after the first raid
  night: "the 'loot everything to bags' was missing from the menu"; the
  looter had the latest version, rank "Loot Master", raid group, switch
  on, and "Roll with Short Royalty" was missing too):**
  cause unknown (the hook matches Forever's GroupLootFrame.lua, LootFrame.lua
  and Blizzard_Menu proxies, rechecked against the forever branch of 9 Dec;
  best guess: a secret/unreadable item link, or the hook not installed);
  `LN:OnLogin` now hooks Alt-click in its own SK:Safe and `LN:HookMenu`
  retries on LOOT_OPENED if the first try failed. It needed LM.On + raid group + lead rank + a readable,
  non-secret item link. Now `Compat.OnMasterLootMenu` calls fn with id
  nil when the link is missing/secret (`Compat.lootMenu` {opened, at,
  link}); `LN:OnLogin` adds Take all whenever `LM.On()` (popup = master
  looter, so no rank/raid/link check); Roll entry unchanged. `LN.menuLast`
  {roll, take} = why. `Compat.LootItems(true)` adds `{slot}` for item slots
  without a readable link (`GetLootSlotType` 1, Enum.LootSlotType.Item);
  `HO.TakeAllPlan` keeps any slot; `HO:TakeAll` prints when the plan is
  empty. Backups: `LW` `f.take` "Take all" (pure `LW.CanTake(lmOn, mode,
  count)`, refresh on LOOT_OPENED/CLOSED/SLOT_CLEARED, `f.rowY`) and
  `/sr takeall`. `/sr debug` "Master-loot popup (v0.18.25)" line. Stub
  `GetLootSlotType`, `W.loot[i].unread`. Tests
  `tests/v01825_take_all_spec.lua` (+2 older tests updated). TESTING 194.
- **v0.18.24 (released 10 Dec on `main`, owner: "push"; owner, 10 Dec: "on the SR, maybe we need to
  split out into people being able to filter to ring, cloth, mail, etc"):**
  Loot → Reserves `LT.kindMenu` (W.Menu, `LT.KIND_W` 140, right of the
  search box, which is now LEFT_W − KIND_W − SP.s, placeholder "Search
  name, slot, ID"). `LT.ITEM_KINDS` (all, cloth, leather, mail, plate,
  ring, neck, back "Cloaks", trinket, weapon, offhand "Off-hand", relic,
  other); pure `LT.ItemKind(look, equipLoc, classID, subClassID)` (look's
  slot/type from LOOT_ITEMS, else the game's `Compat.ItemEquipInfo` via
  `LT.EQUIP_SLOT` / `LT.ARMOUR_TYPE`; Back before Cloth; Off Hand + a
  weapon type = weapon, Shield/Held In Off-hand = offhand), `LT.KindOf(id)`,
  pure `LT.KindItems(ids, kindFn)` (All + kinds present with counts),
  `LT.ResKind()` = `settings.reserveKind` (saved). Labels kept short
  because buttons are upper case. Tests `tests/v01824_reserve_kinds_spec.lua`;
  picture `loot.png`. TESTING 192.
  Also (owner: "if I shift-click an item into chat it should link it as
  well"): `W.List` rows on Shift + LeftButton call `W.LinkItem(id)` instead
  of onClick (id = `opts.linkItem(data)` or pure `W.RowItem(data)`: `item`
  number or a History row's `e.i`). `W.LinkItem`: `Compat.ItemLink` →
  `Compat.InsertChatLink` (ChatFrameUtil.InsertLink, verified in Forever's
  ChatFrameUtilOverrides.lua; false with no chat box open → `OpenChat`);
  not loaded → `RequestItem`, retry `LINK_TRIES` 4 × `LINK_WAIT` 0.5 s,
  then `W.PlainItem` "[Name]". Stub `ChatFrameUtil.InsertLink` uses
  `W.chatBoxOpen`. Tests `tests/v01824_shift_link_spec.lua`. TESTING 193.
  Unknown: whether Forever links held-back raid items (not in its data).
- **v0.18.23 (released 10 Dec on `main`, owner: "push"; owner, 10 Dec: "we maybe want to pause SR
  for the first few raids. can we add a toggle for SR for each raid?"):**
  event field `ns = true` = soft reserves off (missing = on; `ValidEvent`
  accepts only true). `Board.ReservesOff(ev)`, `RESERVES_OFF_TEXT`,
  `Board:SetReserves(id, on, series)` (lead + CanManage, not `g` alt runs;
  members' UBRS groups can be switched by officers). Sync like `vo`:
  MergeEvent at equal u adopts ns, stored copy and RB carry it, `Digest`
  adds "N", HandleRB answers a copy without it. `R.EventPicks` returns 0
  when off, so `PicksOf` is empty everywhere (no SR in rolls, no grants,
  no reserve pop-up since `have < limit` fails); `R:SetMyPicks` refuses
  items ("soft reserves are off for this raid"), clearing still works;
  stored picks stay and count again when turned back on. Wins still
  record as before (a win resets that item's points). UI: ··· menu
  `RT.ReserveItems(ev, later)` → `RT:SetSR`, `RT.KindText` adds "SR off",
  `EventTipLines` line, raid `reserveBtn` hidden, LootTab RefreshReserves
  says so. No day-box chip (turn it off after making the raid). Tests
  `tests/v01823_sr_toggle_spec.lua`. TESTING 191. No new picture.
- **v0.18.22 (released 10 Dec on `main`, owner: "release"; owner, 10 Dec: "softres.it has been updated
  with the new loot from Forever raids", then: softres.it's owner "already
  said yes" (a friend's guild)): loot lists from softres.it.** Its Terms of
  Service otherwise forbid copying, so this is by **permission only**; no
  other use of the site. `tools/loot.js`: RAIDS `softres` (raid name on the
  site) and `fallback` pages; order = wiki Forever `pages` → softres.it →
  `fallback` (Classic / TBC Hyjal) → search. `SOFTRES` = public raid page
  `softres.it/raid/mbk5VMEe` (env `SOFTRES_RAID`), one request per run,
  pure `softresInstances(html)` (Inertia `data-page` →
  `props.raid.instances[].items` {id, name, quality, slot, from}; reserves
  never read; the HTML file is deleted after reading). `foreverItems()`
  also reads wago's **Item** table (`itemTable`: InventoryType, ClassID,
  SubclassID, IconFileDataID; it holds items ItemSparse holds back). Pure
  `softresList(raidName, items, forever)`: ItemSparse name differs → left
  out + problem; not in Item → kept + problem; slot ≠ InventoryType
  (`sameSlot`, Shield = Off Hand) → kept + problem; look = name, q, icon =
  **file ID number**, slot from `INV_SLOT`, type `typeOf` (enums from
  ItemConstantsDocumentation.lua), status "forever", source "softres.it".
  `R.ItemLook`: a number icon is used as is. Lists 10 Dec (build
  1.60.1.71346): Hyjal 169, Barrow 64, Ony 27 (Forever's: Corrupted Helm
  tokens etc.; Stormrage Cover and other Classic T2 helms gone), 0 problems;
  223 of 343 looks have an icon (new items with IconFileDataID 0 have none).
  PublishBundled now takes 3 logins (MAX_PASTE 150). Reserve pop-ups return
  for mandatory Barrow/Hyjal raids. Tests `tools/loot.test.js` (softres),
  older specs blank `SK.Data.LOOT.barrow/hyjal.items` where they need an
  empty raid; v0141 uses Eye of Rend (12587) and Bandalar's Grasp (278209).
  TESTING 190. Unverified in game: numeric icons (`|T<fileID>:…|t`).
- **v0.18.21 (released 10 Dec on `main`, owner: "push"; owner, 10 Dec: "The warnings about signing
  etc are a bit much … only the mandatory weekly raids get those pop-ups
  and everything else just shows voluntary, come if you want"):** event
  field `vo = true` = voluntary (missing = mandatory, so older raids stay
  mandatory; `ValidEvent` accepts only true). `Board.IsVoluntary(ev)` (vo
  or `IsGroup`: dungeon and members' groups always voluntary),
  `IsMandatory`, `VOLUNTARY_TEXT/MANDATORY_TEXT`. `Board:Create(keys, at,
  sr, title, vo)` / `CreateSeries(…, vo)` (lead rank only),
  `Board:SetVoluntary(id, vo, series)` (lead + CanManage, not groups).
  Sync like `ru`: RB carries vo, `MergeEvent` at equal u adopts vo/ru
  ours lacks, `Digest` adds "V", HandleRB answers a stripped copy.
  Voluntary skipped by `SR.Pick`, `Rem.Pick` (so UBRS groups lost the
  reserve pop-up), `NoAnswerRows`, `Att.EventsNow` (attendance + Raider
  check) and the planner's clash days. UI: `RT.KindText` in the detail
  sub line, `RT.MineText(…, vo)`, Raids list " vol", `EventTipLines`,
  calendar dim until answered, day box `box.kinds` chips (officers,
  `settings.newRaid.vo`, `RT.FormWhat(keys, officer, vo)`), ··· menu
  `RT.KindItems(ev, later)` → `RT:SetKind`. Tests
  `tests/v01821_voluntary_spec.lua`; pictures raids-calendar-day,
  raids-signed, raids-multi. TESTING 189.
- **v0.18.20 (released 9 Dec on `main`, owner: "push"; owner, 9 Dec, screenshot "Raid today: UBRS,
  18:00 / Nothing reserved yet" 2.5 h after the run ended):** `Rem.Pick`'s
  "day" kind (both signed-up raid day and in tonight's raid group) only
  while `now < ev.at` (was until `ev.at + LN.AFTER` 8 h). Test in the
  reminder block of `tests/v090_lootnight_spec.lua` (the v0.18.18 test
  now plays 20 min, not 3 h). TESTING 188.
- **v0.18.19 (released 9 Dec on `main`, owner: "push to main"; owner, 9 Dec: "only works for people in the
  Short Royalty guild? We have had to kick some people and are worried
  about them seeing everything", then "Do it"):** a character that left
  its guild forgets that guild's saved data. `SK.DB.charGuild[guid]` = the
  guild key it was last in the roster of (set in `Identity:ReadRoster`
  when we're in the entries), false = confirmed in no guild. Pure
  `DBM.OthersIn(g, key, account, charGuild, me)` (another account
  character last seen in it, or never checked and still in its saved
  roster without leftAt) and `DBM.LeftGuilds(guilds, account, charGuild,
  me, roster)` (only buckets with `members[me]`, never the current key,
  never the same guild under another key = the AdoptRenamedGuild test
  without me); `DBM:Forget(me, where, roster)` deletes them, prints "You're
  no longer in X …" (`DBM.GuildLabel`), fires GUILD_DATA_FORGOTTEN; with no
  bucket left and `where == false` also clears feed, lootNight, lootRules,
  tradeSeen/Hidden, words.witness/guildDays. `Identity:CheckLeft()`: no
  guild in every check for `LEFT_AFTER` 120 s (every `LEFT_EVERY` 30 s; one
  chain), run `LEFT_FIRST` 20 s after login, on PLAYER_GUILD_UPDATE and
  when UpdateGuildKey confirms no guild. Joining another guild forgets the
  old one when the new roster arrives (after AdoptRenamedGuild, so renames
  keep data). Only works on this version and later; can't reach kept
  copies (told the owner). Restricting the addon to the guild name was
  not done: other guilds only ever see their own data. Tests
  `tests/v01819_left_guild_spec.lua`; rename_spec's "different guild"
  case now expects the old bucket gone. TESTING 186–187.
- **v0.18.18 (released 9 Dec on `main`, owner: "push"; owner, 9 Dec: "I keep getting push
  notifications on the pop-up to reserve … get rid of it, only on a login
  per day"):** `UI/ReserveReminder.lua` shows a box only from
  `Check("login")` (`Rem.LOGIN_DELAY` 40 s after login), at most once a
  day per account (`SK.DB.reserveRemindDay` = `Rem.Today(now)` local
  date, set when a box shows). Gone: the 60 s ticker, `Rem.REPEAT`/
  `shownAt` (raid day every 30 min), the GROUP_ROSTER_UPDATE "joined"
  check. A login in combat sets `Rem.waiting`; PLAYER_REGEN_ENABLED then
  runs the login check once. `Rem.Pick` unchanged ("day" or "login"
  words). Tests at the end of the reminder block in
  `tests/v090_lootnight_spec.lua`. TESTING 185 (43 reworded).
- **v0.18.17 (released 9 Dec on `main`, owner: "release at 9am tomorrow"; owner, 8 Dec: "I've reserved an item
  yesterday, didn't get it - but now my points are nowhere to be seen",
  then "yes do that"; and "Clear the soft reserves, loot history and points
  so far so we start fresh on Thursday"):** fresh start =
  `R.FRESH_FROM` 1796770117 (8 Dec 22:48 UTC) in the code, not a History
  entry (nobody can undo or send it): pure `R.BeforeFresh(e, ledger)` (kinds
  n/w/a/m and undos of them before it; kept `R.FRESH_KEEP` s/p/l and undos
  of those), `R.Freshen(store)` once per store (`store.fresh`), run from
  `R:Get`; `Merge`/`MergePick`/`MergeLock` refuse older (`R.FRESH_WHY`,
  quiet in ReserveSync stats); LootNight `store()` drops nights started
  before (`SK.DB.lootNightFresh`). Tests: `tests/helpers/load.lua` sets
  FRESH_FROM 0 (`REAL_FRESH_FROM` kept). Saving later: `LN.SAVE_FOR` 7
  days, pure `LN.Unsaved(nights, board, now, saved, skipID)`,
  `LN:UnsavedNights()` (only nights with grants), `R.NightSaved(store, st,
  id)` (any officer's n entry, not undone) → `SaveNight` refuses a second
  save; NoteRaid only when the raid is tonight's. LootTab: with no raid
  tonight (OfficerView) RefreshNight shows the newest unsaved night (or
  `LT.pastID`) in End of night ("Not saved …" line; Lock/End/Hand out
  hidden); `LT.endNight` (the window's RollState resets LT.night) used by
  SaveNight/ToggleOut; `LT:ShowSave(id)`; event LOOT_BONUS_SAVED.
  `UI/BonusReminder.lua` (`SK.BonusReminder`, `ShortRoyaltyBonusReminder`,
  below the reserve reminder): pure `BR.Pick(unsaved, shown, inRaid,
  inCombat)`, login +60 s and on leaving the raid group, once per raid per
  session, "Check & save". Tests `tests/v01817_fresh_bonus_spec.lua`.
  TESTING 182–183. No new picture (the box looks like the reserve
  reminder). Points vanished the owner's way because the bonus was never
  saved (it only exists after Save the bonus).
  Also (owner: "remove the pop up for reserving for the upcoming raids as
  we don't know what the items are yet"): `Rem.Raids` `empty` = not
  `Rem.HasNamedLoot(items, R.ItemLook)` (pure; an ID with no name doesn't
  count). TESTING 184.
- **v0.18.16 (released 8 Dec on `main`, owner: "push all of this to main"; owner, 8 Dec: an officer's second Barrow
  run and Hyjal groups "the guy that made it can see it - but the rest of
  us can't"; "dragging names … causes the names to disappear", "should
  just swap with wherever the mouse is let go"):** cause of the first: a
  pre-v0.18.15 relay stores the event at the same `u` without `ru`, and
  `Board.Digest` didn't include `ru`, so nobody re-sent it. Now Digest adds
  "R<key>=<runs>"; `MergeEvent` at equal `u` takes `ru` when ours has none
  (never drops it); `RS:HandleRB` hearing an equal-u copy without `ru`
  while ours has it clears `heard` and answers. Drag: group slot buttons
  and calendar day lines anchor TOPLEFT + TOPRIGHT (was TOPLEFT + RIGHT,
  which also pins the side's vertical centre), `box.title` TOPRIGHT to
  count's TOPLEFT; `RT:StopDrag` on a box (not a slot) picks the row level
  with the cursor (`RT.RowAt(top, y, row, size)` pure, `RT.CursorY(frame)`
  in the frame's scale) so the drop swaps. The stub couldn't reproduce the
  disappearing: unconfirmed that the anchors were the cause. Tests
  `tests/v01816_groups_fix_spec.lua`. TESTING 175–176.
  Also (owner's screenshot "signed is cut off"): `RT.EVENT_COLUMNS` Raid
  74 / Signed 66, `RT.SignedCount` "11/10", row hover `RT.EventTipLines`.
  And (owner: loot master awarding themselves got a trade + whisper to
  themselves): `HO.IsMe(guid, myGuid)`; `HO:Give` for my own entry =
  master loot to me when the window has it, else `MarkGiven` (never trade,
  never whisper); the to-my-bags step compares GUIDs, not names. Tests at
  the end of `v0170_handout_spec.lua`. TESTING 177–178.
  And **Loot off** (owner: "a panic turn off button for loot"):
  `settings.lootOff`, `LM.Off()`, `LM:SetOff(off)` (stops the running
  timer via `LN:Stop` with no results, `RO:Close`, clears `LT.chatQueue`,
  hides trade timers / roll bar / reserve reminder, fires LOOT_SWITCHED),
  `LM:Refuse()` (prints `LM.OFF_HELP` at most every 5 s). `LM.On()` is
  false while off (so Active, Alt-click hook, popup entry, trade timers,
  Hand out follow); `LN.Active` false (no rolls/drops/kills read);
  guards in `LT:Say/NextLine/StartStop/Award/Disenchant/RemindRaid/Reroll/
  PostResults/TimeUp`, `HO:Give/TakeAll/OnTradeShow/OnTradeClosed` (and the
  trade-wait whisper), `RO:Announce`, `Bar:ShowBar`, `Rem:Check`,
  `R:PublishBundled`. Buttons `LT.offBtn` (right of the Loot tabs,
  `LT.OffLabel`), `LW` `f.off` (title row; Start/Award/Disenchant
  disabled, status "Loot is off."), `/sr loot off|on`. Local to each game
  on purpose: GUILD sync is paused inside instances, and the raiders' roll
  pop-ups only come from the officer who starts the roll. Tests at the end
  of `v0170_handout_spec.lua`. TESTING 179.
  And **only the raid's loot is reservable** (owner: "they shouldn't be
  reservable full stop"): `R.EventLootSet(st, ev)`, pure `R.NotFromRaid
  (items, allowed)`; `R:SetMyPicks` refuses off-list items; `R:MyPicks`
  and the lock copy keep only listed items; `R.PicksOf(store, id, limit,
  allowed)` skips off-list items (they don't use up the limit), every
  caller passes the set. Received picks are still stored as they come
  (another game may know a learned drop first) and only filtered where
  they count. Tests `tests/v01816_reserve_check_spec.lua`. TESTING 180.
  And the **roll window moves** (owner's screenshot): `UI/RollBar.lua`
  SetMovable + drag, `settings.rollBarPos`, `Bar.Place(f)`,
  `Bar:ResetPosition` (from `/sr reset`), `Bar:Sample()` (`info.sample`,
  `SAMPLE_FOR` 30 s, shown even with loot off, buttons don't roll) from
  `/sr rollbar` and Settings → Advanced → Roll window → Place. Tests at
  the end of `v0170_handout_spec.lua`. TESTING 181.
- **v0.18.15 (released 8 Dec on `main`, owner: "push"; owner, 8 Dec, Groups screenshot: "a high chance
  we'll run two groups for barrows (10man) and other 10 mans … the option to
  create a 'group 2 run' in this view"):** runs. Event field `ru = { [key] =
  runs }` (`Board.ValidRuns`: only the night's keys, integer 2..
  `RG.MaxRuns(key)` = floor(MAX_GROUPS 8 / Groups) capped `RG.MAX_RUNS` 4:
  Barrow/UBRS 4, Hyjal 2, Ony 1; `Board.CopyRuns`; MergeEvent/RB carry it;
  `SetRaids` drops runs of removed keys). Run k = groups (k-1)*per+1..k*per
  of the same slot list (older clients accept n ≤ 8, show run 2 as In
  without a group). `RG.Runs(ev, key)`, `RG.RunOf(n, per)`, Layout `per/
  runs`, count = per × runs; `RG.RunLayout(L, run)` (run's groups as 1..per,
  no unplaced) for `Plan/Setup/StartArrange(…, run)`; `RG:SetRuns(id, key,
  n)` (CanManage; fewer runs → slots beyond set to 0); `RG:MyRun`. AutoFill:
  targets × runs, healers interleaved by run (g1 of each run first), tanks
  and DPS round-robin by run (one run = same as before). UI: chip
  `RT.grpRuns` ("+ Run" / "Runs: N", officers, MaxRuns > 1) → `RT.runMenu`
  (`RT.RunItems`: "N runs, M players", "I lead run k (Invite & arrange)");
  `RT.grpLead[sid]`, `RT:LeadRun(sid)` (picked, else MyRun); Invite &
  arrange asks "I lead run k" when unknown, reads "Invite & arrange run k";
  boxes `box.count` right + `RT.GroupTitle` "Run 2 · Group 1"; `RT.GroupsHint
  (officer, mine, per, runs)`; counts size = raid size × runs. Tests
  `tests/v01815_runs_spec.lua`; picture `raids-groups-runs.png` (preview
  `runs=1`). TESTING 173–174.
- **v0.18.14 (released 8 Dec on `main`, owner: "push"; owner, 8 Dec: "Need to add
  date and time a person signed to a raid", plus the guild's roster rule:
  1 composition/performance, 2 guild rank Raider > Trial Raider > Member,
  3 sign-up date, first wins):** sign-ups carry `f` (first Signed up or
  Tentative; `Board.FirstAt(have, status, now)`: kept across y/t and role
  changes, nil for n/x so signing again restarts; a pre-v0.18.14 sign-up
  uses `have.u`), `ValidSignup` (f ≤ u, only y/t), MergeSignup and RB
  carry it (older clients drop it on relay). `Board.SignedAt(su)` → at,
  exact. `Board.RANK_TIER_NAME`, `RankTier(m)` (lead rank or raider rank =
  1, "trial" raider = 2, else 3), `PlayerRankTier(guild, guid, groupOf)`
  (best over linked characters via `Absences.Players`), `PickOrder(a, b)`
  (tier, signedAt, name). `LineUp` rows get `rankTier/rank/signedAt/
  signedExact`; sort place, group, role, PickOrder. `RG.AutoFill`: chosen,
  y before t, plan tier (main for the role), rank tier, signedAt, then plan
  status/attendance/ilvl. UI (owner: no ilvl/attuned/spec in the line-up, rank in the list): `RT.LINEUP_COLUMNS`
  Name 106, Status, Raid, Role, Rank 68 (`RT.TIER_SHORT` Raider/Trial/
  Member, sorts by PickOrder), Signed (`RT.SignedDay` "9 Dec, 15:59");
  hover `RT.RowTipLines(r)` (real guild rank only when it differs, weekday
  time); Auto-fill tooltip. Tests
  `tests/v01814_signup_order_spec.lua` (+ two older tests updated to the
  rule). Picture `raids-signed.png` (preview `lineTip=1`). TESTING 171–172.
- **v0.18.13 (released 8 Dec on `main`, owner: "push"; owner, 8 Dec, Gargul
  screenshot: "The re-roll button could be removed … all that's needed is
  start and stop (start triggers a reroll if I click it after the rolling
  is done), post results should come automatically", "Like I click award it
  will trigger the trade window event + announce winner in chat", "always
  have up on my screen"):** small window buttons Start/Stop (`LW.START_W`
  110), Clear (`LT:Clear`: LN:Stop, rolls of the item emptied, RollSync
  Close, `LN:Select(e, nil)`), Award, Disenchant, close; `f.next` "Next
  line (n)" only while `LT.chatQueue` has lines. Post results / Re-roll
  buttons gone from the window (kept on the page). Pure `LT.RollDone(night)`
  (timer for the current item stopped) and `LT.StartLabel(left, done)`
  (Stop (n s) / Re-roll / Start; page and window); `LT:StartStop` empties
  the item's rolls when RollDone. LOOTNIGHT_TIMEUP (handler gets itemID) →
  `LT:TimeUp` (RollState, then `PostResults(true)`): `LT:Say(lines, auto)`
  sends with `Compat.SendChat(…, auto)`; refused → queued, chat box NOT
  opened, `LT:WaitingLines(why)` prints once. `LT:Award` calls `LN:Stop`
  first. `settings.lootWindowOpen` (Open sets, Close/OnHide clear unless
  `LW.loggingOut` from PLAYER_LOGOUT); `LW:OnLogin` reopens at
  `REOPEN_DELAY` 3 s and `REOPEN_AGAIN` 15 s if OfficerView. Tests: second
  describe in `tests/v01812_loot_window_spec.lua`; picture `loot-window.png`.
  TESTING 169–170. Unverified in game: whether the game lets the automatic
  results line through (a timer, not a key press).
- **v0.18.12 also: the small loot window** (released 8 Dec on `main`, owner: "push to main"; owner, 8 Dec: "get the loot
  awarding tools in its separate window", then "It needs to be a small
  window that's movable and usable in-game … add a button to it which opens
  the full module, but the bulk should be doable via the separate small
  window"): `UI/LootWindow.lua` (`SK.LootWindow`, frame
  `ShortRoyaltyLootWindow`, 340 wide, pure `LW.Size/FitScale/StatusText`,
  `LW.COLUMNS` Name/Type/Total, `LW.DE_W`): title "Loot master", Full view
  (→ `LT:Show("night")`), close; drop menu (`LW:DropItems`, LN:Select),
  status line, Start/Stop, Post results (Next line), Re-roll, roll list
  (click = `LT.winner`), Award to Name, Disenchant (`LT:Disenchant(anchor,
  pop)` asks with the window's own PopMenu), "N to hand out" + Hand out
  (→ Full view with giveMode). Position `settings.lootWindow`, Esc, `/sr lm`,
  `/sr reset` centres. Officer tools only. LOOTNIGHT_SHOW (Alt-click, popup)
  opens it instead of the main window; Loot night stays on the Loot page as
  the full view. Shared: `LT:RollState(st, now, night, picks)` (sets
  LT.night/rankRows/winner; used by RefreshNight and the window),
  `LT.Who`, `LT:Refresh` ends with `LT:RefreshWindow()`. Tests
  `tests/v01812_loot_window_spec.lua`; picture `loot-window.png` (preview
  `shot=lootwin`). TESTING 167–168.
- **v0.18.12 (released 8 Dec on `main`, owner: "push to main"; owner's Gargul screenshot,
  8 Dec: "auto-open a trade window, and … send that whisper", "then get
  the auto-message 'I gave X to Y'"):** `LT:Award` with the item in my bags
  (`Compat.FindBagItem`) and Loot master tools on calls `HO:Give` (trade
  or out-of-range whisper); my own win in my bags = `MarkGiven`.
  `HO:Give` after `InitiateTrade` waits `HO.TRADE_WAIT` 4 s: no TRADE_SHOW
  since (`HO.tradeShown`) = whisper (auto). `HO.RangeText(item)` new
  wording with the item link (`HO.ChatItem`: `Compat.ItemLink` or
  "[Name]"). `HO.GaveText`, `HO:AnnounceGiven(entries, pressed)` (kinds
  win/de, `settings.lootAnnounce`, RAID/PARTY) from `giveSlot` (pressed)
  and `OnTradeClosed` after Settle (auto). Stats `HO.chat`, `/sr debug`.
  Rules switch renamed "Announce loot in raid chat". Tests at the end of
  `tests/v0170_handout_spec.lua`. TESTING 165–166.
- **v0.18.11 (released 8 Dec on `main`, owner: "push to main"; "yes, add take all to my
  bags"; the guild's way: the master looter takes all the loot, rolls it
  out from the bags between bosses, trades within the trade time):**
  `HO.TakeAllPlan(items)` (pure, last slot first), `HO:TakeAll()` (Mode
  master; lead rank gets `SK.DB.officer`; `GiveMasterLoot` each slot to
  my candidate; `TAKE_CHECK` 1 s later: items still there = the game
  refused, said in chat; stats `HO.take`), entry `LN.TAKE_TEXT` "Take all
  to my bags" in the master-loot popup (lead rank, Loot master tools on,
  raid). `Compat.LootItems` rows carry `slot`. `/sr debug` line. Tests in
  `tests/v01810_loot_master_spec.lua`. TESTING 163–164. Unverified:
  whether Forever lets an addon call GiveMasterLoot.
- **v0.18.10 (released 8 Dec on `main`, owner: "push to main"; owner, 8 Dec: "put the loot
  master stuff in its own module to be able to toggle on or off", trade
  timers "popped up during my strat ud run", "a button to hide items",
  "I had to click enter", "announce when I pick up epics"):**
  `Core/LootMaster.lua` (`SK.LootMaster`): `settings.lootMaster` (default
  on; Settings → Display "Loot master tools (officers)", replaces the
  Trade timers switch, `settings.tradeTimers` gone), pure `LM.IsActive(on,
  officer, group, ml)` / `WhyNot` / `IsEpic(q, link)` / `Lines(links)`,
  `LM.Active()` = switch + OfficerView + raid group + master looter.
  Gated by it: hooked Alt-click (silent unless On, raid, ML), the popup
  entry (On + raid), `HO:OnLootOpened`, Hand out button/giveMode (On).
  `LN.Active` = OfficerView + **raid** group (v0.18.3 allowed a party:
  Strat drops could be learned into UBRS's list). Trade timers: bags read
  only while LM.Active or with `SK.DB.tradeSeen` items (itemID → seen while
  active, `TT.KEEP_FOR` 5 h) or owed items; `TT.Rows(found, elapsed, give,
  {keep, hidden})`, row `key` (`TT.RowKey`: bag:slot:item, owed "o:at:i"),
  per-row × (`b.hide`, `TT:HideRow` → `SK.DB.tradeHidden`), `TT.Prune/Count`;
  rescan on GROUP_ROSTER_UPDATE / PARTY_LOOT_METHOD_CHANGED. Chat:
  `Compat.SendChat(text, kind, target, auto)` sets `chat.lastWhy`
  (lockdown, blocked, game error…); `ChatBlocked` returns "auto" and sets
  `chat.autoBlocked` when the last send was automatic (button lines keep
  going); `LT:TypedIn(why)` prints once per reason (`LT.typedIn/typedWhy`);
  `LT:RemindRaid` now uses `LT:Say`. Epic line: CHAT_MSG_LOOT →
  `Compat.SelfLoot(msg)` (LOOT_ITEM_SELF[_MULTIPLE] / PUSHED_SELF[_MULTIPLE]
  patterns, plain item links only) → quality ≥ 4 → gathered `LM.GATHER` 2 s
  → RAID "Looted to my bags: …" (auto), `settings.lootAnnounce` (Rules →
  Rolling "Announce epics I loot"). `/sr debug` "Chat lines" and "Loot
  master tools" lines. Tests `tests/v01810_loot_master_spec.lua`; pictures
  loot-rules, loot-trade-timers, settings. TESTING 157–162. Asked the owner
  for the `/sr debug` Chat lines / Roll-outs lines (why Enter was needed).
- **v0.18.8 (released 7 Dec on `main`, owner: "push to main"; owner, 7 Dec: "non-officers should be able
  to create events in the addon calendar for e.g. alt runs or world tours
  for dungeons"):** DUNGEONS entry `other` ("Other group", `noLoot`,
  `dungeon`); events carry `g` (true = a member's group in a raid
  instance; set by `Board:Create`/`SetRaids` for non-leads) and `tt` (name,
  `Board.CleanTitle`, ≤ `TITLE_MAX` 40, shown by `EventName`; RB carries
  both). `Board.IsGroup(ev)` (g or IsDungeon) replaces IsDungeon for
  MayManage/MergeEvent/ManageView/NoAnswerRows/Attendance/SignupReminder/
  RosterTab; `Board.HasLoot(ev)` (not g, some instance without noLoot) for
  ReserveRaids and `LN.Tonight`; `Board.Instances(true)` leaves out Other
  (Loot page, PublishBundled). A member must pick an instance ("pick an
  instance (or Other)"). Day box: raid chips for everyone, dungeon chips on
  their own row, `box.name` (SearchBox), `RT.FormWhat`, members' picks in
  `settings.newRaid.groupKeys` (`RT.FormKeys/SetFormKeys`; form.keys stays
  the officers'). Older clients reject member raid-instance and `other`
  events (no strikes). Also from UBRS: RollBar icon (ItemLook's icon is
  already a file ID or full path; no `ICON_PATH` prefix) and
  `RO:Announce/Close` fire ROLLBAR_SHOW/STOP locally (Sync drops our own
  echo, so the officer pressing Start never got the window). Tests
  `tests/v0188_member_events_spec.lua`. TESTING 154–155. (v0.18.7's
  release hit GitHub `startup_failure` on 7 Dec; once Actions recovered,
  a by-hand `workflow_dispatch` of release.yml on main released it.)
- **v0.18.7 (released 7 Dec on `main`, owner: "Once done push to main"; UBRS 7 Dec, master loot on: "They alt
  click the item and nothing happens"):** `LN:AltClick(itemID, fromHook)`
  was silent unless OfficerView and `LN.Tonight` (BEFORE 3 h / AFTER 8 h).
  Pure `LN.AltClickWhy(isLead, officerView, tonight, masterLooter)` (nil
  for a member not master looting), `LN:Explain` (chat, `EXPLAIN_EVERY`
  5 s, `LN.lastAltWhy` → `/sr debug` "Last Alt-click not taken"); a lead
  rank who is master looter (`Compat.MasterLoot().me`) gets
  `SK.DB.officer` on. Tests in `tests/v0186_loot_menu_spec.lua`. TESTING
  145–146. Unknown which case it was in game: ask for that debug line.
  Also (officer's screenshot: "The start isn't there?"): the page was
  stuck on Hand out (`LT.giveMode`, hides Start); LOOTNIGHT_SHOW now
  clears `giveMode`/`endMode` and refreshes; while open, Hand out / End
  of night buttons read "Back to rolls". TESTING 147.
  Also: raid check layout (`LT.CHECK_H` 100, `checkHead` row with Remind,
  pure `LT.FitNames(names, room, measure)` one line per list + "+N",
  `checkHover` tooltip from `LT.checkFull`), `curSub` = "Reserved by N"
  only (no wrap). Owner: tradeable loot to the master looter's bags, not
  BoP: `Compat.ItemBind` (14th GetItemInfo return, Enum.ItemBind),
  pure `HO.ViaBags(bind)` (0/2/3 only; unknown = direct), `HO:Give`
  master-loots to me, `entry.bag = true` ("In your bags: trade"), then
  the trade helper. Loot rules unchanged. Tests in
  `v0170_handout_spec.lua` / `v0186_loot_menu_spec.lua`. TESTING 148–149.
  Owner: "Only some people are getting the pop up to roll": pure
  `LT.NoRollWindow(members, versionOf, me)` (no version known, or older
  than `LT.ROLL_WINDOW_FROM` 0.17.0; version = `m.addon` or profile
  `addon`), third raid check list "No roll pop-up (old or no addon)",
  `LT.CHECK_H` 134. LR is sent once at Start: someone who joins, reloads
  or is on a loading screen then misses it. TESTING 150.
  Owner's next three: `LT:Say` sends every line on one press (stops at
  the first refusal or a new `Compat.chat.blocked`, that line + the rest
  queue); `deBtn` a normal button, `LT:Disenchant` with no `night.de`
  opens `LT.dePick` (W.PopMenu of `DisenchanterItems`) and continues;
  `UI/TradeTimers.lua` (`SK.TradeTimers`, frame `ShortRoyaltyTradeTimers`,
  `SIZES.tradeBox` 320×64, `tradeBoxY`, movable): `Compat.BagTradeTimes`
  (C_TooltipInfo.GetBagItem line type 36 TradeTimeRemaining, pure
  `Compat.ParseTradeTime`), pure `TT.Rows(found, elapsed, give)` /
  `TimeText` / `Key`; scans on BAG_UPDATE_DELAYED / LOOT_CLOSED /
  TRADE_CLOSED (+2 s), login +10 s, every 60 s while shown (15 s redraw);
  OfficerView + `settings.tradeTimers` (v0.18.10: the loot master switch); × = `TT.dismissed` until the
  item set changes; row click = `HO:Give`. Tests
  `tests/v0187_trade_timers_spec.lua`; picture `loot-trade-timers.png`
  (`shot=trade`). TESTING 151–153. **Seen in game 7 Dec** (owner's
  screenshot, v0.18.x): the window lists 5 items "not handed out" with
  "4 h 36 min" … "4 h 53 min", so the tooltip line (type 36) exists and
  parses. But the owner: "its only 4 hours maximum trade time", so 4 h 53
  was wrong: **v0.18.9 (released 7 Dec on `main`, owner: "push")** `Compat.PlainText` turns
  grammar codes "|4hour:hours;" (the "4" was read as 4 hours, the real
  hours skipped) and colours into words before `ParseTradeTime`; `/sr
  debug` "Trade time, the game's words" (`Compat.lastTradeText`). The
  "|4" cause is my best reading, unconfirmed: check that debug line.
  TESTING 156.
- **v0.18.6 (released 7 Dec on `main`, owner: "Push to main"; an officer's screenshot, UBRS 7 Dec: the
  game's master-loot popup, "people got asked to do a regular roll … no
  rolls popped up in the chat"):** Forever **has master loot** (popup
  "Master Looter / Assign Loot / Request Roll"; Request Roll =
  `DoMasterLootRoll` = the game's Need/Greed roll, no /roll lines for us).
  Source: Blizzard_UIPanels_Game/Mainline/GroupLootFrame.lua builds it on
  OPEN_MASTER_LOOT_LIST with `MenuUtil.CreateContextMenu`, tag
  `MENU_GROUP_LOOT`; item = `LootFrame.selectedItemLink/selectedSlot`.
  `Compat.OnMasterLootMenu(fn)` (Menu.ModifyMenu, Blizzard_Menu/Menu.lua;
  `add(text, onClick, tipTitle, tipText, disabled)` under a divider;
  `Compat.lootMenuHooked`), pure `LN.MenuEntry(isLead, tonight, rolling)`
  (nil for non-lead; greyed with reason: no raid tonight / roll running),
  hooked in `LN:OnLogin`; click → `LT:RollFromMenu(itemID)` (lead rank
  without /sr officer gets `SK.DB.officer` on; `LN:AltClick` then
  `LT:StartStop()`). `/sr debug` Roll-outs line "master-loot popup entry".
  Tests `tests/v0186_loot_menu_spec.lua`. TESTING 143–144.
- **v0.18.5 (released 7 Dec on `main`, owner: "push to main when
  finished"; owner: the reminder's "reserve button does nothing", "the
  text is all cramped and cut off … should never happen on any window or
  pop-up"):** `LT:Show(view)` now `MainFrame:Open("loot")` (Select only
  switches pages of a shown window; Alt-click LOOTNIGHT_SHOW had the same
  bug); `Rem:Open` → `LT:ShowRaid(raidID)`, also in combat. Widgets:
  `W.TextWidth` (GetUnboundedStringWidth), `W.TextHeight`, `W.FitBox(f,
  {left, right = frames, edge, min})` (width to fit f.title/f.text, ≤
  `S.popupMax` 900 / screen, else wrap + taller; `S.popupGap` 16;
  f.fitW/fitH/fitWrap; re-anchors title vertically centred) used by
  ReserveReminder (`Rem:SetWords`), SignupReminder, FlightWords, RollBar
  (fill uses fitW). `W.Button` without a width: `b.autoW`, `b:Fit()` on
  SetText and OnShow; `b:SetWidth` turns autoW off. `W.ScanCut(frame,
  where)` / `ScanCutSoon` record `IsTruncated` texts (both APIs in
  Forever's SimpleFontString docs) in `W.cutSeen` (≤ 20; `fs.mayCut` =
  List cells skip), MainFrame:Refresh scans the page 1 s later;
  `Commands.CutLines` in `/sr debug`. **New pop-ups must use W.FitBox;
  new texts must fit** (the stub now measures 7 px/letter,
  `W.STUB_CHAR_W`, and remembers sizes: `GetWidth` = last SetWidth).
  Tests `tests/v0185_fit_spec.lua` + 2 in v090_lootnight_spec. Picture
  `loot-reminder.png` (UBRS title). TESTING 140–142.
- **v0.18.4 (released 7 Dec on `main`, owner: "push to main only when
  future-proofed"; owner, 7 Dec: "There should be a way to search
  for items specifically when reserving"):** Loot → Reserves `LT.resSearch`
  (W.SearchBox, LEFT_W wide, at the old list top; `itemList` moved down by
  `S.control + SP.s`) → `LT.resQuery`; pure `LT.MatchItem(id, query,
  lookFn)` (every word in name + `R.SlotText` + ID, plain find).
  `RefreshReserves` keeps `LT.item` among the shown rows (else the first),
  empty text "No items match your search." when the list has items. Tests
  `tests/v0184_reserve_search_spec.lua`; picture `loot.png`. TESTING 137.
  Also (owner: "I'm not seeing Leggings of Torment"): `tools/loot.js`
  (the wiki's Leggings of Torment / Handguards of Savagery / Shroud of
  Domination pages all link 22336, so they were dropped as duplicates).
  Then (owner: "make sure this doesn't happen for any other item"):
  pure `resolveItem/resolveItems` = an ID is used only when its NAME
  confirms it (`normName`: Forever's ItemSparse name, or the page's own
  `{{#data:Itemtip}}` itemid/name); candidates Forever link, tooltip IDs,
  links, then Forever's data by name only if exactly one item has it
  ("Draconic for Dummies (6)" = one of 8 chapters). Problems (unconfirmed,
  one ID for two items, `sameNames` unless both `f`, an item leaving a
  list from the same page, a {{loot}} title with no ID) → log,
  `::warning`, step summary, `LOOT_PROBLEMS` file → loot.yml opens/updates
  one issue "Loot lists: items to check" (`issues: write`, gh api REST).
  `fromPage`: any page in either format ({{loot}} = all items; [[links]]
  table = minQ 2 default, links marked "(quest)" left out); a page with 0
  items tries the next; a list is never replaced by an empty one; only a
  KNOWN low quality is left out. Onyxia's Classic page had become a links
  table (unchecked since 16 Nov): now 21 items (+ Scale of Onyxia). UBRS
  83. `main()` only runs as a script; tests `tools/loot.test.js` (ci bot
  job) and the bundled-lists spec in `v0184_reserve_search_spec.lua`.
- **v0.18.3 (released 7 Dec on `main`, owner: "push to main then."; owner, 7 Dec: "Is this SR functionality etc setup for UBRS?
  We're going to test it tonight in that run"):** dungeon groups now get
  soft reserves and Loot night (reverses v0.16.8's "no reserves for now";
  attendance, Raider check, sign-up reminder, No answer rows still leave
  them out). `Board.ReserveRaids` and `LN.Tonight` no longer skip
  `IsDungeon`; RaidsTab `canReserve` likewise; LootTab Rules picks card,
  loot-list menu, item menus and `R:ReadJournal` use `Board.Instances()`
  (raids + UBRS). `LN.Active` = officer and `GroupState() ~= "none"` (a
  party too); `LN.GroupMembers()` (raid, else you + party names via
  `Identity:ResolveSender`; was `LT.GroupMembers`) for rolls, `NoteRaid`,
  the lock's in-group set and the raid check. `tools/loot.js` RAIDS
  `ubrs` (instance page "Upper Blackrock Spire (Classic)", `links: true` =
  the Loot table's [[links]], `minQ` 2): 80 items, 10 in Forever's data
  (build 1.60.1.71309; dungeon loot is held back like raid loot).
  Onyxia's loot page wasn't found on that run (kept its 20 items).
  **Reserves inside instances (owner, same day: "Reserve should work inside
  the dungeon too"):** `Sync.GROUP_TYPES` now `{ LR, LP }`; `RV.QueuePick`
  with no delay also calls `RV:SendPickToGroup` (one piece, `{q = {pick}}`
  only, retries every 5 s up to 3 min in combat/lockdown),
  `RV:ResendToGroup` on GROUP_ROSTER_UPDATE (8 s debounce, ≥ 30 s apart,
  tonight's pick of the logged-in character); the LP handler takes RAID/
  PARTY (q only), stats `groupLP/gotGroupLP` in `/sr debug`.
  **Paste a loot list (owner: drops known Wednesday on Wowhead, raid
  Thursday):** `R.ParseItemIDs` (item= / item: / bare 3–7 digit numbers,
  ≤ `R.MAX_PASTE` 150), `R:AddLootList(key, text)`, Rules button
  `lootPaste` → `LT:PasteLootList` / `LT.DoPasteLoot` (DebugWindow
  AskText). Kind l entries reach everyone via LE, no release needed. We
  still never fetch Wowhead ourselves: an officer pastes addresses they
  opened, or I build the list from the wiki (tools/loot.js) for them.
  **Automatic loot lists (owner, same day: "I don't want to be pasting lines
  in every time they add new items to the game. You need to find a way of
  automating this."):** `.github/workflows/loot.yml` every 2 h; when
  Data/Loot.lua changed and main's top CHANGELOG heading is a released
  version, `tools/loot-release.js --bump` adds a dated patch heading
  ("loot lists updated") + README badge, pushes, then `gh workflow run
  release.yml --ref main` (owner-approved automatic release; tests
  `tools/loot-release.test.js`, run in ci.yml's bot job). Otherwise it only
  commits. In game `R:PublishBundled()` (lead rank, `PUBLISH_DELAY` 240 s
  after login, not in combat) adds bundled items the History never had
  (`R.ToPublish`, ≤ `MAX_PASTE`) as kind l with `r = R.AUTO_REASON`
  (kind l now carries `r`; older clients drop it); `LT.HistoryRows` hides
  those unless searching. Sources stay the wiki, Forever's data, the
  Encounter Journal and drops: never Wowhead.
  Tests `tests/v0183_ubrs_reserves_spec.lua`; picture `loot-rules.png`.
  TESTING 131–136.
- **v0.18.2 (released 7 Dec on `main`, owner: "push to main"; owner: Thursday's raids open
  with no known drops, "How do we do this without knowing the items?"):**
  `Rem.Raids` rows carry `empty` (`#R.EventLoot(st, ev) == 0`) and
  `Rem.Pick` skips them, so no reserve reminder nags for Barrow/Hyjal
  (Data/Loot.lua `todo`) until a drop is learned (LOOT_OPENED, kind l) or
  added. Answer given: week 1 = plain MS/OS rolls (roll window works without
  reserves); every looted drop joins the list (shared on GUILD once out of
  the instance); reserves from week 2. Raid-night guide (Claude Docs):
  https://claude.ai/artifact/6jL9wACyGgofGU6YaVtxTy . TESTING 130.
- **v0.18.1 (released 5 Dec on `main`, owner: "Push to main"; officers relayed by
  the owner: "which people with Trial Raider rank hasn't signed yet to each
  raid?" and "spam people with Trial Raider and Raider rank until they
  sign, if they haven't signed 10 or so days before the raid … rather
  people sign Tentative early"):** `Board.IsRaiderRank(m)` (word
  "raider(s)", not a lead rank) and pure `Board.NoAnswerRows(_, ev, ctx,
  rows, skip)` (one row per player via `Absences.Players`, raider rank on any
  character, no answer on any, not in `rows`/`skip`; status "q" "No
  answer", `noAnswer`, `rank`, `trial` first; {} for dungeon groups). Raids
  page: appended after AwayRows for `OfficerView` only; `STATUS_TONE.q`
  spark; `RT.OutText` adds "N raiders not answered"; click opens the
  character, no remove/place. `UI/SignupReminder.lua` (`SK.SignupReminder`):
  pure `SR.Pick(raids, now, raider, inCombat, inInstance)` (first raid not
  answered, not cancelled, not a dungeon group, start within `AHEAD` 10
  days; title "Sign up: <short name>, <when>", text with count), `SR.Mine`
  (me + `SK.DB.account`, raider if any has the rank), `SR.Raids` (answered =
  any of my characters' `SignupOf`, or my away day), box
  `ShortRoyaltySignupReminder` (`SIZES.signupBox` 720 × 56, under the roll
  bar; buttons y/t/n → `Board:SignUp(id, s, MyRole())` then the next raid),
  `LOGIN_DELAY` 90 s (`SR.ready`), **once per login** (`SR.shown`; owner:
  "Don't make it pop up every 30 mins, just shortly after logging in once
  per login"; a `CHECK_EVERY` 60 tick shows it if login was in combat or an
  instance), RAIDS_UPDATED keeps a shown box current. No settings switch. Tests `tests/v0181_signup_nudge_spec.lua`;
  picture `signup-reminder.png` (preview `shot=signup`). TESTING 128–129.
  The Raids page's existing way for the officers' question before this:
  Roster → Officers, Sign-ups menu = a raid, search "trial", Signed "–".
- **v0.18.0 redesign, steps 1 and 2 (released 3 Dec on `main`, owner: "push to main"; owner: "build
  it" after 4 mock-up rounds; owner: "complete redesign from scratch … just
  design … Apple, Ferrari, Lamborghini")**. Mock-up
  `docs/design/v0.18/index.html` + `tokens.css`; plan, hex tokens, port
  steps: `docs/proposals/v0.18-redesign.md`; why: DESIGN.md. Owner rounds:
  keep the sidebar left with a glass gradient; glass in plum from the
  crest's pink #F06BB0, softer; one glass sheet over the whole window, page
  fainter, neutrals tinted plum (hue 348). Built in Lua:
  - `Theme`: plum-tinted neutrals, `glassTop/Mid/Bottom/Page/Light/Tint`,
    ALPHA sheen/pageSheen/edge/edgeHi/glassHover/chosen/glow; accent
    **gold #EBBD51 default** (`ACCENT_CHOICES` gold/pink/class,
    `ACCENT_DEFAULT`), `inkDark` #140C01 on accent; spark = red #E9483D;
    `Theme.Gradient(tex, orient, {role, a}, {role, a})` (SetGradient with
    `Compat.Color` = CreateColor, verified in the Forever API docs; pcall,
    flat fallback). Fonts: display **Michroma** (Media/Fonts/Michroma-
    Regular.ttf), body **Hanken Grotesk** Regular + SemiBold (static cuts
    from the variable font; face "strong"), `BODY_CHOICES` hanken/inter/
    narrow; families `ShortRoyaltyHanken11..20`/`HankenBold11..13`; Hanken
    has no Cyrillic → Russian on ARIALN. Chakra Petch removed. TYPE roles:
    page 19, figure 30, figureL 40, figureS 15, heading/tabOn/button =
    strong. SIZES pageHead 64, statH 76, statHL 92, cut 9; TEX `sheen`,
    `cut` (tools/textures.js).
  - `MainFrame`: `Main.SideGlass(side)`, `Main.PageGlass(f)`; sentence-case
    group labels. `DB.migrate` once (`s.look18`): pink → gold, inter →
    hanken.
  - Widgets: `W.Caps`; Button caps (not quiet / `|` escapes), primary =
    accent with the bottom-right corner cut (`bg`, `bgR`, `corner`); Chip
    chosen = accent edge + text, label "micro" 11 (planner chip row fits);
    List `row.selMark`; NavItem glass hover/chosen; Card = heading + rules,
    no panel (`CARD_LABEL_H` 24, `CARD_INSET` 0); StatStrip(parent, w, n,
    big) spec figures; Block heading sentence case. Section labels in
    Raids/Loot/Debug sentence case.
  - Overview: `StatStrip(…, 4, true)`, suffix "/52". Kept 2 columns (the
    mock-up's 3 would cut text).
  - **Step 2 (owner: "finish working on the other pages")**: `W.HeadFigures`
    (≤ 3 figures, role `figureM` 24 = `ShortRoyaltyDisplay24`, `SIZES.headFigs`
    44) in MainFrame's head from `module:HeadFigures()`, `f.desc` stops
    before them (`f.figs.width`); pages call `MainFrame:UpdateHeader()` after
    a refresh. Roster `ListFigures/PlanFigures/AttFigures` (count lines
    gone), `Roster.CellLook(r, key)` (words, role `smallStrong`; no pills,
    `PILL_W` gone), group rows `span`/`detail`/`band` hairline;
    `RP.GroupDetail`, `RP.AwayLine`, `RP.ROLE_ONE/ROLE_PLURAL`, section items
    `{ text = "2 main tanks", detail, away }`. Raids: title role `displayS`
    uppercase, `W.StatStrip(…, 5, "mid")` (`SIZES.statHM` 64) from
    `RT.LineUpFigures(sum)`, `RT.LineUpCaption(sum, rows)` in `RT.ready`,
    `RT.LINEUP_Y`. Loot: `LT.TotalTone(r, winner)`, `LT:HeadFigures()` (bonus;
    `bonusLine` removed), "Raid check". Professions `Prof.BoardFigures` (Guild
    view; status line only while no recipes). Not built: two-line Raids list
    rows, Everyone/Planner segmented control. Tests
    `tests/v0180_pages_spec.lua`. TESTING 124–127.
  - Preview restyled (glass, Michroma/Hanken via tools/preview-tokens.js,
    gold default, `.win.inter`; step 2: `HF` head figures, `.hfigs`,
    `.stats.mid`), all README pictures re-rendered. TESTING
    119–127. Unverified in game: SetGradient, the sheen, both fonts, the cut
    corner, button text fitting.
  - Skills Hallmark and Astryx are committed in `.claude/skills/`
    (`.gitignore` keeps only that folder; `.pkgmeta` ignores `.claude`).
- **v0.17.0 (released 3 Dec on `main`, owner: "push to main"): roll-outs the
  officers' way** = step 1 of `docs/proposals/gargul-officers-review.md`
  (officers' "How I use Gargul" doc; owner's ask: raid chat "Name rolls
  100 + 20 = 120" = roll + bonus = total). Owner's answers 3 Dec: points on
  **MS rolls only**; an OS win resets points too; first roll counts, a
  second shows [2]; chat "whatever you suggest" (all rolls best first, top
  10 + "and N more", "+ 0" shown); Copy for loot history OK; they'll test
  master loot before 9 Dec.
  - `Reserves`: `ROLL_OS` 99, `RollSpec(lo, hi)` → "MS"/"OS"; `Rank` rows
    get `spec`, `tier` 1-4 (MS+SR, MS, OS+SR, OS), bonus only on MS;
    ignored rolls are `{ guid, roll, min, max, why = again|late|odd, n }`.
    Win entries may carry `sp, ro, bo, rr` (≤ `MAX_ROLLS_KEPT` 10 `{ n, r,
    b, s }`; `ValidWinRolls`, `FIELDS.w`; v0.16 games drop them on copy),
    `R:Won(g, i, raidID, how)`.
  - `LootNight`: `night.timer = { i, at, ends, stopped }`, `Start/Stop`
    (`SK:Debounce("loottimer")`), `TimeLeft`, AddRoll `late`; texts
    `StartText`, `PostText` (new wording), `RollText`, `ResultMessages`
    (≤ 255 bytes each, `RESULTS_SHOWN` 10), `AwardText(name, winner, row)`,
    `WinRecord`; `AltClick` (+ `OnLogin` hook) fires `LOOTNIGHT_SHOW`;
    ADDON_ACTION_BLOCKED/FORBIDDEN naming SendChatMessage → `Compat.chat.blocked`.
  - `Compat.SendChat(text, kind)` (C_ChatInfo.SendChatMessage, never in chat
    lockdown or once blocked; counts in `Compat.chat`), `Compat.ChatBlocked`,
    `Compat.OnItemAltClick` (hooksecurefunc HandleModifiedItemClick, Alt
    without Shift/Ctrl; `altClickHooked`).
  - UI `LootTab`: Start/Stop (countdown ticker), Post results / Next chat
    line (`LT:Say(lines)`, `LT.ChatKind(state, warn, canWarn)`, queue
    typed in with /rw /ra /p), roll list Type column + extra rows,
    `LT.rankRows`; Rules → Rolling card (`settings.lootTimer`,
    `lootChatDirect`; the loot-list box moved under its menu); History chip
    **Loot**, search (`LT.histQuery`), Copy loot (`LT.LootText`,
    `LT.WinHow`), win rolls on hover. `/sr debug` "Roll-outs" line.
  - Tests `tests/v0170_rolls_spec.lua`; pictures loot-night/rules/history.
    TESTING 108–113. Unverified in game: chat sent on the button press
    (Forever marks SendChatMessage restricted), Alt-click hook.
  - **Steps 2 and 3 built too (owner, 3 Dec: "Can you build it all
    please.")**, same version. Roll window: `Sync/RollSync.lua` (`RO`),
    message **LR** on RAID/PARTY `{e, i, d, n, x}` (`RO.Valid`, `RO.Dist`
    never in combat/lockdown, `RO.NextN` = clock or last+1, `Announce` on
    Start, `Close` on Stop/Award/Re-roll/Disenchant; receiver: `CanLead`
    sender, in my group via `Compat.UnitForGUID`, newer n) → `ROLLBAR_SHOW/
    STOP`. `Sync.GROUP_CHANNELS` {RAID, PARTY} + `GROUP_TYPES` {LR}: handled
    at once (never buffered, inside instances), any other type on them is
    dropped ("not allowed on RAID"); `Sync:SendGroup(dist, msg)` (one piece,
    ALERT, pcall'd transport, `Sync.groupFailed`). `UI/RollBar.lua`
    (`ShortRoyaltyRollBar`, `SIZES.rollBar` 440 × 64 under the reminder box,
    `Bar.Offer/MineText/LeftText`, `Bar:Roll` MS 1-100 / OS 1-99 / pass,
    `settings.rollBar`, Settings → Display switch). Hand out:
    `Core/Handout.lua` (`HO`): `night.give = { {i, g, at, k = win|de|rule,
    done = ml|trade|hand} }`, `night.de`, `night.rr`; `SK.DB.lootRules =
    {on, low, high, items}` (targets roll|me|rr|de|guid, local); pure
    `Mode/RuleFor/MatchCandidate/NextRR/Recipient/Owed/ForTrade/
    Disenchanters/Settle/RangeText`; `HO:Owe/Give` (master loot from the
    open window, else range check → whisper, else `InitiateTrade`)/
    `MarkGiven(entry)/Disenchant/SetDisenchanter/SetItemRule`;
    LOOT_OPENED rules (master looter only, never a reserved item);
    TRADE_SHOW puts the partner's owed items in (max 6), TRADE_CLOSED +1 s
    settles by bag count. Compat: `RandomRoll`, `MasterLoot()` (GetLootMethod
    + raid/party index), `LootSlotOf`, `MasterLootCandidates`,
    `GiveMasterLoot` (legacy globals, Forever's GroupLootFrame.lua calls
    them), `InTradeRange`, `InitiateTrade`, `TradePartner` ("NPC"),
    `BagCount`, `FindBagItem`, `PutInTrade` (PickupContainerItem +
    ClickTradeButton), `HandoutCalls`, `Compat.handout` counts;
    `SendChat(text, kind, target)` whispers. LootTab: `handBtn` "Hand out
    (n)" (`LT.giveMode`), `BuildGive/RefreshGive` (deMenu, rulesSwitch,
    low/highMenu, ruleList, ruleTarget → `LT.ruleTo`, giveList, Give/Trade,
    Mark as given), `deBtn` Disenchant, `LT.GroupMembers`, `LT.GiveRows`,
    `LT.TargetText`. `/sr debug` "Roll window" and "Hand out" lines. Tests
    `tests/v0170_handout_spec.lua` + security case; pictures
    `loot-night-handout.png` (preview `lootMode=give`), `loot-rollbar.png`
    (`shot=rollbar`). TESTING 114–118. Unverified in game: all of it,
    especially whether GiveMasterLoot/ClickTradeButton work from an addon
    and whether Forever has master loot at all.
- **v0.16.8 (released 25 Nov on `main`, owner: "push to main with these changes and the ready for raider stuff"; ships v0.16.7 too;
  owner: "add a change where you can create dungeon groups as well - for
  UBRS being the main one"; owner's answers: **anyone** can make one,
  **UBRS only**, **raids only** count for attendance / Raider check, **no
  reserves** for now):** `SK.Data.DUNGEONS` (Data/Attunements.lua: `ubrs`
  "Upper Blackrock Spire", short UBRS, size 10 from Forever's Map 229
  MaxPlayers via wago.tools build 1.60.1.71091; `dungeon = true`, status
  "none" = nothing checked, the Seal of Ascension key isn't). RaidBoard:
  `Board.Instances()` (raids then dungeons; `Raid`/`ParseKeys` use it),
  `IsDungeonKey`, `IsDungeon(ev)` (keys non-empty, all dungeons), `Kind`,
  `MAX_MEMBER_GROUPS` 3, `GROUP_OVER` 6 h, `LiveBy`, pure `MayManage(board,
  id, who, isLead, isMember)` (lead rank, or a dungeon group's maker while a
  member), `CanManage(id, guid)`, `ManageView(ev)` (UI). `MergeEvent(board,
  e, now, isLead, isMember)`: non-lead `by` only for dungeon events, member,
  `eb` = maker or lead, cap. `MergePlace`, `RG.MergeSlot`,
  `RA.MergeBlock(…, isLead, isMember)` use `MayManage`. Actions Create
  (non-lead: dungeons only, cap), CreateSeries (room ≤ cap), Cancel/
  CancelSeries/SetRaids (+ a member's group stays dungeons)/SetPlace/RG
  Move/CycleMark/Setup/Fill/RA save use `CanManage`. Left out of dungeon
  groups: `Att.EventsNow`, `Board.ReserveRaids`, `LN.Tonight`, the planner's
  raid clash days, the Reserve loot button. UI: `RT.Manage()` replaces
  OfficerView for per-raid controls (line-up click, row menu, Groups,
  Assignments, ··· "Cancel this dungeon group"); keyChips/grpKeys over
  `Board.Instances()`; `RT.ToggleKey` never mixes kinds; day box for
  everyone: `box.dkeys` (after the time for members, beside Repeat for
  officers), `RT.FormKeys(officer)` (members: dungeon keys, default UBRS),
  label NEW RAID OR DUNGEON GROUP / NEW DUNGEON GROUP, Create raid / Create
  group. Older clients reject UBRS events ("unknown raid", no strikes).
  Tests `tests/v0168_dungeon_groups_spec.lua`; picture
  `raids-calendar-dungeon.png`. TESTING 105–107. Officer guide: add a
  dungeon groups line on release.
- **v0.16.7 (never released on its own, shipped in v0.16.8 on 25 Nov; owner asked whether the
  guild's rule "automatically promoted to Raider when they have had at least
  80% attendance over a two-month period" can be tracked; owner's answers:
  "signed and been available at raid start … for 80% of the raids in a 2
  month window … 13 out of the last 16 raids", bench counts, "Raider in both
  areas"):** `Core/Promotion.lua` (`SK.Promotion`): pure `Raids(records,
  now)` (attendance records started in the last `DAYS` 60, start check
  over), `Covered` (records reach back `FULL_DAYS` 56), `AttendedIn(rec)`
  (On time / Late / Bench), `Check(records, now, players)` (players =
  main → its characters; % of ALL raids; `MIN_RAIDS` 8; `PCT` 80), `Text`,
  `RaiderRank(members)` (rank named exactly Raider(s), else a "raider" rank
  that isn't Trial), `StepsToRaider`, `CanPromoteTo(me, idx)`,
  `Annotate(rows, records, now, members)` (r.promo = {attended, raids, pct,
  ready, covered, steps, todo}), `NoticeText`; `Pr:MakeRaider(r)` (planner
  status r + one `Compat.GuildPromote(name)` per press, `pending` guard
  `PROMOTE_WAIT` 15 s), `Pr:Notice` (one chat line ~200 s after login,
  OfficerView). `Compat.CanGuildPromote/GuildPromote` (`C_GuildInfo.Promote`
  has no HasRestrictions; `SetGuildRankOrder` does, not used). RosterPlan
  rows carry `chars`. Planner: Status pill "Ready" (filled), status menu
  starts with "Make Raider (status and guild rank)", summary "N ready for
  Raider"; Character page Officers row "Raider check". Nothing promotes
  without a press. Tests `tests/v0167_raider_check_spec.lua`. TESTING
  103–104. Unverified: whether Promote takes the roster name "First
  Surname". Officer guide: add a Raider check section on release.
- **v0.16.6 (released 23 Nov on `main`, owner: "push to main"; owner: an officer
  "can't see the officer part even after typing /sr officer", rank "Loot
  Master"; the owner: "my rank is 'Addon Jesus' … add this too"):**
  `Board.IsLeadRank` also accepts "loot master(s)"/"lootmaster" and "addon jesus"
  (all lead-rank powers: raids, attendance, officer roster, Reserve+).
  Older clients still reject that officer's raids/changes until they
  update. TESTING 102.
- **v0.16.5 (released 23 Nov on `main`, owner: "Push to main"; an officer read the
  answer buttons as tabs, owner: "Do it"):** raid detail labels
  `RT.answerLabel` "YOUR ANSWER" (`RT.SIGN_LABEL_H` 18, everything below
  moved down via `RT.SIGN_Y`) and `RT.officerLabel` "OFFICERS" left of the
  key chips (officers only; `sub` now stops at it). TESTING 101.
- **v0.16.4 (released 23 Nov on `main`, owner: "push to main"; the GM's list, owner
  relayed 23 Nov):** non-officers: sign up per raid (existed), a date range
  of "can't come" that also answers raids made later; officers: a roster
  column with everyone's away dates, and one table per raid with everyone's
  status (existed: the Raids line-up). Built: `Abs.DeclineClashes(now,
  all)` (all = when marking days: y/t too; else only raids I haven't
  answered), run on `RAIDS_UPDATED` (2 s debounce) and 20 s after login
  (`Abs:OnLogin`), so raids made later get Can't come and a later Sign up
  sticks. `RP.AWAY_AHEAD` 90 (was 28), `RP.AwayRuns/RunText`, rows carry
  `selfAway`; the Away cell tooltip lists ranges. The shared away field
  stays ≤ 40 dates (older clients' `Merge.FIELDS.away` limit). TESTING 97–98.
  Also (owner's screenshot, 23 Nov): "away" stayed after clearing: an
  empty `Abs.Field` was nil (no `u`), so `Abs.Of` picked an alt's older
  copy; now an empty field still goes out once `saved.u` exists. And
  removing a sign-up: status **"x"** (`Board.REMOVED`, kept so the removal
  syncs; `ValidSignup` accepts it, never with `w`; older clients reject it),
  `Board:RemoveSignup(id, guid)` (own account characters, or officers →
  `b` = officer; also resets In/Bench to "-"), `Board.SignupOf` (nil for
  removed) used for every "my sign-up" read, `LineUp`/`Counts`/
  `Att.Counted`/planner Signed column skip "x". Line-up right-click =
  `RT.rowMenu` (`W.PopMenu`; `RT.RowItems`: Open their character, Remove
  from this raid); `W.List` onClick now also passes the row frame.
  TESTING 99–100.
- **v0.16.3 (released 22 Nov on `main`, owner: "push to main"; owner: "run some
  tests on the raid section as a whole to spot bugs or errors", the GM
  reported bugs not yet named):** `tests/v0162_raids_scenario_spec.lua`
  walks an officer's and a member's evening through every view, the
  calendar's day box on every day, groups/assignments/menus/import/cancel
  series, a full RB round trip into an empty board. Fixes: pure
  `Board.ReserveRaids(board, now)` (upcoming with decided instances) for
  the Loot raid menu/default and `Rem.Raids` (no reminders for TBD nights);
  `RS.MAX_DIGEST` 150 (was 60 < `MAX_STORED`); raid detail `sub` line
  anchored left of the key chips (officers). TESTING 96.
- **v0.16.2 (released 22 Nov on `main`, owner: "push to main"; owner's screenshot:
  "fix the text going outside the box & button"):** `W.Button` doesn't
  resize on `SetText`, so `DrawDay` sets `box.away`'s width: full box
  (`RT.DAY_W - 2*SP.m`) for "Not away … after all", the rest beside the
  `awayUntil` menu (`RT.AWAY_MENU_W` 170) for "I'm away". TESTING 93.
  Also (owner: "its saying 3 away but there aren't 3 people away"): the
  Calendar's count used `Abs.AwayOn` per **character**, and every alt
  carries (or inherits via `Abs.Of`) the player's away days. Now
  `Abs.Players(guild)` (= `Alts.Groups` over members) and `AwayOn(guild,
  at, groupOf)` return one guid per player (the group's main); `MonthGrid`
  builds the groups once. `Abs.Of` only follows two-way family links.
  Tooltip "N players away". TESTING 94.
  Also (owner: away should show on the raid even if not signed up):
  `Board.AwayRows(board, ev, ctx, rows, officerDir)` (pure) = one row per
  player away that day with no sign-up on any of their characters (status
  "a", `statusName` "Away", `awayOnly`); officer-set days only when
  `officerDir` is passed (`RefreshUpcoming` passes it for `OfficerView`),
  so members never see them. Appended to the Raids line-up (not to
  `LineUp`, so Groups/Auto-fill/Discord/bot text are unchanged); owner:
  Away stays a separate label but counts with Can't come, `RT.OutText(rows)`
  → "3 can't come (1 away)" (away = away-only rows + declined rows marked
  away); clicking such a row opens the character (no In/Bench).
  TESTING 95.
- **v0.16.1 (released 22 Nov on `main`, owner: "push to main"; owner's Wide
  screenshot: "Why is ony/ench/seen etc so cramped together and
  unreadable?"; "Note is the least important part as it will be clickable
  to expand. The rest should be easily viewable."):** planner columns
  (`Roster.PLAN_COLUMNS`) Name 116, Spec 60, Ony 40 / Ench 42 / Seen 52
  `align = "CENTER"` (List headers centre too, `W.List`), Note = the rest at
  Normal (56). `Roster.PLAN_GROW` shares a wider window's extra room over
  every column (Note 8 %). Cause: List cells are `width - 16` wide, so
  Ench had 14 px; v0.15.0 grew only Name/Spec/Note. TESTING 92.
- **v0.16.0 (released 22 Nov on `main`, owner: "push to main"; owner: "the ability
  to create recurring raids would be very useful"; "after signing up and the
  raid is no longer TBD" → go to the soft reserves):** events carry `sr`
  (series id = the first raid's id; `ValidEvent` str ≤ 80; RB carries it).
  `Board.WeeklyStarts(firstAt, weeks)` (same local time), `Board:Create(keys,
  at, sr)` (sr true = itself), `Board:CreateSeries(keys, firstAt, weeks)`
  (≤ `MAX_WEEKS` 12, room check first, all or nothing), `Board.SeriesFrom`,
  `Board:CancelSeries`. Limits: `MAX_EVENTS` 60 **live** (not cancelled,
  `Board.LiveCount`) + `MAX_STORED` 150 in all (v0.15.1 keeps 30 in all).
  UI: day box `repeatMenu` (`RT.RepeatItems`, `settings.newRaid.weeks`),
  `RT:CreateRaid` returns (first, why, count); ··· "Cancel this and the N
  later in the series"; raid detail `reserveBtn` (signed y/t, not TBD, not
  cancelled; "Reserve loot n/limit") → `LootTab:ShowRaid(id)`. Tests
  `tests/v0160_series_spec.lua` + security case. TESTING 88–91.
  Also (owner, screenshot: "remove this part and instead make it possible
  to enter a date range"): the Calendar's "Away every" weekday chips
  (`RT.calWeek`, `Abs:ToggleWeekday`) are gone; day box `awayUntil` menu
  (`RT.AwayItems`, `RT.awayDays`, up to `Abs.RANGE_DAYS` 28) + `away`
  button → `Abs:SetRange(fromAt, days)`; on an away day it reads "Not away
  10-14 Dec after all" → `Abs:ClearRun(at)` (pure `Abs.Run/DayAt/
  RangeText`). DB migrate clears our own `away.w` once (u = now);
  weekdays received from older clients still count.
- **v0.15.1 (released 22 Nov on `main`, owner: "push to main"; owner 22 Nov: "there shouldn't really be a
  limit, let them make it whenever they want"):** `Board.AHEAD` 400 days
  (only clearly broken dates refused; older clients keep 60 and pick far
  raids up later). Day box: `canMake` checks the start time (StartAt with
  the form's minutes), the time menu redraws, `box.result` wraps on its own
  lines under Create. TESTING 87.
- **v0.14.1 (released 22 Nov on `main`, owner: "push to main"): item names on the Loot page** (owner, 22 Nov,
  screenshot of "item 16900" rows: "WoWhead should have an API we can use,
  if not … somewhere else … reliable and updated frequently"). Cause:
  Forever's data holds only 4 of Onyxia's 20 items (raid loot held back),
  so the client can't name them. **Wowhead not used** (terms forbid
  scraping; its tooltip JSON isn't a public API; addons can't go online
  anyway). `tools/loot.js` now also reads each item page's
  `{{#data:Itemtip}}` box (name, quality, icon, slot, type; batched
  `prop=revisions`) and Forever's ItemSparse `OverallQualityID`; writes
  `SK.Data.LOOT_ITEMS[id] = { name, q, icon, slot, type, f }` (f = in
  Forever's data: its name/quality win). Kept lists keep their looks.
  `R.ItemLook(id)` (game name/quality/icon first, then the list; icon
  path `R.ICON_PATH .. icon`), `R.SlotText`, `Compat.ItemQuality/
  QualityHex`. `UI/LootTab.lua`: `LT.ItemName/ItemText(id, noIcon)` (inline
  `|T…|t`, `SIZES.itemIcon` 14), `LT.ItemTip` on every item list
  (game tooltip if known, else slot + "not in the game's data yet"),
  `byName` column sorts, Reserves rows A–Z. Loot workflow now **daily**
  (it never ran: 0 runs on 22 Nov although active since 16 Nov).
  Tests `tests/v0141_loot_names_spec.lua`; pictures loot*.png (icon
  stand-in squares in the preview; Blizzard icons aren't in the repo).
  TESTING 84–85. Unverified in game: whether `Interface\Icons\<name>`
  paths load in Forever (else blank icons; the game's file IDs once known).
- **v0.15.0 (released 22 Nov on `main`, owner: "push to main"; owner: "We need to
  make the UI bigger so things aren't being cut off" → "Build that"): window
  width setting.** `Theme.WIDTHS` normal 960 / wide 1200 / wider 1440,
  `settings.window.width`, `Theme.SetWidth(choice)` (called from
  `Main.ApplyLook` in MainFrame's OnInit, before any page builds) sets
  `SIZES.window[1]`/`contentW` and re-runs every `Theme.OnWidth(fn)` sizer;
  each UI file registers one (before its `AddTab`) that recomputes its
  widths and calls `Theme.Grow(columns, key | {key = px}, extra)` (columns
  keep `base`, flexible ones get `extra` = contentW − `BASE_CONTENT_W` 744).
  **New width-dependent constants must go in a sizer**, never plain
  file-level `S.contentW` maths. Settings: `widthMenu`, Reload now when the
  width differs from `Theme.width`. Planner: Name 124, Level/iLvl 40.
  `FitScale` still shrinks a window bigger than the screen. Tests
  `tests/v0150_width_spec.lua`; picture `settings.png`. TESTING 84–86.
  The preview draws Normal width only. The v0.14.2 entry below ships in it.
- **v0.14.2 (never released on its own, shipped in v0.15.0; owner 22 Nov: "Remove the + feature
  altogether, we don't need it"):** the planner's level/item level gains
  are gone: `RP.Record/Gain`, `HISTORY_DAYS/GAIN_DAYS`, rows
  `levelGain/ilvlGain`, Summary `gained` ("N this week"), the
  `SK.DB.rosterProgress` default (cleared in `migrate`), preview `ILG`.
  The owner had found the gains misleading (history only started when
  each officer installed v0.13.0). Don't bring back item level tracking
  unless asked (proposed: shared per-player history; owner declined).
- **v0.14.0 (released 21 Nov on `main`, owner: "Push to main"; officers'
  second round, owner relayed the list): raids from the calendar, attendance at
  the start time.** Owner's answers (21 Nov): third status **Social**; late
  login = **Late if within 15 min**; several instances = **one reserve
  list** for the night.
  - Planner: tier "b" reads **Off** (`RP.TIER_NAME`); status `s` Social
    (`OD.Valid` accepts r/b/s; v0.13.0 clients reject "s" entries, counted
    as rejects, no strikes); `PLAN_STATUS` s = 4 in Auto-fill.
  - Events: `rs` = instance keys "hyjal,ony" ("" = to be decided, then
    `raid = "tbd"`); `raid` = first key so v0.13.0 shows the first
    instance (and drops TBD nights). Pure `Board.ParseKeys/Keys/Raids/
    EventName(ev, short)/EventSize/AttRaid/RaidFields`, `Board:Create(keys
    | key, at)` (≤ `AHEAD` 60 days), `Board:SetRaids(id, keys)` (+
    `RaidGroups.Rehome`). `DAYS_SHOWN` removed.
  - Groups per instance: `RG.SlotId(ev, key)` = id (one instance, no rs)
    or `id .. "@" .. key`; `SplitId/SlotIds`; `Layout/Move/CycleMark/Fill/
    Setup/Plan(…, key)`; Bench/Available clear every instance's group;
    `Digest` tags "G<key>:"; `RS.raidKeys` and `Prune` include them.
  - Reserves: `R.EventPicks(st, ev)` (max limit) and `R.EventLoot` (union);
    LootNight learns new drops under `ev.raid` (not TBD).
  - UI `RaidsTab`: no `new` view (saved "new" → calendar); Calendar click =
    the **day box** (`BuildDay/CalendarDay(cell, frame, i)/DrawDay/
    CloseDay`, `RT.NewRaidForm()` = `settings.newRaid {minutes, keys}`,
    `RT.ToggleKey`): "I'm away this day" for everyone, officers New raid.
    Raids detail: `keyChips` (officers) beside the title. Groups:
    `grpKeys` chips, `RT.grpKey`; TBD shows a hint. `RT:Description()`
    per view (Calendar sentence); `Refresh` calls `MainFrame:UpdateHeader`.
  - Sign-ups: `w` = when changed from y to t/n (`Board.ChangedAt`; cleared
    on y; `ValidSignup` w ≤ u, not with y; RB carries it; old relays strip).
  - Attendance v2 (`rec.v = 2`, no `total` so v0.13.0 rejects it):
    `NewCheck/AddCheck(rec, t, online, names, signups, places)`; `o[guid]`
    "s" (online at a check ≤ start + `ON_TIME` 2 min, or the record's first
    check) / "l" (later, within `LATE_FOR` 15 min); `w`, `pb` (place b);
    `Rows` → full/late/missed/maybe/declined + `changed/changedLate`
    (`CHANGED_LATE` 24 h); `Totals` adds `changed/changedLate/signedUp`.
    `Att:Tick` for any lead rank (`IsLeadSelf`, no /sr officer):
    `RequestRoster` before the start, checks start..+15 min, `Close` after
    (prints, `AttendanceSync:Share`). `Merge` v2: s beats l, newest u
    brings signed/w/pb; v1/v2 never mix. Group recording (Snapshot/Begin/
    Stop/Resume/End raid) removed; v1 records still display.
    UI: columns Changed / No-show / <24h, `RT.BeforeText`.
  - Tests `tests/v0140_spec.lua` + security cases; v0.8.0 recording tests
    removed. Pictures `raids-calendar-day.png`, `raids-multi.png`,
    `raids-groups-multi.png` (preview `dayBox=1`, `multi=1`), planner and
    attendance re-rendered; `raids-new.png` removed. TESTING 75–83.
    Officer guide updated 21 Nov for v0.14.0 (making raids, instances, groups, attendance, planner words; 2 pictures).
- **v0.13.0 (released 21 Nov on `main`, owner: "push to main"; built from
  "build that"): the raid roster planner** (officers' feedback 21 Nov; three mock-up
  rounds in `docs/proposals/raid-roster-planner.md`; officer: static roster,
  table only, statuses Raider/Backup not tied to ranks, click a name → the
  Character page, click a note cell → notes).
  - `Core/OfficerDir.lua` new kinds: `t` tiers ("mb-" for T/H/D; v0.10.1
    `r` roles read as mains), `s` status r/b, `d` away days "2026-12-09,2026-12-10" (officer-set),
    `m:<member>:<author>` per-officer notes (by must equal author; legacy
    `n` shows as its writer's note; `SetMyNote` moves it). `TiersOf/
    StatusOf/AwayOf/NotesOf`, `SetTier/SetStatus/ToggleAway(guid, day)/
    SetMyNote`.
    `Split` returns kind, member, author. MAX_ENTRIES 4000. OfficerSync sends
    60 per OR (`MAX_ITEMS`), reads 120 (`MAX_RECEIVE`).
  - `Core/RosterPlan.lua` (pure): `Build(ctx)` one row per player (alts by
    officer link or `Alts.Groups` folded into the main; Alt-rank characters
    left out), short spec names `SHORT_SPEC`, `View(rows, {role A|T|H|D|N,
    status, needs, search})` (role → section rows: mains, backups,
    unsorted whose `Data.GuessRole` fits; headers with at-60/attuned/away),
    `Counts`, `Summary/SummaryText`, `GroupSort(cmp, isDesc)` (keeps headers
    on top in either sort direction), `DefaultOrder`, `AgeText`, away
    `AwayDays(officerDays, selfAway, now)` (next `AWAY_AHEAD` 28 days, officer
    days and the player's own `Absences`), `AwayText` ("9-15 Dec", "Every
    Tue"), rows `awayText/awayClash` (a raid that day, `ctx.raidDays`)/
    `awayNow` (next 7 days → header "AWAY THIS WEEK: …"); progress `Record/Gain`
    (`SK.DB.rosterProgress`) were removed in v0.14.2.
  - `UI/RosterTab.lua`: the Officers chip shows the planner
    (`BuildOfficers/RefreshOfficers`; `PLAN_COLUMNS` with `click` cells drawn
    as pill buttons via List `decorate/update`; `W.PopMenu` cell menus,
    `Roster.CellItems`; note box `BuildNotes/OpenNotes/SaveMyNote`;
    `settings.planner` {role, status, needs}; `Roster.signupsFor` turns the
    Seen column into Signed). `W.Chip:SetText`, `W.PopMenu` are new widgets.
  - Away (owner: numbered week chips were "quite bad", then week squares
    "kinda meaningless … want to use brain as little as possible", "should
    just be a mini-calendar that's linked to the raids calendar"): planner
    column `away` shows `awayText` (red on a raid clash); click →
    `Roster:OpenAway`, a month popup (`BuildAway/DrawAway/ShiftAway`, reuses
    `RaidsTab.MonthGrid`: raid days underlined, the player's own away days
    outlined, officer days filled red; click a day → `OD:ToggleAway`).
  - `UI/CharacterTab.lua`: officers get an Officers section (`OfficerRows`
    with an Away row; also for players without data, in column B) and an
    "Alt of" menu top right. `UI/MainFrame.lua`
    `TALL` 200, `TallH/SetTall` (`settings.window.tall`), ··· "Taller window".
  - `RaidGroups.AutoFill(L, raidKey, pct, plan)`: Raiders before Backups,
    officer-set mains for the signed-up role before backups.
  - Tests `tests/v0130_planner_spec.lua`; v0101 UI test rewritten. Pictures
    `roster-planner*.png` (preview `rosterView=planner`, `planRole`,
    `planMenu`, `noteOpen`, `planAway`; `screen=character&offCard=1`). TESTING 67–74.
    Officer guide updated 21 Nov for v0.13.0 (Roster planner section, 2 pictures).
- **v0.12.0 (released 20 Nov on `main`, owner: "push to main"): our own Discord
  bot** (owner: "I want it to be our own rather than something we use
  externally"; earlier: Discord "shouldn't require any PC programs"). Setup
  and owner steps: `docs/DISCORD-BOT.md` (Discord app, free Cloudflare
  account, 5 GitHub secrets, run the workflow, add the bot). **Not deployed:
  needs the owner's accounts.**
  - `discord-bot/` (plain JS, no runtime deps, Node 22 tests `npm test` with
    `node:test` + `node:sqlite` as a D1 stand-in): `src/index.js` (fetch →
    Ed25519 check `src/verify.js` → `handle(interaction, deps)`), `/link
    character` (`links` table), `/raid-post` (officers: Manage Events /
    Manage Server / Admin or `OFFICER_ROLES`; opens a modal, deferred reply,
    posts or PATCHes the same message), buttons `su:y:TANK|HEALER|DPS`,
    `su:t`, `su:n`, `copy` (raid found by message id; closed 3 h after the
    start). `src/code.js` parses the addon's code (**";"-separated** because
    the game's EditBox reads "|" as escapes): `SR1;id;key;name;size;at;sent`
    + `Name;y|t|n;ROLE;i|b|;u` lines; `cleanName` keeps letters/space/'/-.
    `src/post.js`: `mergeRows` (newest u wins per character; In/Bench only
    from game), `fields`, `buildPost` (allowed_mentions none), `addonText`
    ("Name signed up tank" lines for `Board.ParseImport`). D1 schema
    `migrations/0001_init.sql`; raids pruned 14 days after the start.
  - `.github/workflows/discord-bot.yml`: on main pushes to `discord-bot/**`
    or by hand; tests, then (if the secrets exist) creates/finds the D1
    database, fills `database_id` in wrangler.toml, applies migrations,
    `wrangler@4.160.0 deploy`, puts Worker secrets, `scripts/register.js`
    (commands, `interactions_endpoint_url` = the workers.dev URL, invite
    link). ci.yml has a `bot` job. `.pkgmeta` ignores `discord-bot`.
  - Addon: `Board.BotCode(ev, rows, signups, now)`, raid ··· menu **Post with
    the Discord bot** (officers, `RT:CopyBot`). Tests
    `tests/v0120_bot_spec.lua`. TESTING 63–66.
  - Not built: automatic posting/scheduling, reminders before the raid,
    raids created from Discord (the addon stays the source of truth).
- **v0.11.0 (released 20 Nov on `main`, owner: "push to main"; built from "Do that
  but without BiS lists"): OXM-inspired raid tools** (our own build; never
  copy OXM's code/design/art). Steps 1–5 of the OXM review, no BiS.
  - `Core/RaidGroups.lua`: `board.slots[id][guid] = { n, m, u, by }` (n =
    group 0..size/5, m = "l" late / "e" leaving early / "a" absent / "");
    pure `Groups(raidKey)`, `ValidSlot/MergeSlot`, `SlotOf`, `Layout(board,
    ev, rows)` (groups, unplaced, bench, available, declined, marks);
    `RG:Move(id, guid, {kind=group,n}|bench|available, swap)` (sets In via
    `SetPlace`), `CycleMark`. Invite & arrange: pure `Want`, `InvitePlan`,
    `NextMove(members, want)` (set/swap); `RG:Setup(id)` one step per press
    (none → invite 4; party needing >5 → `ConvertToRaid`, restricted = button
    press; raid → invite rest + `StartArrange`, GROUP_ROSTER_UPDATE 0.3 s
    debounce, `ARRANGE_FOR` 30 s, `ARRANGE_MOVES` 80). Auto-fill: `TARGETS`
    tanks/healers per size, `DpsKind`, pure `AutoFill(L, raidKey, pct)`
    (healers round-robin, tanks then DPS melee→ranged→caster from group 1,
    rest bench; skips away and duplicates), `RG:Fill` (pct from 60-day
    `Attendance.Totals`).
  - `Core/Absences.lua`: `SK.DB.away = { d = {[date]=true}, w = {[1..7]=true},
    u }`, profile field **`away`** `{ d = {dates}, w = {weekdays}, u }`
    (`Merge.FIELDS.away`; `Profile:SetAway`), pure `Weekday/IsAway/Field/Of/
    AwayOn`; marking away answers Can't come to clashing sign-ups.
  - `Core/RaidAssign.lua`: `board.assign[id][key] = { name, o, lines = {{t,
    g}}, u, by, x }`, `TASKS` (12 fixed), `CleanName` (≤ 30), `ValidBlock/
    MergeBlock/Blocks/JobsOf`, `AddBlock/DeleteBlock/AddLine/RemoveLine/
    TogglePlayer/CopyLast`. Boss names are typed (never guessed IDs).
  - RB carries `gs` (keys `G:id|guid`) and `as` (`A:id|key`); in `Digest`
    and `Prune`. `Compat`: `RaidMembers` (index, subgroup), `GroupState`,
    `PartyNames`, `IsLeaderOrAssist`, `InviteUnit`, `ConvertToRaid`,
    `SetRaidSubgroup`, `SwapRaidSubgroup`.
  - UI `RaidsTab`: views upcoming, **groups**, **assign**, calendar (+ away:
    right-click a day, "Away every" chips `RT.calWeek`, cell `away`/
    `awayCount`), new, attendance. Groups: drag (`StartCarry/DropOn`,
    `RT.dropTargets`) or click-pick/click-place, right-click mark. `RT.MineText(su,
    place, group, jobs)`. `Data/Attunements.lua` raid `short` names.
  - Tests `tests/v0110_groups_spec.lua`, `v0110_absences_spec.lua`,
    `v0110_assign_spec.lua`, security case. Pictures `raids-groups.png`,
    `raids-assign.png` (preview `raidsView=groups|assign`). TESTING 57–62.
    Officer guide doc updated 20 Nov for v0.11.0 and the v0.12.0 bot (Groups,
    Boss assignments, Away days, Our own Discord bot + officers picture).
- **OXM review (20 Nov; v0.11.0 built from it):** owner: "We should do something
  exactly like this" (oxm.gg). `docs/proposals/oxm-review.md`: OXM is a free
  website + Discord bot (already supports Forever, never reads the game);
  most of it can't run in an addon; proposed A (use OXM for Discord) and/or
  B1–B6 in-addon (split roster with groups, set groups in game, absences,
  assignments, auto-split, BiS). Never copy OXM's code, design or art.
  Waiting on the owner's choice.
- **v0.10.2 (released 20 Nov on `main`, same go-ahead): raid calendar**
  (step 3, last of the officers' asks we're building; automatic scheduling
  dropped by the owner). `UI/RaidsTab.lua`: view `calendar` (everyone),
  pure `RT.MonthGrid(year, month, board, now, me)` (42 cells from Monday,
  raids per local day, cancelled left out, `mine`/`place`) and
  `RT.ShiftMonth`; `BuildCalendar/RefreshCalendar` (cells, up to
  `CAL_PER_DAY` 3 raid lines + "+N more"), `RT.calMonth` (nil = this
  month), `RT:CalendarDay` (officers: a day 0–13 days ahead → New raid with
  `newRaid.day`). Tests `tests/v0102_calendar_spec.lua`; picture
  `raids-calendar.png`. TESTING 55–56.
- **v0.10.1 (released 20 Nov on `main`, same go-ahead as v0.10.0): Officers view on the Roster**
  (step 2 of the officers' asks). `Core/OfficerDir.lua`:
  `guild.officerDir["r|n|a:" .. guid] = { v, u, by }` (roles "THD" subset,
  note ≤ `NOTE_MAX` 300 via `CleanNote`, alt = main GUID or ""), pure
  `Valid/Merge/RolesOf/RolesText/NoteOf/AltOf/Rows(guild, dir, filter, att)`
  (alts under main: officer link, else `Alts.Groups`), `Set`/`ToggleRole`
  (CanLead). `Sync/OfficerSync.lua`: **OR** (WHISPER entries to
  `AttendanceSync.Targets`, 5 s debounce, waits while paused) and **OQ**
  (WHISPER `{k = {[key] = u}}` ~110–140 s after login, answered with newer
  entries); sender, receiver and `by` must be lead rank. UI: RosterTab
  `officerChip` (OfficerView only; `settings.roster.officer`), `offPanel`
  (list 470 + editor: role chips, Alt-of menu, note EditBox + Save,
  `Roster.AttendanceText`, 30-day `Attendance.Totals`). `/sr debug`
  "Officer roster" line. Tests `tests/v0101_officer_roster_spec.lua`,
  security case. (Picture `roster-officers.png` removed in v0.13.0: the
  Officers view is now the roster planner.)
  TESTING 52–54. Officer-set roles aren't used in raid line-ups yet.
- **v0.10.0 (released 20 Nov on `main`, owner: "I need this live asap for testing"): In or Bench, Discord by copy and paste.** The
  officers' asks (review `docs/proposals/officer-roster-and-calendar.md`);
  owner's answers 20 Nov: Discord "shouldn't require any PC programs";
  attendance "essentially the same thing so leave as is"; members **should
  see** In / Bench; no raid schedule ("should be able to make them
  whenever"); "You decide and start building. I need this live asap".
  Order chosen: (1) this, (2) officer roster (roles, notes, alt links,
  attendance %), (3) calendar month view.
  - `RaidBoard`: `board.places[id][guid] = { v = i|b|-, u, by }`,
    `ValidPlace/MergePlace` (by must be lead rank), `PlaceOf`, `SetPlace`
    (officers), in `Digest` and `Prune`; `LineUp` rows get `place`/
    `byOfficer`, sorted In, Bench, rest; summary `placedIn/placedBench/
    inRoles`; `CountsText` switches to "In n / size: …  ·  Bench n".
    Sign-ups may carry `b` (officer who imported; `MergeSignup(…, isLead)`).
  - Discord: `DiscordText` (`<t:at:F>` timestamps, names by role, In/Bench),
    pure `ParseImport(text, members)` (full name or unique first name ≥ 3
    letters; role/status words on the line, else the last heading line;
    unmatched lines returned), `Board:Import(id, entries)` (keeps a sign-up
    without `b` = the player's own). `RaidSync` RB carries `pk`; S items
    carry `b`; keys `P:id|guid`.
  - UI: line-up column *Raid* (In/Bench); officers click = cycle, right-click
    = character; `RT.MineText(su, place)`, `RT.PLACE_TEXT`; ··· menu Copy
    for Discord (all) and Import sign-ups from Discord (officers):
    `DebugWindow:AskText(title, hint, button, onSubmit)` (editable box,
    `Debug.asking`), `RT.DoImport`. Overview `o.nextRaid.place`.
  - Tests `tests/v0100_raidroster_spec.lua`, security case. TESTING 49–51.
- **v0.9.4 (released 19 Nov on `main`, owner: "push that to main"): transmute
  cooldowns "49d 19h"** (owner's screenshot 19 Nov, Jheri Ashur's Transmute:
  Arcanite and Earth to Life; Data says 47 h / 23 h). Cause: `GetTime()` is
  32-bit milliseconds and wraps every 2^32 ms = **49d 17h 2m**; a cooldown
  started before the wrap reports `startTime` past it, so `start + duration
  - GetTime()` was 4294967.296 s too long. Fix: `Compat.TIMER_WRAP`;
  `SpellCooldownRemaining` subtracts it when `start > GetTime()` and clamps
  to `duration`; `RecipeCooldown` subtracts it when the value is over half
  a wrap; `ProfBoard.CooldownLeft(expires, now)` (Cooldowns view and the
  Character tab) fixes copies shared by older versions. Tests
  `tests/v094_cooldown_wrap_spec.lua`; TESTING 48.
- **v0.9.3 (released 19 Nov on `main`, owner: "push to main"): clearer send errors.** A member's v0.9.0
  `/sr debug` (18 Nov, Andreas Wlock, `Player-6945-0009889D`, level 59; the
  "Andreas Sham" of the v0.8.2 report is likely their alt): no Lua errors,
  receiving fine (171 received, 40 with data), but **Send errors 71, last:
  GeneralError** (`Enum.SendAddonMessageResult` 9, the game's catch-all; no
  hint in Blizzard's source), 67 messages sent, 0 offline. Cause unknown.
  Also: Chakra Petch "0 texts ok, 5 failed" on their client (cosmetic).
  Built: `Sync.NoteFailure` → `Sync.failures["DIST T reason"]` (max
  `FAIL_KEYS` 20) + `Sync.recentFails` (last `FAIL_RECENT` 5 with target);
  `Commands.FailureLines` in `/sr debug`; `Sync.QUIET_FAILS.GeneralError`
  doesn't count towards the `SEND_FAIL_WARN` nag. Tests
  `tests/v093_send_failures_spec.lua`; TESTING 47. **Next:** read their
  next report's "Failed sends by kind" line.
  **Owner's v0.9.2 `/sr debug` (19 Nov, Pocus Hocus, level 60):** the same
  nag: Send errors 6 of 11 messages sent, last GeneralError; 0 Lua errors.
  So it isn't one player. Also seen: Short Words **heard 2** WP (witnesses
  receive in game; asked 0 = the WQ hadn't gone out yet or was skipped),
  **whispers skipped 2** (v0.8.2 offline tracking acts), attendance AQ
  sent 2. Guild key "Short Royalty-CAMWOWEU5Realm3PvE" for the owner vs
  "Short Royalty" for Andreas: `GetGuildInfo`'s realm is only returned when
  the guild's realm differs from the player's; the key is local, so this is
  fine (it has always been this way). Unproven idea for GeneralError:
  whispers to players on another server ID (owner 6937, Andreas 6945).
- **v0.9.2 (released 18 Nov on `main`, owner: "push to main"): Milestones without Grats** (owner, 18 Nov:
  "remove the automated messages that can be sent from the milestones
  section. as well it shows '...' as if truncating the times"). Removed the
  Grats button, `Feed.GratsText` and the `grats` field from new feed
  entries (old saved entries may still have it, unused); time column
  `Ov.WHEN_W` 52 (was 34). Preview + overview/accent/before-after pictures
  re-rendered.
- **v0.9.1 (released 18 Nov on `main`, owner: "push to main") also: Short Words Alt-F4 fix** (guild: "you can
  do 5, alt-f4 and it doesn't save and then have more attempts"; owner:
  "build the main fix", i.e. without the optional "not seen live" leaderboard
  mark, which is still an idea). Addon data saves only on logout/reload, so
  `Sync/WordsSync.lua`: WP/WQ/WA (table in "Sync protocol"); witnesses keep
  `SK.DB.words.witness[guid] = { d, p, at }` (most rows per day, days
  today ±1, pruned at login); the field is `c` on the wire because every
  message's `p` is the protocol. `SW:Play` returns "checking" for the daily
  word while `WS:Checking()` (from login until WQ + `CHECK_FOR` 10 s; not
  when nobody can be asked). `WS:Restore` only for today, only our account's
  GUIDs, only if more rows than the local game; rows `{ w = "", p, hidden =
  true }` (`SW.Keys` skips them); a finished restored game is recorded and
  published. Honours `settings.share.words` and sync pauses (limits: alone
  online, or quitting inside an instance, still works). A griefer in the
  guild could answer with fake colours (costs someone tries; accepted).
  Tests `tests/v091_words_witness_spec.lua`; TESTING 45. Unconfirmed in game.
- **v0.9.1 (released 18 Nov on `main`, owner: "push to main") also: reserve reminders** (guild: a "passive
  aggressive one" at logon if signed up without reserves, a stronger one on
  raid day / in the raid group; owner: **no sound**, raid day = **from
  00:01** on the raid's day, local time). `UI/ReserveReminder.lua`: pure
  `Rem.Pick(raids, now, inRaid, tonightID, inCombat)` → `{kind = "login" |
  "day", ev, title, text}` (day: signed y/t and DayStart(at)+60 ≤ now ≤
  at + LootNight.AFTER, or in tonight's raid group; login: signed, raid
  within `AHEAD` 7 days), `Rem.Raids(now, me)` (Board.Upcoming + this
  character's sign-up/picks/limit/lock); `Rem:Check(reason)` login (+40 s,
  either kind, once), joined (GROUP_ROSTER_UPDATE), tick (60 s; day kind
  every `REPEAT` 1800 s), update (RESERVES_UPDATED hides when done). Box
  `ShortRoyaltyReserveReminder` (`SIZES.reminderBox` 400 × 56, under the
  flight box): accent for login, spark for day; Reserve → Loot page; one
  chat line; never in combat. Officer
  **Remind in raid chat** on Loot night (`LT:RemindRaid`, `Rem.RaidChatText`,
  OpenChat "/ra …"). Picture `loot-reminder.png` (`shot=reminder`).
  TESTING 43–44.
- **v0.9.1 (released 18 Nov on `main`, owner: "push to main"): the creator counts as an officer** (owner, 16
  Nov: "Just give me access to all these things. I'm the addon creator and
  they're fine with it."). `RaidBoard.CREATORS = { ["Player-6937-001743F0"]
  = true }` (their main; the GUID the owner-only Profit view used) →
  `CanLead(guid)` true while a member (not `leftAt`); used by raids,
  attendance (`AS.Targets` now uses `CanLead`), Reserve+ ledger/locks/sync
  (receivers check the sender with `CanLead`). Still needs `/sr officer`
  for the officer tabs. Alts aren't included (only GUIDs every game knows;
  add an alt's GUID to the table if the owner asks). Everyone needs v0.9.1
  for the owner's changes to be accepted. TESTING 42.
- **v0.9.0 Reserve+ (released 16 Nov on `main`, owner: "Let's push this to
  main"; built from "Start building these"):** soft reserves with bonus points (the guild's TBC system:
  Kerath Raidcheck + Gargul), **inside Short Royalty**, sidebar **Loot**
  (`/sr loot`). Rules/plan: `docs/proposals/loot-addon-plan.md` (owner: 1+
  reserves per raid set by officers, same item twice = double bonus one
  roll, points per character + item, **no cap**, reset on win, bonus even if
  the boss wasn't killed, bench gets it if online at the lock, reserver
  always beats non-reserver, ties: more points then re-roll, changes by
  hand / penalties below 0 / moves / undo, reserves visible to all).
  - `Core/Reserves.lua`: officer-only **ledger** `guild.reserves.ledger[id]`
    (kinds n/w/a/m/s/p/l/x, never edited, replayed in (c, id) order;
    `Replay` → points, bonus, picks per raid, loot lists, lines), `Rank`,
    `NightGrants(picks, where, won)`, `BenchAtLock`, `LootList` (Data +
    kind l), picks `guild.reserves.picks[raidId][guid] = {i, u}` (player
    or officer writes; locked → officers only), locks `{by,u,x,b,s}`
    (bench state + copy of reserves), `PicksOf` (lock copy if locked,
    counts, limit), `ReservedBy`, `RaidCheck`, `PruneNights` (raid board
    deletes raids after 7 days; points never live on raid records).
  - `Core/LootNight.lua` (officer, local `SK.DB.lootNight`): `Tonight`
    (3 h before to 8 h after a raid's start), CHAT_MSG_SYSTEM rolls via
    `Compat.ParseRoll` (from `RANDOM_ROLL_RESULT`), LOOT_OPENED via
    `Compat.LootItems` (GetNumLootItems/GetLootSlotInfo/GetLootSlotLink as
    in Forever's LootFrame.lua; quality ≥ 3; learns unknown items as kind
    l), ENCOUNTER_END kills, `Award` (kind w), `EndRows`, `SaveNight` once.
  - `Sync/ReserveSync.lua`: **LE** history (accepted only if the SENDER is
    lead rank: `by` is just text), **LP** reserves `q` + locks `k` (field
    `q`, not `p`: p/s/v are taken by every message), **LQ** weekly
    fingerprints.
  - **Loot lists without typing (owner: "future proof this ... rather than
    having to do anything manually"):** `R.LootList` = Encounter Journal
    (`Compat.JournalRaidLoot`/`JournalState`: Forever ships Mainline
    Blizzard_EncounterJournal behind `GameRulesUtil.EJIsDisabled`; wago had
    no journal tables on 16 Nov; read at login +35 s, `R.journal`) +
    `Data/Loot.lua` **GENERATED by `node tools/loot.js`** (warcraft.wiki.gg
    MediaWiki API: the raid's loot page → `{{loot|quality|Title}}` entries
    (common/poor dropped) → item pages' wowhead `item=` external links →
    one ID per item (forever link > in Forever's ItemSparse > lowest, so no
    SoD 228xxx copies) → checked against Forever's ItemSparse; never
    Wowhead pages) + ledger kind l (drops/officers). `.github/workflows/
    loot.yml` reruns it daily since v0.14.1 (and by hand) and commits Data/Loot.lua to
    main only if a list changed (active once on main). Onyxia = the wiki's
    Classic page until a Forever page exists; `RAIDS` in tools/loot.js
    lists the page names to try (update when the wiki names them).
  - `UI/LootTab.lua` (Reserves / Points / History / Loot night / Rules),
    item tooltip line (`Tooltip.ReserveText`, same switch as the guild
    lines), `/sr debug` "Reserve+" block (`Commands.ReserveLines`, incl.
    `Compat.LootMethodName`: the gate for replacing Gargul). Tests
    `tests/v090_reserves_spec.lua`, `tests/v090_lootnight_spec.lua`.
    Pictures `loot*.png` (preview `screen=loot`). TESTING.md 30–40.
  - Reserving happens on the Loot page, not the Raids sign-up (simpler).
  - **Replacing Gargul later:** plan section "Replacing Gargul" (gate:
    does Forever allow master loot in raids).
- **v0.8.2 (released 16 Nov on `main`, owner: "push to main"):
  "No player named X is currently playing" fix** (owner: "It appears to be
  this addon. Why?"). Cause: our WHISPERs (PR replies in BULK, RQ, AR/AQ)
  to players who had just logged off; the game prints
  `ERR_CHAT_PLAYER_NOT_FOUND_S` once per undeliverable piece, and the roster
  `online` flag can be 120 s stale. `Sync.goneAt` / `IsGone` / `MarkGone`
  (drops queued whispers to that name; `GONE_HOLD` 120 s, cleared by any
  message from them, `MarkBack`), set by a send result "offline", by
  "X has gone offline." (`ERR_FRIEND_OFFLINE_S`) or by the not-found line.
  `Sync.SystemFilter` on CHAT_MSG_SYSTEM (`Compat.AddChatFilter` →
  `ChatFrameUtil.AddMessageEventFilter`, verified in the forever source;
  Blizzard skips filters for secret messages) hides the not-found line only
  if we whispered that name in the last `WHISPER_HIDE` 30 s (timed from
  each piece's send callback). Patterns are built from the client's own
  global strings (`Compat.NotFoundName/WentOfflineName`). `Flush` →
  `SendItem`. Tests `tests/v082_offline_spec.lua`. TESTING "Still worth a
  look", first item. Unconfirmed in game.
- **v0.7.2 (released 14 Nov on `main`, owner: "Push to main"):
  Short Words on flights** (owner: "Go as that's a good idea" to: small box,
  not the whole window; closes on landing; Settings switch, default on).
  `UI/FlightWords.lua`: PLAYER_CONTROL_LOST (+0.5 s) and `Compat.OnTaxi`
  (`UnitOnTaxi("player")`, in Forever's UnitDocumentation, SecretArguments
  AllowedWhenUntainted) → pure `Flight.Offer(enabled, inCombat, onWords,
  daily, me)` → box `ShortRoyaltyFlightWords` (`SIZES.flightBox` 320 × 56,
  `flightBoxY` 140, in UISpecialFrames). Play sets `settings.wordsView` and
  opens the window; `Flight.opened` only when the window wasn't already
  shown. Landing = PLAYER_CONTROL_GAINED or a 3 s `OnTaxi` ticker; closes
  the box and the window if the box opened it. `OnLogin` checks after 3 s
  (reload mid-air). `settings.flightWords` (Settings → Display). Unverified
  in game: TESTING 15–17. Picture `short-words-flight.png` (`shot=flight`).
- **v0.7.1 (released 14 Nov on `main`, owner: "post to main"): guild streak** (owner: "Add that
  then", after a guildmate asked for a Discord-style "streak together"; the
  real NYT Wordle can't be used: addons have no internet and the content is
  the NYT's). A day counts when `SW.GUILD_MIN` (3, chosen by me; tell the
  owner it's one number) players played the daily word, won or not; today
  counts once it has enough, otherwise the streak runs to yesterday. Data:
  new top-level profile field **`wd`** = daily days played (last
  `SW.HISTORY` 60), validated by `Merge.FIELDS.wd`; kept **out of `words`**
  because v0.7.0's `words` check rejects unknown keys (an unknown top-level
  field is accepted). `SW.DaysField` (seeds from `d.day` for v0.7.0 saves),
  `SW.GuildCounts`, pure `SW.GuildStreak(counts, today, min)`,
  `SW:GuildStreakNow` keeps `SK.DB.words.guildDays` (max players seen per
  day, ~400 days) and `guildBest`. UI: Daily page status
  `Words.GuildStreakText`; `SW.ShareText(game, streak, guildStreak)`.
  Tests in `tests/v070_words_spec.lua`; TESTING.md 13.
  Also in v0.7.1 (guild asked): `wordMiss` is red `#943636` (was dark grey),
  on tiles, keys and tooltip patterns; and (owner) a **colour-blind toggle**
  under the keyboard, left of Share / Next word (`settings.wordsColourBlind`,
  `Words.Tone(state)`, Theme `wordHitCB/NearCB/MissCB` = orange #D9711F /
  blue #3B82C4 / grey #3A3A40). TESTING.md 14.
- **v0.7.0 (released 13 Nov on `main`, owner: "Push to main"): Short Words** (owner: "build Short
  Words. One word a day mode and a free for all mode where they can keep
  going. Leaderboard for today, all time. Separated by mode."). Not called
  Wordle (NYT trademark).
  - Words: `tools/words.js enable1.txt scowl/data/scowl-pre.txt` (sources in
    its header) → `Data/Words.lua`: `WORDS_ANSWERS` (1836 SCOWL size-35 base
    words also in ENABLE, minus a hand blocklist of rude/slang/plural words,
    shuffled with a fixed seed) and `WORDS_VALID` (8636 ENABLE five-letter
    words, sorted), each one long string (5 chars per word; binary search,
    no tables). SCOWL's licence notice must stay in that file.
  - `Core/ShortWords.lua` (pure + `SK.DB.words`): `Day(now)` from
    `EPOCH` 1794528000 (13 Nov 2026 UTC = #1, new word at UTC midnight),
    `Answer(day)`, `IsWord`, `Score` (greens first, repeats counted),
    `Guess`, `RecordDaily/RecordFree`, `Streak`, `Board(entries, mode,
    period, today)`, `Entries(guild)`, `ShareText`. Daily game is
    **account-wide** (`SK.DB.words.daily`, `game.guid` = who started it; an
    alt can't replay). Free game per character. Stats per character in
    `SK.DB.words.chars[guid]` = `{ d, ds, f, ft }` (see the file header).
  - Shared as profile field **`words`** (results + "20110,22222" patterns,
    never letters), checked by `Merge.FIELDS.words`; older clients accept it
    as a plain extra field. `Profile:SetWords` commits: daily at once, free
    at most every `SW.FREE_PUBLISH` 120 s (each profile change goes to every
    addon user). `settings.share.words` (Settings → Sharing) drops it in
    `Profile.Public`.
  - `UI/WordsTab.lua`: sidebar group **Games**; page tabs Daily / Free for
    all (`settings.wordsView`), Today / All time chips (`settings.wordsBoard`),
    one `W.List` per board (`Words.COLUMNS`). Typing = an invisible EditBox
    focused only after clicking the board (Esc / leaving the page releases
    it); on-screen keys too. Theme `wordHit/wordNear/wordMiss`, `SIZES.tile/
    key`, `Theme.Square`, texture `icon-words`. `/sr words`.
  - Tests `tests/v070_words_spec.lua`; pictures `short-words*.png`
    (preview `screen=words`, `wordsView`, `wordsBoard`, `wordsDone`).
    TESTING.md 6–12.
- **v0.6.0 (released 12 Nov on `main`; owner 13 Nov: "looks fine"): the redesign.** The owner picked
  from `docs/design/v0.6-directions.html` (audit + directions; brief in
  `docs/prompts/next-design-v2.md`): **B (sidebar)**, **pink** default
  accent, **no themes**, **add Inter**, yes to moving the Overview's
  Professions/Recipes cards, and "all of the screens bother me, update them
  all". Built:
  - Window 960 × 600; `Theme.SIZES.sidebar` 184, `pageHead` 60,
    `contentW` 744 (use it, never `window[1]`, for page widths).
    `MainFrame:AddTab(key, title, module, { group, desc, icon, nav })`;
    groups guild / crafting / settings; `module:Description()` for a
    changing sentence (Overview). Sync status + guild line (or "Update: X is
    out", `Main.UpdateText`) at the bottom of the sidebar;
    `Main.StatusText(paused, why, errors)`, `Main.GuildLine`.
  - **One accent** (`Theme.COLOR.accent/accentLit/accentDeep/onAccent`):
    `settings.accent` pink | gold | class, `Theme.SetAccent(choice,
    classRGB)` repaints textures painted with `Theme.Solid(tex, "accent")`
    or `Theme.Tint`. UI files may not name "gold" or "beard" (design_spec).
    `Theme.InkOn` picks black/white text by WCAG contrast.
  - **Inter** (`Media/Fonts/Inter-Regular.ttf`, OFL `Inter-OFL.txt`; Chakra
    Petch's licence renamed `ChakraPetch-OFL.txt`): `ShortRoyaltyInter11..20`
    families in `Media/Fonts.xml`, `Theme.body` from `settings.font` (inter |
    narrow) set in `MainFrame:OnInit` (`Main.ApplyLook`); changing it needs
    a reload (Settings shows *Reload now*, `Compat.ReloadUI` = `C_UI.Reload`,
    verified in the forever source).
  - Widgets: `NavItem`, `SubTabs`, `Switch`, `Slider` (sets on mouse-up),
    `Swatches`, `OptionsButton` (··· menu, `:Run(text)`), `Card` (label +
    panel rows with chevrons, bars, notes; `W.CardText`), `StatStrip`,
    `SettingsCard` (`:AddSwitch/:AddControl/:Finish/:Control`),
    `RecipeTip`/`CraftersLine` (short tooltip; details while Shift is held,
    `Compat.ShiftDown`, redrawn on MODIFIER_STATE_CHANGED via `W.tipRow`),
    `List:SortWith(fn)` (sort without a column).
  - Screens: Overview = stat strip + Needs a look + Raids + Milestones
    (`Ov.Stats/NeedsRows/RaidRows/DescriptionText`; Guild/Health/
    Professions/Recipes rows are gone; `Overview.Recipes(index)` feeds
    `ProfessionsTab.BoardStatus`). Roster 6 columns, `Roster.NeedsLook`
    (orange !), `ShowOldestFirst/ShowWithoutAddon/ShowOldVersions`
    (`ByData/ByVersion/ByOldVersion`), ··· menu. Professions page tabs
    (`Prof.views`, "All recipes" renamed **Recipes**), slim nudge bar with
    Open (`nudgeBar`). Settings General/Advanced (`settings.settingsView`).
    Crafters is titled **Find a crafter**. Quiet Whisper links.
  - Preview rebuilt; pictures re-rendered (`docs/images/`, incl.
    tooltips, settings-advanced, accent-gold/class, before-after(-professions));
    the v0.5.7 look is kept in `docs/images/before-v0.6/`. TESTING 187–196.
  - Not done / ideas: compact or transparent window, colour themes (owner
    said no for now), EllesmereUI accent (not checked).
- **v0.5.7 (released 12 Nov on `main`): cooldown fix** (owner's screenshot 12 Nov:
  Etay Summermoon had 54 "Ready" cooldowns for ordinary Tailoring recipes).
  Cause: `GetRecipeCooldown` returns the short global cooldown for every
  recipe right after a craft, so every recipe got into `cooldownSpells` and
  `cds` and was shared. Fix: `tools/recipes.js` now also reads Forever's
  **SpellCooldowns** (max of CategoryRecoveryTime/RecoveryTime ≥ 60 s) →
  `SK.Data.RECIPE_COOLDOWNS` (15 recipes, build 1.60.1.70888; the rest of
  Data/Recipes.lua unchanged); `RecipeDB.HasCooldown` filters the scan,
  `cooldownSpells` (cleans old entries), BuildSelf/SetScan `cds`,
  `ProfBoard.Cooldowns` (hides other players' bad data) and the Character
  tab. Tests `tests/cooldowns_v057_spec.lua`; TESTING 186.
- **v0.5.6 (released 12 Nov on `main`): levelling tools REMOVED** (owner, 12 Nov: "I want to rollback the changes
  for levelling, route, shopping list and profit. They're just not working
  as intended and requires more work from you to get right. So, remove for
  now."). Gone: `Core/Shopping.lua`, `Core/Prices.lua`, `Core/Route.lua`,
  `UI/ProfPanel.lua` (owner chose to remove the panel too), the Professions
  views levelling/route/shopping/profit (`VIEWS` = board, recipes,
  cooldowns; a saved removed view falls back to board), Crafters "+ List",
  Shift-click to add, the item-tooltip shopping line, `/sr profit`,
  `/sr panel`, the Prices/TSM debug lines, Compat price/merchant/item-count/
  ShiftDown/ProfessionsFrame/OnRecipeSelected, their tests and pictures, DB
  defaults (saved `shopping`/`vendorBuy`/`unlocked` are left alone, unused).
  **Kept (owner chose):** skill-up colours (`W.SkillUpText/SkillUpTip`,
  `RecipeDB` ranges, colour check), where to learn (`Core/Learn.lua`,
  `W.LearnLines`, now without a recipe-item price; `SK.Money` in Init for
  trainer costs), the All recipes Show filter, who wears it. `RecipeDB.SkillUps`
  and `Learn.Trainable` stay (tested, unused) for the rework. The notes on
  v0.4.4–v0.5.5 below describe the removed code (git history has it). Lessons
  in PLAN.md section 13. **Don't rebuild them unless the owner asks**; plan
  the rework with them first.
- **Released:** v0.5.5 on `main` (11 Nov: professions upgrade from PLAN.md
  section 14: where to learn, shopping upgrades, route with recipes to learn,
  panel beside the profession window, filters, who wears it; the unreleased
  steps v0.5.0–v0.5.3 shipped inside it, so code comments say v0.5.0–v0.5.5;
  next release is v0.5.6), after v0.4.8 (11 Nov: cheapest levelling route,
  open to everyone), after v0.4.7 (11 Nov: colour-check fix, Profit hidden
  and owner-only), after v0.4.6 (11 Nov: Profit, menu hover fix), after
  v0.4.5 (11 Nov: shopping list) and v0.4.4
  (11 Nov: levelling helper, crest icon, tagline removed everywhere in game,
  links to the renamed repo) and v0.4.3 (11 Nov, character model, released
  from another chat). **Two chats
  have pushed to `main`:** always `git fetch origin main` and merge before
  pushing to it, and check the newest CHANGELOG version first. Releasing =
  owner says "put it on main": merge `main`, date the CHANGELOG heading,
  bump the README badge, push `main` (automatic release).
- v0.4.6 = **Profit** (step 3) and the menu hover fix (`W.Menu` rows used a
  solid texture on the HIGHLIGHT layer, which draws over text; now
  BACKGROUND, shown on enter). TESTING 155–160. **Get the owner's `/sr debug`
  "Prices:" line** (TESTING 156): the Auctionator/TSM calls are unverified.
- (Removed in v0.5.6, history:) **Profit was hidden and owner-only (owner, 11 Nov: "I don't want others
  seeing this just yet whilst I make money"; "sr profit is only for me")**:
  the Profit view only shows after `/sr profit` (`SK.DB.unlocked.profit`,
  account-wide, toggles; not in `/sr` help), and only on the owner's account
  (`Prices.OWNERS` = their main's GUID; `Prices.IsOwnerAccount` also accepts
  any character in `SK.DB.account`, so alts count). For anyone else
  `/sr profit` prints the help like any unknown command, and a hand-edited
  `unlocked.profit` does nothing. The code is public, so it's hidden, not
  secret (the owner was told). Ask whether the route planner goes behind
  it too (asked 11 Nov, answer unclear). The
  README doesn't list it (an owner-approved exception to "What's inside lists
  everything"); don't advertise it in README/CHANGELOG until the owner says.
  Prices themselves are local and never synced. The owner has **TSM only**
  (no Auctionator).
- v0.4.8 = **cheapest levelling route** (step 4, the
  last of PLAN.md section 13), **open to everyone** (owner, 11 Nov). TESTING
  163–166. `Core/Route.lua`: `Route.Chance(range, skill)` = 1 below yellow,
  else (grey - skill) / (grey - yellow) (the original game's rule, an
  estimate for Forever), `Route.Gain` (orange gives `ups`), pure
  `Route.Plan(recipes, from, to)` (per point the lowest net cost per
  expected point; priced before unpriced; consecutive points merge into
  steps; crafts rounded up per step; a last `{ stuck, from }` step when
  nothing gives points), `Route.Recipes` (learned recipes with a range;
  net = cost minus resale from `Prices.Recipe`), `Route.AddToShopping`.
  UI: Professions view `route` (shares `settings.levelProf`; target = the
  profession's current max; `ROUTE_COLUMNS`; "earn …" when net < 0).
  Tests: `tests/route_spec.lua`. The README pictures no longer show the
  Profit chip (owner-only); `docs/images/profit.png` was removed.
- **v0.5.0 (in v0.5.5) where to learn** (PLAN.md 14). Data:
  `Data/Recipes.lua` `SK.Data.RECIPE_ITEMS[recipe] = { item, learnAt }`
  (1682; link = `ItemXItemEffect` → `ItemEffect` with **TriggerType 6
  ("learn") whose SpellID is the recipe itself**; kept only if in
  `ItemSparse`, named, not "OLD/TEST/…", and `RequiredSkill` = the recipe's
  profession; learnAt = `RequiredSkillRank`; lowest learnAt wins). Spot
  check: trainer recipes (Bolt of Linen, Azure Silk Hood…) have none;
  Pattern: Red Woolen Bag 5772 → 6688 @90. `ItemSparse.BuyPrice` is NOT
  used (every item has one). `Core/Learn.lua`: trainers remembered on
  TRAINER_SHOW/UPDATE (`Compat.TrainerServices`: GetNumTrainerServices,
  GetTrainerServiceInfo, …SkillReq, …Cost; matched by lower-case spell
  name within the trainer's profession, recipes with a recipe item
  excluded, ambiguous names skipped) → `SK.DB.trainer`; the game's text
  (`Compat.RecipeSourceText` = probed `C_TradeSkillUI.GetRecipeSourceText`,
  plus `disabledReason`) stored during scans → `SK.DB.recipeSource`;
  `Learn.Lines` (pure wording), `W.LearnLines` in every recipe tooltip
  (`W.SkillUpTip`) and the Crafters panel; Levelling "N to learn at your
  trainer" (`Learn.Trainable`). `/sr debug` "Where to learn" and
  "Trainers" lines (TESTING 167–170).
- **v0.5.1 (in v0.5.5) shopping upgrades.** `Prices.Make(itemID)`
  (reagent cost per item via a recipe you know, depth ≤ 3) and `Prices.Buy`
  now picks vendor / ah / **make** (`Prof.ViaText`); `Shopping.Expand`
  (raw materials, `settings.shopRaw`, rows get `make`, `Shop.Cost` skips
  them), `Shopping.ItemNeed` (cached, dirty on SHOPPING_CHANGED/BAG/BANK) →
  `Tooltip.ShoppingText` on item tooltips (shown even with crafter lines
  off), `Shopping.TSMList` ("i:1,i:2"; **TSM accepting it is unverified**,
  TESTING 174). Tests: `tests/shopping2_spec.lua`.
- **v0.5.2 (in v0.5.5) route with recipes to learn.**
  `Route.HowToLearn` (recipe item with a price via `Prices.Buy`, or a
  remembered trainer; cheaper wins), `Route.Recipes(skillLine, known,
  toLearn)`, `Route.Plan` honours `learnAt`, adds `learnCost /
  (min(grey, to) - skill)` per point until paid, puts `learn` on the first
  step and the cost once in the total. `settings.routeLearn` (default on),
  chip "Recipes to learn". `Prices.Batch(fn, ...)` caches `Buy` per item
  during a refresh (Route, Profit). TESTING 175–177.
- **v0.5.3 (in v0.5.5) panel + filters.** `UI/ProfPanel.lua`: own
  frame `ShortRoyaltyProfPanel` (strata HIGH) anchored TOPLEFT to
  `ProfessionsFrame` TOPRIGHT (`Compat.ProfessionsFrame` = rawget global;
  Blizzard_Professions loads on demand) on TRADE_SKILL_SHOW (+0.2 s, own
  trade skill only), hidden on TRADE_SKILL_CLOSE; selected recipe via
  `Compat.OnRecipeSelected` = `EventRegistry:RegisterCallback(
  "ProfessionsRecipeListMixin.Event.OnRecipeSelected")` (fired in
  Blizzard_ProfessionsRecipeList.lua with recipeInfo). Content: next step
  from `Route.ForProfession` (new; also used by RefreshRoute), `W.SkillUpText`,
  `W.LearnLines`, guild crafters, profit line only when unlocked; pure
  `ProfPanel.Lines`. `settings.profPanel`, `/sr panel` (in help), Hide
  button. Filters: All recipes "Show" menu (`Prof.SHOW_ITEMS`, pure
  `Prof.FilterRecipes`). Mock-up `docs/mockups/panel.html` →
  `docs/images/panel.png` (render.js PAGES). Tests: `tests/panel_spec.lua`.
  TESTING 178–181. **Unverified in game:** the anchor and the EventRegistry
  event.
- **v0.5.5 who wears it.** `Core/GearIndex.lua`: pure
  `GI.Build(profiles)` (item IDs from shared gear links, once per person),
  `GI.Wearers` (online first), `GI.Text`, `GI.Search` (loaded names, ≥ 3
  letters); dirty on PROFILE_UPDATED/SELF_UPDATED/ROSTER_UPDATED. Item
  tooltips "Guild: worn by …" (same setting as crafters, label renamed);
  `/sr who <link|id|name>` (`Commands.Who`, in help). Tests:
  `tests/gear_index_spec.lua`. TESTING 182–183.
- **Guild-shared prices: dropped** (owner, 11 Nov: "I don't think price
  sharing is what we should add at all"). Don't propose it again unless asked.
- **Redesign (owner, 11 Nov: "the interface is now very cluttered"; likes
  FojjiCore, EllesmereUI and Polestar):** to be done in a separate chat from
  **`docs/prompts/next-design-v2.md`** (v0.6.0). Licences: Polestar GPL v3
  (github.com/fitzforge/polestar), EllesmereUI custom all rights reserved,
  FojjiCore All Rights Reserved: **inspiration only**, never code/art.
- **v0.8.0 (released 15 Nov on `main`, owner: "push to main"): Raids, sign-ups and attendance**
  (owner: "Build this now"; GM asked for in-game sign-ups + attendance
  incl. bench). Plan and reasoning: `docs/RAID-OFFICER-TOOLS.md`.
  **Owner decisions:** no Blizzard calendar (v0.4.0 "interacted weirdly
  with the in-game calendar" and made the addon feel unnecessary); people
  without the addon "will just have to download the addon" (no manual
  adding); only **Officer and Raid Leader ranks** make raids; officer tools
  behind a command like `/sr profit` → **`/sr officer`**; left early goes in
  the **late** column; spreadsheet = On time & whole raid / Late / Didn't
  attend + separate Bench tick.
  - `Core/RaidBoard.lua`: `guild.raidBoard = { events, signups }`. Event
    `{ id = by..":"..c, by, c, raid, at, u, x, eb }`, sign-up `{ s = y|t|n,
    r = TANK|HEALER|DPS, u }`. `IsLeadRank(m)`: rankIndex 0 (GM) or rank name
    words "officer(s)" / "raid leader(s)" / "raidleader" / "raid lead"
    (like `IsAltRank`; confirm the guild's real rank names in `/sr debug`
    "Guild ranks"). Every receiver checks `by`/`eb` against its own roster.
    Pure `ValidEvent/ValidSignup/MergeEvent/MergeSignup` (newest `u` wins,
    copies known fields only, `MAX_EVENTS` 30, `MAX_SIGNUPS` 100), `Prune`
    (7 days after start), `Upcoming`, `Digest` (djb2 per raid), `LineUp`
    (from v0.4.0), `Readiness`, `Text`, `DayStart/StartAt`. Actions
    `Create/Cancel/SignUp`, `MyRole` (`SK.DB.raidRole[guid]` or
    `Data.GuessRole`), `OfficerView()` = `SK.DB.officer[guid]` and lead rank.
  - `Sync/RaidSync.lua`: **RB** (GUILD, raids + sign-ups, ≤120 items, sent 3 s
    after a change) and **RD** (GUILD digest once per session ~75 s after
    login). RD answers after a random 2–8 s; `heard[key] = u` suppresses
    duplicates; holding newer than a passing RB → answer; missing a listed
    raid → own RD (max every 5 min). Older clients ignore both.
  - `Core/Attendance.lua`: only with `OfficerView()`; `guild.attendance[id]`
    (local, never sent, max 200). Tick 15 s; starts in a raid group
    (`Compat.InRaidGroup/RaidMembers`: `GetRaidRosterInfo` + `UnitGUID
    ("raidN")`, name fallback via `Identity:ResolveSender`) within 30 min
    before to 6 h after a raid; snapshot every 120 s and after
    ENCOUNTER_END (success), never in combat/lockdown (`pendingSnap`); each
    snapshot counts the time since the previous (≤10 min, from the start).
    Rows: full (first ≤ start+10 min and missed ≤10 min), late, missed
    (signed y/t, never in group), declined; bench auto = signed and online
    not in group ≥ min(30 min, half). `ToggleBench` overrides. Stops 15 min
    after leaving the group, 6 h after start, or End raid; Resume. `Sheet`
    (tabs or commas, ticks = 1), `Totals` (pct = (full+late)/(full+late+missed)).
  - UI `UI/RaidsTab.lua` (Guild group, after Character; icon `icon-raids`):
    page tabs Raids / New raid / Attendance (officer tabs hidden otherwise).
    Overview Raids card starts with the next raid (`o.nextRaid`).
    `/sr raids`; `/sr officer` (not in the `/sr` help; prints help for
    non-officers). `/sr debug` "Raids (v0.8.0)" block (`Commands.RaidLines`).
  - Tests `tests/v080_raids_spec.lua`, security cases in `security_spec`.
    Test stub: `time(t)` now uses `os.time(t)` for tables; `W.raid`.
    Pictures `raids*.png` (preview `screen=raids`, `officer=1`,
    `raidsView`, `attView`). TESTING.md 18–29.
- **v0.8.1 (released 15 Nov on `main`, owner: "push to main"): attendance for every officer, no
  spreadsheet** (owner: "We didn't want anything in a spreadsheet anymore.
  everything should be inside the addon itself for the officers to see").
  Removed `Attendance.Sheet`, Copy as spreadsheet, `settings.sheetCommas`.
  `Sync/AttendanceSync.lua`: **AR** (WHISPER, one record, `Attendance.Copy`)
  to `AS.Targets` = lead-rank members online with the addon, sent when a
  recording ends or Bench changes (`Share`, 5 s debounce, waits while
  `Sync:IsPaused`); **AQ** (WHISPER, `{k = {[id] = {s, u}}}`) to each
  officer ~90-120 s after login; answer with records they lack or hold
  older (max 30, last 90 days). Sender and receiver must be lead rank.
  `Attendance.ValidRecord`, `Merge` (more snaps wins, ended beats running
  at equal snaps, a record being recorded keeps its body; Bench per guid
  `{v, u}` newest wins; v0.8.0 booleans read as u = 0), `BenchOf`, record
  `u`. UI: "recorded by" line. Tests in `v080_raids_spec` (v0.8.1 block) and
  `security_spec`. TESTING 28 replaced.
  - Officer guide (Claude Docs, shared by the owner with officers):
    https://claude.ai/artifact/GaQGQPCgpAQZrz6HTXBnSs . Update it when raids change.
  - Also in v0.8.0 (guild asked): the flight box (`Flight.Offer`) offers only
    today's daily word and returns nil once it's done (no free-for-all offer).
  - **Unverified in game:** everything; especially rank-name matching,
    `GetRaidRosterInfo`/`UnitGUID("raidN")` inside a raid instance, guild
    roster "online" inside instances, whether tabs survive Copy into Sheets.
- **Next:** v0.8.1 is released; get TESTING.md 6–29, then what they pick from
  PLAN.md (craft requests, levelling rework, raid reminders/invites…). Still useful from v0.5.5: TESTING 167–169, 181–185.
- **Earlier:** the levelling tools (PLAN.md section 13) are all
  built. **FojjiCore review (11 Nov): `docs/FOJJICORE-REVIEW.md`** (All
  Rights Reserved: features only, never code). Top pick: recipe sources from
  Forever's data (`ItemSparse` RequiredSkill/RequiredSkillRank/BuyPrice for
  recipe items; probe `C_TradeSkillUI.GetRecipeSourceText`). **Owner: "add
  all of this in"** → plan in **PLAN.md section 14** (v0.5.0 recipe sources
  incl. trainers remembered at `TRAINER_SHOW` via `GetTrainerServiceInfo/
  SkillReq/Cost`, v0.5.1 shopping upgrades, v0.5.2 route with unlearned
  recipes, v0.5.3 docked panel + filters, v0.5.4 guild prices after owner
  decisions, v0.5.5 who-has-item). **Forever data only** (wago.tools product `wowf`), never
  Retail/Classic. Don't copy Profession Master (All Rights Reserved).
- **Skill-up colours checked 11 Nov**: 102 match; the 13 differences were all
  a skill-0 read (fixed in v0.4.7, released 11 Nov; TESTING 161). The
  route planner can build on the colours; confirm 0 differ after v0.4.7.
- **Officer roster + raid calendar (20 Nov, proposal only):**
  `docs/proposals/officer-roster-and-calendar.md` (what exists vs the
  officers' asks; Discord two-way sync needs an outside bot + companion
  program; proposed order 1–6). Waiting on the owner/officers.
- **Open questions for the owner:** see "Waiting on the user" below.
- Handover prompt used to start the next chat: `docs/prompts/next-chat.md`.

## The person you're working with
- **Not a developer**, often on their **phone**. Explain steps in plain
  language, keep replies short, and put long material in repo files.
- Wants you to **push back** on bad ideas and to **plan first** for big changes.
- Relays questions and requests from guild members.
- **Never claim anything works in game** until they confirm it. Everything so
  far is tested only against a stubbed WoW API.

## Platform facts (verified, keep using the same sources)
- Forever client **1.60.1** (live build **70790** at launch; the API source
  matches it), Mainline (12.x) UI with Midnight "secret value"
  restrictions. TOC game type `camelot` (alias `forever`).
- TOC **`## Interface: 16001`**: **confirmed in game** on 5 Nov 2026.
  Single TOC with no suffix. The BigWigs packager detects it as Forever.
- **Confirmed in game on 5 Nov 2026** (owner's first `/sr debug`):
  - `SendAddonMessage(..., "GUILD")` returns **0 (Success)** and arrives,
    even though `C_ChatInfo.AreOutgoingAddonChatMessagesRestricted()` returns
    **true**. That flag only gates Blizzard's esports CooldownBroadcaster.
    **Never use it to block sending**: trust the send result (v0.2.5).
  - Our AceComm callback gets **`true`/`false`** ("did it send"), not
    Blizzard's numeric `SendAddonMessageResult`: ChatThrottleLib passes
    `(arg, didSend, code)` and AceComm forwards only `didSend`.
    `Sync.SendOutcome` handles both (v0.2.6 fix: v0.2.5 counted `true` as an error).
  - Addon-message sender = **"First Surname"** with a space, exactly like the
    roster name. `UnitFullName("player")` returns the surname as the *realm*
    (`"Pocus", "Hocus"`). `GetGuildInfo`'s realm is an internal name
    (`CAMWOWEU5Realm3PvE`).
  - Player GUIDs (`Player-6937-…`) stay the same between logins.
  - The real release zip is `ShortRoyalty-vX.Y.Z-forever.zip`. The owner first
    installed GitHub's "Source code (zip)" by mistake (version "dev",
    LibDataBroker and LibDBIcon missing).
  - `C_QuestLog.GetTitleForQuestID` returns nil for uncached quests (it isn't
    proof that a quest is missing). Item 16309 (Drakefire Amulet) resolves.
  - The guild is called **"Short Royalty"** (renamed 7 Nov 2026; it was
    "Sweaty Pumpers" at launch because "Short Kings" was taken). Data is keyed
    per guild name; `DBM.AdoptRenamedGuild` carries a renamed guild's data
    over to the new key (v0.3.1).
- **Source of truth for APIs:** Blizzard's UI source, `forever` branch of
  Gethe/wow-ui-source. Sparse-clone it and grep
  `Interface/AddOns/Blizzard_APIDocumentationGenerated/` plus the
  `*/Camelot/*` UI files:
  ```sh
  git clone --depth 1 --branch forever --filter=blob:none --sparse https://github.com/Gethe/wow-ui-source.git src
  cd src && git sparse-checkout set Interface/AddOns/Blizzard_APIDocumentationGenerated
  ```
  warcraft.wiki.gg's 1.60.1 API-change page was **wrong** about some
  removals (e.g. `C_SkillInfo.GetSkillLineInfo` still exists). Trust the
  source, not the wiki.
- Verified facts:
  - Item/spell names: `C_Item.GetItemNameByID`, `C_Item.RequestLoadItemDataByID`
    (event `ITEM_DATA_LOAD_RESULT` itemID, success), `C_Spell.GetSpellName`,
    `C_Spell.RequestLoadSpellData` (`SPELL_DATA_LOAD_RESULT`). Quality:
    `C_Item.GetItemQualityByID` + `C_Item.GetItemQualityColor`.
  - Item tooltips: `TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, fn)`
    (`Item` = 0); `data.id` is the item ID.
  - Chat box: `ChatFrameUtil.OpenChat(text)` (edit box parses a leading
    `/g `); whisper `ChatFrameUtil.SendTell(name)` (both in
    `Blizzard_ChatFrameBase/Shared/ChatFrameUtil.lua`). `ChatFrame_OpenChat`
    is only a fallback.
  - Professions use `C_TradeSkillUI`; the Classic `GetTradeSkillInfo` and
    `GetCraftInfo` are gone.
  - Talents are `C_Traits` trees.
  - **Confirmed in game 5 Nov (owner's v0.2.7 `/sr debug`, level 1, no
    profession yet):** every profession API we probe exists on the client
    (`GetRecipeSchematic`, `GetCategoryInfo`, `GetCategories`,
    `GetShowLearned`/`GetShowUnlearned`, `GetAllRecipeIDs`,
    `GetFilteredRecipeIDs`, `GetRecipeCooldown`, `C_SpellBook.IsSpellKnown`,
    `IsPlayerSpell`); only the Classic `GetNumTalentTabs`, `GetTalentTabInfo`,
    `GetNumTradeSkills`, `GetTradeSkillInfo`, `GetCraftInfo`, `GetFactionInfo`
    are missing. The window's filter defaults to **show unlearned = no**. All
    10 specialisation spell IDs resolve to the expected names → `status = "ok"`.
    Only 1 of 19 members had the addon, so no sync between players has
    happened yet.
  - **Confirmed in game 6 Nov (second v0.2.7 report, Herbalism 4/75):**
    - The window **lists unlearned recipes** (`GetAllRecipeIDs`: 0 learned,
      3 listed) even with "show unlearned" off, so "Nobody knows" works.
    - **Gathering professions have recipes in Forever**: Herbalism has a
      category **"Camping"** (id 2716, parent "Herbalism"): Seed Hybridizer
      (recipe 1263070 → item 279947), Greenhouse, Incense Candle. So never
      assume `Data.GATHERING` means "no recipes".
    - `GetCategoryInfo` works (name + parent).
    - `GetRecipeSchematic` returns reagents **for an unlearned recipe with the
      window open** (Seed Hybridizer: 4× 13465, 1× 8925, 2× 14047).
    - The display font was reported **"NO, using the game font"** (first
      SetFont with the bundled .ttf failed). v0.3.0 preloads it as XML Font
      objects (`ShortRoyaltyDisplay13/20/24` in `Media/Fonts.xml`) and checks
      `GetFont()`; unconfirmed whether that fixes it.
    - Still unknown: reagents with the window **closed**, reagents for a
      learned recipe, `IsSpellKnown` for a spec owner. Drakefire Amulet name
      was nil in both reports (uncached; it resolved on 5 Nov).
  - Profession APIs (from the source, 5 Nov):
    `C_TradeSkillUI.GetRecipeSchematic(recipeSpellID, isRecraft)` →
    `reagentSlotSchematics[i].reagents[j].itemID|currencyID`,
    `.quantityRequired`, `.required`; `GetShowLearned`/`GetShowUnlearned`;
    `GetRecipeInfo` has `categoryID`. `GetCategoryInfo`/`GetCategories`,
    `GetAllRecipeIDs`, `GetFilteredRecipeIDs` are **not** in the generated
    docs (Blizzard's Forever UI calls `GetCategoryInfo`), so probe them.
    Known spells: `C_SpellBook.IsSpellKnown(spellID)` (global
    `IsPlayerSpell` not in the docs, but present in game). Specialisation
    spell IDs (`Data/Professions.lua` `SPECIALISATIONS`) match on wowhead
    classic, classicdb.ch and the client's own names.
  - The guild roster is `C_Club` plus legacy `GetGuildRosterInfo`.
  - `C_Calendar` exists, but `AddEvent` is restricted.
  - `SendChatMessage` is **restricted** (only send on a button press, or
    prefill the chat box instead).
  - Whisper with `ChatFrameUtil.SendTell` (`ChatFrame_SendTell` is gone).
  - `TooltipDataProcessor` exists.
  - `C_Spell.GetSpellCooldown` returns a table.
  - Trial accounts can't send addon messages.
- **Confirmed in game 7 Nov (owner's v0.3.6 `/sr debug`, build 70862):** no
  Lua errors; own profile passes the safety check; a guildmate's message
  arrived ("Slay Qween"). The game shared Battle.net accounts for only
  **3 of 27** members (most likely the owner's Battle.net friends), one
  reason the alt guessing was dropped in v0.4.0. "Sent 0" in that report = taken in the
  first 10–20 s after login (the first HI waits that long); recheck if it
  stays 0.
- **Confirmed in game 10 Nov (owner's v0.4.1 `/sr debug`, level 34, 39
  members, 24 with data, 16 crafters, 322 recipes):**
  - **Sync between players works** (sent 72, received 230, accepted 38; 265
    numbered pieces received, 1 message given up on: likely a sender's
    lockdown retry, which re-sends under a new id). First real confirmation
    of protocol 2.
  - The display font loads ("7 texts ok, 0 failed").
  - Alts link themselves ("Family: 1").
  - `IsInGuild()`/`GetGuildInfo` can be **momentarily empty** mid-session:
    `SK.guildKey` went nil and SQ handling crashed (fixed v0.4.2:
    `Identity.NO_GUILD_AFTER` 15 s, `Sync:IsPaused` "no guild", guard in
    `Sync:Handle`).
  - Tailoring/First Aid went from "scanned yes" (7 Nov) to "scanned NO":
    most likely an **incomplete profession read** dropped them (or the
    owner ran TESTING 116's reset). Fixed v0.4.2 with `SK.DB.scanKeep`.
  - "Send errors: 9, last: not sent": whispers to players who had logged off
    (`Enum.SendAddonMessageResult.TargetOffline` = 12; also NotInGuild 10,
    ChannelThrottle 8). v0.4.2 sends each wire straight to
    `ChatThrottleLib:SendAddonMessage` to get the code (callback
    `(arg, didSend, code)`); outcome "offline" isn't an error.
- **Confirmed in game 11 Nov (owner's v0.4.6 `/sr debug`, build 70888,
  level 39, 39 members, 25 with data):**
  - **TSM's API works**: `TSM_API.GetCustomPriceValue("DBMarket", "i:2589")`
    = 26c, `DBMinBuyout` = 19c (Linen Cloth). Profit uses TSM.
  - **Auctionator API: "no"** (`Auctionator.API.v1.GetAuctionPriceByItemID`
    not found). Unknown yet whether Auctionator is installed on that
    character; asked the owner.
  - **Vendor price learning works**: 31 prices remembered from merchants.
    `C_Item.GetItemInfo` sell price works (Linen Cloth 13c).
  - Send errors 0 (v0.4.2 fix holds); no Lua errors; all 5 professions
    "scanned yes".
  - **Skill-up colours: 102 match, 13 differ**, and every example was
    "at skill 0" (Cooking recipes 6412, 6416, 7753, 7827, 2538): the scan
    read the skill as 0 just after the window opened. So the colour rule
    (yellow at low, green at floor((low+high)/2), grey at high) matched
    everything compared at a real skill. v0.4.7 skips skill 0 in the check
    and restarts the count (`RecipeDB.CHECK_VERSION` 2). Saving a scan
    already ignored rank 0 (`Profile:SetScan`, `SetScanRank`).
  - `relativeDifficulty` (Nilable in the docs) **is filled in Forever**.
- **Confirmed in game 12 Nov (owner's v0.5.5 `/sr debug`, build 70888,
  Tailoring 124/150, 49 of 471 learned):**
  - **Skill-up colours: 245 match, 0 differ**: the colour rule holds.
  - **`C_TradeSkillUI.GetRecipeSourceText` gives nothing** (0 of 422
    unlearned recipes after a Tailoring scan) and `disabledReason` is empty
    too. "Where to learn" relies on Forever's data and remembered trainers.
  - `GetBaseProfessionInfo().professionName` is **empty** ("Last scan: ,");
    the scan now falls back to the profile's profession name (v0.5.6).
  - The window also lists the "SEASON OF DISCOVERY" category (54 recipes),
    which our data leaves out on purpose.
  - 50 vendor prices remembered; TSM works; no Lua errors; send errors 0.
- **Owner, 13 Nov:** v0.6.0 "looks fine"; character model "looks fine"
  (TESTING 140–144 old numbering); alts "look fine"; the guild is
  **Alliance only** (Horde Onyxia chain not needed).
- **Realmless:** characters have two-part names that are unique per region.
  Key everything by **player GUID**. The `sender` format in addon messages is
  unconfirmed, so `Core/Identity.lua` matches it several ways.
- Forever launches **4 Nov 2026** (written 2 Nov; update once the live client
  has been checked). Raids open 9 Dec: Barrow Deeps (10) and Hyjal Summit (20)
  need **no attunement**; Onyxia's Lair (40) needs the **Drakefire Amulet
  (item 16309) in your bags**, not equipped (Blizzard's raid overview, checked
  2 Nov). Molten Core, BWL and Naxxramas aren't in the first wave.

## Rules
- **`Core/Compat.lua` is the only file that calls client-specific APIs.**
  Detect each API at runtime and degrade gracefully.
- **Never guess IDs** (quests, factions, spells). Verify them against two
  sources or mark them `status = "todo"` in `Data/*.lua`.
- **Don't copy code** from other guild-sync addons (Perpetua has no licence).
  Reading their feature lists is fine. Credit sources in README.
- Pause sync in combat, in every instance type (party/raid/pvp/arena/scenario)
  and during `C_ChatInfo.InChatMessagingLockdown()`. All sends go through
  ChatThrottleLib (directly since v0.4.2, `Sync.transport`, same wire format
  as AceComm single-part; receiving stays on AceComm). **One exception
  (v0.17.0, owner-approved plan):** the LR roll-window message on RAID/PARTY
  (`Sync.GROUP_TYPES`), sent and handled inside instances, never in combat
  or chat lockdown; since v0.18.3 also LP with a player's own reserve
  (owner asked for reserves inside the dungeon). Don't add other types to
  it without asking.
- **Security** (`docs/SECURITY-REVIEW.md`, 3 Nov): everything received is
  untrusted. New profile fields need a check in `Merge.FIELDS`; never run,
  link or chat received text unchecked; keep `tests/security_spec.lua` green.
  Loose (first-name) sender matches count only on GUILD, or by whisper from a
  sender confirmed on GUILD this session. GitHub Actions are pinned to commit
  SHAs (update the SHA and the `# vN` comment together).
- **Privacy:** notes and officer notes are never synced. Our own characters
  keep a **full** profile in `ShortRoyaltyDB.own[guid]`, and only the
  **public** copy (`Profile.Public`, which respects the share toggles) goes
  into `guild.profiles` and onto the wire.
- Every change ships with:
  - busted tests;
  - a clean `luacheck .`;
  - updates to `README.md` ("What's inside" lists **everything**), `CHANGELOG.md` and `TESTING.md`;
  - updated mockups in `docs/mockups/` when the UI changes (`node docs/mockups/render.js <font>`).
- Commit as you go. Never create a PR unless asked. Push to your designated branch.
- **`main`** holds the released state (created 2 Nov 2026 with v0.2.0;
  v0.2.2 pushed 2 Nov). Push to `main` only when the user asks; the README's
  test badge tracks it.
- **Releases are automatic since v0.3.5:** every push to `main` runs
  `.github/workflows/release.yml`; if CHANGELOG.md's top heading is a dated
  version (`## v0.3.6 (8 Nov 2026)`) with no GitHub release yet, it tags that
  commit and starts itself again on the tag (`gh workflow run --ref <tag>`;
  the packager skips a tagged branch push, and GITHUB_TOKEN tag pushes don't
  start workflows, but workflow_dispatch does), which builds the zip, GitHub
  Release and CurseForge upload. A heading containing "not released" (keep
  using `## vX.Y.Z (not released yet)` on the working branch) or an existing
  release does nothing. **Exception (v0.18.3, owner-approved):** the Loot
  lists job releases a patch version by itself when a loot list changes,
  so before releasing, check main's top CHANGELOG version: the bot may
  have taken the next number (renumber ours). So **before pushing to `main`, date the
  top CHANGELOG heading**, bump the README badge, and never push a dated
  heading to `main` that the owner hasn't asked to release.
  **Run `luacheck .` on its own** before a release commit (piping it into
  `tail` hides its exit code; v0.10.2 went out with a lint warning), and
  don't push to `main` again until that release's tag build has finished:
  a second push before the GitHub release exists can re-point the tag. The owner no
  longer publishes on the website. Earlier: pushing a tag `vX.Y.Z` on `main` runs `.github/workflows/release.yml`
  (BigWigs packager): it builds `ShortRoyalty-vX.Y.Z.zip` and a GitHub Release
  whose notes come from CHANGELOG.md (`.pkgmeta` manual-changelog). First
  release: **v0.2.2** (2 Nov 2026, the launch build); **v0.2.3** (3 Nov, the new
  look); **v0.2.4** (3 Nov, tagline "Height is not a stat."); **v0.2.5** (5 Nov,
  launch-day fixes: sync no longer blocked by the misleading flag, enchant
  check at max level, plus the security fixes); **v0.2.6** (5 Nov, hotfix: successful
  sends were counted as errors; the owner publishes it on the website because
  tag pushes from cloud sessions drop); **v0.2.7** (5 Nov, `/sr debug`
  profession checks only, for v0.3 Step 1); **v0.3.0** (6 Nov, the Professions
  tab, reagents, favourites, specialisations, reminders); **v0.3.1** (7 Nov,
  renamed to Short Royalty, technical names included; first zip named
  `ShortRoyalty-…`); **v0.3.2** (7 Nov, every recipe from wago.tools
  data, search, Wowhead links, Getting started; first release for CurseForge,
  project **1788068**); **v0.3.3** (7 Nov, sync fix: our own numbered
  pieces, protocol 2; can't talk to v0.3.2 or earlier); **v0.3.4** (7 Nov,
  crafter's recipes in Professions, who has the addon on the Overview, orange
  profession reminder bar with an Open button); **v0.3.5** (7 Nov, full
  "doesn't have the addon" list on hover; first automatic release); **v0.3.6**
  (7 Nov, old versions / alts / never-online-together no longer listed as
  "doesn't have it"); **v0.4.0** (7 Nov, Raids tab read-only, simpler "who has
  the addon", Alt rank left out of the Overview, alt guessing removed);
  **v0.4.1** (8 Nov, Raids tab removed again: "keep it as crafting and
  professions for now"); **v0.4.2** (10 Nov, fixes from the first big
  in-game report: guild-nil error, lost profession scans, false send errors); **v0.4.3** (11 Nov, character model on the
  Character tab; the CI test build now uploads); **v0.4.4** (11 Nov,
  levelling helper, crest icon, no tagline in game); **v0.4.5** (11 Nov,
  shopping list); **v0.4.6** (11 Nov, Profit with Auctionator/TSM prices,
  menu hover fix); **v0.4.7** (11 Nov, colour-check fix; Profit hidden,
  owner-only); **v0.4.8** (11 Nov, cheapest levelling route); **v0.5.5**
  (11 Nov, professions upgrade); **v0.5.6** (12 Nov, levelling tools removed); **v0.5.7** (12 Nov, cooldown
  fix); **v0.6.0** (12 Nov, the redesign: sidebar, one accent, Inter); **v0.7.0** (13 Nov, Short Words); **v0.7.1** (14 Nov, guild streak, red letters, colour-blind colours); **v0.7.2** (14 Nov, Short Words on flights); **v0.8.0** (15 Nov, raids, sign-ups, attendance); **v0.8.1** (15 Nov, attendance shared between officers, no spreadsheet); **v0.8.2** (16 Nov, "No player named" fix); **v0.9.0** (16 Nov, Reserve+: soft reserves with bonus points; the weekly loot-list workflow becomes active on `main`); **v0.9.1** (18 Nov, reserve reminders, Short Words Alt-F4 fix, creator as officer); **v0.9.2** (18 Nov, Milestones without Grats, times not cut off); **v0.9.3** (19 Nov, failed sends by kind in /sr debug, no nag for GeneralError); **v0.9.4** (19 Nov, cooldowns 49 days too long: client timer wrap); **v0.10.0–v0.10.2** (20 Nov, In/Bench + Discord copy/paste, officer roster, calendar); **v0.11.0** (20 Nov, groups, Auto-fill, Invite & arrange, away days, boss assignments); **v0.12.0** (20 Nov, our own Discord bot; the "Discord bot" workflow deploys it once the owner adds the secrets); **v0.13.0** (21 Nov, raid roster planner); **v0.14.0** (21 Nov, raids from the calendar, several instances a night, attendance at the start time); **v0.15.0** (22 Nov, window width setting; planner "+" gains removed); **v0.14.1** (22 Nov, item names, icons and slots on the Loot page; loot-list job daily); **v0.15.1** (22 Nov, raids any time ahead, day box fixes); **v0.16.0** (22 Nov, weekly raid series, away date ranges, Reserve loot button); **v0.16.1** (22 Nov, roster planner columns readable at every width); **v0.16.2** (22 Nov, away players in the raid line-up, calendar away count per player, day box button); **v0.16.3** (22 Nov, no reserves for TBD nights, full raid digest, raid walk-through tests); **v0.16.4** (23 Nov, away days answer Can't come for later raids, 3-month Away column, away clear fix, remove from a raid); **v0.16.5** (23 Nov, YOUR ANSWER / OFFICERS labels on the raid page); **v0.16.6** (23 Nov, Loot Master and Addon Jesus ranks count as officers); **v0.16.8** (25 Nov, dungeon groups for UBRS, Raider check at 80% over two months); **v0.17.0** (3 Dec, roll-outs with roll + bonus = total, raiders' roll window, hand out by master loot or trade, disenchanter, loot rules); **v0.18.0** (3 Dec, the new look: plum glass, gold accent, Michroma and Hanken Grotesk, page figures); **v0.18.1** (5 Dec, officers see raiders who haven't answered, sign-up reminder once per login for Raider / Trial Raider ranks); **v0.18.2** (7 Dec, no reserve reminders for raids with no loot list yet); **v0.18.3** (7 Dec, soft reserves and Loot night for UBRS groups, reserves inside instances, Paste a list, loot lists that release themselves); **v0.18.4** (7 Dec, search when reserving, every loot-list item confirmed by name, complete UBRS and Onyxia lists); **v0.18.5** (7 Dec, reminder's Reserve button opens the window, pop-ups fit their words, cut-off text in /sr debug); **v0.18.6** (7 Dec, "Roll with Short Royalty" in the game's master-loot popup); **v0.18.7** (7 Dec, Alt-click explains itself, Start always shows, Loot night text fits, chat in one press, Disenchant any time, trade timers, tradeable master loot to your bags, who gets no roll pop-up); **v0.18.8** (7 Dec, anyone can make named groups on the Calendar: alt runs, UBRS, Other; roll window item picture; roll window for the officer who presses Start); **v0.18.9** (7 Dec, trade timers read the right hours); **v0.18.10** (8 Dec, loot master tools behind one switch and only as master looter in a raid, trade timer rows hide, why chat lines are typed in, epic loot announced); **v0.18.11** (8 Dec, Take all to my bags); **v0.18.12** (8 Dec, small Loot master window, Award opens the trade, "I gave [item] to Name"); **v0.18.13** (8 Dec, loot window like Gargul's: results post themselves, Start re-rolls, Clear, reopens after reload); **v0.18.14** (8 Dec, raid line-up Name/Status/Raid/Role/Rank/Signed, sign-up times, the guild's picking order in the list and Auto-fill); **v0.18.15** (8 Dec, runs: a second team for the same raid on the Groups page); **v0.18.16** (8 Dec, runs reach everyone, drag swaps, Signed counts fit, loot to yourself never trades you, Loot off panic switch, only the raid's loot can be reserved, movable roll window); **v0.18.17** (9 Dec, fresh start for reserves, points and loot history; save the bonus up to 7 days later with a reminder; no reserve pop-up while a raid's loot is unknown); **v0.18.18** (9 Dec, reserve pop-up only at the first login of the day); **v0.18.19** (9 Dec, leaving the guild deletes its saved data); **v0.18.20** (9 Dec, no reserve pop-up once the raid has started); **v0.18.21** (10 Dec, mandatory and voluntary raids: only mandatory raids get the pop-ups); **v0.18.22** (10 Dec, full loot lists for Barrow Deeps, Hyjal Summit and Onyxia from softres.it, with permission); **v0.18.23** (10 Dec, soft reserves on or off per raid); **v0.18.24** (10 Dec, filter reserves by kind, Shift-click links items in chat); **v0.18.25** (11 Dec, Take all always there for the master looter, Take all button and /sr takeall, popup reasons in /sr debug); **v0.18.26–v0.18.27** (12 Dec, released by the Loot lists job: Barrow 69, Hyjal 195, Onyxia 28 items); **v0.18.28** (13 Dec, items the loot lists dropped come off the reserves and keep their names, /sr kept from other addons and errors said in chat); **v0.18.29** (13 Dec, officers remove or change someone's soft reserve, two raids on one night each keep their own reserves); **v0.18.30** (13 Dec, type a name or item in the Points menus, only raid nights learn drops so UBRS runs stay out of the History); **v0.18.31** (13 Dec, instance filter on Loot → Reserves for nights with several instances); **v0.18.32** (13 Dec, tonight's bonus added at the lock and taken back off on unlock, the same item twice shows ×2); **v0.18.33** (13 Dec, 0 reserves per raid on Loot → Rules; release notes hold the newest 15 versions); **v0.18.34** (14 Dec, lowering reserves takes ones over it off, no class spell books on the loot lists); **v0.18.35** (14 Dec, players no longer in the guild drop off raid line-ups, groups and counts); **v0.18.36** (14 Dec, raids re-check every 15 minutes and after combat, ex-members' raid data deleted, bonus reminder only for the officer who ran the loot); **v0.18.37** (15 Dec, move a raid to another day or time); **v0.18.40** (17 Dec, soft reserves listed by player); **v0.18.44** (20 Dec, officers' changes to a raid whose maker lost the rank reach everyone); **v0.18.45** (21 Dec, Tentative and Can't come columns in attendance totals); **v0.18.46** (21 Dec, attendance Online and Group: who was in the raid group, pugs counted); **v0.18.47** (21 Dec, released by the Loot lists job); **v0.18.48** (21 Dec, raid bind-on-pickup loot goes to the loot master's bags for the trade); **v0.18.49** (21 Dec, shorter roll results in raid chat, item links on every loot line, big Main spec / Off spec / Pass buttons on the roll pop-up); **v0.19.0** (22 Dec, attendance credit the officers' way, Raider / Member rank changes with an officer box, Guild Bank as an officer rank, invite order, Reset order, two Barrow groups); **v0.19.1** (23 Dec, released by the Loot lists job); **v0.19.2** (27 Dec, roll results a line per roll: only the SR rolls, or only the MS rolls when nobody reserved it); **v0.19.3** (28 Dec, Tier tokens in the reserves menu); **v0.19.4** (28 Dec, invite order for everyone and per raid, answers on Available and Bench, invites only for players in the groups); **v0.19.5** (28 Dec, the first 10 of a two-group raid make a whole group, roster planner marks catch up both ways); **v0.19.6** (28 Dec, attendance records catch up both ways between officers); **v0.19.7** (28 Dec, Feral druids guessed as DPS, a guessed role stays a guess); **v0.19.8** (28 Dec, a DPS Priest spot in every raid, no missed classes in the first group, Raids and Attendance lists and the raid header read in full); **v0.19.9** (28 Dec, attendance counts Monday and Thursday raids since a player joined the guild, members no longer see what a raid is missing); **v0.19.10** (28 Dec, Loot → Reserves lists the items you have points on first); **v0.19.11** (28 Dec, a raid's loot list only learns the raid's own drops, UBRS drops filed under Hyjal come off); **v0.19.12** (28 Dec, a reserved item is rolled for by its reservers only, Open to all when none of them rolls); **v0.19.13** (29 Dec, released by the Loot lists job); **v0.19.14** (30 Dec, moves in the groups and other raid changes reach everyone in about a second, one redraw per move); **v0.19.15** (30 Dec, lock a raid group, run by run: members see who's in it only then); **v0.19.16** (30 Dec, View raid on the sign-up pop-up); **v0.19.17** (31 Dec, no In or Bench on the Raids page before the lock, no Raid column, Shamans in the invite order). Tag only when
  the user asks.

## Layout
```
ShortRoyalty.toc  embeds.xml  Commands.lua (/sk, /sr debug report)
Core/     Init (events, timers, modules), Log (+ error capture: SK:Safe,
          SK:RecordError), Compat, DB (SavedVariables, pruning), Identity
          (roster, sender→GUID, Status dots, GUID-stability check), Alts
          (mutual-link groups), CraftIndex (recipe/item → crafters, async
          names), Favourites (local stars), Reagents (GetRecipeSchematic
          cache, local), ProfBoard (numbers for the Professions tab),
          RecipeDB (every recipe + search, skill-up colours), Learn
          (where to learn: recipe items, trainers), GearIndex (who wears
          it), Onboarding (Getting started),
          Export (plain text for Copy), Feed (local milestones,
          never synced), Overview (numbers for the Overview tab),
          ShortWords (v0.7.0 word game: rules, results, leaderboards),
          RaidBoard (v0.8.0 raids + sign-ups), Attendance (v0.8.0, local),
          GuildLog (v0.19.9 who joined when, from the game's guild log),
          OfficerDir (v0.10.1 officer roster: roles, notes, alt links),
          Promotion (v0.16.7 Raider check: 80% over two months),
          RaidGroups, Absences, RaidAssign (v0.11.0 groups, away days, boss jobs),
          InviteOrder (v0.19.0 who to invite first: needs, rank, time),
          Reserves (v0.9.0 points ledger, reserves, locks), LootNight
          (v0.9.0 officer's rolls, drops, awards, end of night; local),
          Handout (v0.17.0 master loot, trade helper, disenchanter, loot rules; local),
          LootMaster (v0.18.10 the switch and "master looter in a raid" test, epic line)
Data/     Professions, Recipes (GENERATED by tools/recipes.js), Attunements
          (quest IDs), Factions, Enchants, Words (GENERATED by tools/words.js),
          Roles (v0.8.0 role guess by class and tree order, todo),
          Loot (v0.9.0 raid loot lists: Onyxia classic, others todo)
Collect/  Character, Talents, Professions (recipe scan), Reputation,
          Attunements, Profile (full/public copies, cooldowns, main)
Sync/     Codec (LibSerialize stable → LibDeflate), Merge (rules), Sync (protocol),
          RaidSync (v0.8.0 RB/RD), AttendanceSync (v0.8.1 AR/AQ, officers only),
          OfficerSync (v0.10.1 OR/OQ, officers only),
          ReserveSync (v0.9.0 LE/LP/LQ), RollSync (v0.17.0 LR roll window, raid channel)
UI/       Theme (EVERY colour/font/size/spacing/motion value, the accent),
          Motion (AnimationGroups, Reduce motion), Widgets (Button,
          CloseButton, Tab, Chip, Check, Menu, SearchBox, List, TextPanel,
          Block, Sheet; v0.6.0: NavItem, SubTabs, Switch, Slider, Swatches,
          OptionsButton, Card, StatStrip, SettingsCard, RecipeTip),
          MainFrame (sidebar + page header), OverviewTab (number strip,
          Needs a look, Raids, Milestones),
          RosterTab (+ raid filter, Oldest first), CharacterTab (+ Ask for
          latest), CraftersTab (+ reagents, Favourites chip), ProfessionsTab
          (board / one profession / cooldowns), WordsTab (Short Words),
          FlightWords (v0.7.2 box offering Short Words on flight paths),
          RaidsTab (v0.8.0 raids, sign-ups, New raid, Attendance),
          LootTab (v0.9.0 Reserve+: Reserves, Points, History, Loot night, Rules),
          RollBar (v0.17.0 raiders' MS / OS / Pass bar),
          SettingsTab, DebugWindow,
          Minimap, Tooltip
Media/    Fonts.xml (Hanken, Inter and Arial Narrow families + CJK fallback,
          Michroma display objects), Fonts/ (Michroma, Hanken Grotesk, Inter,
          all OFL), Textures/ (crest, sidebar icons, pill, chevron, arrow,
          close, dot, ring, star, sheen, cut .tga)
preview/  browser mock-up of every window (theme.css/js generated)
discord-bot/ v0.12.0 our Discord bot (Cloudflare Worker, D1; docs/DISCORD-BOT.md)
tools/    textures.js (draws Media/Textures), preview-tokens.js, recipes.js
          (Data/Recipes.lua from wago.tools), words.js (Data/Words.lua)
Libs/     vendored Ace3 bits, LibSerialize, LibDeflate; LDB + LibDBIcon via .pkgmeta
tests/    busted specs; tests/helpers/wow.lua is the stubbed WoW API
docs/     FEATURE-REVIEW.md, SECURITY-REVIEW.md, mockups/render.js, images/ (+ before/), prompts/,
          design/ (Lamborghini reference, v0.18 mock-up); DESIGN.md + PRODUCT.md at the root
```

## Sync protocol (prefix `ShortRoyalty`, protocol 2)

**Transport (protocol 2, v0.3.3):** every encoded message goes out through
`Sync/Frames.lua`: up to 250 bytes as one message (`"\030" .. data`), longer
ones as numbered pieces (`"\031" .. id(2) .. seq .. total .. data`, 240
data bytes each), so **AceComm never splits anything**. The receiver rebuilds
by number in any order, gives up after 120 s without a new piece (reported in
/sr debug as "Last incomplete message"), keeps at most 4 unfinished messages
per sender, and drops strangers before storing pieces. The 60-per-minute
limit counts whole messages; raw pieces have their own cap (1500).
Why: on 7 Nov the first two-player test (owner + Aura, different server IDs
6937/6855) lost every profile to "bad compression", although in-game tests
showed single addon messages arrive intact (all byte values, 255 bytes,
GUILD and WHISPER, 20 in a row in order). AceComm/ChatThrottleLib reassemble
correctly in simulation, so the multi-part messages broke in transit between
players. **Don't go back to AceComm multi-part messages.**
| Msg | Channel | Purpose |
|---|---|---|
| `HI` | GUILD | Own account's characters `{g, u, h}`. Sent at login, every 10 min, and 30 s after changes (debounced) |
| `RQ` | WHISPER | Request profiles. Also "Ask for latest" (max 1 per target per 30 s); an RQ for the logged-in character rebuilds it first (not in combat, max every 10 s) |
| `PR` | WHISPER | One profile per message |
| `SQ` | GUILD | Once per session: what I hold, and (`a`, v0.3.6) who I know runs the addon |
| `SO` | GUILD | Backfill offer, random 2–8 s delay, suppressed if someone else offers first |
| `RB` | GUILD | v0.8.0 raids and sign-ups (`Sync/RaidSync.lua`): 0.3 s after a change, at most every 2 s (v0.19.14), and answering RD; v0.10.0 adds `pk` (In/Bench) and sign-up `b`; v0.11.0 adds `gs` (groups) and `as` (assignments); v0.14.0 adds event `rs`, sign-up `w`, and `gs` ids "id@key" |
| `RD` | GUILD | v0.8.0 once per session: fingerprint per raid held; answered after 2–8 s, duplicates suppressed |
| `AR` | WHISPER | v0.8.1 one attendance record, officer/raid leader ranks only (`Sync/AttendanceSync.lua`); v0.14.0 records have `v = 2` (online at the start); v0.19.0 adds `nc` (doesn't count) |
| `AQ` | WHISPER | v0.8.1 officer to officer after login: attendance records held, answered with what's missing; v0.19.6 also sent back when the asker holds newer ones |
| `OR` | WHISPER | v0.10.1 officer roster entries (roles, notes, alt links), officers only (`Sync/OfficerSync.lua`) |
| `OQ` | WHISPER | v0.10.1 officer to officer after login: officer roster entries held |
| `WP` | GUILD | v0.9.1 after each daily Short Words guess: `{ d = day, c = "20110,…" }` colours only (`Sync/WordsSync.lua`) |
| `WQ` | GUILD | v0.9.1 ~12 s after login: "what did you see us play today?" `{ d, k = account GUIDs }` |
| `WA` | GUILD | v0.9.1 answer after 2–6 s `{ q = asker, d, r = { [guid] = colours } }`, skipped if someone already answered with as many |
| `LE` | GUILD | v0.9.0 points history entries (`Sync/ReserveSync.lua`); accepted only from officer/raid leader senders |
| `LP` | GUILD | v0.9.0 reserves (`q`, from their player or an officer) and locks (`k`, officers) |
| `LQ` | GUILD | v0.9.0 once per session: weekly history fingerprints and per-raid reserve fingerprints |
| `LR` | RAID / PARTY | v0.17.0 the officer's roll-out start/stop `{ e, i, d, n, x }` for the raiders' roll window (v0.19.12 adds `r`, who it's for); the only message on group channels and inside instances, never in combat or chat lockdown (`Sync/RollSync.lua`) |

Merge rules (`Sync/Merge.lua`, tested):
- The character must be a guild member.
- Timestamps more than 5 min in the future are rejected.
- The hash must match the content.
- Our own characters are never overwritten.
- An owner copy beats any relay copy.
- A relay copy is accepted only if strictly newer.

Alts link only when **both** profiles list each other in `family`.

Input limits (v0.2.1): `Codec.MAX_ENCODED` 32 KB (worst-case profile ~11 KB),
max 60 incoming messages per sender per minute (`Sync.RATE_MAX`), and
oversized outgoing messages are recorded as errors, not sent. v0.2.5 adds
`Codec.MAX_DECODED` 256 KB, `Merge.LIMITS` per field, only GUILD/WHISPER
accepted, strangers dropped before decoding, and `Sync.MAX_STRIKES` (3 bad
messages → sender ignored for the session).

## Dev environment notes (cloud sessions)
- Lua 5.1 tooling: `apt-get install lua5.1 liblua5.1-0-dev luarocks`, then
  `luarocks --lua-version=5.1 install busted luacheck`. GitHub *archive*
  downloads are blocked by the proxy: when a rock fails, `git clone` its
  repo at the tag and run `luarocks make <rockspec>` (lua-term and
  mediator_lua needed this).
- Run `busted --lua=lua5.1` and `luacheck .`. CI (`.github/workflows/ci.yml`)
  runs both and builds a test zip artifact.
  The artifact (**ShortRoyalty-test-build**, bottom of each Tests run in the
  Actions tab) needs `include-hidden-files: true` because it's under
  `.release/`; without it nothing was uploaded (fixed 11 Nov). This is how the
  owner tests a branch without a release. On a **release commit** (already tagged by
  release.yml) the packager refuses to build ("Found future tag"), so the
  test-build job skips itself there (`git tag --points-at HEAD`); with
  `if-no-files-found: error` it would otherwise fail (it did on v0.4.3).
- Mockups: Playwright and Chromium are preinstalled. The stand-in font is
  Marcellus from fonts.gstatic.com (don't commit the font).

## Status (history, newest entries further down; current state: "Start here")
- **v0.3.1 (Short Royalty rename)** on `main` 7 Nov (the owner publishes the
  release): new name everywhere, technical names too (folder, SavedVariables,
  prefix, zip `ShortRoyalty-vX.Y.Z-forever.zip`), `DBM.AdoptRenamedGuild`
  (saved guild data follows future renames), `/sr` + `/shortroyalty` + `/sk`.
- v0.3.0 Professions released 6 Nov (see CHANGELOG).
- **v0.3.2** (7 Nov): every recipe, search, Getting started, CurseForge
  (project 1788068). Two Claude sessions worked on `main` the same morning:
  always `git fetch origin main` and merge before pushing to `main`.
- **v0.2.5 released 5 Nov**: the first build after an in-game test (owner,
  solo: loads, GUID stable, interface 16001, a test send worked). It
  includes the security fixes from `docs/SECURITY-REVIEW.md`. Sync between
  two players has **not** been tested yet (v0.2.2–v0.2.4 never sent
  anything because of the flag bug).
  v0.2.2 = the Overview dashboard (owner asked for it before the test gate).
  (`docs/prompts/next-v0.1.2-v0.2.md` is done; v0.2.1 = launch readiness
  from `docs/PLAN-REVIEW.md`.)
- Roadmap and future plans: `PLAN.md` section 7. Background and reasoning:
  `docs/FEATURE-REVIEW.md`.
- Outside proposals (`docs/GPT-PLAN.md`, `docs/MANUS-PLAN.md`,
  `docs/PERPLEXITY-PLAN.md`) were reviewed on 2 Nov: verdicts in
  `docs/PLAN-REVIEW.md`, agreed order in **PLAN.md section 7** (the single
  roadmap). Don't build from the proposal files directly.
- **Next (5 Nov):** **v0.3 Professions**: `docs/prompts/next-v0.3-professions.md`
  (the guild says professions matter most; Raids moves to v0.4, still before
  9 Dec). v0.2.6 hotfix is on `main` (5 Nov); the owner publishes the release.
  **v0.2.7** (probes only: `/sr debug` block "Profession checks for v0.3",
  `Commands.ProfessionProbes`) is on `main`; the tag push dropped, so the
  owner publishes the release on the website. **v0.3.0 Professions is built**
  on `claude/affectionate-archimedes-tirbrl` (owner said "do all of them";
  reminders must stay rare). **Released as v0.3.0 on 6 Nov** at the owner's
  request (on `main`; tag push may drop, the owner publishes on the website).
  Not tested in game yet: TESTING 87–97, and reagents with the window closed.
  The owner says the titles **look fine in game** even though v0.2.7's
  /sr debug reported the display font as failed (the check may have been a
  false alarm; v0.3.0's debug line counts it per text).
  **CurseForge:** project ID **1788068** is in the TOC (`X-Curse-Project-ID`);
  the release workflow uploads when the `CF_API_KEY` GitHub secret exists
  (owner's job, `docs/CURSEFORGE.md`). **v0.3.2 released 7 Nov** (on `main`,
  built on top of the v0.3.1 rename from another session): every recipe in the
  game from wago.tools data, All recipes search, Wowhead links, Getting
  started, CurseForge ID. Not tested in game: TESTING 87–107.
- **v0.3.3 (sync fix, 7 Nov)**, from branch `claude/short-kings-addon-hlf0t4`,
  built on `main` after v0.3.2: our own numbered pieces (`Sync/Frames.lua`,
  protocol 2) because AceComm multi-part messages arrived corrupted between
  two players (see "Sync protocol" below). Released v0.3.2 and earlier can't
  share profiles between players at all; v0.3.3 can't talk to them either.
  On `main` 7 Nov (the owner publishes the release; it uploads to CurseForge
  automatically). TESTING 108–110.
- **v0.3.4 (on `main` 7 Nov; the owner publishes the release)**, from `claude/short-kings-addon-hlf0t4`,
  owner's request: clicking a crafter in one profession shows **their**
  recipes (`ProfessionsTab:PickCrafter`, `ProfBoard.Recipes(ctx, line,
  filter, crafterGUID)`), with **Character** and **Everyone** buttons; the
  Overview's Guild section counts who has Short Royalty and lists up to 10
  who don't (`Overview.Build` → `hasAddon`, `without`, `addonNoData`;
  `Identity.HasAddon` = own account, a version heard (HI), or any profile).
  *Without addon* = `RosterTab:ShowWithoutAddon` (Version column sorts
  no-addon first). Also the orange **profession reminder bar** (owner picked
  "banner on every tab" + "open it for me" from a list of options):
  `Professions.Banner(own, share)` (pure), `MainFrame:UpdateBanner` (the
  window grows by `SIZES.banner + SP.m` so tab layouts don't move),
  `Compat.ShowProfession(skillLine)` → Blizzard's `OpenProfessionUIToSkillLine`
  (Blizzard_Professions bootstrap) or `C_TradeSkillUI.OpenTradeSkill`, neither
  restricted in the forever source; not in combat. Unconfirmed in game.
  TESTING 111–117. (`Compat.OpenProfession` is the old *read which window is
  open* function; don't confuse them.)
- **v0.3.4 published 7 Nov** by the owner (GitHub release with the zip).
- **v0.3.5 (on `main` 7 Nov, released automatically)**: Block rows take `tip = function(tooltip)`
  (an invisible hover frame per row, `W.Block`); the Overview's "Don't have it
  yet" row and its names use `OverviewTab.WithoutTip` (all names, two per
  line, capped at `TIP_NAMES` 60). TESTING 118.
- **v0.3.6 (on `main` 7 Nov, released automatically)**: fewer false "doesn't have it" (owner:
  "it's all of those reasons, fix all"):
  - old protocol (`\133…`, v0.3.2 and earlier) from an exact roster name →
    `m.oldAddon` (local): counts as having it, Roster "old", Overview outdated;
  - alts (all removed again in v0.4.0): `Core/Accounts.lua` (`Links` pure, `Current` caches Battle.net ids
    60 s) links an addon-less character to a user by **bnet** (same
    `bnetAccountId` from C_Club member info, or `C_BattleNet.GetAccountInfoByGUID`
    for friends: `Compat.AccountIDs`; unknown whether the game fills it for
    guildmates, /sr debug reports the count), **claim** (profile field
    `claims`, from "This is my alt" on the Character tab, `SK.DB.myAlts`,
    validated in `Merge.FIELDS`; older versions accept it as a plain extra
    field), or **note** (note/officer note names exactly one user's first
    name, ≥ 3 letters). Overview `altsOf` + "Alts of players who have it"
    row; Roster Version "alt". Display only, never sent;
  - relay: SQ and SO carry `a` = GUIDs known to run the addon
    (`Sync.KnownUsers`); receivers set `m.addonRelay` (no version, so relays
    can't fake "newer version" notices). An SQ with `a` gets an SO even with
    no profiles to offer (`g = {}`, which doesn't use the accept-one slot).
  TESTING 119–123.
- **v0.4.0 Raids, read-only (on `main` 7 Nov, released automatically)**. It also carries the v0.3.7 wording change (that
  version was never released, its CHANGELOG entry is folded into v0.4.0).
  Built from `docs/prompts/next-v0.4-raids.md` with these decisions:
  - `Compat` calendar layer: `GuildEvents`, `CalendarNow`
    (`C_DateAndTime.GetCurrentCalendarTime`), `CalendarOpenEvent(ev)`
    (`SetAbsMonth` to now, then find the event's index on its day with
    `GetNumDayEvents`/`GetDayEvent` by eventID, then `OpenEvent(offset, day,
    index)`), `CalendarInvites`, `CalendarCloseEvent`, `CalendarShown`
    (`CalendarFrame`), `ToggleCalendar` (Blizzard_Calendar bootstrap). All
    verified in the forever source; `CalendarStatus` enum 0–8, event type
    Raid = 0.
  - `Core/Raids.lua`: pure `Match` (whole-word title keywords from
    `Data/Attunements.lua`, or the player's pick in `SK.DB.raidPick`),
    `Upcoming` (raid type, 6 h ago to 30 days ahead), `LineUp` (role from
    `profile.roles` or `Data.GuessRole`; counts; readiness incl. duplicates
    via `Alts.Groups`), `Text` (Copy). `Raids:Read` only when
    `Raids.Blocked()` is nil (calendar window closed, not combat, not chat
    lockdown), one at a time, 5 s timeout, cache per eventID for the session.
  - Roles: **on the Raids tab** ("My roles", two menus) rather than
    Settings (Settings' column is full). Per character in `SK.DB.roles`,
    shared as `profile.roles = { main, second }` (validated in
    `Merge.FIELDS`; older versions accept it as a plain extra field). Role
    guesses (`Data/Roles.lua`) are by class and tree ORDER, `status = "todo"`.
  - `W.Menu:Choose(value)` added (tests and code); menus show `W.MENU_ROWS`
    (12) rows and scroll with the mouse wheel.
  - **Alt guessing removed (owner chose "B", 7 Nov)** after researching how
    other addons handle alts (GRM: manual alt groups; others: guild notes;
    none can see accounts) and briefly building officer alt links. Gone:
    `Core/Accounts.lua` (Battle.net / note / claim matching),
    `Compat.AccountIDs`, "This is my alt", the officer "Alt of…" menu,
    **Make this my main** (and the profile `main` field; `Alts.Groups` picks
    the highest level, older clients' votes still count), the Getting
    started "mark your main" step, Roster "alt", the Overview alts line.
    Kept: automatic family linking (Roster grouping, Crafters "on <alt>",
    Raids double sign-up), `m.oldAddon`, the SQ/SO `a` relay, and the
    `claims` validator (v0.3.6 clients still send it; ignored). Overview:
    **Have Short Royalty** + **Not seen with the addon yet** = members,
    counted per character. Don't bring the guessing back unless asked.
  - **Alt rank (owner, 7 Nov):** the guild's rank named "Alt" is only used for
    alts and is accurate. `Identity.IsAltRank(m)` = rank name has the word
    "alt"/"alts". `Overview.Build` leaves those characters out of everything
    (members, online, have / not seen, levels, data health, raids) except the
    Professions card (alts are crafters); `o.altRank` = how many (Members
    tooltip). Roster "Not seen yet" sorts them after real gaps. The owner
    doesn't want an "Alts" line on the Overview. TESTING 135.
    TESTING 132–134.
  - Not yet: sign-up buttons, reminders, invite everyone (v0.4.1, after the
    in-game test). TESTING 125–131.
- **v0.4.1 (on `main` 8 Nov, released automatically): the Raids tab was
  removed** at the owner's request ("the raid section just isn't set up right
  yet … keep it as crafting and professions for now"). Gone: `UI/RaidsTab.lua`,
  `Core/Raids.lua`, `Data/Roles.lua`, the Compat calendar layer (only the
  `CalendarStatus` probe stays), "My roles" (`SK.DB.roles`, profile `roles`
  no longer sent; the `roles` validator stays because v0.4.0 clients send
  it), raid title keywords, `tests/raids_spec.lua`, the preview screen and
  `docs/images/raids.png`. Kept: the Overview Raids card (countdown,
  attunement) and the Roster raid attunement filter, scrolling menus,
  `W.Menu:Choose`. The v0.4.0 notes above describe how the tab was built
  (git history has the code) if raids come back; re-plan with the owner
  first. TESTING 136.
- **v0.4.2 (on `main` 10 Nov, released automatically)**: three fixes from the owner's
  v0.4.1 report (see "Confirmed in game 10 Nov"): guild-nil crash, lost
  profession scans (`SK.DB.scanKeep[guid][skillLine] = { scanned, rank,
  recipes }`, restored when the profession returns at ≥ that rank), and
  send results (`Sync.SendOutcome(result, dist)` → "offline";
  `stats.targetOffline`). Tests: `tests/v042_spec.lua` (loads the real
  ChatThrottleLib). TESTING 137–139.
- **v0.4.3 released 11 Nov** (pushed to `main` at the owner's request after
  testing the CI test build; the owner said the model "looks good"). **Version
  clash:** branch `claude/short-kings-addon-hlf0t4` (levelling helper) also
  called itself v0.4.3; it merged `main` and became **v0.4.4** (TESTING
  145–149). Character model details:
  character model on the Character tab (owner asked 11 Nov). Decisions:
  - Forever has **no API to build a player model from data** (face, hair,
    skin, gender: only the barber shop and character select can). Models come
    only from a present unit. So: `Compat.ShowGearModel(scene, {guid, raceFile,
    gear})` = real model via `SetModelByUnit(unit)` when `Compat.UnitForGUID`
    finds them (player/target/focus/mouseover/party/raid), else
    `SetModelByUnit("player", …, autoDress=false, …, customRaceID)` +
    `Undress` + `TryOn(link, "MAINHANDSLOT"/"SECONDARYHANDSLOT")`. Same setup as
    Blizzard's dressing room: `CreateFrame("ModelScene", nil, p,
    "ModelSceneMixinTemplate")`, `TransitionToModelSceneID(596, …)`,
    `GetPlayerActor(nil, nil, raceFile, gender)`. Race via
    `C_CreatureInfo.GetRaceInfo` → `Compat.RaceID`. **Nothing new synced**
    (gender was considered and dropped: it can't change the body).
  - `settings.charModel` (default on), `CharacterTab:UpdateModel` rebuilds
    only when guid / profile hash / "is here" changes, never in combat;
    PLAYER_TARGET_CHANGED and GROUP_ROSTER_UPDATE refresh it. Untested in
    game: TESTING 140–144 (does customRaceID really swap race?).
  - The GitHub repo is now **EllisKOsborn/forever-shortroyalty** (old URL
    redirects).
- **v0.4.4 (on `main` 11 Nov, released automatically; built as "v0.4.3" before the version clash): Levelling helper**, step 1 of the
  levelling tools the owner wants after seeing Profession Master (CurseForge,
  All Rights Reserved: never copy its code; it already supports Forever).
  Owner's rule: **"take the cheapest and most efficient route for WoW
  Forever. Do not use Retail or Classic data, only from Forever."**
  - `tools/recipes.js` adds `MinSkillLineRank, TrivialSkillLineRankLow,
    TrivialSkillLineRankHigh, NumSkillUps` from Forever's SkillLineAbility
    (product `wowf`), entries `{ id, item, cat, reag, min, low, high, ups }`.
    Regenerated from build **1.60.1.70888** (recipe list identical otherwise).
    Fixed: a build number given on the command line was ignored.
  - Colours (`RecipeDB.Range/ColourAt/PointsLeft/SkillUps/IKnow/MySkill`):
    yellow at `low`, green at floor((low+high)/2), grey at `high`, orange
    below yellow. Forever's numbers differ from Classic (Gray Woolen Shirt
    90/100/110). **`MinSkillLineRank` is 1 for >90% of recipes in Forever,
    so it isn't the learn level**: the trainer/recipe requirement isn't in
    the data. So only **learned** recipes get a "for you" colour or appear in
    Levelling. 38 recipes have no range (placeholders) and 1 has high < low:
    `Range` returns nil for them.
  - The green midpoint rule is unverified for Forever: `RecipeDB.CheckColour`
    compares ours with `GetRecipeInfo().relativeDifficulty` (0 orange …
    3 grey) for every learned recipe on each scan; `SK.DB.colourCheck`
    (per build, 5 examples) → `/sr debug` "Skill-up colours vs your
    profession window". If it differs, fix the rule before building on it.
  - UI: Professions view **Levelling** (`settings.levelProf`, menu of your
    professions with recipes; `LEVEL_COLUMNS`), `W.SkillUpText/SkillUpTip`
    in recipe tooltips and the Crafters panel. Theme colours `skillOrange/
    skillYellow/skillGreen/skillGrey` (Blizzard's DIFFICULT/FAIR/EASY/
    TRIVIAL_DIFFICULTY_COLOR), `Theme.SkillColour/SkillRange`.
  - Next steps (owner chose to build in order): shopping list, profit via
    Auctionator's public API (or vendor prices), then the cheapest-route
    planner. Trainer costs and recipe sources aren't in Forever's data.
  - TESTING 145–147. Mock-up `profView=levelling` uses real Forever numbers.
  - Also in v0.4.4 (owner): the window's title bar no longer shows the
    "Height is not a stat." subtitle; the title is centred on the crest.
    Then (owner) removed from the minimap tooltip and TOC Notes too:
    `SK.TAGLINE` no longer exists; the tagline lives only in the README/
    preview banner art. TOC Notes: "Guild gear, talents, professions and
    recipes for the Short Royalty guild." TESTING 148.
  - Also in v0.4.4 (owner): the icon is the crest, not `INV_Misc_Bomb_04`:
    TOC `## IconTexture: Interface\AddOns\ShortRoyalty\Media\Textures\crest`,
    `MM.ICON = Theme.TEX.crest`, full texcoords (LibDBIcon `iconCoords`).
    Unconfirmed in game that the AddOns list shows a custom .tga. TESTING 149.
- **v0.4.5 (on `main` 11 Nov, released automatically): Shopping list**, step 2 of the
  levelling tools. `Core/Shopping.lua`: `SK.DB.shopping.list = { { id =
  recipeID, n = crafts } }` (local, max 50 recipes, 999 crafts; event
  `SHOPPING_CHANGED`), pure `Shop.Totals(entries, reagentsOf, countOf)`,
  `Shop.YouMake(itemID)` (a learned recipe makes it), `Shop.Text` (Copy).
  Reagents: `Reagents.All` (game read, else bundled data; no 8-slot cap).
  Counts: `Compat.ItemCounts` → bags, and `C_Item.GetItemCount(id, true,
  false, true, true)` (bank, reagent bank, account bank; verified in the
  forever source). Unknown whether the bank count works away from the bank
  (TESTING 152). UI: Professions view `shopping` (recipes 400 px with −/+
  buttons, reagents on the right; Copy, Clear list), Shift-click on any
  recipe list (`Prof.AddToList`, `Compat.ShiftDown`), Crafters "+ List"
  chip. Refreshes on BAG_UPDATE_DELAYED / PLAYERBANKSLOTS_CHANGED. The
  Professions status line now starts after the view chips. Tests:
  `tests/shopping_spec.lua` (set `_G.IsShiftKeyDown`: busted gives spec
  files their own globals).
- **v0.4.6 (on `main` 11 Nov, released automatically): Profit**, step 3. Owner: the guild
  uses **both Auctionator and TSM**. `Core/Prices.lua`: `P.Source()`
  (`settings.priceSource` auto/auctionator/tsm; auto = Auctionator first),
  `P.Auction` (TSM tries `DBMarket`, then `DBMinBuyout`), `P.Buy` (cheaper of
  remembered vendor price and auction), `P.Sell` (auction after `P.AH_CUT`
  5%, unconfirmed for Forever, or vendor sell price if higher), pure
  `P.Craft(reagents, outputID, yield, prices)` (cost/profit nil when any
  reagent lacks a price: never guessed), `P.Rows`, `P.Money`. Vendor buy
  prices: `SK.DB.vendorBuy[itemID]` (cheapest seen, local) from
  MERCHANT_SHOW/UPDATE via `Compat.MerchantItems` (`GetMerchantNumItems`,
  `GetMerchantItemID`, `C_MerchantFrame.GetItemInfo` price/stackCount, as in
  Blizzard's Forever Mainline MerchantFrame.lua; currency and extended-cost
  items skipped). `Compat.PriceAddons/AuctionatorPrice/TSMPrice/
  VendorSellPrice` (C_Item.GetItemInfo 11th return), all pcall'd, results
  must be numbers 0..1e12. **API names are from memory**, not docs:
  Auctionator's official code isn't on GitHub and TSM's API site
  (api.tradeskillmaster.com/addon/) returned 503 on 11 Nov; `/sr debug`
  "Prices:" line reports what answers. Items per craft: `Data/Recipes.lua`
  9th field from SpellEffect `EffectBasePointsF` (same build 1.60.1.70888;
  only that field was added; 0 = makes no item), `RecipeDB` `yield`,
  `Reagents.Yield` (game's `quantityMin` once read, else data, else 1).
  UI: Professions view `profit` (shares `settings.levelProf` with
  Levelling; Prices menu; `PROFIT_COLUMNS`; tooltips per reagent), Shopping
  "About … to buy" (`Shop.Cost`, `Prof.ShopCostText`). Tests:
  `tests/prices_spec.lua`.
- **v0.3.7 (folded into v0.4.0, never released)**: wording only. The owner asked whether
  to remove alt features; advice was no (removing them wouldn't fix the
  per-character gap and would lose roster grouping and "on alt" whispers).
  "Don't have it yet" → **"Not seen with the addon yet"**, button "Not seen
  yet". Pending: owner's in-game test of the Warband currency API
  (`C_CurrencyInfo.RequestCurrencyDataForAccountCharacters` +
  `FetchCurrencyDataFromAccountCharacters(currencyID)` → characterGUID/name of
  the player's own characters holding an account-transferable currency;
  Forever loads Blizzard_CurrencyTransfer). If it lists alts, build automatic
  "my alts" claims on it. TESTING 124.
- **CurseForge uploads are automatic** (checked 7 Nov: the v0.3.2 Release run
  logged "Uploading ShortRoyalty-v0.3.2-forever.zip (1.60.1 release) …
  Success!"). Owner still renames the project from "Short Kings" and archives
  the old files (`docs/CURSEFORGE.md`).
  Plan and what was left out: **PLAN.md section 11**.
- Earlier plan: PLAN.md **section 10, "Once Forever is live"**: the in-game test
  gate (TESTING.md, `/sr debug` "Live-client checks"), its decision table,
  fixes only (now **v0.2.5**: v0.2.3 = new look, v0.2.4 = tagline). Raids is now
  **v0.4** before 9 Dec (`docs/prompts/next-v0.4-raids.md`); Professions is v0.3.
- **Debug 15 Nov (v0.7.2, build 70938):** 0 Lua errors, skill-up colours
  14156 match / 0 differ, 46 members (32 with data), send errors 0.
- Calendar facts (1.60.1 docs): invites carry `guid`; no role field; only
  `AddEvent` is `HasRestrictions`; `GetDayEvent`/`EventGetInvite` are secret
  during chat lockdown; `C_PartyInfo.InviteUnit` and `ConvertToRaid` exist.
- Decisions in v0.1.2/v0.2.0:
  - Roster raid mode uses a **second List** with its own columns (Attuned
    replaces Professions and Ver) instead of rebuilding the List widget.
  - Attunement shows "unknown" when the player hides gear/talents.
  - Attuned marks use the ready-check atlases (`UI-LFG-ReadyMark` etc.):
    the game font has no ✓/✗ glyphs.
  - CraftIndex lives in `Core/` (no UI); `Identity.Status` moved there from
    RosterTab so Sync and CraftIndex can use it.
  - Names: `C_Item.GetItemNameByID` / `C_Spell.GetSpellName`, with
    `RequestLoad*` + `ITEM_DATA_LOAD_RESULT` / `SPELL_DATA_LOAD_RESULT`
    (event approach, not the Item mixin), at most 200 requests per search.
  - "Post to guild chat" uses `ChatFrameUtil.OpenChat("/g …")`; never
    `SendChatMessage`.
- Decisions in v0.3.0:
  - Specialisation detection: known (`C_SpellBook.IsSpellKnown`) **and**
    (`status = "ok"` or the client's spell name equals the Data name). Synced
    as `profs[skillLine].specs` (spell IDs); display only for IDs in
    `SK.Data.SPEC_BY_SPELL`.
  - Reagents are local only (`ShortRoyaltyDB.reagents`, keyed by game build),
    learned during scans and on demand. Never in profiles.
  - Favourites: `ShortRoyaltyDB.favourites` (local). Right-click to star.
  - Nudges: `Professions.NUDGE_POINTS` 15, `NUDGE_EVERY` 3 days, once per
    session, `settings.profNudges`; scan ranks in `ShortRoyaltyDB.scanRank`.
  - "At 300" uses `SK.Data.SKILL_CAP` (original-game cap; confirm in game).
  - Clicking a recipe in Professions opens it in Crafters
    (`CraftersTab:ShowRecipe`), including recipes nobody knows.
- Decisions in v0.3.2 (built as "v0.3.1" before the rename took that number):
  - (v0.4.3) `node tools/recipes.js` with no build fetches the newest Forever
    build; `node tools/recipes.js 1.60.1.70888` pins one.
  - Recipe list: `node tools/recipes.js [build]` downloads SkillLineAbility,
    TradeSkillCategory, SpellEffect (Effect 24 = create item) and SpellReagents
    CSVs from wago.tools (product `wowf` = Forever) and writes
    `Data/Recipes.lua` (IDs, category, item, reagents; **no names**).
    Categories named Season of Discovery / PROTOTYPE / [DNT] are excluded.
    Rerun it after a Forever patch. Verified against the owner's game: Seed
    Hybridizer's reagents match exactly.
  - **Don't scrape Wowhead** (terms forbid it); link to it instead:
    `https://www.wowhead.com/forever/item=<id>` or `/spell=<id>` (path
    checked 7 Nov).
  - `Compat.SpellExists` (`C_Spell.DoesSpellExist`) hides recipes the client
    lacks. Name loads are budgeted (`CI.SetBudget`, 200 per search); names the
    game can't load are not re-requested (`CI.failedItems`).
  - Getting started: `Core/Onboarding.lua` (pure `Steps`), shown in the
    Overview's milestones slot; `settings.seen[tab]`, `settings.onboarding.hidden`,
    `settings.welcomed`.
- Decisions in v0.2.2:
  - Overview numbers come from `Core/Overview.lua` (pure); attunement logic
    lives in `Collect/Attunements.lua` (`Att.StateOf`), shared by Roster,
    Character and Overview.
  - Milestones (`Core/Feed.lua`) are derived from old vs new profile copies
    in `Sync` (PR accepted) and `Profile:Commit`; first copy = no events;
    stored in `ShortRoyaltyDB.feed` (max 50), never sent.
  - The window opens on the Overview once (`settings.overviewShown`), then
    the last tab.

## Design refresh (merged into `main` and released as v0.2.3, 3 Nov 2026)
- Built on branch `design/refresh`, merged into `main` and tagged **v0.2.3**
  when the owner asked (they chose to release before the in-game test).
  Untested in game: fixes from the test round go into **v0.2.5**.
- Visual rules live in `DESIGN.md`. Nothing visual is hard-coded outside
  `UI/Theme.lua` (`tests/design_spec.lua` enforces it). Colours: gold = where
  you are / one primary action / key figure; beard pink = selections and the
  crest; spark orange = alerts and sync status only.
- Widgets keep no ad-hoc fields read before they're set: the test stub
  returns a function for any unknown field, so state lives in plain tables
  (Theme's border map, Motion's group map) or is initialised at creation.
- After changing Theme.lua: `node tools/preview-tokens.js`, then
  `node docs/mockups/render.js` (Chrome headless or Playwright → PNG). The
  README pictures (incl. before-after.png and palette.png) come from it;
  the old pictures live in `docs/images/before/`.
- Local test tools on the owner's Mac were built in a session scratch folder
  (not persistent); rebuild with lua.org 5.1.5 + LuaRocks if needed.

## Waiting on the user (remind them when relevant)
Cleaned up 13 Nov (owner: v0.6.0 "looks fine", character model "looks
fine", alts "look fine", guild is **Alliance only**). TESTING.md was cut to
what's still open and **renumbered**; older TESTING numbers in this file
refer to `git show v0.6.0:TESTING.md`.
1. TESTING.md 1–5: Onyxia amulet check, real cooldowns only, where to learn
   at a trainer, who wears it, the reminder bar's Open button.
2. v0.7.0–v0.7.2 Short Words are out: TESTING.md 6–14; flights 15–17.
3. v0.8.0/v0.8.1 Raids (released 15 Nov): an officer's `/sr debug` Raids
   block (rank names matched? raid group read inside an instance?) and
   TESTING.md 18–29.
4. CurseForge: the listing was rewritten 3 Dec (`docs/CURSEFORGE.md`:
   summary, Markdown description with pictures loaded from `main`, a
   14-picture gallery, categories). Owner pastes it on the website, renames
   the project from "Short Kings" and archives the old files.
5. Reserve+ (released 16 Nov): a dungeon test run (TESTING.md 30–40)
   and `/sr debug` "Loot method" inside a raid group (master loot?);
   offline bench at the lock: no bonus only (built), or a penalty too?
6. Officer roster + raid calendar: owner answered 20 Nov (see Start here
   v0.10.0). Built and released 20 Nov: v0.10.0 In/Bench + Discord copy
   and paste, v0.10.1 officer roster, v0.10.2 calendar. TESTING 49–56.

## Answers already given to the guild (stay consistent)
- **Alts:** linked automatically once each alt has logged in with the addon
  (same guild). The highest-level character is shown as the main (the
  "Make this my main" button was removed in v0.4.0). An alt shows as "not
  seen with the addon" until its player logs in on it once.
- **Recipes:** the full recipe list per profession is recorded and synced
  (refreshed when the profession window is opened). Since v0.2.0 the
  Crafters tab searches it by item name and item tooltips list crafters.
- **Update speed:** comes from players' own games, not Blizzard's armory.
  Since v0.1.2, changes reach guildmates in about 30–60 seconds while
  they're online ("Ask for latest" on the Character tab gets it sooner).
  Offline members show their last state. Paused in instances and combat.
  Recipes refresh when the profession window is opened.
