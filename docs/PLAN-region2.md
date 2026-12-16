# Region 2 plan: Gloamfen + Blightroot Hollow (swamp, poison)

**Status (16 Dec 2026): planned (step 121; jump puzzles, dungeon events and a longer dungeon added at the owner's request).** Region 1's formula, rebuilt as a swamp. Names are working titles.
Each step below is one fresh session: `lean-session` + `session-sync` first, claim the next free step number, then
the skill named. **Claude Code sessions run on Sonnet with Opus as the `advisor`** (CLAUDE.md); the Model column
says how much design the step holds (**big**: one advisor call on the design; **light/medium**: none needed). Merge each verified step to `main` before the next one that depends on it. Update the status column as steps merge.

## The brief (from the owner)
- Second zone, **swamplands and poison**; field map laid out differently from Saltmere Flats.
- Monsters start **above region 1's levels**.
- Cast of 12: **6 reused** region 1 kinds, **3 evolved** (harder, different versions of region 1 kinds), **3 new**.
- Dungeon themed on poison, with **its own small puzzles**.
- **Jump puzzles on the route** (jumping exists since step 66), in the field and in the dungeon.
- **Real dungeon events**, and a dungeon **a bit longer** than the Spire.
- **A siege unlocks the dungeon**, a bit harder than the Gate Siege.

## Region 1's formula (what we copy)
From the step 121 research (`saltmere_flats.gd`, `drowned_spire.gd`, `spire_leviathan.gd`; GDD 09, 14, 18):
- **Field:** a route, not a plain; crossings with no other way over; packs walked in recipe order so no two
  in a row ask the same question (skirmish → kill zone → crossfire → guard → swarm → warband); the dungeon as
  a landmark; the hunt, the Rampager and field events from `FieldArea` for free; 6-9 minutes, 110+ cells.
- **Dungeon:** two forced backtracks (lever → gate, mini-boss key → key door); branches that pay; one shortcut
  loop; waves within the budget (11 Normal); hazards taught alone, then combined; 4 secrets (one teaches the
  idea, two trials, one Hard-only Elite room).
- **Boss:** GDD 18: tell → attack → opening its own move creates; break gauge; a breakable part with a real
  payoff; three phases that change the arena; the dungeon's hazards combined; brood that gives you a job, not padding.

## What is different on purpose
| | Region 1 | Region 2 |
|---|---|---|
| Field shape | one switchback, no loops, no hub | **a hub with three spokes and a boardwalk loop** round a toxic mere |
| What opens the dungeon | the Gate Siege | **three Bloom Idols** raise the causeway, then **the Blight Siege** at the Hollow's gate (harder; see below) |
| Field crossings | chasm and river bridges | boardwalks, lily-pad hops, a causeway that rises |
| Dungeon shape | shrine hub, lock-and-key branches | **a ring round a central vat that drains in three stages**; the boss lies under the vat |
| Dungeon puzzles | lever → gate, key door, trials | **valves, timed bloom plates, rot bulbs vs vine walls** (+ one key door) |
| Hazards | shock, geyser, mire | **spore trap, toxic pool, grasping roots** (GDD 14 swamp set) |
| Status pressure | little | **Poison** everywhere (cleansed at shrines, Cure disk); **Bind** from roots and Rootstalkers |
| Jumping | never needed | **jump courses on the route**: lily pads, root bridges, the Rot Shaft (see Jump puzzles) |
| Dungeon variety per run | fixed rooms | **dungeon events** roll at 6 spots each run (see Dungeon events) |
| Dungeon size | 31×39, 342 open cells, 22 bot waypoints, 20-30 min | **about 1.3×**: about 440 open cells, about 28 waypoints, 25-35 min |

## Level band (decision, default 16)
- **Default:** Blightroot Hollow `ZONE_MIN 16` / `ZONE_MAX 30` (Spire is 1-15); Gloamfen field 16-21; boss +3,
  mini-boss +2. The per-zone mode shift stays as it is (`Difficulty.enemy_level`), so Hard is 31-45, which is the Spire's Very Hard band.
- **The gap:** players leave a Normal Spire clear at about Lv 11. Enemy stats grow linearly
  (`StatBlock.at_level`), so a Lv 16 Gristlehop has about **+30% HP** (150 → 195) and **+25% STR** (44 → 55) against
  a Lv 11 one. Field packs spawn at the band floor (they pass player level 1), so the first fights are all
  Lv 16, and the gap closes as the player levels in the field.
- **Balance target (step 139):** a fresh Normal-clear player (about Lv 11) crosses Gloamfen without dying more
  than once and reaches the Hollow at about Lv 16. If that fails, the fixes in order: more field XP, cheaper
  antidotes, a lower field floor (14). Lowering the band is the owner's call, not a tuning default.

## The cast (12)
Every one of the 13 recipes in `Encounter.RECIPES` can be built from this cast (ranged flyer, swarm, mimic,
commander all present). Region 2 gets its own recipe set keyed by region.

| Kind | Role | Origin | What it asks of you |
|---|---|---|---|
| Gristlehop | skirmisher | reused | relay pounces; glue for packs (Venom affinity common) |
| Mirebulb | caster | reused | bulb patterns; death spore cloud |
| Hexlantern | support | reused | ward and tether: kill it first |
| Siltmaw | emerger | reused | mud ripple, surfaces under you, heave lane |
| Reedlash | ranged (rooted) | reused | thorn fans and lash cone over toxic pools: the kill zone |
| Brinecrab Sentinel | guard brute | reused | front blocked; parry the slam, hit the stuck claw |
| **Sporewing** | ranged flyer | evolved Stormwing | same orbit; its line dive drops a row of spore bombs that bloom 0.8 s later; two cross into an X of clouds |
| **Bogmarshal** | commander | evolved Warcaller | Burrow order: sinks its squad and surfaces it in a ring round you; plants a spore field instead of a banner; Torpor sigil kept |
| **Hollowstump** | mimic | evolved Tidepot | hides among real stumps; spits a poison line (stopped by walls); mashed, it bursts roots round itself (Bind 1.2 s, warned) |
| **Gloomtoad** | brute | new | leaps on a shadow; the belly-flop leaves a toxic pool; tongue-pull drags you in from range, then a slam you can parry |
| **Leechling** | swarm | new | hatches from egg clusters you can smash first; latches on and drains (shake it off by attacking); kill the cluster, stop the hatch |
| **Rootstalker** | emerger/grappler | new | travels as a root ridge; grabs your feet (Bind 1.5 s, red ring 0.8 s first), then the pack piles in |

- **Evolved = its own kind name with a `base` in `EnemyProfiles.DATA`**: it inherits the parent's profile and
  brain and overrides stats, element, moves, specials and model. It's harder than its parent (higher base
  stats and a second special via `<move>_every`), never a plain recolour: each one changes the question.
