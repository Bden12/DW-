# 14 · Floor hazards & dungeon themes

In the homage's dungeons the floor fights you too: electric tiles and other traps mean a corridor is something you time and read, not just walk down. **Every dungeon gets floor hazards that match its theme.** This page lists the shared rules, the hazards that are built, and the themed sets planned for future dungeons.

The code lives in `scripts/world/floor_hazard.gd` (`FloorHazard`). A new hazard is a new `Kind` with its own update and visual. It's placed by a marker character on the dungeon's text map (see [09](09-world-dungeons.md)), or from code for hazards inside rooms.

## Rules every hazard follows
1. **Readable before it hurts.** Every damaging hazard warns first: a flicker, a red telegraph circle, a hiss. No hazard ever hits without its warning. Red means danger (see [docs/art](../art/README.md)).
2. **Out-step it, don't out-tank it.** Damage is a **share of max HP**, so hazards stay relevant at every level. Defense and Spirit don't reduce it. The **matching elemental resistance** does, which gives armor and chips with resistances a real job in themed dungeons.
3. **Players only.** Enemies ignore hazards. That makes "fight on the safe ground" a decision, and stops enemies from being lured onto traps for free kills. A later "lure" variant could change this deliberately.
4. **Teach, then combine.** A hazard's first appearance in a dungeon sits on a quiet corridor where you can watch it cycle. Later it overlaps a path ambush, sits in an ambush room, or covers the way to a lever.
5. **Three to four per dungeon.** Use one signature hazard (shown off most), one or two supporting ones, and optionally one shared hazard from another theme. That keeps each dungeon's floor recognisable.
6. **On the map.** Hazards show on the minimap and full map as outlined tiles in their own colour, so they read as ground, not items.
7. **Difficulty (step 26).** On Hard and above: the dead windows are 20% shorter (a shock panel's dead time, a vent's quiet time between bursts, a spore trap's re-arm), every hit takes a 50% bigger share of max HP, and more hazard cells are placed (map markers that only exist on Hard, like the cracked wall). Overload multiplies the share again by its damage scaling, at most ×2 (`Tuning.OVERLOAD_HAZARD_CAP`, step 400). **Warnings never get shorter**, so rule 1 holds on every mode. In code: `FloorHazard.dead_mult` / `share_mult` (`HARD_DEAD_MULT`, `HARD_SHARE_MULT`), and a hazard is told its dungeon's mode by `FloorHazard.make`.

## Building blocks
Most hazards are one of a few patterns with a theme painted on. New ones should reuse these:

| Pattern | How it behaves | Built as |
|---|---|---|
| **Cycling tile** | dead → warning → live on a timer, with a phase offset per group so the danger moves in waves | Shock panel |
| **Erupting point** | a red circle fills on a timer, then a burst (damage, push) | Geyser vent |
| **Pressure trap** | idle until stepped on → warning → effect → spent → re-arms | Spore trap |
| **Zone** | always on while you stand in it: a slow, a drain, a status | Mire |
| *Line sweep* (planned) | a telegraphed line across a corridor fires on a timer: jets, rolling boulders | uses `AttackTelegraph.line` |
| *Falling* (planned) | a circle under a ceiling feature, then something drops | `AttackTelegraph.circle`, no timer pattern |

## Built
| Hazard | Theme / element | Pattern | Effect | Where |
|---|---|---|---|---|
| **Shock panel** | Flooded ruin · Thunder | cycling tile (2.0 s dead, 0.8 s red warning, 1.6 s live) | 6% max HP every 0.5 s while live | Drowned Spire |
| **Geyser vent** | Flooded ruin · Water | erupting point (3.2 s cycle, 1.0 s warning, 1.8 m) | 10% max HP and a throw of about 3 m | Drowned Spire |
| **Mire** | Flooded ruin / swamp | zone | half speed | Drowned Spire |
| **Falling crystal** `DeepFall` | Lantern Deep · Ground (step 422) | cycle: quiet 3 s, a red ring closes 1.2 s under a growing shadow, it lands (2.2 m) and lies 2.6 s | 14% max HP, never the killing blow above 15% HP | Crystal Galleries (GDD 20) |
| **Rockfall** `DeepFall` | Lantern Deep · Ground (step 422) | the same, three boulders (1.6 m) 0.45 s apart along a line: walk out sideways | 9% max HP each | Fossil Beds (GDD 20) |
| **Pipes** `DeepFall` | Lantern Deep · Ground (step 446) | the same rings, three in a line 0.45 s apart: the columns come up out of the floor | 9% max HP each, and throws you off | Basalt Organ (GDD 20) |
| **Breath** `DeepBreath` | Lantern Deep · Ground (step 446) | a rising note while a lane fills for 1.3 s, then 1.8 s of wind: step out sideways | 3% max HP once a breath; carries you and enemies down the lane at 7.5 m/s | Basalt Organ (GDD 20) |
| **Shock bed** `FloorHazard.quartz` | Lantern Deep · Thunder (step 422) | the shock panel as charged quartz, three in a run, 0.7 s apart | as the shock panel | Crystal Galleries (GDD 20) |
| **Quicksand** | Hidden room (step 270, Sinking sands, GDD 09) · none | zone with a sink meter | a little slower (`SAND_SLOW` 0.8); standing or crawling (under `SAND_MOVE_SPEED` 3 m/s) fills the meter in 4 s (sand rising up the model, a muffled heartbeat that speeds up), moving on, jumping or a stone slab bleeds it. Full: dragged under, spat out at the entrance **Sand-choked** (-10% attack speed for the dungeon). A vortex later adds a pull toward the plinth (`SAND_PULL`) | `FloorHazard.Kind.SAND`, per cell of the sinking-sands room |
| **Spore trap** | Swamp · Dark | pressure trap (0.8 s hiss since step 123, 3 s cloud of 2.5 m, re-arms after 4 s) | **Poison**: 2.5% max HP a second for 6 s (15% if you step straight out). Staying in the cloud keeps refreshing it, and it keeps ticking after you leave | Gloamfen (the spore flats and the loop) and the Blightroot Hollow (taught alone on the entrance corridor, then in the hall and the combination room) |
| **Toxic pool** | Swamp · Dark | zone (step 123) | half speed; wading in froths it for 0.5 s (the warning, with a thin red outline), then a refreshed **Poison** of 1.5% max HP a second (weaker than the spore cloud's 2.5%) for as long as you stand in it; it keeps ticking after you leave | Gloamfen (the Gloam Mere and bubbling pools along its edge) and the Hollow (north pool, rooms `N` and `D`, the Rot Tide event); the Matriarch's **gloom** is the same rot, but creeps, joins up and burns (step 577, GDD 18) |
| **Grasping roots** | Swamp · Ground | pressure trap (step 123: 0.8 s rustle with a red ring at the 1.5 m reach, a 0.4 s snap, re-arms after 4 s) | **Bind** for 1.5 s (refreshed, never stacked past 1.5 s, shortened by Ground resistance): you can't move but you can still swing and cast. No damage. **Never in a Normal ambush room**; never on a jump takeoff or landing platform | the Hollow's west gallery only and Gloamfen's fen cells (never in a room a Rootstalker fights in on Normal) |

![The toxic pool and roots warning, and a spore trap hissing](../screenshots/s123-swamp-warn.png)
![The toxic pool boiling, the roots snapped shut, a spore cloud](../screenshots/s123-swamp-live.png)

**Switching hazards on and off (step 123, for valves).** Every `FloorHazard` has `active`, `set_active(on)` (it cancels a hiss, cloud or warning; off hazards do nothing and look drained: dimmed surface, flat grey roots, shrunken caps, no bubbles or steam), a `toggled(on)` signal, a `tag`, and `FloorHazard.set_group_active(tree, tag, on)` to switch a valve's whole set. `look()` says how a hazard reads: `off`, `idle`, `warn` or `live`.

**Map markers for the swamp (step 123):** `FloorHazard.MARKERS` maps `t` toxic pool, `r` grasping roots, `s` spore trap. The Spire's own letters are `x v m` and its secrets `W X Y V`, so a swamp dungeon's MAP can use these without a clash. On the minimap the toxic pool is a green tile with a ring and the roots a brown tile with a cross, so colour is never the only signal (GDD 16).

### The lab set, built (step 216, plan row R3-02; [PLAN-region3.md](../PLAN-region3.md))
`LaserHazard` (`scripts/world/laser_hazard.gd`) is the first *line sweep*; coolant vent, conveyor and the lab shock floor are `FloorHazard` kinds/flags. `DungeonBase._laser(h)` adds one with its map footprint (`lasers`, `laser_hit`).
| Hazard | Pattern | Effect |
|---|---|---|
| **Laser gate** `LaserHazard.gate` | cycle: dead 1.6 s (×0.8 Hard), dashed countdown line + lit posts 0.7 s, live 1.0 s; tall | 12% max HP (Fire resistance) + Burn, once per live window |
| **Sweeper** `sweeper(low, half)` | an arm turning at a tip speed of 4.5 m/s; half circles turn back; **low** = 0.5 m (jump), tall = walk round | same; floor arrows sweep to where the arm will be 0.7 s ahead |
| **Tripwire** `tripwire` | amber line, always visible, 0.5 m high | no damage; `tripped` (the alarm hook, R3-06); a jump clears it; `broken` = silent |
| **Security sweeps** `security(kind, room)` | scan bar, twin, cross, ring, rotor, rotor+bar, pair (two turning bars), box (four bars closing to a 3 m square; Specimen Zero's gates, with `rest_mult` / `speed_mult`, GDD 18); idle until `set_active(true)` (doors slam); rails light 1.2 s, bar 5 m/s, ≥4 s between beams (3 s Hard) | 10% max HP + Burn; low beams |
| **Coolant vent** `FloorHazard.Kind.COOLANT` | the vent's cycle and circle | 8% max HP (Water), **Chill**, a short shove |
| **Conveyor** `Kind.CONVEYOR` | zone, 3 m/s along `heading`, `reverse_conveyor()`; enemies are `knock`ed | none |
| **Lab shock floor** `FloorHazard.lab = true` | the shock panel over cable, aether-blue arcs | as the shock panel |
**The look** (step 648): the live beam is the only bright line, so lines count beams. A dim strip lies on the floor under it and threads tie it down: a low beam is knee high with small posts, a tall one a full see-through curtain. A moving beam's warning is small floor arrows sweeping to where it will be in 0.7 s; a still one's (a gate, a sweep's rails) is a dashed line that fills in. Never a second solid line. Every kind: `tools/sh/render.sh laser_sheet <out_dir>`.

Rules in code: a beam hits where the beam's 0.15 m plus the body's 0.8 m overlap; a **low** beam only while the feet are below 0.5 m (`beam_hits`); a jolted (`PlayerController.is_jolted`) or Bound player is skipped (they cannot jump); one pass hits once (1.5 s); from above 15% HP a laser never kills in one hit. Sizing unit test (`tests/unit/test_r3_02_lasers.gd`): a held jump keeps the feet above 0.5 m for ≥ 0.6 s, a bar at 5 m/s overlaps the body 0.19 s, a tap-hop does not clear it. A low sweeper's route must sit beyond `min_route_radius()` so the beam crosses at ≥ 4 m/s. Switching: `tag` + `LaserHazard.set_group_active` (and `FloorHazard.set_group_active` reaches both). Map: `laser` (dashes), `tripwire` (dots), `coolant` (ring), `conveyor` (arrow). One codex entry for lasers (`Records.LASER_MET`). Gallery: `tools/sh/render.sh hazard_gallery out.png <idle|warn|live> lab`. Sound: the lab set reuses the shock crackle/zap for now; a proper hum belongs to the `sfx` pass.

![The lab set warning: laser gate, tripwire, scan bar rails, coolant vent, conveyor](../screenshots/s216-lab-warn.png)

### Laser runs (step 295, plan row R3-22; [PLAN-region3.md](../PLAN-region3.md) "Laser runs")
A **laser run** (`LaserRun`, `scripts/world/laser_run.gd`) is a long corridor near a district's relay. Built in
local space: the entry arch and shutter at x = 0, the start plate `LASER_RUN_WALL_GAP` + 1 m in, the kill-switch console at the far end.
- **Start:** use the plate (a blue ring, a prompt with the grade times): a klaxon (`run_klaxon`), the shutter slams, the run's
  own lasers and conveyors wake (all tagged `laser_run_<id>`, so their phases restart with the run: phased gates are exact).
- **Purge wall:** vertical red bars (a shape, not the beams' dashes) at `Tuning.LASER_RUN_WALL_SPEED` (4 m/s; you run 6),
  waking `LASER_RUN_WALL_GAP` (8 m) behind the plate. Its tell is on from the first moment: a barred floor band 2 m ahead of it
  that beats faster as it nears you, and a hum (`purge_hum`, one per beat, pitched up with closeness). It pauses while you are
  jolted or Bound (the security sweeps' grace). `boost()` speeds it up 20% for 3 s (the Test Range's tripwires, R3-23).
- **Caught:** one hit of `LASER_RUN_WALL_SHARE` of max HP (Fire resistance and the Insulated perk cut it), **never the killing
  blow** (it leaves at least 1 HP; no Burn below 15% HP), plus Burn. Then a throw (`launch_arc`) at least `LASER_RUN_THROW` (6 m)
  past the wall, onto the first spot no run laser covers now or within 1.4 s (`LaserHazard.danger_near`) and outside every
  obstacle's `no_land` span; never back. The wall then holds still and cannot hit for `LASER_RUN_HIT_AGAIN` (1.5 s). You can
  always finish, hurt and slower. The wall checks players only: lasers never hurt enemies (D3).
- **Kill switch:** every run laser and conveyor powers down (`power_down`, the strip lights go dark), the shutter opens, the run
  grades the time. Grades: a run's own `grades`, or `Tuning.LASER_RUN_GRADE_MULT` (2.0 / 1.55 / 1.25) × its **pace time** (the
  clean line of the pace rule below). Pay by grade
  (`LASER_RUN_SHARDS`, `LASER_RUN_GOLD`) once per trip (`take_pay`); `LaserRun.record` saves the best time per run
  (`PlayerProgress.laser_run_best`) and the first Gold (`laser_run_gold`; the host rolls a schematic `LASER_RUN_FIRST_GOLD_SCHEMATIC`
  of the time, else a relic). HUD: `hud.grade_banner(text, marks)`, the grade word and 1-3 lit marks (not colour alone);
  `timer_text()` feeds the HUD timer.
- **Adds:** `Tuning.LASER_RUN_ADDS[mode]` (one list per `Enums.Mode`): none on Normal, two Splicerlings on Hard, plus a low drone
  scan bar (`"sweep"`) from Very Hard; enemies come through the host's `spawner`.
- **Repeat trips:** `lit` (the relay is on) leaves the corridor dark and safe; the plate then offers a re-run for a grade.
- **The Grounds' three runs** (step 300, R3-23; reworked in step 647; `GroundsRuns`, `scripts/world/grounds_runs.gd`; map glyph `r`
  marks each start cell): **64 m** long, 4 m wide, built with their own walls. **Gardens** (north from (6,39)): two gates, a coolant
  vent, a low sweeper, then two half-width vents to weave between, a gate and a sweeper. **Test Range** (east from (25,9)): gates, two
  tripwires (each calls `boost()`: the wall runs 20% faster for 3 s), a low sweeper and a low bar sliding side to side. **Reactor
  Yard** (south from (40,27)): a belt with you, a gate, shock grating, a belt against you, two **half gates** to step round, a belt
  and a gate. Gate phases are set so a 6 m/s runner meets each in its dead window. The pace rule is a unit test on every mode. A
  finished run pays through `event_reward`, shows the grade banner, saves its best time and, on a first Gold, rolls a schematic or a
  chest-table find. Lighting the district's relay turns its corridor dark and safe (the plate then offers a re-run).
- **How it explains itself** (step 647): a lit arch at the way in with the run's name, what starts it and what it pays; arrows on the
  floor to the blue plate; arrows on the wall tops pointing back to the arch (hidden while you run); a sign on the back wall pointing
  to the other end; the console reads "DEAD: start the run at the entry arch" until a run is on. Walls stop you to 3 m and are drawn
  1.8 m tall (0.7 m on the camera's side of an east or west run), so no landing or warning line hides behind them.
- **Turned corridors** (step 647): `LaserHazard` and `FloorHazard` work in world axes, so a turned run's children cancel its turn
  (`LaserRun._square`). Until then the north and south runs' gates lay along a side wall and their belts pushed sideways. The runs
  also stood 1.3 m under the floor (`height_at` is the rock mesh under it) with a ruin column just inside each entrance. A test per
  thing in `test_grounds_runs.gd`.
- **Pace rule** (`pace_issues()`, unit tested for every run; **sized on the real wait**, owner's pick, step 297): a runner at
  6 m/s **and** one at 5.1 m/s (85%: a heavy form, a Chill) stay ahead of the wall at each obstacle and at the console. At a
  gate they cross only in its dead window with 0.35 s to spare (`PACE_CROSS`), else wait for the next one (`gate_wait`, never
  more than a cycle). A run's lasers restart with `start()`, so that wait is exact: **phase the gates** (`add_gate(x, offset)`)
  into a green wave for a runner who keeps moving, and gates can sit back to back. Conveyors are crossed at run speed ± 3 m/s;
  every `add_obstacle` costs its `cost`. A badly phased pair (each closing as you arrive, ~2 s waits) fails the rule (test).
  Grades default to `LASER_RUN_GRADE_MULT` (2.0 / 1.55 / 1.25) × the 6 m/s line's time.
- **Grade times** (step 647): measured by `tools/laser_run_times.gd`, which plays each run with the move and jump buttons. Its careful
  line took 8.3 / 8.3 / 11.7 s (Gardens / Test Range / Reactor Yard), a run that never waits 7.5-8 s with 1-2 hits; the wall reaches
  the console at 15.5 s. Gold 12 / 11.5 / 14.5 s, Silver 15 / 14.5 / 18.5 s, Bronze 19 / 19 / 24 s (`GroundsRuns.GRADES`). **No
  person has run them yet**: these are a bot's times with room added. Normal and Nightmare measured alike; adds were switched off.
  The longer runs have new save ids (`aw_*_2`), so 34 m records stay in the save without standing against them, and the first Gold
  pays its find once more.
- **Building one:** set the run's `rotation.y` before it enters the tree; `add_gate(x, offset)`, `add_half_gate(x, side)`,
  `add_low_sweeper(x)`, `add_slide_bar(x, span)`, `add_floor(kind, x, span, z, wide)`, `add_conveyor(x0, x1, with_you)`,
  `add_obstacle(x, kind, cost, no_land)` for anything else (a grate course, a pool). Map: `map_kind()` "purge" (upright bars), `footprint()`.
  Gallery: `tools/sh/render.sh laser_run_gallery out.png <run|caught|done|wide>` (`LaserRun.gallery()`: two phased gates, a
  conveyor against you, a low sweeper). Tests: `tests/unit/test_laser_run.gd`.

![A laser run: the purge wall's bars and barred band behind you, the gate's warning line ahead](../screenshots/s295-laser-run.png)

![A spore trap's cloud, just after it burst](../screenshots/s12-poison.png)

### The Sun set, built (step 313, plan row R4-10; [PLAN-region4.md](../PLAN-region4.md) "Hazard sets")
`SunHazard` (`scripts/world/sun_hazard.gd`, Fire; `DungeonBase._sun` adds one with its map shape and `sun_hit`). Same rulebook as the Moon set: warn first, players only, a share of max HP cut by **Fire** resistance, never the killing blow above 15% HP, Hard shortens only the quiet part. Palette: gold-white light, red only where it hurts.
| Hazard | Pattern | Effect | Map shape |
|---|---|---|---|
| **Sunbeam** *(signature)* | a sun-eye fires a flat beam (`SunLens.trace`, up to 4 bounces) that **reflects off `SunMirror`s**; 2.5 s quiet, a **red dashed line** over the whole path for 0.7 s, then the light for 0.5 s. `turning` mirrors step one notch per cycle; a Sunlens puzzle turns them by hand | 12% max HP and Burn, once per cycle | `sunbeam`, rays |
| **Glare zone** | a sunlit patch with a rising shimmer; 1.5 s inside heats you (a hum), then a Burn stack (3% hit) each second; `shades` rectangles are safe and cool you twice as fast; leaving cools you | Burn | `glare`, sun |
| **Solar flare** | 3.0 s quiet; a red closing ring for 1.0 s, then a 0.4 s burst, radius 2.5 m | 10% max HP and Burn | `flare`, burst |
- **Together in a run** (step 672): the Dawn Sanctum's flare run (`FlareRun`, GDD 09) is a glare that grows behind you, pillars for shade and flares on one beat. It steps
  its own hazards and starts them with `SunHazard.restart(offset)`, so every try plays the same beat.
- **A floor that fires in patterns** (step 678): the Crucible's Trial of the Grid (`GridTrial`, GDD 09) lights the safe tiles and hatches the rest. Its laser bar crosses at 11 m/s: near running
  speed a bar stays under someone running along with it for longer than a jump lasts.
- **Sounds:** `sun_beam`, `sun_flare_warn`, `sun_flare` (the beam's warning reuses `moon_chime`; the glare reuses `glare_hum`, `glare_burn`). Gallery: `tools/sh/render.sh hazard_gallery out.png <idle|warn|live> sun`. Tests: `tests/unit/test_sun_hazards.gd`.

**Execution rules for the three star sets (step 386).** What is drawn is what hits: a beam is a `LightBeam` on the traced path itself, its
warning is `FloorDashes` on the floor, a wave is a `WaveRing` as wide and tall as the band that hurts, a constellation line hangs at the
height that must be cleared. A live line is red. A moon-phase plate moves a bridge's cycle with `MoonHazard.shift_phase`, so a span
you could stand on still gives its whole red second. Every fall (cloud gap, bridge, the Sovereign's broken floor) comes back through
`FallReturn`: only onto ground that stays (never a moonlight span), 0.6 m in from the edge, all speed gone, behind a short cloud veil.
A puzzle's sun-eye sets `guide`: a faint gold line shows its path between pulses, and one pulse that lands locks the dial
(`DungeonBase.PULSE_WARMS`). A `SunMirror` reflects from its bright face only; its back is dark stone and a gilt pointer shows its facing.

![The Sun set in the gallery, warning: the red dashed beam bouncing off a mirror, the glare zone](../screenshots/s313-sun-hazards.png)

### The Moon set, built (step 306, plan row R4-11; [PLAN-region4.md](../PLAN-region4.md) "Hazard sets")
`MoonHazard` (`scripts/world/moon_hazard.gd`, Water; `DungeonBase._moon` adds one with its map shape and `moon_hit`). Four hazards, one rulebook:
warn first, players only, a share of max HP cut by **Water** resistance, never the killing blow above 15% HP, Hard shortens only the quiet part.
| Hazard | Pattern | Effect | Map shape |
|---|---|---|---|
| **Gravity well** *(signature)* | 3.0 s quiet; a violet swirl and a **red inner ring** closing over a 2.0 s pull toward the centre (3 m/s, out-walkable: that pull is the warning); a 0.5 s push outward (9 m/s) | 8% max HP once per cycle, only in the 1.4 m core | `well`, a spiral |
| **Moonlight bridge** | solid 4.0 s, then a red flicker (the span blinks) and a chime for 1.0 s (still solid), then gone 2.0 s; `phase_offset` staggers a row; a pale dashed outline marks where it returns | a fall puts you on the last safe ground, 8% max HP | `moonbridge`, rungs |
| **Tide ring** | 2.5 s quiet; a red ring closes over 0.9 s; a 0.5 m wave rolls out at 4.5 m/s to 9 m; **jump it** | 10% max HP and Chill; a jolted or Bound player is skipped (cannot jump) | `tide`, waves |
| **Low gravity** (zone) | a pale dashed outline with motes drifting up; `PlayerController.set_low_gravity(1.6)` while inside (jump speed / 1.6, gravity / 1.6 squared) | none: jumps hang about 1.6x as long at the same height (`MoveFeel.jump_arc(.., hang)`) | `lowgrav`, up chevrons |
- **Tide sizing** reuses the low-beam rule: height `LaserHazard.LOW_H` 0.5 m, thickness `BEAM_W`, speed at least `MIN_CROSS_SPEED` 4 m/s; a held jump clears it with a window of 0.4 s or more (unit test), a tap-hop does not.
- **Low-gravity course sizing:** the apex is unchanged, so the rise and gap caps stay, but a jump carries about 1.6x further: `JumpCourse.low_gravity` (set it to `MoonHazard.LOWGRAV_HANG`) makes `validate()` require landings `JUMP_LAND_DEPTH` x hang deep (3.2 m).
- **Sounds:** `moon_well`, `moon_chime` (bridge warning, tide ring start), `moon_gone`, `moon_tide`. Gallery: `tools/sh/render.sh hazard_gallery out.png <idle|warn|live> moon`. Tests: `tests/unit/test_moon_hazards.gd`.

![The Moon set in the gallery, warning: well with its red inner ring, the flickering bridge, the tide ring's reach, the low-gravity zone](../screenshots/s306-moon-hazards.png)

### The Star set and the sky, built (step 314, plan row R4-12; [PLAN-region4.md](../PLAN-region4.md) "Hazard sets")
`StarHazard` (`scripts/world/star_hazard.gd`, Thunder; `DungeonBase._star` adds one with its map shape and `star_hit`). Same rulebook as the Moon set: warn first, players only, a share of max HP cut by **Thunder** resistance, never the killing blow above 15% HP, Hard shortens only the quiet part.
| Hazard | Pattern | Effect | Map shape |
|---|---|---|---|
| **Falling star** *(signature)* | 2.5 s quiet; a red ring closes over 1.2 s while the star drops; it lands (0.3 s burst, 2.5 m radius) | 14% max HP and Shock, once per star; **the crater is a `StarAnchor` for 6 s** (2.2 m over the crater; hang you 1.6 m under it) | `starfall`, an asterisk |
| **Constellation line** | star nodes (`StarNode`) joined in order; each line tells 0.7 s (thin red flicker) then lives 1.0 s, one after the other, after a 1.6 s quiet (laser-gate timing); a low line is 0.5 m (jump it), a tall one 2.4 m | 12% max HP and Shock; a blow **or a Starhook grab** (each node carries an anchor 2.2 m up) breaks a node and its lines go dark | `constellation`, linked dots |
| **Cloud gap** | a pale dashed outline over a gap in the cloud sea | a fall returns you to the last safe ground for 8% max HP (plan decision D10); an enemy that sinks into the sea is set back where it first stood (no isle has a wall; step 345) | `cloudgap`, cloud bumps |
| **Updraft** | a cool-white column of rising air, 1.6 m radius | lifts you 6 m (`lift_speed()` solved against the real jump gravity); not again for 1.2 s; movement only | `updraft`, an up arrow |
- **Sizing:** the crater anchor is within `Tuning.HOOK_RANGE` of ground beside it and 6 s covers a full flight and hang; node anchors are in reach; the low line is below the jump apex and the tall line above it (unit tests).
- **Sounds:** `star_fall`, `star_crash`, `star_updraft` (new); lines reuse `star_node_charge` and `constellation_zap`. Gallery: `tools/sh/render.sh hazard_gallery out.png <idle|warn|live> star`. Tests: `tests/unit/test_star_hazards.gd`.

![The Star set in the gallery, live: the crater glow, the live constellation line and a tell-less idle one, nodes with anchors, the cloud gap and updraft outlines](../screenshots/s314-star-hazards.png)

## How hazards look and sound (combat overhaul step E)
**What's wrong now.** The shock panel is a dark slab with copper rails and three white bars spun every frame: it reads as a conveyor, not a live floor, and its warning (amber) and live (amber/blue) colours break the palette (blue means safe). The geyser's stone collar (1.1 m) is smaller than its reach (1.8 m), so the reach only shows during the warning. The mire is a flat box with five spheres. The spore plate is a green-lit slab under violet balls. No hazard makes a sound.

**Where the looks come from.**
- *Shock panel:* an electrified grating, the way a third rail or a flooded deck plate is dangerous: a flush metal lattice under a film of water. Genre floor tiles that shock all read the same way: the tile's own pattern lights up, and live electricity is jagged arcs hugging the surface, not rotating objects.
- *Geyser vent:* real geysers "preplay" before they blow: the pool surges and overflows, steam puffs, the ground rumbles. Their spray leaves a wet ring, which is a natural reach marker.
- *Mire:* a bog: glossy dark peat water with scum, reeds and slow gas bubbles, a soft edge rather than a box. Stepping in throws up ripples and mud.
- *Spore trap:* a puffball fungus bursts into a cloud when pressed. Genre gas clouds that read well are low, rolling and slightly opaque, with a visible edge on the ground.
- *Reading at game-camera distance:* motion and value contrast carry further than detail or hue; lines thinner than about 0.15 m vanish; a warning should change shape or move, not only change colour; and big glowing red areas drown everything else (art README: no large red glow).

**Three kinds of floor danger, told apart by shape.** Steps A–D added brighter swings, denser packs and on-death bursts, so the ground must stay calm until it matters.

| What | Shape | Colour |
|---|---|---|
| An enemy's attack (`AttackTelegraph`) | a thin red rim with a red fill that grows from the centre to the rim; the hit lands when it touches | red |
| A floor hazard's warning | the hazard's own outline: the panel's border and lattice, a closing ring at the vent's reach, a ring at the spore cloud's reach | red |
| A field an enemy placed (`FieldEffect`) | red rim, dark fill with a slow pattern for its status, the status icon | red rim, dark fill |
| Safe / friendly | | blue |

Idle hazards carry **no red**: they are drawn in their theme's materials with a small harmless tell (a spark, steam, a breathing cap) that says what they are. Only thin lines carry emission above the glow threshold (1.4); fills stay below it.

**Each hazard's states** (timings unchanged):

| Hazard | Idle | Warning | Live |
|---|---|---|---|
| Shock panel | a flush iron grating under a thin water film; now and then a tiny storm-yellow spark at one node; a low hum | the border and the grid slots light red from the edges inward, flickering faster to the end; a rising crackle | jagged storm-yellow arcs (`#FFEB4D`, Thunder's glow) jump between grid nodes just above the water, renewed several times a second, with a few sparks; red border held; a snap as it goes live and a loud buzz while live |
| Geyser vent | a cracked stone collar round a dark pool, slow steam wisps, a darker wet ring on the floor at its full 1.8 m reach | the pool bubbles and rises; a red ring at the reach closes inward over the 1.0 s; a rumble and gurgle | a white water column with spray, a splash ring rushing out to the reach; a roaring hiss; then the pool drains and steams |
| Mire | glossy dark peat water with scum, a soft edge and reeds at the lip; slow bubbles | (not damaging, so no red) | ripples from your feet, mud flecks, squelching steps (`step_mire`) |
| Spore trap | a mound of fat puffball caps that slowly breathe | the caps swell; a red ring snaps out at the cloud's 2.5 m reach; spore jets and a hiss | a low rolling violet cloud (soft billboards, about 1.2 m high) with a tinted ring on the ground at its edge; a soft whump; spent caps hang grey and slowly fill again as it re-arms |

**Shared parts, so everything on the ground matches** (`GroundFx`, `scripts/visuals/ground_fx.gd`):
- `ground_fx.gdshader` draws every flat gameplay shape: circle, rectangle, line or wedge, read from the mesh's local XZ (so a disc lifted onto uneven field ground works too), in four modes: **fill** (grows from the centre to the rim with a bright front; enemy attacks and spawn tells), **closing** (a ring closes from the reach to the centre; hazard warnings; run backwards it is the geyser's splash), **crawl** (a held rim with slow dashes over a drifting fill; enemy fields, the spore cloud's edge) and **stain** (a soft dark patch; the vent's wet ring, the mire's damp edge). `AttackTelegraph`, `FieldEffect` and the spawn tells (`SpawnStyle`) all use it.
- `hazard_surface.gdshader` is the lit floor of the grating, the vent pool and the mire, kept in the opaque pipeline (alpha scissor) so SSAO and the approved lighting work on it.
- Particle presets (one draw call each, small counts): sparks, steam, spray, spores, spore jets. The spore trap's cloud and a Mirebulb's death cloud are the same cloud.
- Visual animation runs in `FloorHazard._process`, apart from the gameplay clock (`advance`), so looks can never change what a hazard does.
- A hazard is at most 3 draw calls when idle (grating, plus an idle spark now and then; vent: stain, collar, pool, steam is 4 while it steams).

**Sounds** (`SfxSynth`, played at the state change, never on a timer): `shock_crackle` as a panel starts warning, `shock_zap` (a snap and a buzz over the live window) as it goes live, a quiet `shock_hum` as it goes dead, and `shock_tick` with each idle spark; `geyser_rumble` with the closing ring and `geyser_burst` with the spout; `spore_hiss` and `spore_burst`; `step_mire` in the mire, and `step_metal` on a grating.

![The hazards idle, warning and live, and the telegraphs, a field and a spore cloud, at game-camera distance](../screenshots/stepE-hazards.png)

**Checking the looks:** `tools/sh/render.sh hazard_gallery out.png <idle|warn|live|off> [hazards|swamp|ground]` sets the four hazards (or the telegraphs, a field and a cloud) side by side on the Spire floor at game-camera distance, frozen in one state.

**Gameplay check.** No change to timings, damage or resistances is needed. Two notes: the geyser's reach is only learnable during its warning (fixed by the wet ring, a visual change), and the spore trap's 0.6 s hiss is the shortest warning in the game: at 6 m/s you can step back off the plate's edge but not run out of the cloud from its middle. That's fair for a pressure trap only if the idle mound is clearly visible, which the new look is built for. If it still catches players in the swamp dungeon, lengthen the hiss to 0.8 s. (Done in step 123; the baked `spore_hiss` file is still the old 0.65 s one and fades out before the burst: rebake it with the forge when sounds are next reworked.)

## Planned themed sets (for future dungeons)
Each set is a signature hazard plus supporting ones. Items marked **(new status)** need a status effect that `Enums.Status` names but the game doesn't apply yet; build the status when the dungeon is built.

### Swamp / toxic (Dark) — e.g. a rotting mangrove maze
- **Spore trap** *(signature, placed in Gloamfen and the Blightroot Hollow)*: pressure trap that poisons.
- **Toxic pool** *(placed, steps 136-145)*: a zone like mire, but it also poisons while you stand in it (a weaker, refreshing DoT). Slower than walking around, faster than the long way.
- **Grasping roots** *(placed, steps 136-145; Bind works on the player)*: a pressure trap that roots you in place for 1.5 s after a warning rustle. Nasty under an ambush, so keep them out of ambush rooms on Normal.

### Volcanic (Fire) — e.g. a magma foundry
- **Lava cracks** *(signature)*: a cycling tile that glows orange, then flares. It burns while live and leaves **Burn** (DoT) on you.
- **Flame jets**: a line sweep across a corridor on a timer. Run through in the gap.
- **Crumbling floor**: a pressure trap that cracks when stepped on and falls 1.5 s later. If you're on it, you drop back to the tile you entered from and take 8%. Gone for the rest of the run, so the way you came can close behind you.

### Frozen (Water / ice) — e.g. a glacier vault
- **Ice sheet** *(signature)*: a zone where you slide. Your movement keeps momentum and turns slowly. A geyser's throw plus ice sends you far.
- **Icicle drop**: falling. A circle appears under ceiling icicles, then they drop. It hurts and leaves **Chill** (new status: slower attacks).
- **Frost vent**: an erupting point that chills instead of throwing.

### Crypt (Dark) — e.g. a sunken catacomb
- **Cursed sigil** *(signature)*: a cycling tile that drains MP instead of HP while live, which keeps spellcasters honest.
- **Spike plate**: a pressure trap with a short click, then spikes. Physical damage, the one hazard Defense does reduce, as the exception that teaches the rule.
- **Gloom tile** (new status: Blind): a zone that shrinks your camera's view and hides the minimap while you're in it.

### Ruins / earth (Ground) — e.g. a collapsing temple
- **Rolling boulder** *(signature)*: a line sweep down a long corridor, with alcoves to step into. The boulder crushes any enemies in its path too (the planned "lure" exception to rule 3).
- **Sand sink**: a zone that slows you and pulls you toward its centre.
- **Dart wall**: a line sweep fired from the side walls when you cross a tripwire marker.

### Sky / storm (Thunder) — e.g. an airship graveyard
- **Lightning rod** *(signature)*: an erupting point that strikes the nearest player within 6 m when it fires. Stand away from it, or bait it and then step out.
- **Wind gust**: a zone that pushes you sideways along a lane, toward edges (or a long fall, which counts as a knock-out with a short respawn).
- **Shock panels** (shared from the Spire).

### Lab / security (Thunder, Fire) — region 3's Grounds and Crucible (built: hazards step 216, puzzle pieces step 227; [PLAN-region3.md](../PLAN-region3.md))
- **Laser gate** *(signature)*: the first *line sweep*: a cycling beam across a corridor (a dashed warn line that fills in solid from the emitter and pulses fast in its last 0.25 s over a rising charge hum; the live beam is one bright line over a threaded curtain). Burn.
- **Sweeper**: a beam turning like a clock hand, tall (find the gap) or **low** (0.5 m: jump it; sized by a unit test from the jump arc).
- **Tripwire**: no damage; raises the alarm (three pips, then a lockdown and a drop pod): the Grounds' Test Range, the Crucible's wings 1 and 3.
- **Coolant vent**: an erupting point that Chills. **Conveyor**: a zone that carries you (and enemies). **Shock floor** shared from the Spire.

Region 3 at a glance (R3-20, no retune by R3-19; damage is a share of max HP, `LaserHazard`, `FloorHazard`; Compendium has the live numbers per mode):

| Hazard | Warn | Hurts | Where first taught |
|---|---|---|---|
| Laser gate | dashed countdown line, hum | Burn, gate share | Crucible west lab, Grounds gates |
| Scan bar / twin / cross / rotor sweeps | dashed line, then floor arrows ahead of the beam, 1.9 s | Burn, sweep share, one beam at a time | labs B, C, I, lobby O |
| Low sweeper | floor arrows, knee-high beam (0.5 m) | jump it | Research Labs, Climb, combination room |
| Tripwire | none; no damage | adds an alarm pip | Test Range road |
| Coolant vent | ring, 0.8 s | Chill + share | tank hall, Reactor Yard, Breach |
| Conveyor | arrows | carries you and enemies | Dock, specimen corridor |
| Shock floor | 0.8 s panel glow | zaps | hall A, Reactor Yard gratings |

Security wakes per generator or relay: the way back is harder than the way in. No warning ever shrinks (rule 7).

## Puzzle kit (step 132; `scripts/world/puzzles/`)
Dungeon puzzles that act on hazards and gates. Numbers live in `Tuning` ("Puzzle kit"); each piece
takes an optional `save_id` and stores `"<dungeon>/<id>"` in `PlayerProgress.puzzles_solved`
(`PuzzleSave`); a solved piece is restored silently by `apply_solved()`, called after the dungeon is built.
- **Valve** (`Valve`): interact, then a short turn (0.7 s; walking out of reach stops it). Switches off every
  `FloorHazard` whose `tag` is in `hazard_tags`, opens its `opens` gates and closes its `closes` gates.
  `Valve.progress(tree, group)` returns (turned, total), for the boss arena's four valves (one quarter tag each).
  Minimap: a green tile with a dark cross.
- **Bloom plates** (`BloomPlates`): step on every plate within the time (Normal 10 s, then 9, 8, 7 s). Plates sink
  and show a check mark (a ring while waiting), a number counts the seconds down; time out and they all pop back up.
- **Rot bulb + vine wall** (`RotBulb`, `VineWall`): any blow lights a 1 s fuse (melee, a round, a spell or a relic blast; step 196, `ShotBreak`) with a red ring; the burst hurts
  whoever is still in the ring (8% max HP, Dark) and rots only vine walls within 3.6 m, which decay and stay gone.
  The bulb regrows after 20 s.
- **They explain themselves (step 546; region 4's since step 532):** the vines name the rot bulb, the bulb says to strike it, waiting plates say how many
  and how long, a breaker shows up or down and its prompt says which way it goes, a prism says to strike it, and a valve wears its own name
  (a generator read "Valve"). A gate's `hint` names what opens it; a key door's `key_hint` names who holds the key. `DungeonBase.tell` puts a
  line on the HUD, `beacon` a pillar of light at the way on, `rim_signs` a sign on each side of a wide pit: **a sign over the middle is off the
  top of the screen from the edge.** A sign inside a secret room stays under its 2.5 m roof. Checked by `test_region_guidance.gd`.
- Gates for puzzles are `PuzzleGate` (a `LeverGate` that can also `close()`); the Spire's gates are unchanged.
- **Region 3 pieces (step 227, R3-09)**, built for the Aetherworks Grounds (`GroundsPuzzles`, `scripts/world/grounds_puzzles.gd`):
  - **Power relay** (`PowerRelay`): clear its guard pack, then interact and stay within reach for 3 s (leaving cancels). Lit it is a steady blue light (friendly) and it **wakes that district's security**: its Sentry posts deploy and its dormant laser gates start. Kept per trip.
  - **Blast-door console** (`BlastConsole`): needs all three relays; interact once to power the doors (the Lockdown Siege opens them, R3-10).
  - **Prism relay** (`PrismRelay`): an emitter, prisms and a receiver. Any blow (melee, a round, a spell, a relic blast: `ShotBreak`) turns a prism a quarter turn; the beam bends at each prism it meets into that prism's facing and opens the receiver's gates on arrival, then goes safe. The beam is a live laser (`LaserHazard` gates: warned, then hurts; it never hurts enemies). `PrismRelay.trace` is the pure rule.
  - **Breaker panel** (`BreakerPanel`): two to four switches. A laser group is safe only when every breaker in its `on` list is up and every one in its `off` list is down (`laser_on`); the gate group's rule is the solution, which a lab terminal on the same floor gives. Built on `LaserHazard.set_group_active`.
  - **Lab terminal** (`LabTerminal`): a log that **studies** a robot or experiment kind (its Compendium page gains the weakness line and you deal +10% to that kind for good: `PlayerProgress.studied`, `LabStudy`), unlocks a Forge **schematic** (`Schematics.unlock`), or gives a puzzle hint. Optional power, never a gate.
  - **The alarm** (`LabAlarm`): three pips (HUD bell, filled and empty pips); a tripwire or a Sentry that sees you first adds one; one falls per 20 s of quiet. At three, a **lockdown** (20 s): a red circle for 2.5 s, then a drop-pod squad lands. Killing every Sentry or smashing the **alarm box** (`AlarmBox`, any blow) ends it early; the box silences the alarm for the trip. Pips always fall back and the alarm never blocks the route. An alarm hears only its own place's Sentries (`LabAlarm.accepts`).
  - **The alarm in the Crucible** (step 411, `CrucibleAlarm`; wings 1 and 3, one alarm each, GDD 09), what a dungeon adds:
    - Each wire or watching Sentry counts once until the pips are back at zero. A Sentry that came with an ambush room's wave never counts.
    - The lockdown shuts no door: the wing's sleeping laser gates cycle, each starting with its full quiet gap, and the pod's red circle (2.5 s) shows on a corridor cell, never in a room or within 7 m of you.
    - At most two pods a wing each run, and none while the last squad stands.
    - It ends after 20 s, with the wing's last watching Sentry, with a smashed box, or when you leave the wing. A pod still falling is called off.
    - In a sealed ambush room nothing raises it, the pips keep still, the lockdown's clock runs on and a falling pod is called off.
    - A smashed box silences the wing and its wires go dark, until the wing's generator re-arms it; that happens only while another box still stands.
    - A knock-out clears the alarm and its squad. A saved run keeps the smashed boxes, not the pips.
  - **Proving Range** (`ProvingRange`): optional timed trial on the Range (Gold 45 s, Silver 70 s, Bronze 100 s); pays shards and gold by grade and records your best (`PlayerProgress.proving_best`).

## Distorted twists (step 166, plan row B13b; GDD 22)
Three Distorted modifiers touch hazards. None shortens a warning (rule 7): a copy or a borrowed hazard is a
normal `FloorHazard` that starts at rest and warns before it hurts.
- **Restless floor** (B13a): rest windows ×0.67.
- **Creeping floor:** every 14 s one corridor hazard (not a geyser, not a valve's) grows a copy in a neighbouring
  plain corridor cell that no player is within 10 m of; at most 6 copies a run.
- **Borrowed floor:** 3 / 4 / 5 (Hard / Very Hard / Nightmare) hazards of the *other* dungeon's set drop onto plain
  corridor cells, 9 m or more from the mouth, doors, props and other hazards, and 12 m apart.
A new dungeon needs an entry in `Distortion.DUNGEONS` (its own `mix` set) for these.

## Checklist for a new dungeon
1. Pick the theme and its set above (or design a new set using the building blocks and rules).
2. Add marker characters to the dungeon's `MAP` for corridor hazards. They must be corridor floor, not room letters.
3. Place in-room hazards from code: away from doors and from where enemies spawn.
4. Group touching cycling tiles so they share a phase; stagger the groups.
5. Add map colours to `Minimap.KIND_COLORS` and `HAZARD_KINDS`.
6. Unit-test the new kinds, and add a smoke phase that checks each one does its thing.
7. Update the dungeon's section in [09](09-world-dungeons.md) with the hazard table and a screenshot.
