# Attendance, rank changes and invitation order: plan (22 Dec 2026)

Source: the officers' Google Doc "Guild-Addon(1)", read 22 Dec 2026.
Checked against v0.18.49. **Status: the owner answered the questions
on 22 Dec; all three steps are built on the working branch (v0.19.0, not
released).**

## The goal

One attendance number that everyone trusts. The same number decides
promotions, demotions and the soft reserve bonus. Invitations follow one
fixed order (composition, rank, sign-up time), so officers don't have to
work it out by hand and nobody can call it unfair.

**Not planned:** automatic rank changes (an officer always presses the
button), exceptions for holidays, correcting one person's credit by hand,
showing members the attendance table, and dragging names up and down in the
sign-up list. The document doesn't ask for any of the first four; the last
is explained in step 3.

## Decided (owner, 22 Dec)

1. **Tentative** and online earns credit **only if they're in the raid**
   (in the raid group). Otherwise no.
2. **Guild Bank** gets full officer powers in the addon.
3. **Voluntary raids** give no bonus points and no attendance credit.
4. Promotions and demotions **wait for two full months** of raids. Raids
   opened on 9 Dec, so the first ones would come in early February.

New Trial Raiders need no special rule. The percentage is out of **all**
mandatory raids in the two months, so someone new reaches 80% after about
seven weeks of full attendance.

## Step 1: attendance

### The rule
Credit for a raid = the raid is mandatory, **and** you were Signed up at
the start, **and** you were online at the start on the character you signed
up with. Tentative and online also counts when you're in the raid group.
Anything else is no credit.

- "At the start" means within the first 2 minutes, as now. The game's guild
  list can lag, so an exact second isn't possible.
- *Late*, *No-show*, *Tentative* and *Can't come* stay visible as the reason
  someone got no credit.
- Being in the raid group without signing up, or being ticked Bench, no
  longer gives credit. A benched player who signed up and was online gets
  it anyway.
- For Tentative, someone's game in that raid group has to see them there: an
  officer's or raid leader's, in the first 15 minutes.
- Your sign-up is frozen at the start. Changing it at 20:05 changes nothing.
- The percentage is per **player**: a raid counts once, whichever of your
  linked characters you signed up with.

### A bug to fix with it
When an officer logs in at 20:06, their game marks everyone online at that
moment as "on time". Merged with another officer's correct record, the
wrong "on time" wins. With all-or-nothing credit that matters. Fix: a game
that didn't see the start can never overrule one that did. If no officer's
game saw the start, the first check within 15 minutes counts, and the raid
is marked "start not seen".

### Raids that shouldn't count
Officers get a **Doesn't count** switch on each recorded raid, shared with
the other officers. It covers a raid called off on the night, test raids,
and raids recorded before voluntary raids existed (10 Dec).

The addon goes by the mandatory setting officers give each raid. It won't
check for Monday, Thursday or 20:00, so a moved raid still counts.

### The table
Raids > Attendance opens on this, one row per player:

```
Name         Rank          Last two months    All time        Next step
Bob          Trial Raider  14 of 17   82%     20 of 31  65%   Promote to Raider
Cat          Raider        12 of 17   71%     25 of 31  81%   Demote to Member
Dan          Raider        15 of 17   88%     28 of 31  90%
```

Both percentages are out of all mandatory raids recorded in that period.
Every column sorts. Hovering a name shows their late, no-show and other
counts. The view per raid stays.

All-time needs one more change: officers' games only pass on the last 90
days to each other. They'll pass on everything saved (up to 200 raids, about
two years), in batches of 30 per login.

### The soft reserve bonus
The bonus goes to everyone with credit for that raid and a reserve they
haven't won, invited or not.

- It's still added when reserves are locked. If they're locked before the
  start, it's added just after the start, once the check is done.
- **What changes for players:** someone who joins late or fills a spot
  without signing up gets no new bonus that night. Today they do.
