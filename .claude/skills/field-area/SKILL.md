---
name: field-area
description: Build an EvoShard field area (a region's outdoor valley between camp and dungeon) with FieldArea from a text map: route, crossings, packs, events, chests, NPC, dungeon gate, waystone. Use for a new region's field or changes to Saltmere Flats.
---

# Field areas

Model to copy: `scripts/world/saltmere_flats.gd` (a subclass of `scripts/world/field_area.gd`). Design: GDD 09 "Field areas" and the AGENTS.md standing rule.

## The map (5 m cells)
- Terrain:
  - `#` rock (cliffs: low lip toward the camera, tall behind)
  - `.` meadow
  - `,` dirt track (painted smoothly)
  - `s` shore
  - `~` deep water
  - `=` bridge
  - `T` trees (blocked)
  - `v` chasm
- Markers:
  - `r` ruin column
  - `p` roaming pack
  - `a` drop-in ambush
  - `$` chest
  - `g` aether bloom
  - `w` waystone
  - `N` NPC
  - `e` event spot
  - `z` trip zone (step 36): step on it and the subclass's waves come out of the ground (`_trip`,
    wave entries with a spawn `"style"`, GDD 17 D); keep it on the track
  - `M` Rotbloom maw, `1`-`4` lane cells (nearest-first from the maw, one-cell gaps allowed), `P` ward plinth, `S` sap pod: the Gate Siege (GDD 19, `GateSiege.build`); the `w` waystone is the Wardheart and the gate door stays locked until the siege is won
  - `C` the portal home: FieldArea puts a `RealmPortal` (home) there and `arrival_point()` just north of it; the south edge is closed. The camp is a separate area (`FrontierCamp`), never loaded with the field
  - add the region to `TestArena.REGIONS` so the camp's Realm Portal lists it (regions only: dungeons are reached on foot from the field)
  - `E` the dungeon gate: rock closes the north edge; `_gate()` puts a `DungeonDoor` in the cliff
    there (`gate_door`), which asks before sending you to the dungeon (the dungeon is built far
    away, never touching the field), plus `return_point()` for coming back out

