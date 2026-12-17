# Builds plan: triggers, statuses, trees, ascendancy, element trees, Distorted dungeons

**Status (17 Dec 2026): planned (step 147).** Design and every decision: [GDD 22](gdd/22-builds.md).
Each row below is one fresh session: `lean-session` + `session-sync` first, claim the next free step number
(write "plan row B<n>" in the claim), then the skill named. **Model:** big = one `advisor` call on the design
(CLAUDE.md); light/medium = none. Merge each verified step to `main` before a row that depends on it.
Update the Status column as rows merge.

Order: foundations first (owner's choice): research → shared language → items → trees → the rest → endgame.

| Row | Step | What | Skill(s) | Model | Checks | Depends on | Status |
|---|---|---|---|---|---|---|---|
| B0 | | **Fix the Cast relics.** Hex Echo and Hunter's Lens never turn on (`RelicDef.active_for` needs a CAST weapon). Quick fix: make them fire on spells until B5 moves them to the universal slot. Unit test | `item-economy` | light | unit | none | **Done** (step 151) |
| B1 | | **Research**: passive trees and ascendancy (Path of Exile, Last Epoch, Grim Dawn, Torchlight Infinite), status reactions (Genshin elemental reactions, Divinity OS2 surfaces), dungeon modifiers and curses (PoE maps, Diablo IV Nightmare Dungeons, Hades Heat). Output: tree size and node mix, reaction list, modifier and curse list, reward curves, a written addendum to GDD 22 | `research` | big | none | none | done (step 148): passive trees, reactions, Distorted modifiers and curses (GDD 22 Research) |
| B2 | done (step 150) | **Shared language**: a `BuildEvents` bus on the player (the triggers in GDD 22), a condition/effect data format every piece uses, a default status per weapon family, element infusion → status, the first four reactions with on-body cues, Compendium page. Unit tests per trigger and reaction | `enemy-kind` (statuses), `ui-feature` (cues), `sfx` | big | unit + `--smoke` | B1 | |
| B3 | done (step 152) | **Chips rework**: % stat chips, trigger chips (weapon vs armor lists), fusion recipes at the Shardkeeper, save conversion of old chips and affixes (to % and triggers), affixes to % | `item-economy` | big (saves) | unit + `--full` | B2 | |
| B4 | done (step 154) | **Weapon perks**: mastery perks per family unlocked by tech (pick active), rolled perk on dropped weapons (`ArmorPerks` pattern), gear page and Compendium | `item-economy`, `weapon-family`, `ui-feature` | medium | unit + `--smoke` | B2 | **Done** (step 154) |
| B5 | | **Relics**: remove `auto_relic`, slot 1 type-locked + slot 2 universal (opens after the first Leviathan clear), per-favourite slot-1 memory, 3-4 slot-1 relics per type as trade-offs, the first universal trigger relics, reward relics re-pointed, save field with default | `item-economy`, `ui-feature` | medium | unit + `--smoke` | B2 | **Done** (step 153) |
| B6 | | **Passive tree framework**: data format, a tree page in camp (GDD 16), shards buy nodes with climbing costs, ~70% shard refund, respec item, Shardkeeper stat buying retired with a refund on load, earlier forms' trees stay active; node prices set provisionally from measured shard income per run (`balance-pass` tools), B15 retunes | `ui-feature`, `item-economy` | big (saves, new system) | unit + `--full` | B2, B1 | **Framework done** (step 158): data format, list page at the Shardkeeper, climbing costs, 70% refund, respec stone, stat buying retired; a small Cindrel test tree. The radial map view and real content are B7 |
| B7 | | **Tree content and ascendancy**: Cindrel, Pyrefang and Magmaul trees; Pyrefang and Magmaul ascendancy sub-trees (8-12 nodes) with points from boss and dungeon feats; signature traits and the pick-1-of-3 minor trait at the Evolution Shrine | `ui-feature` | big | unit + `--full` | B6 | **Part 1 done** (step 164): the three 35-node trees. Ascendancy sub-trees, signature traits and the minor-trait pick remain |
| B8 | | **Spells from gear**: utility spells (Guard Up, Quickstep, Root Snare, Purge + new) on Sage boards, relics and drops; granted while equipped | `item-economy`, `sfx` | medium | unit + `--smoke` | B2 | done, step 155 (relic grants wait for B5's universal relics) |
| B9 | done (step 160) | **Prime choices**: two family-specific effects at +3 / +6 / +10, switchable at the Forge for a fee; existing Primes keep their effect as one of the options | `weapon-family`, `item-economy` | medium | unit + `--smoke` | B2 |  **Done** (step 160): `PrimeEffects`, `GearItem.prime_choice`, Forge switch (fee in `Tuning.PRIME_SWITCH_FEE`), GDD 22 Prime, GDD 06. |
| B10 | done (step 165) | **Targeting**: Forge reroll of one perk or affix (Sapstones / components), targeted goal chests, a rotating themed vendor | `item-economy` | medium | unit + `--smoke` | B3, B4 | **Done** (step 165): `Reroll`, `BuildTargets`, Forge pages, `Shop.curio`, `GearItem.rerolls`, `PlayerProgress.curio_visit/curio_sold`, `Tuning` "Ways to work toward a build"; GDD 06, 22. |
| B11 | done (step 169) | **Trade-offs**: glass chips and perks from Hard; early corruption at the Forge (reroll / twist, never shatter) | `item-economy`, `difficulty-mode` | medium | unit + `--smoke` | B3, B4 | **Done** (step 169): `GlassPerks`, `ChipDef.glass`, `Corruption`, `GearItem.warped`, `Equipment.glass_taken`, `Tuning` "GLASS_*" / "CORRUPT_*", Forge > Corrupt an item; GDD 06, 07, 10, 22. |
| B12 | | **Catch-up tech**: ×1.5 for types below your best until half of it; `Tuning` numbers; GDD 04 | `item-economy` | light | unit | none | done, step 159 |
| B13 | step 161 | **Distorted dungeons** (B13a): camp device, Hard+ only, modifiers and player curses from B1, more Super Elites (boss room too), reward scaling, Aether Core drops | `dungeon`, `difficulty-mode`, `enemy-kind` | big | unit + `--full` | B1 | done, step 161 (GDD 22 "Built"; B13b below) |
| B13b | | **Distorted dungeons 2**: boss twists (phase 2 arena from the start, a move from another phase), hazard spread / mixed hazard sets, darkness, reshuffled waves, a roaming Rampager, the lasting Weaken curse; add rows to `Distortion.MODS` | `dungeon`, `enemy-kind` | medium | unit + `--full` | B13, 138 | step 166: all but the Matriarch twists built (GDD 22 "Built"); Matriarch twists = B13c |
| B13c | | **Distorted dungeons 3**: the Gloam Matriarch's boss twists (phase 2 arena from the start, a move from another phase); set `boss_twists: true` for `blightroot_hollow` in `Distortion.DUNGEONS` and hook `GloamMatriarch.twist` like `SpireLeviathan.twist` | `dungeon`, `enemy-kind` | small | unit + `--full` | B13b, 138 merged | |
| B14 | | **Element trees**: five trees, one primary (complete) + one secondary (tier 1), shards + Aether Cores, effects with real spectacle (VFX, sound) | `ui-feature`, `sfx`, `creature-animation` | big | unit + `--full` | B2, B6, B13 | |
| B15 | | **Economy and balance pass**: shard income vs every sink (trees, respec, rerolls, element trees, fusion), build variety check, GDD 09 targets | `balance-pass`, `item-economy` | big (balance) | balance runs | B3-B14 | |
| B16 | | **Docs sync**: README, ROADMAP, GDD 03-07 and 11 updated to the new systems | `docs-sync` | light | unit | B15 | |

## Notes
- B0 and B12 are independent and cheap; any session can take them at any time.
- Saves: B3, B5, B6 and B7 add save fields. Every new field is read with a default, and old saves convert
  rather than lose anything (GDD 22 Old saves).
- Every new effect plays its sound from the animation moment it belongs to (`Sfx.play`), and every on-body
  status cue has a shape or icon, not only a colour (GDD 16).
- B14 depends on B13 only for the Aether Core source; the trees can be built first behind a debug grant if needed.
