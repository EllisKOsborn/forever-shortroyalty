# Changelog

## v0.19.17 (not released yet): no "In" before the groups are locked, Shamans in the invite order

- **The Raid column (In / Bench) is gone from the Raids page.** Names get its
  room, so far fewer are shortened.
- **Nobody sees "In" or "Bench" on the Raids page until the groups are
  locked**, officers included. Before that the page shows who's coming: the
  numbers, the hover on a name and the copied line-up say nothing about In or
  Bench. Officers still see and arrange everything on **Groups**.
- **Clicking a name in the list opens their character for officers too.** It
  used to switch them between In, Bench and undecided. Put people in a group
  or on the Bench on the Groups page.
- **Shamans now count for "one of each class" in the invite order.** They
  were left out, so the only Shaman signed up was listed by rank and sign-up
  time alone. Auto-fill follows the same order, and officers read "no
  Shaman" when a raid is missing one.

## v0.19.16 (30 Dec 2026): View raid on the sign-up pop-up

- **The "Sign up" pop-up has a View raid button.** It opens the Raids page on
  that raid, so you can see who's coming before you answer. The pop-up closes
  when you press it; Sign up, Tentative and Can't come are on the raid's page
  too.

## v0.19.15 (30 Dec 2026): lock a raid group

- **Members only see who's in a raid group once an officer locks it.** On
  Raids → Groups there's a **Lock** button under each run's groups. Barrow
  Deeps with two runs has **Lock run 1** and **Lock run 2**, so you can lock
  one while you're still working on the other. A raid with one run has
  **Lock raid**.
- **Until then nobody is told they're in or on the bench:** not on the raid,
  the Groups page, boss assignments, the Overview, the Calendar, or in the
  text for Discord. Members read "Not final yet". Officers with officer
  tools on still see and arrange everything.
- **The Bench shows once every run of the night is locked**, because until
  then someone on it could still go in a run.
- **Officers can still change a locked run**, and everyone sees the change
  straight away. **Auto-fill** and **Reset order** leave it alone, so you can
  use them on the other run.
- Raids that already have groups start unlocked. Groups that members make
  themselves (UBRS, alt runs) don't have a lock.
- On a night with several runs, your own line now names yours ("In run 2,
  group 1").
- Players on an older version still see the groups before they're locked.

## v0.19.14 (30 Dec 2026): moves in the groups show up faster

- **Moving someone on Raids → Groups reaches everyone else in about a
  second.** Before, the addon waited until the officer had stopped for 3
  seconds, and every further move started that wait again, so the others saw
  nothing until the officer was done. Now the first move goes out at once,
  and while you keep moving people, an update goes out every 2 seconds.
- **The same goes for every change to a raid:** sign-ups, In / Bench, marks,
  runs, boss assignments, moved or cancelled raids.
- **Less work for your own game:** a swap redrew the page 4 times and
  Auto-fill 58 times; now it's once each.
- **The page holds still while you drag a name**, also when another officer
  is moving people. Letting go shows everything that changed.
- Updates still wait while you're in combat or in a dungeon or raid.

## v0.19.13 (29 Dec 2026): loot lists updated

Made automatically by the Loot lists job from warcraft.wiki.gg and
Forever's item data. An officer's addon on this version shares the new
items with everyone, so players on an older version can reserve them too.

- Barrow Deeps: 128 → 132 items.

## v0.19.12 (28 Dec 2026): a reserved item is rolled for by its reservers only

- **The roll pop-up only comes up for the players who reserved the item.**
  Before, everyone in the raid got it and could press Main spec, although
  their roll could never beat a reserver's. If nobody in the raid reserved
  it, everyone gets the pop-up as before.
- **A roll by anyone else doesn't count** (typed in chat, or from an older
  version that still shows the pop-up). The loot master sees it greyed out as
  "Not reserved". The raid warning says "Roll for [item], reservers only: …".
- **None of them rolls?** Raid chat says so and the Start button reads **Open
  to all**: one press starts the roll again for everyone.
- **Two of the same item:** someone who already won theirs isn't asked again,
  and their used-up reserve no longer beats the others on the second one.

## v0.19.11 (28 Dec 2026): only a raid's own drops on its loot list

- **UBRS drops no longer end up on Hyjal's loot list.** The addon added any
  rare drop an officer saw to that evening's raid, up to 8 hours after its
  start, even when they were in a dungeon. Now it only learns a drop inside
  a raid, only epics, and never an item from another instance's list.
- **The wrong ones come off by themselves** a few minutes after an officer
  on this version logs in: off the reserves for everyone, and out of the
  History (searching still finds them). Items officers add by hand on Rules
  from now on always stay.

## v0.19.10 (28 Dec 2026): your points first when reserving

- **Loot → Reserves lists the items you have points on first**, most points
  at the top, then everything else A–Z. Points are per character, so it's
  the character you're logged in on. Search and the filters keep the same
  order. Click **Item** for plain A–Z, **Points** to go back.
- The **Points** and **Reserved** headings no longer run into each other.

## v0.19.9 (28 Dec 2026): attendance on raid days, since you joined

Asked for by an officer, 28 Dec.

- **Attendance only counts raids since the player joined the guild.** Someone
  who joined a week ago was measured on every raid of the last two months.
  The date comes from the game's own guild log, on every officer's game, and
  is kept from then on. Alts count from the player's first character; for
  someone who joined before the log starts, nothing changes.
