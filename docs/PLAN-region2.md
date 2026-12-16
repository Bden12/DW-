# Region 2 plan: Gloamfen + Blightroot Hollow (swamp, poison)

**Status (16 Dec 2026): planned (step 121).** Region 1's formula, rebuilt as a swamp. Names are working titles.
Each step below is one session: `lean-session` + `session-sync` first, claim the next free step number, then
the skill named. Merge each verified step to `main` before the next one that depends on it. Update the status column as steps merge.

## The brief (from the owner)
- Second zone, **swamplands and poison**; field map laid out differently from Saltmere Flats.
- Monsters start **above region 1's levels**.
- Cast of 12: **6 reused** region 1 kinds, **3 evolved** (harder, different versions of region 1 kinds), **3 new**.
- Dungeon themed on poison, with **its own small puzzles**.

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
| What opens the dungeon | the Gate Siege | **three Bloom Idols** at the spoke ends drain the moat to the gate |
| Field crossings | chasm and river bridges | boardwalks, lily-pad hops, a causeway that rises |
| Dungeon shape | shrine hub, lock-and-key branches | **a ring round a central vat that drains in three stages**; the boss lies under the vat |
| Dungeon puzzles | lever → gate, key door, trials | **valves, timed bloom plates, rot bulbs vs vine walls** (+ one key door) |
| Hazards | shock, geyser, mire | **spore trap, toxic pool, grasping roots** (GDD 14 swamp set) |
| Status pressure | little | **Poison** everywhere (cleansed at shrines, Cure disk); **Bind** from roots and Rootstalkers |

## Level band (decision, default 16)
- **Default:** Blightroot Hollow `ZONE_MIN 16` / `ZONE_MAX 30` (Spire is 1-15); Gloamfen field 16-21; boss +3,
  mini-boss +2. The per-zone mode shift stays as it is (`Difficulty.enemy_level`), so Hard is 31-45, which is the Spire's Very Hard band.
- **The gap:** players leave a Normal Spire clear at about Lv 11. Enemy stats grow linearly
  (`StatBlock.at_level`), so a Lv 16 Gristlehop has about **+30% HP** (150 → 195) and **+25% STR** (44 → 55) against
  a Lv 11 one. Field packs spawn at the band floor (they pass player level 1), so the first fights are all
  Lv 16, and the gap closes as the player levels in the field.
- **Balance target (step 135):** a fresh Normal-clear player (about Lv 11) crosses Gloamfen without dying more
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

## Gloamfen (field)
- **Shape:** the portal pad at the south edge; a boardwalk north to **Stilthome**, a ruined stilt village at
  the centre (Scout NPC, waystone, the shrine that cleanses Poison). A boardwalk loop rings the **Gloam Mere**,
  a toxic lake you cannot cross. Three spokes leave the loop:
  - **West, the Tanglewood:** a mangrove maze of root walls, with Rootstalkers and a Hollowstump among stumps.
  - **East, the Sporefields:** open spore flats with spore traps, Sporewings and Mirebulbs.
  - **North, the Lilyreach:** lily-pad islands joined by short hops and a rope bridge, with Reedlash kill zones.
- Each spoke ends at a **Bloom Idol**: clear its guard pack and touch it to light it. With all three lit, the
  mere's north-east moat drains and a **causeway rises** to the dungeon gate, a dead giant tree on the far shore.
  The idols are stored in the run (per trip), and the map shows which are lit.
- **Packs** in recipe order along a typical route (any spoke order works, so each spoke holds a complete
  question): skirmish at Stilthome, kill zone in the Lilyreach, crossfire in the Sporefields, guard and burrow in the
  Tanglewood, swarm at a Leechling nest on the loop, warband (Bogmarshal) at the causeway.
- The hunt, the Rampager and the events come from `FieldArea`. Region 2 hunt kinds: Gloomtoad, Bogmarshal, Brinecrab.
- Field hazards: toxic pools at the mere's edge (they warn by bubbling), spore traps in the Sporefields, roots
  in the Tanglewood (none in pack arenas on Normal).
- **Look:** mythic-natural; murky green-teal fog, sickly yellow-green bioluminescence, purple-black water. The approved lighting stays as it is; the region tint goes through `srgb_to_linear`. Poison reads green-violet, red still means danger.

## Blightroot Hollow (dungeon)
Under the dead giant tree: root-wrapped galleries round **the Vat**, a great pit of rot. Draining the vat
in three stages opens the way down; the boss lies at the bottom.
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
- **Hazards:** spore traps first alone (the entrance hall), toxic pools with the first valve, roots in the
  west gallery; then all three combined in the north valve chamber and the boss arena.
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