## Must have (the homage's field style)
- **A valley between sculpted hills.** One smooth heightfield, never blocks; rounded shores.
- **A winding route**, walked in order: each leg is a meadow with its own pack, bloom and side pocket, and ridges stop shortcuts. Expect 110+ cells from the portal home to the gate.
- **A track** from the portal home to the dungeon gate, with branches to chests, blooms and packs.
- **Something to cross:** a river and/or chasms on trestle bridges, with no other way over.
- **Random field events** at `e` spots (step 68: nine spots, five events a trip; staged with `EventStage` (props, warnings, payoffs) and `StrikeProp` (anything you break); render one with `EVENT=<kind> STATE=start|live|done tools/sh/render.sh screenshot_field event out.png`; the kinds live in `FieldEventKit` (fights' staging: `FieldFights`), `HoardRunner`, `StarShower`, `WispRun`, `BloomSurge`, `CairnLights`, `ScoutCage`, `EventProp`; a new kind = a `FieldEventKit.KINDS` entry with `_set_up`, `pay`, and `finish_event`; add the spot to `route()`) (`_roll_events`; each trip rolls what happens), including a
  burrow ambush (`event_burrow()`), and at least one trip zone (`z`) where something emerges.
  Emergence spots use `open_at` so nothing comes out of rock or water.
- **An Ordeal** (step 571, GDD 09 "Ordeals"): a row in `Ordeals.LIST`, a subclass of `Ordeal` (model: `ordeal_tide_bell.gd`; its header lists what to override) and `place_ordeal(o, at, room)` in `_populate` (its cells close to nav paths; a test holds every walk clear of the door), on open ground beside the track, clear of route, packs, lanes, events and courses. No rules code. Kits to build on: `OrdealLights` (lanterns + `OrdealGuardian` shells only a combo cracks), `OrdealColdCore.make_course` (a `JumpCourse` a lap). Play it headless with `ordeal_play.gd` (Saltmere) or `ordeal_bot.gd region=…` (the rest; tune to about 1 win in 4 at its defaults); a bot presses buttons from `process_frame`, since one pressed inside a physics tick counts as new a tick late.
- **Waysides** come free with `FieldArea` if the field has `route()` (`Wayside.place`, step 564): 3-5 small moments a trip in its quietest ground. Run `quiet_audit.gd -- <key>` on a new field: no quiet run over 40 m. A course or set piece they must avoid: `keep_waysides_out(Rect2)` in `_populate`. A new kind = a `Wayside` subclass (`fit`, `set_up`, `tick`), a `KINDS` entry and a `make` line. Pin with `forced_waysides` (`[""]` none); ride one headless with `wayside_shot.gd -- <key> <kind> -` (`hops` and `ruin` are climbed with real jumps; `chain` follows a chain's light). A new kind also needs a `Tuning.WAYSIDE_PULL` row (print how often each turns up: `test_wayside_kinds.gd` does), a place in `test_wayside.gd` `_keeps_off`, and a cheap `fit`: placement calls it hundreds of times a trip. Creatures drawn by a MultiMesh join group `critters`, or `field_audit` calls them props without a collider. Chains (step 568) take spare places kept at build (`wayside_spares`); pin with `forced_chain`. `route()` must also work outside the tree (tests build fields there).
- **A signature ride** (step 623, one a region; only Gloamfen has one): `MereRide` (rules) and `RideLook` (look), kept in `FieldArea.rides`, built in `_populate` before the mist, dressing and waysides. The player asks `ride.drive` for its velocity each tick (`PlayerController.ride`), so jump, blows and hits stay the player's; walls are passed by collision exceptions, never removed; `let_go` is the only way off. Allow landings only on ground reachable before any lock on that side opens, or the ride skips it. Judge the leg that runs toward the camera first (`render.sh ride_play shot=0.4 out.png`). Don't edit `MAP` for it: the cliffs are seeded from the map.
- **The hunt** comes free with `FieldArea` (`_roll_hunt`, step 43): the quarry roams between the
  field's `e`, `p`, `g` and `$` spots at least `HUNT_FROM_HOME` from the portal, so a new field
  needs a few of those far from `C`. Tests and bot runs pin it with `forced_hunt`.
- **Packs that wake together**, each an encounter recipe (`PACKS` holds recipe ids, placed with
  `_pack_recipe`; `Encounter.RECIPES`, GDD 17 G). Walked in order, no two in a row ask the same
  question (skirmish, kill zone, guard, swarm, warband…). A recipe's `"size"` (light, standard, heavy) must match its threat points
  (GDD 08; `test_threat_points`). Event fights come from `event_recipe()`;
  the region's kill zone puts its hazard (mire) on the track the rooted kinds cover.
- **A drop-in ambush** in a narrow pass.
- **Chests** (`_chest`), **aether blooms** (`_bloom`, 15–20 shards) and **an NPC** (`_npc`) near the start.
- **The dungeon's gate** as a landmark, with a waystone for fast travel once attuned (`WAYSTONE_ID`, saved).

## Theme and look
- Everything solid in a field must carry a collider that matches what you see (the user's playtest caught rocks, trees and the gate wall with none): boulders and face pieces get one in `_boulder` / `_build_cliff_faces` (`_solid_cylinder`, `_solid_box`), a grove tree gets its trunk (`_tree(at, s, true)`), the gate and the Waystone add their own in `SaltmereFlats._gate` / `Waystone._build_stone`. Check by eye with `render.sh screenshot_field <view> out.png collisions` (views `gate`, `grove`, `pass`; `waystone`, `waystone_asleep`), and keep the doorway to the dungeon walkable. Add `T`-grove or kit pieces without a collider and `test_field_kit.gd`'s solidity test fails.
- Trees, tufts, the gate and the Waystone are field-kit pieces too (`tree_a/b/c`, `tuft_a/b/c`, `spire_gate`, `waystone` in `art/field`; caps in `build_field_props.py` BUDGET and `test_field_kit.gd`); rebuild with `$BPY` as below.
- Rocks and the gate come from the field kit (`FieldKit`, `tools/blender/build_field_props.py`, `$BPY ... [id]` then `tools/sh/import.sh`): `_boulder(at, size, rock)`, `_build_cliff_faces` (override `face_keep_out()` for a landmark), the gate as one `FieldKit.mesh` placed in `_gate()`. A face piece must stay buried: its height follows the lowest terrain along its back plane. View with `screenshot_field approach` (pick an open cell: an open-cell check saves a blank-sky render).
- Implement `_populate()` (what stands on the markers) and `_gate()`, plus the theme colours.
- A region's own look (step 142, Gloamfen the model): `RegionDef.look` (fog and background only, read by
  `WorldLook.apply`; never the sun, ambient, contrast or glow), the theme's colours and `trees` (kit ids),
  and `_build_dressing()` (FieldArea hook, after the grass: `GloamfenField` dresses shores, rock edges and
  path edges, keeping clear of pack/event cells, hazards and pools). Jump courses take a region skin with
  `JumpCourse.set_skin` (`"fen"`: lily pads, log ramps). Views `gf_*` in `tools/screenshot_field.gd`, bench
  scenario `gloamfen`.
- Tints on instanced foliage go through `srgb_to_linear`; small foliage casts no shadow.
- **Richer ground and cliffs (steps 628-629, Saltmere; `docs/PLAN-environments.md`)**: `theme.relief` (a world Rect2) turns on relief, `_build_drifts` and chasm rims; `theme.moor` colours its plants; `theme.cliffs` names the cliff pieces. Every field's batches are cut in squares (`batch_square`; `lod_bias` keeps full models, the engine's coarse copies shade badly). New dressing uses its own fixed dice, after the rest. A flat face on a rock piece grows grass: hide closing faces or set vertex colour B to 0. Judge with `render.sh saltmere_tour <dir> [spots]` (seeded; `LOOK=old|check`, `FIELD=<region>` with p0, p1..). Headless, a MultiMesh forgets its transforms: test `drifts`, not the batches. A second worktree needs the git-ignored `*.import` files copied too, or it silently builds the fallback scenery.
- **Trees and tall plants (step 634)**: `theme.trees` (a piece with a `leaves` slot is a wind tree: small turns only, leaves cast nothing), `theme.tall` for `_build_tall`. `_add` files by key and material: without `theme.relief`, pieces sharing both are all drawn in the first one's shape, so give each its own key.
- **Taking the richer look to another field (step 640, `GloamfenField.RICH` is the model)**: a const of theme keys (`relief`, `cliffs`, `moor`: a low and a taller plant, `tall`, `trees`, `fights`, `stone_tone`, `drift_tries`) merged in `_init` when `rich_look`; `_drift_ok` keeps plants off the field's hazards. Take the before pictures first (`FIELD=<id> render.sh saltmere_tour <dir> x23_35,w23_35,r23_35`). Check a new piece's colours land in `COLOR_0`.
- Use `OUTDOOR_LOOK` (approved lighting: low warm sun, sky ambient, light haze).
- Ground surfaces must return the right `surface_at` for footstep sounds.
- The map uncovers cell by cell. Arriving from camp shows the field's name.

**Lessons (step 647).** A prop's height on a field is `maxf(height_at(x, z), 0.0)`: `height_at` alone is the rock mesh tucked
-1.3 m under the walkable floor (the laser runs stood underground). The base `_build_ruins` puts a solid column on every `r`
cell: override it when a field uses `r` for something else. `LaserHazard` / `FloorHazard` under a turned node need world headings
(`LaserRun._square`).

## Verify
- Collision: `$GODOT --headless --path . --script res://tools/field_audit.gd -- <saltmere, gloamfen, aetherworks or skyreach>` (about 15 s, exit 1 on findings): walls, floor, shots, props, spawns (GDD 09 Collision audit). Spawns go through `FieldArea.settle`; a new event that places enemies must too, and build its prop before its guards.
- Unit tests:
  - the map parses;
  - the route from `C` to `E` is walkable (grid path) and only crosses water or chasm on bridges;
  - packs, chests, blooms and events are placed;
  - the waystone saves.
- Bot: the smoke run walks the field, wakes and clears a pack, opens a chest, harvests a bloom, attunes the waystone and travels by it.
- Look, with Vulkan, one or two at a time: `tools/sh/render.sh screenshot_field <view> /tmp/v.png` for `vista`, `aerial` (the whole valley), `top` (straight-down orthographic map, no fog or HUD; `gf_top` for Gloamfen, `TOP_PITCH`/`TOP_ZOOM` env), `bridge`, `pass`, `gate`, `meadow`, `chasm` and `bloom`. Add views for the new field in `tools/screenshot_field.gd`.
- Then GDD 09 and `verify-and-ship`.

## Region 3's Grounds (step 226, `aetherworks_field.gd`)
Map from `tools/aetherworks_map.py` (glyphs in its docstring; `python3 tools/aetherworks_map.py` prints the rows to paste and checks reachability). The ring is a line until its end: shutters `y` (shortcuts) open when you walk up to them from their far side (`_build_shortcuts`, `open_shutter`); the courses are `aetherworks_courses.gd` (`SITES`, `RAMP_BASE`, coolant pools, validated in `test_aetherworks_field`). Step 227 (R3-09) filled `G` relays, `K` console and `l` terminals and added `W` pocket walls and `D` barred doors (cells the bot's nav and `walkable` see, like the `y` shutters; `door_open`). The relays, alarm, terminals, puzzles and the Proving Range are **`GroundsPuzzles`** (`scripts/world/grounds_puzzles.gd`, built last in `_populate`, `field.puzzles`): put new Grounds pieces there, not in the field script. Terminals are the `TERMINALS` table by cell; the lab's own events are `GroundsEvents` (kinds in `event_kinds()`, set up through `FieldEventKit`). A wall or door must be a map cell: a wall box on a cell boundary is invisible to the bot's nav (step 227's first bot run stalled on one). Slots left for R3-10/11: `ARENA`, `_build_dressing`.

Look (step 229, R3-11): `AetherworksField._build_dressing` is procedural (no new Blender props): moss, split-concrete veins (white-cyan, `_flicker` tween), ground conduits, live/dead lamp posts, up to `DOMELET_MAX` cracked domelets, container streaks, vines and cracks on the great dome. It keeps off `DRESS_KEEP_GLYPHS` cells, the ARENA and the track; counts in `counts` (tested). Views `aw_dock`, `aw_gardens`, `aw_dome`, `aw_yard` in `tools/screenshot_field.gd` (`aw_range` hung when rendered: avoid until checked). Colour rule: no red or blue in dressing.
