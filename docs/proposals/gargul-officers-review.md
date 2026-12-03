# How the officers use Gargul: review and plan (3 Dec 2026)

Source: the officers' document "How I use Gargul" (Nuhra, 25 Nov, 9
screenshots from a TBC raid, Gargul 8.1.1), plus this ask from the owner:

> once we roll out an item we need it to say
> player 1 rolls 100 + 20 = 120
> player 2 rolls 90 + 40 = 130
> where the first number is the actual roll and the second number is the
> bonus points

**Status (3 Dec):** the owner answered the questions below (1 MS only,
2 yes, 3 OK, 4 "whatever you suggest": all rolls best first, top 10 then
"and N more", "+ 0" shown, 5 yes, 6 yes). **Step 1 is built as v0.17.0**
(not released). Then the owner asked for the rest ("Can you build it all
please."): **steps 2, 3a and 3b are built in the same version**; the addon
uses master loot when the game says you are the master looter and the
trade helper otherwise, so the master loot test decides nothing in advance.
Not built: giving to "a player" from a quality rule (item rules can).
Everything needs the in-game test (TESTING 108–118). It extends
"Replacing Gargul" in `loot-addon-plan.md`. As always we take features
only, written from scratch, never Gargul's code or art.

## What they do in Gargul, and where Short Royalty stands

| Gargul step (officers' doc) | Short Royalty today | Gap |
|---|---|---|
| Import soft reserves after getting master loot; a list of players with their SR counts | Reserves live in the addon already (Loot page → Reserves; officers lock them). No import needed | none |
| "Reserved by X" on item tooltips (also in AtlasLoot) | Built in v0.9.0 (`Tooltip.ReserveText`, on every item tooltip, so AtlasLoot too) | none |
| Alt-click an item to roll it out | Loot night: pick the item from tonight's drops | Alt-click from bags, the loot window and chat links |
| Start with a timer (10 s); raid warning "You have 10 seconds to roll on [item] - /roll for MS or /roll 99 for OS" | "Post" prefills one raid chat line; no timer | Timer, Start/Stop, MS/OS note, raid warning |
| Raiders get a small roll window: MS / OS / Pass and a countdown bar | nothing | Roll window (needs addon messages inside the raid) |
| Roll list: Player, Roll, Type (MS/OS), "[2]" when someone rolls twice | Roll list with Roll, Points, Total; only 1–100 rolls count; a second roll is silently dropped | OS rolls (1–99), Type column, [2] marks |
| Priority: MS + SR, then MS, then OS + SR, then OS | A reserver beats a non-reserver; total = roll + points | The MS/OS tiers |
| Award; the item is traded to the winner automatically; out of range → "I tried to trade you X but you were not in range"; if the winner opens the trade, the item goes in and the trade is accepted | Award records the win and prefills "X goes to Y (total)" | Handing the item over (see "What the game allows") |
| Disenchant: asks who the disenchanter is once per raid, then trades them the item | nothing | Disenchanter |
| Loot rules: greens and some items round-robin (RR), some items to SELF; item rules beat quality rules | nothing | Loot rules (master loot only) |
| History: raid dates, item, winner, SR/MS/OS, roll list on hover, search, Export | History page shows the points ledger (wins included) | Per-night loot history with the rolls, search, Copy |

## The new roll announcement (owner's ask)

After the roll timer ends (or the officer presses Stop), **Post results**
puts the rolls in raid chat, best first, in the guild's order (MS + SR,
MS, OS + SR, OS):

```
Stormrage Cover: Bob rolls 90 + 40 = 130 (MS, SR) · Cat rolls 100 + 20 = 120 (MS, SR) · Dan rolls 85 + 0 = 85 (MS)
```

Proposed details (questions 1 and 4 below):
- First number = the actual /roll, second = the player's bonus points for
  that item, then the total. Someone without points shows `85 + 0 = 85` so
  every line reads the same.
- Sorted by tier, then total, then more points (the existing tie rule).
- A chat message holds 255 characters, about 6 rolls. Longer lists go out
  as several messages.
- Award then says: `Stormrage Cover goes to Bob: 90 + 40 = 130 (MS, SR).`

## What the game allows (checked in Forever's API files, 3 Dec)

- **`SendChatMessage` has restrictions** in Forever. Today we prefill the
  chat box and the officer presses Enter. The plan is to send straight
  away when the officer clicks the button, and keep prefilling as the
  fallback if the game refuses. Unverified, so the first build checks it
  and `/sr debug` reports the result. With prefilling, several messages
  mean several Enter presses. Raid chat is also locked during boss fights
  (chat lockdown), so roll-outs happen between pulls, the same as now.
- **Raid warning** (`/rw`) needs raid lead or assist. Same sending rule.
- **`RandomRoll`** (the raiders' MS / OS buttons) has no restriction
  listed: fine.
- **`C_SecureTransfer.AcceptTrade` has restrictions.** An addon can't
  accept a trade by itself, so the officer must still click Accept. We can
  open the trade (`InitiateTrade`), put the item in, and show "this is
  Bob's Stormrage Cover". The officer's click finishes it. That is safer
  anyway.
- **Range:** `CheckInteractDistance` exists (no restriction listed), so
  "Bob isn't in trade range" can be shown. Whispering Bob uses the same
  chat rule as above.
- **Master loot:** the loot methods are still in the game (Freeforall,
  Roundrobin, Masterlooter, Group, Personal), but `SetLootMethod` has
  restrictions. `GiveMasterLoot` isn't in the new API files (an older
  function that may still be there). **Still the gate:** an officer must
  try "Master Looter" from the party leader's portrait menu, even in a
  5-player dungeon, and send `/sr debug` (the "Loot method" line). Raids
  open 9 Dec, so test this before then.

## Proposed steps (each tested in a real raid before the next)

**Step 1: roll-outs the officers' way (no gate; could be ready for 9 Dec).**
- Loot night: **Start** (timer, default 10 s, officers can change it),
  **Stop**, **Clear**, and an editable note ("/roll for MS, /roll 99 for
  OS"). Start posts the raid warning (falls back to raid chat), Stop posts
  the results line above.
- Rolls 1–100 = MS, 1–99 = OS. Anything else is shown greyed as "odd roll"
  and doesn't count. The four tiers in `Reserves.Rank`.
- A second roll shows as `Name [2]` and doesn't count (question 3).
- Alt-click an item in bags, in the loot window or in a chat link →
  Loot night opens with that item selected (officers only, Loot night
  only).
- Every Award saves the roll list with the win. **Loot history** gets a
  list of nights with search, and hovering a win shows its rolls. **Copy**
  gives plain text for Discord or a sheet (question 5).
- Size: medium. Fully testable outside a raid with a stubbed game, plus a
  5-player dungeon run.

**Step 2: the roll window for raiders.**
When the officer presses Start, raiders with the addon get a small bar:
the item, MS, OS, Pass, a countdown. MS = `/roll`, OS = `/roll 1-99`.
Pass only hides the bar. Needs one short addon message on the RAID channel.
Our rule pauses sync inside instances, so this would be the one allowed
exception: tiny, only from the officer running the roll, never in combat or
chat lockdown. Raiders without the addon just /roll as usual. Medium.

**Step 3a (if master loot works): hand out from the loot window.**
Award gives the item via master loot. A disenchanter is asked once per
night (from raiders who have Enchanting, with their skill). Loot rules:
quality (e.g. green and lower → round-robin, blue and higher → me) and
named items (to me / round-robin / disenchanter / a player). Item rules
beat quality rules. Medium–large.

**Step 3b (if master loot doesn't work): trade helper.**
A "still to hand out" list after each Award. When the winner (or the
officer) opens a trade, the item goes in. The officer clicks Accept (the
game requires that). A "not in range" note. Disenchanter the same way.
Medium.

Still in the old plan, unchanged: the buff check, the loot council.
Gargul's "+1" column (wins tonight) isn't needed: points already reset on
a win. Say if the officers want it shown anyway.

## Questions for the owner / officers

1. **Bonus points on OS rolls:** do a reserver's points also count when
   they roll OS (`/roll 99`), or only on MS? (Suggest: MS only. On OS the
   reserve still lifts them above OS rolls without one.)
2. **Points reset** when a reserver wins the item on an OS roll: yes,
   as with an MS win? (Suggest: yes, they got the item.)
3. **Rolling twice:** the first roll counts and the second shows as [2].
   OK? (Gargul shows both and leaves it to the officer.)
4. **Results in chat:** everyone who rolled, or only the top 5? Show
   `+ 0 = 85` for people without points, or just `85`?
5. **Export:** the owner said no spreadsheets for attendance (15 Nov). Is
   a Copy button (plain text to paste anywhere) fine for loot history?
6. **Master loot test** before 9 Dec (see above): who can do it?
