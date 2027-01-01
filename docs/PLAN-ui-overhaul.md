# UI overhaul: menus and item cards (design step 685)

**Status: the owner picked (step 685 -> 686). Building.** Their words, passed on by the front desk:
"I want A for the item cards. C for the Bag. And C for the forge".
The owner's ask: "the menus and item cards all overhauled and given a really high quality triple AAA treatment".
The earlier `docs/PLAN-ui-polish.md` (done) was about missing information, not the look.

## How A and C fit together (the builder's picks; the owner can change them)
- **Item card = A**, everywhere a piece of gear is focused (bag, pickers, shops, Forge). Wide (two columns) and narrow forms.
- **Bag = C**: creature and gear slots left, the list in two columns right. **Equipment and the weapon / armor pickers use it too**
  (same creature and slots). "Full card" puts A's card over the creature while the list stays live.
- **Forge = C**: creature left, one panel right. Presentation only: no change to costs, choices or confirms.
- **Not named, unchanged until asked:** shops (layout), pause menu, options, quest log, shrines, Compendium, title.
- The new typeface is used by the new card and the C pages only, never through `UiStyle.font()`.

## Build prompts (one step each; claim it per `session-sync`; merge when verified)
1. **Card (step 686, done).** The big picture is drawn live (`gear_art.gd`; row thumbnails come with step 2), Rajdhani
   (`assets/ui/fonts/`), `scripts/ui/gear_card.gd` shown by `MenuScreen` for gear entries. Keep everything today's card says:
   LOCKED reason, every comparison line, mastery text, granted spell, Deep perk, Pure-cut, NEW / FAV / LOADOUT.
2. **C bag (step 688, done).** A custom two-column Container that keeps `_list` flat (`get_child(i)` is `_entries[i]`); four-way movement past
   headers; check button clashes (D-pad right = Reactions today, Y = sort, LB/RB = page); creature preview of the focused
   weapon, debounced, restored on leaving; slots are display only. One column if two don't fit at Larger.
3. **C forge (step 689, done).** The Forge pages in the same layout; chosen fodder amber + tick + a word; confirms stay.
4. **Ask** about the unnamed screens, with real renders.

Every step: renders of the full bag, `ascend_card`, a locked piece, armor and a Common piece at Normal, `TEXT_SIZE=2` and
once at 1280x720; unit tests; the bot run `python3 tools/sh/scope.py` names. Mockups: `art/ui-overhaul/*.jpg`, `mock.py`.

## What is wrong today (`art/ui-overhaul/0-today.jpg`)
- Items are tiny line icons, though 21 weapon models exist and look different by grade.
- A card is one size of text: ATK, sell price and perks weigh the same; a top card hides its powers and masteries below the fold.
- A Common and a Mythic card have the same shape; grade is only a Greek word in the name.
- A full bag is a long column of near-identical icons, and large parts of the panel are empty.

## Directions (mockups, not the game)
| | Idea | Good | Costs |
|---|---|---|---|
| **A Showcase** (recommended) | The picked item huge in the middle, slim list left, numbers right; full screen | Biggest "wow"; list navigation stays; the longest card fits in one view at normal text | 11 items on screen; the bag's right column scrolls (or opens the full card) |
| **B Collector cards** | Bag as a tile grid; each card a framed object, frame richer by rarity | About 25 items on screen, best for sorting | Needs grid (four-way) navigation; the longest card scrolls even at normal text |
| **C Character first** | Creature large over the camp with gear slots round it; list in two columns | Shows what you wear; previews on your creature | Item art small; full card is one more press |

## Shared by all three
- A real typeface: Rajdhani (OFL) for headings and numbers, Inter (OFL) or today's font for body text.
- Weapon art rendered from the game's models. Armor (12 families), relics and chips have no models: emblems have to be drawn
  (the ones in the mockups are placeholders).
- Rarity: pip count + word + colour. Grade: Greek letter + seven notches + word. Colour is never the only signal.
- Forge fodder is picked in amber with a tick, not red. Red stays danger and Mythic (no change to the rarity colours).
- No standing rule changes. GDD 16 "each menu is a single panel in three parts" would be rewritten for A or C.
- Large text: A's card scrolls with a "MORE" mark (checked in the mockup at 130%; the builder checks every page at all sizes, `menu-fit`).

## The other screens (decided)
The owner saw the sheets (`art/ui-overhaul/1-…` to `4-…`, mockups with placeholder words and numbers) and said
"use all your picks". One remark from the front desk's note: they might have swapped the Evolution Shrine to
before-and-after, so show the current form small beside the new one if it fits cheaply.

4. **Pause, Mode Stone, quest log (step 690, done).** Paper pages: creature (Shardkeeper on the quest log) left, one list right.
5. **Shops (step 693, done).** Keeper standing left, stock list, the item card of the focused piece.
6. **Evolution Shrine (step 694, done).** The focused form huge, the current one small beside it, the forms along the bottom.
7. **Options, title too (step 691, done).** Tabs over wide rows with a help panel (`scripts/ui/options_view.gd`, `tab_strip.gd`). No
   setting added or removed; the title bot's row count must be kept right (`settings-option`).
8. **Compendium (step 692, done).** Big model for creature pages, a wide reading page for text, the shared tab strip
   (GDD 16 "The Compendium").