- **Not reused:** Rustcarapace, Gullrake, Tidepot and Warcaller themselves (Tidepot, Warcaller and Stormwing appear only as their evolved forms).
- **Bind rule:** no Rootstalker in a room that also has grasping roots on Normal; GDD 14's "no roots in Normal
  ambush rooms" stands. Bind never stacks past 1.5 s.
- Dropped from the GDD 17 F sketch: Fenhound, Vinelash, Fenwisp (Blind needs a new status). Kept for later regions.

## Jump puzzles (new, step 124)
The jump today: 8 m/s up, gravity 20 (×0.55 near the apex, ×1.6 falling), so about **1.6 m apex and
0.77 s airborne**. Simulated from a 1.5 m run-up with the real acceleration (55 m/s²) and air speed
(×1.3): the slowest form with a heavy weapon (speed 6.36) reaches about **6.4 m** (5.8 from standstill);
Chill (×0.7) cuts it to about 4.5 m; mire (×0.5) to about 3.2 m.

**Sizing rules** (a unit test runs `MoveFeel.gravity` and `step_velocity` so they can't drift):
- Gaps on the route at most **3.5 m** edge to edge (about 55% of the slowest reach; still easy under Chill).
  Gaps up to 4.5 m only in optional sections (secrets, chests, Hard).
- Rises at most **1.1 m** (apex 1.62 minus the capsule's margin); drops of any height are fine.
- Landing platforms at least 2 m deep. Never mire, roots, a spore trap or a Bind source on a takeoff or landing platform.
- **Taught then combined**, like the hazards: static pads → sinking pads → moving logs → crumbling caps →
  spore-vent lifts → a course under fire (Hard: a Sporewing; never on Normal's first course).

**Missing a jump** (new code; nothing catches a fall today):
- Every course sits over a **fall volume** (toxic water, a sinkhole, the vat). Falling in returns you to the
  **last safe ledge** after a short fade: 6% of max HP and 1 Poison stack; it never kills (it leaves you at 1 HP
  at worst). `snap_visual()` after the move.
- Chasm walls at a course are opened and replaced by the fall volume; walls stay `Projectile.SHOTS_PASS`.
- **Landing marker:** while airborne, a soft ring under the player shows where they'll land (the low sun puts
  the real shadow off to one side). Its shape, not only its colour, says whether the ground below is safe.

**Platform kinds** (built in code like the hazards; `TileLayout` is flat): static pad, **sinking pad**
(dips into the pool 1.2 s after you land, rises after 3 s), **moving log** (carries you; an
`AnimatableBody3D` path), **crumbling cap** (breaks 0.8 s after landing, regrows in 4 s), **spore-vent lift**
(a warned puff launches you up 3 m onto a ledge).

**AI and the bot:**
- Enemies never jump. The hunt and the Rampager legs never cross a course; packs on islands leash to their island.
  Field enemies cross through walkable bypasses the player can't use (thick roots the player can't fit through).
- `route()` gets a **jump waypoint** (`"action": "jump"`, run to the takeoff mark, press jump); each course lists
  its takeoff and landing marks, so `--smoke`, `--full` and `--region` runs cross on their own.

## Gloamfen (field)
- **Shape:** the portal pad at the south edge; a boardwalk north to **Stilthome**, a ruined stilt village at
  the centre (Scout NPC, waystone, the shrine that cleanses Poison). A boardwalk loop rings the **Gloam Mere**,
  a toxic lake you cannot cross. Three spokes leave the loop:
  - **West, the Tanglewood:** a mangrove maze of root walls, with Rootstalkers and a Hollowstump among stumps.
  - **East, the Sporefields:** open spore flats with spore traps, Sporewings and Mirebulbs.
  - **North, the Lilyreach:** lily-pad islands joined by short hops and a rope bridge, with Reedlash kill zones.
- **Jump courses on the route** (one per spoke, each a different lesson; the first teaches jumping alone):
  - Lilyreach, **the Lily Steps**: static pads, then sinking pads over the mere (the first course; no enemies).
  - Tanglewood, **the Root Bridges**: step-ups onto root arches over a sinkhole, a moving log across.
  - Sporefields, **the Cap Run**: crumbling fungus caps between spore traps, a spore-vent lift to the idol ledge.
  - An optional course off the loop to a chest on a dead tree (4-4.5 m gaps).
  - **Shapes** (GDD 09 "Course shape"; each passes `shape_issues()`, copy `JumpCourse.shaped()`):
    Lily Steps, a wide zigzag across the mere: static pads, then sinking pads you can't stop on, the twist a
    sinking pad that turns you back toward the idol. Root Bridges, up over root arches then a drop onto the log,
    which carries you round a corner of the sinkhole. Cap Run, a fork: a short line of crumbling caps or a
    longer line between spore traps, rejoining at the vent lift. Rot Shaft (dungeon), a spiral down the vat
    wall, and a different way back once the valve stops the vents.
- Each spoke ends at a **Bloom Idol**: clear its guard pack and touch it to light it. With all three lit, the
  mere's north-east moat drains and a **causeway rises** to the dungeon gate, a dead giant tree on the far shore.
  The idols are stored in the run (per trip), and the map shows which are lit.
- **At the gate, the Blight Siege** (below): win it once to open the Hollow and attune its waystone.
- **Packs** in recipe order along a typical route (any spoke order works, so each spoke holds a complete
  question): skirmish at Stilthome, kill zone in the Lilyreach, crossfire in the Sporefields, guard and burrow in the
  Tanglewood, swarm at a Leechling nest on the loop, warband (Bogmarshal) at the causeway.
- The hunt, the Rampager and the events come from `FieldArea`. Region 2 hunt kinds: Gloomtoad, Bogmarshal, Brinecrab.
- Field hazards: toxic pools at the mere's edge (they warn by bubbling), spore traps in the Sporefields, roots
  in the Tanglewood (none in pack arenas on Normal).
- **Look:** mythic-natural; murky green-teal fog, sickly yellow-green bioluminescence, purple-black water. The approved lighting stays as it is; the region tint goes through `srgb_to_linear`. Poison reads green-violet, red still means danger.

## The Blight Siege (unlocks the Hollow)
The Gate Siege's loop (GDD 19: maws, root lanes, ward plinths, sap, the Wardheart, waves, a heart that fights
back, rot caches, replays), rebuilt for the swamp and **a bit harder**. It uses the same wards and sapstones, so
nothing new to learn at the forge; what changes is what walks the lanes.

