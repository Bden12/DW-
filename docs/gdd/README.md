# Game Design Document

Title: **EvoShard**. Setting: **the Aether Frontier** ([01-vision.md](01-vision.md)).

This is an original action RPG that pays homage to the loop and feel of a mid-2000s creature action RPG. You play as a creature, level weapon techs by using them, evolve permanently, gear up with chips, disks and armor, and push through ambush-filled dungeons from a high camera. Every name, creature, place and asset here is original. Only general mechanics are carried over.

All numbers in this doc are **starting values for tuning**. They live in data files (`data/*.tres`), not in code.

| # | Section |
|---|---------|
| 01 | [Vision & pillars](01-vision.md) |
| 02 | [Creatures & evolution](02-creatures-evolution.md) |
| 03 | [Stats, resistances & combat](03-stats-combat.md) |
| 04 | [Weapons & tech levels](04-weapons-tech.md) |
| 05 | [MP spells](05-spells.md) |
| 06 | [Equipment & items](06-equipment-items.md) |
| 07 | [Loot](07-loot.md) |
| 08 | [Enemies & variants](08-enemies-variants.md) |
| 09 | [World, dungeons & camera](09-world-dungeons.md) |
| 10 | [Difficulty](10-difficulty.md) |
| 11 | [Endgame systems](11-endgame.md) (built: full corruption, the Aether Faults with nine Wardens, the weekly Fault, run codes and records; the "Not built" list is there) |
| 12 | [Co-op notes](12-coop.md) |
| 13 | [Vertical slice content & backlog](13-slice-backlog.md) |
| 14 | [Floor hazards & dungeon themes](14-hazards.md) |
| 15 | [Title screen & main menu](15-title-screen.md) |
| 16 | [In-game UI: HUD and menus](16-ui.md) |
| 17 | [Phase 2: enemies that fight like a team](17-phase-2.md) (plan and build order, steps 33+; region 2's route as built) |
| 18 | [Bosses: what makes them worth fighting](18-bosses.md) (research, rules for every boss, the Spire Leviathan rebuilt in step 44, the Knellborn of the second floors in steps 427-445) |
| 19 | [Gate Siege: winning the dungeon's door](19-gate-siege.md) (built: a lane-defence event that unlocks each dungeon) |
| 20 | [The Lantern Deep: delving to the next region](20-the-deep.md) (look approved, step 402; first trip playable, step 404; generated caves, step 408; Marrow's shop, step 409; the Deep Chart, step 413; three biomes and their hazards, step 422; the Lode Warden and its hall, step 435; the Drowned Gate, step 441; the endless Deep and its fourth biome, step 446; the colossus caves, step 474: a dark mine behind a lantern beetle; optional depths 1-12, then endless) |
| 21 | [Polish: region 1 finished](21-polish.md) (built: readability, camp, environment, music, VFX, onboarding and goals) |
| 22 | [Builds: making choices matter](22-builds.md) (built: triggers and statuses, % chips, weapon perks, two relic slots, form trees and ascendancy, element trees, Distorted dungeons; plan in [PLAN-builds](../PLAN-builds.md)) |
| 23 | [The Long Wager](23-long-wager.md) (first playable built: endless arena waves, a modifier pick after each, cash out or risk the whole pot) |
| 24 | [Challenge Runs](24-challenge-runs.md) (built, step 545: title-screen runs with their own save, a speedrun clock with splits, twelve rules that mix, a record book) |

What comes next and in what order: [the roadmap](../ROADMAP.md).

## Glossary
- **Tech**: a per-weapon-type mastery number from 0 to about 3000. Using a weapon type raises its tech.
- **Grade**: a weapon's tier within its family: Alpha, Beta, Gamma, Delta, Epsilon, Zeta, Omega.
- **Rarity**: the loot quality of a drop: Common, Rare, Epic, Legendary, Mythic.
- **Variant**: an enemy spawn rank: Normal, Rare, Elite, Super Elite.
- **Aether shards**: currency that drops from every enemy, spent at the Shardkeeper (the keeper NPC).
- **Mode**: a story difficulty: Normal, Hard, Very Hard or Nightmare, each opened by the Zenith Sovereign falling on the one before (before step 341: the Spire Leviathan; old saves keep what they had) (GDD 10). **Overload N** is the endless endgame ladder: a cleared dungeon or second floor on Nightmare with N levels on top, armed at the Mode Stone.
- **Relic**: a held item tied to a weapon type that adds an effect (a wave, an echo, a chain arc); challenge goals award most of them (GDD 06).
- **Weapon Parts**: from dismantling weapons, spent on Prime upgrades (GDD 06).
- **Prime Heart**: dropped by a main boss on its first kill, then whenever its part is broken, for Prime levels +3, +6, +8 and +10 and an Imprint (GDD 06).
- **Sapstones**: from a won Gate Siege, spent on Forge rerolls and the Blightwell's Stir (GDD 06, 19).
- **Favourites**: up to four weapons marked to cycle with the swap key (GDD 03).
- **Compendium**: the in-game reference book; its Check-up says what your save has waiting, its Endgame section holds the road to a finished weapon and what each activity pays (GDD 16).
- **Bestiary**: the Compendium's enemy pages: kills per kind, a model viewer, and three lore lines opened by kills (GDD 16).
- **Keystone / notable**: the big passive-tree nodes. A notable is a strong node on the way; a keystone changes a rule and carries a trade-off (GDD 22).
- **Ascendancy**: a form's extra sub-tree, filled with points from boss and dungeon feats (GDD 22).
- **Reaction**: two statuses meeting on a target to make a bigger effect, with a cue on the body (GDD 22).
- **Distorted / distortion value**: a cleared dungeon rerolled with modifiers and curses from the camp device; the distortion value is the summed difficulty that scales its rewards (GDD 22, GDD 10).
- **Aether Core**: an element's rare boss drop, the material of the element trees (GDD 22).
- **Glass gear**: Hard-and-up chips and perks with a bigger upside and extra damage taken (GDD 06).
- **Trigger chip**: a chip that holds one rule ("on crit, ...") instead of a stat; weapon and armor lists differ (GDD 06, 22).
- **Region**: a field plus a dungeon, listed in the Realm Portal (`RegionDef`): Saltmere Flats + the Drowned Spire, then Gloamfen + Blightroot Hollow, then the Aetherworks Grounds + the Crucible, then the Skyreach Isles + three sanctums and the Orrery Citadel (GDD 09, 17).
- **Starhook / Sunlens**: region 4's two tools: the Starhook (won in the field's trial) zips, chains and pulls along star anchors; the Sunlens (won from the Sun sanctum) aims a sun beam, reflects off mirrors and shows hidden anchors (GDD 09, 14).
- **Royal / seal**: the three Royal Celestials (Solarch, Lunarch, Astrarch) each guard a sanctum and drop a seal; all three seals open the Orrery Citadel (GDD 18).
- **Zenith Sovereign**: the master of the Orrery Citadel, last boss before endgame; it borrows the Royals' moves on rotation, and its fall opens the next mode (GDD 18, 10).
- **Boss arena standard / opening / topple**: the rule that a boss's room has its own hazard from the start, still live while the boss can be hit (an opening), at half pace when it is knocked down (a topple) (GDD 18).
- **Boss move kit**: boss moves as reusable `BossMove` pieces, so one boss can borrow another's (GDD 18).
- **Bloom Idol / causeway**: Gloamfen's three idols, each behind a jump course; lighting all three raises the causeway to the Hollow's gate (GDD 09).
- **Blight Siege**: region 2's Gate Siege, with a flooding lane, burrowing columns and latching leeches (GDD 09, 19).
- **Poison / Bind**: region 2's statuses: a damage-over-time from spores and pools; being rooted in place for 1.5 s by roots and Rootstalkers (GDD 14).
- **Puzzle kit**: valves, bloom plates and rot bulbs with vine walls, the Hollow's small puzzles (GDD 14).
- **Jump course**: pads over a fall pool, sized by the real jump arc, with a landing marker (GDD 09).
- **Dungeon event**: a rolled mini-event in a dungeon alcove, like a field event (GDD 09).
- **Boss unique**: a relic only one boss or mini-boss drops, with a small chance and pity (GDD 06).
- **Masterwork (Mk)**: Forge upgrades of any piece, Mk 1-10 (GDD 06).
- **Blightseed**: a boss drop spent at the Blightwell to corrupt a piece fully: it may ascend or shatter (GDD 11).
- **Ascended / implicit**: a piece that took a power and a mythic name from a Blightseed, and is closed to the Forge; the power is its implicit (GDD 11).
- **Unique (of a Mythic)**: one of the same powers at half strength, on every Mythic drop (GDD 07).
- **Faultglass / Aetherforged**: pay from timed Faults of tier 6+, and the Mythic five of them raise by 25% (GDD 11).
- **Pure Cut / Pure-cut**: pay from timed Faults of tier 9+, and the Mythic it sets to its top rolls (GDD 11).
- **Prime Imprint**: using up a Prime weapon to make another of its type Prime (GDD 06).
- **Long Wager / Wagermarks / stake**: the endless arena gamble, its currency, and the extra pay a modifier adds to later waves (GDD 23).
- **Weekly Fault / run code**: one Fault a week that is the same for everyone, and the line that shares your result (GDD 11).
- **Delta chip / chip level**: the top chip grade, raised +1 to +5 with attempts from timed Faults (GDD 06).
- **Special socket**: a Surge, Spark or Tempered chip slot that Zeta and Omega gear can drop with (GDD 06).
- **Second floor / Knellborn / Bell Shard**: from Hard, a level under each region's main dungeon, the boss that ends it, and its core ([PLAN-knellborn](../PLAN-knellborn.md)).
- **The Hush / Glimmerwick / lampstead**: the Deep's living dark, the beetle whose lamp holds it back, and the rest stop that ends a trip (GDD 20).
- **Deep gear / light bearer**: seven pieces found only in the Deep, whose own light holds the Hush off for 4 s in all; the creatures that carry lamps into the Lode Warden's hall (GDD 20).
- **Boss Mythic / boss power / mark**: Mythic gear only one boss drops, its fixed power in the perk slot, and the piece you hunt (GDD 06, 07).
- **Deepglass / glowmoss**: the Deep's pay, spent at Marrow's, and the feed a trip costs (GDD 20).
- **Cast**: the weapon type of staves and wands (GDD 04, [PLAN-new-forms](../PLAN-new-forms.md)).
- **Aether Fault / Fault Key / Warden**: the timed endgame run, the tier it lets you open, and the boss that ends it (GDD 11).
- **Challenge Run / burden / split**: a run from the title screen with its own save, rules and clock; the summed weight of its rules; a timed point on the way to its finish line (GDD 24).
- **Mastery perk**: a weapon-family perk, unlocked by tech or rolled on a drop (GDD 06 Weapon perks).
