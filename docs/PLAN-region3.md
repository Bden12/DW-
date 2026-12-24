# Region 3 plan: the Aetherworks Grounds + the Crucible (a rogue research lab)

**Status: built (steps 215-297; the status board has each row).** Planned in step 213, owner's choices applied in step 214. The names are now chosen. Each row in the status board is one
fresh session: `lean-session` + `session-sync` first, claim the next free step number (write "plan row R3-xx" in the claim),
then the skill named. **Claude Code sessions run on Sonnet with Opus as the `advisor`** (CLAUDE.md); the Model column says
how much design a row holds. Merge each verified row to `main` before a row that depends on it starts. Open choices for the
owner are in **Decisions** at the end, each with the default the rows build if nobody answers.

## The brief (from the owner, 18 Dec 2026)
- Region 1 was the beginner zone, region 2 a step up. **Region 3 should feel fully fledged**: strong combat, knowledge
  that pays (learning how things work makes you win), and **fun movement**.
- **Field:** the outside of a science lab with a lot going on: **robot enemies and puzzles**.
- **Dungeon:** the inside of the lab, run down; **its traps and robots have gone rogue**. **Laser traps, jumping
  sections, and combinations of both.** **Experiment monsters** attack you.
- **Bigger packs, pretty tough, danger is real.** **A player's build should matter** and be fairly coherent.
- Keep the formula we used for map creation, new monster types and **evolved versions of the last region's monsters**.
- Interesting mechanics; planned in stages and batches.

## The story reason (and the one rule it changes)
The wild is mythic-natural and the camp is the one built place (GDD 01, AGENTS.md "Look"). Region 3 is the deliberate
second exception, and the lore says why: **the Aetherworks** is the research station the camp's founders built to make
creatures crystallize *on purpose*. It soured like every dungeon does, was sealed and abandoned, and the wild took it back.
The camp's alloy, holo signs and service drones were salvaged from here.
- So it reads as **decayed and overgrown tech, never as the camp**: rust-green verdigris alloy, cracked glass domes full of
  vines, moss on the walkways, aether veins split open in the concrete. The fields' approved lighting stays as it is.
- **The experiments** are the lab's attempts on the creatures of the region before it: the fen's toads, leeches and root
  stalkers, grafted and charged. That is why the evolved kinds come from Gloamfen.
- **The robots** are the station's security and service units still running their last orders. They share a silhouette
  family with the camp's friendly drones on purpose, so the player recognises them, and then reads the difference.

### Palette (fixed now, before any model or look row)
| Thing | Colour and shape | Why |
|---|---|---|
| Rogue robot optics, idle or patrolling | **amber** single eye / slit, steady | not blue (blue = safe/friendly in camp) |
| Robot that has seen you / is attacking | **red**, pulsing, plus a sound and the eye narrowing to a slit | red = danger; shape and sound carry it, not colour alone |
| Lasers (all kinds) | **red** beam with a bright white core; a thin red dashed line on the floor during the warning | danger |
| Dormant / switched-off security | grey optic, no glow, lowered pose | readable as "off" |
| A relay, generator or terminal the player has switched on | **blue** ring and a steady light | friendly (no robot ever turns friendly: no hacking, D5) |
| Experiments | the fen's palette under-lit by sick **violet-white aether** through grafted glass tubes | ties to region 2, reads as flesh not metal |
| Lab aether light (lamps, conduits that work) | pale **white-cyan**, dimmer and greener than the camp's aether-blue; flickers when a sector is unpowered | the station's light is old and failing |