- If the officer's game has no attendance for the raid, the lock adds
  nothing and says so. End of night can then add it by the old rule (in the
  raid, or online on the bench), after the officer checks the list.
- Voluntary raids, dungeon groups included, add no bonus. Points already
  built up still count there, and winning still resets them.

## Step 2: promotions and demotions

- **Trial Raider at 80% or more:** promote to Raider. Members no longer
  show as ready, which they do today.
- **Raider below 80%:** demote to Member.
- Officer ranks are never judged. A player is judged by their main's rank.
- Both wait for 8 weeks of records and 8 raids.

**Notification.** A small box for every officer rank, without needing
`/sr officer`:

```
Rank changes to look at                               [Open list]  [Later]
Promote Bob to Raider: 14 of 17 raids (82%)
Demote Cat to Member: 12 of 17 raids (71%)
```

It comes up after login, or after a raid once you've left the group, and
never in combat or an instance. Each recommendation shows once per officer.
If it goes away and comes back later, it shows again. The table always
lists the open ones.

**Changing the rank.** *Make Raider* exists. *Make Member* is new and asks
first. The game moves one rank per press, so Raider to Member may take two
presses if Trial Raider sits in between. The game's demote function has no
restriction listed in Forever's files, but like promote it's **untested in
game**. If it refuses, officers use the guild window.

**Guild Bank** joins the officer ranks.

**As built (v0.19.0):** the box closes with an x instead of *Later*, because
each change shows only once anyway. *Make Member* also takes the planner
status Raider off (Backup and Social stay). In the planner a demotion reads
**Low**. Lates and no-shows moved from the table to the tooltip.

## Step 3: invitation order

### The order
1. **Composition.** Players who fill something the raid still needs come
   first. The hardest spot to fill (fewest candidates) is filled first.
2. **Rank**, only for sign-ups made at least 72 hours before the start:
   officers, Raider, Trial Raider, Member.
3. **Sign-up time**, earliest first.

Sign-ups made less than 72 hours before come after the early ones,
whatever the rank, by time only. Tentative comes after everyone signed up.
A raid made less than 72 hours ahead goes by time alone. For a moved raid,
the new start time counts.

### What the raid needs

| | 10-player | 20-player |
|---|---|---|
| Tanks | 1 main tank + 1 DPS who can tank | 2 main tanks |
| Healers | 2 main healers | 4 main healers |
| DPS | 6 | 14 |
| Classes | One of each | One of each, 2 Paladins, a DPS Druid, a DPS Priest |

- Two 10-player groups double this, and classes are spread over both.
  New Barrow Deeps raids start with two groups. Officers can change that.
- Alliance has 8 classes, so "one of each" fits in 10 players.
- Onyxia (40) isn't in the document, so it keeps today's 4 tanks and
  10 healers.
- **Main spec** = the role officers marked *Main* in the roster planner. If
  nothing is marked, the role they signed up as.
- **DPS who can tank** = DPS *Main* and Tank *Backup* in the planner. The
  addon can't know this any other way, so **officers need to fill it in**.
- If nobody fits a spot, a *Backup* for that role is next. If there's none,
  the spot stays open and the page says so: "Missing: 1 healer, no Mage".
- Attendance no longer plays any part here, not even to break ties.

### The Raids page
Officers see the sign-ups in this order, with a number and a line where the
raid is full:

```
#   Name    Status      Raid   Role    Rank          Signed
1   Ann     Signed up   In     Tank    Officer       3 Jan, 18:02
2   Bob     Signed up          Healer  Raider        3 Jan, 19:40
...
20  Cat     Signed up          DPS     Member        4 Jan, 09:15
---------------- raid full ----------------
21  Dan     Signed up          DPS     Raider        8 Jan, 12:00  (late)
```

- Hovering a row says why: "Only Mage signed up", "Raider, signed up early".
- **Invite order** button: puts the list back after sorting by a column.
- **Auto-fill** uses exactly this order. On the Groups page,
  **Reset to invite order** clears the groups and fills them again, after
  asking. That's the undo for moving people by hand.