- **Only Monday and Thursday raids count.** A raid on another day (last
  Saturday's Barrow Deeps) is still recorded, but shown faint and left out of
  every percentage. Raids already recorded follow this too. To count one
  anyway, open it under Attendance → By raid and click **Doesn't count** off.
- Promotions and demotions use the same numbers. Nobody is judged before
  they've been in the guild for two months, so a new Trial Raider isn't listed
  after a few weeks at 100%.
- The soft reserve bonus doesn't depend on the day: a raid on another day
  still gives it, unless officers mark it as not counting.
- Raids: members no longer see **"Missing: 1 DPS who can tank, …"** above the
  sign-ups. Officers do, with `/sr officer` on.
- `/sr debug` has a **Guild log** line: how many joins the game showed.

## v0.19.8 (28 Dec 2026): a DPS Priest spot, and raid lists that read in full

- **Invite order and Auto-fill:** every raid now keeps a DPS spot for a
  Shadow Priest, one per group, as Hyjal Summit did (owner, 28 Dec). So
  Barrow Deeps with two groups keeps two; UBRS and Onyxia keep one. Healer
  Priests can't use it up. Auto-fill puts one in each group.
- The spot is skipped only when filling it would cost the group a class, a
  tank or a healer it could have had.
- If no DPS Priest signed up, the page says so: "Missing: no DPS Priest".
- **Fixed:** now and then the first 10 of a two-group raid missed a class it
  could have had. Every pick now checks that first.
- Raids: words were cut off at Normal window width ("Heal…", "25 Nov,
  00:…", "Wed 30 Dec 20:…", "Etay Summe…"; an officer's screenshot, 28 Dec).
  Every column is now measured to fit the game's own text:
  - the raid list shows the whole day and time; a night with several raids
    reads "Hyjal +1" when both names don't fit;
  - **Signed** shows the day ("25 Nov"); the time is on the hover, and in the
    list again in a Wide or Extra wide window;
  - shorter words: **Heal**, **Can't** and **No reply**. Hover a name for the
    full ones;
  - names get half as much room again, and one that still doesn't fit is
    shortened: "Mazhoka P." for Mazhoka Plainstrider (full name on the hover).
- The hover on a sign-up now also says their role, and when they're away that
  day.
- **Attendance** had the same trouble at Normal width and is measured the same
  way: names, "23h before" and "after the start" under **Changed**, "Didn't
  attend" in old records, and a night with two raids ("Hyjal + Onyxia", or
  "Barrow +1" when both don't fit) all read in full in *By raid* and *Totals*.
  *Players* already fitted. A name that still doesn't fit is shortened to
  "Mazhoka P." here too.
- Hover a row in Attendance → Totals for the full name and how many raids
  **Attended** counts.
- **A raid's date line reads in full for officers**: date, Mandatory or
  Voluntary and who made it used to stop at "Mandator…". The Officers chips
  (Barrow, Hyjal, Onyxia, UBRS) moved down a little, beside "Your answer".
  For a moved raid, "Moved from …" gets a line of its own when there's no
  room, for members too.

## v0.19.7 (28 Dec 2026): Feral druids aren't taken for tanks

- The addon guessed **Tank** for every Feral druid (owner, 28 Dec). It can't
  tell a bear from a cat, so the guess is now **DPS**. A bear picks Tank once
  in the role menu on the Raids page; it's remembered.
- Signing up without picking a role no longer saves that guess as if you had
  picked it. It stays greyed, like other guesses, and follows a respec.
- **Invite order:** a player the officers marked DPS: Main no longer counts as
  a DPS who can tank because they signed up as Tank. Only **Tank: Off** in
  the roster planner does that.
- Sign-ups made before this version keep the role they were saved with. Pick
  the right role in the menu once on each raid you've signed up for.

## v0.19.6 (28 Dec 2026): attendance catches up both ways

- **Attendance:** an officer who logged in first never got the raids another
  officer brought when they logged in later, or newer changes to them
  (Bench, Doesn't count), until they logged in again. Now their game asks
  for them. (The officer who was already online needs this version.) The
  roster planner got the same fix in v0.19.5.

## v0.19.5 (28 Dec 2026): the first 10 make a whole group

- **Invite order** for raids with two groups (Barrow Deeps): the first 10 in
  the list now make a whole group, with one of each class. The next 10 bring
  it to two of each class (the officers' document, changed 28 Dec). Before,
  all 20 spots were filled at once and then listed by rank and sign-up time,
  so a third healer could stand above the only Druid or the second tank.
  Auto-fill and Reset order use the same rule.
- Hovering a name says which part of the list needs them ("The first 10
  need: healer"). If someone gets the second tank spot because Tank is
  **Off** in the roster planner, it says that too.
- **Roster planner marks** could stay out of date for an officer who was
  already online when another officer logged in with newer ones. Now both
  sides catch up. (Both need this version.)

## v0.19.4 (28 Dec 2026): invite order for everyone, answers on the Groups page

- Raids → Groups: every player on **Available** and **Bench** now shows
  their answer beside their role: **Signed up**, **Tentative** or **Can't
  come** (owner, 28 Dec). Signed-up players come first. Someone who is In
  but has no group yet shows **No group**.
- The **invite order** on the Raids page is now for **everyone**, not only
  officers (owner, 28 Dec): the numbers, the "Missing" line and **Invite
  order** after sorting. Members' games go by the role each player signed up
  as (they don't have the roster planner), so numbers can differ a little.
- The order follows the raid you pick. On a night with two raids it stayed on
  the first one's rules; now there's a button per raid above the list, and
  adding a raid to the night switches to it. Hover the "Missing" line for the
  rules in use.
- **Invite & arrange** invites only the players in the groups (owner, 28
  Dec). Someone marked In without a group used to be invited too; now the
  page says how many were left out. Bench and Available were never invited.
- "Run 1 · Group 1" and the hint line above the groups were cut off: they
  now read "Run 1 · Grp 1" and a shorter sentence.

## v0.19.3 (28 Dec 2026): Tier tokens in the reserves menu

- Loot → Reserves: the kind menu beside the search box has **Tier tokens**
  (owner, 28 Dec), right under All items: Corrupted Helm / Chestguard /
  Gloves… of the Warden, Sentinel and Harbinger. They were under Other. The
  Corrupted Shards from Barrow Deeps aren't tier and stay under Other.
- That menu shows every kind at once instead of scrolling after 12.

## v0.19.2 (27 Dec 2026): roll results a line each

- When the roll timer runs out, raid chat gets **one line per roll**, like the
  game's own Need rolls, best first:
  - the item was **soft reserved**: only the reservers' rolls, "SR Roll - 106
    (86+20) for [Item] by Bob" (the total, then the roll and the points);
  - **nobody reserved it**: only the MS rolls, "MS Roll - 89 for [Item] by
    Cat".
- If none of the reservers rolled, the MS rolls are listed; if nobody rolled
  MS, the OS rolls. Your loot window still shows every roll.
- A tie at the top names who re-rolls.
- If the game doesn't let the lines go out by themselves, **Next line** now
  sends them all with one press.

## v0.19.1 (23 Dec 2026): loot lists updated

Made automatically by the Loot lists job from warcraft.wiki.gg and
Forever's item data. An officer's addon on this version shares the new
items with everyone, so players on an older version can reserve them too.

- Barrow Deeps: 127 → 128 items.
- Hyjal Summit: 237 → 238 items.

## v0.19.0 (22 Dec 2026): attendance the officers' way

From the officers' document. **Officers: please all update the same day**, so
everyone's game counts the same way.

- **Attendance is all or nothing.** You get credit when you signed up and
  were online at the start of a mandatory raid, on the character you signed
  up with, whether you were invited or not. Late, not signed up, or on
  another character is no credit. Tentative counts only if you were also in
  the raid group. A Bench tick is just a note now.
- **Percentages are out of every raid held**, not only the ones you signed up
  for.
- **New: Attendance → Players.** One row per player, alts folded in: the last
  two months, all time, and their next step. Hover for lates and no-shows.
- **New: promotions and demotions.** Over two months, a Trial Raider with 80%
  attendance or more shows *Promote to Raider*, and a Raider below 80% shows
  *Demote to Member*. Click them there, or their Status in the roster
  planner, for **Make Raider** or the new **Make Member** (it asks first).
  Nothing changes until an officer presses it. It starts once there are two
  months of records and 8 raids; officer ranks are never judged. Members no
  longer show as ready for Raider, only Trial Raiders.
- **New: officers get told.** Everyone in an officer rank gets a small box with
  who to promote or demote, after login or after a raid. Each change shows
  once.
- **Guild Bank counts as an officer rank**, with the same tools as the others.
- **New: invite order.** Officers see a raid's sign-ups numbered in the order
  to invite them: what the raid needs first (tanks, healers, one of each
  class, main spec first), then guild rank for sign-ups at least 72 hours
  before the start, then who signed up first. It says what's missing and
  where the raid is full; hover a name for why. Sort as you like, and
  **Invite order** brings it back. Members keep the plain list.
- **Auto-fill uses the invite order**, with the officers' numbers: 2 tanks, 2
  healers and 6 DPS for ten players, 2 / 4 / 14 for twenty. It benches people
  only when the raid is full. Mark who can tank as DPS *Main*, Tank *Backup*
  in the roster planner.
- **New: Reset order** on the Groups page undoes moves made by hand and fills
  the groups in invite order again. It asks first.
- **New Barrow Deeps raids start with two groups of ten.** Change it with the
  Runs button on Groups.
- The counts and the hint on the Groups page are no longer cut off.
- **New: Doesn't count.** Officers can take a raid that was called off, or a
  test, out of everyone's attendance.
- **The reserve bonus follows attendance.** Everyone with a reserve who has
  credit for the raid gets it, even if they weren't invited. Lock reserves
  before the start and it's added just after it. Voluntary raids and groups
  add no bonus; points you already have still count there.
- **Fixed: late players marked on time.** When an officer logged in after the
  start, their game counted everyone online by then as on time and overruled
  the officers who had seen the start.
- Officers now share all saved attendance with each other, not just the last
  90 days.

## v0.18.49 (21 Dec 2026): clearer roll results, item links, big roll buttons

- **Roll results in raid chat are much easier to read.** Each roll is now
  just the name and the total, grouped by MS and OS, best first:
  "[Astralthorn Dagger] MS: Mega Lomanisk 86, Tiøre Magus 76, Kabann
  Aethermere 73. OS: Mallerna Torvigner 36." Reserve points show only
  when someone has them: "Bob 130 (90+40 SR)". The "+ 0 = …" on every roll
  is gone.
- **Every loot line links the item.** The roll warning, "nobody reserved
  it" / "reserved by …", the results, "… goes to …" and the disenchant line
  now carry the game's item link, so people can click it. Award reads
  "[Item] goes to Bob (MS 130: 90+40 SR)."
- **The roll pop-up's buttons are much easier to see.** Three big buttons
  sit under the item: **Main spec** (gold and the widest, "/roll 100",
  plus your points if you reserved it), **Off spec** (white outline,
  "/roll 99") and **Pass** (grey, "don't want it"). Pass is a real button
  now instead of grey text. The box is a little bigger and still moves
  wherever you drag it.

## v0.18.48 (21 Dec 2026): raid loot to the loot master's bags

- **Raid loot that can still be traded goes to the loot master's bags.**
  Inside a raid, a bind-on-pickup item can be traded for 4 hours to
  anyone who was there, but Award sent it straight to the winner from
  the loot window (only bind-on-equip and bind-on-use items went to your
  bags first). Now, inside a raid instance, Award puts bind-on-pickup
  items, and items the game hasn't told us about yet, in **your bags**
  too, then the trade opens with the winner as before. Quest items and
  account-bound items still go straight to the winner, and dungeon
  groups (UBRS) work as before.

## v0.18.47 (21 Dec 2026): loot lists updated

Made automatically by the Loot lists job from warcraft.wiki.gg and
Forever's item data. An officer's addon on this version shares the new
items with everyone, so players on an older version can reserve them too.

- Barrow Deeps: 123 → 127 items.
- Hyjal Summit: 236 → 237 items.

## v0.18.46 (21 Dec 2026): who was in the raid group

- **Attendance shows who was actually in the raid group, pugs included.**
  Attendance only checks who signed up and was online at the start, so a
  Barrow Deeps night with 2 pugs could say 20: pugs aren't in the guild,
  and everyone signed up and online counted, taken or not. Now an
  officer's game that checks attendance while in the raid group also notes
  who is in it:
  - The old **Came** column is now called **Online**: signed up and online
    at the start, as before (Totals and "Attended" are unchanged).
  - The new **Group** column shows how many were in the raid group, pugs
    included. Hover a raid for the breakdown: guild members, pugs (by
    name), who was online but not in the group, and who came without
    signing up.
  - Each person's **Group** shows yes, Bench, no (online, not in the
    group) or –. Clicking still ticks Bench; the Bench column moved in
    here so every word fits.
  - A guild member who came on an alt counts for the character that
    signed up (when their characters are linked). Someone in the group
    without a sign-up is listed as there.
  - It only sees the raid group of an officer whose game is checking: with
    nobody in the group, or a second run with no officer in it, Group
    shows "–" or misses that run. Two officers in the same group don't
    count the pugs twice. Older versions keep the record but not the
    group.
- Dates in the attendance list are shorter ("11 Dec"); the full date is
  in the tooltip.

## v0.18.45 (21 Dec 2026): attendance totals add up

- **Attendance → Totals has Tentative and Can't come columns.** "Raids"
  counts every raid someone answered, but only On time, Late and No-show
  had columns, so someone with 3 raids and 1 on time seemed to have no
  reason for the other 2. Now On time + Late + No-show + Tentative +
  Can't come = Raids on every row. "Attended" is unchanged: it still
  counts only the raids they signed up for.

## v0.18.44 (20 Dec 2026): officers' raid changes reach everyone

- **Fixed: a raid stayed "TBD", with no groups, for everyone but the
  officer who set it up.** A raid whose maker is no longer an officer
  (demoted, or left the guild) refused every later change in everyone
  else's game, even a current officer's: picking the instances, groups,
  moving or cancelling it. Only the officer who made the change saw it.
  Now an officer's change is taken whoever made the raid. Everyone needs
  this version; the stuck raids catch up by themselves within about
  15 minutes of logging in (the groups were already received, and show
  once the raid's instances arrive).

## v0.18.43 (19 Dec 2026): loot lists updated

Made automatically by the Loot lists job from warcraft.wiki.gg and
Forever's item data. An officer's addon on this version shares the new
items with everyone, so players on an older version can reserve them too.

- Barrow Deeps: 122 → 123 items.

## v0.18.42 (18 Dec 2026): loot lists updated

Made automatically by the Loot lists job from warcraft.wiki.gg and
Forever's item data. An officer's addon on this version shares the new
items with everyone, so players on an older version can reserve them too.

- Barrow Deeps: 90 → 122 items.
- Hyjal Summit: 233 → 236 items.

## v0.18.41 (17 Dec 2026): loot lists updated

Made automatically by the Loot lists job from warcraft.wiki.gg and
Forever's item data. An officer's addon on this version shares the new
items with everyone, so players on an older version can reserve them too.

- Barrow Deeps: 75 → 90 items.
- Hyjal Summit: 219 → 233 items.

## v0.18.40 (17 Dec 2026): soft reserves listed by player

- **Who reserved what is listed by player** (owner, 17 Dec: "Everyone's
  names are all over the place in the soft reserves"). Loot → Reserves now
  lists everyone A–Z, each player's reserves together under their name,
  written once (the top row on screen always shows whose reserves they
  are). Click a header to sort differently: **Reserve** groups by item
  (the old order, most points first), **Points** puts the most points
  first, **Name** goes back to by player. The list keeps your choice while
  the window is open.

## v0.18.39 (16 Dec 2026): loot lists updated

Made automatically by the Loot lists job from warcraft.wiki.gg and
Forever's item data. An officer's addon on this version shares the new
items with everyone, so players on an older version can reserve them too.

- Barrow Deeps: 66 → 75 items.

## v0.18.38 (15 Dec 2026): loot lists updated

Made automatically by the Loot lists job from warcraft.wiki.gg and
Forever's item data. An officer's addon on this version shares the new
items with everyone, so players on an older version can reserve them too.

- Hyjal Summit: 210 → 219 items.
- Onyxia's Lair: 26 → 31 items.

## v0.18.37 (15 Dec 2026): move a raid to another day or time

- **Move a raid** (owner, 15 Dec: "reschedule a calendar event that's
  already available"). A raid's ··· menu now has **Move to another day or
  time**: the Calendar opens on its day with the raid's start time; click
  the new day (or keep the same one), pick the time and press **Move
  here** (or **Don't move**). For a weekly series, **Move this and the N
  later** moves the rest of the series by the same number of days, to the
  same time.
- Everything stays with the raid: sign-ups, In / Bench, groups,
  assignments and soft reserves.
- Nobody misses it: the raid's page and the Raids list hover say "moved
  from Thu 10 Dec" (or "moved from 19:30" on the same day), and anyone
  signed up or tentative gets one line in chat. If it moves onto a day
  you've marked away, your game answers *Can't come* for you (sign up
  again afterwards and it sticks).
- Officers move any raid, a group's maker their own group; only before it
  starts (attendance is taken at the start time). Older versions get the
  new time too, just without the "moved from" note.

## v0.18.36 (14 Dec 2026): raids re-check themselves

- **Raids catch up on their own** (owner, 14 Dec, after two officers saw
  different groups for the same raid: one game had missed a change while
  in combat). The addon used to compare its raids with the guild's only
  once, about a minute after login. Now it compares again every 15
  minutes, and a few seconds after combat ends or a loading screen (at
  most once every 5 minutes), so a missed change arrives without a
  /reload.
- **Ex-members' raid data deleted**: sign-ups, In / Bench and group places
  of players no longer in the guild are now deleted from your saved raids
  (v0.18.35 only hid them), so your game stops sending them to others.
  `/sr debug` shows how many re-checks ran and how many entries went.
- **"Bonus not saved" only for whoever ran the loot** (owner, 14 Dec: the
  GM got it for a raid he was only in). The pop-up now goes only to the
  officer whose game ran the loot that night: pressed Start, awarded an
  item or locked reserves (usually the Loot Master). Officers who were just
  in the raid no longer see it; the Loot page still lists any unsaved
  night for every officer.

## v0.18.35 (14 Dec 2026): players who left the guild drop off raids

- **No more ex-members on raids** (owner, 14 Dec: "someone on the newest
  version is still seeing people we've removed from the roster a while
  back", "Quashy was removed from the guild but is still showing"). A
  sign-up made while someone was still in the guild stayed on the raid
  after they left or were removed. Now only current guild members show in
  a raid's line-up, its Groups (Available, Bench and the groups), its
  sign-up counts and the Overview's next raid. Taking someone back into
  the guild brings their sign-up back.

## v0.18.34 (14 Dec 2026): lowering reserves takes old ones off, no spell books

- **Reserves over the number come off** (owner, 14 Dec: a reserve on Key
  to the Kingdom made before Onyxia was set to 0 still showed: "This
  should remove any SRs that are already there if we change the reserves
  to 0 for that raid"). When officers lower a raid's reserves on Loot →
  Rules (to 0 or any smaller number), each player's game takes their
  reserves over it off, keeping the ones they made first, and says so in
  chat ("Your reserve on X was taken off: officers set Onyxia's Lair to 0
  reserves."). Raising the number again doesn't bring them back. Your
  reserves line shows only the reserves that count, straight away. Not
  for locked nights (only reserves within the number count there anyway)
  or raids with soft reserves switched off (those reserves stay, as
  before). Players on older versions keep theirs stored until they
  update, but they never counted.
- **No class spell books on the loot lists** (owner, 14 Dec: "Codex's and
  books, grimoires, tomes etcetc should be removed from the loot list.
  Only BoEs from trash and raid boss drops … should show."). Books,
  codexes, grimoires, tomes, tablets and librams that teach a class spell
  are gone from every raid's list, and stay off if one is looted or added
  by hand. Profession plans, patterns and other BoE drops stay, and so do
  off-hands with "Grimoire" or "Tome" in the name (Ancient Cornerstone
  Grimoire, Tome of the Lost). A reserve already on a book stops counting.
- Loot lists refreshed: Barrow Deeps 66, Hyjal Summit 210 (softres.it
  added new items), Onyxia's Lair 26, Upper Blackrock Spire 81.

## v0.18.33 (13 Dec 2026): 0 reserves on Loot → Rules

- **Reserves per player can go to 0** (owner, 13 Dec: "Make it so I can go
  to 0 on soft reserves in the rules tab"). On Loot → Rules the − button
  now goes down to 0 for each raid. 0 means nothing can be reserved there:
  the Reserves page says "No soft reserves for this raid", the raid's
  Reserve loot button and the reserve pop-up don't show, and on a night
  with two instances the other one keeps its own reserves. Games on older
  versions ignore a 0 and keep the old number until they update.
- GitHub release notes now hold only the newest 15 versions (the whole
  changelog had grown past GitHub's limit, which held up v0.18.32's
  release page; CurseForge was fine).

## v0.18.32 (13 Dec 2026): the bonus goes in when reserves are locked, same item twice shows ×2

- **Tonight's bonus at the lock** (owner, 13 Dec: "they want points to be
  added straight away, not at end of night", then "just change it to be as
  soon as the reserves are locked"). Pressing **Lock reserves** now adds
  tonight's +10 (or whatever Loot → Rules says) at once to everyone with a
  reserve who's in the raid group or online on the bench, so tonight's
  rolls already count it and Points shows it straight away. Offline bench
  players still get nothing. If an officer changes someone's reserve after
  the lock, the new item gets tonight's bonus too (the old item keeps it;
  take it off with Points → Everyone → Change points if needed). **End of
  night** only saves the bonus for a night that was never locked.
- **Unlocking takes tonight's bonus back off** (owner, 13 Dec: "yes", to
  "unlocking takes it back off, locking again adds it fresh"). Locking
  again adds it for the reserves as they are then, so a reserve swapped
  while unlocked never keeps two bonuses, and locking twice never pays
  twice. Points from earlier nights aren't touched. An unlock that's never
  locked again leaves End of night to save the bonus as before.
- **The same item twice reads "×2"** (owner, 13 Dec: "if someone reserves
  the same item twice, it displays x2 or x3 etc instead of the same item
  twice"). Who reserved what shows one row "Deathbringer ×2", the raid chat
  line reads "reserved by Cat ×2 (20)", and the "changed your reserves"
  line says "now Deathbringer ×2". The officer's menu on such a row reads
  **Change one to …** and **Remove one of the 2**.

## v0.18.31 (13 Dec 2026): choose an instance on Loot → Reserves

- **Choose an instance on Loot → Reserves** (owner, 13 Dec: "add a filter
  to the soft reserves so we can choose e.g. Barrow Deeps or Onyxia and
  choose reserves on that specifically"). On a night with several
  instances, a menu beside the raid menu reads **All instances**, **Barrow
  Deeps (69)**, **Onyxia's Lair (28)** and so on. Picking one shows only
  that instance's items and who reserved them, and the line under the list
  says "Onyxia: 0 of 1 reserved"; **Reserve this** greys out once that
  instance's reserves are used. Nights with one instance don't show it.

## v0.18.30 (13 Dec 2026): type a name in the Points menus, no UBRS drops in the History

- **Type a name in the Points form** (owner, 13 Dec: "why can't I just type
  someone's name in and select rather than only having a drop-down
  list?"). On Loot → Points → Change points, the Character, Item, To
  character and To item menus now open with a search box at the top: type
  part of a name, the list shrinks to the matches, press Enter to pick the
  first one (or click one). Escape closes it. Any menu can have this now
  (`W.Menu` `search = true`, pure `W.MenuMatch`).
- **History no longer fills up with UBRS drops** (owner, 13 Dec: "The
  history loot list is super messy, just including all my UBRS runs. It
  shouldn't do this - should only do it for our raid events"). Drops looted
  in a dungeon group or a member's group (UBRS, alt runs) aren't added to
  the loot lists any more; only the officers' raid nights learn new drops.
  The UBRS "Loot list" rows already in the History are hidden (searching
  still finds them) and those items stay reservable for UBRS. Rolling in
  those groups works as before.

## v0.18.29 (13 Dec 2026): officers change someone's reserve, two raids a night count both

- **Officers can remove or change someone's soft reserve** (Nuhra,
  officer, 13 Dec: "Give me the option as officer to remove/change
  someone's SR"). On Loot → Reserves, click a row in **Who reserved what**:
  - **Change to [item]**: the item you picked on the left takes its place;
  - **Remove this reserve** (one of two, if they reserved the item twice);
  - **Remove all of Name's reserves**;
  - **Open their character**.
  The raid's rules still apply (only its loot, its number of reserves).
- **Works after the lock**: an officer's change counts that night straight
  away, without locking again, and goes to the raid group inside the
  instance like a player's own reserve. Members still can't change theirs
  once locked; a reserve claiming to be an officer's change is only
  believed when an officer sent it.
- **The player is told**: a chat line ("Nuhra changed your reserves for
  Onyxia's Lair: now …" or "all removed"), and their reserve line on the
  Loot page reads "changed by Name". Hovering a row in Who reserved what
  shows who changed it.
- Officers on older versions running the loot still use the reserves as
  they were at the lock (they don't know about the change mark).
- **A night with two raids counts both raids' reserves** (owner, 13 Dec:
  a Barrow Deeps + Onyxia event "only giving 1 SR"). Each instance keeps
  its own number from Loot → Rules: 1 for Barrow + 1 for Onyxia = 2
  reserves, at most 1 from each raid's loot ("Onyxia's Lair allows 1
  reserve" if you try two). Before, the night got the larger of the two
  limits for everything. Who reserved what reads "1 BARROW + 1 ONYXIA".
  Reserves from older versions are counted the same way, so everyone's
  two reserves count once the officer running the loot has this version.

## v0.18.28 (13 Dec 2026): old Onyxia helms off the reserves, /sr always answers

- **"/sr does nothing"** (owner, 13 Dec; a /reload fixed it, so most
  likely the addon had been updated while the game was running). Two
  other things that would look exactly like that are now handled too:
  - **another addon that also registers `/sr`**: the game's chat box picks
    one of the two in no fixed order. Short Royalty now keeps `/sr` (it
    puts itself back after the chat box reads the commands) and says once
    in chat which addon also uses it. `/shortroyalty` and `/sk` still work;
  - **an error the game hides**: Lua errors aren't shown unless they're
    turned on, so a command that failed looked like nothing happened. Now
    it says "That command hit an error: …" in chat and keeps it for
    `/sr debug`.
- **Reserves showing "item 16914" / "item 16939"** (owner's screenshot,
  13 Dec). Those are Netherwind Crown and Dragonstalker's Helm, Classic
  tier helms that were on Onyxia's list until v0.18.22 switched to
  softres.it's Forever list (Forever drops Corrupted Helm tokens instead).
  An officer's addon had shared the old list through the History, so they
  stayed reservable, and the addon no longer knew their names. Now:
  - an officer's addon takes items its shared list dropped off the raid's
    list again (Forever's own lists only; drops seen in game and pasted
    lists stay). A reserve on one stops counting, so that player is asked
    to reserve again;
  - items that leave a list keep their name and picture
    (`SK.Data.LOOT_OLD`, kept by tools/loot.js), with "No longer on the
    raid's loot list" on hover.
- `/sr debug` has a "Slash commands" line: who else registered `/sr` or
  `/sk`, and whether the game itself uses `/sr`.
- The loot lists already match softres.it (rechecked 13 Dec: Barrow Deeps
  69, Hyjal Summit 195, Onyxia's Lair 28 items; released by the Loot lists
  job as v0.18.26 and v0.18.27). That job now checks the new file loads in
  Lua 5.1 before it releases (its releases skip the test run).

## v0.18.27 (12 Dec 2026): loot lists updated

Made automatically by the Loot lists job from warcraft.wiki.gg and
Forever's item data. An officer's addon on this version shares the new
items with everyone, so players on an older version can reserve them too.

- Hyjal Summit: 193 → 195 items.

## v0.18.26 (12 Dec 2026): loot lists updated

Made automatically by the Loot lists job from warcraft.wiki.gg and
Forever's item data. An officer's addon on this version shares the new
items with everyone, so players on an older version can reserve them too.

- Barrow Deeps: 64 → 69 items.
- Hyjal Summit: 169 → 193 items.
- Onyxia's Lair: 27 → 28 items.

## v0.18.25 (11 Dec 2026): Take all is always there

- **Take all to my bags was missing** (owner, 11 Dec, after the first raid
  night: "the 'loot everything to bags' was missing from the menu"). The
  entry in the game's master-loot popup needed an officer rank, a raid
  group, the Loot master switch and an item link Short Royalty could
  read; if any one failed, it didn't show. The popup only opens for the
  master looter, so now only the Loot master switch (and Loot off)
  counts: any rank, raid or party, and an unreadable link no longer hides
  it (those items are taken by their slot). "Roll with Short Royalty"
  keeps its rules.
- **Two more ways to do it:** a **Take all** button on the small Loot
  master window (shown while you master loot an open loot window) and
  `/sr takeall` (also works in a macro). An empty loot window now says so.
- `/sr debug` has a **Master-loot popup** line: how often it opened, the
  last time, whether the item link was readable, and why each entry was
  or wasn't there. Which of the old checks hid it on raid night isn't
  known (the looter had the latest version and an officer rank, and
  "Roll with Short Royalty" was missing too); that line will tell next
  time.
- If the game's menu code wasn't ready at login, the popup entries are
  hooked again when the next loot window opens, and the Alt-click hook no
  longer depends on the popup hook working.

## v0.18.24 (10 Dec 2026): filter reserves by kind, Shift-click links

- **Filter reserves by kind** (owner, 10 Dec: "on the SR, maybe we need
  to split out into people being able to filter to ring, cloth, mail,
  etc"). Loot → Reserves has a menu beside the search box: All items,
  Cloth, Leather, Mail, Plate, Rings, Necks, Cloaks, Trinkets, Weapons,
  Off-hand (shields and held in off-hand), Relics and Other (tokens and
  anything else). It lists only the kinds the raid has, with how many,
  works together with the search, and remembers your choice. Cloaks are
  their own kind, so "Cloth" is cloth armour only.
- **Shift-click an item to link it in chat** (owner, 10 Dec: "if I
  shift-click an item into chat it should link it as well"). In every
  item list of the addon (Reserves, Points, History, Loot night…),
  Shift-click puts the item's link into the chat box you're typing in, or
  opens the chat box with it. An item the game hasn't loaded yet is asked
  for first; one it can't link at all goes in as its name in brackets.

## v0.18.23 (10 Dec 2026): soft reserves off for a raid

- **Soft reserves off for a raid** (owner, 10 Dec: "we maybe want to
  pause SR for the first few raids. can we add a toggle for SR for each
  raid?"). Officers open a raid's ··· menu: **Turn soft reserves off for
  this raid**, or for it and the rest of its weekly series; **Turn soft
  reserves back on** undoes it. With reserves off, nobody can reserve, the
  reserve pop-up and the raid's Reserve loot button don't show, loot is
  rolled MS / OS with no reserves, and the night gives no bonus points.
  Reserves made before are kept and count again if reserves are turned
  back on. The raid's page reads "SR off" next to Mandatory / Voluntary,
  and Loot → Reserves says reserves are off. Members on older versions
  can still pick items, but those picks never count for officers on this
  version.

## v0.18.22 (10 Dec 2026): loot lists for the new raids

- **Barrow Deeps, Hyjal Summit and Onyxia have full loot lists** (owner,
  10 Dec: "softres.it has been updated with the new loot from Forever
  raids"; softres.it's owner gave permission). `tools/loot.js` reads
  softres.it's lists for raids with no Forever page on the wiki: Hyjal
  169 items, Barrow Deeps 64, Onyxia 27 (Forever's Onyxia, with its new
  items, replaces the original game's list). Every ID is checked against
  Forever's own Item table (it must be there, with the same slot) and its
  item names where Forever shows them; anything that doesn't fit is
  reported like the wiki's problems. The Loot lists job does this every
  2 hours, so softres.it's later additions arrive by themselves.
- Items the game can't show yet get their **real icon** (the game's own
  file ID from Forever's Item table) and their armour or weapon type.
- With lists known, the reserve pop-up comes back for mandatory Barrow
  Deeps and Hyjal raids (once a day, at your first login).

## v0.18.21 (10 Dec 2026): mandatory and voluntary raids

- **Mandatory or voluntary raids** (owner, 10 Dec: "The warnings about
  signing etc are a bit much … only the mandatory weekly raids get those
  pop-ups and everything else just shows voluntary, come if you want").
  Officers pick **Mandatory** or **Voluntary** in the Calendar's day box
  when making a raid (or a weekly series), and can switch an existing raid
  (or it and the rest of its series) from the raid's ··· menu. Every raid
  made before this version stays mandatory.
- A **voluntary** raid gets no sign-up pop-up, no reserve pop-up, no "No
  answer" rows for officers, and doesn't count for attendance or the
  Raider check. Its page says "Voluntary" next to the time, and with no
  answer yet: "Voluntary: come if you want. Sign up if you're coming."
  The Raids list marks it "vol"; the calendar shows it dimmer until you
  answer. Signing up, groups, reserves and Loot night work as before.
- **Dungeon groups (UBRS) and members' groups are always voluntary**, so
  they no longer get the raid-day reserve pop-up either.
- Older versions show every raid as mandatory until they update, and a
  guildmate on an older version passing a raid on keeps its mark (the
  newer games fill it back in).

## v0.18.20 (9 Dec 2026): no reserve pop-up after the raid

- **The reserve pop-up stops when the raid starts** (owner, 9 Dec: "Raid
  today: UBRS, 18:00 … Nothing reserved yet" showed 2 and a half hours
  after the dungeon ended). The raid-day box used to count the raid as
  "today" until 8 hours after its start. Now it only shows before the
  start, whether or not you're in the raid group: reserving after that is
  too late anyway.

## v0.18.19 (9 Dec 2026): leaving the guild clears its data

- **Players who leave or are kicked lose the guild's data** (owner, 9 Dec:
  "We have had to kick some people and are worried about them seeing
  everything"). Once the addon is sure a character has left the guild
  (no guild for 2 minutes in a row, or its new guild's roster arrives), it
  deletes that guild's saved data from their computer: members, gear,
  professions, raids, sign-ups, reserves, points and officer data. With no
  guild left on the account, milestones, loot nights, loot rules, trade
  timers and guildmates' Short Words colours go too. It waits while another
  character on the same account is still in the guild. Already true
  before: kicked players get nothing new (only guild members are sent
  anything, and messages from outside the guild are ignored), officer data
  only ever went to officers, and notes were never shared. **Limits:** it
  only works for players who run this version and log in; someone who
  keeps an old version or a copy of the saved file keeps that copy.

## v0.18.18 (9 Dec 2026): reserve pop-up once a day

- **Reserve pop-up once a day** (owner, 9 Dec: it kept popping up at
  random). The "reserve your loot" box now only shows at your first login
  of the day, once. It no longer comes back every 30 minutes on raid day
  or when you join the raid group. Logging in during combat shows it when
  the fight ends. Reserving still closes it, and it still doesn't show
  for raids with no loot list yet.

## v0.18.17 (9 Dec 2026): fresh start, save the bonus later

- **Fresh start for Thursday** (owner, 8 Dec: "Clear the soft reserves,
  loot history and points so far so we start fresh on Thursday night raid
  night"). Every game on this version forgets the points history (night
  bonuses, wins, changes by hand, moves), the reserves and the locks made
  before 8 Dec 2026, 22:48 (UK time), and ignores copies of them still
  sent by games that aren't updated yet. Kept: the raids' loot lists and
  the bonus and reserves-per-raid settings. Officers' own loot nights from
  before then go too. **Everyone needs this version before Thursday**: an
  older game still shows the old points.
- **The bonus can be saved after the night** (owner, 8 Dec: "I've reserved
  an item yesterday, didn't get it - but now my points are nowhere to be
  seen"). Points only come once an officer presses End of night → Save the
  bonus, and the Loot night page stopped offering it 8 hours after the
  raid's start. Now, with no raid tonight, the Loot night page shows the
  newest night whose bonus isn't saved (up to 7 days after its start) with
  its End of night list and Save the bonus. Only the officer whose game ran
  the loot has the night (who was in the raid group).
- **Reminder to save the bonus**: that officer gets a box "Bonus not saved:
  <raid>" about a minute after logging in and when leaving the raid group
  (never in a raid group or in combat, once per raid per session); **Check
  & save** opens the list. It closes once the bonus is saved.
- A raid's bonus can be saved only once, by whichever officer: if another
  officer already saved it, Save says so.
- Saving an earlier night's bonus no longer adds the people in your raid
  group now.
- **No reserve pop-up while a raid's loot is unknown** (owner, 8 Dec:
  "remove the pop up for reserving for the upcoming raids as we don't know
  what the items are yet, the page is totally blank"). The reminder now
  waits until at least one item on the raid's list has a name, not just
  any item ID. (Since v0.18.2 it already skipped raids with no list at all,
  so a player still getting it for Barrow Deeps or Hyjal is probably on an
  older version.)

## v0.18.16 (8 Dec 2026): runs for everyone, drag swaps, Loot off, raid-only reserves

- **Everyone sees the second run** (owner, 8 Dec: "one of the officers
  created an additional group for barrow deeps, but the rest of us can't
  see it … the guy that made it can see it"). A copy of the raid passed on
  by an older version (before v0.18.15) has the same time but no runs, and
  the addon thought that copy was up to date, so the runs never arrived and
  run 2's players were missing. Now the runs count when two copies are
  compared, a copy without them takes them from one that has them, and an
  officer's game answers an older copy with its own. Everyone needs
  v0.18.16; the runs arrive within a couple of minutes of logging in.
- **Dragging a name onto another swaps them** (owner: "dragging names of
  people already assigned to groups … causes the names to disappear",
  "should just swap with wherever the mouse is let go"). Each name row in a
  group box is now pinned by its own top corners (it was also tied to the
  middle of the box, which can stack the rows on top of each other in
  game), and letting go over a group, even between rows, swaps with the
  player level with the mouse instead of saying the group is full.
- **The roll window moves** (owner's screenshot: "The roll window should
  be movable around the screen"). Drag it anywhere; it remembers the
  place. To put it somewhere before a roll, type `/sr rollbar` (or
  Settings → Advanced → Roll window → Place): a sample shows for 30
  seconds, and its buttons only close it. `/sr reset` puts it back.
- **Only the raid's loot can be reserved** (owner: someone reserved an
  item that doesn't drop in the raid by typing its item ID; "they
  shouldn't be reservable full stop"). Reserving checks the night's loot
  list (the addon's list, drops learned on the night, items officers
  added) whatever item ID is asked for, and says "… doesn't drop in this
  raid". A reserve like that from another game (an older version, or a
  script) is kept but never counts: it isn't shown, doesn't use up a
  reserve, isn't in the officer's lock, gets no roll bonus and no
  end-of-night points. Points already given for one stay until an officer
  changes them on the Points page.
- **Loot off: the panic switch** (owner, 8 Dec: "we need a panic turn off
  button for loot in case something goes wrong and we just want to turn
  the loot system off"). A **Loot off** button on the Loot page (right of
  the tabs) and in the Loot master window, or `/sr loot off`. It stops,
  on your game: a running roll (no results posted; the raiders' roll
  pop-ups close), reading rolls and drops, every chat line, the roll
  pop-up, trades and whispers, master-loot helpers, Take all, trade
  timers, reserve reminders and the automatic loot-list updates.
  Reserves, points and the history stay and can still be read. It stays
  off after a reload until you press **Loot on** (or `/sr loot on`). The
  officer running the loot turning it off is enough for the raid: the
  roll pop-ups only ever come from them.
- **Signed counts fit** (owner's screenshot: "signed is cut off"). The
  Raids list's Signed column is wider and reads "11/10"; hovering a raid
  shows its full name, time and counts (handy when "Barrow + Onyxia" is
  cut in the normal window width).
- **Loot to yourself never trades or whispers you** (owner: "If the loot
  master awards the item to themselves, it tries whisper himself and trade
  himself. This shouldn't ever happen."). Awarding yourself, Give on the
  hand-out list, a trade timer row, or being tonight's disenchanter now
  marks it handed out ("already in your bags"); with master loot and the
  loot window open it goes straight to you.

## v0.18.15 (8 Dec 2026): a second run of the same raid

- **Runs** (owner, 8 Dec: "There's a high chance we'll run two groups for
  barrows (10man) and other 10 mans going forward. We need the option to
  create a 'group 2 run' in this view"). On Raids → Groups, officers (and a
  group's maker) get a **+ Run** chip: pick *2 runs, 20 players* and the
  page shows four groups, **Run 1 · Group 1/2** and **Run 2 · Group 1/2**.
  Drag people into either run as before. Barrow Deeps and UBRS can have up
  to 4 runs, Hyjal 2, Onyxia 1 (the game's raid holds 40).
- **Auto-fill** gives each run its own tanks and healers (2 and 3 for a
  ten) and shares the DPS between them.
- **Invite & arrange** works for one run, the one you lead: the run you're
  placed in, or it asks once (*I lead run 2*); the Runs menu changes it.
  The button then reads *Invite & arrange run 2*.
- Members see "You're in run 2, group 1."
- Going back to fewer runs puts the players of the runs taken away back
  to *In* without a group. In / Bench, reserves and attendance stay one
  list for the night.
- Older versions keep the groups but show run 2's players as In without a
  group, until they update.

## v0.18.14 (8 Dec 2026): when people signed up, and the guild's picking order

- **When each player signed up, and their rank** (owner, 8 Dec: "Need to
  add date and time a person signed to a raid", then "we don't need ilvl or
  attune in this part, also only need role not spec" and "move the rank to
  be in that view"). The raid line-up is now **Name, Status, Raid, Role,
  Rank, Signed**: Rank reads Raider, Trial or Member (how the player is
  picked), Signed the day and time ("9 Dec, 15:59"). Spec, item level and
  Attuned are gone from the list (the line above it still names who isn't
  attuned and the item-level range). Changing role or moving between
  Signed up and Tentative keeps your place; answering Can't come (or being
  removed) and signing up again starts from the new time. Sign-ups made
  with older versions show their last answer instead (greyed; the hover
  says so). The hover names the real guild rank when it isn't the Rank
  word ("Guild rank: Officer, counts as Raider").
- **The guild's roster rule** (owner's screenshot of the guild's rules:
  composition first, then **guild rank**: Raider before Trial Raider before
  Member, then **sign-up date**: the one who signed up first). Within each
  role, the line-up now lists Raiders first, then Trial Raiders, then
  Members, each by who signed up first, so officers can read the order
  straight off. Officers, raid leaders and the Guild Master count as
  Raiders; someone signed up on an Alt-rank character counts with their
  main's rank. **Auto-fill** (Raids → Groups) picks the same way: enough
  tanks and healers (officer-set mains for the role first), then rank,
  then sign-up date. The planner's Raider / Backup status and attendance
  now only break ties. Composition and performance stay the officers' call.
- Everyone needs this version for sign-up times to travel: older versions
  keep the sign-up but drop its time when they pass it on.

## v0.18.13 (8 Dec 2026): the loot window like Gargul's

- **The loot window, the way you use Gargul's** (owner, 8 Dec, with a
  Gargul screenshot: "all that's needed is start and stop (start triggers a
  reroll if I click it after the rolling is done), post results should come
  automatically", "I … always have up on my screen"). The small Loot master
  window now has **Start / Stop**, **Clear**, **Award**, **Disenchant** and
  the close button:
  - **Post results** and **Re-roll** are gone from it. The results go to
    raid chat **by themselves when the roll timer runs out** (Stop still
    posts them at once). If the game refuses a line it didn't get a button
    press for, a **Next line** button appears and you're told once; the
    chat box isn't opened behind your back.
  - Once the roll is over, **Start reads Re-roll**: pressing it clears the
    old rolls and starts again (also on the Loot page).
  - **Clear** stops the roll and clears the item and its rolls.
  - **Award** also ends a running roll; as before it posts the winner in
    raid chat and, with the item in your bags, opens the trade.
  - It **opens again after a /reload or your next login** if you left it
    open. Closing it (×, Esc, /sr lm) stops that.

## v0.18.12 (8 Dec 2026): the loot window, Award opens the trade, "I gave [item] to Name"

- **The loot window** (owner, 8 Dec: "a small window that's movable and
  usable in-game … add a button to it which opens the full module"). A
  small **Loot master** window (340 × 360) for rolling loot out: pick the
  drop, **Start** / **Stop**, **Post results**, **Re-roll**, the rolls
  ranked best first (click one to pick the winner, hover for roll + points
  = total), **Award to Name**, **Disenchant**, and how many items are still
  to hand out. It opens by itself when you Alt-click an item or pick "Roll
  with Short Royalty" in the master-loot popup, and with **/sr lm**; the
  Short Royalty window stays closed. **Full view** opens Loot night on the
  Loot page (raid check, lock reserves, Hand out, End of night), **Hand
  out** opens its list. Drag it anywhere (it remembers), Esc closes it,
  /sr reset centres it. Officer tools only.
- **Award opens the trade by itself** (owner, 8 Dec, with a Gargul
  screenshot: "Would it be possible to auto-open a trade window, and to
  send that whisper?"). When the item is in your bags (after Take all to my
  bags), Award now opens a trade with the winner straight away, and the
  item goes in; you press Trade. If they're out of trade range, or no
  trade window opens within 4 seconds, they get a whisper: "I tried to
  trade you [item], but it didn't work. Open a trade with me for it as
  soon as you can." If you won it yourself, it's simply marked as given.
- **"I gave [item] to Name." in raid chat** (owner: "then get the
  auto-message 'I gave X to Y'"): once an awarded or disenchanted item
  reaches its player, by master loot or a finished trade. Loot rules'
  greens stay quiet. The Rules switch is now **Announce loot in raid chat**
  (epics you loot, and these lines). A line after a trade isn't from a
  button press, so the game may refuse it: then chat says so once.
  `/sr debug` counts them.

## v0.18.11 (8 Dec 2026): Take all to my bags

- **"Take all to my bags" in the game's master-loot popup** (owner, 8 Dec:
  "it speeds it up by the loot master just taking it all and then rolling
  it out as we're moving to the next boss"). Click any item in the loot
  window as master looter: under "Roll with Short Royalty" there's now
  **Take all to my bags**, which assigns everything in that loot window to
  you in one click (officer and raid leader ranks). Then, on the way to the
  next boss, Alt-click an item in your bags to roll it out, Award it, and
  the trade timers show who it's for and how long you have to trade it.
  If the game doesn't let an addon assign loot, chat says so and you assign
  with Assign Loot as before. `/sr debug` has a "Take all to my bags" line.

## v0.18.10 (8 Dec 2026): loot master tools behind one switch, only as master looter in a raid, epic loot announced

- **Loot master tools have one on/off switch** (owner, 8 Dec: "put the
  loot master stuff in its own module to be able to toggle on or off until
  we are finished"). Settings → Display → **Loot master tools (officers)**,
  on by default. It covers Alt-click to roll, "Roll with Short Royalty" in
  the game's master-loot popup, Hand out and loot rules, the trade timers
  and the new epic announcement. Switched off, Loot night still reads rolls
  and records wins, so reserves and points keep working. It replaces the
  Trade timers switch.
- **They only wake up as master looter in a raid group** (owner: the trade
  timers "and other windows popped up during my strat ud run"). Before,
  any group counted on the evening of a raid or UBRS group, so a 5-player
  Stratholme party opened windows and could even add Stratholme drops to
  UBRS's loot list. Now Alt-click and the popup entry do nothing (and say
  nothing) unless you're the master looter in a raid. Loot night only reads
  rolls and loot in a raid group (UBRS is a 10-player raid group).
- **Trade timers: a × on each row** (owner: "some kind of button to hide
  items already given out/not relevant"), and the bags are only read as
  master looter in a raid. After the raid the window keeps just the items
  it saw then, for 5 hours, so dungeon loot never shows.
- **Why a chat line was typed in** (owner: "I had to click enter for it to
  post in chat"). When a line can't be sent and is typed into the chat box
  instead, chat now says why, once per reason. `/sr debug` shows it on the
  new "Chat lines" line. **Remind in raid chat** now sends like the roll
  lines (it used to always type in).
- **Epics you loot are announced** (owner: "Can the addon announce when I
  pick up epics to my bag in raid?"). As master looter in a raid, epic or
  better loot that lands in your bags goes in raid chat as one line:
  "Looted to my bags: [item], [item]". Loot → Rules → Rolling →
  **Announce epics I loot**. It's sent without a button press, so the game
  may refuse it: then chat says so once, and your button lines aren't
  affected.

## v0.18.9 (7 Dec 2026): trade timers read the right hours

- **Trade timers read 1 hour or more too long** (owner, 7 Dec: the window
  said 4 h 36 min to 4 h 53 min, but the trade time is at most 4 hours).
  The game writes its time words as grammar codes ("3 |4hour:hours; 53
  min"): the addon read the "4" in "|4" as 4 hours and skipped the real
  hours, so every item showed "4 h" with the right minutes. Codes and
  colours are now turned into plain words first (`Compat.PlainText`).
- **`/sr debug` shows the trade time in the game's own words**: a new line
  "Trade time, the game's words" gives the last tooltip's trade line and
  what the addon read from it.

## v0.18.8 (7 Dec 2026): anyone can make named groups on the Calendar, roll window picture, roll window for the loot officer

- **Anyone can make a group on the Calendar** (owner, 7 Dec: "non-officers
  should be able to create events in the addon calendar for e.g. alt runs
  or world tours for dungeons"). The day box now offers every instance to
  members as well as a new **Other** choice, plus an optional **name** (up to 40
  characters), shown instead of the instance name. A member's event in a
  raid instance is a group (an alt run), not a guild raid: it doesn't count
  for attendance, the Raider check or sign-up reminders, and has no soft
  reserves or Loot night. Other groups have none of these either.
  Members' UBRS groups keep reserves, as before. Still 3 coming up per member.
  Older versions don't show these groups.
- **Roll window: the item's picture** (UBRS screenshot, 7 Dec: "The item
  should also appear on this pop-up"). The picture was blank because the icon
  folder was added in front of an icon the game had already given.
- **Roll window for the loot officer too** (UBRS, 7 Dec: "the Loot Master
  was the only one that didn't get the pop-up"). The addon ignores its own
  messages, so whoever pressed Start never got the window. It now opens for
  them directly.

## v0.18.7 (7 Dec 2026): Start always shows, chat in one press, Disenchant any time, trade timers, loot to your bags

- **Alt-click explains itself** (UBRS, 7 Dec, master loot on: "They alt
  click the item and nothing happens"). Alt-click only works for an
  officer rank with officer tools on (`/sr officer`, per character) and
  while a raid or dungeon group made in Short Royalty counts as now (from
  3 hours before its start time to 8 hours after). It used to do nothing
  without a word otherwise; now it says which it is in chat: "Officer tools
  are off on this character: type /sr officer", or "No raid or dungeon
  group for now … make it on Raids > Calendar", or, for a master looter
  without an officer rank, who can run Loot night. A lead rank who is
  master looter gets the officer tools switched on by the Alt-click itself.
  Members Alt-clicking in their own bags still see nothing.
- `/sr debug` → "Last Alt-click not taken" shows the last reason.
- **Start was missing** (an officer's screenshot, 7 Dec: "The start isn't
  there?"). The Loot night page was still showing **Hand out**, which
  hides Start, Post results and the rolls. Hand out and End of night
  stay open until their button is pressed again, and that button looked
  like a tab. Now Alt-clicking an item (or "Roll with Short Royalty")
  always goes back to the rolls with Start showing, and while Hand out
  or End of night is open its button reads **Back to rolls**.
- **Loot night words no longer overlap** (same screenshot): the raid
  check has its heading and "Remind in raid chat" on their own row, each
  list of names on its own line (as many names as fit, then "+N"; hover
  for everyone), and the line under the item is just "Reserved by N" (the
  roll order is in the roll list until someone rolls, and on Start's
  tooltip).
- **Master loot puts tradeable items in your bags** (owner: "the items
  should also go into the master looter's bags for them to then be traded
  to the players. Obviously this shouldn't happen for BoP items."). Award
  (and Disenchant) with master loot: an item the game says binds on
  equip, on use or not at all goes to **you**; it stays on Hand out as "In
  your bags: trade", and Give opens a trade with the winner and puts it
  in. Bind on pickup, quest and account items, and any item the game
  can't tell us yet, go straight to the winner as before. Loot rules
  (round robin, disenchanter, Me) are unchanged.
- **One press sends every chat line** (owner: "They're having to manually
  send the chat lines too?"). Start and Post results used to send only the
  first line and leave the rest on "Next chat line". Now one press sends
  them all, like Gargul; only if the game refuses a line (or blocks
  Short Royalty) do that line and the rest wait for the button.
- **Disenchant, any time** (owner: "I would really like the disenchant
  button even if people did roll"). It's a proper button now, works
  after people rolled (it stops the roll; nobody's points change), and
  the first time each night it asks right there who disenchants instead
  of sending you to Hand out.
- **Trade timers** (owner: Gargul "has a popup that tracks when I got
  stuff in my bag and how much longer I can trade it for"). Officers get a
  small window listing the loot in their bags still to trade: who it's for
  (from Hand out) and how long the game still lets you trade it, read from
  the item's own "You may trade this item … for the next 1 hour 52 min"
  line; shortest first, red under 20 minutes; bind-on-equip items owed
  from master loot show "no time limit". Click a row to open the trade.
  The × hides it until something new arrives; Settings → Display →
  **Trade timers**. `/sr debug` → "Trade timers" line.
- **Who gets no roll pop-up** (owner: "Only some people are getting the
  pop up to roll, not everyone"). The pop-up needs Short Royalty v0.17.0
  or newer; anyone else only sees the raid warning, and their /roll still
  counts. Loot night's raid check now lists them: "No roll pop-up (old or
  no addon)", with their version on hover.

## v0.18.6 (7 Dec 2026): roll with Short Royalty from the master-loot popup

- **"Roll with Short Royalty" in the game's master-loot popup** (an
  officer on the UBRS run, 7 Dec: "I got this popup and then people got
  asked to do a regular roll … no rolls popped up in the chat"). Clicking
  an item in the loot window as master looter opens the game's popup:
  **Assign Loot** and **Request Roll**. Request Roll is the game's own
  Need/Greed roll: it knows nothing about reserves or points, and nobody
  types /roll, so Short Royalty had nothing to read. The popup now also has
  **Roll with Short Royalty** (officers and raid leaders): it picks the
  item on Loot night and starts the roll (the raid-chat message, the
  raiders' MS / OS / Pass window, reserves and points), and opens the Loot
  page. Afterwards hand the item over with **Assign Loot** (or Hand out).
  It's greyed out, with the reason on hover, when there's no raid or
  dungeon group tonight or a roll is already running. A lead rank who
  hadn't typed `/sr officer` gets the officer tools switched on.
- `/sr debug` → Roll-outs says whether the popup entry is hooked in.

## v0.18.5 (7 Dec 2026): the reminder's Reserve button works, words never cut off

- **Reserve button fixed** (owner: "the reserve button does nothing when
  being clicked on"). The reserve reminder's **Reserve** only switched the
  addon window's page, so with the window closed nothing showed. It now
  opens the window on Loot → Reserves for that raid, also in combat (like
  `/sr loot`). Alt-clicking an item for Loot night had the same problem
  and is fixed with it.
- **Pop-ups fit their words** (owner: the reminder's text was "all cramped
  and cut off … should never happen on any window or pop-up"). The reserve
  reminder, sign-up reminder, flight box and roll window now widen to fit
  their title and line (up to 900 px, or the screen); longer words wrap
  onto more lines and the box grows taller. A little more room between
  the words and the buttons.
- **Buttons fit new words**: a button sized by its words re-measures them
  whenever they change or it shows (the font can load after it is made).
- **`/sr debug` lists cut-off text**: any text the game had to shorten
  ("…") on a page or pop-up you opened this session, so the ones left can
  be found and fixed. List cells, which show the rest on hover, don't count.

## v0.18.4 (7 Dec 2026): search when reserving, complete UBRS and Onyxia lists

- **Search the loot list when reserving** (owner: "a way to search for
  items specifically when reserving, rather than scrolling through the
  list"). Loot → Reserves has a search box above the items: type part of a
  name ("felst"), a slot or type ("neck", "dagger", "one-hand"), or an item
  ID. Several words must all match. The chosen item is always one of those
  shown, so **Reserve this** never picks something hidden by the search.
- **UBRS list: three missing items added** (owner: "I'm not seeing Leggings
  of Torment"). Lord Valthalak's **Leggings of Torment**, **Handguards of
  Savagery** and **Shroud of Domination** were missing: their wiki pages
  link to the wrong item (Draconian Aegis of the Legion's), so the list
  tool took them as duplicates. It now trusts each page's own tooltip ID
  when the links disagree. UBRS now has 83 items: everything in the
  wiki's loot table for every boss.
- **Every item is now checked by its name** (owner: "make sure this
  doesn't happen for any other item"). The loot-list tool only uses an
  item ID when Forever's item data or the item's own wiki page confirms
  the name. An item it can't confirm, two items on one ID, or an item
  that leaves a list is reported: the automatic Loot lists job opens a
  GitHub issue (so it reaches the owner by email) instead of dropping
  anything quietly. A list is never swapped for an empty one, and quest
  items the wiki marks "(quest)" are left out.
- **Onyxia's list is checked again.** The wiki changed the format of its
  Onyxia page, so the list hadn't been rechecked since 16 Nov. It is now
  read like UBRS's: all 20 items confirmed, plus **Scale of Onyxia**
  (skinned from her). The tool also reads the coming Barrow Deeps and
  Hyjal Summit pages in either format.

## v0.18.3 (7 Dec 2026): soft reserves for UBRS groups, loot lists that update themselves

For a test run in Upper Blackrock Spire (owner, 7 Dec):

- **Dungeon groups get soft reserves and Loot night.** A UBRS group now
  works like a raid on the Loot page: reserve items (**Reserve loot** on
  the Raids page once you've signed up), the reserve reminders, and for
  officers Loot night (lock, drops, Start, rolls, Award, hand out, End of
  night). Officers set how many reserves UBRS allows on Loot → Rules.
  Points for UBRS items are their own (an item only drops in one place).
  Dungeon groups still don't count for attendance or the Raider check.
- **UBRS loot list.** About 80 items (uncommon and better) from the
  original game's Upper Blackrock Spire, until Forever has its own list.
  Forever's own item data doesn't hold them yet, so names and icons come
  from the list. Items that really drop are learned, as for raids.
- **Reserve inside the instance.** A reserve you make or change goes
  straight to your raid or party (not only to the guild, which pauses in
  instances), and again when the group changes, so the officer running
  Loot night has it even if they join late. Never in combat: it goes
  right after. Only your own reserve travels this way.
- **Loot lists update themselves.** The loot-list job now checks
  warcraft.wiki.gg and Forever's item data every 2 hours (was once a
  day), and when a list changes it **releases a new version by itself**
  (CurseForge too). Once one officer has that version, their addon shares
  the new items with everyone through the History, so players who
  haven't updated can reserve them too. Those shared entries stay out of
  the History list (a search still finds them).
- **Paste a loot list** (Loot → Rules, officers, for when no source has the
  drops yet): paste item addresses
  (`wowhead.com/forever/item=12345/...`), item links or item IDs, many at
  once, and they go on the chosen raid's loot list. Everyone's addon gets
  it through the History: no new version needed. For a new raid whose
  drops come out the day before.
- **Loot night in a party.** Loot night also reads rolls and drops in a
  five-player party (it used to need a raid group), and the lock and raid
  check count the party as the group.
- Everyone in the run should update: older versions don't show reserves
  for a dungeon group, and the officer needs this version for Loot night.

## v0.18.2 (7 Dec 2026): no reserve reminders before the loot is known

- **No "Nothing reserved yet" box for a raid whose loot isn't known.**
  Barrow Deeps and Hyjal Summit have no loot list yet (their drops aren't
  known yet). Until the first item is on the list, the login and
  raid-day reserve reminders stay quiet for those raids. They come back
  once an officer loots the first boss (drops are learned) or adds an item
  on Loot → Rules.

## v0.18.1 (5 Dec 2026): who hasn't answered, sign-up reminders

From the officers (5 Dec):

- **Officers see who hasn't answered a raid.** At the end of the raid's
  list on the Raids page: everyone with a **Raider** or **Trial Raider**
  rank who hasn't answered it on any of their characters and isn't away
  that day, Trial ranks first, marked *No answer*. The line under the
  figures counts them ("4 raiders not answered"). Not for dungeon groups.
- **Sign-up reminders for raiders.** If you have a Raider or Trial Raider
  rank and haven't answered a raid in the next **10 days**, a box asks you
  with **Sign up**, **Tentative** and **Can't come** buttons ("Not sure yet?
  Tentative is fine for now"). One press answers; the next raid follows.
  It comes once per login, about 90 seconds after it (or as soon as you're
  out of combat or an instance). Never in combat or inside an instance, no
  sound, nothing sent to chat.
  Everyone needs this version for their own reminder.

## v0.18.0 (3 Dec 2026): a new look

The owner asked for "a complete redesign from scratch … just design … Apple,
Ferrari, Lamborghini". The plan and the mock-up are in
`docs/proposals/v0.18-redesign.md`. Both steps are built: first the
colours, fonts, glass sidebar, Overview and the shared pieces every page
uses, then the pages' own layouts (owner: "finish working on the other
pages"). Nothing works differently; only the look changes.

- **Plum glass.** The sidebar is a sheet of glass in plum, from the crest's
  pink: lighter at the top, a soft diagonal sheen, a pink-lit right edge and
  a faint glow at the bottom. The page carries a fainter wash of the same
  glass, and the blacks and greys lean towards the same plum, so the two
  sides belong together. The game can't blur, so it's glass by light only.
- **Gold is the accent** (the crown's gold, a little softer). Pink and your
  class colour are still in Settings → Accent colour. If you had pink (the
  old default) it moves to gold once; pick pink again if you prefer it.
- **New fonts.** Titles and the big numbers use **Michroma**, a wide,
  squared face; everything you read uses **Hanken Grotesk** (both SIL OFL,
  bundled). Inter and the game's Arial Narrow are still in Settings → Font.
  If you had Inter (the old default) it moves to Hanken Grotesk once.
  Russian names use Arial Narrow (Hanken has no Cyrillic). Chakra Petch is
  gone.
- **Spec-sheet numbers.** The Overview's four numbers are large, without a
  box, with a hairline above and below.
- **No boxes.** Sections are a heading in plain words and rows between
  hairlines, instead of panels with borders. Labels are no longer in
  capitals.
- **Buttons in small capitals.** The main button on a page is gold with one
  corner cut off; the others are quiet outlines. A chosen chip has a gold
  edge and gold text; a chosen row has a thin gold mark on its left.
- **Red means "needs fixing"** (it was orange).
- The chosen page in the sidebar has a pink wash, a gold mark and a gold
  icon, and its name in semibold.
- **Figures at the top of the page.** Roster: Characters, With data and To
  update (or Players, Ready for Raider and Need a look in the planner;
  Attuned, Not yet and Unknown for a raid). Professions: Recipes known, Only
  one has, Nobody has. Loot: the bonus a night. The count lines they
  replace are gone.
- **Roster planner without pills.** Main in semibold, Off quiet, a dash for
  no, Ready in gold. Group lines read like sentences: "2 main tanks", "All
  at 60 and attuned.", "Brannoc is away this week." in red.
- **Raids:** the raid's name in the wide face, and the line-up as figures
  (In or Coming out of the raid's size, Tanks, Healers, DPS, Bench or
  Tentative), then one quiet line with the rest.
- **Loot night:** the winner's total in gold; the type column is plain
  text; "Raid check" in sentence case.

## v0.17.0 (3 Dec 2026): roll-outs the officers' way

From the officers' "How I use Gargul" notes (25 Nov) and the owner's
answers (3 Dec). Then the rest of that plan (owner: "Can you build it all
please."): the raiders' roll window and handing the loot out.

**Everyone in the raid:**

- **Roll window.** When the loot officer presses Start, a small bar opens
  near the top of your screen: the item, whether you reserved it and your
  points, **MS** (`/roll`), **OS** (`/roll 99`) and **Pass**, with a
  countdown. It closes by itself when the time is up or the officer stops.
  Players without Short Royalty just /roll as before. Turn it off in
  Settings → "Roll window in raids". This is the one message the addon
  sends inside instances (tiny, only from the officer, never in combat or
  boss fights); only an officer or raid leader in your group can open it.

**Loot page, officers:**

- **Main spec and off spec rolls.** `/roll` is MS, `/roll 99` is OS. The
  order is MS with a reserve, MS, OS with a reserve, OS. Points are added
  to **MS rolls only**. Winning on an OS roll still sets that item's points
  to 0.
- **Rolling twice:** only the first roll counts; a second shows as
  "Name [2]" (greyed). Rolls of other ranges show as "Not 100 / 99".
- **Start / Stop with a roll timer** (10 seconds; Rules → Rolling). Start
  sends a raid warning "Roll for Deathbringer: /roll for MS or /roll 99 for
  OS. 10 seconds." (raid chat if you aren't lead or assist) and who
  reserved it. Rolls after the time is up don't count ("Too late").
- **Post results** in raid chat, best first, the way the guild asked:
  "Bob rolls 90 + 40 = 130 (MS, SR)": the roll, the bonus points, the
  total. Up to 10 rolls, then "and N more"; long lists go out as a few
  messages. Stop posts them too. **Award** says "Deathbringer goes to Bob:
  90 + 40 = 130 (MS, SR)."
- **Chat lines go out on the button press.** If the game refuses (or you
  switch it off in Rules → Rolling), each line is typed into the chat box
  for you to press Enter; "Next chat line" types the next one. Never during
  a boss fight.
- **Alt-click an item** in your bags, the loot window or a chat link to roll
  it out on tonight's Loot night.
- **History → Loot:** what was given, with the winning roll; hover a win for
  the best 10 rolls. Search by player or item, and **Copy loot** gives it as
  plain text (date, raid, item, winner, roll). Older versions keep the win
  without the rolls.
- `/sr debug`: a "Roll-outs" line (chat lines sent, refused or blocked, and
  whether Alt-click is hooked).
- **Hand out** (Loot night): every Award goes on a "still to hand out" list.
  - **With master loot** (if Forever allows it and you're the master
    looter): Award gives the item straight from the open loot window.
  - **Without it:** **Trade** opens a trade with the winner and puts their
    items in; you press Trade (the game doesn't let an addon accept a
    trade). Any trade someone on the list opens with you fills in the same
    way. If they're too far away, they get a whisper: "I tried to trade
    you … but you're not in trade range."
  - **Disenchanter**, picked once a night (Enchanters first, with their
    skill). The **Disenchant** button sends the item there; nobody's
    points change.
  - **Loot rules** (master loot only): green and lower / blue and better go
    to round robin, you, the disenchanter, or are rolled out; **item rules**
    (to you, round robin, the disenchanter or a player) beat them. An item
    someone reserved tonight is never handed out by a rule.
  - **Mark as given** for anything handed over another way.
- `/sr debug`: "Roll window" and "Hand out" lines (messages sent and
  received, whether you're the master looter, which game calls answered).

## v0.16.8 (25 Nov 2026): dungeon groups (UBRS), Raider check

- **Anyone can make a dungeon group for Upper Blackrock Spire** (10 players,
  from Forever's own game data) on the Raids calendar: click a day, pick the
  time, **Create group**. It works like a raid: sign-ups, In / Bench, two
  groups of five, Auto-fill, Invite & arrange and assignments. Its maker
  runs it like an officer runs a raid; officers can change or cancel any
  group. Raids stay officers-only.
- Each member can have **3 dungeon groups** coming up at once.
- Dungeon groups **don't count** for attendance or the Raider check, and have
  **no soft reserves** (no Reserve loot button, not on the Loot page or the
  loot night).
- Officers get a **UBRS** chip in the day box (beside Repeat) and next to a
  raid's title. A night is raids or a dungeon group, never both.
- Members need this version to see dungeon groups; older versions leave
  them out.

## v0.16.7 (not released on its own, ships in v0.16.8): Raider check

For the guild's rule "promoted to Raider with at least 80% attendance over a
two-month period" (owner: "attended 13 out of the last 16 raids"):

- **Roster → Officers shows who's ready for Raider.** A player attended a
  raid when they signed up and were online at its start (on time or late,
  as on the Attendance page), or were on the Bench, on any of their
  characters. Ready = at least **80% of all raids in the last 60 days**
  (raids they didn't sign up for count as missed), at least 8 raids, and
  two months of attendance records (so the first can be ready around early
  February).
- Their **Status** cell reads **Ready**; the line above the table says how
  many are ready; officers get one chat line a few minutes after login; the
  Character page's Officers section shows "Raider check: 13 of 16 raids
  (81%)".
- **Make Raider (status and guild rank)** at the top of the Status menu:
  sets Raider in the planner and asks the game to promote their guild rank,
  one rank per press, up to the rank called "Raider". It only works if your
  own guild rank may promote people. Nothing changes without an officer
  pressing it.

## v0.16.6 (23 Nov 2026): Loot Master and Addon Jesus count as officers

- Ranks named **Loot Master** and **Addon Jesus** now get the officer tools
  (`/sr officer`), like Officer and Raid Leader ranks: an officer with the
  Loot Master rank couldn't see them. Everyone needs v0.16.6 for raids and changes made by a Loot
  Master to be accepted in their game.

## v0.16.5 (23 Nov 2026): clearer raid page

- A raid's page labels its two kinds of buttons: **YOUR ANSWER** above
  Sign up / Tentative / Can't come (they set your own answer, they don't
  filter the list), and **OFFICERS** beside the Barrow / Hyjal / Onyxia
  buttons. A guild officer had read the answer buttons as tabs.

## v0.16.4 (23 Nov 2026): the GM's away requests, remove from a raid

From the GM's list (relayed by the owner):

- **Away days answer Can't come for you** on every raid on those days, not
  only raids you'd signed up for, and also raids an officer makes later
  (when they reach your game, or at your next login). If you sign up
  afterwards anyway, that sticks.
- **The planner's Away column covers the next three months** (was four
  weeks), and hovering it lists every date range with who marked it.
- **Fix: "away" stayed after clearing your away days** (owner's
  screenshot). Clearing sent "no away days" without a time, so the older
  copy on your alts still won. It now goes out with its time and wins.
- **Remove a character from a raid** (owner: "I signed on Mana Tea but this
  is just an alt and now needs to be removed"): right-click a name in the
  raid's list → **Remove from this raid**. Officers can remove anyone;
  everyone can remove their own characters. Their In/Bench choice is
  cleared too, and they can sign up again later. Players still on v0.16.3
  or older keep showing the old answer until they update.

## v0.16.3 (22 Nov 2026): raid fixes from a full check

A walk through the whole raid section (owner: "run some tests on the raid
section as a whole to spot bugs or errors"):

- **No reserve reminders for raids still to be decided.** Signing up for a
  "TBD" night brought up "reserve your loot" although it has no loot list
  yet. The Loot page's raid menu also leaves those nights out until an
  officer picks the instances.
- **Raid sharing with many raids:** each player's "the raids I hold" check
  listed only 60 raids, so with weekly series (and cancelled raids) others
  re-sent the rest at every login. It now lists up to 150.
- The "made by …" line on a raid no longer runs under the officers'
  Barrow / Hyjal / Onyxia buttons when the name is long.

## v0.16.2 (22 Nov 2026): away players in the line-up, calendar "away" count, day box button

- **Away players show on the raid** (owner: "it shouldn't only show away
  if they're signed, as they realistically wouldn't be signing"): a raid's
  line-up now also lists everyone marked away that day who hasn't answered,
  with the status **Away** in red. Away and Can't come stay separate
  labels but are counted together: "3 can't come (1 away)".
  Officers also see days an officer marked in the roster planner; other
  players only see days people marked themselves.

- **"3 away" on the Calendar counted characters, not players** (owner's
  screenshot): each of a player's alts carries their away days, so one
  player with two alts showed as 3. It now counts each player once (linked
  characters together), and only two-way alt links share away days.

- The Calendar day box's **Not away … after all** button is now as wide as
  the box, so its text no longer runs outside the button and the box
  (owner's screenshot). The **I'm away** button fills the space beside the
  Until menu.

## v0.16.1 (22 Nov 2026): roster planner columns

- **Roster planner readable at every window width** (owner: "Why is
  ony/ench/seen etc so cramped together and unreadable?"): Ony, Ench and
  Seen are wider and centred (Seen no longer shows "n..." for "none").
  On Wide and Extra wide, the extra room now goes to every column; Note
  gets the least (click a note to read it all).

## v0.16.0 (22 Nov 2026): weekly raids, away date ranges, Reserve loot button

- **Weekly raids:** the Calendar's day box has a **Repeat** menu: *Just this
  day*, or *Weekly, 2–12 raids*. Create raid then makes them all at once,
  same day of the week and same time (summer/winter time is handled). Each
  raid can still be changed or cancelled on its own, and the raid's **···**
  menu has **Cancel this and the N later in the series**.
- Room for **60 raids** at a time (was 30); cancelled raids don't count.
  Players still on v0.15.1 or older keep 30 and miss the rest until older
  raids drop off.
- **Away for a range of days** (owner: "enter a date range when you will be
  gone, e.g. 10-14 Dec"): click the first day on the Calendar, pick the
  last under **Until …**, press **I'm away**. Clicking one of those days
  again offers **Not away 10-14 Dec after all**, which clears them all.
  The **Away every** weekday chips are gone; weekdays you'd ticked are
  cleared once.
- **Reserve loot** button on the Raids page: once you've signed up (or are
  tentative) and the raid's instances are picked, it shows your reserves
  ("1/2") and opens the Loot page on that raid.

## v0.15.1 (22 Nov 2026): raids any time ahead

- **Raids can be made any time ahead** (owner: "there shouldn't really be
  a limit"): the 60-day limit is gone (only dates more than a year ahead
  are turned away, as clearly wrong). Players still on v0.15.0 or older
  get a far-off raid once it's within 60 days.
- The Calendar's day box no longer offers **Create raid** on a day it then
  refuses, and its "Made" / "Not made" line is shown in full under the
  button instead of being cut off.

## v0.15.0 (22 Nov 2026): a wider window

- **Window width** in Settings → Display: **Normal** (960, as before),
  **Wide** (1200) or **Extra wide** (1440), after a reload (a *Reload now*
  button appears). Every page uses the extra room: names, notes, raid
  titles, items and recipes get it first, so less is cut off with "…".
  The window size slider (70–130%) still makes everything bigger; if the
  window wouldn't fit the screen, it's shrunk to fit. Tip: Wide or Extra
  wide at 100–110% shows the most.
- Roster planner: the Name column is wider and Level / iLvl narrower, even
  at Normal width.
- **Roster planner: the green "+" gains are gone** (owner: "we don't need
  it"). Level and item level no longer show "+1" / "+2", the "All" line no
  longer says how many reached 60 this week, and each officer's saved
  history of levels and item levels is deleted. The faint "+3" next to a
  name (alts) stays.

## v0.14.1 (22 Nov 2026): item names on the Loot page

- **The Loot page shows items by name** (the guild saw "item 16900",
  "item 17064"… for most of Onyxia's loot). Forever's game data doesn't hold
  raid loot until the raid opens, so the game couldn't name those items. The
  loot list now carries each item's **name, quality, icon and slot**, read
  from the item's warcraft.wiki.gg page by `tools/loot.js`; once the game
  knows an item, its own name, colour and icon are used instead.
- Items have their **icon** and quality colour everywhere on the Loot page
  (Reserves, Points, History, Loot night, menus, raid chat posts), and the
  Reserves lists are in **name order**.
- **Hover an item** for the game's tooltip, or, while the game doesn't know
  it yet, its slot ("Head, Leather") and a note that Forever may still
  change it.
- The loot-list job now runs **every day** (it was weekly), so a raid's
  loot page on the wiki is picked up the day it appears. Wowhead isn't
  used: its terms don't allow reading it with a script.

## v0.14.0 (21 Nov 2026): raids from the calendar, attendance at the start time

From the officers' second round of feedback.

- **Roster planner:** the second role tier is now called **Off** (Main /
  Off / No), and there's a third status, **Social**, for people who are
  neither Raider nor Backup (they count as sorted, unlike *Not set*).
- **Raids are made on the Calendar:** click a day for the day box. Officers
  pick the start time and the night's instances, then **Create raid**, up
  to **60 days ahead**. The **New raid** tab is gone.
- **Several instances a night, or "to be decided":** pick one or more of
  Barrow, Hyjal and Onyxia, or none (*to be decided*), and change it later
  with the chips next to the raid's title. Such a night shows e.g.
  "Hyjal + Onyxia (40)" everywhere, has **groups per instance** on the
  Groups page, and **one reserve list** with all its instances' loot (the
  larger reserve limit). Discord texts and the bot code name every
  instance. Older versions see a several-instance night as its first
  instance, and don't see a night still to be decided.
- **Away days for everyone:** the day box has **I'm away this day** for every
  member (right-click still works), and the Calendar's page line says so.
- **Attendance = signed up and online at the start time** (no raid group
  needed): online at the start = **On time**, within 15 minutes = **Late**,
  signed up but not online = **No-show**. Every officer's or raid leader's
  game that's online at the start checks (no `/sr officer` needed); their
  records merge. Bench = people the officers had on the Bench who were
  online. *End raid* and *Resume* are gone. Raids recorded the old way still
  show.
- **Changed sign-ups:** sign-ups now remember when someone changed from
  Signed up to Tentative or Can't come. Attendance shows it per raid ("5h
  before") and in the totals (**Changed**, and **<24h** for changes in the
  last day), next to **No-show**.
- Everyone needs v0.14.0 for the new sign-up change times, instances and
  attendance records; older versions ignore what they don't understand.

## v0.13.0 (21 Nov 2026): the raid roster planner

From the officers' feedback: one overview of the static raid roster.

- **Roster → Officers** is now the **raid roster planner** (officers and
  raid leaders with `/sr officer`): one row per player (alts folded into
  their main) with **Status** (Raider or Backup, separate from guild ranks),
  **Tank / Healer / DPS** as **Main** or **Backup**, spec, level and item
  level (with the last 7 days' gain), Onyxia attunement, missing enchants,
  how old their data is, and notes.
- Chips with counts: **All**, **Tanks 2+3** (mains + backups), Healers, DPS,
  **Not sorted**, plus Raider, Backup and **Needs a look**. A role shows its
  mains, backups, then unsorted players whose spec fits, with who's away this
  reset week. "All" sums up the guild: at 60, 55-59, attuned, enchants.
- Click a status or role cell for a menu; click a **note** to read every
  officer's note and write your own (each with its author and date); click a
  **name** for the Character page. Columns sort. Optional **Sign-ups** column
  for a raid.
- **Away** column in words ("9-15 Dec", "Every Tue"), red when it clashes
  with a raid. Click it for a **mini calendar** (like Raids → Calendar):
  raid days are marked, the player's own away days are outlined, and you
  click days to mark them away. Group headers say "Away this week: …".
- Character page (officers): an **Officers** section (status, roles, away
  days, attendance, notes) and **Alt of** at the top right.
- **Taller window** in the Roster's ··· menu.
- Raids → Groups **Auto-fill** puts Raiders and officer-set mains first.
- Officer roles from v0.10.1 count as mains; the old single officer note
  shows as its writer's note. Everyone sharing it needs v0.13.0.

## v0.12.0 (20 Nov 2026): our own Discord bot

- **Short Royalty's own Discord bot** (code in `discord-bot/`, runs free on
  Cloudflare, no PC program). Setup once: `docs/DISCORD-BOT.md`.
  - Officers: the raid's ··· menu → **Post with the Discord bot** → copy →
    in Discord `/raid-post` → paste. The bot posts the raid (time in each
    reader's time zone, who's coming by role, In / Bench). Doing it again
    updates the same post.
  - Everyone: `/link` your character once, then sign up with the post's
    buttons: Tank, Healer, DPS, Tentative, Can't come.
  - **Copy for the addon** on the post gives the Discord sign-ups; paste them
    into the raid's *Import sign-ups from Discord* in game.
  - Addons can't use the internet, so the game and the bot never talk
    directly: those two pastes are the bridge.

## v0.11.0 (20 Nov 2026): groups, invites, absences and boss jobs

Ideas from OXM (a raid website), built our own way inside the addon.

- **Raids → Groups**: the raid as groups of five (Onyxia 8, Hyjal 4,
  Barrow 2), with **Available** (signed up, not placed) and **Bench** on
  the right. Officers drag a name into a group, onto the Bench or back to
  Available, or click a name and then click where it goes. A full group
  swaps the two players. Right-click marks someone **late**, **leaving
  early** or **absent**. Putting someone in a group puts them **In**.
  **Everyone sees the groups**, and "You're in group 3" shows on the
  Raids page.
- **Auto-fill** (officers): fills the empty spots from the sign-ups:
  signed up before tentative, then attendance (last 60 days) and item
  level; enough tanks and healers for the raid size; healers spread over
  the groups, melee together, casters together. Nobody marked away. What
  you've already placed stays; the rest go on the Bench. Move anyone after.
- **Invite & arrange** (officers, leading the group): one button, pressed
  a few times: invites everyone In who's online, makes it a raid (the game
  needs a button press for that), invites the rest, then moves everyone
  into their planned group. Never in combat.
- **Away days** (everyone): on the Calendar, right-click a day to mark
  yourself away, or tick **Away every** Mon … Sun. It covers all your
  characters, answers *Can't come* to raids you'd signed up for that day,
  and officers see "away" on the day, in the line-up and in the groups.
- **Raids → Assignments**: officers add a boss (type its name, or
  "Trash"), then jobs from a list (Main tank, Off tank, Tank healer, Raid
  healer, Interrupt, Dispel, Decurse, Kite, Cooldowns, Soak, Marks, Pull)
  with up to five players each. **Copy last raid** brings the last raid's
  jobs over. Everyone sees them, and your own jobs show on the Raids page
  ("Interrupt on Onyxia").
- Everyone needs v0.11.0 to see groups, jobs and away days; older versions
  simply don't show them.

## v0.10.2 (20 Nov 2026): raid calendar

- **Raids → Calendar**: a month view like the game's calendar, weeks from
  Monday, with each guild raid on its day ("20:00 Onyxia"). Green = you
  signed up or you're in, pink = you're on the bench, grey = can't come.
  Click a raid to open it and sign up. **<** and **>** change month,
  **Today** comes back.
- Officers (with `/sr officer`): click a day in the next two weeks to make a
  raid on it (New raid opens with that day picked).

## v0.10.1 (20 Nov 2026): Officers view on the Roster

- **Roster → Officers** (officers and raid leaders with `/sr officer`): every
  member of every rank, alts under their main, with **roles**, **attendance**
  (last 30 days) and an **officer note**. Click a name to edit:
  - tick any of **Tank, Healer, DPS** (several allowed);
  - link them as an **alt of** another character (for alts that never
    logged in with the addon; the addon still links the others itself);
  - write a **note** (up to 300 characters, plain text) and press *Save note*.
  Right-click opens their character.
- It's shared **only between officers and raid leaders**, by whisper:
  changes reach the others online within a minute, and the rest when they
  log in. Members never receive it. Everyone sending or receiving it needs
  v0.10.1.
- `/sr debug` → Raids has an "Officer roster" line.

## v0.10.0 (20 Nov 2026): In or Bench, and Discord by copy and paste

- **In or Bench:** officers and raid leaders pick the raid from the
  sign-ups (Raids page, with `/sr officer` on): click a name to put them
  **In**, click again for **Bench**, again to undecide. Right-click opens
  their character. **Everyone sees it**: a *Raid* column in the line-up,
  "You're in" or "You're on the bench" under the sign-up buttons and on the
  Overview's next raid, and the counts switch to the people In
  ("In 18 / 40: Tanks 2 · Healers 5 · DPS 11 · Bench 3").
- **Copy for Discord** (the raid's ··· menu): a ready announcement to paste
  into Discord: the raid, its time (Discord shows it in each reader's own
  time zone), who's signed up by role, and In and Bench once picked.
- **Import sign-ups from Discord** (officers, same menu): paste the sign-up
  list from Discord and the addon signs those players up, with their role
  and tentative or can't come. Names must match characters in the guild;
  lines it can't match are listed. A sign-up a player made in game is never
  overwritten. The player sees "(added by an officer)".
- Addons can't reach the internet, so this is copy and paste: no extra
  program, no bot.
- Everyone needs v0.10.0 to see In and Bench (older versions ignore them).

## v0.9.4 (19 Nov 2026): transmute cooldown times

- Professions → Cooldowns (and the Character page) could show long
  cooldowns such as transmutes as about **49 days** too long ("49d 19h").
  The game's timer wraps around every 49 days 17 hours, and a cooldown that
  started before the last wrap (for example before the computer restarted)
  came back on the wrong side of it. The addon now takes the wrap off, both
  when it reads your cooldowns and when it shows times shared by guildmates
  who haven't updated yet.

## v0.9.3 (19 Nov 2026): clearer send errors

- A guildmate's game kept failing to send some messages with the game's
  unhelpful "GeneralError", and the addon asked them for a debug report.
  `/sr debug` now lists failed sends by kind (channel, which message, the
  game's reason) and the last few with who they were for, so the next
  report shows what's going wrong.
- "GeneralError" alone no longer makes the addon ask for a debug report.
  Other failures still do.

## v0.9.2 (18 Nov 2026): quieter Milestones

- **Milestones** (Overview) no longer has the **Grats** button that typed a
  congratulation into guild chat.
- The time next to each milestone ("2h", "3d") no longer gets cut off
  with "…".

## v0.9.1 (18 Nov 2026): reserve reminders, Short Words Alt-F4 fix, officer tools for the addon's creator

- **Reserve reminders** (the guild asked), each a small box at the top of
  the screen with a **Reserve** button that opens the Loot page, plus one
  line in chat:
  - **At login** (calm): you're signed up or tentative for a raid in the
    next 7 days and haven't made all your reserves ("Onyxia's Lair, Fri
    20:00 · Signed up, nothing reserved yet").
  - **On raid day** (orange): from 00:01 on the day of the raid if you're
    signed up, and whenever you're in tonight's raid group ("Raid today:
    Onyxia's Lair, 20:00 · Nothing reserved yet"). At login, on joining
    the raid group, then every 30 minutes. No sound.
  Both stop once you've reserved or an officer locks reserves, and never
  show in combat. Reserve before entering the raid: sharing pauses inside
  instances, so a reserve made inside reaches the officers only after you
  leave.
- **Remind in raid chat** (officers, Loot night): types "Reserves close
  soon. Not reserved yet: …" with the names of raiders without a reserve
  into raid chat, for you to send.

- The addon's creator counts as an officer or raid leader (the guild
  agreed): making raids, attendance, and Reserve+ (locking reserves, loot
  nights, changing points, rules), after typing `/sr officer`. It's their
  main character only, written into the addon so every player's game
  accepts their changes; it stops if they leave the guild. Everyone needs
  this version for the creator's changes to reach them.
- `/sr debug` says "(addon creator)" next to "can make raids".

- **Short Words: no more extra tries by quitting.** The game only saves
  addon data when you log out or `/reload`, so quitting with Alt-F4 after
  five guesses gave a fresh daily word. Now guildmates with the addon
  remember the colours of your guesses today (never the letters). When you
  log back in, the daily word waits a few seconds ("Checking today's
  guesses with the guild…"), then any guesses you lost come back as
  coloured rows without letters, with only the tries you had left. It
  needs someone with the addon online when you guess and when you come
  back; nothing is sent while sharing is paused (combat, instances) or when
  *Share my Short Words results* is off.

## v0.9.0 (16 Nov 2026): Reserve+, soft reserves with bonus points

The guild's TBC loot system, inside Short Royalty: a new **Loot** page in
the sidebar (`/sr loot`). Nothing here has been tried in a raid yet.

- **Reserve** items for a raid night (the raids officers make on the Raids
  page). Every reserved item you didn't get gains the **bonus** after the
  night (+10 to start, no cap), if you were in the raid, or on the bench
  and online when an officer locked reserves. Whether its boss died
  doesn't matter. Winning an item sets it to 0. Points belong to one
  character and one item; only tonight's reserves count.
- Officers set **how many reserves** each raid allows (1 until set). Two
  reserves on the same item give double points, still one roll.
- **Rolls:** reservers always beat everyone else; among them the highest
  roll + points wins; equal totals: more points wins, then a re-roll (as
  in Kerath Raidcheck, the guild's TBC addon).
- **Points** (yours with the reason for every change, and everyone's) and
  a **History** of every change, kept by everyone.
- **Item tooltips** on a raid night show who reserved the item, with their
  points (as Gargul does).
- **Officers** (`/sr officer`): **Loot night** (lock reserves with a bench
  check, drops from loot windows or pasted links, post to raid chat, rolls
  read from chat and ranked, award, raid check, end-of-night bonus saved
  once, leave anyone out), changing points by hand with a reason (a
  penalty can go below 0), moving points to another character or item,
  undo from the History, and **Rules** (reserves per raid, bonus, loot
  lists).
- **Loot lists fill themselves in:** from the game's Encounter Journal if
  Forever turns it on (`/sr debug` says), from warcraft.wiki.gg through
  `tools/loot.js` (item IDs checked against Forever's item data; a weekly
  GitHub job reruns it), and from drops the officer's addon sees. Onyxia's
  list is the original game's for now; Barrow Deeps and Hyjal Summit have
  no loot page yet. Officers can still add an item by hand.
- Only officers and raid leaders can change points: every game checks the
  sender's rank on its own guild roster. `/sr debug` has a Reserve+ block
  (including which loot methods the raid allows).

## v0.8.2 (16 Nov 2026): no more "No player named … is currently playing"

- **Fixed:** the chat sometimes showed *No player named "X" is currently
  playing.* (for example "Andreas Sham"). It came from Short Royalty: it
  privately sends guild data to a guildmate (their profiles, attendance for
  officers), and when that guildmate had just logged off, the game printed
  that line for every piece it couldn't deliver. Now:
  - when the game says someone is offline (or "X has gone offline."), the
    addon drops everything still waiting for them and doesn't message them
    again for 2 minutes, or until they're back online with the addon;
  - the line is hidden when Short Royalty caused it (it messaged that player
    in the last 30 seconds). Whispers you type yourself still show it.
- `/sr debug` shows how many messages were skipped and hidden.

## v0.8.1 (15 Nov 2026): Attendance for every officer, no spreadsheet

- **Every officer and raid leader sees every recorded raid** on the
  Attendance tab, whoever recorded it. When a recording ends, or someone
  ticks or unticks **Bench**, it's sent privately (by whisper) to the
  officers and raid leaders online with the addon; officers who were
  offline get it when they log in. Members never receive attendance.
- **Copy as spreadsheet is gone** (the officers want everything in the
  addon): *By raid* and *Totals* are the place to look.
- The Attendance tab says who recorded the raid you're looking at.
- If two officers recorded the same raid, the fuller recording is kept;
  Bench choices from any officer are kept, the newest one winning.
- `/sr debug` → Raids shows attendance sharing numbers.

## v0.8.0 (15 Nov 2026): Raids, sign-ups and attendance

- **Raids**, a new page in the sidebar (Guild → Raids, or `/sr raids`).
  Officers and raid leaders make guild raids **in the addon**; Blizzard's
  calendar isn't used. Everyone with Short Royalty sees them within a minute,
  and people who were offline get them when they log in.
- **Sign up** with one click: *Sign up*, *Tentative* or *Can't come*, plus
  your role (Tank, Healer or DPS; remembered, and guessed from your talents
  until you pick). Change your answer any time.
- **Who's coming:** everyone who answered, with role, spec, item level and
  attunement, role counts ("Tanks 3 · Healers 6 · DPS 13 · 22 / 40"), and
  a readiness line: missing tanks or healers, tentatives, more sign-ups than
  the raid holds, not attuned, amulet not in bags, item-level range, missing
  enchants, old data, and anyone signed up on two characters. Copy the
  line-up as text from the ··· menu.
- **The Overview's Raids card** starts with the next guild raid, how many
  signed up and your own answer; click it to sign up.
- **Officer tools** (officers, raid leaders and the Guild Master): type
  `/sr officer` to switch them on for that character. They add:
  - **New raid**: pick the raid, the day (next two weeks) and the start
    time (your own time; everyone sees it in theirs), then *Create raid*.
    Cancel a raid from its ··· menu.
  - **Attendance**, recorded automatically while you're in the raid group,
    from 30 minutes before the start: every 2 minutes (and after each boss,
    never in combat) it notes who's in the group and who in the guild is
    online. Each person gets **On time, whole raid**, **Late / not the whole
    raid** (late or left early) or **Didn't attend**, plus a separate
    **Bench** tick for people who signed up and were online but not in the
    raid (ticked automatically; click a name to change it). It stops 15
    minutes after you leave the group, 6 hours after the start, or when you
    press *End raid*.
  - **Totals** per person over 30, 60 or 90 days (or all), and **Copy as
    spreadsheet**: one line per person per raid that pastes straight into
    Google Sheets or Excel (Date, Raid, Name, Signed up, On time, Late,
    Didn't attend, Bench, Minutes in raid; ticks are 1 so columns add up).
    The ··· menu switches to commas or copies every raid.
  - Attendance stays on your computer; nothing about it is sent to anyone.
- Every player's game checks that a raid was made by an officer or raid
  leader (by the rank names in the guild roster), so nobody else can make
  or cancel one. `/sr debug` has a new **Raids** block: your rank, which
  ranks can make raids, raid sync numbers and what the game says about the
  raid group.
- Works with guildmates on v0.3.3 and later; older versions just don't see
  the raids.
- **Short Words on flights** (the guild asked): the box now only offers
  **today's word**, and stops appearing once you've played it. It no longer
  offers free for all.

## v0.7.2 (14 Nov 2026): Short Words on flights

- When you take a **flight path**, a small box near the top of the screen
  offers a game: "Flying? Play Short Words". It says *Today's word is
  waiting* if you haven't played the daily word yet, otherwise it offers
  free for all.
- **Play** opens the window on Short Words. You still click the board to
  start typing, so your keyboard is never taken without asking.
- When you land, the box goes away, and the window closes if the box opened
  it (your game is saved as you go). A window you had open already stays.
  **✕** or Esc hides the box for that flight.
- Turn it off in Settings → Display → *Short Words on flights*.

## v0.7.1 (14 Nov 2026): Guild streak, red letters, colour-blind colours

- **Short Words → Daily** now shows the **guild streak**: how many days in a
  row at least 3 guildmates have played the daily word (won or not). Today
  counts once 3 have played; until then it says how many have, and the
  streak doesn't break while the day is still going.
- **Share in guild chat** adds the guild streak ("· guild streak 5").
- Letters that aren't in the word are now **red** instead of dark grey, on
  the board, the keyboard and in the colour patterns (the guild asked).
- **Colour-blind colours:** a toggle under the keyboard switches to orange
  (right place), blue (in the word) and grey (not in it). Only on your
  screen, remembered for your account.
- Each player now shares which daily words they played (the last 60, day
  numbers only), so everyone sees the same streak. Turning off *Share my
  Short Words results* stops that too. Guildmates still on v0.7.0 pass it
  along without showing it.

## v0.7.0 (13 Nov 2026): Short Words

- **Short Words**, a new page in the sidebar (Games → Short Words, or
  `/sr words`): guess the five-letter word in six tries. Green means the
  right letter in the right place, yellow means it's in the word somewhere
  else, grey means it isn't in the word.
- **Daily:** the same word for the whole guild, a new one every day at
  midnight UTC. One go per account (your alts see the same game).
  **Share in guild chat** types your result, without letters, into the chat
  box.
- **Free for all:** as many words as you like, one after another.
- **Leaderboards** for each mode, **Today** and **All time**: guesses and
  finishing time today; wins, win %, average guesses and streaks all time.
  Point at someone for their colours (never their letters).
- Your results travel with the rest of your data. Settings → Sharing →
  *Share my Short Words results* turns that off. Guildmates on older
  versions pass the results along without showing them.
- Words: common English words from SCOWL for the answers, and any word in
  the public-domain ENABLE list as a guess.

## v0.6.0 (12 Nov 2026): A calmer Short Royalty

A redesign of every screen, inspired by the clean look of FojjiCore,
EllesmereUI and Polestar (none of their code or art is used). Everything
that worked before still works; your saved data and how guildmates share
data are unchanged.

- **A sidebar.** The tabs are now a list on the left: **Guild** (Overview,
  Roster, Character), **Crafting** (Find a crafter, Professions) and
  Settings. Each page has its title and one sentence saying what it's for.
  The window is a little bigger (960 × 600); it still shrinks to fit small
  screens.
- **One accent colour**, pink like the crest, for where you are, what you
  picked and the one main button. Pick **gold** or **your class colour** in
  Settings; it changes at once. Orange is only for alerts now.
- **Inter** (a free, clear font) for names and numbers. Prefer the game's
  Arial Narrow? Switch back in Settings → Font (after a reload).
- **Sync status** moved to the bottom of the sidebar: a green dot when
  synced, your guild and who's online, and "Update: … is out" when a
  guildmate runs a newer Short Royalty.
- **Overview:** four numbers across the top (members, online, have Short
  Royalty, days until raids), **Needs a look** (only what's missing; each
  row opens the Roster with those people first), **Raids** with a bar, and
  **Milestones** with a quiet Grats link. Names are in tooltips. The
  professions and recipe numbers moved to the Professions page.
- **Roster:** six columns (Name, Lvl, Spec, Professions, iLvl, Seen). Rank,
  talent points, addon version and data age are in the name's tooltip, and
  an orange **!** marks anyone out of date. *Group alts* and *Copy* are in
  the new **···** menu.
- **Professions:** page tabs **Guild**, **Recipes** (was "All recipes") and
  **Cooldowns**; the recipe numbers ("412 recipes known · 37 by only one
  character") on the right; the "your skill went up" reminder is a slim bar
  with an **Open** button; specialisations moved into the tooltips.
- **Recipe tooltips are short:** the name, who can make it (named when it's
  only one person), and what it needs. Hold **Shift** for the full item,
  skill-up colours, where to learn it and the click hints.
- **Settings:** rows of switches, each with one line saying what it does,
  in Sharing, Display and Professions and tooltips. Window size is a
  slider. Tools, debug logging and the status read-out are under
  **Advanced**.
- **Character:** thinner gear-slot edges; *Ask for latest* is a quiet link.
  **Whisper** buttons in lists are quiet links too.

## v0.5.7 (12 Nov 2026): fixes

- **Cooldowns** listed recipes that never have a cooldown (Linen Boots,
  Woolen Cape…). Opening your profession window just after crafting made the
  game report its short global cooldown on every recipe, and Short Royalty
  remembered them all. Now only the recipes that really have a cooldown in
  WoW Forever's own data count (Mooncloth, the alchemy transmutes and a few
  more: 15 in all). Wrong entries from older versions are hidden and
  cleaned up.

## v0.5.6 (12 Nov 2026): Back to the basics of professions

The levelling tools weren't working as intended, so they're **removed for
now** and will come back reworked:

- Gone from the Professions tab: **Levelling**, **Route** and **Shopping
  list** (and the "+ List" button, Shift-click to add, and shopping lines in
  item tooltips).
- Gone: the **panel beside your profession window** and `/sr panel`.
- Kept: skill-up colours and "where to learn" in recipe tooltips, the All
  recipes **Show** filter, and **who wears it** (`/sr who`).
- If you had a Levelling, Route or Shopping list view open, the tab opens on
  Guild instead. Your saved shopping list stays in your saved data, unused.
- `/sr debug` now lists, per profession, any recipe you know that isn't in
  Forever's bundled recipe list, and names the profession of the last scan
  again (the game leaves it blank).

## v0.5.5 (11 Nov 2026): Professions upgrade

Everything from the professions review in one release: where to learn
recipes, a better shopping list, a smarter route, a panel beside your
profession window, and who wears what.

### Where to learn each recipe

- **Recipe tooltips say where to learn a recipe you don't know** (All
  recipes, a profession's list, Levelling, Route, Crafters):
  - **Recipe items** (patterns, plans, formulas, schematics…) from WoW
    Forever's own data, with the skill needed, for example "Learn from
    Pattern: Red Woolen Bag (Tailoring 90)", plus its price if TSM or a
    vendor you've visited knows it;
  - **Trainers:** open a profession trainer once and Short Royalty
    remembers what it teaches, the skill needed and the cost ("Trainer:
    Tailoring 145, 22s");
  - **the game's own "where from" text**, read while your profession window
    is open.
- **Levelling** says how many recipes a trainer you've visited would teach
  you now ("2 to learn at your trainer").
- `/sr debug` shows what the game gives for this, so we can check it.
- Everything stays on your computer. No map pins: where trainers and vendors
  stand isn't in the game's data (the Wowhead button has that).

### Shopping list upgrades

- **Item tooltips** show "Shopping list: need 7, have 3" for anything on
  your shopping list (in your bags, at the auction house, anywhere).
- **Make or buy:** a reagent you can make yourself (bolts, bars) is priced
  at the cheaper of buying it and making it from its own reagents. The
  shopping list and Route use this; prices say "(you make it)".
- **Raw materials** button on the Shopping list: reagents you make yourself
  become "make 4" and what they're made from is added (Bolt of Woolen
  Cloth → Wool Cloth).
- **Copy for TSM:** what you still need to buy as a TSM item list
  (`i:2589,i:2592…`) to import into a TSM group and shop it.

### Route with recipes you haven't learned

- **Route** can now plan with recipes you don't know yet (on by default;
  the **Recipes to learn** button turns it off):
  - recipe items (patterns, plans…) that have a price, from TSM or a vendor
    you've visited, from the skill they need;
  - recipes a trainer you've opened teaches, from the skill and cost it
    showed.
- A step says "learn at trainer" or "learn from recipe", and its tooltip
  what it costs. Learning costs are in the total, counted once.
- A recipe worth learning is judged on all the points it can give you on
  the way to your target, not only the first one.

### Panel beside the profession window, filters

- **A Short Royalty panel beside your profession window** (your own
  professions): the next step of your cheapest route, and for the recipe
  you pick in the window its colour, where to learn it and who in the guild
  makes it. **Route** opens the whole plan, **+ List** adds the recipe to
  your shopping list, **Hide** turns the panel off (`/sr panel` brings it
  back).
- **All recipes → Show:** everything, recipes you can learn now, recipes
  from recipe items, from trainers, or ones that still give you points. The
  learning ones are sorted by the skill they need.

### Who wears it

- **Item tooltips** say which guildmates wear the item ("Guild: worn by
  Fizzwick, Brambletoe (+2)"), from the gear they share. Anyone who hides
  their gear is never listed.
- **`/sr who`** followed by a Shift-clicked item (or part of its name) lists
  who in the guild wears it.
- The Settings tick box is now *Show guild crafters and wearers in item
  tooltips*.

## v0.4.8 (11 Nov 2026): Cheapest levelling route

- **Professions → Route** (new view): the cheapest way from your skill to
  your cap with the recipes you've learned. For each stretch of points it
  says which recipe to craft, how many times, and what it costs.
- At each point it picks the recipe that costs least **per skill point**,
  counting what you'd get for **selling what you make**. Prices come from
  TradeSkillMaster if you have it, and from the vendor prices Short Royalty
  remembers when you visit a vendor.
- Orange recipes always give a point; yellow and green only sometimes, so
  their number of crafts is an average (the original game's chance; not
  confirmed for Forever yet).
- **Add all to shopping list** puts every craft on your shopping list.
- When none of your recipes gives points any more, it tells you to visit
  your trainer (Forever's data doesn't say what trainers teach).

## v0.4.7 (11 Nov 2026): fixes

- **Fixed: the skill-up colour check in `/sr debug` counted false
  differences.** Just after a profession window opens, the game can report
  your skill as 0 for a moment; recipes were compared at skill 0 then. Those
  moments are now skipped and the count starts again.

## v0.4.6 (11 Nov 2026): Profit

- **Professions → Profit** (new view): every recipe you've learned in one
  profession with what its reagents cost, what it sells for and the
  profit, best first.
- **Auction prices from Auctionator or TradeSkillMaster**, whichever you
  have (a menu picks one if you have both). Without either you get vendor
  prices only.
- **Vendor prices are remembered** each time you open a vendor, and each
  reagent is priced the cheaper way (vendor or auction house).
- Auction sales count the 5% auction house cut. Recipes that make several
  items (ammo makes 200) count them all, from Forever's own data.
- **Shopping list:** shows roughly what the rest of your reagents cost, and
  each reagent's price when you point at it.
- `/sr debug` says whether Auctionator and TSM answered.
- Everything stays on your computer; nothing new is sent to guildmates.
- **Fixed: drop-down menus hid the line under the mouse** (for example the
  profession menu in Levelling). The hover bar now sits behind the text.

## v0.4.5 (11 Nov 2026): Shopping list

- **Professions → Shopping list** (new view): pick recipes and how many
  times you'll craft each, and see every reagent they add up to, how many
  you **have in your bags and bank**, and how many are **still to get**.
- **Adding recipes:** Shift-click a recipe in All recipes, Levelling or a
  profession's recipe list, or press **+ List** next to Star on the
  Crafters tab. Change the number with **−** and **+** (hold Shift for 5),
  right-click a recipe to take it off, or **Clear list**.
- Says when **you can make a reagent yourself** (a recipe you've learned
  makes it, like Bolt of Woolen Cloth for Tailoring).
- **Copy** gives the list as plain text, for Discord or a note.
- Saved on your computer only; nothing new is sent to guildmates, so it
  works whatever version they have.
- Reagents come from your game, or from WoW Forever's own data when you
  haven't opened that profession window (never from Classic or Retail).

## v0.4.4 (11 Nov 2026): Levelling helper

- **Professions → Levelling** (new view): pick one of your professions and
  see every recipe you've learned that still gives skill-ups at your skill,
  best first: its colour for you (orange, yellow, green), how many points
  until it turns grey, and where it turns yellow, green and grey.
- **Only WoW Forever's own data.** The skill-up numbers come from Forever's
  game files for the current build (1.60.1.70888), not Classic or Retail.
  Forever changed many of them: Gray Woolen Shirt, for example, turns
  yellow at 90 and grey at 110.
- **Checked against your game.** Each time you open a profession window,
  Short Royalty compares its colours with the window's; `/sr debug` shows
  how many matched and any that didn't.
- Recipe tooltips (Professions, All recipes, Crafters) and the Crafters panel
  show where a recipe turns yellow, green and grey, and its colour for you if
  you've learned it.
- Recipes you haven't learned aren't in the Levelling list: Forever's data
  doesn't say at what skill a trainer or recipe teaches them.
- The "Height is not a stat." tagline is gone from the game: the window's
  title bar now shows just **SHORT ROYALTY**, and the minimap button's
  tooltip and the AddOns list description no longer have it. The AddOns
  list description no longer mentions raid sign-ups either (the Raids tab
  was removed in v0.4.1).
- The addon's icon is now our **crest** instead of the game's bomb icon, in
  the AddOns list and on the minimap button.

## v0.4.3 (11 Nov 2026): character model

- **A 3D model on the Character tab**, between the gear slots. Drag to turn
  it, scroll to zoom; the **Model** button switches back to item level,
  talents and enchants.
- If the character is **your target or in your group**, it's their real
  look. Otherwise it's **their gear on your character**, switched to their
  race where the game allows. Their face, hair and gender can't be shown:
  the game only lets addons build models of players who are actually there.
- Nothing new is sent between players, so it works with guildmates on any
  version that shares gear.

## v0.4.2 (10 Nov 2026): fixes from the first big in-game report

From a `/sr debug` on v0.4.1 with 39 members and 24 sharing data:

- **Fixed a Lua error** ("attempt to index local 'guild'"). The game can say
  "no guild" for a moment (a loading screen, just after login); a message
  arriving right then failed. The addon now waits 15 seconds before
  believing it, and messages that arrive without a guild are set aside
  instead of failing.
- **Fixed: profession recipes could be lost.** If the game's profession list
  came back incomplete for a moment, the missing professions lost their
  recorded recipes and went back to "open your profession window". Their
  recipes are now kept and given back when the profession reappears. (If
  yours were lost, open those windows once more; the orange bar says which.)
- **"Send errors" no longer counts whispers to someone who just logged off.**
  That's normal, and it could wrongly trigger the "Sending to guildmates is
  failing" message. `/sr debug` shows them separately, and real errors now
  name Blizzard's reason.

## v0.4.1 (8 Nov 2026): Raids tab taken out for now

- **The Raids tab is gone again.** It wasn't set up right yet, so Short
  Royalty stays focused on crafting and professions for now. Raids will come
  back later, re-planned. "My roles" went with it (nothing else used it).
- Still here: the Overview's raid countdown and Onyxia attunement card, and
  the Roster's raid attunement filter.
- Everything else from v0.4.0 stays: the simpler "who has the addon" on the
  Overview, the Alt rank left out of it, and scrolling menus.
- Works with guildmates on v0.3.3 and later.

## v0.4.0 (7 Nov 2026): Raids

A new **Raids** tab, after Crafters, built on **Blizzard's guild calendar**.
Read-only for now: signing up still happens in Blizzard's calendar.

- **Upcoming raids** for the next 30 days (calendar events of type Raid),
  with day and time. The raid is worked out from the title (Ony, Onyxia, BD,
  Barrow, Hyjal); if not, pick it from a menu.
- **Who signed up**, read from the calendar: status, name, **role**, spec,
  item level and **attunement** for that raid. Members without the addon
  still show. Role counts ("Tanks 2 · Healers 6 · DPS 18 · 26 / 40") and a
  readiness line: missing tanks or healers, tentatives, not attuned, no
  amulet in bags, item-level range, missing enchants, old data, and anyone
  signed up on two characters.
- **My roles:** pick your main and second raid role at the top of the tab
  (per character). Guildmates see it; until then, roles are a greyed guess
  from class and talents.
- **New raid** opens Blizzard's calendar; **Copy** gives the line-up as text.
- Sign-ups are only read while Blizzard's calendar window is closed, never in
  combat or chat lockdown. `/sr debug` has a new Raids line.
- Works with guildmates on v0.3.3 and later (the new `roles` profile field
  is simply ignored by older versions).
- **Simpler "who has the addon" on the Overview:** two numbers, **Have
  Short Royalty** and **Not seen with the addon yet** (they add up to your
  member count), and the list of names. It counts characters: an alt shows
  as "not seen" until its player logs in on it once with the addon. The
  button is **Not seen yet**.
- **The Alt rank is left out of the Overview.** Characters in a rank named
  "Alt" or "Alts" no longer count in members, online, who has the addon,
  data health or raid numbers (pointing at Members says how many were left
  out). They still count in Professions and Recipes, since alts are often
  the crafters, and they're still in the Roster (listed after the real gaps
  in "Not seen yet").
- **Removed the alt guessing from v0.3.6** to keep things simple: the
  Battle.net matching, guild-note matching, **This is my alt** and the
  separate "Alts of players who have it" line are gone, and so is **Make
  this my main** (your highest-level character is shown as the main). Alts
  still link themselves once they've logged in with the addon, so Roster
  grouping and Crafters' "on <alt>" whispers work as before. Professions and
  recipes were never affected: every character shares its own.
- Fixed: in v0.3.6, pointing at an alt the addon had guessed could show a
  Lua error in the Roster tooltip.
- Long dropdown menus scroll with the mouse wheel.

## v0.3.6 (7 Nov 2026): fewer people wrongly listed as "doesn't have it"

People who do have Short Royalty were showing under **Don't have it yet** on
the Overview. Three causes, three fixes:

- **Guildmates on an old version** (v0.3.2 or earlier) send messages newer
  versions can't read, and those were thrown away before the addon noted who
  sent them. Now they count as having it: the Roster's Version column says
  **old** (orange), and Data health counts them under "Running an old Short
  Royalty", so you know to tell them to update.
- **Alts** that haven't logged in with the addon yet are now listed
  separately, as **Alts of players who have it** (point at it for "Bobby, alt
  of Bob"). The game doesn't tell addons which characters belong to one
  player, so Short Royalty uses three clues:
  - the same **Battle.net account**, where the game shares it (it may only do
    that for your Battle.net friends: `/sr debug` says how many it found);
  - **This is my alt**: a new button on the Character tab when you look at
    one of your characters that hasn't logged in with the addon. Your
    guildmates then see it as your alt. Click again to undo;
  - **guild notes**: a note (or officer note, if you can read it) that names
    exactly one guildmate who has the addon, like "Bob's alt".
  The Roster's Version column says **alt** for them.
- **Guildmates who are never online at the same time as you.** You only
  heard that someone has the addon when you were both online. Now, when
  someone logs in, their addon passes on who it has seen running Short
  Royalty, so everyone's list fills in over time. Older versions just ignore
  the extra information.

## v0.3.5 (7 Nov 2026)

- **Overview: the full list of who doesn't have Short Royalty.** "and 4 more"
  wasn't much use. Now point at **Don't have it yet** (or the names under it)
  and a tooltip lists everyone, two names per line, online first. Very large
  lists stop at 60 names; **Without addon** shows the rest in the Roster.
- Releases now publish themselves: once a new version is on `main`, GitHub
  builds the zip, makes the release and uploads it to CurseForge.

## v0.3.4 (7 Nov 2026): one crafter's recipes, who has the addon, profession reminder

- **Hard-to-miss profession reminder.** Until you've opened each of your
  crafting profession windows once, an orange bar sits under the tabs on
  every tab ("Your guild can't see your recipes yet. Open your Alchemy and
  Tailoring windows once.") with a gold **Open Alchemy** button that opens
  the window for you. It moves on to the next profession, and goes away by
  itself when they're all done. The button is off in combat. No bar if you
  chose not to share recipes. The login chat line now points to it.
- **Professions: click a crafter to see their recipes.** In one profession
  (say Tailoring), clicking a name used to jump to the Character tab. Now it
  shows only that person's recipes on the right, with their name and skill
  above. **Only they know** lists the recipes nobody else in the guild has.
  A **Character** button opens their character sheet; **Everyone** (or
  clicking the name again) shows the whole guild's recipes again. An empty
  list says why (private recipes, or the window never opened with the addon).
- **Overview: who has Short Royalty.** The Guild section now says how many
  members **have Short Royalty** and how many **don't have it yet**, and lists
  the first ten who don't (online first, with a dot, so you can ask them
  now). **Without addon** opens the Roster with all of them on top. "Have it"
  means we've heard from them or have their data; trial accounts can't send,
  so they count as not having it.
- "Online now" also says how many of those online run the addon. Data health
  now flags members who **have the addon but whose data hasn't reached you**
  (the case to report), instead of repeating the "don't have it" count.
- Roster: the Version column sorts members without the addon first; hovering
  someone without data says whether they have the addon or not.
- Getting started's "Get guildmates to install it" counts everyone who has
  it, not just who's online right now.

## v0.3.3 (7 Nov 2026): guildmates can see each other

**Everyone has to update.** v0.3.3 can't exchange data with v0.3.2 or
earlier (its messages are packaged differently), and `/sr debug` says so if a
guildmate is still on an old version.

- **Fixed: nobody could see anyone else's data.** In the first test between
  two players (7 Nov), every profile arrived broken ("bad compression") and was
  thrown away. Small messages worked, so the Roster showed people, but never
  their gear, talents or recipes. Big messages were split by the message
  library (AceComm), and those split messages didn't survive the trip between
  two players. Tests in game proved the chat itself is fine: every single
  message arrived complete and in order. So Short Royalty now splits big
  messages **itself** into numbered pieces, each a complete message of its own,
  and rebuilds them by number in whatever order they arrive.
- If a piece ever goes missing, `/sr debug` now names the sender and the
  missing piece ("Last incomplete message: from Aura Guardian: 4 of 5 pieces
  (missing 3)"), instead of the vague "bad compression".
- `/sr debug` also counts pieces received, messages waiting, ones given up on,
  duplicates and malformed pieces.
## v0.3.2 (7 Nov 2026): every recipe, search, Getting started, CurseForge

- **Every recipe in the game.** Professions → **All recipes** lists all
  ~2,250 profession recipes in Forever, learned or not. Search by name, by
  the profession window's group ("camping") or by a material ("thorium bar"
  shows everything that uses it), or pick a profession to see them all. The
  list comes from the game's own data for the Forever build (via
  wago.tools); names come from your game.
- **Nobody knows** on each profession now lists every recipe nobody in the
  guild has learned, not only what your own window showed.
- **Reagents everywhere:** shown even with the profession window closed and
  for recipes nobody knows.
- **Wowhead link** for any recipe (Crafters panel), to copy into your browser.
- **Getting started** checklist on the Overview for new players, and a
  welcome line the first time Short Royalty loads.
- **On CurseForge** from this version (project 1788068).
- Fix: item names the game can't load are no longer asked for again and
  again (they could slow down searches).

## v0.3.1 (7 Nov 2026): Short Royalty

The guild is now **Short Royalty**, and so is the addon. Works alongside
guildmates on **this version only**: the sync channel was renamed too,
so earlier test builds (`ShortKings`) and this one don't see each other.

- **New name everywhere you can read it:** the window title, the AddOns
  list, chat messages, tooltips, the minimap button, `/sk debug`, README and
  pictures.
- **Saved data follows future guild renames.** Guild data is stored under
  the guild's name, so a rename would start everyone from an empty roster.
  Now, when most of an old guild's members are in your new roster, its data
  moves over automatically. A different guild's data is never taken.
- Slash commands: **`/sr`** and **`/shortroyalty`** (`/sk` still works).
- **The addon folder is now `ShortRoyalty`** and the download is
  **`ShortRoyalty-vX.Y.Z-forever.zip`**. If you tried an earlier test build,
  **delete the old `ShortKings` folder** from AddOns. Its saved settings don't
  carry over (nobody had real data yet), and it can't sync with this version.

## v0.3.0 (6 Nov 2026): Professions

A new **Professions** tab, after Crafters. Works alongside guildmates on
v0.2.5 and later (no new message types).

- **Guild board:** every profession, crafting first, then gathering, then
  secondary, including the ones nobody has. Characters, how many at 300,
  online now, top skill, when recipes were last recorded, and
  specialisations. Click a row to open that profession.
- **One profession:** its crafters (status, alt of, skill, specialisation,
  how old their recipe list is, orange after a week, Whisper) and its
  recipes with crafter counts. Filters: All, Only one crafter, Favourites,
  and Nobody knows (only when the game's window lists unlearned recipes).
  Click a recipe to open it in Crafters.
- **Cooldown board:** everyone's profession cooldowns, ready first, with
  how long ago we last heard from that player (orange after a day).
- **Specialisations** from the original game (Engineering, Leatherworking,
  Blacksmithing), read from your spellbook. A spell only counts when the
  game's own name for it matches, so nobody gets a wrong label. Shared as a
  small new field that older versions simply ignore.
- **Reagents** in the Crafters panel and recipe tooltips, with how many you
  have in your bags. Read from your own game and kept on your computer;
  never sent.
- **Favourites:** right-click a recipe or crafter to star it. A Favourites
  filter in Crafters and Professions. Saved on your computer only.
- **Gathering professions can have recipes** in Forever (Herbalism's
  camping items, for example), so they're recorded, searchable and listed
  like any other profession.
- **Title font fix:** the Chakra Petch titles could fall back to the game
  font (seen in an in-game report). The font is now loaded with the addon,
  and `/sk debug` says how many texts got it.
- **Reminder to reopen a profession window** when your skill has gone up 15
  or more since you last opened it: on the tab, and in chat at most once
  every three days. Can be turned off in Settings.

## v0.2.7 (5 Nov 2026): profession checks

Nothing changes in how the addon works. `/sk debug` gets a new block,
**"Profession checks for v0.3"**, that records what the game shows before
the Professions tab is built:

- whether the profession window lists recipes you haven't learned (and
  whether its "show unlearned" filter is on);
- the window's recipe categories by name, with a few examples each (to see
  how Forever's Blueprints and camp objects appear);
- the reagents the game reports for a recipe you know and one you don't,
  with the window open and closed;
- whether you know each original-game specialisation (Gnomish/Goblin,
  Dragonscale/Elemental/Tribal, Armorsmith/Weaponsmith and the master
  smiths), and the game's own name for each spell ID.

## v0.2.6 (5 Nov 2026): hotfix

- **False "send errors" fixed.** v0.2.5 counted every *successful* send as an
  error (the message libraries report "sent: true", not Blizzard's result
  number), so after 5 sends it would have shown "Sending to guildmates is
  failing". Messages were going out fine; only the counting was wrong.
  Seen in the owner's `/sk debug` ("Send errors: 3, last: true").

## v0.2.5 (5 Nov 2026): launch-day fixes and security fixes

**Launch-day fixes** from the first in-game test (5 Nov 2026, build 70790):

- **Sync was switched off by mistake.** Blizzard's "addon chat restricted"
  check says *restricted* on normal Forever realms (Blizzard only uses it for
  an esports tool), so v0.2.2–v0.2.4 never sent anything. A real test send to
  the guild worked, so Short Kings now only blocks trial accounts and trusts
  each send's own result instead. If sends keep failing, it says so once in
  chat, and `/sk debug` shows the error.
- **Missing-enchant warnings only at max level (60).** Levelling gear is no
  longer flagged.
- Confirmed in game: interface 16001, your character's ID stays the same
  between logins, and addon messages name the sender "First Surname" (the
  same as the guild roster).

**Security fixes** from a security review (`docs/SECURITY-REVIEW.md`). Works
alongside guildmates on v0.2.2 to v0.2.4: the protocol is unchanged, this
version is just stricter about what it accepts.

- **One bad profile can no longer break the addon for the guild.** Every
  field of an incoming profile is checked (types, sizes, counts); anything
  malformed is refused instead of saved and passed on.
- **No impersonation by first name.** A whisper whose sender only matches a
  member by first name is accepted only once that sender has been seen on
  the guild channel this session.
- **No zip bombs.** Messages from people who can't be guild members, or on
  channels we never use, are dropped before decoding; anything that
  decompresses to over 256 KB is refused; after 3 bad messages a sender is
  ignored until `/reload`.
- **No made-up chat text.** The "newer version" notice and the Version
  column only show real version numbers from verified members.
- Gear entries must be a single item link; profession names are plain text
  in the pre-typed "Grats" message; the rate-limit table forgets idle senders.
- `/sk debug` shows whether your own data passes guildmates' check, and how
  many senders were ignored.
- Build: GitHub Actions pinned to exact commits, LibDataBroker pinned to a
  commit, and the test workflow has a read-only token.

## v0.2.4 (3 Nov 2026): new tagline

- New tagline: **Height is not a stat.** (in the title bar, the minimap
  tooltip and the AddOns list). Nothing else changed since v0.2.3; still
  not run in game yet.

## v0.2.3 (3 Nov 2026): the new look

A new look for every window. Nothing about sync, saved data or features
changed, so it works alongside guildmates still on v0.2.2. **It hasn't been
run in game yet:** if anything looks wrong, send the `/sk debug` text (and a
screenshot if you can). Settings → **Reduce motion** turns the animations off.

- **Black and gold.** True black surfaces, gold for the active tab, the one
  main button on a screen and key numbers; the gnome's **pink beard** for
  whatever you pick (selected rows, filters, check boxes) and the new crest;
  **dynamite orange only for alerts and sync status** (old data, missing
  enchants, updates, the sync dot). No gradients.
- **One theme file.** `UI/Theme.lua` holds every colour (0–1 RGBA), font,
  size, spacing step, border and motion timing; a test fails if a colour is
  hard-coded anywhere else.
- **Type.** Chakra Petch (free, SIL OFL, bundled) for the title, tabs and
  section headings; the game's Arial Narrow for everything else, with the
  same Korean, Chinese and Russian fallbacks Blizzard uses, so names in any
  alphabet show. If the bundled font can't load, the game font is used and
  `/sk debug` says so.
- **Overview** is now three columns set like a spec sheet instead of six
  equal boxes; the raid countdown is the one big number.
- **Character** details are sections in two columns (talents, professions,
  cooldowns / attunements, reputation) instead of one long text block.
- **Lists:** quiet headers with a sort arrow, right-aligned numbers, a dash
  for missing values, round status dots, row hover, and a sentence when a
  list is empty ("Nobody matches …", "You're not in a guild …").
- **Crafters:** loading placeholders while item names arrive; long item
  names wrap instead of being cut off; the side panel keeps its frame and
  explains itself when nothing is picked.
- **Motion** (AnimationGroups only, 80–180 ms): the window fades and grows
  in, the gold underline glides between tabs, rows highlight on hover, menus
  drop from their button, and the sync dot sends out a ring when new data
  arrives (at most every 8 s). Clicking again mid-animation carries on from
  where it was instead of starting over. Opening with `/sk` or closing with
  Esc stays instant. New setting: **Reduce motion**.
- **Hit areas:** small buttons (Grats, Whisper, chips, check boxes with
  their labels) have click areas of at least 24 px.
- **Fits the screen:** the window shrinks itself if your UI scale and screen
  size would push it off the edge.
- Title bar: crest, sync status with a dot, and a Lua-error count when
  something went wrong (hover for what to do). Own close button.
- `preview/index.html`: a browser mock-up of every window with full, empty,
  loading, error and worst-case data, plus a before/after view.
- Fixed while stress-testing: "1 characters"-style plurals; the status dot
  could drift left when the status text was cut off; the Settings window-size
  buttons ran into the status column.

## v0.2.2 (2 Nov 2026): first release, for launch day

The first downloadable release, and the version the guild starts with when
Forever launches on 4 Nov. It includes everything below (v0.1.0 to v0.2.1
were never released separately). **It hasn't been run in game yet:** it's
built against Blizzard's Forever 1.60.1 interface code and tested with a
simulated client. Please report problems with the `/sk debug` text.

New in this version:


- New **Overview** tab, first in the window: the guild at a glance in six
  cards, each with a button to the place where you can act on it.
  - **Guild**: members, roughly how many players, online, online with Short
    Kings, shared data, and levels by band.
  - **Raids**: days until 9 Dec; Barrow Deeps and Hyjal (no attunement,
    level 60 count); Onyxia attuned / not / unknown and amulets not in bags.
  - **Data health**: no data, older than a week, profession windows not
    opened, old addon versions.
  - **Professions**: characters per crafting profession, how many at 300,
    professions nobody has, gathering counts.
  - **Recipes**: total, crafters, and recipes only one character knows.
  - **Recent milestones**: level-ups, profession 75/150/225/300, Onyxia
    attunement and new recipes, with a **Grats** button that pre-fills guild
    chat. Worked out locally, kept on your computer only (last 50), never sent.
- The window opens on the Overview once, then remembers your last tab.
- Setting: **Record guild milestones (Overview)**.
- Roster: *Oldest first* view (used by the Data health card).
- Fixed: buttons are explicitly enabled when created (the test stub could
  treat a never-enabled button as disabled).

## v0.2.1 (included in v0.2.2)

Launch readiness, after reviewing the GPT, Manus and Perplexity plans
(`docs/PLAN-REVIEW.md`).

- **Attunements match Forever's first raid wave** (Blizzard's raid overview):
  Barrow Deeps and Hyjal Summit need **no attunement**; Onyxia's Lair needs
  the Drakefire Amulet quest **and** the amulet in your bags. Members with the
  quest done but the amulet banked get an orange "!" and "Drakefire Amulet not
  in bags". Molten Core, Blackwing Lair and Naxxramas are hidden until they're
  announced. The raid picker shows raid sizes.
- **`/sk debug` for launch day:** a "Live-client checks" block at the top
  (interface number, whether your character's GUID stays the same between
  logins, the addon-message sender format, whether the profession window
  lists unlearned recipes, whether the calendar works, error count), and the
  **last 10 Lua errors** caught in Short Kings code, so problems show up even
  without an error addon. One failing part no longer stops the rest.
- **Sync safety:** messages over 32 KB are refused before unpacking (a large
  crafter profile is about 11 KB), oversized messages are never sent, and
  each guildmate is limited to 60 messages a minute.
- **Sharing preview** in Settings: "What guildmates see from you", built from
  the same public copy that is sent, plus what is never shared and a reminder
  that copies already sent stay until replaced.
- **Old data is labelled:** data more than a week old shows in orange in the
  Roster's Data column, with "may be out of date" in the tooltip and on the
  Character tab. Crafters tooltips say when a crafter's recipes were recorded.
- **Copy as text** (for Discord): a **Copy** button on the Roster (the list
  as shown, including the raid view) and on the Crafters side panel. Plain
  text, no colour codes; notes are never included, and your own gear and
  talents are left out if you don't share them.
- The Roster counter says when a newer Short Kings is out ("Short Kings 0.2.2
  is out (you have 0.2.1)").
- Mockups updated (Copy buttons, raid sizes, Settings preview and the
  tooltip setting that was missing from the v0.2.0 picture).

## v0.2.0 (included in v0.2.2)

- New **Crafters** tab: search an item or recipe name (3+ letters), see one
  row per recipe with icon, quality-coloured name, profession and
  "N crafters (N online)". Click a result for the crafters, online first,
  with skill level, "alt of X" or "on <alt>", and a **Whisper** button.
  **Post to guild chat** pre-fills the chat box; you press Enter.
- **"Crafted by" on item tooltips**: "Short Kings: Bramble (online), Dabble
  +2 more". Setting: *Show guild crafters in item tooltips* (on by default).
- `/sk debug` reports the crafter index, the tooltip hook and name loading,
  and probes every new API.

## v0.1.2 (included in v0.2.2)

- Roster: a **Raid** picker (*All raids*, Onyxia's Lair, Molten Core,
  Blackwing Lair, Barrow Deeps, Hyjal Summit, Naxxramas). With a raid picked:
  an **Attuned** column (yes / no / unknown), **All / Attuned / Not attuned /
  Unknown** filter buttons, a counter ("23 attuned · 9 not · 6 unknown"), a
  **Max level only** box (on by default), one row per character, and
  "alt of X" in the tooltip. The choice is remembered.
- Character: **Ask for latest** asks the character (or their online alt)
  for fresh data. Works only while they're online with Short Kings, at most
  once every 30 s. The answering player's addon re-reads their character first.
- **Faster updates:** your changes are announced 30 s after they happen
  (was 60 s).
- Fixed "Updated now ago" on the Character tab (now "Updated just now").

## v0.1.1 (included in v0.2.2)

- Roster: **status dots** (online with addon / without / offline), a **Ver**
  column with "needs an update", **alts grouped under their main**, public
  and officer **notes** in tooltips and search.
- Character: **missing-enchant markers**, an alts list, notes, and a
  **Make this my main** button.
- **Cooldowns** stay accurate without opening the profession window.
- **Privacy**: choose whether to share your gear/talents and your recipes.

## v0.1.0 (included in v0.2.2)

- Collects, for every character you log in on: name, class, race, level,
  guild rank, talents (points per tree plus each talent), equipped gear with
  item links, average item level, professions and skill levels, known recipes
  (scanned when you open a profession window), profession cooldowns,
  reputations and attunements.
- Shares that data with guildmates who also have the addon
  (hash-then-fetch over the guild addon channel).
- Window (`/sk` or the minimap button) with **Roster**, **Character** and
  **Settings** tabs, in the Short Kings plum, magenta and ember colours.
- `/sk debug` gives a copyable report of what the addon can see on your client.
