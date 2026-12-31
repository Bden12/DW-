---
name: dungeon
description: Build or extend an EvoShard dungeon: TileLayout text map, rooms, ambushes, floor hazards, dressing, 2-4 secret walls, levers/gates/keys, boss arenas, bot route. Use for a new dungeon, floor or wing, or changes to a dungeon's layout, hazards or secrets.
---

# Dungeons

Model to copy: `scripts/world/drowned_spire.gd`. Design: GDD 09 (Dungeon design, Secrets) and GDD 14 (hazards). The standing rules are in AGENTS.md.

**A new dungeon also lends rooms to Aether Faults** (step 401): one row in `FaultRooms.DATA` (hazards that `FaultDungeon.lay` knows, recipes that need nothing from the ground) and its look in `FaultRooms.theme`.

**A new dungeon extends `DungeonBase`** (`scripts/world/dungeon_base.gd`, step 144): it sets the settings in `_init`
(`dungeon_id`, band, `secrets`/`secret_marks`, `theme`, `affinity`, `hard_extras`, urns/mimic, `key_line`), builds in
`_build()` with the base helpers (`_ambush`, `_trigger`, `_chest`, `_shrine`, `_hazard`, `_seal_secrets`, `_urns`,
`_build_geometry`), and answers `is_blocked`, `route`, `checkpoint_position`. A mini-boss key: `key_dropped.emit`; a
stair: `travel_requested.emit(p, at)`. Random events: set `event_set` (an Encounter set) and `event_backtrack` in `_init`; the base builds `DungeonEvents` over the `e` spots and the scene wires it (step 145). Dressing: `DungeonDressing.build(self, layout, DRESSING, _keep_clear(), seed)` with every pad, ramp, plate and puzzle in `_keep_clear`. Jump courses in a dungeon: skill `jump-course`. Region 2's is `blightroot_hollow.gd` (vat stages, valves, plates, bulbs; map
source with a reach check in `tools/blightroot_map.py`); its bot run is `check.sh --region gloamfen --at dungeon`
(`_hollow_phase` in `tests/smoke_arena.gd`). Keep Spire-only scene hookups behind `dungeon is DrownedSpire`.

## Build order
1. **Map.** `MAP` is text, one char per 5 m cell (`TileLayout`, `scripts/world/tile_layout.gd`):
   - `#` rock;
   - room letters (listed in `ROOM_CHARS`; each must be one filled rectangle);
   - anything else is corridor, with marker characters given meaning by the dungeon (entrance, key door, floodgate, levers, hazards, secret passages).
   - Row 0 is far north (−Z). Set `ORIGIN_COL` and `BOTTOM_Z`.
   - The route is long paths opening into ambush rooms, with branches for chests, levers and a shortcut loop back, then a shrine before the boss.
2. **Rooms.** `AmbushRoom`s seal until their waves are cleared (enemy kinds suit the theme and level band `ZONE_MIN..ZONE_MAX`). Then add path ambushes and patrols, a mini-boss that drops the key, and the boss arena with its own script and arena node (GDD 18: the boss loop, its hazards combined; see `CrownChamber` for the Spire).
   - **Budget** (GDD 17 G, step 41): each wave costs at most 11 points on Normal (8 before step 45 C) (`Encounter.cost_of`:
     swarm 0.5, skirmisher 1, ranged/caster/mimic 1.5, brute/support 2, commander 3, Elite ×3); use a
     recipe where one fits (`Encounter.waves("burrow_ambush", …)`, the warband); Hard grows the waves
     through `_hard_mix` → `Encounter.fill` with the dungeon's `HARD_EXTRAS`. Cast every regular kind
     of the region somewhere; a commander guards nothing alone; a guard brute can stand on a door.
   - **Emergence** (GDD 17 D, step 36): give wave entries a `"style"` that fits the kind and the place
     (burrow, rise, swarm out of a vent at `"at"`, hatch from pods at `"at"`); give at least one room
     mid-fight `reinforcements` (timer or share beaten). Pods and vents go in corners, clear of
     doors and hazards; `emergence_spots()` keeps dressing off them. A mimic never stands in for the
     only key or lever, and drops what the chest would have.
