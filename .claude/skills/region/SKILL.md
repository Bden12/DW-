---
name: region
description: Plan and build a whole new ShardFall region end to end - the order of work across field area, dungeon, regulars, boss, hazard set, portal entry, saves, balance and docs, with a step per session. Orchestrates the field-area, dungeon, enemy-kind, creature-model and balance-pass skills. Use for "add region 2 / the Lantern Deep", a new realm in the portal, or planning any multi-step content region.
---

# New region

A region is too big for one session. Plan it as **steps**, one self-contained task each, in the
order below, each merged to `main` when verified. Each step: fresh session, `lean-session` and
`session-sync` first, claim the next free step number, then the task skill. Write a `handoff`
note when a step is left half done. Design lives in GDD 09 (Field areas, Dungeon design), 08
(cast), 14 (hazards), 17 (encounters), 18 (bosses); region 2 is outlined in GDD 20.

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
| 4 | Portal entry | below | `--smoke` |
| 5 | Dungeon: map, rooms, hazards, dressing, secrets | `dungeon` | `--spire` while iterating, `--full` once |
| 6 | Boss: GDD 18 loop, phases, break part | `enemy-kind`, `dungeon` | `--spire`, boss runs |
| 7 | Balance pass | `balance-pass` | table + 3 runs |
| 8 | Docs, trailer shot, perf | `verify-and-ship`, `benchmark` | unit; bench counts |

Steps 1-3 can run in parallel sessions (different folders); 5-6 need 3-4; 7 needs everything.

## 2. Portal entry (step 4: small, exact)
- A region id/name/waystone constant on the field class (`SaltmereFlats.ID`, `NAME`, `WAYSTONE_ID`).
- Add a dict to `TestArena.REGIONS` (`id`, `name`, `gate_stone`, `gate_name`, `desc`). The camp
  menu (`GameMenus`, portal page) lists it from there. Regions only: **dungeons never go on the portal.**
- Entering a region drops you at the field's `C` portal home, or at the gate waystone once its
  `gate_stone` quest id is attuned (`gate_attuned` checks `progress.quests_done`; touching the
  waystone must add it, see `field.waystone.is_attuned` in `build_field`). `travel_to_region` and
  the way home build and free everything fresh each trip. The menu (`GameMenus._realm_page`) lists
  two lines per region: by the portal home, and by `gate_name` once attuned.
- Decide with the user whether the region is on the portal from the start or after the first clear
  (`progress.dungeon_records.has(<previous dungeon id>)`); locked shows disabled with its reason.
- **`TestArena` is single-region today, so step 4 is partly a refactor** (do it before step 3 if
  this is region 2, so the field is built against per-region hooks; Saltmere must behave exactly as
  before, proved by unit tests, `check.sh --full` and `hitbox_audit` 0): `var field: SaltmereFlats`,
  `var dungeon: DrownedSpire`, `build_field()`, `build_dungeon()`, `ask_enter_dungeon` /
  `ask_leave_dungeon`, `enter_dungeon` / `leave_dungeon`, and `DrownedSpire.*` / `SaltmereFlats.*`
  constants (ZONE_MIN/MAX, ID, NAME, ENTRANCE_Z, TOP_Z, WAYSTONE_ID) used in about 20 places
  (`grep -n "DrownedSpire\.\|SaltmereFlats\." -r scripts tests tools`): loot and chest level, records,
  banners, `_on_portal_used`, boss clear.
  1. Put in each `REGIONS` entry the field class, dungeon class, zone band, gate waystone id, field
     `TOP_Z`, dungeon `ENTRANCE_Z` and dungeon id; build with `.new()` from them.
  2. Type `field` / `dungeon` to base classes (`FieldArea`, a small dungeon base with the signals
     TestArena uses) and replace the hard-wired constants with the current region's values.
  3. `tests/smoke_arena.gd` calls `travel_to_region(player, SaltmereFlats.ID)` and checks only the
     Spire; `frontier_camp.gd` reads `&"drowned_spire"` records directly: make both region-aware.
- The camp stays a standalone hub, never loaded with a region.

## 3. Cross-cutting checks (easy to forget)
- **Saves:** new ids (region, waystone, records, goals) must load from an old save without
  errors; read `scripts/core/save_service.gd` and add a unit test with an old-format dict.
- **Level band and loot:** `ZONE_MIN..ZONE_MAX`, loot tables, shop stock for the new band.
- **Minimap:** hazard kinds in `Minimap.KIND_COLORS` / `HAZARD_KINDS`; reveal stays cell by cell.
- **Bot:** extend `tests/smoke_arena.gd` for the new route behind a flag (`--region <id>`, its own entry save) so the quick and Spire runs stay fast; update `test-scope` and CLAUDE.md Checks when a new run exists.
- **Look:** lighting approved (CLAUDE.md); the region's tint through `srgb_to_linear`; red danger, blue safe.
- **Records and goals:** dungeon records, `Goals`, evolution requirements, camp board lines and
  first-clear drops need the new dungeon id.
- **Perf:** `bench.sh` scenarios for the new field and dungeon against `docs/perf/README.md`.
- **Docs:** GDD section with route and hazard table, backlog row per step (`13-slice-backlog.md`).

## Lessons
- Most cost is in redoing a step because an earlier one was left half done; keep each step verified
  and merged before the next starts.