| | Gate Siege (region 1) | Blight Siege (region 2) |
|---|---|---|
| Lanes | 3 lanes from 4 maws | **4 lanes**, one of them short (a rush lane that leaks fast) |
| Waves | 5 (Hard 6) + the heart | **6 (Hard 7)** + the heart; about **+20% walkers** a wave |
| Walkers | ground kinds only | ground kinds, plus three that ask new questions (below) |
| Lane twist | none | **the flooding lane** (below) |
| Heart | the Rotbloom heart | **the Blightheart**: the same loop, plus **Leech Tether** |
| Start sap | – | +10%, so there's room to plan the fourth lane |

- **Sporewings fly their lane:** Thorn Snares can't root them and Sentinels can't block them; Frost Spires and
  Spark Coils still hit them, so the build has to cover the air.
- **The Bogmarshal wave:** the commander sinks its column into the mud and it surfaces halfway down the lane
  (warned by ripples along the lane 1.5 s ahead), skipping the first wards.
- **Leechling columns** latch onto a ward and choke it while they drain (shake them off by attacking them);
  the player, not the wards, is the answer.
- **The flooding lane:** at each breather one lane is marked; during the wave it floods with a toxic pool.
  Walkers in it are Venom (their leak costs 50% more), and the player takes Poison standing in it. Teach then
  combine: no flood in waves 1-2.