3. **Hazards** (always): pick a themed set in GDD 14 and follow its rules and **Checklist for a new dungeon**:
   - every hazard warns before it hurts;
   - damage is a share of max HP, cut by the matching resistance;
   - players only;
   - teach the hazard on a quiet corridor first, then combine it with fights;
   - 3–4 hazard kinds;
   - corridor markers in the MAP, in-room hazards placed from code away from doors and spawns;
   - map colours in `Minimap.KIND_COLORS` / `HAZARD_KINDS`.
   - Reuse the patterns: cycling tile, erupting point, pressure trap, zone.
   - Spore traps and other pressure plates need a real `size` (5x5 on a corridor cell): only geysers use a radius; a `Vector2.ZERO` trap never springs (step 144 cost a bot cycle).
   - Swamp set (step 123): marker letters `FloorHazard.MARKERS` (`t` toxic pool, `r` roots, `s` spore trap); `set_active` / `tag` / `FloorHazard.set_group_active` switch a valve's set; no roots in Normal ambush rooms.
   - Looks and sounds (step E, GDD 14 "How hazards look and sound"): idle has no red, the warning is the hazard's own outline in red, live is the element's motion. Build flat shapes with `GroundFx.decal` (`ground_fx.gdshader`), lit floors with `hazard_surface.gdshader`, particles with the `GroundFx` presets; animate in `FloorHazard._process`, never in `advance`; play a sound at each state change. Check with `tools/sh/render.sh hazard_gallery out.png <idle|warn|live> [hazards|ground]`.
4. **Dressing** (always): `DungeonDressing` with the dungeon's own `DRESSING` theme dictionary (copy `DrownedSpire.DRESSING`'s keys). A dungeon that isn't built stone sets `floor_style: "roots"` (peat under roots) and `wall_style: 1` (root-bound peat) like `BlightrootHollow.DRESSING` (step 180); check its rooms from the game camera with `render.sh screenshot_hollow` (copy it for a new dungeon). No collision. Pass the keep-clear points (`_keep_clear`: hazards, chests, shrines, levers, gates) so props never hide objectives.
   - **Treasure spots** (step 40): urn clusters (`Urn`, `URNS` by room) with a mimic among them
     (`MIMICS`, a Tidepot), in branches and dead ends; real urns in a secret room are its reward.
     Smashed urns and mimics drop through `treasure_dropped(at, table)`; add them to `_keep_clear`
     and give the bot an `urns` route action.
5. **Secrets** (always, 2–4): put a passage letter and a room letter on the map, paired in `SECRETS` (and listed in `SECRET_MARKS`). The first one goes near the start.
   - They lead to hidden treasure or a challenge (a hazard run or a timed `Trial`).
   - They are roofed over and kept off the map until found; `secret_found` reports the count.
   - Every attack opens them (step 196): a new thing struck by blows joins `ShotBreak.GROUP` with `strike()`,
     `surface_distance()` and `hit_by_segment()` (copy `BreakableWall` / `RotBulb`), so rounds, spells and relic blasts reach it too.
   - **Sealed (hidden-event) rooms** (step 264, GDD 09 Hidden-room events): cells marked `?` behind a one-cell neck,
     meeting the floor through exactly one edge (check it in the map tool, as `blightroot_map.py` does), off a spot the
     route never enters and not by an `event_backtrack` cell. `DungeonBase._seal_rooms` walls, roofs and hides them
     with no extra code; `DungeonEvents` rolls 1-2 and opens them. A dungeon with its own `is_blocked` adds
     `"?": return sealed_blocked(cell)`. New hidden-room events go in `DungeonEventKit.SEALED_KINDS` / `open_sealed`, and tick from `tick_sealed` once open
     and every dungeon has 2-3 rooms (step 534; `test_every_dungeon_has_sealed_rooms_off_the_route`): neck + 3x3 body, its `front` on a
     walked corridor so players find it. A new set adds its rows to `BeastsDen.STYLES` and `SinkingSands.LOOKS`.
     (template: `CaveInVault`, step 266: state on the room dict, new warnings advanced before new ones spawn).
     A mimic in a room (step 267, `MimicHoard`): `SpawnStyle.lurk(.., "chest")` with `set_process(false)`, stepped by
     the room's tick, plus a `MimicLid` for the prompt, body and shots: no change to `scripts/enemies/`. Gallery views
     of a sealed room tick only that room (`MimicHoard.tick`), not `events.advance`, or the alcove's cleared event runs.
