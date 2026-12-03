# Short Royalty design system

The look of the in-game addon. Every value here lives in `UI/Theme.lua`;
this file says why.

**v0.18.0 (3 Dec 2026): the spec sheet.** The owner asked for a redesign
"from scratch … Apple, Ferrari, Lamborghini" (plan and mock-up:
`docs/proposals/v0.18-redesign.md`, `docs/design/v0.18/`). Every screen
reads like a supercar's spec sheet: a few figures set large, everything
else quiet. Two signals: **gold** = chosen, switched on, the one main
button; **red** = needs fixing. The sidebar is **plum glass** from the
crest's pink (the game has no blur: glass by light, with `SetGradient`
textures, a sheen `.tga` and lit 1 px edges), the page carries a fainter
wash of it, and every neutral leans to the same plum (hue 348). Michroma
for titles and figures, Hanken Grotesk for text. No boxes: sections are a
heading and rows between hairlines. The layout below (sidebar, page
header, tabs) is unchanged from v0.6.0.

v0.6.0 (12 Nov 2026) is a calmer redesign the owner
picked from three directions (`docs/design/v0.6-directions.html`: the
sidebar, "B"), inspired by FojjiCore, EllesmereUI and Polestar. Inspiration
only: none of their code, textures, icons or layouts is copied (two are All
Rights Reserved, one is GPL). It keeps the earlier base: true black, the
guild's mascot (a gnome with a pink beard and lit dynamite), Chakra Petch
(replaced by Michroma in v0.18.0).

## Mode
Operate. People open the window to find a person, a crafter or a number in
a few seconds. Familiar patterns (a sidebar, tabs, lists, switches) stay
familiar; the brand lives in colour, type and a few precise details.

## Layout
- **Window** 960 × 600 (shrinks to fit small screens). **Sidebar** 184 on
  the left: crest and name, the sections **Guild** (Overview, Roster,
  Character), **Crafting** (Find a crafter, Professions) and **Games**
  (Short Words, v0.7.0), then Settings,
  and the sync status at the bottom (dot, "Synced", guild and who's online,
  or "Update: … is out").
- **Page header** 64: the page title (Michroma 19, uppercase) and **one
  sentence** saying what the page is for. The close button on its right.
- **Page tabs** (Professions: Guild / Recipes / Cooldowns; Settings:
  General / Advanced) sit under the header: plain text, accent underline.
  A page has one row of tabs at most; a new feature gets a tab or a sidebar
  line, never another row of buttons.
- **Flight box** (v0.7.2, Short Words on flight paths): 320 × 56 near the
  top of the screen (`SIZES.flightBox`, `flightBoxY`), black with an accent
  edge, the Short Words icon, two lines, one Play button and a close.
- **Content** 744 wide at Normal width (`Theme.SIZES.contentW`). Two
  columns of sections on the Overview and Settings, under the Overview's
  spec figures.

Why: the old top row of tabs was full, and Professions' own views looked
exactly like its filter chips. Two levels (sidebar, page tabs) look
different, and the sidebar has room for Levelling or Raids when they return.

