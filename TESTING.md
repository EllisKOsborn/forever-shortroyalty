# In-game test checklist

Short on purpose: only what still needs checking in the game. Send the
`/sr debug` text (Settings → Advanced → Debug report) whenever something
looks wrong. The full checklist used from v0.1 to v0.6.0 (196 items) is in
git history (`git show v0.6.0:TESTING.md`).

## Already confirmed in game

- **Loading and sync** (5–10 Nov): interface 16001, the addon loads, player
  IDs stay the same between logins, guildmates' data arrives (numbered
  pieces, v0.3.3), no false send errors (v0.4.2).
- **Professions** (6–12 Nov): unlearned recipes are listed, reagents are
  read, gathering professions' recipes, skill-up colours (245 match, 0
  differ), TSM prices.
- **Owner, 11 Nov:** "All works fine" on v0.4.5 (the menu hover bug was
  fixed in v0.4.6).
- **Owner, 13 Nov:** the v0.6.0 redesign "looks fine"; the character model
  "looks fine"; alts "look fine" (they link themselves). The guild is
  **Alliance only**, so the Horde Onyxia chain doesn't matter.

## Still worth a look

- [ ] (v0.8.2) **No "No player named … is currently playing"** in the
   chat any more when a guildmate logs off (it came from the addon). Whisper
   an offline name yourself: that message still shows. `/sr debug` line
   "Logged-off players: whispers skipped …, messages hidden …, chat filter:
   yes".
1. [ ] **Onyxia's Lair:** a character with the attunement quest done shows
   *done*; take the Drakefire Amulet out of your bags and the Roster's
   Onyxia view shows the orange **!**.
2. [ ] **Cooldowns** (Professions → Cooldowns): only real cooldowns
   (Mooncloth, transmutes…), even right after crafting something.
3. [ ] **Where to learn:** open a profession trainer, then hold Shift over a
   recipe you don't know: it names the trainer's skill and cost.
4. [ ] **Who wears it:** point at an item a guildmate wears: "Guild: worn by
   …". `/sr who` then Shift-click an item lists who wears it.
5. [ ] **Reminder bar Open button:** with a profession window never opened,
   the orange bar's **Open** button opens it (not in combat).

## v0.7.0 Short Words

6. [ ] The sidebar has **Games → Short Words**. Its icon shows (not a
   green square).
7. [ ] **Daily:** click the board, type a word, press Enter. Tiles turn
   green (right letter, right place), yellow (in the word, wrong place) or
   red (not in the word). A made-up word says "Not in the word list" and doesn't use a turn.
   The on-screen keys work too, and Esc stops typing so you can move again.
8. [ ] After the daily word, the board stays solved for the rest of the day,
   also on your alts ("Played on …"), and the next word comes at midnight
   UTC (midnight in the UK in winter, 1 am in central Europe).
9. [ ] **Share** types "Short Words #… 4/6" into guild chat; you press Enter.
10. [ ] **Free for all:** solve or fail, then **Next word**; it keeps going.
    The word is never today's daily word.
11. [ ] **Leaderboards:** Today and All time for each mode. A guildmate who
    played shows up within a minute or two (daily) or a few minutes (free
    for all). Point at a name in Daily → Today to see their colours, never
    their letters.
12. [ ] Settings → Sharing → *Share my Short Words results* off: you
    disappear from guildmates' leaderboards after their next update.
13. [ ] **Guild streak** (v0.7.1, top right of Daily): says "N of 3 played
    today" until three of you have played, then the streak goes up by one.
    Share in guild chat adds "· guild streak N".
14. [ ] **Colour-blind colours** (v0.7.1, under the keyboard): click it and
    the board, keys and leaderboard colours turn orange / blue / grey;
    click again for green / yellow / red. It's still on after a `/reload`.

## v0.7.2 Short Words on flights

