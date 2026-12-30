---
name: region
description: Plan and build a whole new EvoShard region end to end (field, dungeon, regulars, boss, hazards, portal, saves, balance, docs), one step per session. Use for "add region 2", a new realm in the portal, or planning a multi-step region.
---

# New region

A region is too big for one session. Plan it as **steps**, one self-contained task each, in the
order below, each merged to `main` when verified. Each step: fresh session, `lean-session` and
`session-sync` first, claim the next free step number, then the task skill. Write a `handoff`
note when a step is left half done. Design lives in GDD 09 (Field areas, Dungeon design), 08
(cast), 14 (hazards), 17 (encounters), 18 (bosses); region 2 is built (plan and notes in `docs/PLAN-region2.md`, the route in GDD 17 F; GDD 20 is the Lantern Deep).

## 0. Design (one session, light on code)
- Write the region's page or section first: id, name, level band, theme, tint palette, the
  elements (hazard set, enemy affinities), the story reason, the cast (10-12 regular kinds, 2-3
  new), the boss concept and its break part. Reuse over new: only kinds the loop needs.
- Pick the hazard set from GDD 14 (or add one with its checklist); name the 3-4 hazards.
- Use the advisor once, here, if the design is new in kind. Never again for the routine steps.

## 1. Order of steps
| # | Step | Skill | Check |
|---|---|---|---|
| 1 | New enemy kinds: profiles, moves, models, sounds | `enemy-kind`, `creature-model`, `creature-animation`, `sfx` | unit + `anim_sheet`, `hitbox_audit` 0 |
| 2 | Hazard set built and in the gallery | `dungeon` step 3, GDD 14 | `render.sh hazard_gallery` |
| 3 | Field area: map, packs, events, gate, waystone | `field-area` | `check.sh --smoke` |
| 4 | Portal entry | `portal-entry.md` | `--smoke` |
| 5 | Dungeon: map, rooms, hazards, dressing, secrets | `dungeon` | `--region <key> --at dungeon` |
| 6 | Boss: GDD 18 loop, phases, break part | `enemy-kind`, `dungeon` | `--region <key> --at <boss>` (a row in `tests/smoke_bosses.gd`), then `--at dungeon` once |
| 7 | Balance pass | `balance-pass` | table + 3 runs |
| 8 | Docs, trailer shot, perf | `verify-and-ship`, `benchmark` | unit; bench counts |

Steps 1-3 can run in parallel sessions (different folders); 5-6 need 3-4; 7 needs everything.
The table's # and the plan's rows are **not** git step numbers. A prompt for a new session says "take the next free step number from `tools/sh/branches.sh`; name the plan row", never a fixed number.

