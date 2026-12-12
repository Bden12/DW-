---
name: region
description: Plan and build a new ShardFall region (a field plus dungeon plus boss, reached from the camp's Realm Portal) as 8 steps, one per session - enemy kinds, hazard set, field, portal entry, dungeon, boss, balance, docs - with the portal-entry details and a cross-cutting checklist (saves, level band, minimap, bot). Use when starting region 2 (the swamp, GDD 17 "Region 2") or any later region, or when asked what a region needs.
---

# Region

A region is too big for one session. Build it as 8 steps, each a session of its own, in this order
(each needs the one before). End every step with the `handoff` skill; start every step with
`session-sync` and `lean-session`. Claim `region-<id>-<n>` in the commit's `Claim:` line.

## Problem: TestArena holds one field and one dungeon
`TestArena` still has `var field: SaltmereFlats`, `var dungeon: DrownedSpire`, `build_field()`,
`build_dungeon()`, `ask_enter_dungeon` / `ask_leave_dungeon`, `enter_dungeon` / `leave_dungeon`,
and `DrownedSpire.*` (ZONE_MIN/MAX, ID, NAME, ENTRANCE_Z) and `SaltmereFlats.*` (TOP_Z, WAYSTONE_ID)
hard-wired in about 20 places (loot level, chest level, records, portal, banners, `_on_portal_used`,
boss clear). `tests/smoke_arena.gd` also calls `travel_to_region(player, SaltmereFlats.ID)` and
checks the Spire only. `REGIONS` lists regions but only `SaltmereFlats` exists behind it.
**So step 0 of region 2 is a refactor, not content:** do it first (step 3, below, "portal entry"),
alone, with Saltmere behaving exactly as before:
1. Give each region a description object (id, name, field class, dungeon class, zone band, gate
   waystone id, field `TOP_Z`, dungeon `ENTRANCE_Z`, boss/dungeon id) and put it in `REGIONS`
   (classes as `field_cls` / `dungeon_cls`, built with `.new()`).
2. Make `field` and `dungeon` typed to their base classes (`FieldArea`, `Node3D` or a small
   `DungeonBase` with the signals/vars TestArena uses) and `build_field()` / `build_dungeon()` read the
   current region's entry. Replace every `DrownedSpire.X` / `SaltmereFlats.X` in `test_arena.gd` and the
   scripts that call it (`grep -n "DrownedSpire\.\|SaltmereFlats\." -r scripts tests tools`) with the
   region's values.
3. Prove Saltmere unchanged: unit tests, `check.sh --full`, and `tools/hitbox_audit.gd` prints 0.
Region-specific content in the base: `frontier_camp.gd` reads `&"drowned_spire"` records directly.
Make that read the current/best record of any dungeon.

## The 8 steps
| # | Session | Do | Skill | Checks |
|---|---|---|---|---|
| 1 | Enemy kinds | the region's 9 or so kinds (GDD 17 "Region 2" table: a commander, a brute, skirmishers, an emerger, a flyer, a caster, a swarm, a mimic, plus returning kinds with the new affinity): profile, moves, model, sounds, one kind per session if big | `enemy-kind`, `creature-model`, `creature-animation`, `sfx` | unit tests, `hitbox_audit` 0, `anim_sheet` |
| 2 | Hazard set | pick the theme's set from GDD 14 (swamp: spore trap built, add toxic pools, roots); shared `GroundFx`; gallery | CLAUDE.md hazard rules, GDD 14 checklist | `render.sh hazard_gallery` |
| 3 | Field + portal entry | the field (`field-area`), then the portal entry (below). First do the TestArena refactor above if not yet done | `field-area` | `check.sh --smoke` |
| 4 | Dungeon | text map, rooms and ambushes, hazards, dressing theme, 2-4 secrets, minimap, bot route | `dungeon` | `check.sh --spire` then `--full` |
| 5 | Boss | GDD 18: tell, attack, opening, break gauge, breakable part, three phases changing the arena, hazards combined; its own mini-boss | `enemy-kind` (boss), GDD 18 | `boss_hits.gd`, `--spire` |
| 6 | Balance | cross-region band and numbers | `balance-pass` | table, 3 (boss: 6) runs, then `--full` |
| 7 | Docs | GDD 09 region section, 13 backlog row, 14, 17 "as built", art README, CLAUDE.md, skills' anchors, screenshots | `verify-and-ship` | unit tests |

(Step numbers 1-7 plus the TestArena refactor make the 8 sessions: refactor, then 1 to 7. The
refactor can share a session with step 3 only if it fits; otherwise it is its own.)

## Portal entry details (step 3)
- Add the region's entry to `TestArena.REGIONS`: `{id, name, gate_stone, gate_name, desc}` (the menu
  in `GameMenus._realm_page` lists two lines per region: "by the portal home" and "by <gate_name>
  once its waystone is attuned"; text only needs `name`, `desc`, `gate_name`).
- `gate_stone` is the waystone's quest id; `gate_attuned(id)` checks `progress.quests_done`. Touching
  the waystone in the field must add it (see `field.waystone.is_attuned` in `build_field`).
- Dungeons are never on the portal: only reached on foot through the field's `DungeonDoor`
  (`ask_enter_dungeon` -> `enter_dungeon`), and back through its door (`ask_leave_dungeon`).
- The field has a `C` portal home (arrival just north, south edge closed); the camp is never loaded
  with a region, and `travel_to_region` / `go_home` build and free everything fresh each trip.
- Unlock: decide with the user whether region 2 is on the portal from the start or after the first
  clear (`progress.dungeon_records.has(<region 1 dungeon id>)`); the menu then shows it disabled with
  the reason, as the gate line does ("attune its waystone first").
- `camp_standalone` / `portal_menu_ok` bot checks in `tests/smoke_arena.gd` must still pass.

## Cross-cutting checklist (tick in every step it touches)
- **Saves** (`SaveService`, `PlayerProgress`): new ids (waystone quest, dungeon record, discovered
  kinds, goals) are added with defaults so old saves load; run the save round-trip tests. Never
  rename existing keys. Saves or Hard rules changing: ask the user, and the `advisor` is allowed.
- **Level band:** each region/dungeon has `ZONE_MIN`/`ZONE_MAX`; `Difficulty.enemy_level` and
  `mode_shift` use them. Region 2 starts above region 1's top (Spire exit about Lv 11 Normal) and
  Hard shifts as before. Field packs and chests use the field's `zone_min/max`.
- **Minimap:** reveal cell by cell (`Minimap.reveal_around`), never early; the new field and
  dungeon each need their map shapes; secrets stay off the map until found.
- **Bot:** `tests/smoke_arena.gd` walks region 1 only. Add the region's route and checks behind a flag
  (`--region <id>` like `--spire`), with its own entry save, so the quick and Spire runs stay fast.
  Update `test-scope` and CLAUDE.md Checks when a new run exists.
- **Records and goals:** dungeon records, `Goals`, evolution requirements, camp board lines, and the
  first-clear drops need the new dungeon id.
- **Lighting / audio / UI:** `OUTDOOR_LOOK` / `DUNGEON_LOOK` fit, floor `step_<surface>` sounds, area
  banners (zone text), colours (red danger, blue safe), theme tints through `srgb_to_linear`.
- **Perf:** `bench.sh` scenarios for the new field and dungeon against `docs/perf/README.md`.
- **Docs:** each step ends with a GDD "as built", the backlog row, and any skill anchors it moved.
