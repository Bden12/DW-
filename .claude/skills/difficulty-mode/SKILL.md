---
name: difficulty-mode
description: Add, retune or unlock a ShardFall difficulty mode (Normal, Hard, Very Hard, Nightmare) or the Overload ladder - the per-mode tables in Tuning, how modes scale enemies, variants, loot, the Gate Siege and the Spire Leviathan, unlock rules and the Mode Stone, bag growth per mode, the Compendium's modes page, tests and the balance readout. Use for "add a fifth mode", "Very Hard is too easy", a new mode-specific boss behaviour, or any change that should differ by mode.
---

# Difficulty modes

Rules: GDD 10 (`docs/gdd/10-difficulty.md`); balance targets in GDD 09 Balance pass.

## Where a mode reaches (all indexed by `Enums.Mode`; `Enums.MODE_NAMES` holds the names)
| Area | Where |
|---|---|
| Enemy level band, HP and damage | `scripts/progression/difficulty.gd`; `Tuning.MODE_ENEMY_HP`, `MODE_ENEMY_DMG` |
| Variant odds (Rare, Elite, Super Elite) | `Affinity.chance(variant, mode)` (`scripts/enemies/affinity.gd`) |
| Loot grade and Prime chance | `Tuning.GRADE_MODE_BONUS`, `PRIME_CHANCE`; chip grade in `LootFactory.random_chip` |
| Gate Siege speed | `GateSiege` (`HARD_SPEED`, `VERY_HARD_SPEED`, `NIGHTMARE_SPEED`) |
| Spire Leviathan pace, mires, pup wind-up | `scripts/enemies/spire_leviathan.gd` (`*_GAP`, `*_MIRES`, `windup_mult`) |
| Sluiceguard room count | `scripts/world/drowned_spire.gd` with its number in `Tuning` (`test_sluice_room.gd` pins it) |
| Unlock rule (each mode after clearing the one before) | `PlayerProgress.mode_unlocked()`; the unlock message in `TestArena` (~line 920) |
| Bag growth | `PlayerProgress.bag_size()` (`Tuning.BAG_PER_MODE` per unlocked mode) |
| Choosing it | the Mode Stone in camp (`GameMenus._modes_page`) |
| The book | Compendium modifiers page (`compendium_pages.gd`, `test_compendium.gd: test_every_mode_has_an_entry`) |
| Endless ladder | `Difficulty.overload_*`, `Tuning.OVERLOAD_*` (GDD 11) |

## Checklist for a new mode
1. Add it to `Enums.Mode` and `MODE_NAMES` (append; never reorder: saves store the int).
2. Extend **every** per-mode array in `Tuning` by one value. `grep -n "MODE\|mode" scripts/core/tuning.gd` lists them.
   An array that is too short fails at runtime only in that mode, so add a unit test that indexes each array
   with the new mode.
3. Mode-specific code paths (`if m == Enums.Mode.NIGHTMARE`): siege speed, the Leviathan, chip grade. Grep for
   the previous top mode (`grep -rn "NIGHTMARE" scripts`) and give each one a value for the new mode.
4. The unlock (normally automatic through `best_mode >= m - 1`) and its message, the Mode Stone row and its lock text.
5. The Compendium entry, the patch notes line, GDD 10's table and the glossary in `docs/gdd/README.md`.
6. **Tests:** copy `tests/unit/test_very_hard.gd` (unlock, tables, siege, Leviathan, bag size).
7. **Checks:** unit tests, then `tools/sh/check.sh --full` (the hook classes difficulty files as needing it), and
   a `balance-pass` in Spire-only form at the new mode to compare with GDD 09's targets.
8. Retuning an existing mode is steps 2–3, 6–7 only. Per CLAUDE.md, a change to balance rules or to which
   mode unlocks what is a "big decision": ask the advisor once with the choice narrowed down.
9. Ship (`verify-and-ship`).

## Lessons
- Very Hard (step 99) and Nightmare (step 106) were each added in one session using this list. The siege and
  Leviathan branches were the ones most often missed.
- Old saves: `best_mode` only grows, so adding a mode never relocks one. Keep it that way.