## Less at once
- **Hide until needed.** Names (who doesn't have the addon), explanations,
  rank, version, data age and specialisations live in tooltips. Recipe
  tooltips show three of our lines (who can make it, what it needs, a
  Shift hint); the full item, skill-up colours, where to learn and the
  click hints appear while **Shift** is held (`W.RecipeTip`, redrawn on
  `MODIFIER_STATE_CHANGED`).
- **Only what's wrong.** "Needs a look" lists only problems; "All good"
  otherwise.
- **Quiet actions.** Per-row actions (Whisper, Grats, Ask for latest) are
  quiet text links; one filled button per page at most.
- **Options menus.** Rarely changed toggles go in a small ··· menu
  (Roster: Group alts, Copy).

## Colour roles
| Role | Value | Used for | Never for |
|---|---|---|---|
| void | `#080506` at 97 % | window ground (lacquer: near-black with a trace of plum) | |
| glassTop / glassMid / glassBottom | `#301925` / `#190B13` / `#0B0507` | the sidebar's glass, top to bottom (`Main.SideGlass`) | anything outside the sidebar |
| glassPage | `#150A10` | the page's wash, fading to the ground by 62 % of the height (`Main.PageGlass`) | |
| glassLight / glassTint | `#FFF0F7` / `#ED76B3`, always with an alpha (`Theme.ALPHA`) | sheen (8 %, page 3 %), lit edges (7 %), hovered sidebar item (5 %) / the right edge (22 % fading down), the chosen sidebar item (16 % fading right), the glow at the bottom (7 %) | |
| surface / raised / pressed | `#120C0F` / `#1D1619` / `#040203` | menus, fields, the chosen row / hover / press | |
| rule / line / lineStrong | `#211B1E` / `#2D272A` / `#3D3539` | hairlines between rows and around figures / dividers / control edges and the line under a section heading | boxes around everything |
| text / dim / faint | `#F4F1F2` / `#92898D` / `#5D5559` | names and numbers / labels and sentences / hints, disabled, group labels | |
| **accent** | gold `#EBBD51` (default), the beard's pink `#F06BB0` or the player's class colour | where you are (sidebar mark and icon, tab underline, focused search), what you picked (a chip's edge and text, the chosen row's left mark, switches, ticks), the one filled button, one key figure | warnings, decoration |
| onAccent | `#140C01` (dark ink) or white, whichever has more contrast (`Theme.InkOn`) | text on an accent fill | |
| **spark** | red `#E9483D` (orange before v0.18.0) | needs fixing: old data, missing enchants, an update, errors, the reminder bars | anything else |
| good / bad | `#4CC38A` / `#E5484D` | synced, online, attuned, ready, shared / not attuned | |
| wordHit / wordNear / wordMiss | `#3F8F57` / `#B8962E` / `#943636` | Short Words tiles and keys: right place / elsewhere in the word / not in it (red since v0.7.1, the guild asked; all darker than good/bad so white letters read) | anything else |
| wordHitCB / wordNearCB / wordMissCB | `#D9711F` / `#3B82C4` / `#3A3A40` | the same, with **Colour-blind colours** on (toggle under the Short Words keyboard): orange / blue / grey, which most colour-blind players can tell apart | anything else |

The accent is one colour (v0.6.0; before, gold meant "where you are" and
pink "what you picked", so three bright colours competed). The UI never
names gold or the beard pink directly (`tests/design_spec.lua` enforces
it): `Theme.SetAccent` sets the accent from Settings and repaints
accent-painted textures at once. Class colours and item-quality colours are
the game's and are left alone. Gradients only in the glass
(`Theme.Gradient`, which falls back to a flat colour if `SetGradient`
fails); no shadows; depth is the glass and a tone step.

## Type
- **Display: Michroma** (SIL OFL, bundled, v0.18.0), a wide, squared face,
  uppercase: the page title (19), the sidebar name (11, two lines), the
  spec figures (40 on the Overview, 30 elsewhere) and their suffix (15).
  Never for names or player text (no Cyrillic or CJK). Section headings are
  **not** display any more: they're the body face's SemiBold, 13, sentence
  case.
- **Body: Hanken Grotesk** Regular and SemiBold (SIL OFL, bundled, v0.18.0
  default; static cuts at weights 400 and 600 from the variable font),
  **Inter** or the game's **Arial Narrow** (Settings → Font, after a
  reload), via `Media/Fonts.xml` font families with Blizzard's Korean and
  Chinese fallbacks. Hanken has no Cyrillic, so Russian uses Arial Narrow.
  Inter is wider, so each size is a point smaller (`Theme.INTER_SIZE`).
  Sizes: 11 / 12 / 13 / 15 / 20; nothing under 11.
- **Buttons** are SemiBold 11 in capitals (`W.Caps`; not when the text
  carries `|` escapes); quiet links stay in sentence case. WoW has no
  letter-spacing, so capitals are kept to short words.

## Space and size
4-point scale: 2, 4, 8, 12, 16, 20, 32. 16 margins. Sidebar items 30, page
tabs 30, list rows 22, section rows 28, setting rows 42 (name and a
sentence), spec figures 92 (Overview) or 76, controls 24 (20 inside rows),
the primary button's cut corner 9, switches 28 × 16, every
click area at least 24. Numbers right-aligned; a missing value is a dim
dash.

## Components
Sidebar item (icon, label; chosen: pink wash, lit top edge, accent mark
and icon, SemiBold label; hover: a faint light), page tabs, ghost button
(outline, capitals), primary button (accent fill, bottom-right corner cut:
body, right strip and a `cut` triangle), quiet link (dim, accent on hover),
chip (accent edge and text when picked, no fill), switch (accent when on), slider,
colour swatches, check box, menu, options menu (···), search box, list
(quiet header, sort arrow on the sorted column only), **section** (`W.Card`: a SemiBold heading over rows between hairlines, no
panel; clickable rows get a chevron; bars are 3 px segments),
**spec figures** (`W.StatStrip`: large Michroma figures, captions under
them, hairlines above and below, thin separators; `"mid"` = 24 px inside a
page, the Raids line-up), **head figures** (`W.HeadFigures`, v0.18.0 step
2: up to three 24 px figures on the right of a page's head from
`module:HeadFigures()`; the page sentence stops before them; they replace
count lines, never repeat them), **settings card** (rows with a name, a sentence and a
control), block (Character sections), sheet. Every list and panel has an
empty sentence that says why and what to do; lists show loading bars;
errors are counted at the bottom of the sidebar.

## Motion
AnimationGroups only; quadratic ease-out. Window in 180 ms (fade + 97 →
100 % scale), out 120 ms; pages appear at once; row hover fades in 80 ms
and vanishes at once; menus 150 ms from their button; sync ring 400 ms, at
most every 8 s. **Reduce motion** turns everything off.

## Textures
`tools/textures.js` draws them; all power-of-two `.tga`: crest 64, the six
sidebar icons 32 (white outlines, tinted), pill 32 (switch track), arrow,
chevron, close, dot, star 16, ring 32; `cut` 16 (the primary button's
corner) and `sheen` 256 (white with an alpha slope across the top-left
third and a faint streak, laid over the glass).
