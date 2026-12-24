---
name: difficulty-mode
description: Add, retune or unlock an EvoShard difficulty mode (Normal to Nightmare) or the Overload ladder: per-mode Tuning tables, enemy/loot/boss scaling, unlock rules, bag growth. Use for a new mode, "Very Hard is too easy", or anything that should differ by mode.
---

# Difficulty modes

Rules: GDD 10 (`docs/gdd/10-difficulty.md`); balance targets in GDD 09 Balance pass.

## Where a mode reaches (all indexed by `Enums.Mode`; `Enums.MODE_NAMES` holds the names)
| Area | Where |
|---|---|
| Enemy level, HP and damage | `scripts/progression/difficulty.gd`; `Tuning.MODE_LEVEL_LEAD` (step 276: Hard and up = your level as the region was built + the lead, never under the moved band floor; pass a zone's `entry_level`, never 1), `MODE_ENEMY_HP`, `MODE_ENEMY_DMG` |
| A region's levels by mode (steps 201, 209) | `RegionDef.level_bonus` → `field_band_for(m)` / `dungeon_band_for(m)`, applied in `TestArena.build_field` / `build_dungeon`; `Tuning.GLOAMFEN_LEVEL_BONUS`. It moves the whole band (floor and top), so the width and `mode_shift` (width × mode) stay the same; never move only one end, which changes the width and so every other mode's shift. Region 1 has no bonus: its bands are `DrownedSpire.ZONE_MIN/MAX` and `SaltmereFlats.ZONE_BAND` (3–17 and 3–8 since step 209), which the mode menu and Compendium read |
| Variant odds (Rare, Elite, Super Elite) | `Affinity.chance(variant, mode)` (`scripts/enemies/affinity.gd`) |
| Loot grade and Prime chance | `Tuning.GRADE_MODE_BONUS`, `MODE_TOP_GRADE` (best grade per mode), `OMEGA_CHANCE`, `PRIME_CHANCE`; chip grade in `LootFactory.random_chip` |
| Gate Siege speed | `GateSiege` (`HARD_SPEED`, `VERY_HARD_SPEED`, `NIGHTMARE_SPEED`) |
| Spire Leviathan pace, mires, pup wind-up | `scripts/enemies/spire_leviathan.gd` (`*_GAP`, `*_MIRES`, `windup_mult`) |
| Sluiceguard room count | `scripts/world/drowned_spire.gd` with its number in `Tuning` (`test_sluice_room.gd` pins it) |
| Unlock rule (the mode chain, step 341: the Zenith Sovereign on the mode before) | `PlayerProgress.modes_unlocked` (saved), `mode_unlocked()`, `unlock_after_master()` from the Sovereign's death branch; `TestArena.announce_mode_unlock` (banner, shops, bag); old saves seeded by `seed_modes_from_records` in `SaveService.from_dict`; Distortion: `dungeon_mode_cleared()` |
| Bag growth | `PlayerProgress.bag_size()` (`Tuning.BAG_PER_MODE` per unlocked mode) |
| Choosing it | the Mode Stone in camp (`GameMenus._modes_page`) |
| The book | Compendium modifiers page (`compendium_pages.gd`, `test_compendium.gd: test_every_mode_has_an_entry`) |
| Endless ladder (step 400, GDD 10) | `OverloadLadder`, `Difficulty.overload_*`, `Tuning.OVERLOAD_*`; `DungeonBase.overload` → `Enemy.overload`, set **before** `setup` at every spawn (summons, reboots and reinforcements copy it); hazards find it with `OverloadLadder.of(self)`; check with `tools/overload_check.gd`. Aether Faults (step 401, GDD 11) run on the same levels: `scripts/fault/`, `Tuning.FAULT_*`, `tools/fault_check.gd` |

## Checklist for a new mode
1. Add it to `Enums.Mode` and `MODE_NAMES` (append; never reorder: saves store the int).
2. Extend **every** per-mode array in `Tuning` by one value. `grep -n "MODE\|mode" scripts/core/tuning.gd` lists them.
   An array that is too short fails at runtime only in that mode, so add a unit test that indexes each array
   with the new mode.
3. Mode-specific code paths (`if m == Enums.Mode.NIGHTMARE`): siege speed, the Leviathan, chip grade. Grep for
   the previous top mode (`grep -rn "NIGHTMARE" scripts`) and give each one a value for the new mode.
4. The unlock (automatic: the Sovereign on the mode before opens it via `unlock_after_master`) and its message, the Mode Stone row and its lock text.
5. The Compendium entry, the patch notes line, GDD 10's table and the glossary in `docs/gdd/README.md`.
6. **Tests:** copy `tests/unit/test_very_hard.gd` (unlock, tables, siege, Leviathan, bag size).
7. **Checks:** unit tests, then `tools/sh/check.sh --late` (its Hard phase; `--split` if field or Spire files changed too: `tools/sh/scope.py`), and
   a `balance-pass` in Spire-only form at the new mode to compare with GDD 09's targets.
8. Retuning an existing mode is steps 2–3, 6–7 only. Per AGENTS.md, a change to balance rules or to which
   mode unlocks what is a "big decision": ask the advisor once with the choice narrowed down.
9. Ship (`verify-and-ship`).

## Lessons
- Very Hard (step 99) and Nightmare (step 106) were each added in one session using this list. The siege and
  Leviathan branches were the ones most often missed.
- Old saves: `modes_unlocked` only grows, so adding a mode never relocks one. Keep it that way. It is always written,
  even empty: a missing key means "older than step 341" and reseeds from the Spire rule (step 341's trap).
- Tests that need a mode open call `p.unlock_after_master(m - 1)`, not `record_clear` (that opens nothing since step 341).