15. [ ] Take a **flight path**: within a second a small box appears near the
    top of the screen, "Flying? Play Short Words", *Today's word is
    waiting*, but only if you haven't played today's word (v0.8.0: after
    that, no box until the next day's word).
16. [ ] **Play** opens Short Words. When you land, the box is gone and the
    window closes (only if the box opened it). **✕** or Esc hides the box.
17. [ ] Getting stunned or feared (not on a flight) never shows the box,
    and Settings → Display → *Short Words on flights* off stops it.

## v0.8.0 Raids, sign-ups and attendance

Officers: first send the `/sr debug` **Raids** block. It shows your rank,
which ranks can make raids (they're matched by the words "Officer" and
"Raid Leader" in the rank name, plus the Guild Master), and what the game
says about your raid group.

18. [ ] The sidebar has **Guild → Raids** with a calendar icon. A member
    sees only the *Raids* tab; `/sr officer` prints the help for them.
19. [ ] An officer or raid leader types `/sr officer`: *New raid* and
    *Attendance* appear. Typing it again hides them.
20. [ ] **New raid:** make one for tonight. Within a minute a guildmate
    with v0.8.0 sees it under Raids and on their Overview, at the right
    time for them. Someone who logs in later gets it too (within about two
    minutes of logging in).
21. [ ] **Sign up / Tentative / Can't come** and the role menu: your answer
    shows for guildmates within a minute; the counts and line-up update.
22. [ ] Cancel the raid from its ··· menu: it disappears for everyone.
23. [ ] **Attendance** (a dungeon group converted to a raid group works for
    a first test): be in a raid group from 30 minutes before a raid's start.
    Chat says "Recording attendance for …", and *Attendance* shows checks
    going up every 2 minutes. `/sr debug` → *Raid group* shows members read,
    with GUID and matched to the guild.
24. [ ] After a boss or a fight, a check is taken once combat ends.
25. [ ] Someone who signed up and stays online outside the group gets the
    **Bench** tick after 30 minutes; clicking their row changes it.
26. [ ] Someone who joins late or leaves early shows **Late / part**;
    someone who signed up and never came shows **Didn't attend**.
27. [ ] Leave the group: the recording stops 15 minutes later (or press
    *End raid*) and chat says what was saved.
28. [ ] (v0.8.1) **Other officers see it:** after the recording ends and the
    recording officer is out of the instance, another officer or raid
    leader online sees the raid on their Attendance tab ("recorded by …")
    within a minute. One who was offline sees it about 2 minutes after
    logging in. A Bench change shows for the others too.
29. [ ] **Totals** with 30 / 60 / 90 days / All.

## v0.9.0 Reserve+ (released 16 Nov)

Try it in a dungeon group before the first raid (5 people are enough; an
officer with `/sr officer` on, and a raid made on the Raids page for
tonight). Send `/sr debug` afterwards: its "Reserve+" block says what the
addon read.

30. [ ] **Loot** is in the sidebar under Raids, with its dice icon. Members
    see Reserves, Points and History; officers also Loot night and Rules.
31. [ ] **Reserve:** pick tonight's raid, click an item, *Reserve this*.
    Within a minute guildmates see it under "Who reserved what".
32. [ ] **Rules:** set a raid to 2 reserves; members can then reserve two
    (the same item twice works). Change the bonus; the line at the top
    right follows.
33. [ ] **Lock reserves** (officer, in the group): the top line says how
    many on the bench are online and offline. Members can't change their
    reserves any more.
34. [ ] **Drops:** open a boss's loot window as the officer: rare and epic
    items appear on the left. `/sr debug` "Loot method:" says which loot
    method the group uses (**tell me whether master loot is offered in a
    raid**: it decides whether we can replace Gargul later).
35. [ ] **Post to raid chat** types the line into the chat box; press Enter.
    Players `/roll`: their rolls appear, ranked (reservers first, roll +
    points). `/sr debug` "rolls read" goes up.
36. [ ] **Award** records the win: the winner's points on that item go to 0
    (Points → Everyone, and the History).
37. [ ] **End of night:** the list shows who gets +10 and why (in the raid,
    bench online, bench offline, not there, won it). Click someone to leave
    them out, then *Save the bonus*. Points go up for everyone within a few
    minutes after leaving the instance.
38. [ ] **Change points by hand** (Points → Everyone, officer): a penalty
    (e.g. -30 with a reason) and a move to another character both show in
    the History; right-click a line there to undo it.
39. [ ] **Tooltips:** on a raid night, point at a reserved item (in AtlasLoot
    or your bags): "Reserve+: Reserved by …" with points.
40. [ ] A member who logs in later gets the points history and tonight's
    reserves within a few minutes (needs an officer online for the
    history).
41. [ ] `/sr debug` "Encounter Journal:" line: does the game turn the
    journal off, and which raids does it list? (If it lists Forever's raids,
    loot lists come from the game itself.)

## v0.9.1 (not released yet)

42. [ ] On your main (the addon creator), `/sr debug` says "can make raids:
    yes (addon creator)". Type `/sr officer`: Raids shows New raid and
    Attendance, Loot shows Loot night and Rules. You can then do items
    30–41 yourself (a raid made by you, reserves, lock, a dungeon group's
    loot window, rolls, award, end of night).
43. [ ] **Reminders:** sign up for a raid later this week without
    reserving, then log in: a calm (pink) box "Onyxia's Lair, Fri 20:00 ·
    Signed up, nothing reserved yet". On the raid's day (after midnight) an
    orange box "Raid today: …" at login. Since v0.18.18 either box shows
    only at your first login of the day (item 185). **Reserve** opens the Loot page; once you've reserved,
    or an officer locks reserves, they stop. Not in combat, no sound.
44. [ ] **Remind in raid chat** (Loot night, raid check): types the names of
    raiders without a reserve into raid chat; you press Enter.
45. [ ] **Short Words after Alt-F4** (needs a guildmate with this version
    online): make 2 guesses on the daily word, quit with Alt-F4, log back
    in. The Daily page says "Checking today's guesses with the guild…" for
    a few seconds, then shows 2 coloured rows without letters and 4 tries
    left, and chat says "brought back 2 guesses". `/sr debug` "Short Words
    guesses kept by guildmates" line.

## v0.9.2

46. [ ] **Milestones** (Overview): no Grats button; times like "2h" and
    "13d" show in full, without "…".

## v0.9.3

47. [ ] Ask the guildmate who got the "Sending to guildmates is failing
    (GeneralError)" message to update and, after a while, send `/sr debug`
    again: the "Failed sends by kind" line and the lines under it say which
    messages fail and to whom.

## v0.9.4

48. [ ] **Professions → Cooldowns:** no cooldown shows more than a few days
    (transmutes are at most 2 days). Jheri's transmutes that showed "49d
    19h" now show a sensible time, even before Jheri updates.

## v0.10.0 In or Bench, Discord by copy and paste

49. (v0.19.17: the Raid column and clicking a name for In / Bench are gone,
    see 282–283.)
50. [ ] **Copy for Discord**, paste into a Discord channel: the time shows
    in your own time zone, names are grouped by role.
51. [ ] **Import sign-ups from Discord**: copy a sign-up list from Discord
    (a bot's message or names typed by hand), paste it, press Import. The
    line under the box says how many were added; the names appear in the
    line-up. Tell me what it couldn't match (paste me the list).

## v0.10.1 Officers view on the Roster

52. [ ] With `/sr officer` on, Roster shows an **Officers** chip; a member
    doesn't see it. Click it: every member with Rank, Roles, Attend. and
    Note; alts under their main.
53. [ ] Click a name: tick Tank / Healer / DPS, pick *Alt of*, write a note
    and press **Save note**. Another officer on v0.10.1 sees the same
    within a minute (or about 2 minutes after logging in).
54. [ ] The *Attend.* column matches the Attendance tab's 30-day totals.

## v0.10.2 Raid calendar

55. [ ] **Raids → Calendar**: this month, weeks from Monday, today outlined,
    each raid on the right day at the right time for you. Click a raid: it
    opens on the Raids tab. **<** / **>** / **Today** work.
56. [ ] Officers: click an empty day in the next two weeks: New raid opens
    with that day picked.

## v0.11.0 Groups, Invite & arrange, away days, assignments

57. [ ] **Raids → Groups** (officer with `/sr officer`): drag a name from
    Available into a group, from a group onto the Bench, and back. Also
    click a name, then click a group. Dropping on a full group swaps the
    two. A guildmate on v0.11.0 sees the same groups within a minute and
    "You're in group N" on the Raids page.
58. [ ] Right-click a name in a group: late, then leaving early, then
    absent, then nothing. The mark shows for everyone.
59. [ ] **Auto-fill** on a raid with sign-ups: the line under the buttons
    says how many were placed and benched; each group has a healer; tanks
    fill the first groups; people already placed didn't move.
60. [ ] **Invite & arrange** while leading (not in a group yet): it invites
    4. Press again once one joined: it becomes a raid. Press again: the
    rest are invited and, as they join, moved into their groups ("Raid
    groups arranged." in chat). Tell me any red error text from the game.
61. [ ] **Away days**: Calendar → right-click a day: "away" shows on it
    (v0.16.0: the weekday chips are gone, see 91). If you'd signed up for a
    raid that day, your answer becomes *Can't come*. An officer sees "N
    away" on that day and "away" next to your name in Groups.
62. [ ] **Assignments** (officer): type "Onyxia", Add boss; pick "Main tank"
    from *Add a job…*; click the job, then names on the right. A member sees
    the jobs and "Main tank on Onyxia" on their Raids page. **Copy last
    raid** on the next Onyxia brings them over.

## v0.12.0 Discord bot (after the setup in docs/DISCORD-BOT.md)

63. [ ] The **Discord bot** workflow run is green, and its last step printed
    an "Add the bot" link that worked.
64. [ ] In game (officer): raid ··· menu → **Post with the Discord bot** →
    copy all. In Discord: `/raid-post`, paste, Submit: the raid appears with
    the right time and names. Do it again: the same post updates.
65. [ ] A member presses **DPS** without linking: the bot asks them to
    `/link`. After `/link Their Name`, the button puts them on the post.
66. [ ] **Copy for the addon** → in game *Import sign-ups from Discord* →
    paste → Import: those players appear in the line-up.

## v0.13.0 Raid roster planner (officers, with /sr officer)

67. [ ] **Roster → Officers**: one row per player (no Alt-rank characters,
    alts shown as "+1"). The "All" line under the chips adds up (at 60,
    attuned, missing enchants, without the addon).
68. [ ] Click a **Tank / Healer / DPS** cell: a small menu, pick Main or
    Backup. Click **Status**: Raider or Backup. Another officer on v0.13.0
    sees the same within a minute.
69. [ ] **Tanks** chip: mains, then backups, then unsorted players with a
    tanking spec. Click someone's **Away** cell: a month calendar opens
    with raid days underlined. Click two days this week: they turn red, the
    cell says e.g. "9-10 Dec" (red if a raid is on one), and the Main header
    says "AWAY THIS WEEK: NAME". A player's own away days (Raids → Calendar)
    show outlined; hover a day for who set it.
70. [ ] Click a **note** cell: write a note, Save my note. Another officer
    adds theirs: both show, with names and how long ago. Remove mine works.
71. [ ] Click a **name**: their Character page has an **Officers** section
    (with Away days); **Alt of** links an alt (it disappears from the
    planner, "+1" on the main).
72. [ ] **Needs a look**, **Raider**, **Backup** filters; column titles sort;
    **Sign-ups** menu shows who signed up for a raid.
73. [ ] ··· → **Taller window**: the window grows; the list shows more rows.
74. [x] (Removed in v0.14.2: the "+N" level and item level gains.)

## v0.14.0 Raids from the calendar, attendance at the start time

75. [ ] Roster → Officers: a role menu says **Main / Off / No**; the Status
    menu has **Social**; the **Social** chip filters them.
76. [ ] Raids → **Calendar**, click a day (as a member): the day box has
    **I'm away this day**; the day then says "away" and officers see it.
77. [ ] As an officer: click a day **six weeks ahead**, pick 20:00 and
    **Hyjal + Onyxia**, Create raid. Everyone sees "Hyjal + Onyxia (40)".
78. [ ] Make a raid with **no instance**: it reads "Raid (to be decided)".
    On the Raids page, click the **Onyxia** chip by its title: it becomes
    Onyxia's Lair for everyone within a minute.
79. [ ] **Groups** on the Hyjal + Onyxia night: chips **Hyjal** / **Onyxia**
    show different groups (4 and 8). Bench takes someone out of both.
80. [ ] **Loot** on that night: the list has both raids' items.
81. [ ] Attendance: sign up three players; at the raid's start, have one
    online, one log in 5 minutes later, one stay offline. 15 minutes after
    the start (an officer online the whole time) Attendance shows **On time**,
    **Late**, **No-show**. Another officer sees the same.
82. [ ] A player signs up, then changes to Can't come: the raid's
    Attendance shows "Changed … before" (orange within a day), and Totals
    count it under **Changed** and **<24h**.
83. [ ] `/sr debug` "Attendance (v0.14.0, online at the start)" line: checking
    yes during the first 15 minutes of a raid.


## v0.14.1 Item names on the Loot page

84. [ ] Loot → Reserves on an Onyxia night: every item has a **name**, an
    **icon** and purple (epic) text, in A–Z order; no "item 16900" rows.
    Say whether the icons show (or are blank / a green square).
85. [ ] Hover an item the game doesn't know yet (e.g. Stormrage Cover): the
    tooltip says "Head, Leather" and "Not in the game's item data yet".
    Hover Onyxia Hide Backpack: the game's own item tooltip.

## v0.15.0 A wider window

84. [ ] Settings → Display → **Window width: Extra wide**, *Reload now*.
    The window is much wider and still fits the screen (at 130% it shrinks
    to fit). The roster planner shows full names and longer notes.
85. [ ] Click through every page at Extra wide: nothing overlaps, lists
    fill the width (Raids, Groups, Loot, Find a crafter, Professions,
    Short Words, Character, Settings).
86. [ ] Back to **Normal**, reload: the window looks as before.

## v0.15.1 Raids any time ahead

87. [ ] As an officer, make a raid four months ahead from the Calendar: it
    appears, and the line under Create raid reads in full.

## v0.16.0 Weekly raids, Reserve loot button

88. [ ] Officer: Calendar → a Monday → Repeat **Weekly, 6 raids**, Onyxia,
    Create raid. "Made 6 raids … until …"; six Mondays on the calendar, same
    time; other players see them all.
89. [ ] Open the third one → ··· → **Cancel this and the 3 later in the
    series**: those four disappear, the first two stay.
90. [ ] Member: sign up for an Onyxia raid → **Reserve loot 0/1** appears
    under the buttons; it opens Loot → Reserves on that raid. Not shown for
    a raid still to be decided, or after Can't come.
91. [ ] **Away for a range**: Calendar → click 10 Dec → **Until Mon 14 Dec**
    → **I'm away**. 10–14 Dec show "away", the planner's Away column reads
    "10-14 Dec". Click any of those days: the button reads **Not away 10-14
    Dec after all** and clears all five. The "Away every" chips are gone,
    and anyone who had ticked one isn't away every week any more.

## v0.16.1 Roster planner columns

92. [ ] Settings → Window width **Wide**, reload, Roster → Officers: Ony,
    Ench and Seen are easy to read and apart ("none" in full); Status,
    roles, Away, Level and iLvl have room; Note is the narrowest.

## v0.16.2 Day box button

95. [ ] Mark yourself away on a raid day **without** signing up: the raid
    on the Raids page lists you as **Away** (red) and the counts read
    "… 1 can't come (1 away)". An officer marking someone away in the planner: officers see
    that player as Away too; other players don't.
94. [ ] Mark yourself away on a day (with alts that have logged in with
    the addon): the Calendar shows **1 away** on it, not one per character.
93. [ ] Calendar → click a day you're marked away on: **Not away … after
    all** fits inside its button and the box.

## v0.16.3 Raid fixes

96. [ ] Sign up for a raid still "to be decided": no "reserve your loot"
    reminder, and the Loot page doesn't offer it. Once an officer picks
    Onyxia, it appears there.

## v0.16.4 Away requests

97. [ ] Mark yourself away 10-14 Dec on the Calendar. Every raid on those
    days now shows you as Can't come, also ones you never answered. An
    officer then makes a raid on 12 Dec: within a minute (or at your next
    login) you're Can't come on it too. Press Sign up on it: it stays.
98. [ ] Officers: Roster → Officers, hover someone's Away cell: every date
    range in the next three months, e.g. "10-14 Dec  they marked it".
99. [ ] Mark yourself away, then click one of those days → **Not away …
    after all**. On the Raids page, "away" is gone from your name **and**
    from your alts' names (no reload needed on their side once synced).
100. [ ] Right-click an alt's name in a raid's list → **Remove from this
    raid**: it disappears for everyone on v0.16.4, the counts drop by one.
    As a non-officer, right-clicking someone else only offers "Open their
    character".

## v0.16.5 Clearer raid page

101. [ ] Raids → pick a raid: "YOUR ANSWER" sits above the three answer
    buttons; with `/sr officer` on, "OFFICERS" sits left of the instance
    buttons and the "made by" line stops before it.

## v0.16.6 Loot Master

102. [ ] The officer with the **Loot Master** rank types `/sr officer`:
    "officer tools on", the Attendance tab and Roster → Officers appear.
    `/sr debug` "Guild ranks" shows "(raids)" next to Loot Master and
    Addon Jesus.

## v0.16.8 Dungeon groups

105. [ ] A member (not an officer) clicks a day on Raids → Calendar: the box
    says **NEW DUNGEON GROUP** with a UBRS chip; **Create group** makes an
    "Upper Blackrock Spire (10)" group. Guildmates on this version see it and
    can sign up.
106. [ ] The group's maker: Groups
    page (put people in or on the Bench, two groups, Auto-fill, Invite & arrange), ··· → Cancel this
    dungeon group. Another member can't change it; an officer can.
107. [ ] No attendance check runs for a UBRS group, and it has no Reserve
    loot button.

## v0.16.7 Raider check

103. [ ] (Once there are two months of attendance, ~February.) Roster →
    Officers: someone with 13+ of the last 16 raids shows **Ready** in the
    Status column; hover it: "Raider check: 13 of 16 raids (81%): ready".
    The line above the table says "N ready for Raider". (Since v0.19.0
    only Trial Raiders, and a box instead of a chat line: 230.)
104. [ ] An officer whose rank may promote: click their **Ready** cell →
    **Make Raider**. Their status becomes Raider and their guild rank goes
    up one step (check the guild window). **Unverified:** whether the game
    takes the roster name ("First Surname") for the promotion; if their
    rank doesn't change, the chat line says to use the guild window; tell
    me what it printed.

## v0.17.0 Roll-outs (officers, in a group; a 5-player dungeon works)

108. [ ] `/sr officer` on, a raid tonight on the Raids page, Loot → Loot
    night. **Alt-click** an item in your bags: it appears under Dropped and
    is selected. Try the loot window and an item link in chat too.
109. [ ] **Start**: the raid warning (or party/raid chat) "Roll for …:
    /roll for MS or /roll 99 for OS. 10 seconds." and "… reserved by …"
    appear **without pressing Enter**. If you had to press Enter, or a
    "blocked" message appeared, send me `/sr debug` (the "Roll-outs" line).
110. [ ] Players `/roll` and `/roll 99`; one rolls twice. The list shows MS
    above OS, "+ reserve" first, the second roll as "Name [2]". The button
    counts down "Stop (7 s)"; after the timer a roll shows "Too late".
111. [ ] **Post results** (or Stop): raid chat says "Name rolls 90 + 40 =
    130 (MS, SR); …". **Award**: "… goes to Name: 90 + 40 = 130 (MS, SR)."
112. [ ] History → **Loot**: the win with "MS 90 + 40 = 130, SR"; hover it
    for the rolls; search a name; **Copy loot**.
113. [ ] Rules → Rolling: switch **Send chat lines** off, Start again: the
    line is typed into the chat box; **Next chat line** types the next one.
114. [ ] **Roll window** (needs a second player with this version, in your
    group, inside the dungeon/raid): you press Start; they get the bar with
    the item and a countdown. Their **MS** rolls 1-100, **OS** 1-99, and the
    roll shows in your list. Stop closes their bar. If no bar, send both
    `/sr debug` "Roll window" lines.
115. [ ] **Master loot test** (the party leader's portrait menu → Loot
    method → Master Looter; a 5-player dungeon works). `/sr debug` "Hand
    out" line: "master looter: yes"? Loot a boss, roll an item, **Award**:
    does the item go to the winner by itself?
116. [ ] **Without master loot:** Award, then **Hand out** → **Trade**
    with the winner next to you: a trade opens and the item is in it;
    press Trade. The row turns "Traded". Try again far away: they get the
    "not in trade range" whisper. Let them open the trade instead: the
    item goes in too.
117. [ ] **Disenchant**: pick a disenchanter in Hand out (Enchanters at
    the top with their skill), roll something, **Disenchant**: raid chat
    says "… goes to … to disenchant." and it's on the list for them.
118. [ ] **Loot rules** (master loot only): switch them on, green and lower
    → Round robin; add an item rule. Open a boss's loot: greens go out by
    themselves, the item rule's item goes to its player, a reserved item
    stays. Tell me if the game refused (`/sr debug` "refused").

## v0.18.0 The new look

119. [ ] **The window opens** and looks like `docs/images/overview.png`: the
    sidebar in plum glass (lighter at the top, a soft diagonal shine), the
    page slightly plum at the top. If the sidebar is flat or black, send
    `/sr debug`.
120. [ ] **Fonts:** the page title and the Overview's big numbers are in the
    wide Michroma face; everything else in Hanken Grotesk. `/sr debug`
    "Display font (Michroma) loaded" says how many texts loaded.
121. [ ] **Gold accent:** after updating, Settings → Accent colour is gold
    (if you had pink) and Font is Hanken Grotesk (if you had Inter). Switch
    to pink: the sidebar's chosen page and the buttons turn pink at once.
122. [ ] **Main button with a cut corner:** for example Raids → **Sign up**
    or Loot night → **Start**: gold with the bottom-right corner cut.
123. [ ] **Nothing cut off:** button texts in capitals still fit (Raids,
    Loot night, Settings), and the roster planner's chip row fits the
    window.
124. [ ] **Figures at the top right** of Roster, Professions (Guild tab) and
    Loot, like `docs/images/roster.png`. The page sentence stops before
    them; switching Roster to Officers or a raid changes them.
125. [ ] **Roster planner** (officers, a role chip such as Tanks): Main,
    Off and a dash as words, not boxes; clicking one still opens the
    small menu; group lines read "2 main tanks  All at 60 and attuned."
126. [ ] **Raids:** the raid's name in capitals in the wide face, the five
    figures under your answer, the line-up starts lower and still scrolls.
    Long raid names (Hyjal + Onyxia) stop before the ··· button.
127. [ ] **Loot night:** the chosen winner's total is gold; pick another row
    and the gold moves with it.

## v0.18.1 Who hasn't answered, sign-up reminders

128. [ ] An officer opens a raid on the Raids page: Raider / Trial Raider
    ranks who haven't answered are at the end of the list as *No answer*
    (Trial ranks first), and the line under the figures says "N raiders not
    answered". A member doesn't see them.
129. [ ] A Raider or Trial Raider who hasn't answered a raid in the next 10
    days: about 90 s after login a box "Sign up: <raid>, <day> <time>" with
    Sign up / Tentative / Can't come. Press Tentative: the raid shows them
    as Tentative and the box moves to the next raid or closes. Close it: it
    doesn't come back until the next login. It never shows in combat or in
    a dungeon.
130. [ ] (v0.18.2) Sign up for a Barrow Deeps or Hyjal Summit raid while
    its loot list is empty: no reserve reminder at login or on raid day.
    After the officer loots the first boss and you're out of the instance,
    the item shows on the Loot page and the reminder comes back next login.

## v0.18.3 Soft reserves for UBRS groups

131. [ ] Make (or open) a UBRS group, sign up: **Reserve loot** shows on the
    Raids page; reserve an item on the Loot page before going in. A
    guildmate sees your reserve (Loot → Reserves) within a minute.
132. [ ] Officer in the run (raid group **or** party): Loot night shows the
    UBRS group; Lock, loot a boss (drops listed), Start, everyone /rolls,
    the rolls are listed with points, Award, End of night, Save the bonus.
    Does the roll window show for the others?
133. [ ] Inside the instance, change your reserve: the officer (also in
    the dungeon) sees it on Loot night at once. `/sr debug` → "Reserves in
    the group: sent 1". An officer who joins the group late still gets it
    within about 10 seconds.
134. [ ] Officer: Loot → Rules → pick a raid → **Paste a list**, paste a
    few Wowhead item addresses → "Added N items". A guildmate sees them on
    their Loot page within a minute (outside instances).
136. [ ] An officer updates to a new version: about 4 minutes after
    login, `/sr debug` "Sync: sent … LE" goes up; a guildmate on an older
    version sees the new list's items on their Loot page. The History list
    doesn't fill with "Loot list" lines.
135. [ ] Do the item names in the UBRS list match what drops? Items that
    drop but weren't listed show up after the run (learned).

## v0.18.4 Search when reserving

137. [ ] Loot → Reserves: type part of an item name in the search box above
    the items: only matching items show and the first one is chosen.
    "neck" or "dagger" finds items by slot or type. **Reserve this**
    reserves the chosen one. Clear the box (the x): the whole list is back.
138. [ ] Loot → Reserves for a UBRS group: search "torment": Leggings of
    Torment shows (also Handguards of Savagery, Shroud of Domination).
139. [ ] Actions tab → Loot lists → Run workflow: it ends green and says
    "No problems." (a problem would open a GitHub issue "Loot lists: items
    to check").

## v0.18.5 Reserve button, words that fit

140. [ ] The reserve reminder box (signed up, nothing reserved): close the
    Short Royalty window first, then press **Reserve**: the window opens on
    Loot → Reserves with that raid chosen.
141. [ ] The box shows the whole title, e.g. "Raid today: Upper Blackrock
    Spire, 20:00", with room before the button. Same for the sign-up
    reminder and the roll window.
142. [ ] Open a few pages, then `/sr debug`: the "Cut-off text" line. If it
    lists any, send them (they get fixed next).

## v0.18.6 Roll with Short Royalty (master-loot popup)

143. [ ] As master looter (officer rank, tonight's raid or UBRS group made),
    click a dropped item in the loot window: the popup shows **Roll with
    Short Royalty** under Assign Loot / Request Roll. Click it: the Loot
    page opens on Loot night with that item, the raid-chat message goes out
    and raiders with the addon get the MS / OS / Pass window. Their /rolls
    show on Loot night. Hand it over with Assign Loot.
144. [ ] Same popup with no raid made for tonight: the entry is greyed out
    and its tooltip says why. `/sr debug` → Roll-outs: "master-loot popup
    entry (v0.18.6): yes".

## v0.18.7 Alt-click says why

145. [ ] Officer rank, master looter, officer tools off: Alt-click an item
    in the loot window: chat says officer tools are on, and Loot night
    opens on the item (if tonight's raid or group is made).
146. [ ] No raid or group made for now: Alt-click says "No raid or dungeon
    group for now …". Make it on Raids > Calendar, Alt-click again: it works.
147. [ ] Loot night: press Hand out (it now reads "Back to rolls"), then
    Alt-click an item: the rolls come back with Start showing.
148. [ ] Loot night with many raiders: the raid check's names and the
    "Reserved by" line don't overlap anything; hovering the names lists
    everyone.
149. [ ] Master loot, Award a bind-on-equip item: it lands in YOUR bags,
    Hand out shows "In your bags: trade", Give opens a trade with the
    winner and puts it in. A bind-on-pickup item goes straight to the
    winner.
150. [ ] Loot night: "No roll pop-up (old or no addon)" names exactly the
    raiders who didn't get the pop-up after Start. Someone who got none
    while on v0.17.0+: their `/sr debug` "Roll window" line (refused /
    last reason).
151. [ ] Start and Post results: every line appears in raid chat from one
    press (no "Next chat line"). If not: `/sr debug` "Trade timers" line
    shows chat sent / failed / BLOCKED.
152. [ ] Disenchant after people rolled: the first time it asks who
    disenchants; the item goes to them, nobody's points change.
153. [ ] Trade timers: loot something tradeable (a BoP drop you can still
    trade, or a BoE given to you by master loot): the window lists it with
    who it's for and the time left, matching the item's tooltip; clicking
    the row opens the trade; × hides it until new loot.
154. [ ] As a member (no officer rank): click a day on the Calendar, pick
    Ony (or Other), type a name like "Alt Ony", Create group. Guildmates
    with v0.18.8 see it under that name and can sign up; it isn't in the
    Loot page's raid menu and gets no reserve or sign-up reminders.
155. [ ] Loot night: press Start. The roll window shows the item's picture,
    and it opens for you (the officer) as well as everyone else.

## v0.18.9 Trade time check

156. [ ] With a tradeable drop in your bags, open Trade timers and hover the
     item: the window's time matches the tooltip's (never over 4 h). Then
     `/sr debug`: the line "Trade time, the game's words" shows the
     tooltip's text and "read as …" with the same time.

## v0.18.10 Loot master tools

157. [ ] In a 5-player dungeon party on the evening of a raid or UBRS
     group: no trade timers, no Loot page opening on Alt-click, nothing
     learned into the loot lists.
158. [ ] In the raid, as master looter: Alt-click and the popup's "Roll with
     Short Royalty" work as before. Not master looter: Alt-click does
     nothing. `/sr debug` "Loot master tools" says active yes / why not.
159. [ ] Settings → Display → Loot master tools off: no trade timers, no
     Hand out button, no popup entry; Start, rolls and Award still work.
160. [ ] Trade timers: the × on a row hides just that item (until /reload
     or 5 hours). After leaving the raid, new dungeon loot doesn't show.
161. [ ] Press Start: if a line is typed into the chat box instead of
     sent, chat says why. Send the `/sr debug` "Chat lines" and "Roll-outs"
     lines.
162. [ ] As master looter in a raid, loot an epic to your own bags: raid
     chat shows "Looted to my bags: [item]" (or chat says once why it
     couldn't be posted).

## v0.18.11 Take all to my bags

163. [ ] As master looter in the raid, click an item in a boss's loot
     window: the popup has "Take all to my bags". Click it: every item
     lands in your bags and chat says "Took N item(s)". If chat says the
     items stayed in the loot window, the game doesn't allow it: send the
     `/sr debug` line "Take all to my bags".
164. [ ] Then Alt-click one of those items in your bags, Start, Award: the
     trade timers show it "for <winner>"; click the row, the trade opens
     with the item in.

## v0.18.12 Award opens the trade

165. [ ] Take all to my bags, roll an item out, Award: a trade opens with
     the winner with the item in; press Trade. Raid chat then shows "I gave
     [item] to <winner>."
166. [ ] Award to someone out of trade range (or who doesn't accept): they
     get the whisper "I tried to trade you [item], but it didn't work …".
167. [ ] The loot window: with the Short Royalty window closed, Alt-click an
     item (or "Roll with Short Royalty"): the small **Loot master** window
     opens on its own. Start, let people roll, click a roll to pick
     someone else, Award, Disenchant: all from the small window. Drag it,
     /reload: it comes back where you left it. Esc closes it. Nothing in it
     is cut off (`/sr debug` "Cut-off text" stays empty).
168. [ ] **Full view** opens Loot night on the Loot page; **Hand out** opens
     its Hand out list; `/sr lm` opens and closes the small window.

## v0.18.13 The loot window like Gargul's

169. [ ] Start a roll from the small window and let the timer run out: the
     results appear in raid chat by themselves (no Post results press).
     If instead the chat says "The results weren't sent by themselves",
     press **Next line** in the window and send me `/sr debug` "Chat lines".
170. [ ] After the time is up, the Start button reads **Re-roll**; press it:
     the old rolls are gone and a new "Roll for …" goes out. **Clear**
     empties the window. With the window open, /reload: it comes back on
     its own after a few seconds; close it, /reload: it stays closed.

## v0.18.14 Sign-up times and picking order

171. [ ] Sign up for a raid: the line-up shows your Rank (Raider, Trial or
     Member) and Signed (date and time); hover shows the weekday. Change your role, or go Tentative and back: the time stays.
     Answer Can't come, then Sign up again: the time is the new one.
172. [ ] In a raid with several DPS signed up: within DPS, Raiders come
     first, then Trial Raiders, then Members, each by who signed up first.
     Raids → Groups → Auto-fill with more sign-ups than room: Raiders are
     placed before Trial Raiders, and the earlier sign-up wins a tie.

## v0.18.15 Runs

173. [ ] Raids → Groups on a Barrow Deeps raid (as an officer): press
     **+ Run** → *2 runs, 20 players*. Four boxes show (Run 1 and Run 2);
     drag people into Run 2. Another officer sees the same; a member sees
     "You're in run 2, group 1" in their run.
174. [ ] With 2 runs: **Auto-fill** puts 2 tanks and 3 healers in each run.
     Lead run 2's raid: **Invite & arrange** asks which run you lead (or
     uses the run you're in) and invites and arranges only that run, into
     the game's groups 1 and 2. Runs: 2 → *One run*: run 2's players go back
     to Available as In.

## v0.18.16 Runs for everyone, drag swaps

175. [ ] An officer adds a second run (Raids → Groups, **+ Run**). Everyone
     else on v0.18.16 sees **Run 2 · Group 1/2** within a couple of minutes
     (after a /reload at most), with the same names in them.
176. [ ] On Groups, drag a name from run 1 group 2 onto a name in run 1
     group 1: the two swap places. Every name is still on the page
     (in a group, Available or Bench), none disappears.
177. [ ] Raids page: the Signed column shows "11/10" in full; hovering a raid
     shows its full name, time and how many signed up.
178. [ ] As loot master, Award an item to yourself (and press Give on it on
     the hand-out list, or be the disenchanter): no trade window opens and
     you get no whisper; it's marked handed out.
179. [ ] Start a roll, then press **Loot off** (Loot page or the loot
     window): the roll stops, no results go to chat, raiders' roll pop-ups
     close. Start, Award and Alt-click do nothing but say loot is off; no
     trade window or whisper. /reload: still off. **Loot on**: all back.
180. [ ] Reserve an item that isn't from the raid (by its item ID, for
     example in the Loot page search): it's refused with "doesn't drop in
     this raid". Officers: a player's old reserve on such an item no
     longer shows in Reserves or the raid check, and End of night gives
     it no points.
181. [ ] Type /sr rollbar: a sample roll window shows. Drag it somewhere
     else, /reload, then when an officer starts a roll the window shows
     where you left it. MS on the sample doesn't roll. /sr reset puts it
     back near the top.

## v0.18.17 Fresh start and saving the bonus later

182. [ ] After everyone updates: Loot → Points and History are empty
     (except loot-list entries), Reserves show nothing reserved, and points
     don't come back after a while (older games still sending them are
     ignored).
183. [ ] Officer who ran a loot night: don't save the bonus, leave the raid
     group: a box "Bonus not saved: …" shows. Check & save opens the End of
     night list for that raid; Save the bonus gives the points. The next
     day (no raid tonight) the Loot night page still shows it until saved.
184. [ ] Signed up for Thursday's Barrow Deeps or Hyjal (no loot known yet):
     no "reserve" pop-up at login or on raid day. Once an officer loots or
     adds a named item, it comes back.

## v0.18.18 Reserve pop-up once a day

185. [ ] Signed up for a raid this week without reserving: log in, and the
     reserve box shows once (about 40 seconds after logging in). Close it,
     play for an hour, join the raid group, /reload, log out and in again
     on the same day: it doesn't come back. The next day's first login
     shows it again (if you still haven't reserved).

## v0.18.19 Leaving the guild clears its data

186. [ ] Someone whose account has **only one** character in the guild,
     with the addon (not an officer). Remove that character from the guild
     (or they type /gquit) and they stay logged in about 2 minutes: chat
     says "You're no longer in Short Royalty, so its guild data was removed
     from this computer." Their Roster and Raids are empty. Invite them
     back: within a few minutes it fills in again from guildmates.
187. [ ] A character whose account has another character still in the
     guild leaves: nothing is removed (the message doesn't show).

## v0.18.20 No reserve pop-up after the raid

188. [ ] Signed up for a raid today without reserving: log in for the first
     time that day **after** the raid's start time. No "Raid today" box.
     (Before the start, the first login of the day still shows it.)

## v0.18.21 Mandatory and voluntary raids

189. [ ] Officer: in the Calendar's day box, pick **Voluntary** and make a
     raid. Its page shows "Voluntary" next to the time; a member with no
     answer reads "Voluntary: come if you want. Sign up if you're coming."
     Raider-rank members get **no** sign-up pop-up for it, and nobody gets
     a reserve pop-up for it. The raid's ··· menu "Make this raid
     mandatory" brings the pop-ups back (next login). A guildmate on the
     new version sees the same mark within a few minutes.

## v0.18.22 Loot lists for Barrow Deeps, Hyjal Summit and Onyxia

190. [ ] Loot → Reserves on a Barrow Deeps, Hyjal Summit or Onyxia raid:
     the item list is full (Hyjal about 170 items, Barrow about 60,
     Onyxia 27), and items the game can't name yet still show a name and,
     for most, their real icon (not a blank square or a question mark).
     Hovering one shows its slot, such as "One-Hand Fist Weapon". Tell
     Claude about any item that drops but isn't on the list.

## v0.18.23 Soft reserves off for a raid

191. [ ] Officer: on a raid's page, ··· → **Turn soft reserves off for
     this raid**. The line under its title reads "SR off"; a signed-up
     member no longer sees **Reserve loot** there, Loot → Reserves for it
     says "Soft reserves are off for this raid", and nobody gets the
     reserve pop-up for it. On the night, rolls show no SR and End of
     night gives no bonus. ··· → **Turn soft reserves back on** brings
     everything back. A guildmate on the new version sees the change
     within a few minutes.

## v0.18.24 Filter reserves by kind

192. [ ] Loot → Reserves on a Hyjal raid: the menu right of the search box
     lists kinds with counts (e.g. "Rings (5)"). Pick **Rings**: only
     rings show; pick **Mail** and type "head": only mail helms. The menu
     text isn't cut off. Close and reopen the window: the kind stays.
     Tokens are under **Tier tokens** (since v0.19.3).
193. [ ] Open the chat box (Enter), then Shift-click an item on Loot →
     Reserves: its link appears in the chat box (hover it in chat to see
     the item). With the chat box closed, Shift-click opens it with the
     link. Shift-click doesn't change your chosen item. Try one of the new
     Hyjal or Barrow Deeps items too: tell Claude whether it comes out as
     a link or as plain "[Name]" text.

## v0.18.25 Take all is always there

194. [ ] As master looter, click an item in a boss's loot window: the
     popup has **Take all to my bags** (also in a party, and for a
     character without an officer rank). Press it: everything goes to
     your bags. The Loot master window shows **Take all** while the loot
     window is open, and `/sr takeall` does the same. If the entry is
     ever missing, send the `/sr debug` line "Master-loot popup".

## v0.18.28 /sr hardening

195. [ ] Type `/sr`: the window opens. If it doesn't, look in chat for a
     line starting "That command hit an error" or "… also uses /sr", and
     send `/sk debug` (the line "Slash commands (v0.18.28)" says which
     other addon also registered `/sr`).
196. [ ] An officer with this version logs in and waits 4 minutes. Loot →
     Reserves on an Onyxia raid: Netherwind Crown / Dragonstalker's Helm
     reserves are gone from Who reserved what, and those players see the
     reserve reminder again. Before that (or on an older version) the two
     show by name, not "item 16914".

## v0.18.29 Officers change someone's reserve

197. [ ] As an officer, Loot → Reserves: pick an item on the left, then
     click someone's row in Who reserved what → "Change to …": their row
     shows the new item and chat says "… reserve is now …". On their game
     (once it reaches them): a chat line "Name changed your reserves for
     …", and their reserve line reads "changed by Name".
198. [ ] Lock reserves, then click a row → Remove this reserve: the row
     goes, and on Loot night that player's roll no longer counts the item
     as reserved. Try it inside the instance with a second officer
     running the loot: their Loot night shows the change too.
199. [ ] A calendar event with Barrow Deeps and Onyxia (both 1 reserve on
     Loot → Rules): Loot → Reserves reads "1 BARROW + 1 ONYXIA"; reserve
     one item from each (both count), a second Onyxia item is refused
     with "Onyxia's Lair allows 1 reserve".
200. [ ] As an officer, Loot → Points → Change points: open the Character
     menu and type part of a name (no click needed first): the list shrinks
     to the matches; Enter picks the first one. Same for Item, To character
     and To item. Escape closes the menu.
201. [ ] Loot → History → All: the UBRS "Loot list" rows are gone (type an
     item's name in the search box: it's still found). Run a UBRS group as
     master looter: no new "Loot list" rows appear. On a raid night a new
     drop still shows one.
202. [ ] A night with Barrow Deeps and Onyxia: Loot → Reserves shows a
     menu right of the raid menu. Pick Onyxia's Lair: only Onyxia's items
     and their reserves show, the note reads "Onyxia: 0 of 1 reserved";
     reserve one and Reserve this greys out, while Barrow Deeps still
     lets you reserve. A night with one instance has no such menu.

## v0.18.32 The bonus at the lock

203. [ ] On a raid night with reserves, press **Lock reserves**: chat says
     "Reserves locked: +10 added for N player(s) …", Loot → Points shows
     the +10 at once, and a reserver's first roll reads "50 + 10 = 60".
     Unlock: chat says tonight's bonus was taken back off and Points drops
     by 10; lock again: back up by 10 (never 20). Unlock, change a reserve
     to another item, lock: only the new item has +10. An offline
     bench player gets nothing. End of night says "Added at the lock".
     As an officer, change someone's reserve after the lock: the new item
     shows +10 too.
204. [ ] Reserve the same item twice: Who reserved what shows one row
     "<item> ×2" (not two rows), your reserve line reads "×2", and on Loot
     night Start's raid chat line reads "reserved by Name ×2". As an
     officer, click that row: "Change one to …" and "Remove one of the 2"
     each change just one of the two.

## v0.18.33 Zero reserves

205. [ ] Loot → Rules: press − on Onyxia's reserves until it reads 0. On
     an Onyxia raid, Loot → Reserves says "No soft reserves for this raid"
     and Reserve this is greyed out; the raid page has no Reserve loot
     button and nobody gets the reserve pop-up. On a Barrow + Onyxia night,
     Barrow items can still be reserved. Press + to go back to 1.

## v0.18.34 Lowering reserves

206. [ ] Reserve an Onyxia item, then an officer sets Onyxia to 0 on Loot
     → Rules. Within a few seconds chat says "Your reserve on … was taken
     off", Your reserves no longer lists it, and setting Onyxia back to 1
     doesn't bring it back.
207. [ ] Loot → Reserves on Onyxia and Hyjal: no Book:, Codex:, Grimoire
     of or Tome of items; Ancient Cornerstone Grimoire is still there, and
     profession plans too.

## v0.18.35 Ex-members

208. [ ] Raids → Groups for tonight: Quashys Vi (removed from the guild)
     is gone from Available, and the Signed count on the Raids list no
     longer counts them.

## v0.18.36 Raid re-checks

209. [ ] Two officers open the same raid's Groups. One moves someone while
     the other is in combat. Within a few seconds of the fight ending (or
     15 minutes at most) the other sees the move without /reload.
210. [ ] `/sr debug`: "Raid re-checks (v0.18.36)" counts up through the
     evening, and "entries of players no longer in the guild deleted" is
     above 0 after a kicked player's sign-up was there.
211. [ ] After a raid night, only the officer who ran the loot (pressed
     Start, Award or Lock: usually Nuhra) gets the "Bonus not saved" box
     if the bonus isn't saved; the GM, only in the raid, doesn't.

## v0.18.37 Moving a raid

212. [ ] An officer opens a raid's ··· menu → **Move to another day or
     time**, clicks another day, picks a time, **Move here**. The raid
     shows on the new day with "moved from …" under its title, for the
     officer and (within a minute) for a guildmate; the guildmate, signed
     up, gets one chat line "… moved to …". Their sign-up, In / Bench and
     group are unchanged.
213. [ ] A guildmate marked away on the new day sees their answer turn to
     *Can't come* a few seconds after the move arrives.

## v0.18.46 Who was in the raid group

217. [ ] Officer in the raid group at the start time, with a pug or two:
     Raids → Attendance → By raid shows **Online** (signed up and online)
     and **Group** (everyone in the raid group, pugs included). Hover the
     raid: the pugs are named, and people online but not taken are
     counted. `/sr debug` "Attendance raid group" says "yes".
218. [ ] In the people list, **Group** shows yes / Bench / no / – and every
     word reads in full; clicking someone still ticks Bench.
219. [ ] Master looter **inside a raid**: Award a bind-on-pickup item. It
     goes to **your bags** first (Hand out says "In your bags: trade"),
     then the trade with the winner opens. The trade window shows the
     item and the trade finishes. (In UBRS it still goes straight to the
     winner.)
220. [ ] Officer, a roll-out in a raid: the warning, "reserved by" /
     "nobody reserved it", the results and "goes to" lines all show the
     item as a **clickable link** (the results' wording: 238).
221. [ ] Raider, a roll-out: the roll pop-up shows big **Main spec** (gold),
     **Off spec** and **Pass** buttons under the item, every word reads in
     full, and each button rolls (or passes) as before. `/sr rollbar` shows
     the sample to drag.

## v0.19.0 Attendance credit and the bonus (all officers on this version)

222. [ ] A mandatory raid with an officer online at the start: Attendance →
     By raid, hover people. Signed up and online at 20:00 says "credit: yes"
     (also when not invited); a late login, someone not signed up, and
     someone in the raid on another character say "no" and why.
223. [ ] Someone **Tentative** who's in the raid group has credit; someone
     Tentative and online but not invited doesn't.
224. [ ] An officer who logs in after the start: after a few minutes the
     late players still read **Late** for every officer.
225. [ ] Attendance → **Players**: every word and number reads in full;
     "Last 2 months" and "All time" match what By raid shows for one
     player; **Doesn't count** on a raid changes them, and other officers
     see it.
226. [ ] **Lock reserves before the start**: chat says the bonus comes just
     after the start; about 2 minutes in, everyone with credit and a
     reserve has it, once. Locked after the start: at once.
227. [ ] A **voluntary** raid: locking says it adds no bonus, and nobody's
     points change.
228. [ ] A **Guild Bank** character: `/sr officer` works, and a raid they make
     shows for everyone on this version.
229. [ ] `/sr debug`, "Rank changes" line: the Raider and Member rank numbers
     match the guild window, and what you may do (promote, demote) is right.
230. [ ] (Once there are two months of attendance, ~early February.) ~3
     minutes after login an officer gets **Rank changes to look at**; every
     line reads in full; **Open list** shows Attendance → Players with the
     same people under **Next step**. It doesn't come back at the next login.
231. [ ] (Same time.) Click a Raider with *Demote to Member* → **Make Member**
     → **Yes, demote …**. **Unverified:** whether the game lets an addon
     demote. Tell me what chat printed. Press again if Trial Raider is in
     between; they stay listed until they're Member.
232. [ ] **Invite order**: open a real Barrow Deeps or Hyjal raid as an
     officer. Every word and number in the list reads in full. Compare the
     first 20 with who you would pick by hand, and tell me anyone who looks
     wrong with their hover text.
233. [ ] Click a column header, then **Invite order**: the numbered order is
     back. Another raid always opens in invite order.
234. [ ] In the roster planner mark a DPS warrior or druid DPS *Main*, Tank
     *Backup*: they take the "DPS who can tank" spot in a ten.
235. [ ] A new Barrow Deeps raid says **2 x 10** and has Run 1 and Run 2 on
     Groups. **Runs: 2** → One run makes it one group of ten.
236. [ ] **Auto-fill**, move a few people by hand, then **Reset order** →
     Clear and fill in invite order: the groups are as Auto-fill made them,
     and other officers see the same.
237. (v0.19.4: members see the numbered list too, see 244.)

## v0.19.17 No In before the lock, Shamans in the invite order

282. [ ] Raids, as an officer with the tools on, a raid with groups filled
     but **not locked**: the list has no **Raid** column, the figures say
     **Coming** and **Tentative**, and hovering a name says nothing about In
     or Bench. The Groups page still shows who you placed. Lock every run:
     the figures switch to **In** and **Bench**, and the hover says it too.
283. [ ] Click a name in that list: their character opens and nothing about
     the raid changes. Long names have more room; nothing is cut off.
284. [ ] The raid on Monday: Nymo, the only Shaman, is up with the players
     the raid needs (in the first 10 for Barrow Deeps), and the hover says
     "The only Shaman signed up". A raid without a Shaman says "no Shaman"
     in the officers' line above the list.

## v0.19.16 View raid on the sign-up pop-up

281. [ ] A Raider or Trial Raider with a mandatory raid in the next 10 days
     not answered: log in, keep the Short Royalty window closed, and wait
     about 90 seconds for the "Sign up: …" box. Press **View raid**: the
     window opens on Raids with that raid chosen, and the box closes.
     Nothing in the box is cut off, and it isn't answered until you press
     an answer on the page.

## v0.19.15 Lock a raid group

Members need v0.19.15 for this: older versions show the groups at once.

277. [ ] Barrow Deeps with two runs, players in both. A member on v0.19.15
     sees no "You're in" anywhere (Raids, Groups, Assignments, Calendar,
     Overview) and "Not final yet" on Groups. To see it yourself, type
     `/sr officer` (it hides the officer tools; type it again after).
278. [ ] Press **Lock run 1**: within a few seconds that member sees run 1's
     players, and "In run 1, group …" if they're in it. Run 2 still says
     "Not final yet" and the Bench is empty. Lock run 2: everything shows.
279. [ ] With run 1 locked, drag someone out of it and someone else in: it
     works, and members see it within a few seconds. **Auto-fill** and
     **Reset order** only change run 2. **Unlock run 1**: members stop
     seeing it.
280. [ ] Nothing on the lock line is cut off, also for Onyxia and Hyjal.

## v0.19.14 Faster groups

274. [ ] Two officers on v0.19.14, both outside instances, with Raids →
     Groups open on the same raid. One moves a player: the other sees it
     within about a second. One keeps moving people without stopping: the
     other's page keeps up (every 2 seconds or so).
275. [ ] While you're dragging a name, the other officer moves someone: your
     page doesn't change until you let go, then it shows both moves.
276. [ ] Auto-fill and Reset order don't make the game stutter. After a few
     minutes of moving people, `/sr debug` shows no new send errors.

## v0.19.12 A reserved item is for its reservers

Everyone needs v0.19.12 for this: an older version still shows the pop-up to
everybody (their roll just doesn't count if the loot master has v0.19.12).

271. [ ] In a raid group, the loot master presses Start on an item one player
     reserved: only that player gets the roll pop-up. The raid warning says
     "reservers only". Someone else types /roll: greyed out as "Not
     reserved", and the reserver wins even with a lower roll.
272. [ ] Start again and nobody who reserved it rolls: raid chat says "nobody
     who reserved it rolled" and the button reads **Open to all** (Loot
     night and the small Loot master window). Press it: everyone gets the
     pop-up.
273. [ ] Start on an item nobody in the raid reserved: everyone gets the
     pop-up, as before.

## v0.19.11 Only a raid's own drops on its loot list

269. [ ] An officer (loot on) logs in and waits 5 minutes: Loot → History no
     longer lists the UBRS drops under Hyjal Summit (Shadow Prowler's Cloak,
     Devout Belt, …), and Loot → Reserves for Hyjal doesn't either.
     Searching the History for one still finds it, crossed out.
270. [ ] An officer runs UBRS on the evening of a raid: nothing from it shows
     up in the History or on the raid's loot list.

## v0.19.10 Your points first when reserving

268. [ ] Loot → Reserves on a raid where you have points on an item (your
     Priest on Hyjal: Astraea's Promise, 20): the items you have points on
     are at the top, most first, then the rest A–Z. Search and the kind
     menu keep that order. Click **Item**: plain A–Z; **Points**: back.
     "Points" and "Reserved" don't touch. (Set the window to Wide too.)

## v0.19.9 Attendance on raid days, since you joined

264. [ ] Officer, a few minutes after login: `/sr debug` line **Guild log**
     says *asked*, with more than 0 events and joins. (New to the addon: if
     it says 0, send the report.)
265. [ ] Raids → Attendance → **Players**: Durth Durth's raids are only the
     ones since they joined, and hovering them says "Joined the guild …".
     Someone from the start of the guild has the same raids as before, minus
     the ones on other days.
266. [ ] **By raid**: Saturday's Barrow Deeps is faint, the line at the top
     says "doesn't count (not a Monday or Thursday)" and **Doesn't count** is
     lit. Click it off: it counts; click it again: it doesn't. Another officer
     sees the same within a minute.
267. [ ] Log in on a character without officer tools (or type `/sr officer` to
     hide them): the sign-ups say "Listed in invite order." and never
     "Missing: …", also on the hover. Type `/sr officer` again: it's back.

## v0.19.8 A DPS Priest spot in every raid

253. [ ] Raids, a Barrow Deeps raid with healer Priests and a Shadow Priest
     signed up as **DPS**: the Shadow Priest is in the first 10, also when
     other DPS signed up earlier. Hover: "The first 10 need: DPS Priest".
     The first 10 still have every class that could be there.
254. [ ] The same raid without a DPS Priest: the line above the list says
     **Missing: … no DPS Priest** (with one of two: **1 more DPS Priest**),
     and nothing is cut off. Hover it: the rules name the DPS Priest.
255. [ ] Two DPS Priests signed up, Groups → **Auto-fill**: one in Run 1,
     one in Run 2.

## v0.19.8 The Raids and Attendance lists read in full

256. [ ] Raids at **Normal** window width: nothing in either list ends in
     "…": the day and time on the left ("Wed 30 Dec 20:00"), and Status,
     Raid, Role ("Heal"), Rank and Signed ("25 Nov") on the right. Only a
     very long name is shortened to "Mazhoka P.", with the full name on the
     hover. If anything is still cut, send a screenshot.
257. [ ] Hover a name: the role in full ("Signed up as Healer"), the day and
     time they signed up, and "away that day" if they marked it.
258. [ ] Settings → Display → Window width **Wide**, reload: Signed shows the
     day and the time.
259. [ ] A night with two raids reads "Hyjal +1" in the raid list; hover it
     for both names.
260. [ ] Raids → Attendance at **Normal** width, *By raid* and *Totals*: no
     name (a very long one reads "Mazhoka P."), date, raid, result or "23h before" ends in "…",
     and no header touches the one beside it, also with the sort arrow on it
     (click each Totals header).
261. [ ] Hover a row in *Totals*: the full name and "Attendance credit for 5
     of 7 raids (71%)".
262. [ ] Raids page as an officer, at Normal, Wide and Extra wide: the line
     under the raid's title reads in full (date, Mandatory or Voluntary,
     "made by" and the whole name). The **Officers** chips sit just above
     the role menu, touch nothing, and clicking one still changes the raid.
263. [ ] A raid that was **moved**, at Normal, as an officer and as a member:
     "Moved from …" reads in full, on its own line under the date if there's
     no room, clear of **Your answer** and the chips. Send a screenshot if
     the lines look squeezed.

## v0.19.7 Feral druids aren't taken for tanks

250. [ ] A Feral druid who never picked a role signs up: the list shows
     **DPS**, greyed. After picking Tank in the role menu it shows Tank in
     normal text, and the next sign-up is Tank too.
251. [ ] A druid who already shows as Tank picks **DPS** on each raid they
     signed up for: every one changes, for everyone.
252. [ ] Roster → Officers → Tanks: Feral druids nobody has marked aren't
     listed there any more. A player marked DPS: Main, Tank: No who signed up
     as Tank isn't the second tank; the hover says "as DPS (signed up as
     Tank)".

## v0.19.6 Attendance catches up both ways

249. [ ] Two officers: the first is offline during a raid's start that the
     second one records. Next time, the first is online before the second
     logs in. Within about 3 minutes the raid shows under Raids →
     Attendance → By raid for the first officer, without a reload.

## v0.19.5 The first 10 make a whole group

246. [ ] Raids, a Barrow Deeps raid with two groups: the first 10 names have
     one of each class (as far as the sign-ups allow), a tank, a second tank,
     2 healers and 6 DPS. The only Druid and the second tank stand above a
     third healer. Hover: "The first 10 need: …" / "The first 20 need: …".
247. [ ] Hover a DPS who has Tank: Off in the roster planner and got the
     second tank spot: it says so. Set their Tank cell to **No** (Roster →
     Officers): the next main tank takes that spot in the first 10.
248. [ ] Two officers: the first is online. The second changes a planner mark
     while the first is offline, logs out, and logs in again after the first
     is on. Within about 3 minutes the first officer sees the change.

## v0.19.4 Signed up or tentative on the Groups page

242. [ ] Raids → Groups on a raid with sign-ups: every name on
     **Available** and **Bench** shows its role letter and **Signed up**,
     **Tentative** or **Can't come** on the right, signed-up players first,
     and no name or answer is cut off. Drag a name into a group, onto the
     Bench and back: works as before. With two runs the boxes read "Run 1 ·
     Grp 1" in full, and the line above the groups isn't cut off.

243. [ ] **Invite & arrange**: only players shown in the groups get an
     invite, nobody from Bench or Available. With someone on **No group**,
     the line above the groups says they weren't invited.

244. [ ] As a member (or with `/sr officer` off): Raids shows the numbered
     list and the "Missing" line too. Sort by a column, then **Invite
     order**: it's back. No officer buttons show.
245. [ ] Click between a Barrow Deeps and a Hyjal raid: the order and the
     "Missing" line change, and hovering that line starts with that raid's
     own rules. On a night with **both**, buttons above the list switch
     between them; an officer adding Hyjal to a Barrow night gets Hyjal's
     order at once. Nothing is cut off, also after sorting by a column.

## v0.19.3 Tier tokens in the reserves menu

241. [ ] Loot → Reserves on a Hyjal, Barrow or Onyxia raid: open the menu
     right of the search box. **Tier tokens** is under All items with a
     number (Hyjal 9, Barrow 6, Onyxia 3), and every kind down to Other
     shows without scrolling. Pick it: only the Corrupted … of the Warden /
     Sentinel / Harbinger pieces are listed, and the menu text isn't cut
     off.

## v0.19.2 Roll results a line each

238. [ ] Officer, roll out an item **somebody reserved**, with a reserver and
     someone else rolling. When the timer runs out, raid chat gets one line
     per reserver by itself, best first: "SR Roll - 106 (86+20) for [Item]
     by Bob". Nobody else's rolls are listed.
239. [ ] Roll out an item **nobody reserved**: one line per MS roll ("MS Roll
     - 89 for [Item] by Cat"), no OS rolls.
240. [ ] If the lines don't come by themselves: **Next line** on the loot
     window sends them all with one press.

## v0.18.45 Attendance totals add up

216. [ ] Raids → Attendance → Totals: the new **Tentative** and **Can't
     come** columns show, every header reads in full, and on each row
     On time + Late + No-show + Tentative + Can't come = Raids.

## v0.18.44 Officers' changes to raids made by a former officer

215. [ ] A raid that showed **TBD** (and no groups) for you but not for the
     officer who set it up: once you and they are on v0.18.44, within
     about 15 minutes of logging in it shows its instances and groups.
     If it doesn't, send the `/sr debug` line **Raid sync: … last
     reject: …**.

## v0.18.40 Who reserved what by player

214. [ ] Loot → Reserves on a raid with several players' reserves: **Who
     reserved what** lists players A–Z, each player's reserves together,
     the name only on their first row. Scroll so a player's second row is
     at the top: their name shows there, dimmed. Click **Reserve**: rows
     group by item with every name; **Points**: most points first;
     **Name**: back to by player. Nothing is cut off.