- **The Blightheart:** the Rotbloom heart's GDD 18 loop (Taproot, Spore Burst, Seed Pods, Rot Tide, break gauge,
  three sacs), with venom sacs, plus **Leech Tether** (phase 2+): a red line to a ward that drains it over 4 s.
  Cutting the tether (hit it) stuns the heart for 3 s, the opening its own move creates. Phase elites are a
  Gloomtoad (2) and a Brinecrab (3).
- **Rewards:** rot caches with region 2 loot, sapstones, the waystone attunes; replays as in GDD 19.
- **Code:** `GateSiege` gets its waves, lanes, phase elites and heart kind from the region descriptor (step 122
  adds the slot; region 1's siege keeps its numbers); `RotHeart` gains an optional move list.
- **Balance target (step 139):** a player who won the Gate Siege at its level wins the Blight Siege in one or two
  tries on Normal.

## Blightroot Hollow (dungeon)
Under the dead giant tree: root-wrapped galleries round **the Vat**, a great pit of rot. Draining the vat
in three stages opens the way down; the boss lies at the bottom.
- **Size:** about 1.3× the Spire (about 440 open cells, about 28 bot waypoints, 25-35 min on a first run, 3 shrines
  instead of 2). The extra length is rooms that ask new questions (the Rot Shaft, event spots, a combination
  room), never empty corridor. A `bench.sh` scenario checks the bigger map.
- **Route:** the entrance hall with patrols, then the **Ring**, a loop of galleries round the vat with three
  **valve chambers** (west, north, east), each behind its own puzzle and an ambush. Each valve drops the vat a
  stage and opens a new ring of floor inside it. Stage 3 bares the stair down to the boss arena.
- **Backtracks and loops:** valve 1 drains a toxic pool that blocks the north gallery (forced backtrack 1); the
  mini-boss Thornwarden in the east chamber drops the **Rot Key** for the key door to valve 3 (forced backtrack 2);
  the drained vat floor becomes the shortcut across the ring (the loop).
- **Puzzles** (new code; each taught once alone, then combined):
  1. **Valves:** turn to switch off a set of hazards (drain toxic pools, stop spore traps). Taught: drain one pool to cross.
  2. **Bloom plates:** step on every plate in a group within the time (10 s Normal) to open a gate; hazards
     between the plates in later rooms.
  3. **Rot bulbs and vine walls:** vine walls block side paths; strike a rot bulb next to one and its burst rots
     the vines away (bulbs regrow). In later rooms, the bulb sits across a toxic pool you drain first.
  4. **The Rot Shaft (jump puzzle, on the route to valve 3):** a climb down the vat wall on fungus shelves,
     sinking root pads and spore-vent lifts, with a valve halfway that stops the spore vents you rode up, so the way back is a
     different course. Falls land in the vat's edge pool (the fall rule above). A secret ledge off it holds the
     optional hard course (4.5 m gaps) to a chest.
- **Combination room** (north valve chamber): valve + bloom plates + spore traps + one sinking-pad crossing.
- **Hazards:** spore traps first alone (the entrance hall), toxic pools with the first valve, roots in the
  west gallery; then all three combined in the north valve chamber and the boss arena.
- **Dungeon events (new, step 133): `DungeonEventKit`**, the same pattern as `FieldEventKit` (event spots `e` in
  the map, rolled each run, `set_up` / `fire` / `pay` once, the minimap "!" then a check mark, `forced_events` for
  tests). 6 spots, 4 events a run, never on a forced backtrack (so clear times stay comparable). The kinds:
  | Event | What happens | Reward |
  |---|---|---|
  | **Hatching clutch** | egg clusters pulse; smash all of them within 20 s or the Leechlings hatch as a swarm | shards, a chest if none hatched |
  | **Rot bloom** | a giant fungus opens; hold its ring for 25 s while spore pulses and two waves come | a bloom of shards, a material |
  | **Cocooned delver** | a lost delver wrapped in roots, guarded by a Rootstalker pack; cut them free | Cure disks, gold, a line of lore |
  | **Rot tide** | the vat surges and floods the gallery with a toxic pool for 30 s; get to the high crates (a jump) and fight from there | a chest on the crates |
  | **Stump circle** | three stumps, one a Hollowstump, one a real cache, one empty; read the tells | the cache (or a fight, then the cache) |
  | **Mycel hermit** | a hooded fungus trader with antidotes and venom gear at half price | the shop |
  Hard adds an Elite to the fight events. The kit is generic, so the Spire can take event spots later (not in this plan).
- **Secrets (4):** a nook near the entrance (teaches it); the **Trial of Rot** (bloom plates under spore traps,
  timed); the **Trial of the Swarm** (smash the egg clusters before the hatch); the Hard-only Elite room.
- Dressing themes: root-hall, vat gallery, rot shrine; signature props (fungus shelves, egg clusters, hanging roots).
- Mimics: Hollowstumps among real stumps in the treasure dead end.

## Bosses (concepts; one narrowed advisor question when built)
**Thornwarden (mini-boss, drops the Rot Key):** a hulking root-clad warden.
- **Rooted stance:** sends thorn lines along the floor toward you (red lines 0.8 s ahead) and grasping roots in a ring.
- **Uproot:** it tears free and charges in a straight line; the charge ends with it stuck in the mud for 2.5 s, which is the opening.
- Its bark armour takes reduced damage, except from behind or while it is stuck.

**The Gloam Matriarch (boss):** a colossal toad queen in a flooded arena of lily islands, with a venom sac on her back.
- **Loop:** croak and swell (tell) → **leap** on a growing shadow → belly-flop ring that leaves a toxic pool →
  she sinks to the hips in the mud for 3/3/2.5 s (**the opening her own move makes**, ×1.5 damage, break gauge ×2).
  Second string: tongue lash at a pillar or at you; a miss lodges the tongue (a short opening).
- **Break gauge:** 10% of max HP, ×1.25 each time; full topples her for 5 s.
- **Breakable venom sac:** 12% of max HP, hittable from behind or during the opening. Broken: no poison rain,
  her pools shrink, Leechling brood stops; pays a second core and an extra roll.
- **Phases** (1 / 0.65 / 0.3):
  1. **Lily:** learn leap, flop and tongue.
  2. **Bloom:** spore traps bloom across the islands in waves; the mere rises a ring; **four valves** in the arena drain a quarter each (the dungeon's puzzle in the fight).
  3. **Rot Tide:** the pool rises to islands; grasping roots erupt in lines; double leap.
- **Brood:** while the sac is whole, a Leechling clutch drops every 20% of HP lost (a reason to break it, as the Spout Pups give a reason to act).
- All three dungeon hazards and the valve puzzle are combined in the arena.

## Draft layouts (sketch, 16 Dec 2026)
First sketches of both maps, drawn so the shapes can be checked before steps 129 and 134. They are **not final**:
those steps redraw them to `FieldArea`/`TileLayout` rules (rooms, markers, bot route) and may change sizes. One
cell is 5 m; north is up.
Pictures with a key: [Gloamfen](region2/gloamfen_draft.png), [Blightroot Hollow](region2/blightroot_draft.png). Grids and pictures come from
`tools/region2_draft_maps.py` (edit the map there, run it, paste the printed grids here).

### Gloamfen (47×46)
```
##################..I...####...################
##############~~~~......====.$.~~~...GG..######
##############~~~~~~~1~~~~~~...~~~......Q######
##############~~~~~~~11~~~~~~~~~~~.e.....######
##############~~~~~~~~1~~~~~~~~~~~.......######
##############~~~~~~~~~1~~~~~~~~~~~~~%~~~######
##############~~~~~~~~~1~~~~~~~~~~~~~%~~~######
##############~~~~~~.......~~~~~~~~~~%~~~######
##############~~~~~~.P.....~~~~~~~~~~%~~~######
##############~~~~~~.....e.~~~~~~~~~~%~~~######
##############~~~~~~~~~,~~~~~~~~~~~~~%~~~.....#
##############~~~~~~~~~,~~~~~~~~~~~~~%~~~...I.#
#####.....#,,,,,,,,,,,,,,,,,,,,,,,,,,P###.....#
#####..I..#,.xx........e.......xx..,##vvvv3v3v#
#####.....#,x.~~~~~~~~~~~~~~~~~~~.x,##vv33vv3v#
#vvvvvv22v#,.~~~~~~~~~~~~~~~~~~~~~.,##v3vvvv3v#
#v222222vv#,.~~~~~~~~~~~~~~~~~~~~~.,##........#
#v2vvvvvvv#,.~~~~~~~~~~~~~~~~~~~~~.,##........#
#v2vvvvvvv#,.~~~~~~~~~~~~~~~~~~~~~.,##..s.....#
#.......###,.~~~~~~~~~~~~~~~~~~~~~.,##......e.#
#..#..e.###,.~~~~~~~~~~~~~~~~~~~~~.,##.....s..#
#..#....,,,,x~~~~~~~~~~~~~~~~~~~~~x,,,........#
#..#..#.###,x~~~~~~~~~~~~~~~~~~~~~.,##.s......#
#.r.....###,.~~~~~~~~~~~~~~~~~~~~~.,##...P....#
#....#..###,.~~~~~~~~~~~~~~~~~~~~~.,##....s...#
#...r#..###e.~~~~~~~~~~~~~~~~~~~~~.,##........#
#.#..#..###,.~~~~~~~~~~~~~~~~~~~~~.,##..s.....#
#.#.P...###,.~~~~~~~~~~~~~~~~~~~~~.,##$.....s.#
#.....r.###,..~~~~~~~~~~~~~~~~~~~..,##........#
#$......###,........xxx..........xx,###########
##########,,,,,,,,,,,,,,,,,,,,,,,,,,###########
###vvvvvvv4,#####......,......#......##########
###vvvvvv4v######......,......#.....e##########
###vvvvv4vv######..W...,...S..#...n..##########
###vvvv4vvv######......P......#......##########
###vvv4vvvv######...e..,......#################
###...vvvvv######......,......#################
###.$.vvvvv############,#######################
#######################,....###################
#######################,..$.###################
#######################,....###################
#######################,#######################
######################N,#######################
#######################,#######################
#######################,#######################
#######################C#######################
```
`C` portal home · `,` boardwalk · `.` ground · `~` the toxic mere (no crossing) · `x` toxic pool at the mere's edge ·
`N` Scout · `W` Stilthome waystone · `S` cleansing shrine · `P` pack · `n` Leechling nest · `e` event spot (8) ·
`$` chest · `I` Bloom Idol · `v` sinkhole/pit (fall pool) · `1` Lily Steps pads · `=` rope bridge ·
`2` Root Bridges (root arches, then the moving log) · `3` Cap Run caps and the spore-vent lift · `4` the optional course
to the dead-tree chest · `s` spore trap · `r` roots · `%` the causeway that rises once all three idols are lit ·
`G` the Hollow's gate (the dead giant tree) · `Q` gate waystone; the ground round it is the Blight Siege's arena.
- **Route:** portal → Stilthome (skirmish) → the loop → the three spokes in any order → back to the loop's north-east
  corner (warband at the causeway's foot) → the causeway → the siege at the gate.
- **Spokes:** north, the Lilyreach (kill zone on the first island, then the Lily Steps to the idol; a rope bridge to a
  chest isle); west, the Tanglewood (root-wall maze with the guard pack, the Root Bridges over the sinkhole);
  east, the Sporefields (crossfire among spore traps, the Cap Run up to the idol ledge). The Leechling nest
  (swarm) sits off the loop's south-east corner; the optional course leaves the loop's south-west corner.

### Blightroot Hollow (39×47)
```
#######################################
###############################.......#
###############################.MMMMM.#
###############################.MMMMM.#
##############NNNNNNNNNNN######.MMMMM.#
##############NNNNNNNNNNN######.MMMMM.#
##############NNNNNNNNNNN######.MMMMM.#
##############NNNNNNNNNNN######.......#
##############NNNNNNNNNNN#########.####
###################.##############.zzz#
###################e######ttttt###<zzz#
###################......Yttttt########
######lll##########x######ttttt########
######lll##########x###################
######lll##########.###################
#######Y###########.###################
#######.########.......################
#######.######e..........##############
######ow######.111111111.##############
#WWWWW#P######.122222221.####BBBBBBB###
#WWWWW#.######r123333321.####BBBBBBB###
#WWWWW#.##o###r123333321.##b#BBBBBBB###
#WWWWW....w....1233>3321..b.gBBBBBBB###
#WWWWW###.####.123333321.##b#BBBBBBB###
#WWWWW###.####.123333321..###BBBBBBB###
#WWWWW###.####.122222221..###BBBBBBB###
#########.####.111111111..#############
########uuu###..........e.K.###########
########uuu#####.......####jfffffffff##
########uuu########.#######jjjfffffff##
###################.#######ffjfffffff##
###################e#######ffjjj..fff##
###################.#######ffffjfffffhh
###################P#######ffffjjjjjYhh
###################.#qqq###ffffjjffffhh
###################..qqq###fffffjffff##
###################.#qqq###fffffjjfff##
###################.#######ffffffHHHH##
###################.#######ffffffHHHH##
###############AAAAAAAAA###ffffffHHHH##
###############AAAAAAAAA#nn############
###############AAAAAAAAAYnn############
###############AAAAAAAAA#nn############
###############AAAAAAAAA###############
###################.###################
###################.###################
###################E###################
```
`E` entrance · `A` entrance hall (spore traps alone, patrols) · `q` `u` `z` the three shrines · the Ring (the `.` loop
round the vat) · `1` `2` `3` the vat's three drain stages (rot until its valve turns; drained floor is the shortcut
across the ring) · `>` the stair down, bared by stage 3 · `<` where it lands, by shrine 3 · `M` the Gloam
Matriarch's arena · `W` valve chamber 1 · `N` valve chamber 2, the combination room · `B` the Thornwarden (Rot Key) ·
`K` the key door · `j` the Rot Shaft's shelves, pads and lifts · `f` the vat's edge pool (falls land here) ·
`H` valve chamber 3 · `x` the toxic pool valve 1 drains · `o` rot bulb · `w` vine wall · `b` bloom plate ·
`g` the gate the plates open · `r` roots · `P` patrol · `e` event spot (6) · `Y` secret wall (4), hiding `n` (treasure nook),
`l` (a nook), `t` (a trial room) and `h` (the hard course's chest ledge).
- **Order:** hall → ring → west (rot bulb opens the vine wall) → valve 1 drains stage 1 and the north gallery's pool
  (backtrack 1) → north, the combination room, valve 2 → east, the bloom plates, the Thornwarden's Rot Key → back
  to the key door at the ring's south-east (backtrack 2) → down the Rot Shaft (valve ledge halfway) → valve 3 →
  across the drained vat to the stair → shrine 3 → the Matriarch.
- **Size:** about 445 walkable cells, not counting the vat (81) or the edge pool, close to the plan's 440.

## Status board
| # | Step | Skill(s) | Depends on | Check | Model | Status |
|---|---|---|---|---|---|---|
| 121 | Research region 1, this plan, GDD 17 F | `region`, `research` | – | unit | big | ✅ done |
| 122 | **Region framework:** a small `RegionDef` descriptor (field and dungeon class, band, records/goals id, recipe set, siege slot: waves, lanes, phase elites, heart kind; unlock key); route only the entry points through it; `EnemyProfiles.of` errors on an unknown kind; commander/underling checks via a profile flag instead of literal names; bot `--region <id>` skeleton. Saltmere unchanged. | `region` | – | `--full`, same smoke counters as before | big | ✅ done |
| 123 | **Poison hazard set:** toxic pool (`FloorHazard.Kind`), grasping roots (Bind the player, warned), `FloorHazard` enable/disable API for valves; spore trap hiss 0.8 s; map colours | `dungeon` (step 3), GDD 14 | – | unit + `hazard_gallery` | medium | ✅ done |
| 124 | **Jump kit:** platform kinds (static, sinking, moving log, crumbling cap, spore-vent lift), fall volumes and the return to the last safe ledge, the airborne landing marker, the bot's `"jump"` waypoint, the reach unit test, a gallery course | new (then a `jump-course` skill) | 122 | unit + gallery render + `--smoke` | big | ✅ done (GDD 09 Jump courses; skill `jump-course`) |
| 125 | **Evolved kinds 1:** `base` inheritance in profiles + Sporewing + Hollowstump (models wrap the parent builder; moves; sounds) | `enemy-kind`, `creature-model`, `creature-animation`, `sfx` | 122 | unit + `anim_sheet` + `hitbox_audit` 0 | big | ✅ done (GDD 08 Evolved kinds; Sporewing: spore bombs on every dive + a spore rain every 3rd special; Hollowstump: poison spit, a root lane every 3rd, a root burst instead of the clam-up; Bind 1.2 s via an optional status duration; the stump disguise waits for the step that places it) |
| 126 | **Evolved kinds 2:** Bogmarshal (Burrow order, spore field, underlings) | same | 122, 125 | same | big | ✅ done (GDD 08 Evolved kinds; Bogmarshal: spore field instead of the banner, Torpor sigil kept, every 3rd special a Burrow order: up to 4 squad members sink, run under with `_begin_travel` and surface in a ring round you with a 90° gap, circles and mud ripples shown from the first moment; commander checks via the profile flag, `Encounter.trim_to_budget` fixed; not placed yet) |
| 127 | **New kinds 1:** Gloomtoad + Leechling (egg clusters, latch) | same | 122, 123 | same | big | ✅ done (GDD 08 New kinds 1; `Latch` + `EggCluster` APIs for the nest, Hatching clutch, Brood and siege columns; unplaced) |
| 128 | **New kind 2:** Rootstalker; **region 2 recipe set** in `Encounter` | same | 123, 127 | same | big | ✅ done (GDD 08 New kind 2; Rootstalker: a root ridge under the ground, its grab springs a one-shot `FloorHazard.root_snare` (0.8 s ring, Bind 1.5 s) and it climbs out beside it 0.8 s open; the pack piles in through the Bind opening; no chained Bind (`Enemy.grab_free`); `fen_*` recipes + `Encounter.SETS.gloamfen`, Bogmarshal as `commander_kind`, `Encounter.roots_allowed` for the Bind rule; unplaced) |
| 129 | **Gloamfen field:** map, Stilthome, spokes, the three jump courses, Bloom Idols, causeway, packs, events, hunt kinds, gate, waystone | `field-area` | 122-128 | `--smoke` + `--region gloamfen` | big | ☑ Step 136: see GDD 09 "Gloamfen field"; pools/dead-tree pool rows 32-36; Cap Run has no fork |
| 130 | **Blight Siege:** `GateSiege` reads region 2's waves, 4 lanes, flooding lane, Sporewing/Bogmarshal/Leechling walkers, the Blightheart's Leech Tether; replays, caches | `region`, GDD 19 | 122, 125-129 | `--region gloamfen` (siege phase) + `--full` | big | ☐ |
| 131 | **Portal entry:** `REGIONS` entry, unlocked after the Leviathan; camp board lines; saves with defaults | `region` (portal-entry.md) | 130 | `--smoke` + save test | light | ☐ |
| 132 | **Puzzle kit:** Valve, BloomPlates, RotBulb + VineWall, with unit tests | `dungeon` | 123 | unit | medium | ✅ done (Step 132: `scripts/world/puzzles/`, GDD 14 Puzzle kit; no gallery scene yet, rows 134-135 place the pieces) |
| 133 | **Dungeon events:** `DungeonEventKit` and its 6 kinds, event spots, minimap marks, `forced_events`, tests | `dungeon` | 127, 128 | unit + event screenshots | big | ✅ done (Step 134: `DungeonEventKit` + `DungeonEvents`, GDD 09 Dungeon events, `tools/event_gallery.gd`; scene wiring of the shop/minimap/rewards left to rows 134-135) |
| 134 | **Blightroot Hollow 1:** map (about 440 cells), the ring, vat stages, rooms, hazards, puzzles, key door, 3 shrines, 4 secrets, minimap | `dungeon` | 129-133 | `--region` dungeon | big | ☐ |
| 135 | **Blightroot Hollow 2:** the Rot Shaft and the combination room, event spots wired, dressing, bot route, bench scenario | `dungeon`, `benchmark` | 124, 134 | `--full` once + bench | big | ☐ |
| 136 | **Thornwarden** mini-boss | `enemy-kind`, `dungeon` | 134 | bot boss run | medium | ☐ |
| 137 | **Gloam Matriarch 1:** loop, opening, break gauge, venom sac, phases 1-2 | `enemy-kind`, `creature-model` | 135 | boss runs | big | ☐ |
| 138 | **Gloam Matriarch 2:** phase 3, arena valves, brood, rewards, records, goals, evolution reqs | same | 137 | `--full` | big | ☐ |
| 139 | **Balance pass**, Normal + Hard, incl. the arrival-level target and the jump courses on every form | `balance-pass` | all | table + 3 runs | light | ☐ |
| 140 | **Docs and polish:** GDD 09/17 route, hazard and event tables, Compendium, trailer shot, `bench.sh` scenarios | `verify-and-ship`, `docs-sync`, `benchmark` | all | unit + bench counts | light | ☐ |
Parallel: 123, 124 and 125 touch different folders; 127 can follow 123 while 126 runs; 132 (puzzle kit) can run beside 129-130.

## Out of scope (decided at step 121)
- **The Lantern Deep** (ROADMAP Phase 4) stays unbuilt. Region 2 opens through the Realm Portal first; the
  Deep can later end at a sealed door into Gloamfen (ROADMAP already allows this).
- **A second starter** (ROADMAP Phase 5 item 20): later.

## Risks
- **TestArena is single-region** (about 166 `DrownedSpire.`/`SaltmereFlats.` references). Step 122 routes only
  the entry points; the rest stays until a step needs it. Gate: `--full` green with unchanged counters.
- **Silent fallbacks:** `EnemyProfiles.of` falls back to Gristlehop, and some checks name `"Warcaller"` /
  `"Warden"` / `"Mender"` literally; both fixed in 122, before any evolved kind exists.
- **Perf:** a Sporewing pack plus spore clouds; add a `bench.sh` scenario in 129, and one for the bigger dungeon in 134.
- **Jumps from a high camera:** depth is hard to judge; the landing marker and platform rims carry it. Check with
  a render of each course before building the next; if a course still reads badly, widen pads before adding more.
- **The bot on courses:** crossings are scripted from each course's marks; a course change must keep its marks.
- **Template commits** for kinds and the boss (step 39 `70a060d`, step 44 `9dd170e`) exist only on old remote
  branches; keep those branches until step 138 is merged.