6. **Map reveal:** cells uncover as you explore (`Minimap.reveal_around`); never reveal early.
7. **Lighting:** `DUNGEON_LOOK` (the approved look, AGENTS.md); glow only on aether.
8. **Hook-up:** the dungeon is its own place, built far from its field (never edge to edge):
   its mouth is walled (`layout.open_south = ""`) with a `DungeonDoor` way out (`exit_door`,
   `arrival_point()`), and the field gate's `DungeonDoor` asks "Enter …?" (`MenuScreen.ask`)
   before the scene moves you in (`enter_dungeon` / `leave_dungeon`); the waystone, the run timer (`DungeonRun`), records, and Hard-only content (hidden rooms, cracked walls).

## Verify
- Unit tests:
  - the layout parses;
  - rooms are rectangles;
  - every room is reachable (grid paths);
  - hazards place and cycle;
  - dressing keeps clear of objectives;
  - secrets are paired.
- Bot: extend `tests/smoke_arena.gd` so it walks the new route, clears the rooms, finds the secrets and checks each hazard does its thing. All phases PASS with the dungeon's own run: `check.sh --spire` for the Spire, `--region <key> --at dungeon` for a later region's (the quick `--smoke` stops at the gate; `--full` never plays regions 2-3). A change to `FloorHazard` itself also needs the late hazard phase: `--split` once (`tools/sh/scope.py` says so).
- Look:
  - `tools/sh/render.sh screenshot /tmp/x.png <view>` for each new view (add views to `tools/screenshot.gd` as needed);
  - `tools/sh/render.sh dungeon_overview /tmp/o.png [normal|hard]` for a top-down overview.
- Docs: the dungeon's section in GDD 09 with its route, hazard table and screenshots. Then `verify-and-ship`.

## The Crucible (step 233, region 3)
Its look (step 274) is `LabDressing` + `LabKit`, not the Spire's kit: a new dungeon gets its **own** floor and wall style and its own
props. Recolouring another dungeon's `DRESSING` was the owner's complaint about region 3.
Model for a lab dungeon: `crucible.gd` (map and checks in `tools/crucible_map.py`; the unit test is `tests/unit/test_crucible.gd`).
- Lab hazards come from code, not the swamp markers: `L` laser gate (`_gate_at`, turned to its corridor), `y` low half-circle sweeper,
  `T` tripwire, `k` shock floor, `c` conveyor lane, `~` coolant vent (`_lab_hazard` sets `lab`/`heading` before the node is added).
- Security sweeps: `_sweep(room, "B", LaserHazard.Kind.SCAN)` makes a `LaserHazard.security` that wakes on the room's `sealed` and sleeps on
  `cleared` (and in `reset_unfinished_rooms`). No Voltoad or Cablestalker in a Normal sweep room; never the region's first ambush.
- The alarm (step 411): `CrucibleAlarm`, one per wing in `Crucible.ALARMS` (zone, boxes, Sentry posts); its wires are the map's `T` in the zone plus `REARM[n].wires`.
  Every loaded `LabAlarm` hears every Sentry (the field stays loaded behind the dungeon), so a new one must set `accepts`.