## Region 1 and 2's formula (what we copy)
From `PLAN-region2.md` "Region 1's formula" and the region skill: a field that is a route, not a plain, with crossings
and packs in recipe order (skirmish → kill zone → crossfire → guard → swarm → warband); the hunt, the Rampager and field
events from `FieldArea`; an unlock at the dungeon door; a dungeon with two forced backtracks, a branch that pays, one
shortcut loop, hazards taught alone then combined, 4 secrets, event spots (`DungeonEventKit`), 3 shrines; a mini-boss
holding a key; a GDD 18 boss (tell → attack → opening its own move creates, break gauge, a breakable part with a payoff,
three phases that change the arena, the dungeon's hazards and puzzle combined, brood that gives a job).

## What is different on purpose
| | Region 1 | Region 2 | **Region 3** |
|---|---|---|---|
| Field shape | one switchback | hub, three spokes, a boardwalk loop | **a campus ring round the lab dome**: four districts you open one into the next, with **shortcuts that open behind you** (lifts, one-way drops, a cargo rail); the dome blocks the middle and is always in view |
| What opens the dungeon | the Gate Siege | three Bloom Idols + the Blight Siege | **three power relays** (each a puzzle, a guard pack and a cost: restoring it **wakes that district's security**), then **the Lockdown Siege** at the blast doors |
| Crossings | bridges | boardwalks, lily hops, a rising causeway | **conveyors, cargo cranes, rail platforms, launch pads**, a gantry that extends once powered |
| Signature hazard | shock panel | spore trap | **lasers**: gates, sweepers, low beams you jump, tripwires |
| Enemies | creatures | creatures, some evolved | **two families with different rules**: robots (plated, Shock short-circuits them, they reboot) and experiments (evolved fen kinds) |
| Status pressure | little | Poison, Bind | **Shock and Burn** on you; **Chill** from coolant (it shortens your jump: courses are sized for it) |
| Knowledge | little | valves | **lab terminals** teach weaknesses that then pay in damage; security sight lines and alarms you can play around; prism and breaker puzzles |
| Dungeon shape | shrine hub, lock and key | a ring round a draining vat | **three wings round a central containment atrium and a broken lift**; powering a wing opens the way **and re-arms its security** |
| Packs | small | a bit bigger | **bigger, more mixed, more ranged** (see "Danger and builds") |
| Size and time | 342 cells, 20-30 min | ~504 cells, 25-35 min | **~560 cells, 30-40 min**, 3 shrines + one safe room |

## Level band (default; Decision D1)
- Region 2 is Gloamfen field 22-27 and Hollow 22-36 on Normal (`Tuning.GLOAMFEN_LEVEL_BONUS = [6, 6, 6, 6]`).
- **Default:** a new `Tuning.AETHERWORKS_LEVEL_BONUS`, one entry per `Enums.Mode`, set so the Grounds are **38-43** and the
  Crucible **38-52** on Normal; mini-boss +2, boss +3. The Lockdown Siege keeps the plain band, as the Blight Siege does.
- Region 2's balance pass was skipped, so nothing is measured. **R3-19 (balance) is not optional this time**: "pretty tough"
  needs a baseline. It measures arrival level after a Hollow clear and sets the band from that.

## Danger and builds: how region 3 asks a build to be coherent
"Build matters" must come from the shared language (`BuildEvents`, statuses, reactions; GDD 22), never from a wall that
some builds can't pass. Every rule below has at least two answers.

**1. Two enemy families with different rules** (an `EnemyProfiles` flag, `family: "robot"` / `"experiment"`):
| | Robots | Experiments |
|---|---|---|
| Armour | **plates**: a robot takes −40% damage until its plates break (plate HP is a share of its HP). Blunt and Crush hit plates ×2; **Sunder** strips every plate; **Exposed** ignores them | none: soft and fast |
| Statuses | Poison and Bleed last **half as long** (not immune); **Shock at 3 stacks short-circuits a robot**: a 1.5 s stun instead of the player's jolt (bosses: break gauge instead) | normal; **Burn lasts 1.5×** (grafted tissue) |
| On death | **a wreck with a sparking core**: an Overseer within 10 m **reboots** it after 6 s at 50% HP; any blow on the core scraps it | normal |
| Telegraph style | mechanical: a click, the eye turning red, a laser sight line | animal: a breath, a flinch, a glow in the grafted tubes |
- A pure Poison/Bleed build is slower on robots but not stopped; it wants a Blunt weapon or Exposed. A Thunder build
  short-circuits robots and is ordinary on experiments. Mixed packs reward a build with an applier and a detonator.

**2. A sixth reaction, Overload (Shock + Burn)** (Decision D2, default yes): a 3 m arc blast; against robots it also
breaks one plate and doubles the short-circuit stun. Numbers in `Tuning.REACTIONS`, code in `Reactions`, its own shape
and sound (GDD 16: never colour alone). It gives Thunder/Fire builds the lab's answer the way Blight Flare gave Poison one.

**3. Resistances have a job.** Lasers burn (Fire), shock floors and arc lines shock (Thunder), coolant chills (Water).
Hazards are a share of max HP cut only by the matching resistance (GDD 14 rule 2), and the lab's shares are a bit higher
than region 2's, so the region-3 shop and loot carry Fire/Thunder resistance chips and an "Insulated" armour perk.

**4. Bigger packs, the fair way.** About **+25% encounter budget** over Gloamfen, warbands of 8-10 bodies, one Elite per
warband on Normal (two on Hard). **Attack slots do not grow**: the extra danger is ranged pressure (Sentries, Sporewings),
fields, laser lines and the commander's reboots, never more simultaneous melee blows. A `bench.sh` scenario is a required
row (R3-20): bigger packs are where frame time breaks.

**5. Knowledge pays (lab terminals).** Terminals in the field and dungeon hold short lab logs. Reading one **studies** an
experiment or robot kind: its Compendium page gains its weakness line, its weak point gets a small marker in fights, and the
player deals **+10% damage** to that kind for good (a `PlayerProgress` set, read with a default). Some logs give puzzle
hints (a breaker order, the boss's vent). **Schematics (owner, D9):** some terminals hold a schematic instead, which
unlocks a region-3 gear piece at the Forge for good: crafted from region-3 materials and shards (prices in `Tuning`), with
its perk fixed and its rolls random. There is no recipe system yet; R3-18 builds the smallest one (a saved set of unlocked
schematics, a Forge page listing them). About 8 schematics: 5 in the field and dungeon, 3 behind secrets or events.
Knowledge is optional power, never a gate.

**6. Prototype Elites (Hard and above, plus warband Elites on Normal):** an Elite robot rolls one **module** from a short
list (Shield emitter, Overclock: Rallied, Mine layer, Repair arm: reboots itself once). Modules are a breakable part on its
body with a red rim; breaking it removes the module and pays an extra roll.

## The cast (12; 6 reused, 3 evolved from region 2, 3 new robots)
Every `Encounter.RECIPES` entry can be built from this cast (ranged flyer, swarm, mimic, commander all present).
Region 3 gets its own recipe set (`Encounter.SETS.aetherworks`).

| Kind | Role | Origin | Family | What it asks of you |
|---|---|---|---|---|
| Gristlehop | skirmisher | reused | experiment | escaped specimens, Thunder affinity; glue for packs |
| Mirebulb | caster | reused | experiment | cultured bulbs in the gardens; bulb patterns with Ember/Storm affinity |
| Hexlantern | support | reused | experiment | wards and tethers robots too: kill it first or the plates come back warded |
| Reedlash | ranged (rooted) | reused | experiment | specimen-garden kill zones behind glass |
| Sporewing | ranged flyer | reused (region 2's evolved form) | experiment | spore rows over laser floors: two pressures at once |
| Hollowstump | mimic | reused | experiment | in the specimen gardens' planters (the dungeon's mimic is the dormant rack, below) |
| **Voltoad** | brute | evolved **Gloomtoad** | experiment | its belly-flop leaves a **shock puddle** instead of a toxic pool; the tongue-pull **conducts**: if you're in a puddle when it lands, 2 Shock stacks. Second special: a charged croak that arcs between every puddle on the floor (red lines first) |
| **Splicerling** | swarm | evolved **Leechling** | experiment | hatches from **specimen tanks** (an `EggCluster` reskin: crack the tank before it drains); latched, it **drains MP** as well as HP and makes you Shock-conductive; packs of 8-12 |
| **Cablestalker** | emerger / grappler | evolved **Rootstalker** | experiment | travels **through floor conduits** (a sparking line on the floor, not a ridge), surfaces from a junction box; its grab is a **cable snare** (Bind 1.5 s, the same 0.8 s red ring) and then it **drags you a few metres toward a laser or the pack**. Stays out of laser rooms on Normal |
| **Sentry** | ranged (rooted) | new robot | robot | deploys from the floor; a **laser sight line** tracks you, locks (stops moving, 0.8 s, sound), then a heavy shot along that line; walls stop it. Plated front, soft back. In the field it **raises the alarm** if it sees you first |
| **Bulwark** | brute / guard | new robot | robot | a loader mech with a **front shield** (blocks like the Brinecrab) and **four plates**; shield bash, a ground-pound ring, a charge that ends stuck against a wall (the opening). In the dungeon it also stands on **dormant racks** among switched-off ones: the lab's mimic |
| **Overseer** | commander | new robot | robot | a hovering command drone (the camp drones' bigger cousin). Orders: **Reboot** (restarts wrecks within 10 m), **Lockdown** (a ring of laser posts round its squad for 6 s: posts are breakable), **Focus** (marks you: Exposed 4 s, the squad's ranged fire turns on you). Priority target, like the Warcaller |

- **Evolved = its own kind with a `base`** in `EnemyProfiles.DATA` (step 125's rule): inherits the brain, overrides stats,
  element (Thunder), moves, specials, model. Each changes the question, never a recolour.
- **Not in region 3:** Siltmaw, Brinecrab, Bogmarshal, Gloomtoad, Leechling, Rootstalker (the last three only as their evolved forms).
- **Bind rule (from region 2):** no Cablestalker in a room with a Bind hazard on Normal; Bind never stacks past 1.5 s.
- **Drag rule:** the Cablestalker's drag never ends inside a live laser; it stops at the beam's warn line.

## The lab hazard set (GDD 14: a new themed set, "Lab / security (Thunder, Fire)")
Signature: **lasers**. They use the planned *line sweep* pattern (`AttackTelegraph.line`), built for the first time here.
All of them follow GDD 14's rules: warn before they hurt (a thin red dashed line on the floor plus a rising hum), damage
as a share of max HP (Fire resistance cuts it), players only, with no exception (D3: lasers never hurt enemies), on the map with their own shape.
| Hazard | Pattern | Effect | Notes |
|---|---|---|---|
| **Laser gate** *(signature)* | cycling line across a corridor: dead 1.6 s → warn 0.7 s → live 1.0 s; groups phase-offset so the gap moves | 12% max HP and Burn on touch (once per live window) | the first lesson; later on a conveyor or between jump pads |
| **Sweeper** | an emitter with a beam that turns like a clock hand (full or half circle), shown by a red arc on the floor ahead of it | the same | two kinds: **tall** (a wall: step through the gap or out of reach) and **low** (a 0.5 m beam you **jump over**) |
| **Tripwire** | a faint amber line, always visible; crossing it fires no damage | **raises the alarm** one pip (see below) | knowledge: walk round, jump it (a jump clears it) or break its emitter |
| **Shock floor** | the Spire's cycling shock panel, reskinned as cracked grating over cable | Shock stacks | shared hazard from region 1 |
| **Coolant vent** | erupting point (1.0 s warn) | 8% max HP and **Chill** | Chill cuts jump reach to about 4.5 m; courses near vents keep gaps ≤ 3.5 m (the region-2 rule already covers it) |
| **Conveyor** | zone that carries you along a lane at 3 m/s; enemies too (they are moved, not hurt) | movement, no damage | the "wind gust" idea made friendly: you fight with it or against it; switchable direction in puzzles |

**Low-beam sizing (unit test, like the jump reach test).** From `MoveFeel.gravity` and `Tuning` (jump 8 m/s, apex ×0.55,
fall ×1.6), feet stay above a **0.5 m** beam for **0.65 s** of the 0.78 s jump (0.6 s at 0.6 m). Rule: low beams at **0.5 m**;
where the beam crosses the route it moves at **≥ 4 m/s**, so it passes the 0.8 m body in ≤ 0.2 s and leaves ≥ 0.4 s of slack;
the beam's floor arc shows **0.7 s** ahead. Hitting a low beam checks the capsule's bottom against the beam height, so a hit
can never be "I was clearly in the air". Chill does not change jump height, only reach, so low beams stay fair under Chill.

**Moving lasers in ambush rooms (owner, 18 Dec 2026): "Security sweep".** When an ambush room's doors slam, its
security wakes too: **low beams (0.5 m) travel across the room on a rhythm and you jump them while you fight.** Enemies
ignore them (rule 3). The room's sweep pattern is a list in the room's data, picked from:
| Pattern | What moves | First seen |
|---|---|---|
| **Scan bar** | one straight beam travels wall to wall at 5 m/s, then back | Crucible wing 1's first ambush (alone, slow rhythm) |
| **Twin bars** | two bars from opposite walls meet in the middle and pass through each other | wing 1, second ambush |
| **Cross** | a bar on each axis; where they cross you jump once for both | wing 2 |
| **Ring pulse** | a low ring expands from an emitter in the middle to the walls | wing 2, the combination room |
| **Rotor** | a low beam turns round the room's centre, a half turn then back | wing 3 |
| **Rotor + bar** | both at once (Hard: the bar speeds up in the last wave) | the Reactor's ambush, Hard's Elite room |
- **Warning:** the wall rails the beam rides on light up 1.2 s before it starts; while it moves, a red dashed line runs
  **0.7 s ahead** of it on the floor, and it hums (louder as it nears you). Shape, line and sound, never colour alone.
- **Timing (unit test beside the low-beam one):** a beam 0.15 m thick at 5 m/s overlaps the 0.8 m body for 0.19 s; a full
  jump keeps your feet above 0.5 m for 0.66 s, so the window is about 0.47 s. A tap-hop (let go at once: `JUMP_CUT`) clears
  it for only 0.17 s, so **a held jump is what clears a beam**; the first sweep room's sign says so.
- **Rhythm:** Normal: one beam reaches you at a time, at least 4 s between beams, and no sweep during a wave's spawn
  warning; Hard: 3 s and the combined patterns; warnings never shorten (rule 7).
- **Fairness rules from the code:** you can't jump while **guarding** or **jolted** (`PlayerController._update_jump`), and
  Bind roots you. So a beam **skips a player who is jolted or Bound** (a short grace), no Cablestalker and no Bind hazard in
  a sweep room on any mode, and no Shock-applying enemy in a Normal sweep room. Guarding is a choice: the hum tells you to let go.
- **Cost:** 10% max HP and Burn per hit, once per beam pass (Fire resistance cuts it). It punishes, never kills on its own
  from above 15% HP.
- **Attacking in the air:** today you can swing while airborne; the sweep rooms rely on that (jump, land, keep the combo).
  Checked in R3-02: no airborne-attack block exists in `PlayerController`, so a swing mid-jump stays allowed.
- **Where:** 4 of the Crucible's ambush rooms on Normal (5 on Hard), 1 field arena (the Test Range's warband). Never the
  first ambush of the region; the gallery course in R3-03 teaches the scan bar with no enemies first.

**The alarm** (field districts and dungeon wings that hold Sentries; Decision D4, default yes):
- Three **pips** on the HUD (a bell icon with pips: shape and number, not colour alone). A tripwire or a Sentry that sees you
  first adds one; pips fall one every 20 s of quiet.
- **At three pips: lockdown.** Laser posts seal the nearest room's exits for 20 s and a drop pod lands a reinforcement squad
  (warned by a red circle). Killing the Sentries or breaking the alarm box ends it early.
- It rewards reading sight lines (Sentries sweep a visible amber cone when idle) and moving well, and it never blocks the route.

## Movement kit 2 (new platform kinds; GDD 09 Jump courses)
Built in code like the region 2 kinds; every course passes `JumpCourse.shape_issues()` and keeps the region 2 sizing
rules (route gaps ≤ 3.5 m, rises ≤ 1.1 m, landings ≥ 2 m deep, nothing that hurts or Binds on a takeoff or landing).
- **Launch pad:** a warned pulse (0.6 s) throws you along a fixed arc to a marked landing (a long gap or a climb); the
  arc is drawn on the floor while you stand on it. Bot: a `"launch"` waypoint.
- **Rail platform:** a cargo platform on a rail (the moving log's code on a path with stops); some only run while powered.
- **Failing grate:** the crumbling cap reskinned (breaks 0.8 s after landing, back in 4 s).
- **Grav lift:** the spore-vent lift reskinned as an aether column (warned, lifts you 3 m).
- **Extending gantry:** a bridge that slides out when its relay or breaker is powered (the field's crossings).
- **Fall volumes:** coolant pools and cargo pits use region 2's rule (return to the last safe ledge, 6% max HP, never kills);
  coolant adds 1 Chill stack instead of Poison.

### Lasers and jumping combined (taught, then combined)
1. Low sweeper on flat floor: jump it (the Crucible's first wing, alone).
2. A laser gate across a conveyor: time the gap while being carried.
3. A rail platform that passes under a tall gate's dead window, then a low sweeper on the platform itself.
4. A launch pad whose arc passes between two cycling gates (the pad pulses only in their shared dead window: knowledge).
5. Failing grates under a sweeper's arc: keep moving or fall.
6. The Reactor Climb (dungeon, Hard parts optional): all of it, with coolant vents and a Sentry on Hard only (never a
   ranged enemy on Normal's first two courses).

## Puzzles (the "knowledge" part; built in `scripts/world/puzzles/` beside the region 2 kit)
1. **Prism relays:** a laser emitter, rotating prisms (any blow, a round or a spell turns one 90°; `ShotBreak` already
   carries ranged hits), and a receiver that opens a gate when the beam reaches it. The beam is a live laser (it hurts
   you), so turning prisms changes where you can walk. Taught: one prism. Later: three prisms, a beam that must cross a
   conveyor lane, and in the boss arena the beam turned onto the boss.
2. **Breaker panels:** two to four breakers, each switching a *set* of lasers on and others off (A on = B off). A
   lab log on the same floor gives the order; without it, it's trial and a few Burns. Built on `FloorHazard.set_group_active`.
3. **Power relays (field) and wing generators (dungeon):** interact to start (a 3 s spin-up you must stay near, like a
   valve but longer), with a guard pack and the cost that **powering also arms that area's security** (Sentries deploy,
   dormant lasers start cycling). The lights come on, so the area reads differently after.
4. **Conveyor switches:** reverse a conveyor to reach a ledge or to carry a pack away from you.
5. **Specimen tanks:** cracked tanks drain over 15 s, then hatch Splicerlings (the Hatching clutch, renamed): smash them first.
- Each piece takes a `save_id` (`PuzzleSave`), shows on the minimap with its own shape, and is in the Compendium world page.

## The Aetherworks Grounds (field)
- **Shape:** the portal pad at the south **Cargo Dock**. The lab dome sits in the middle, always in view and never
  crossable. Round it, four districts in a ring; each opens the next, and a **shortcut opens back to the Dock** from each
  (a lift, a one-way drop, then the cargo rail), so the ring is a loop by the end. The blast doors face north.
  - **Cargo Dock** (south, the hub): conveyors, stacked containers, a crane jump course (the first course, no enemies);
    the **Field Office** (Scout NPC, waystone, shrine, the first terminal).
  - **Specimen Gardens** (west): shattered greenhouses, overgrown planters (Hollowstumps), escaped experiments,
    Reedlash behind glass, coolant ponds. Relay 1 behind a prism relay.
  - **Test Range** (north-west to north): laser fences, Sentries on towers, tripwires; the **alarm** is taught here.
    Stealth is optional: going loud is a harder fight, not a fail. The **Proving Range** (optional): a timed combat trial
    with Bronze/Silver/Gold times that pays by grade and records your best (a build check you choose to take). Relay 2.
  - **Reactor Yard** (east): pylons, shock-floor gratings, coolant vents, cooling towers, a rail-platform crossing over
    a cooling pond; Voltoads in the overflow. Relay 3 behind breaker panels.
- **Relays:** each district ends at a relay: clear its guard pack, start it (3 s), and that district's security wakes
  (its Sentries deploy, its gate lasers start). The three lit relays power the **blast-door console** north of the dome.
  Lit relays are stored per trip; the map shows them.
- **At the doors, the Lockdown Siege** (below): win it once to open the Crucible and attune its waystone.
- **Packs** in recipe order along a typical route: skirmish at the Dock, kill zone in the Gardens, crossfire on the
  Range, guard (Bulwarks) in the Reactor Yard, swarm (a Splicerling tank row) on the ring, warband (Overseer) at the doors.
- The hunt, the Rampager and the events come from `FieldArea`. Region 3 hunt kinds: Voltoad, Bulwark, Overseer.
- **Field events (new recipes in `RegionDef.recipes`):** *Supply drop* (a pod lands, a robot squad guards it),
  *Escaped specimen* (an Elite experiment loose, a researcher's note pays a study), *Malfunction* (a robot stuck in a
  loop: free kill or free plates), *Data cache* (a terminal under a laser grid: a prism puzzle in the open).
- **Size:** about 130 cells on the route, 8-11 minutes for a first crossing.
- **Look:** decayed tech in mythic nature (see the palette): verdigris alloy, cracked domes with vines, moss on
  walkways, split concrete with aether veins, conduits that flicker. Approved lighting unchanged; tints via `srgb_to_linear`.
  **Owner's feedback (19 Dec 2026): region 3 looked like the other regions, not a run-down lab.** Step 274 rebuilt both looks
  (GDD 09): the built place leads, the overgrowth is the accent. Never dress it with another region's stone kit.

## The Lockdown Siege (unlocks the Crucible)
The Gate Siege loop (GDD 19, `GateSiege` reading `RegionDef.siege`), rebuilt for the lab and a bit harder than the Blight Siege.
| | Blight Siege | **Lockdown Siege** |
|---|---|---|
| Lanes | 4, one a rush lane | **4**, and **drop pods** land walkers mid-lane on waves 4+ (warned 1.5 s) |
| Waves | 6 (Hard 7) | **7 (Hard 8)**, about +20% walkers a wave |
| Lane twist | the flooding lane | **security fences**: one switch per lane raises a laser fence across it that **holds** the walkers for 5 s without hurting them (D3), bunching them for your wards and area attacks; the fence also blocks *you* and recharges for 12 s |
| Walkers | + Sporewing, Bogmarshal, Leechling | robots (plated, reboot near an Overseer), Splicerling columns that latch on wards |
| Heart | the Blightheart | **the Door Core**: the station's security core fights back with sweeper beams across the yard and a **Reboot pulse** (phase 2+) that restarts every wreck in 12 m unless you break its relay coil (hit it: 3 s stun, the opening) |
- Rewards: caches with region 3 loot, sapstones, the waystone attunes; replays as in GDD 19.

## The Crucible (dungeon)
Inside the dome: three wings round the **Containment Atrium**, a round hall with a dead lift shaft in the middle.
Each wing ends at a **generator**; each one you start lowers the lift a level and **re-arms that wing's security** (the
way back is harder than the way in: lasers you walked past now cycle, Sentries have deployed). Generator 3 brings the lift
to the bottom, where the boss waits.
- **Size:** about 560 open cells (1.1× the Hollow), about 32 bot waypoints, 30-40 minutes first run, 3 shrines and one
  **safe room** (a sealed office with a terminal: no spawns, a breather before the Reactor).
- **Wings:**
  1. **Research Labs** (west): lasers taught alone (gate, then a low sweeper you jump), a one-prism relay, terminals,
     Gristlehop and Sentry packs. Generator 1 also opens the north wing's sealed door (**forced backtrack 1**).
  2. **Specimen Holding** (north): cryo labs and tank rows, coolant vents and conveyors, Splicerlings, Voltoads,
     Cablestalkers; the **combination room** (breaker panels + low sweepers + a conveyor + one rail crossing). The
     experiment mini-boss **Patient Nine** waits in the holding pen at the wing's end and drops the **Override Key**.
  3. **Reactor** (east), behind the **key door** at the atrium (**forced backtrack 2**): the **Reactor Climb** jump
     course (lasers and jumps combined, above) up to the generator gantry, where the security mini-boss **the Custodian**
     guards generator 3; a different way back once the generator re-arms the wing.
- **The loop:** the atrium's ring corridor; after generator 2 the **lift itself** is a shortcut between wings.
- **Hazards:** laser gates and low sweepers (taught in wing 1), conveyors and coolant vents (wing 2), shock floor
  (shared), then all of them in the combination room, the Reactor Climb and the boss arena. Tripwires and the alarm in
  wings 1 and 3.
- **Dungeon events** (`DungeonEventKit`, new kinds for this dungeon; 6 spots, 4 a run, never on a forced backtrack):
  | Event | What happens | Reward |
  |---|---|---|
  | **Containment breach** | three tanks crack; smash them before they drain (20 s) or a Splicerling swarm hatches | shards; a chest if none hatched |
  | **Power surge** | the room's grating goes live for 30 s; fight from the crates (a jump) | a chest on the crates |
  | **Lost researcher** | a delver trapped behind a laser grid, guarded; solve the breaker to free them | Purge disks, gold, a lab log (a study) |
  | **Dormant racks** | a rack of switched-off Bulwarks; one is awake (read the faint amber eye) | the rack's cache |
  | **Salvage drone** | a friendly old drone (blue) selling parts and resistance chips at half price | the shop |
  | **Overclocked Sentry** | an Elite Sentry with a module in a gallery of cover; break the module first | an extra roll |
- **Secrets (4):** a vent duct off wing 1 (teaches it); the **Trial of the Grid** (prisms under sweepers, timed); the
  **Trial of the Swarm** (tank rows, smash before the hatch); the Hard-only Elite room (a Prototype Elite).
- **`Distortion.DUNGEONS`** gets a Crucible entry (its own `mix` for Creeping and Borrowed floor).
- Dressing themes: lab bench, tank row, reactor gantry; signature props (cracked tanks, cable bundles, toppled monitors,
  vines through ceiling panels, emergency lamps).

## Bosses (concepts; one narrowed advisor question each when built)
**Patient Nine (mini-boss 1, Specimen Holding, drops the Override Key):** the ninth subject, a long-limbed grafted
creature (Gristlehop stock, years in a tank). An experiment: soft, fast, Burn lasts 1.5× on it.
- **The arena:** a round holding pen with six specimen tanks joined by overhead pipes.
- **Pipe run:** it dives into a tank and travels through the pipes to another (`_begin_travel`: a bulge and sparks run
  along the pipe, so you can follow it; never a teleport), then bursts out at you (red circle 0.8 s at the exit tank).
- **Pounce chain:** three short pounces that leave Shock trails; the third is the long one.
- **Graft surge (the job):** below 50% it drinks a tank to heal 10% (1.2 s, a gulping tell). **Smash a tank** (any blow,
  like the specimen tanks) and it can't use it; once all six are broken it stops healing.
- **The opening:** a burst-out that misses leaves it stuck half out of the tank for 2.5 s (×1.5 damage, break gauge ×2).
- Two phases are enough for a mini-boss (GDD 18's three are for bosses): at 50% the pen's coolant vents start.

**The Custodian (mini-boss 2, the Reactor, guards generator 3):** a security mech twice a Bulwark's size.
- **Lockdown:** it plants four laser posts that draw a shrinking square round the arena (red floor line first); break a post to open a gap.
- **Sweep and bash:** a low sweeper from its chest (jump it) and a shield bash.
- **The opening:** after a full Lockdown cycle it **vents heat**: the back panel opens and it stands 2.5 s; ×1.5 damage there.
- Plated (the robot rules), Shock short-circuits fill its break gauge.

**Specimen Zero (boss, under the atrium):** the lab's first success, a huge grafted creature locked in a **containment harness** mech.
- **Loop:** the harness's core flares and a red arc paints the floor (tell) → a **full sweep beam** (low on the first
  ring: jump it; tall on the second: find the gap) → the harness **overheats**: vents open, the creature's core is bare
  for 3/3/2.5 s (**the opening its own move creates**, ×1.5 damage, break gauge ×2). Second string: a lunge-slam that
  leaves a shock puddle; a missed lunge pins its arm in the floor (a short opening).
- **Break gauge:** 10% of max HP, ×1.25 each time; full topples it for 5 s.
- **Breakable part: the emitter array** on its shoulders (12% of max HP, from behind or during the opening). Broken:
  no full sweeps (only short arcs), so the phase 2 prism puzzle uses the arena's own emitter instead; pays a second core and an extra roll.
- **Phases** (1 / 0.65 / 0.3):
  1. **Containment:** learn the sweep, the vent and the lunge.
  2. **Breach:** the harness cracks; the floor splits into platforms over coolant (rail platforms move between them);
     **four prisms** ring the arena: turn them so its own sweep reaches the **coolant receiver** on the arena wall (the
     dungeon's puzzle in the fight). The beam never hurts it (D3); the receiver floods the harness with coolant and forces a
     **long vent** (5 s, the biggest opening of the fight).
  3. **Meltdown:** it tears free of the harness: faster, feral, Burn on every hit; the reactor lasers cycle across the
     arena, coolant vents erupt, conveyors pull toward the coolant: every hazard of the dungeon at once.
- **A clear step up (owner, D12):** Specimen Zero must be clearly harder than the Spire Leviathan and the Gloam
  Matriarch, and beatable only with skilled movement and coordination: never with more HP or more adds. Its blows do hit **20% harder**
  (`Tuning.SZ_DMG_MULT`, owner, step 260), not only its arena's hazards.
  - Every move has a **movement answer** (jump the low ring, find the gap in the tall ring, leave the puddle, change
    platform); no spot in the arena is safe for a whole loop, and standing still to trade blows loses.
  - From phase 2 on, **two threats at once** (sweep while the rail platforms move; drones while the vent is open;
    turning prisms under the sweep), so the player has to plan a route, not react to one tell.
  - **Tighter, still fair:** tells shorter than the Matriarch's (never under the GDD 14 warning floor), openings shrink
    by phase (3 / 3 / 2.5 s), and a hit from the sweep or slam costs about a third of max HP at the band level.
  - **Checked, not assumed:** `tools/boss_hits.gd` per move; in R3-17 a stand-and-hit bot must lose while the route bot
    wins; R3-19 compares fight time, damage taken and first-try deaths against the Matriarch and says if the gap is too small.
- **Brood (a job, not padding):** while the emitter array is whole, two **repair drones** fly in at each 20% of HP lost and
  start re-sealing the harness (a red tether, 5 s); kill them or the break gauge drains by half.
- Rewards: a Zero Core (+1 and a roll for the array), Epic on first clear, two unique relics (step 206's rule), the
  Custodian one; goals, `Records.TIMES`, evolution requirements that read the new boss materials.

## Loot and build content (the pieces the danger is answered with)
Every piece speaks `BuildEvents` (GDD 22); stats are % shares; prices in `Tuning` per GDD 22 "Economy targets".
- **Chips:** Fire and Thunder resistance; *Grounding* (Shock on you lasts half as long); *Plate Breaker* (+60% damage to plates).
- **Relics** (examples): *Arc Coil* (on Shock applied: 25% to chain one stack to a nearby enemy), *Meltdown Cell* (on
  Overload: a second, smaller blast), *Scrapper's Hook* (on kill of a robot: its wreck can't reboot and drops a shard burst).
- **Armour perk:** *Insulated* (the first laser hit every 8 s is halved).
- **Boss uniques:** two for Specimen Zero, one each for Patient Nine and the Custodian (step 206's rule).
- **Shop stock** for the band; the Salvage drone event carries the resistance chips cheap.
- Check `claude/builds-b10` (targeted chests, rotating vendor) before R3-18 so the pieces land in its systems.

## Draft layouts
R3-08 drew the Grounds (`tools/aetherworks_map.py`, step 226: 51 x 54 cells, glyphs in its docstring, slots `G` relays, `K` console, `l` terminals, the siege arena `AetherworksField.ARENA`; R3-09, step 227, filled the relay, console and terminal slots and added `W` pocket walls and `D` barred doors). R3-13 drew the Crucible (`tools/crucible_map.py`, step 233: 47 x 51 cells, glyphs in its docstring; GDD 09 "The Crucible"). Legend to keep: `L` laser gate, `S` sweeper (`s` low), `~` coolant,
`=` conveyor (arrow letters for direction in the script), `T` tripwire, `G` generator / relay, `K` key door, `Y` secret
wall, `e` event spot, `P` patrol; check every letter against `FloorHazard.MARKERS` and the Spire's letters before use.

## Laser runs (owner, 20 Dec 2026; rows R3-22 to R3-24)
The owner's pick for making the region's lasers more fun: a **laser run** in each district, **on the route**.
- **What it is:** a 30-40 m corridor that leads to the district's relay. Step on the start plate (a glowing ring and a
  prompt): a klaxon, the entry shutter slams, and a **purge wall** wakes behind you. It is a tall red laser curtain
  that advances down the corridor. Its tell shows from the first moment: a pulsing floor band about 2 m ahead of it,
  a rising hum, and a shape besides colour (bars, not dashes). Ahead are lessons the region already taught, back to
  back: phased gates, low sweepers (jump), a conveyor stretch, failing grates. There is always a line through. A
  **kill-switch console** at the end powers every beam down (one loud power-down sound and lights out), opens the
  shutter and pays.
- **Caught:** the wall burns (a share of max HP plus Burn; Fire resistance cuts it, as with every laser) and **shoves
  you forward** past it, never back and never into another live beam. You can always finish, hurt and slower.
  It hits once per catch, then waits 1.5 s before it can hit again.
- **Pace (tuned, step 315, R3-24):** the wall moves at 4 m/s (run speed is 6), starts 8 m behind, and pauses
  while the player is Bound or jolted (the same grace as security sweeps). Sizing rule (unit test; owner's pick, step 297):
  sized on the real wait. The gates restart with the run, so a runner at 6 m/s and one at 5.1 m/s, crossing each gate in its
  next dead window (never more than one cycle), stay ahead of the wall; phase the gates into a green wave.
- **District twists:** Specimen Gardens: coolant puddles (Chill cuts jump reach, so gaps keep to 3.5 m or less).
  Test Range: tripwires inside the run speed the wall up by 20% for 3 s, and raise no alarm pip. Reactor Yard:
  conveyors (one with you, one against you) and shock grating.
- **Enemies:** none on Normal. On Hard and above, the run holds a few Splicerlings (Hard) or a Splicerling pair and a
  low drone sweep (Very Hard+), as `Tuning.LASER_RUN_ADDS[mode]`, an array as long as `Enums.Mode`.
- **Grades and pay:** Bronze, Silver and Gold times per run (as in the Proving Range), best time saved
  (`PlayerProgress`, read with a default). The grade pays once per trip. Gold the first time pays a schematic or a
  relic roll (numbers in `Tuning`).
- **Repeat trips:** the run fires every trip until that district's relay is lit. After that its shortcut opens,
  and the corridor sits dark and safe. A terminal at its start offers a re-run for a grade.
- **Rules kept:** lasers still never hurt enemies (D3); the map shows the run with its own shape; the bot runs it
  (a `laser_run` waypoint list), so `--region aetherworks` covers it.

## Status board (stages and batches)
Rows are plan rows, **not** step numbers. Stages run in order; rows inside a batch can run in parallel sessions
(they touch different folders).
| Row | Stage / batch | Step | Skill(s) | Depends on | Check | Model | Status |
|---|---|---|---|---|---|---|---|
| R3-00 | 0 Design | This plan, GDD 14 set, GDD 17 F stub, ROADMAP, AGENTS look line | `region`, `research` | – | unit | big | ✅ step 213 |
| R3-01 | **A Foundations** (parallel) | **Region framework:** `RegionDef` for region 3 (field/dungeon/band/records/recipes/siege slot), `AETHERWORKS_LEVEL_BONUS` per mode, `unlock_after` = the Hollow's clear, enemy `family` flag, bot `--region aetherworks` skeleton | `region` | – | unit + `--smoke` | medium | ✅ step 218 |
| R3-02 | A | **Laser hazard set:** line-sweep pattern; laser gate, sweepers (tall/low with the airborne check), **moving security sweeps for ambush rooms (scan bar, twin, cross, ring, rotor; grace when jolted/Bound)**, tripwire, coolant vent, conveyor, shock-floor reskin; enable/disable groups; minimap shapes; the low-beam sizing unit test; gallery | `dungeon` (step 3), GDD 14 | – | unit + `hazard_gallery` | big | ✅ step 216 |
| R3-03 | A | **Movement kit 2:** launch pad, rail platform (powered or not), failing grate, grav lift, extending gantry, coolant fall volume; bot `"launch"` waypoint; gallery course | `jump-course` | – | unit + gallery render + `--smoke` | big | ✅ step 217 |
| R3-04 | A | **Robot rules + Overload:** plates (share of HP, Blunt/Crush ×2, Sunder strips, Exposed ignores), half Poison/Bleed, short-circuit at 3 Shock, wrecks + reboot hook, Burn ×1.5 on experiments, the Overload reaction | `enemy-kind`, `item-economy` (GDD 22) | R3-01 | unit | big | ✅ Step 219 |
| R3-05 | **B Cast** | **Robots 1:** Sentry (sight line, lock, shot, alarm hook) + Bulwark (shield, plates, charge stuck, dormant-rack spawn style) | `enemy-kind`, `creature-model`, `creature-animation`, `sfx` | R3-04 | unit + `anim_sheet` + `hitbox_audit` 0 | big | ✅ step 221 |
| R3-06 | B | **Overseer:** Reboot, Lockdown posts, Focus; underlings; Prototype Elite modules | same | R3-05 | same | big | ✅ step 225 |
| R3-07 | B (parallel with R3-05) | **Evolved experiments:** Voltoad, Splicerling (+ specimen tank), Cablestalker (conduit travel, cable snare + drag); region 3 recipe set (+25% budget, attack slots unchanged) | same | R3-01, R3-04 | same | big | ✅ Step 222 |
| R3-08 | **C Field** | **Grounds map:** districts, ring and shortcuts, Field Office, courses, packs, hunt kinds, gate, waystone | `field-area` | R3-01..07 | `--smoke` + `--region aetherworks` | big | ✅ step 226 |
| R3-09 | C | **Relays, alarm, terminals:** relay puzzle + security wake, the alarm (pips, lockdown, drop pod), lab terminals + studies + schematic pickups (`PlayerProgress`, Compendium), prism relays and breaker panels (puzzle kit), field events, Proving Range | `field-area`, `dungeon` (puzzle kit), `ui-feature` | R3-08 | unit + `--region aetherworks` | big | ✅ step 227 |
| R3-10 | C | **Lockdown Siege:** drop pods, lane laser switches, Door Core (sweeps, Reboot pulse, relay coil) | `region`, GDD 19 | R3-08 | `--region aetherworks --at siege` + `--full` | big | ✅ step 230 |
| R3-11 | C | **Grounds look:** decayed-tech dressing, verdigris tints, cracked domes, conduits; props via `build_field_props.py`; Vulkan renders | `field-area`, `creature-model` | R3-08 | unit + renders + `--smoke` | medium | ✅ step 229 |
| R3-12 | C | **Portal entry:** listed after the Hollow's clear, camp board lines, saves with defaults | `region` (portal-entry.md) | R3-10 | `--smoke` + save test | light | ✅ step 232 |
| R3-13 | **D Dungeon** | **Crucible 1:** map (~560 cells), atrium + lift stages, three wings, generators re-arming security, key door, 3 shrines + safe room, 4 secrets, minimap, `Distortion.DUNGEONS` entry | `dungeon` | R3-02..09 | `--region aetherworks --at dungeon` | big | ✅ step 233 |
| R3-14 | D | **Crucible 2:** Reactor Climb and the combination room, dungeon events (6 kinds), dressing, bot route, bench scenario `crucible` | `dungeon`, `benchmark` | R3-13 | `--full` once + bench | big | ✅ step 244 |
| R3-15 | D | **Patient Nine** mini-boss (pipe run, tanks, graft surge) | `enemy-kind`, `creature-model`, `dungeon` | R3-13 | boss bot run | medium | ✅ step 246 (`PatientNine`, pen `F` built by `Crucible._build_patient_pen`; bot fight ~38 s, 1 pipe run, toppled 2) |
| R3-15b | D | **Custodian** mini-boss | `enemy-kind`, `dungeon` | R3-14 | boss bot run | medium | ✅ step 249 (`Custodian`, alone on gantry `U`; bot fight ~77 s: 1 Lockdown, 2 sweeps, 1 vent, toppled 2) |
| R3-16 | **E Boss** | **Specimen Zero 1:** loop, opening, break gauge, emitter array, phases 1-2 (prisms) | `enemy-kind`, `creature-model` | R3-14 | boss runs | big | ✅ step 247 |
| R3-17 | E | **Specimen Zero 2:** Meltdown, repair drones, rewards, uniques, records, goals, evolution reqs | same | R3-16 | `--full` | big | ✅ step 258 |
| R3-18 | **F Finish** | **Loot and build pieces:** chips, relics, Insulated perk, **schematics at the Forge** (saved set, Forge page, ~8 pieces), shop stock, loot tables for the band | `item-economy`, `ui-feature` | R3-04 | unit | medium | ✅ step 223 |
| R3-19 | F | **Balance pass (required):** Normal + Hard; two preset builds (a coherent one, a random-gear one); arrival level; packs, jumps on every form, lasers under Chill | `balance-pass` | all | table + 3 runs | medium | ✅ step 265 (closed by the owner: Normal measured, one run per build, no retune; Hard, Chill jumps/lasers and repeats not done, numbers in `docs/region3/r3-19-balance.md`) |
| R3-20 | F | **Docs, perf, trailer shot:** GDD 08/09/14/17/18/19 tables, Compendium, `bench.sh` `aetherworks` + `crucible` | `verify-and-ship`, `docs-sync`, `benchmark` | all | unit + bench counts | light | ✅ step 268 (merged after R3-19 closed with no retune, so the tables carry the numbers as they are; the R3-19 measurements are in GDD 09 "Region 3 numbers"; bench `aetherworks` 1,742 calls / 1.20M tris, `crucible` 864 / 255k; trailer shot `lab` recorded, not yet in the cut) |
| R3-22 | **G Laser runs** | **Laser run kit:** `LaserRun` (start plate, shutter, purge wall with tell, burn and forward shove, kill-switch console, grades and best time, Hard+ adds from `Tuning.LASER_RUN_ADDS`), minimap shape, pace unit test, a gallery corridor, sounds (klaxon, wall hum, power-down) | `dungeon` (hazards), `jump-course`, `sfx`, `ui-feature` (grade banner) | – | unit + gallery render | big | ✅ step 295 (`LaserRun`, gallery `laser_run_gallery`; owner's pick: the pace rule is sized on the real gate wait (step 297), so phased gates can sit back to back; GDD 14 "Laser runs") |
| R3-23 | G | **Three runs on the route:** Gardens (coolant), Test Range (tripwires speed the wall), Reactor Yard (conveyors, shock grating), each ending at its relay; map edits in `tools/aetherworks_map.py`; repeat-trip rule; bot waypoints | `field-area`, `jump-course` | R3-22 | `--region aetherworks` + `field_audit` | big | ✅ step 300 (`GroundsRuns`, map glyph `r`: Gardens north from (6,33), Range east from (31,9), Yard south from (40,33), 34 m each, own walls on open ground; the bot runs all three: `run_plate`/`run_end` waypoints; the Dock's containers are now solid to the bot's nav; packs `q` (7,28)→(8,28) and `p` (39,34)→(37,35) moved off the corridors) |
| R3-24 | G | **Tune and document:** wall pace and grade times from bot and hand runs (Normal + Hard), rewards in `Tuning`, GDD 09/14 lines, menu-fit for the grade banner | `balance-pass`, `docs-sync` | R3-23 | unit + `--region aetherworks` | medium | ✅ step 315 (wall 4 m/s, grades 2.0 / 1.55 / 1.25 x pace time: Gold 5.5 / 5.0 / 6.0 s; rewards already in `Tuning`; GDD 14 "Laser runs" Tuned; Hard hand run still open) |
### Batches (start every row in a batch at once, each in its own fresh session)
A batch starts only when every row of the batch before it is **merged to `main`** (each row's dependencies are then met).
Rows in one batch touch different folders; where two share a file, the note says who merges first.

| Batch | Rows, in parallel | Sessions | Note |
|---|---|---|---|
| 1 | R3-01 region framework · R3-02 laser hazard set · R3-03 movement kit 2 | 3 | none depend on each other |
| 2 | R3-04 robot rules + Overload | 1 | needs R3-01's `family` flag; the only row free here |
| 3 | R3-05 Sentry + Bulwark · R3-07 evolved experiments | 2 | both add to `EnemyProfiles.DATA` and `build_creatures.py`: R3-05 merges first, R3-07 merges `main` before its own merge |
| 4 | R3-06 Overseer · R3-18 loot and build pieces | 2 | R3-18 can start in batch 3 instead if a session is spare (it needs only R3-04) |
| 5 | R3-08 Grounds map | 1 | needs the whole cast (R3-01..07) |
| 6 | R3-09 relays, alarm, terminals · R3-10 Lockdown Siege · R3-11 Grounds look | 3 | all three edit the Grounds field script: R3-09 merges first (the siege opens after the relays), then R3-10, then R3-11 (dressing only) |
| 7 | R3-12 portal entry · R3-13 Crucible 1 | 2 | separate systems (camp/portal vs dungeon) |
| 8 | R3-14 Crucible 2 · R3-15 Patient Nine | 2 | both touch the Crucible map: R3-14 merges first; Patient Nine keeps to Specimen Holding |
| 9 | R3-15b Custodian · R3-16 Specimen Zero 1 | 2 | Reactor room vs boss arena |
| 10 | R3-17 Specimen Zero 2 | 1 | |
| 11 | R3-19 balance pass | 1 | measures the finished region |
| 12 | R3-20 docs, perf, trailer shot | 1 | after R3-19 so the GDD tables carry the balanced numbers |
| 13 | R3-22 laser run kit | 1 | new system; the field script is untouched |
| 14 | R3-23 three runs · then R3-24 tune and document | 1 each | R3-23 edits the Grounds map and field script; R3-24 follows it |

**22 rows in 12 batches.** The single-row batches (2, 5, 10, 11, 12) are where the dependency chain is tight; nothing else is
free then. Starting sessions together: each runs `tools/sh/branches.sh --check <n>` before pushing its claim, so two
sessions started in the same minute don't take the same step number (the later one takes the next).

Prompt for each session (swap the row):
```
Region 3, plan row R3-xx (docs/PLAN-region3.md, status board and Batches). Start with lean-session and session-sync,
claim the next free step number with "plan row R3-xx" in the claim, then follow the row's skill(s). Run the row's Check,
merge to main when verified, and tick the row's Status with the step number.
```

## Decisions (owner's picks, 18 Dec 2026)
- **Kept as planned:** names (Aetherworks Grounds, the Crucible, Specimen Zero); look decayed and overgrown inside and out (D7);
  band Grounds 38-43, Crucible 38-52 on Normal (D1; R3-19 may still move it from measurement); relays then the Lockdown Siege;
  campus ring; three wings round a lift; cast 6 returning + 3 evolved + 3 robots; Poison/Bleed half on robots (D6); the
  Overload reaction (D2); the alarm in the field and dungeon wings 1 and 3 (D4); packs +25% with more ranged and Elites;
  no new death rules; Specimen Zero in a containment harness.
- **D8 Security sweeps in ambush rooms:** Normal one beam at a time, 4 s apart; all six listed patterns (scan bar, twin bars,
  cross, ring pulse, rotor, rotor plus bar). Not built: closing walls, grid flicker.
- **D9 Terminals:** both the +10% study bonus and Forge schematics.
- **D3 Lasers never hurt enemies.** GDD 14 rule 3 holds everywhere: the siege fences hold walkers instead, and the boss's
  prisms feed a coolant receiver that forces a long vent.
- **D5 No hacking.** No robot ever fights for the player; R3-21 is dropped.
- **D10 Two mini-bosses:** Patient Nine (Specimen Holding, the Override Key) and the Custodian (the Reactor, generator 3).
- **D11 Movement pieces:** launch pads, rail platforms, failing grates, grav lifts, extending gantries, conveyors. Not
  built: zip lines, the high-jump strip.
- **D12 Specimen Zero is a clear step up** from the first two bosses: skilled movement and coordination, not stats (see Bosses); one exception, owner step 260: its blows hit 20% harder.

## Research (18 Dec 2026)
- **Machines with parts you strip** (Horizon Zero Dawn): first versions of a machine show their weak point; later,
  armoured versions make you strip plates first; few weak points per machine for readability; heavy machines turn slowly
  to keep their weight; alert music marks unseen / hunted / hiding. → robot plates, one weak point each, Prototype
  modules on Elites, the alarm's three states. Sources: gamedeveloper.com "Horizon: Zero Dawn Design Analysis";
  "Making Horizon Zero Dawn's Machines feel like living creatures".
- **A research station as a mega-dungeon** (Prey, 2017): one interconnected station that was working until recently,
  spaces that read as once lived in, "don't create puzzles, create challenging environments", and wariness of "a locked
  door with a key the player has to find". → the field ring with shortcuts, generators that change the wing, puzzles made
  of the station's own systems (lasers, breakers, conveyors), one key door only (the formula's). Source: gamedeveloper.com
  "Designing Prey's sci-fi space station to be like a 'mega-dungeon'".
- **Trap gauntlets** (Path of Exile's Labyrinth): each trial teaches one trap type alone, the Labyrinth combines them;
  sawblades run along a line independent of the player. → taught-then-combined lasers, the six-step laser and jump ladder.
  Sources: poewiki.net "Trial of Ascendancy", maxroll.gg "Labyrinth Guide".
- **Density is not difficulty** (Last Epoch forum discussion, player opinion): more bodies feel powerful unless they bring
  more threats (rares, telegraphed big hitters). → bigger packs with more ranged pressure and Elites, not more melee slots.

## Risks
- **Lasers and the top-down camera:** a low beam's height is hard to read from above. The floor arc, the beam's own shadow
  line and a hum carry it; render each laser kind in the gallery (R3-02) before any room uses it.
- **The alarm could feel unfair:** never on a forced route without a breakable box; pips always fall back; R3-19 checks it.
- **Reboot can drag fights out:** a wreck needs one blow to scrap; reboot only within 10 m of a live Overseer; cap two reboots per wreck.
- **Bigger packs and perf:** the `bench.sh` scenarios are required rows (R3-14, R3-20), not "later".
- **TestArena still names regions in places:** R3-01 routes region 3 through `RegionDef` like step 122 did; `--full` counters stay the same.
- **Region 2 is unbalanced:** R3-19 measures arrival from a Hollow clear; if region 2 is off, say so rather than tuning region 3 around it.
