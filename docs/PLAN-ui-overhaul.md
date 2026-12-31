# UI overhaul: menus and item cards (design step 685)

**Status: waiting for the owner to pick a direction. Nothing in the game has changed.**
The owner's ask: "the menus and item cards all overhauled and given a really high quality triple AAA treatment".
The earlier `docs/PLAN-ui-polish.md` (done) was about missing information, not the look.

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

## Build steps (direction A; B or C are about one step longer)
1. Look foundation (`UiStyle`, `UiIcon`): typeface, colours, rarity pips, grade mark.
2. Item art: a tool that renders each weapon; emblems for armor, relics, chips.
3. The item card (`GearItem.sections` → header art, big number, two columns, scroll).
4. Bag and equipment screens in the new layout (`menu_screen.gd`, `game_menus.gd`). The biggest step.
5. Forge and shops.
6. The rest: pause menu, options, quest log, shrines, Compendium, title options; fit pass at every size.

Not in scope: the HUD, the passive tree and ascendancy pages.
