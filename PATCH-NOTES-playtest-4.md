# ShardFall: Playtest 4 Patch Notes

Every note from the fourth playtest (menus and the Skyreach Isles' Dawn Sanctum) is addressed.

## Enemies and bosses
- **The Solarch hits much harder.** Every blow does 1.8× its old damage. As a share of your max HP on Normal:
  - **Corona Beam:** 26% → 46%.
  - **Sunfall Pounce:** 29% → 52%.
  - **Glare** (caught out of the shade): 22% → 39%.
  - **Molten ring:** 5% → 10% per tick.
- **Shorter gaps between its attacks:** 1.2 / 1.1 / 0.9 s → 0.78 / 0.72 / 0.59 s across the three phases. Every warning
  still lasts as long as before, so each attack stays readable.
- **A busier sun-court:** the Dawn Sanctum's own hazards now run during the fight.
  - **Floor flares:** 2 in phase 1, 4 in phase 2, 6 in phase 3 (were 0 / 2 / 3). They never reach a pillar's shade.
  - **Sunbeams:** new beams bounce off the court's mirrors, 1 in phase 2 and 2 in phase 3. They pause during Glare.
  - **Rest:** every court hazard pauses while the Solarch roars or is toppled.
  - **Warnings are easier to see:** the pale court floor used to hide most of the red warning marks, the boss's beam lines
    included. They now show clearly.

## Field and dungeons
- **Finding the way after the Starhook:** once you win the Starhook trial, a trail of blue-white star glyphs leads from the
  trial isle, through the hub, to the foot of the Dawn Sanctum's hook chain.
  - **Direction:** a wave of light runs along the trail toward the chain.
  - **Gone once used:** the trail disappears the first time you use the Dawn Sanctum's door.
  - **Goal:** a new "Follow the Stars" goal (100 shards) appears in the ledger.
  - **Aurelle:** she tells you where to go until you reach the sanctum.
- **Sundials look like sundials:** each one is now a round white-stone dial with 12 hour marks and a tall angled gnomon.
  - **Progress:** while your beam rests on a dial, its shadow turns toward the target mark.
  - **Locked:** when the shadow arrives, the dial locks with a blue-white glow, a lit mark and a chime.
  - **Room solved:** light floods the room, a pillar of light rises over the gate that opened for about 8 s, and a line
    says which gate opened and where.
  - **Unsolved:** dials stay plain stone.
  - **Orrery Citadel:** its dials get the new look and chime too.

## Items and menus
- **The pause menu is split in two:** it opens on a short Menu page: Equipment (where the cursor starts), Resume,
  Compendium, Controls, Save game, Quit to title and New game.
  - **Equipment:** holds every build page: weapon, armor, relics, spells, socket chips, quick slots, stats, the bag, marking,
    the loot filter, components, and the Passive and Element trees.
  - **Trees:** from the pause menu you can view them; buying, giving up and respeccing still happen at the Shardkeeper.
  - **Back:** it now returns you to the row you came from.
- **Sorting with headers:** the bag's sort cycles through Rarity, Type and Newest, and every list is grouped under headers
  with an icon, a name and a count. The cursor and marking skip the headers.
  - **Type:** groups by weapon family, then armor slot and family (e.g. "Longsword", then "Lance"). Within a group it sorts
    by rarity, best first, then grade.
  - **Rarity:** groups by rarity, then type.
  - **Newest:** your 10 latest items, then "Older".
  - **Chips:** they sort by Type or Grade.
  - **Relics and components:** they have fixed groups.
- **Marking keeps your place:** marking an item to sell or dismantle no longer throws the cursor back to the top. The list
  stays scrolled where it was.
  - **After marking: stay / move down:** "Move down" steps to the next item you can mark, so you can tap down a column.
  - **Running total:** the top row shows how many items are marked and their gold and shards.
  - **Unmark all:** clears every mark at once.
- **The loot filter is one rule:** gear has to match both the rarity row and the grade row. A row left unset means Any,
  and both unset turns the filter off. Before, either row matching was enough, so setting a grade made the filter take
  more, not less.
  - **The rule in plain words:** the filter page opens with it, e.g. "Common–Rare, any grade · 4 IN BAG", and each
    row's card gives the full sentence.
  - **Never touched:** relics, Primes, chips, keys, quest items, and locked, equipped or shop-bought gear.

## UI and accessibility
- **The Compendium fits:** tables no longer run off the right edge under the scroll bar, at any window size.
- **Tables:** Stats, Status effects, Modifiers, Weapons and Enemies each open on an "At a glance" table (name, your value,
  what it does), with the worked example underneath. Every table now has a header row, and Elite traits and Reactions
  read as tables too.
- **Weapon icons:** all eight weapon types have their own icon, in the bag headers and on the HUD (four used to show the
  wrong one).

## Fixes
- **No running footsteps in the air:** footsteps stop while you're airborne, from a jump, a Starhook pull or a knock-up.
  Stepping off a ledge still makes a sound for the first 0.12 s of the fall, and the landing plays its sound once. Jumping
  enemies are fixed too.