## Anchors (step 302: region 4 framework)
- A region with several dungeons: `RegionDef.dungeons: Array[DungeonDef]` (`dungeon_def.gd`: `key` = the bot's `--at` name `sun|moon|star|citadel`, `records_id`, `seal_flag`, `requires` = `quests_done` flags, `is_open(p)`); `RegionDef.dungeon(k)`, `dungeon_band_for_key(k, mode)`. Regions 1-3 leave it empty. `RegionDef.skyreach()` (unlisted; single-dungeon fields name the citadel, `dungeon_script = null`, `unlock_after` the Crucible); ids/seals/bands in `SkyreachField` (placeholder until R4-13); `Tuning.SKYREACH_LEVEL_BONUS`; fixture `skyreach_entry.json`; bot `_report_skyreach`; test `test_skyreach_region.gd`. TestArena does not pick a dungeon by key yet: R4-15 teaches it.

## Anchors (step 232: region 3 on the portal)
- `RegionDef.aetherworks().listed = true` (shut until the Hollow's clear, `unlock_text`); hidden Ledger goals `aetherworks_stone` / `aetherworks_siege` in `Goals.all()` (the Crucible's come with R3-17); test `test_aetherworks_region.gd` `test_portal_entry_and_goals_step_232`.

## Anchors (step 230: the Lockdown Siege)
- `AetherworksField._build_siege` / `SIEGE_WAVES` (`"pod": true` entries), map glyphs `M 1-4 P S W` (`tools/aetherworks_map.py`); slot keys `fences`, heart `&"doorcore"`; `GateSiege.core()`, `_schedule_drop` / `_tick_drops` (pods), `_build_fences` / `_hold_at_fence` (`LaneFence`, `FenceSwitch`, `Enemy.lane_hold`); `RotHeart.core` (`_sweep`, `_reboot`, `_coil`); test `test_lockdown_siege.gd`; bot `--region aetherworks --at siege` (`_report_aetherworks`). R3-09's relays gate the stone: fill `skip_to_siege`.

## Anchors (step 218: region 3 framework)
- `RegionDef.aetherworks()` (key `aetherworks`, `listed` since step 232, `dungeon_script = null`, `unlock_after` the Hollow); `Tuning.AETHERWORKS_LEVEL_BONUS`; `AetherworksField` is a placeholder yard until R3-08; `EnemyProfiles.family/is_robot/is_experiment` (profile key `family`); bot `--region aetherworks` -> `_report_aetherworks` (fixture `tests/fixtures/aetherworks_entry.json`); test `test_aetherworks_region.gd`.

## Anchors (step 130: the siege slot)
- `RegionDef.siege` also takes `start_sap` and `flood` (region 2); `GateSiege` reads them (`start_sap`, `flood_lanes`, `flag`);
  a wave entry may carry `"burrow": true`. `GloamfenField._build_siege` builds it (`SIEGE_WAVES`, arena cells in the map,
  `tools/gloamfen_map.py _arena()`); `TestArena` takes the flag, stone and wins counter from `current_def()`.
- `RotHeart.blight` / `BLIGHT_NAME` (the Blightheart, Leech Tether); `Ward.latch_drain`; `Enemy.flies()`.

## Anchors (step 122)
- `scripts/world/region_def.gd`: `RegionDef` (`all`, `by_id`, `by_key`, `saltmere()`): field/dungeon scripts, `field_band` / `dungeon_band`, `records_id` / `mode_key`, `siege_flag`, `recipes` (packs, events, affinity), `siege` slot (`waves`, `lanes`, `phase_elites`, `heart`). New region: a new static builder + an entry in `all()`.
- `TestArena.regions()`, `current_def()`, `zone_band()`; `FieldArea.def` (event recipes); `GateSiege.waves` / `phase_elites` / `heart_kind` / `expected_lanes` (set by `SaltmereFlats._build_siege` from the def).
- `EnemyProfiles.of` errors on an unknown kind (`DEFAULT_PROFILE_KINDS` are the explicit exceptions); `is_commander`, `underling_duty` (profile keys `commander`, `duty`).
- Bot: `tests/smoke_arena.gd -- --region <key>`; `saltmere` = the default route, a new region adds its own entry save and route.
- A new `class_name` needs an import before Godot sees it: `check.sh` does it itself, else `tools/sh/import.sh`.

## 2. Portal entry (in `portal-entry.md`)
The exact small edits for the region's portal step (step 4). Read it only for that step.

## 3. Cross-cutting checks (easy to forget)
- **Saves:** new ids (region, waystone, records, goals) must load from an old save without
  errors; read `scripts/core/save_service.gd` and add a unit test with an old-format dict.
- **Level band and loot:** `ZONE_MIN..ZONE_MAX`, loot tables, shop stock for the new band.
- **Minimap:** hazard kinds in `Minimap.KIND_COLORS` / `HAZARD_KINDS`; reveal stays cell by cell.
- **Bot:** extend `tests/smoke_arena.gd` for the new route behind a flag (`--region <id>`, its own entry save) so the quick and Spire runs stay fast; update `test-scope` and AGENTS.md Checks when a new run exists.
- **Look:** lighting approved (AGENTS.md); the region's tint through `srgb_to_linear`; red danger, blue safe.
- **Records and goals:** dungeon records, `Goals`, evolution requirements, camp board lines and
  first-clear drops need the new dungeon id.
- **Perf:** `bench.sh` scenarios for the new field and dungeon against `docs/perf/README.md`.
- **Docs:** GDD section with route and hazard table, backlog row per step (`13-slice-backlog.md`).

## Lessons
- Most cost is in redoing a step because an earlier one was left half done; keep each step verified
  and merged before the next starts.
