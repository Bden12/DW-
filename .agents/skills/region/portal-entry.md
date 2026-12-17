# Region: portal entry

Part of the `region` skill; `SKILL.md` says when to read this.

## 2. Portal entry (step 4: small, exact)
- A region id/name/waystone constant on the field class (`SaltmereFlats.ID`, `NAME`, `WAYSTONE_ID`).
- Add a `RegionDef` (`scripts/world/region_def.gd`: a static builder like `RegionDef.saltmere()`, listed in `RegionDef.all()`). `TestArena.regions()` turns each into the portal entry (`id`, `name`, `gate_stone`, `gate_name`, `desc`) and the camp
  menu (`GameMenus`, portal page) lists it from there. Regions only: **dungeons never go on the portal.**
- Entering a region drops you at the field's `C` portal home, or at the gate waystone once its
  `gate_stone` quest id is attuned (`gate_attuned` checks `progress.quests_done`; touching the
  waystone must add it, see `field.waystone.is_attuned` in `build_field`). `travel_to_region` and
  the way home build and free everything fresh each trip. The menu (`GameMenus._realm_page`) lists
  two lines per region: by the portal home, and by `gate_name` once attuned.
- Decide with the user whether the region is on the portal from the start or after the first clear:
  set `RegionDef.unlock_after` (the previous dungeon's records id) and `unlock_text`; `is_open` / `TestArena.region_open`
  gate the portal page (one LOCKED line with the reason) and `travel_to_region`. Ledger goals for the region go
  in `Goals.all()` hidden until met (step 143).
- **`TestArena` is single-region today, so step 4 is partly a refactor** (do it before step 3 if
  this is region 2, so the field is built against per-region hooks; Saltmere must behave exactly as
  before, proved by unit tests, `check.sh --full` and `hitbox_audit` 0): `var field: SaltmereFlats`,
  `var dungeon: DrownedSpire`, `build_field()`, `build_dungeon()`, `ask_enter_dungeon` /
  `ask_leave_dungeon`, `enter_dungeon` / `leave_dungeon`, and `DrownedSpire.*` / `SaltmereFlats.*`
  constants (ZONE_MIN/MAX, ID, NAME, ENTRANCE_Z, TOP_Z, WAYSTONE_ID) used in about 20 places
  (`grep -n "DrownedSpire\.\|SaltmereFlats\." -r scripts tests tools`): loot and chest level, records,
  banners, `_on_portal_used`, boss clear.
  1. Step 122 did this for the entry points: the `RegionDef` holds the field and dungeon scripts, both bands, records/mode key, recipe set and siege slot; `TestArena.current_def()` / `zone_band()` read it and `build_field` / `build_dungeon` build with `.new()` from it. Add the rest (field `TOP_Z`, dungeon `ENTRANCE_Z`) to the def when a step needs it.
  2. Type `field` / `dungeon` to base classes (`FieldArea`, a small dungeon base with the signals
     TestArena uses) and replace the hard-wired constants with the current region's values.
  3. `tests/smoke_arena.gd` calls `travel_to_region(player, SaltmereFlats.ID)` and checks only the
     Spire; `frontier_camp.gd` reads `&"drowned_spire"` records directly: make both region-aware.
- The camp stays a standalone hub, never loaded with a region.