## Status board
| # | Step | Skill(s) | Depends on | Check | Model | Status |
|---|---|---|---|---|---|---|
| 121 | Research region 1, this plan, GDD 17 F | `region`, `research` | – | unit | big | ✅ done |
| 122 | **Region framework:** a small `RegionDef` descriptor (field and dungeon class, band, records/goals id, recipe set, unlock key); route only the entry points through it; `EnemyProfiles.of` errors on an unknown kind; commander/underling checks via a profile flag instead of literal names; bot `--region <id>` skeleton. Saltmere unchanged. | `region` | – | `--full`, same smoke counters as before | big | ☐ |
| 123 | **Poison hazard set:** toxic pool (`FloorHazard.Kind`), grasping roots (Bind the player, warned), `FloorHazard` enable/disable API for valves; spore trap hiss 0.8 s; map colours | `dungeon` (step 3), GDD 14 | – | unit + `hazard_gallery` | medium | ☐ |
| 124 | **Evolved kinds 1:** `base` inheritance in profiles + Sporewing + Hollowstump (models wrap the parent builder; moves; sounds) | `enemy-kind`, `creature-model`, `creature-animation`, `sfx` | 122 | unit + `anim_sheet` + `hitbox_audit` 0 | big | ☐ |
| 125 | **Evolved kinds 2:** Bogmarshal (Burrow order, spore field, underlings) | same | 122, 124 | same | big | ☐ |
| 126 | **New kinds 1:** Gloomtoad + Leechling (egg clusters, latch) | same | 122, 123 | same | big | ☐ |
| 127 | **New kind 2:** Rootstalker; **region 2 recipe set** in `Encounter` | same | 123, 126 | same | big | ☐ |
| 128 | **Gloamfen field:** map, Stilthome, spokes, Bloom Idols, causeway, packs, events, hunt kinds, gate, waystone | `field-area` | 122-127 | `--smoke` + `--region gloamfen` | big | ☐ |
| 129 | **Portal entry:** `REGIONS` entry, unlocked after the Leviathan; camp board lines; saves with defaults | `region` (portal-entry.md) | 128 | `--smoke` + save test | light | ☐ |
| 130 | **Puzzle kit:** Valve, BloomPlates, RotBulb + VineWall, with unit tests | `dungeon` | 123 | unit | medium | ☐ |
| 131 | **Blightroot Hollow:** map, ring, vat stages, rooms, hazards, puzzles, dressing, 4 secrets, minimap, bot route | `dungeon` | 128-130 | `--region` dungeon, `--full` once | big | ☐ |
| 132 | **Thornwarden** mini-boss | `enemy-kind`, `dungeon` | 131 | bot boss run | medium | ☐ |
| 133 | **Gloam Matriarch 1:** loop, opening, break gauge, venom sac, phases 1-2 | `enemy-kind`, `creature-model` | 131 | boss runs | big | ☐ |
| 134 | **Gloam Matriarch 2:** phase 3, arena valves, brood, rewards, records, goals, evolution reqs | same | 133 | `--full` | big | ☐ |
| 135 | **Balance pass**, Normal + Hard, incl. the arrival-level target | `balance-pass` | all | table + 3 runs | light | ☐ |
| 136 | **Docs and polish:** GDD 09/17 route and hazard tables, Compendium, trailer shot, `bench.sh` scenarios | `verify-and-ship`, `docs-sync`, `benchmark` | all | unit + bench counts | light | ☐ |

Parallel: 123 and 124 touch different folders; 126 can follow 123 while 125 runs; 130 can run beside 128.

## Out of scope (decided at step 121)
- **The Lantern Deep** (ROADMAP Phase 4) stays unbuilt. Region 2 opens through the Realm Portal first; the
  Deep can later end at a sealed door into Gloamfen (ROADMAP already allows this).
- **A region 2 siege** (ROADMAP Phase 5 item 19): replaced by the Bloom Idols. `GateSiege` stays region 1's.
- **A second starter** (ROADMAP Phase 5 item 20): later.

## Risks
- **TestArena is single-region** (about 166 `DrownedSpire.`/`SaltmereFlats.` references). Step 122 routes only
  the entry points; the rest stays until a step needs it. Gate: `--full` green with unchanged counters.
- **Silent fallbacks:** `EnemyProfiles.of` falls back to Gristlehop, and some checks name `"Warcaller"` /
  `"Warden"` / `"Mender"` literally; both fixed in 122, before any evolved kind exists.
- **Perf:** a Sporewing pack plus spore clouds; add a `bench.sh` scenario in 128.
- **Template commits** for kinds and the boss (step 39 `70a060d`, step 44 `9dd170e`) exist only on old remote
  branches; keep those branches until step 134 is merged.