- Generators are `Valve`s (`_start_generator(k)`): they lower a lift stage (a pit with a rim, like the Hollow's vat), open a door, wake the
  wing's dormant `rearm_<n>` lasers (`LaserHazard.set_group_active`) and deploy Sentries at `REARM[n].posts`.
- A jump course's pool is `f` (blocked) with a bridge pair in the map script; `CrucibleCourses.climb` fills it (step 244). Lasers over a course are tall only: a low beam's 0.5 m is absolute, never reaching a platform. Breakers + fence: `_build_combination`; events: `CrucibleEvents` (kit dispatch by event set). Run `python3 tools/crucible_map.py` after edits.
- Bot: `check.sh --region aetherworks --at dungeon` (`_crucible_phase` in `tests/smoke_arena.gd`).
- Laser runs (step 295, GDD 14 "Laser runs"): `LaserRun` (`scripts/world/laser_run.gd`) builds the corridor in local space
  (`add_gate`, `add_low_sweeper`, `add_conveyor`, `add_obstacle` for courses/pools with a `no_land` span); give every run a
  `pace_issues().is_empty()` unit test (`tests/unit/test_laser_run.gd`); the rule is sized on the real gate wait (step 297):
  phase gates (`add_gate(x, offset)`) into a green wave for 6 and 5.1 m/s runners. Wire `spawner`, `finished` → `take_pay` + `LaserRun.record`, `hud.grade_banner`,
  `timer_text`, and the map (`_map_rect` of `footprint()` as `map_kind()`, "purge").
  Gallery: `render.sh laser_run_gallery out.png <run|caught|done|wide>`.

## Dungeon events (step 134)
Event spots are `e` cells in the text map (a room of at least 3x3 cells; mark spots the route doubles back through as `backtrack_cells`). Add a `DungeonEvents` node as a child (in the tree first), set `layout`, `rng`, `mode`, zone levels, call `build()`; wire `event_reward`, `shop_requested`, `enemy_spawned`, `chest_spawned` and `hud.minimap.event_marks = host.events`. A new dungeon: set `event_set` in `_init` (no set = no events at all), give the map 3-6 `e` alcoves off the route, add them to `_keep_clear()`, and add its set to `WanderEvents.FOES` and `DungeonEventKit.kinds_for`. Kinds, tuning and gallery: GDD 09 "Dungeon events", `dungeon_event_kit.gd`, `wander_events.gd` (the shared six), `crucible_events.gd`, `tools/event_gallery.gd`; staging in `event_stage.gd`.

## Distorted runs (step 161)
A dungeon may be built with a `Distortion` (GDD 22 "Built"): `DungeonBase._apply_distortion` hands it to every
room, hazard and the boss room's first wave. A new spawn path (a maker outside `AmbushRoom` / `_kind_maker`)
rolls with `VariantRoller.roll(rng, mode, 0, _variant_boost())` and calls `distortion.empower(e)` when set.
New modifiers are rows in `Distortion.MODS` plus one hook; never a hidden number (each needs a cue).

B13b (step 166): the other hooks. `_apply_distortion` reshuffles plain waves, mixes in the other dungeon's hazards
(`Distortion.DUNGEONS[...].mix`), seeds Creeping floor (`_spread_sources`, ticked in `_process`) and places the
roaming Rampager; the scene's `apply_look` dims the light and adds the lantern (Lanternlight). A boss takes a twist
through a `twist` var set in `Distortion.empower` (`SpireLeviathan`, `GloamMatriarch`): add the var,
read it at the boss's first frame, and set `boss_twists: true` for the dungeon. Test: `tests/unit/test_distortion_b13b.gd`.

## The Dawn Sanctum (step 322, region 4): the sanctum template
Model for a small sanctum: `dawn_sanctum.gd` (map and checks `tools/dawn_map.py`, test `tests/unit/test_dawn_sanctum.gd`, bot `check.sh --region skyreach --at sun`).
- One ambush only; the Sun set's hazards are taught alone in corridors (always awake), then combined in the ambush room (asleep until `sealed`).
- Puzzles use `MirrorPost` (interact turns a notch) and `SunDial`: before the Sunlens, a `SunHazard.beam` eye is the light (`mirrors_override`, and the dungeon's `_physics_process` feeds the dial while the eye is live).
- A chasm crossed by the Starhook: `f` cells + a `JumpCourse` pit (`safe_fixed` pad) + `StarAnchor`s (validate with `Starhook.validate`; the last anchor hangs over the far bank). Bot: chained `"hook"` waypoints; a route waypoint that sits near its own action target makes the bot oscillate, so give each walk-to spot its own waypoint.
- The Royal's arena stays empty until its row; a `debug_grant_*` stand-in gives the tool and opens the portal. `TestArena.dungeon_key` picks the sanctum; the bot sets it with `--at sun`.
- The bot must stop short of the return portal (entering it frees the dungeon before the checks run).
- A run in a secret room (step 672): `FlareRun` steps its own `SunHazard`s in `advance(delta, players)` and `restart`s them, so a unit test can walk it (`guide`) at two speeds in every
  mode. Walls inside a room stand on cell middles and answer `is_blocked`, or the grid paths go through them. Nothing in a secret room may be drawn above 2.5 m: it pokes through the roof.

- Two more (step 678, the Crucible's): `CrucibleTrial` is the base for a trial with a start plate, a chest sealed until a finish, grades, pay and a retry; fill in `_build`, `_begin`, `_step`, `_quiet`.
  A dungeon is built before it is in the tree, so call `prepare()` after `add_child`. A low bar needs about 11 m/s: one near running speed can't be jumped by someone running along with it,
  and two bars at once leave spots no jump clears. Enemies you spawn yourself in a hall longer than about 15 m need `can_leash = false` (as `AmbushRoom` does when it seals), or they give up
  and the round never ends. Play it by script in seconds before any render: `tools/screenshot_crucible_trials.gd`.

## The Moonwell Sanctum (step 323, region 4)
A region with several dungeons builds one by key: `TestArena.dungeon_key` (`moon`) and `current_dungeon_script()` read `RegionDef.dungeons[].dungeon_script`
(set it in `RegionDef.skyreach()`); the bot's start is `--region skyreach --at moon`. Bridges and chasms are map letters with no floor: list
them in `gap_marks`, put a `MoonHazard` bridge over each run (`chasm = true` for a span that is never there) and give every ledge a star
anchor within `Starhook.validate`'s sizing. Model: `moonwell_sanctum.gd` (map and reach check `tools/moonwell_map.py`; a "span" bot step waits for
the solid window, `lens` and `hook` steps cross the chasm). A dungeon event may raise a jump course on its `e` spot: route the bot to the alcove's mouth, never its centre.

## Region 4 sanctums (step 324)
A region with several dungeons builds one by `TestArena.dungeon_key` (`sun`/`moon`/`star`) through its `DungeonDef`
(script, title, records id and band all come from it); wire a sanctum with one line in `RegionDef.skyreach()`:
`d.dungeon("star").dungeon_script = StarfallSanctum`. Map characters with no floor (cloud gaps) go in `gap_marks`.
Model: `starfall_sanctum.gd` (map and checks in `tools/starfall_map.py`, test `test_starfall_sanctum.gd`); bot `check.sh --region skyreach --at star`
(`_starfall_phase`; it grants both tools in code, the fixture is untouched). A hook waypoint carries `anchor` and `to`;
a puzzle that counts hooks ignores a repeat of the node just hooked (`ConstellationBoard`).

## The Orrery Citadel (step 333, region 4)
Model for a long multi-wing dungeon: `orrery_citadel.gd` (map and checks `tools/citadel_map.py`, test `test_orrery_citadel.gd`, bot `check.sh --region skyreach --at citadel`, `_citadel_phase`).
It reuses the sanctums' pieces (Dawn's mirror room and chasm, Moonwell's veil chasm with a lens-shown anchor, Starfall's board); a third shrine is `shrine3` (checkpoint id `shrine3`, handled in `checkpoint_position`). A dungeon's waystone: `Waystone` with `attuned_prompt`, wired in `TestArena._make_dungeon` (`stone_attuned` makes `arrival_point()` start beside it). Arena contract constants sit at the top of the class for the boss session.

## Second floors (step 427; plan `docs/PLAN-knellborn.md`)
Extend `UnderFloor` (`scripts/world/under/`), model `sunken_belfry.gd`: `_way_out`, `_boss_gate`, `_hall` / `_path` (levels and the Elite are set for you), `_chime` at each puzzle's end, `_boss_hall(ch, kind)`.
Set the region's `lower` in `RegionDef`, the stair's clear spot in `UnderTrip.STAIR_AT` and the boss's phase lines in `UnderTrip.PHASE_LINES`; nothing else in `TestArena` changes.
A puzzle is its own node with a pure `advance(delta)` (unit-testable), a `said(text)` signal, and a `_bot_*` step in `route()` (`do`: Callable(player) -> bool; `retry`; `leg` marks where a fall resumes).
Second model: `wether_barrow.gd` (step 434). A map tool per floor (`tools/barrow_map.py`) prints the MAP and checks reach. A room that doesn't seal, or has been won, has no camera frame of its own: give a live puzzle one (`puzzle_frame`).
Lessons: anything that can fail on its very first tick must set its "running" state before that tick, or the player is locked out (the sap tap); test "fail, then try again" for every puzzle. Test a walking puzzle with the walker stopped by the same walls. Exact steps in the bot's route are `"straight": true` (no grid walk).
A boss moved by its position (a rush) is a wall that carries players: `Knellborn._pass_players` lets it through them; test with real physics, `royal_run` has none. Several `check.sh` at once: give each its own `SF_LOGS`, they share log names.
A new Knellborn: `PatternMove` lists (shape `"run"` = something runs down a lane), its signature static for any `Knellborn` (add it to `Knellborn.signature`, and a clip for it in every other Knellborn's `clip`), `boss_hits -- boss=knellborn` and `royal_run -- boss=<kind> mode=1` against Tolmarrow's numbers.
Words read at puzzle distance: `BarrowKit.sign_text` (ordinary labels fade at 30 m). Things that hurt are red, never the pale blue of friends. Look at the boss's own moves staged: `screenshot_under <dir> gloamfen drive,cross,crossing`, `aetherworks hammerfall,sweep,vents,live`.
Third model: `strike_floor.gd` (step 438): a board puzzle whose answer is *any* wiring that works (check the result, not one solution) and prove by test that it can't start solved. A boss that chases with its blows is `Hammerfall` (its stand point is tried round the mark so it stays inside the walls); a turning bar is shape `"turn"`. A signature's rings are NEUTRAL, or ring and move add up to a Jolt that holds you for the next one. `CreatureModel` has keyed `tail`/`curl` channels: solve them with a few lines of forward kinematics so the tip lands on the mark.
Fourth model: `nadir.gd` (step 445): ground you can't see needs `UnseenBridge.HIDDEN` on its body (the landing marker would give it away) and `f` cells the grid walker treats as blocked. A walk in moving shade is a pure `shaded(p, t)` with a walker test from several clocks. Region 4 has no dungeon of its own until a door is chosen: `SmokeUnder.above` builds the Citadel for the bot and the pictures. A room's lights are put out by a node in the group `darkens` with a `dark` value 0..1. A closure stored in a move that captures the move leaks it: hold a `weakref`.
Pictures of a boss by its own clock: `screenshot_under <dir> skyreach cut,resound,again,starfall`; never ask for the plain hall (`M`) in the same run, it clears the boss away.
Everything a puzzle asks you to watch must fit one screen (about 20 m wide from the game camera). Look with `render.sh screenshot_under <dir> <region> stair,Q,H,...`; bot `check.sh --region <key> --at below`.
- **Other modes** (step 452): a floor is also reached Distorted and on Overload. A puzzle whose timing leans on a hazard overrides `_apply_distortion`/`_can_spread` (the Bell Rope); keep the hub free of puzzles
  (Borrowed floor uses it). Run `tools/under_modes.gd -- region=<key>` (~1 min) after a new floor or a change to the stair. In any check that kills a boss, stand away from where the portal opens: walking in frees the dungeon
  and the next call on it crashes Godot.
