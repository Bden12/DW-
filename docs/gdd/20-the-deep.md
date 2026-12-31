# 20 · The Lantern Deep: the mine under the Spire (look slice built, step 402)

> **Owner's decisions (step 402, 22 Dec 2026).** The look (DEEP_LOOK, the Hush, the Glimmerwick) is **approved**:
> keep it. Regions 2-4 opened through the Realm Portal before this was built, so the Deep is no longer the road
> to region 2: **the shaft opens under the Drowned Spire once the Leviathan falls; depths 1-12 are an optional
> mid-game descent; beating the Lode Warden at depth 12 opens the endless, ranked Deep.** Where the text below
> says it leads to region 2, this note wins.
>
> **Playable so far (step 404): one trip, depth 1** (`DeepDungeon`, `TestArena.enter_deep`). In by the shaft in the
> Leviathan's hall, then by its own shaft on the camp's north terrace (`CampShaft`, step 417). The Glimmerwick walks you through two stops to a last stand at the
> lampstead. Seams, waylamps you light, sleepers in the dark pockets, a cache behind a cracked seam. Fall or leave
> early and you keep half the deepglass. Numbers: `Tuning.DEEP_*`. **Not yet:** the glowmoss cost (nothing drops or
> sells it, so it would lock the mode; it comes with the chart, and so does the Moss pack), the chart, deeper depths.
>
> **Generated caves (step 408).** Until you first hold a lampstead you get the hand-made cave (`DeepMap.first`); every trip
> after that is drawn from a seed (`DeepMap.make(seed, depth)`), and the same seed is always the same trip. How:
> `DeepSections` holds hand-made sections as text maps (3 arrivals, 4 galleries, 4 caverns, 4 side workings, 3 lampsteads).
> The seed picks a chain of them, mirrors some, **weathers** each (corners fallen in, alcoves worn out), then places lamps,
> seams, sleepers, caches, moss and water by rule. `DeepFights` rolls what attacks. Two stops at depths 1-4, three at 5-8,
> four after. To add a section: add it to `DeepSections`; `tests/unit/test_step408.gd` builds 150 trips and says what is
> wrong with it. See one with `SEED=12 tools/sh/render.sh screenshot_deep out.png plan`. A whole depth 1 map holds about
> 50-55 deepglass (for Marrow's prices).
>
> **Marrow's shop (step 409).** Marrow stands at a bench at the foot of the shaft, where every trip begins, by a lamp that
> never goes out. He is a place in the arrival section (`"marrow"`, `"lamp_bench"`), so he moves with the cave. Four
> upgrades of five ranks at **50, 75, 105, 140, 180** deepglass (owner's rule: an early rank is about one good trip), and
> glowseeds (4) and blast caps (6) to throw. The first time you meet he gives you two seeds and a cap. Rules: `DeepShop`;
> numbers: `Tuning.DEEP_PRICES`, `DEEP_STOCK`, `DEEP_SEED`, `DEEP_CAP`; throwing: `DeepDungeon.throw`, `DeepThrown`. Only
> banked deepglass spends, so what a trip finds is spent before the next one.
> **Quick slots:** seeds and caps are `DiskDef`s thrown from the quick slots, outside the shared disk cooldown. Going
> down they take the slots you last gave them, or empty ones; back in camp your own slots return (`Inventory.camp_quick`).
> Check it with `tools/deep_check.gd` (`-- run`, `-- fall`, `-- gen 1 2`); look at it with `tools/screenshot_descent.gd`.
>
> **The Deep Chart (step 413).** `DeepChart` (rules) and `DeepChartView` (the page) are the map you choose your road from: 12 depths,
> three or four caves a depth, drawn once per player from a seed and saved. It opens from the camp's shaft, the Spire's shaft and
> a held lampstead; Marrow has a copy to look at. A cave is the same cave every time (its seed comes from the chart).
> - **Reach:** you can try any cave next to one you hold; one further shows its kind; the rest is a glimmer.
> - **Kinds:** old road; cache (a second chest at the end); rich vein (seams pay half again); something big (from depth 3: a Super
>   Elite leads the last stand, 15 more deepglass); great lamp (exactly one each at depths 3, 6 and 9).
> - **Glowmoss:** a trip costs 2, one more every other depth, and 1 for each held cave the beetle walks through from the nearest
>   great lamp or the shaft. Your first trip is free. Saltmere gives it once you have been down (bloom 1, Spire chest 2, Rare / Elite /
>   Super Elite 1 / 2 / 3); Marrow sells it for 5 deepglass. The pack holds 12, 4 more a rank of Moss pack.
> - **Pressing on:** at a held lampstead, feed the beetle to go straight to a cave next to it: the walk is free and the deepglass is banked.
> - **Depth:** half an Overload level a depth (depth 11: Overload 5), enemy level +1, and 10% more deepglass.
> - **Bad ground** (hazard caves) and **colossus caves** turn up below the Gate only (steps 460, 474).
> Check: `tools/deep_check.gd -- chart` (`-- gate`: the Lode Warden). Numbers: `Tuning.DEEP_MOSS`, `DEEP_DEPTH`; checked in step 484 (Balance pass, below).
>
> **Biomes and hazards (step 422).** `DeepBiome` says what a cave is made of from its depth: rock, floor, air, which pieces stand in for
> the mine kit's, and what grows from the walls. The map, the fights and the footprints are the same in all three. **Looks approved by the owner
> (22 Dec 2026): keep them.** `DeepHazards` places each biome's pair from the cave's own seed.
> | Depths | Biome | Look | Hazards |
> |---|---|---|---|
> | 1-4 | Flooded Workings | the approved mine: adds nothing | geysers, mire (an oval pool) |
> | 5-8 | Crystal Galleries | cold blue-grey stone, white quartz (never blue, violet or deepglass green) | shock beds (three plates of charged quartz, live one after another), falling crystal |
> | 9-12 | Fossil Beds | dry, banded, warm; ribs, tusks, shells, a skull for the hoist; no water | spore traps, rockfall (three boulders along a line) |
> - **Where:** never within 3 m of the beetle's road (you can always walk beside it; bad ground, below, is the one exception), never by the arrival, a lamp, a seam, a chest or the
>   lampstead, and none further than 9 m off the road, so the lamp shows them. Your first trip has none. They stop once the lampstead is held.
> - **How many:** 3, one a stop, and one more each depth into the biome (`Tuning.DEEP_HAZARDS`; first estimates).
> - The Hush never hides a warning: every ring is drawn over it (the shock bed has its own for this).
> See one: `SEED=23 DEPTH=6 tools/sh/render.sh screenshot_deep out.png haz1`.
>
> **Eyes in the dark, and fire that lights (step 451).** `DeepVeil` (rules), `DarkEyes` (the glints), `DeepLight.veil` (the smoke).
> - **Hidden:** an enemy out past the light sinks into the smoke until only its eyes are left: no nameplate, no dot on the map. Light brings it
>   out at once. So does winding up or striking, and any blow it takes, for 2 s (`Tuning.DEEP_VEIL`). Red danger marks are drawn over the
>   smoke as before, so nothing it does to you is hidden. Bosses and mini-bosses are never hidden, and a held cave hides nothing.
> - **Sleepers** in the dark pockets are there from the start of the trip, lying towards the road. They wake when they notice you or you walk in
>   on them. The ones a gate lamp wakes (the Drowned Gate) still come up as it catches.
> - **Fire is light:** burning fields, an Ember Trail, the Burner finisher's fire each hold off the Hush, 0.9 m wider than the flames, for as
>   long as they burn (`DeepLight.fire`). An enemy's fire lights too: it burns you, but it is light.
> See it: `SEED=12 tools/sh/render.sh screenshot_deep out.png eyes` (`eyes_off`: the same, not hidden).
>
> **Bad ground: hazard caves (step 460).** About one cave in eight below the Drowned Gate (`DeepChart.HAZARD`), taken from the old roads: no chart
> changes its roads or its other caves. Depths 1-12 have none.
> - **One stretch:** after the first stop the road runs through a passage two cells wide (`DeepSections.GAUNTLETS`: throat, dogleg, chicane), with four or
>   five bands of the biome's own pair right across it (`DeepHazards._gauntlet`). What has a rhythm fills the passage, each band 1.3 s behind the
>   last: cross in its quiet. Mire and spore traps lie to one side, then the other: weave. The rest of the cave keeps the safe road.
> - **It says so:** on the chart, with a timber frame at its mouth, and in words as the beetle nears it. The beetle does not wait.
> - **Fair, by test** (`test_step460`): on Normal and on Nightmare, someone at 4.4 m/s (you run at 6) can always stand somewhere safe inside the
>   *unwidened* 9 m lamp and reach the far side untouched. Add a passage or a hazard and the test says if that stops being true.
> - **Pays:** 15 more deepglass (`Tuning.DEEP_DEPTH.bad`) and a second chest at the lampstead.
> Play it: `tools/deep_check.gd -- bad 13 16 19`. See it: `SEED=5 DEPTH=13 KIND=hazard tools/sh/render.sh screenshot_deep out.png haz4` (or `plan`).

Under the Drowned Spire, an old flooded mine runs out beneath the sea. It's the only road to the
next region. The mine is pitch dark, and the dark itself hurts. You go down behind a **Glimmerwick**,
a placid lantern-backed burrowing beetle. It crawls a chosen route from stop to stop, its lamp
lighting a safe circle around it. Keep to the light, fight what comes out of the walls at every
stop, gather **deepglass** from the seams, and go a little deeper each trip. At depth 12 the
**Drowned Gate** waits. Beat its warden and region 2 is open. Past that, the Deep goes down forever,
harder at every level, as an endgame.

The model is the endless-mine league mechanic of a well-known online action RPG (sources below):
- a fuelled cart you follow through darkness that damages you;
- a currency from the mine buys upgrades (light radius, fuel capacity, darkness resistance);
- flares and explosives compete for that currency;
- a node chart of paths, side caches behind breakable walls, and difficulty that rises with depth.

Only the general mechanic carries over. The names, creatures, art and progression are ours.

## Why it fits
- **A journey between regions.** The homage walks you from area to area; the Deep makes the walk
  to region 2 an adventure you earn, a little at a time.
- **A third kind of play.**
  - The field is open and roaming.
  - The dungeon is rooms and secrets.
  - The siege (GDD 19) is defend-and-build.
  - The Deep is *pressure and route choice*: how far to stray from the light for that seam, and
    whether to spend deepglass on going deeper or on the flare that saves you.
- **It reuses what exists:**
  - segments are `TileLayout` text-map chunks;
  - stop ambushes use `Encounter` + `SpawnStyle`;
  - cracked seams are `BreakableWall`s;
  - the darkness follows the hazard rules;
  - depth scales like Overload.

## The run
1. **Getting in.** After the Spire Leviathan falls, a cracked floor in its arena opens a shaft down.
   At its foot is the **Deep Camp**, a small rest stop that has (built: Marrow, step 409; the beetle waits beside him):
   - the delver NPC, **Marrow the lampwright**;
   - the Glimmerwick's pen;
   - a waystone (fast travel from the Frontier Camp's shaft once reached).
2. **Fuel.** Each trip costs **glowmoss**, food for the beetle's lamp. It drops in region 1 (field
   blooms, Spire chests, Rare enemies) and Marrow sells a little. Deeper segments cost more.
   This ties the Deep to the region above it, like the reference's fuel does.
3. **The chart.** Marrow's **Deep Chart** is a grid of nodes. Reached nodes are lit; next to them,
   unexplored ones show only a hint (biome, a cache, a "something big" marker). You pick a lit node
   and the next one to travel to; the cost in glowmoss shows before you go.
4. **A segment.**
   - The Glimmerwick crawls the path between two nodes at walking pace.
   - Its lamp lights a circle of about 9 m. Outside it is the **Hush**.
   - Side passages branch off: deepglass seams, cracked seams (blast them open for caches), dark
     pockets with sleeping enemies.
   - The beetle doesn't wait. Stray too long and you're in the dark.
5. **Stops.** At each node the beetle halts and the walls wake: an emergence ambush (`Encounter`
   budget by depth, `SpawnStyle` burrow, rise and hatch). Clear it and the beetle moves on. Some
   nodes are special:
   - **cache** nodes with a guaranteed chest;
   - **hazard** nodes (built as bad ground, step 460: a corridor of the biome's own hazards);
   - **colossus** nodes, a mini-boss with GDD 18 rules (built, step 474: the Wickgulper, below);
   - **waypoint** nodes, a lamp you light that becomes a checkpoint you can start from next trip.
6. **Ending a trip.** Reach the chosen node and the trip ends. Rewards are banked and you go back
   to the Deep Camp. If you're knocked out, you keep half the deepglass and the beetle crawls home.

## The Hush (darkness that hurts)
It follows the hazard rules (GDD 14), so it's fair:
- **Warn before it hurts.**
  - Stepping out of the light starts a 2 s grace, with the screen edge dimming and a heartbeat sound.
  - Then **Hush** stacks build, 1 per second, shown on the HUD's status row.
  - Each stack drains a share of max HP per second, and the share grows with the stacks (step 404: 0.8% a stack,
    10 at most, so about 20 s from full to nothing).
  - You still make out the ground round your feet, cold and dim, and that patch shrinks as the stacks build.
- **The matching resistance cuts it:** Dark resistance. That gives Dark-resist chips and armour a
  real job here.
- **Light clears it.** Stacks fall off fast in any light (the beetle, a flare, a lit waypoint, a
  burning Ember field).
- **It stays after the lampstead is held, at half strength** (step 650, `DEEP_HUSH_HELD`): the same grace and stacks,
  half the drain, and the screen and heartbeat close half as far. Hazards and rockfalls stay asleep. The lampstead,
  the beetle, the way up, the onward choice and the reward chests stand in light; the caches out in dark pockets don't.
  It can still knock you out, under the old rule: after a held lampstead you keep all the deepglass.
- **Players only.** Enemies don't take the Hush. They hide in it (built, step 451): eyes glinting in the dark,
  only fully visible once lit, like the reference's ranged monsters hiding outside the light.

## Tools: flares and blast caps
- **Glowseeds** (flares): throw one to light a 6 m circle for 25 s. You carry a few (upgradable).
  For side passages, or a fight that spills out of the beetle's light.
- **Blast caps** (explosives): thrown, then a 1.1 s fuse with a **blue** ring (it can never hurt you, and red means danger). They break **cracked
  seams** (side caches, shortcuts) and hurt enemies, but not you (players only).
- Both are bought from Marrow with deepglass, the same currency as the upgrades. That's the
  reference's deliberate temptation: spend now for safety and loot, or save for a permanent upgrade.

## Upgrades (Marrow, for deepglass)
| Upgrade | Effect per rank (5 ranks each) |
|---|---|
| Lamp | the beetle's light radius +1 m |
| Moss pack | carry 4 more glowmoss (12 at first) |
| Hush ward | Hush stacks build 10% slower |
| Seed pouch | +1 glowseed carried, +3 s burn |
| Cap belt | +1 blast cap carried, bigger blast (3 m, +0.3 m; twice a weapon blow, +0.3) |

## Depth
- **Depth** is the chart's row. Each depth adds enemy level and an Overload-style multiplier (HP,
  damage, Elite odds) from a table in GDD 10. More affinity and commander rolls, and better loot
  (higher weapon grades: a drop source for the Delta to Omega grades the backlog is missing).
- **Biomes** change every few depths. Each has its own dressing theme and hazard pair, like a
  dungeon:
  - **Flooded Workings** (1–4): geysers, mire;
  - **Crystal Galleries** (5–8): shock panels, falling crystals (a planned hazard);
  - **Fossil Beds** (9–12): spore traps, rockfall.
- **The Drowned Gate** (depth 12): a short hand-built dungeon (a text map with secrets and hazards)
  ending in a boss, **the Lode Warden**, built to GDD 18. Beating it opens the tunnel's far end:
  **region 2's field, reached on foot**. Its camp and portal entry unlock (saved).
- **Past the gate** the chart keeps going down for the endgame: endless depth, a best-depth record (ranked, the second board beside the Aether Faults, GDD 11),
  and every 10th depth a colossus node.

## The Drowned Gate (built, step 441)
*Doors taller than the shaft, shut from the other side.* Depth 12's trip, hand-made: it teaches the boss's one idea, that light is something
you spend, before you meet him.
1. **The doors stop you.** The beetle walks you to two huge doors with three dead iron lamps beside them (the hall's own posts) and waits.
2. **You carry the light.** Take a flame from the beetle, or from any lamp that burns, and run it through the dark. It is a small safe circle that
   shrinks as you go; passing a lit lamp tops it up. Bring it to a dead lamp and that lamp burns for good, with its own safe circle.
3. **Three lamps, three places:** one close by and safe (the lesson); one through flooded workings, among geysers; one out in the fossil beds, under
   falling rock, with an ambush when it catches.
4. **The doors open**, the beetle goes through, one last stop, and the Lode Warden's hall. Beating it opens the endless Deep.
5. **Three caches** behind cracked seams, for whoever strays.

**As built.** `DeepMap.gate()` is the whole map, hazards placed by hand (`"hazards"`, `"gate"`); `DrownedGate` the doors, `GateLamp` the three lamps,
`DeepFlame` the light you carry, `FlameSource` where you take one; `DeepDungeon` ("The Drowned Gate") joins them up. Numbers: `Tuning.DEEP_GATE`.
- **The doors are the beetle.** Shut, the two leaves are one picture in brass and turned copper: the Glimmerwick, wings folded, the lock the lamp in its
  belly. Each lamp you light burns on the doors too and pushes the Hush back there. With all three, and you back in the court, the lock turns and
  the wings lift.
- **The flame** lasts 9 s away from any lamp; its circle draws in from 4.2 m to 1.9 m, a blow costs it 1.5 s, and it warns 3 s before the end.
  The straight run to the flooded lamp is longer than that, so the waylamps on the way matter: light one and it feeds you.
- **The camera** draws back and down in the court (`DEEP_GATE_VIEW`, `CameraRig.frame_room`'s pitch): from the usual height the doors are off the screen.
- **Going again:** once held, a new trip finds the doors shut and the lamps eaten, like any cave that fills back up.
- See it: `tools/screenshot_gate.gd` (one picture a beat).

## The endless Deep (built, step 446)
*Past the Drowned Gate the tunnel goes on, off the bottom of any map Marrow has.* Opened by beating the Lode Warden. No last depth.

**A fourth biome: the Basalt Organ** (depths 13-16, then in the draw). Under the fossils the stone is black and cooled into six-sided pipes, floor to
roof, stepped like stairs. The sea breathes through them and the whole place sounds, low, like an organ. Charcoal stone, ash-pale pipe tops you walk
on, a crust of dull sulphur in the joints. Dry. The other three are round, spiked and banded; this one is all straight edges.
| Hazard | Warns | Does |
|---|---|---|
| **Pipes**: a run of six-sided columns in the floor | the tops they will come up through ring red, one after another | they slam up in a run (9% max HP) and throw you clear; they stand a while, then sink. `DeepFall.Kind.PIPES` |
| **Breath**: a row of holes low in the rock | a rising note and a red lane that fills | a long gust down the lane: barely hurts, but **pushes you** (7.5 m/s; you run at 6), out of the light if you let it. Step out sideways. It always blows away from the road, and takes enemies too. `DeepBreath` |

**The chart goes on.** Rows are drawn from your own chart's seed, each by its own dice, three further than you have gone, so nothing you hold ever changes
(`DeepChart.make`, `bottom`). The page is a window of twelve rows that follows the cave in focus; the mouse wheel scrolls it. After the Warden falls the
Glimmerwick can be fed in its hall, and you go on.
- Biomes: 13-16 the Basalt Organ; then a new one every four depths, drawn from all four, never the same twice running.
- A great lamp every third depth, as above. From 17 on a cave also has one hazard from another biome.
- Harder at every depth by the rule the chart already has (half an Overload level a depth, no cap), and paying more by the same rule.
- The glowmoss a trip costs stops growing at 10 (`Tuning.DEEP_MOSS.most`), plus any walk: a bare pouch holds 12, so moss never ends the Deep.
- **Ranked:** your deepest lampstead below the Gate, with when, with whom and with what: the **Lantern Deep** row of the Records page (camp plaque and Fault page, step 447) (`DeepChart.record`; saved as `deep.record`).

**The look.** The rock skin is built as real columns (`DeepRock.pipes`) on the same six-sided grid the floor shader draws (`hex` in `deep_marks`), so walls stand up out of the floor's
own honeycomb. Pieces `pipe_*` in the kit; the landmark is a wall of pipes bowed like an organ's front.

## The Wickgulper (step 474): the colossus caves
*A cave angler as big as a cart, nearly blind, that crawls on its fins and eats light.* One cave in every tenth row below the Gate (depths 20, 30, 40...)
is a colossus cave (`DeepChart.COLOSSUS`). It takes the place of an old road where the row has one, never of the great lamp, and always leaves other
roads past it; no other cave of any chart moved. The way there is an ordinary cave; its last hall is the lair (`DeepSections.LAIR`), 31 x 24 m with one
doorway, whose bars rise behind you.

**The trick: it wants the light, you need it.** The Lode Warden hunts you; this one hunts lamps. Four glowcaps light the lair (`GulperLair`), and it goes
for the one nearest you.
- **Gulp:** a red lane to that light. Step out of it: the light goes down, sticks, and it is **choking** for 3.6 s, the main opening. The light shines
  through its side, a safe circle beside it. The cap grows back after 16 s, and it never takes the last one: then it lunges.
- **A glowseed is bait:** one on the floor is what it wants before any cap; it chokes 1.2 s longer, and you keep the cap. Never needed.
- **Lunge:** a red lane through you to the wall; if it caught nobody its jaws hang there (2.6 s). **Snap:** a red cone up close.
- **False lamps:** little lamps flung off its lure, each in a red ring, that burst. They look like light and hold off nothing.

| Phase | The lair | New |
|---|---|---|
| 1 Hungry (100-50%) | four caps and the beetle's lamp in the doorway; two of the cave's hazards along the walls (step 679) | Gulp, Snap, three false lamps, Lunge |
| 2 Dark Water (50-0%) | it drinks the beetle's lamp; all four of the cave's hazards along the walls | two lunges, five false lamps |

**Break gauge:** full, it topples for 5 s and coughs the beetle's lamp up for good. **Breakable part:** its lure, in openings: one false lamp a fling after
that, and an extra drop. **Hard's extra attack:** rings (*Backwash*). No adds.
- **The cave** (step 679): while it chokes, hangs or lies toppled, the cave strikes where you stand beside it (geyser, crystal, rocks or basalt pipes, by cave): step round it.
- **Pays:** 30 more deepglass (`DEEP_DEPTH.colossus`), a second chest, and on Nightmare a **Fault Key** as strong as the depth's own Overload level (depth 20:
  tier 9, 30: 14, 40: 19), once Faults are open. A key only ever raises the one you have (`FaultRun.colossus_key`).
- **Rewards** (step 482): the unique **Swallowed Ember** (a charged blow bursts: 25% of the blow round the enemy, and it Burns; with the Burn about 44%, no more than
  Second Voice's 45%, but on every enemy within 4 m; first estimate), at a mini-boss's chance; the goal *What Ate the Lamps* (800 shards, hidden until met); a plinth
  trophy; a mini-boss job once you have beaten it.
- **Numbers** (`Tuning.WG_*`, first estimates; `boss_hits.gd -- boss=gulper`, `royal_run.gd -- boss=Wickgulper`): at depth 20 on Normal a big blow is a third
  of max HP on region 3's and 4's kits, at depth 40 about three quarters; the fight takes 1.7 minutes at 330 damage a second, and never under 35 s.
  On every kit and mode: [Balance pass](#balance-pass-step-484).
- Its look is step 464 (`wickgulper`, `monsters_deep.py`).

Check: `tools/deep_check.gd -- colossus 20` (or `30 nightmare`) plays a trip and the fight by script. See it: `tools/sh/render.sh screenshot_gulper <dir> [shot...]`.

## Deep gear (step 676, playtest 6 row G)
*Gear you find nowhere else, made for the dark.* Seven pieces (`DeepGear`), each an existing family with a fixed perk of its own **in place of** the
rolled one: that is the price, so a Deep piece is the better pick down here and an ordinary one elsewhere. **First estimates, not played yet.**

| Piece | Is a | Perk | In the Deep | Anywhere |
|---|---|---|---|---|
| Wickbearer Board | Scout Board | Afterglow | a kill: a 4 m circle of light round you for 5 s | a kill: +8% damage for 3 s |
| Duskward Board | Bulwark Board | Dark Embrace | +2.5% weapon and spell damage per Hush stack (25% at 10) | +5% while another harmful status is on you |
| Lampwright Plate | Bark Plate | Lamplighter | the Glimmerwick's light reaches 1.5 m further | enemies within 4 m hurt you 4% less |
| Hushglass Mail | Tide Mail | Dark Tithe | 60% of the HP the Hush takes comes back as a ward once you stand in light | 25% of other damage over time, once it stops; at most 10% of max HP, both |
| Lantern Longblade | Longblade | Lampwake | a finisher leaves a 2.5 m circle for 6 s | a finisher: +8% damage for 3 s |
| Lantern Warhammer | Warhammer | Brand of Light | a charged blow brands an enemy 6 s: it can't hide, +20% while it stands in the dark | +6% on it |
| Lantern Rifle | Rifle | Tracer | the enemy hit carries a 3 m circle for 4 s; +12% from beyond 8 m | +6% from beyond 8 m |

- **The relief cap** (`Tuning.DEEP_GEAR_LIGHT`): light this gear makes is lent. It holds the Hush off for 4 s in all (owner, step 681; 8 before), whichever pieces make it, then gutters
  out until 4 s in a real lamp's light have paid it back (`DeepLight.lend`). One circle a piece. No piece has Dark resistance, and a ward never stops the
  Hush's drain. By test, a minute in the dark with a kill every tick still costs at least three quarters of what it costs bare, at any rank of Marrow's ward.
- **Drops** (`Tuning.DEEP_GEAR_DROP`, `TestArena._deep_find`, the only place that makes one). At depth 1: the held lampstead's chest 15%, any other chest 6%,
  an Elite 2%, a Super Elite 5%. The Lode Warden and the Wickgulper 50%; one light bearer a Warden fight 10% (they keep coming, so not each). All grow by 5% of
  themselves a depth, to twice as much: from depth 21 the Warden's and colossus's odds are certain. Always Rare or better; one you own none of is three times as likely.
- **Kindness:** each held lampstead without a piece adds 10% to the next one's chest; the fifth is certain (saved as `deep.dry`).
- **Nowhere else:** the ids are in no perk pool, so shops, rerolls, caches, Faults and other chests can't roll them. The perk is fixed: the Forge rerolls
  affixes only, and the Blightwell changes an affix where it would have twisted the perk. The loot filter never dismantles a piece.
- **Look:** soot-dark steel with lamplight banked along it (`lantern` in `weapon_layers.gdshader`). See it: `LAYERS=deep tools/sh/render.sh weapon_sheet out.png Longblade Warhammer Rifle`.

## Balance pass (step 484)
Worked out by `tools/deep_table.gd` (`-- fights`, `-- economy`; a minute): the measured builds of `BuildStages` against the Deep's own fights, bosses and seams.
Seconds are nonstop hitting. **They are from before step 509:** the tool read builds about 1.9 times too weak, so real kill times are about half of those below (Nightmare, depth 12: 4.3 / 2.1 s
a regular, 72 / 36 s the Warden). Nothing was retuned. Run it again for today's numbers. **Nobody plays the Deep here**: no bot fights its stops, so this says how big things are, not how a trip feels.

**One change: the level floor above Normal.** The modes raise a dungeon's floor by its band's width; the Deep's band is 14-60 only so that Normal can follow you, so
Nightmare met level 155 at depth 1, **falling** to 115 by depth 21. It now counts a band of 15, as the regions' dungeons do (`Tuning.DEEP_BAND`, `DeepChart.band`).
Normal is unchanged and Hard's builds never touched its floor. Chests roll at the same level, so early Nightmare caves also pay a little less.

| Entering build, expected / strong | Enemy level | Regular dead, s | Lode Warden, s | Its biggest blow |
|---|---|---|---|---|
| Very Hard, depth 1 | 108 → 97 | 3.0 / 1.8 → 2.6 / 1.6 | | |
| Nightmare, depth 1 | 155 → 115 | 5.7 / 2.7 → 3.5 / 1.7 | | |
| Nightmare, depth 12 | 133 → 115 | 10.1 / 4.8 → 8.0 / 3.8 | 168 / 80 → 134 / 64 | 59 / 49% → 52 / 43% |

**In range, left alone**
- **Fights:** every wave is light or standard (1.8-6.3 threat points, GDD 08); a trip costs a skilled player about 80 / 95 / 110% of max HP at 2 / 3 / 4 stops.
- **Normal:** a regular takes 1.8 s at depth 1 with the kit you leave the Spire with, 4.6 s at the Gate at level 24. The Warden takes 94 s there, its biggest blow 46%.
- **The Wickgulper** at depth 20: 56 / 36 s on region 3's kit (Normal), 64 / 36 s on Hard's, 105 / 50 s on Nightmare's, 25 s on a finished Omega; biggest blow 35, 51, 64 / 53, 37%.
- **Deepglass:** a trip's every seam pays 49 at depth 1, 114 at 5, 170 at 11, 244 at 20, so a first rank (50) is still one good trip; all 25 ranks cost 2,750. The moss to go there
  costs 10-50 deepglass at Marrow's price, about a fifth of the trip or less.

**How deep a build goes** (the depth's Overload against step 431's limits, GDD 09): on Nightmare the entering build about depth 4, a strong one 10, a finished Omega 20-24, the best
about 30. So the first colossus's key (depth 20, tier 9) is a finished build's, near where its Faults stop too. **Still open:** a person playing it.

## The Lode Warden (look and fight approved by the owner, 22 Dec 2026; fight and hall built, step 435)
*A blind burrower, half mole and half pangolin, that ate the miners' great lamps. The lode on its back is a magnet, and the mine's iron
is stuck to it.* Depth 12, in the hall behind the Drowned Gate. The fight is about **light**, like the Deep itself.

**Look** (`lode_warden`, `monsters_deep.py`, drawn at ×2.4: about 5 m wide): low and very wide, bone-pale plates over sooty fur so it
reads in the dark, digging hands out to the sides, a star of feelers for a face. Meshes of their own on the
hips and head: the crag (`crown`), the five lamps in it (`sac1` to `sac5`; `lode_lamp.gdshader`), the iron (`array`), the star (`mane`).

**The trick: its own magnet.** Four iron lamp-posts light the hall. It can't see, so it finds you by scent: the star opens, a red lane locks
on you, and it rushes. If a post stands in that lane, the lode slams onto the iron: **Stuck fast!** (4 s, the main opening). But the blow puts
that lamp out, and a second one fells the post. **Every big opening costs you a light, and you choose which.** Miss the posts and it only skids (1 s).

**The breakable part: the five lamps on its back.** Each one you break in an opening rolls free and burns where it lies: a small safe
circle for the rest of the fight. Fewer lamps also mean a weaker Pull.

| Phase | The hall | New |
|---|---|---|
| 1 Lamplight (100-65%) | four posts lit, the beetle's lamp by the gate | Rush, a claw rake (cone), a two-handed slam that brings down rockfall |
| 2 The Pull (65-30%) | iron tears off the walls; both rails run | **It hunts the lamps** (Snuff, step 667). The Pull: loose rails fly to it down red lanes, and it drags you in unless you walk against it. It wears the iron (less damage taken) until it throws it off in a ring, open for 3 s after |
| 3 Lights out (30-0%) | it drinks every lamp left, the beetle's too | **Truly dark** (step 667: its own glow reaches 3 m, less than where you stand to hit it). Light is the lamps you broke free and what the bearers drop. The roof falls. It burrows: follow the glow under the floor |

Hard's extra attack: rings (*Aftershock*, jump each one): nothing else here asks for a jump. Win, and the lamps it held light the hall for
good: the Gate opens, and with it the endless Deep.

**The lamps and the room (step 667, playtest 6 row B4).** Owner: harder, he takes the lamps out and puts you in the Hush, you kill enemies for light, more hazards of the mine.
- **Snuff** (phase 2): 1.5 s of tell (the lamp gutters, a gold ring closes on its post, a red lane), then it runs to the lit post nearest you and eats the light. The post stands and still catches. It is open 1.6 s after.
- **Light bearers.** From phase 2 a post that dies brings two Gristlehops in, 6 m from you, each with a lamp on its back (a 1.5 m circle, so the dark never hides it); three at most. Two or three blows kill one, and its
  light burns where it fell for 16 s, 3.6 m wide: Hush stacks go in it. While no post burns, another comes whenever none is about and no light is left. They pay nothing. They carry the light, so they are no padding (GDD 18).
- **Bait.** A fresh dropped light draws the first lane of its next Rush. Drop one behind a post. What a rush runs over goes out.
- **The room's own hazards** (`LodeRoom`, `Tuning.LW_ROOM_*`, `LW_DRAG`, `LW_CART`), on their own clock from phase 1, also while it is open, half pace in a topple: ore carts on two rails (one in phase 1, both by turns in 2,
  both at once in 3), loose iron dragged to the lode through where you stand (two from phase 2, one of them at you), a roof fall where you stand (phase 3). They wait during the Pull, the slam's rockfall and Hard's extra attack.
- **A cart can be turned on it:** hung on a post across a live rail (z = -2.4 or 2.4), the lode calls one. Open, it loses 1.5% HP, over half its first break gauge, and a lamp cracks.
- **The Hush is at full strength in here:** step 650's half strength starts with the win, when the hall is lit and the dropped lights are gone.
- **Measured** (`tools/lode_fight.gd`, a stand-in that misses a quarter of the marks; 3 fights each, before and after). HP x1.6 became x1.3, blows unchanged:

| Kit, mode | Length | HP lost a minute | Falls a fight |
|---|---|---|---|
| Region 2's, Normal | 289 → 307 s | 228 → 259% | 7.0 → 8.7 |
| Region 3's, Normal | 216 → 213 s | 132 → 159% | 1.7 → 3.0 |
| Region 2's, Hard | 283 → 291 s | 326 → 410% | 11.3 → 15.3 |
| Region 3's, Hard | 262 → 259 s | 204 → 286% | 5.0 → 8.0 |

  The stand-in is a poor player: read the change, not the size. The Hush took at most 10% of max HP a minute from one that goes for the light, five stacks at the most. **Not judged yet:** how it feels to a person.

**As built.** `LodeWarden` is the boss, `LodeMoves` its Rush, Pull and Burrow, `LodeHall` what they fight over (posts, iron, roof, freed lamps, the
lights going out and coming back). A trip of kind `DeepChart.SHUT` is the hall today (`DeepMap.gate`: the doorway, a 35 x 30 m hall whose
gate bars rise behind you). The dungeon before it is the section above.
- **It never stands in a post** (`clear_of_posts`), it backs off 5 m from the one that caught it, and its rush runs over you and on, never into the wall with you.
- **Losing every post is survivable:** light bearers keep coming; a felled post is gone for good, but it can still be toppled, and the slam, the throw and a missed Burrow open it too.
- **Camera** 28 m off (`CAMERA_ROOM_FRAME_LODE`), closer than other boss rooms: the hall's edges are dark anyway.
- **Numbers** (`Tuning.LW_*`, first estimates; `boss_hits.gd -- boss=warden`, `royal_run.gd -- "boss=Lode Warden"`, both with depth 12's Overload 5): on
  Normal a big blow is about a third of max HP on the kit you leave region 1 with, a fifth on region 3's; on Hard three quarters and a third. The
  fight takes 5.5, 2.5 or 1.5 minutes at 120, 250 or 600 damage a second.
- **Rewards:** the uniques Keeper's Wick (a parry wards you) and Lodestone Tooth (charged blows Expose Elites and stronger); two goals.

Check: `tools/deep_check.gd -- gate` plays the dungeon and the fight end to end by script. See it: `tools/screenshot_lode.gd` (one picture a beat); the model alone:
`DEPTH=12 SEED=31 tools/sh/render.sh screenshot_deep out.png warden` (`warden_side`, `_back`, `_rear`, `_dark`, `_close`).

## Look
- A new **DEEP_LOOK** next to `OUTDOOR_LOOK` / `DUNGEON_LOOK`: near-black ambient, warm lamp light
  from the beetle, aether glow on deepglass seams only (`WorldLook.DEEP_LOOK`). **Approved in step 402**, as the
  lighting look is approved and locked (CLAUDE.md).
- Darkness is drawn as one screen-space light mask (`DeepLight`, `hush.gdshader`: the beetle, flares and waypoints as circles), not
  as dozens of real lights, for the performance budget (`docs/perf`).

## Build plan (for the steps in the roadmap)
1. **Step A: the beetle and the Hush.**
   - one hand-made segment;
   - the Glimmerwick (Blender model; it follows a path; a stop and go state machine);
   - the light mask and DEEP_LOOK (render it for the user's approval first);
   - Hush stacks as a status;
   - a stop ambush; glowmoss cost.
2. **Step B: the chart and segments.**
   - `DeepChart` (seeded node grid, saved) *(built, step 413; biomes, step 422)*;
   - segments stitched from `TileLayout` chunks per biome;
   - side passages, deepglass seams, cracked seams with caches; waypoints.
3. **Step C: Marrow and the economy.** The Deep Camp, upgrades, glowseeds and blast caps *(built, step 409)*,
   glowmoss drops in region 1, depth scaling and loot.
4. **Step D: the Drowned Gate and the Lode Warden.** The boss and its hall *(built, step 435)*; the short dungeon that
   leads to it, which unseals depth 12 on the chart *(built, step 441)*. Its win opens the endless Deep *(built, step 446)*.
5. **Checks.**
   - Unit tests for the Hush math, chart generation (seeded, every node reachable), costs and saves.
   - Teach the bot to follow the beetle, clear stops and finish a trip.
   - Balance by depth.

Skills: `dungeon` (segments, the Gate), `enemy-kind` (Hush-dwellers, the Warden), `creature-model`
(the Glimmerwick, the Warden), `sfx` (the Hush's heartbeat, lamp, blasts), `verify-and-ship`.

## Sources
- [Delve, PoE Wiki](https://pathofexile.fandom.com/wiki/Delve): the mine chart, Crawler, darkness
  and depth.
- [Official Delve page](https://pathofexile.com/delve).
- [Massively OP, interview on Delve](https://massivelyop.com/2018/08/09/path-of-exiles-delve-launches-august-31-with-an-infinite-dungeon-heres-our-chat-with-grinding-gears-chris-wilson/):
  flares and dynamite there to tempt players away from upgrades.
- [Maxroll, Delve farming guide](https://maxroll.gg/poe/currency/delve-farming-guide): sulphite,
  azurite upgrades, fractured walls.