- The list itself isn't draggable; arranging by hand stays on Groups.
- **Members keep today's list.** The order depends on the planner, which
  only officers can see, so a member's game would show a different order.

**As built (v0.19.0):** the numbers sort everyone who fills a need by rank
and time, then the DPS spots left, then who would wait. Where the raid is
full there's a gold line. The Groups button is called **Reset order**. While
the raid still has room, Auto-fill leaves people Available instead of
benching them.

## Ways to build the order

| Way | For | Against |
|---|---|---|
| **A. One shared order for the list and Auto-fill (suggested)** | The list, the groups and the reasons always agree | Auto-fill's picking part is rewritten |
| B. Points per player (class, rank, time) | Less work | A long wait could outweigh a missing healer, which breaks "in that order" |
| C. Only sort the list; leave Auto-fill alone | Smallest | The list and Auto-fill would disagree |

## Order of work

Each step is its own release, with tests, pictures, README, CHANGELOG and
TESTING entries, and goes out only when the owner says so.

1. **Attendance**: the rule, the bug, Doesn't count, the table, all-time
   sharing, then the reserve bonus.
2. **Rank changes**: Guild Bank, demotions, the box, Make Member.
3. **Invitation order**: the order, the list, Auto-fill, two groups.

**All officers should update on the day step 1 comes out.** An older version
can still send the wrong "on time" marks.

## To check in game

- Step 1: an officer logs in 5 minutes late; latecomers must still get no
  credit. Lock reserves before the start and after it.
- Step 2: Make Member on a willing test character. Does the game allow it?
- Step 3: compare the list with what officers would pick by hand for one
  real Barrow Deeps night, before relying on Auto-fill.

## Notes for the builder

- `Core/Attendance.lua`: a pure `Att.Credit(rec)` → `{ [guid] = true }`
  (`o == "s"` and signed "y", or signed "t" with `gs`; never `gs` alone, not `noSignup` rows, not
  `bench`), used by Totals, Promotion and Reserves. In `rows2` stop raising
  `o` from `gs`; in `AddCheck` stop setting `o` from the group. v0.8.0 group
  records (no `v`): credit = signed "y" and `first <= at`.
- `AddCheck`: `first` marks "s" even after `ON_TIME`. In `merge2`, read
  "s" from a copy with `began > at + ON_TIME` as "l" when the other copy
  began in time (both directions), before `began` is merged. Freeze
  `signed`/`w` after `ON_TIME`, and don't let a late copy's newer `u`
  replace them.
- Doesn't count: optional `nc = { v, u, by }`, newest `u` wins; add to
  `validV2`, `Copy`, `merge2`. Older clients drop it.
- `Promotion.AttendedIn` → `Att.Credit`; `Check` already divides by all
  raids and joins linked characters, so the table can use it with a second
  window. `Totals.pct` (leaves out raids not signed up for) goes; its other
  users are `RaidGroups:Fill` and `CharacterTab`.
- `AttendanceSync.KEEP_DAYS` 90 → everything stored; keep `MAX_ANSWER` 30.
- Bonus: `R:GrantLocked` and `LN:SaveNight` must share one "who gets it"
  function. After a lock before the start, grant at `at + ON_TIME`;
  `R.NewGrants` already prevents paying twice.
- `Compat.GuildDemote` = `C_GuildInfo.Demote(name)` (GuildInfoDocumentation,
  forever branch, checked 22 Dec: no HasRestrictions).
- Officer notice: gate on `Board.IsLeadSelf`, not `OfficerView`; use
  `W.FitBox`.
- `Board.RankTier` gets a separate officer tier; check every `or 3` default
  in `PickOrder` and `AutoFill`.
- New pure module for the order (rows, needs, start → ordered rows with
  reasons and what's missing), used by RaidsTab and `RG.AutoFill`.
