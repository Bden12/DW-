# 10 · Difficulty

## Story modes (as in the original)
| Mode | Unlock | Enemy level | Changes |
|---|---|---|---|
| **Normal** | Start | Zone band (e.g. 1–40 across the game) | Base drops. No Mythic |
| **Hard** | Beat the final boss (the Zenith Sovereign) on Normal | Your level +8 | Hidden rooms, Beta shops, Mythic drops, Prime 1.5%, new enemy mixes |
| **Very Hard** | Beat the final boss on Hard | Your level +12 | More hidden rooms, Gamma chips drop, Prime 3% |
| **Nightmare** | Beat the final boss on Very Hard | Your level +16 | Hits ×2.8, Prime 5%, faster siege and Leviathan, harsher floor traps |

**The mode chain (step 341, plan row R4-26, owner's pick: full campaign first):** the modes open only from the Zenith Sovereign, master of the Orrery Citadel (region 4): its fall on Normal opens Hard, on Hard Very Hard, on Very Hard Nightmare (`PlayerProgress.unlock_after_master`, called from its death branch in `TestArena`; the banner, Hard's shop tier and the bag's growth in `TestArena.announce_mode_unlock`). Clearing the Spire, or any other dungeon, opens nothing. The opened modes are saved (`modes_unlocked`, only grows). **Old saves are grandfathered:** a save with no `modes_unlocked` is seeded once on load from the old rule (each mode after a Spire Leviathan clear on the one before), so nobody loses a mode or bag slots they had; from then on the list is written every save and only the Sovereign grows it. The Distortion Engine needs both the mode open and that dungeon cleared on the mode before (`dungeon_mode_cleared`).

Switching mode happens at the hub. Your progress (level, tech, gear, records) is shared across modes, and the story doesn't need replaying to switch.

**Level scaling (step 276, owner's call)**: Normal and the harder modes work differently.
- **Normal is fixed.** Every zone keeps its band. Packs stand at its floor and ambush rooms scale to you within it, so you outgrow old regions.
- **Hard and up follow you, in every region:** enemies stand at **your level +8 / +12 / +16** (Hard / Very Hard / Nightmare; `Tuning.MODE_LEVEL_LEAD`), with no top, past Lv 99 too. They never go below the zone's floor for the mode (the band moved up one band width per mode: the Spire's 18, the Crucible's 53 on Hard). Elites, mini-bosses and bosses keep their extra levels on top. So the regions can be played in any order on Hard.
- **Locked on arrival:** the level is read when the region is built (`entry_level` on the field, dungeon, rooms, events and siege), so a level-up during the trip changes nothing until the next one. Gate Sieges scale too. XP, shards and gold follow the enemy's level.

**Best weapon and armor grade by mode (step 276, owner's call)**: Normal **Gamma**, Hard **Delta**, Very Hard **Epsilon**, Nightmare **Zeta** with a 5% chance of **Omega** (`Tuning.MODE_TOP_GRADE`, `OMEGA_CHANCE`; [07](07-loot.md#grade-of-a-drop)). Walking into Hard in Gamma gear is meant to push you to the Forge, rerolls, chips and perks. Lab schematics still craft Delta on any mode.

First numbers (step 276, from the damage formula: Longblade and Bark Plate with no chips, perks, trees or crits; not yet a Hard playtest). Hits to kill a Gristlehop / an Elite one: Lv 15 on Normal 4 / 23; Lv 18 on Hard in Beta 11 / 61 (7 / 41 before); Lv 55 on Hard in Gamma 14 / 85, in Delta 11 / 65 (4 / 18 in the Spire before); Lv 75 on Nightmare in Epsilon 19 / 116. If Elites feel like sponges, lower `MODE_ENEMY_HP` first, not the level lead.

### In the slice (as built)
- The Drowned Spire's band is 3–17 (step 209; was 1–15), so its floor is 18 on Hard, 33 on Very Hard and 48 on Nightmare. Saltmere Flats is 3–8 on Normal (was 1–6).
- **Region levels by mode** (steps 201, 209): a region can move its whole bands up by a per-mode number of levels (`RegionDef.level_bonus`, one value per mode; floor and top move together, so widths and mode shifts are unchanged). Gloamfen is +6 on every mode (`Tuning.GLOAMFEN_LEVEL_BONUS`): Normal field 22–27 and Blightroot Hollow 22–36 (bosses on top), Hard floors 28 and 37, and so on up the ladder; the Blight Siege keeps its plain band (16–21 on Normal). See GDD 09 "Balance pass (step 201)" and "Levels (step 209)".
- **Unlock:** beating the Zenith Sovereign on Normal opens Hard at the **Mode Stone** in camp (step 341; before it, the Spire Leviathan did, and saves from then keep what it opened). Switching rebuilds the Spire for the new mode. Level, tech, gear and records are shared.
- **Hard changes:** enemies (bosses and summons included) have **×1.6 HP and ×1.6 damage** (step 31, `Tuning.MODE_ENEMY_HP` / `MODE_ENEMY_DMG`; Very Hard ×2.2, provisional; rewards unchanged), variant odds 6% / 1.5% / 0.2%, one extra enemy in every wave (rotating Hexlantern, Stormwing, Rustcarapace, Mirebulb; bosses untouched), Prime 1.5%, Mythic drops possible, loot grade +1 (up to Delta), the **hidden Elite room** behind a cracked wall in the chest room, and **harsher floor hazards** (step 26: dead windows −20%, damage +50%, three extra hazard cells in the Spire; [14 rule 7](14-hazards.md#rules-every-hazard-follows)).
- **Bosses** (step 388): from Hard up every boss gains an extra telegraphed attack and waits less between moves (×0.75 / ×0.6 / ×0.5); the attack comes more often and strikes once / twice / three times in a row. Warnings never shorten. Table and list: [GDD 18](18-bosses.md#hards-extra-attack-step-388).
- **Second floors** (step 427): from Hard up, a stair opens under a dungeon when its boss falls. So far under the Drowned Spire ([GDD 09](09-world-dungeons.md) "Second floors").
- **Glass gear** (step 169): chips and gear perks with a real downside start dropping on Hard (8% of chips and of gear perks; 12% Very Hard, 16% Nightmare). Normal drops none, but the Blightwell's early corruption can twist any perk into a glass one. See GDD 06.
- **Shops** stock one tier higher once Hard is open: Beta chips at the Chip Shop, Gamma and Delta weapons and armor at the Arms Dealer and Armory, and Epsilon there once Very Hard is open (a gamble on rarity since step 731, same odds on every mode). Neither goes past Epsilon, whatever modes are open (steps 737 and 739, owner; it was Gamma since step 197; `Tuning.SHOP_TOP_GRADE`), and the Curio Trader ends at Gamma; Zeta and up come only from drops.
- **Very Hard** (P1) opens after the Sovereign falls on Hard (the Leviathan before step 341): ×2.2 HP and damage, Prime 3%, grade +2, siege walkers ×1.35, a quicker Leviathan with six mires. **Nightmare** (step 106) opens after Very Hard: ×2.8, Prime 5%, grade +3, variants 8%/2.5%/0.5%, affinity 28%, walkers ×1.5, boss gaps ×0.5 with eight mires, trap dead windows ×0.7 and hits ×1.75. First balance pass: GDD 09 "Balance pass (step 390)"; Elites and Super Elites hit at ×0.8 of the mode's damage there.

## Distorted dungeons (Hard and higher)
A camp device distorts a cleared dungeon: a shown, rerollable set of modifiers and curses, more Super Elites, boss twists, better rewards and Aether Cores. It sits beside Overload as a second way to raise the stakes, and works on Hard, Very Hard and Nightmare. Rules, modifier list and rewards: [GDD 22](22-builds.md#distorted-dungeons-challenge-system).

## Overload (endgame, endless; built, step 400)
**Opens** when the Zenith Sovereign falls on Nightmare (PLAN-region4 D7; saved as `overload_open`, seeded for older saves from a Nightmare clear of the Orrery Citadel). It is not a story mode: at the **Mode Stone** you pick a dungeon you have cleared (region 4's four each on their own) and a level **N** (1, 2, 3 …). The next build of that dungeon is **Nightmare with the level on top**; the field and your story mode stay as they are. One run per arming, like a Distorted dungeon, and the two can't be combined.

You can arm up to **5 levels past your best clear in any dungeon** (`Tuning.OVERLOAD_REACH`): the ladder has no end, but it is climbed.

| Per Overload level N | Formula |
|---|---|
| Enemy HP | × 1.18^N |
| Enemy damage | × 1.10^N |
| Floor hazards' share of max HP | × 1.10^N, at most ×2 (from N 8; HP gear can't offset them) |
| XP | × (1 + 0.12·N) |
| Shards / gold | × (1 + 0.15·N) |
| Legendary / Mythic weight | × (1 + 0.04·N) |
| Omega, for a drop worth it | 5% + 0.5% · N (cap 20%); Zeta stays the best grade otherwise |
| Elite / Super Elite odds | +0.125% / +0.08% per N (cap 7.5% / 5%) |
| Blightseeds | +0.25% per N (cap 25%, [11](11-endgame.md)) |

- **Base: Nightmare** (step 400; it was Very Hard on paper, from before Nightmare existed). On Very Hard, level 1 would have been easier than the mode that opens it.
- **The best level is kept per dungeon** (`kills["overload_best_<dungeon>"]`). A run parked with a Gate Disk keeps its level, across a quit too.
- The **first clear of a dungeon at 5, 10 and 15** pays a guaranteed Mythic (`Tuning.OVERLOAD_CACHES`), straight into the bag (step 458, owner; were 25, 50 and 100). A save already past one is paid at its next new best there.
- **Rewards follow the enemy's own level**, so a field kill beside an Overload dungeon pays as always.
- **In code:** `OverloadLadder` (the rules and `of(node)`, which tells anything standing in a dungeon its level), `Difficulty.overload_*`, `DungeonBase.overload`, `Enemy.overload` (set before `setup`), `TestArena.arm_overload`, `GameMenus._overload_page`. Checks: `tests/unit/test_step400.gd`, `tools/overload_check.gd`.
- **Not built:** item level for affix rolls (+N; drops have no item level yet), cosmetic and title rewards, Overload clears as requirements for Mythic-stage forms and corruption. **Ceiling** (step 431, [09](09-world-dungeons.md)): about level 4 for a strong Nightmare build, 11 for a finished Omega one, 11-14 for the best.

Example: Overload 10 → enemy HP ×5.2, damage ×2.6, XP ×2.2, shards ×2.5.

