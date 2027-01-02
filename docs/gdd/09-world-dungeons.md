# 09 · World, dungeons & camera

## World structure
```
Hub Town (safe) ── Overworld region ── Dungeon entrances
     │                  │                  ├─ Dungeon 1 (open from the start)
     │                  │                  ├─ Dungeon 2 (unlocked by clearing Dungeon 1)
     │                  │                  └─ Hidden dungeon (unlocked on Hard via key item)
     └─ Shops, Shardkeeper, Forge, Evolution Shrine, Quest Board
```
- **Hub town**: shops, the Shardkeeper, the Forge, the Evolution Shrine, quest givers, mode select (once unlocked) and a training yard (no tech gain). In the slice it's the **Frontier Camp** (`FrontierCamp`), a **standalone area**: walled all round and never loaded together with a region (the scene holds either the camp or one region's field and dungeons). Its way out is the **Realm Portal**, which opens a menu of regions: pick one and you arrive at that region's field area, built fresh for the trip. **Dungeons are never on the portal**: you reach them on foot from their region's field. Going home (the field's portal, a gate waystone, a boss's return portal, a knock-out outside a run) frees the region. A later region opens on the portal only after the previous dungeon's clear (`RegionDef.unlock_after`; Gloamfen after the Drowned Spire): until then it shows as one disabled line tagged LOCKED with how to open it. A region still being built stays off the list (`RegionDef.listed`).
- **Overworld**: open regions with light enemy patrols, gathering spots, side-quest NPCs and dungeon entrances. Each region has a level band. In the homage, a region's open country is a **field area** (a canyon pass, a desert, a valley) that you walk through to reach its dungeons; ours work the same way (below).
- **Dungeons** are where the game lives (below).
- **Unlocks**: dungeons open through story clears, keys from bosses, side quests and mode progression. New regions open when a region's last dungeon is cleared.

## Field areas (step 15)
The homage splits each region into an outdoor **field area** and the dungeons it leads to: you leave town, cross open country with roaming enemies to the dungeon's mouth, and go in. Its fields are canyon passes and valleys walled by rock, opening into wider ground, with the same high camera as the dungeons. Ours copy that shape:

- **A valley between hills.** The walkable ground winds between rocky hills and opens into wide meadows. The hills are one **sculpted terrain** (a heightfield at 1 m, not blocks): the outline of the open ground is blurred so cliff lines run on the slant and corners curve, the foot of each face wanders with noise, faces are steep weathered rock with strata, and the tops are rounded and grassy (grass grows wherever the slope is gentle), climbing slowly to 5–11 m further back with trees on top. Rock facing the camera (open ground just north of it) is a **low lip** that slopes gently up and away from the edge, so it never hides you. Collision stays simple: an invisible wall on each rock cell at the edge. Lakes and the river get the same treatment: the shore is a blurred, wavy outline with a sandy bank, not the cells' squares.
- **A route, not an open plain** (step 17). The valley winds back and forth between rocky ridges, so you walk it more or less in order, as in the homage's canyon fields: each leg is a meadow with its own pack, bloom and side pocket, and ridges stop you cutting across. Expect to walk 110+ cells from the portal home to the gate.
- **A track to follow.** A worn dirt track runs from the portal home to the dungeon's gate. Branches off it lead to chests, gathering spots and packs.
- **Something to cross.** A river runs right across the field, and **chasms** split the valley: sheer drops about 12 m deep with dark rock walls, crossed only on old **trestle bridges** (planks on tall posts). Neither has another way over, so the route funnels through the bridges.
- **Field events** (step 17): a few spots along the route roll something different each trip (see below), so the walk isn't the same every time.
- **Packs, not patrols.** Enemies roam in packs of 2–3 that amble about until you come within 7.5 m or hit one. Then the whole pack (anything within 9 m) wakes and fights together. Packs, chests and gathering spots come back each time you set out from camp. Field enemies sit in a lower level band than the dungeon's.
- **A drop-in ambush** in a narrow pass: enemies leap off the cliffs around you (no gates).
- **Aether blooms** (gathering spots): blue crystal clusters you harvest once per trip for 15–20 shards.
- **A portal home.** The field's `C` cell holds its Realm Portal, at the map's south end (the south edge is closed rock). You arrive just north of it from camp, and use it (interact) to go back; stepping onto it does nothing, so arriving never bounces you home.
- **Someone to talk to.** A scout by the portal home gives directions and tips; side quests will hang off NPCs like this later. NPCs are modelled people: `ModelLibrary.NPC_IDS` (`scout`, `traveler`) share one human rig (hips 0.95 m), are built in Blender like creatures (`tools/blender/build_creatures.py`, `_human`), idle in place and turn to face whoever is near. A new NPC outfit is a new id in `NPC_IDS`, a `_r_<id>` recipe and a builder; pass its id as `model_id` to `FieldArea._npc`. The eight camp keepers (`keeper_*`, one per stall, `Vendor.KEEPERS`) are people too: clothes in `ModelLibrary.KEEPER_LOOKS`, builders in `build_creatures.py` (`KEEPERS`: body, head, legs, sleeves, held item).
- **The dungeon's gate** is a landmark at the far end: two hewn monolith piers with leaning spires and a crystal keystone around a pointed doorway filled with a dark, swirling void (blue rim: a way in), braziers, and a **waystone** (a leaning monolith on a cracked base that glows once attuned; GDD 21 steps 76-77). Touch it once to attune it (saved). After that the camp's Realm Portal offers the gate as a second place to arrive in that region (outside the dungeon: you still walk in through the gate), and the gate's stone carries you home. It's the homage's quick hop from town to a dungeon you've already reached, without skipping the field the first time.
- **The map** uncovers cell by cell, as in the dungeons. Arriving in a field from camp shows the field's name.
- **The dungeon is its own place, not the field's far end.** The gate is a door cut into the cliff between the towers; walking into it (or pressing F / A by it) pauses and asks "Enter the Drowned Spire?" (mode, level and best time underneath). Only "yes" takes you in, landing just inside its walled mouth; "no" leaves you at the gate, and it asks again only once you've stepped out and back in. Inside, a door in the walled mouth asks the same before taking you back out to the gate (the run and its clock carry on). In the world the dungeon sits far from its field (the Spire 300 m north of Saltmere Flats), so neither shows from the other and the full map frames only the place you're in. (`DungeonDoor`, `MenuScreen.ask`.)
- **The light changes.** Camp and fields are under open sky (bright, warm sun, pale haze, cloud shadows drifting over the ground). Going through a dungeon's door switches to its gloom at once, and back.

Fields are text maps built by `FieldArea` (`scripts/world/field_area.gd`), one subclass per field with its own `MAP`, theme colours and contents. The cells are TileLayout's 5 m grid:

| Char | Meaning |
|---|---|
| `#` | rock (cliffs) |
| `.` | meadow |
| `,` | dirt track (painted smoothly between track cells, not cell by cell) |
| `s` | shore (sand and reeds) |
| `~` | deep water (blocked) |
| `v` | chasm (blocked; a deep drop) |
| `=` | bridge (over water or a chasm; trestle posts over a chasm) |
| `T` | grove of trees (blocked) |
| `r` | ruined column |
| `p` | pack |
| `a` | path ambush |
| `e` | event spot |
| `$` | chest |
| `g` | aether bloom |
| `w` | waystone |
| `N` | NPC |
| `C` | the way to camp |
| `E` | the dungeon gate |

### Field events (step 17)
Each time you set out from camp, the field rolls its events: `EVENTS_PER_TRIP` (7 since step 84, was 5; about 78% of spots instead of 55%) different kinds onto 7 of its nine event spots (five on the track, four in off-track nooks), chosen at random. An event fires when you come within 14 m of its spot, and a message says what's happening.

| Event | What happens |
|---|---|
| Shard meteor | `StarShower`: six small stars land on closing red circles (a few shards each), then the heart of it: a wide circle, a crater, and a crust of star iron. Break the crust (4 hits) and harvest the 30–40 shard bloom inside |
| Lost traveller | Cornered by three of the valley's small fry. Drive them off and choose the thanks: 2 HP Disks + an MP Disk, a keepsake (one piece, Rare or better; it was 70 gold), or 3 minutes of -25% damage taken |
| Elite pack | A pack led by an **Elite** one level up (it wakes from 9 m) round its **war banner**: while it stands the pack within 9 m is Fortified and Rallied; 4 hits fell it. The pack down: 20 shards and a chest |
| Colour pack | A one-affinity pack guards an altar crystal: each one that falls feeds it its light, and full it bursts for 45 shards + 25 gold |
| Rockslide | Enemies drop in around you in two waves (no gates) while six rocks come down on red circles; the slide leaves a crystal seam to break (3 hits, 35 shards) |
| Burrow ambush | Step 36: the ground trembles; step onto the spot and diggers burrow up, the first under your feet (a ripple, then a red circle: move); the last one down brings the tunnel in: 25 shards + 30 gold |
| Bloom surge | Stand in the ring (6 m, it fills as you hold it) for 25 s of being inside while waves boil out. Each wave leaves a **root pod** on the rim (up to 3): a standing pod adds an enemy to the next wave, a smashed one (2 hits) calms the bloom by 3 s. Ends in a 70-shard bloom |
| Caged scout | A guard pack (`guard`) stands round a cage. Clear it, then 3 blows burst the bars: 2 HP Disks + 1 MP Disk, and the scout runs to a chest 10–18 m away (on the map, under a pillar of light) |
| Cairn lights | Three cairns round a sleeping stone; each one lit throws a beam to it and sounds the next note. All three within 30 s (the last ten tick) wake it: an `event_rich` chest |
| Wandering trader | A loaded cart with **three** different items (disks or chips) at half price (`TRADER_DISCOUNT`); you may take one |
| Runaway hoard | `HoardRunner` (in the fallen satchel's place): a chest lies half buried; come close and something drags it off under the ground. Hit it when it surfaces, three times: one mound, then two, then three (only the true one sheds gold as it runs; a wrong one lets 2 diggers out). Each hit spills 15 shards + 20 gold, the third gives up the chest; after 9 runs it gets away with it |
| Aether well | Drink once for a 3-minute (`WELL_SECONDS` 180) trip buff, picked from three: Swift Stream (+30% move), Warding Pool (-25% damage taken), Roaring Spring (+25% attack speed, +15% move). Or wish, for 60 gold: an `event_rich` chest (65%) or an Elite keeper that gives it up when beaten |
| Will-o'-wisp | `WispRun`: touch it and run its line of light rings along the field's paths; each gives back 2.1 s of a 5 s bank and pays 6 shards. All of them: an `event_rich` chest. The one event about moving, not fighting |

**What an event pays (step 720, owner: "rare items are a better reward than shards").** Every event you win throws up a chest with **one piece of gear, never Common and never a disk or chip** (`test_arena.chest_kind`). The event names its prize as it starts (`FieldEventKit.prize_line`). A chest in the air is not solid, and once down it turns solid only when nobody stands in it (`Chest.fly` / `land`): one that came down on you used to press you into the ground.

| Chest (`DROP_TABLE`) | Epic or better, Normal | From |
|---|---|---|
| `event` | about 1 in 6 | meteor, colour pack, burrow, rockslide (under the seam), caged scout, traveller's keepsake, supply pod, malfunction, prism cache, Bounty with 0-1 traits, Saltmere's jump course, the dungeons' events |
| `event_rich` | about 1 in 3 | Elite pack, Bloom surge, cairns, runaway hoard, wisp (all rings), loose specimen, the well's wish, the named Rare, Bounty with 2+ traits, the whole-map chest |
| `field_chest` | about 1 in 18, and it may be a disk | the chests that only stand there: one piece where it was 1.5 |

An average Saltmere trip on Normal: 12.3 pieces with 1.0 Epics before, 10.9 pieces with 1.8 after (all 7 events won). **Shards are the side payment**, and grow with the enemies' level as a kill's do (`EventPay.shards`: the number × level / 6, never less): event, wayside, bloom and milestone shards. So a Bloom surge is worth about 3 plain kills in every region and mode; it was 0.8 in Gloamfen and 0.3 in the Skyreach. Shard numbers in the tables here are the first field's. Gold does not scale. Packs still pay what they did. An event that gets away pays nothing and no longer says "Event complete" (step 719).

**A prize looks its size (step 721).** A crystal's size follows what is in it (`AetherBloom.size_for`): a won surge grows, where it used to shrink. An event's chest carries one gold diamond over its lid, a harder one's three, and stands larger (`Chest.RANKS`). An event's shards and gold spill as a heap, more pieces the more plain kills they are worth.

**The gate chest (step 722, Saltmere only, on trial; `GateChest`).** The stake of the crossing. A chest by the Spire's gate with five lamps: each field event you **win** lights one (not the trader, not the well, not one that got away). It opens once a trip, after the siege has been won once.

| Lamps | In it (always one piece) |
|---|---|
| 1-2 | Rare or better (`gate_1`) |
| 3-4 | Epic or better more often than not (`gate_3`) |
| 5 | Epic or better, and you pick: the family in your hand, any weapon, or armor (`gate_5`) |

The lamps are lost by a knock-out in the field, by going home (the portal asks first; the waystone's page says so), and a trip that starts at the gate's waystone never has any. The Gate Disk keeps them. The other regions get one only if the owner finds they walk by choice here. Tests `test_step719.gd` to `test_step722.gd`; look: `LAMPS=4 tools/sh/render.sh screenshot_field gate_chest out.png`.

**What every event owes you (step 513).** One thing to do that is its own, shown in the world and not only in the message; red closing circles under whatever will hurt; everything you must break answers melee, shots and spells alike (`StrikeProp`); and an end you can see from across the meadow (`EventStage.payoff`, chests that are thrown up out of the ground with `EventStage.toss`). What an event lets loose is that region's own small fry (`FieldEventKit.SMALL_FRY`). No field event is locked to a difficulty. Staging lives in `EventStage`; the fights' in `FieldFights`. Look at one: `EVENT=<kind> STATE=start|live|done DIST=15 tools/sh/render.sh screenshot_field event out.png`.

**Feedback (step 68).** A seen event spot shows an amber "!" on the minimap (a check mark once done; the shapes differ, so colour is never the only signal), and finishing one toasts "Event complete: <name>" with a chime. **Exploration milestones** (`ExploreMilestones`): the share of the field's walkable map cells revealed this trip (`Minimap.trip_share`, from `reveal_around`, nothing is ever revealed early) pays 10/15/20/30 shards and 12/20/30/50 gold at 25/50/75/100%, each with a toast; 100% also puts a chest by the portal home. Knobs: `FieldEventKit` and `FieldFights` consts, `BloomSurge`, `CairnLights`, `ScoutCage`, `HoardRunner`, `StarShower`, `WispRun`, `ExploreMilestones`. Tests: `tests/unit/test_field_events.gd`.

**Waysides (steps 564 and 568, revision 1 F1 and F3).** Small moments of 10 to 25 s in the open ground between a field's packs and events: no enemies, no "!" on the map, no message, no event spot taken, and nothing lost by walking past. Each trip places 3 to 5 (`Wayside.place`, seeded from the trip, before the groves and grass): the longest quiet stretches of the main route first, at least 3.8 m off the walked line, never the same kind twice in a row, and the next trip opens with the other kind where it can. They keep 12 m from packs, ambushes, trip zones and event spots, 10 m from siege ground, and clear of hazards, jump courses, people, chests, gates and the portal home; a course or set piece keeps more ground with `FieldArea.keep_waysides_out`.

| Kind | What you do | Pays |
|---|---|---|
| Launch line | Two to four pads throw you across the meadow, each onto the next, through three shards a throw. Each throw is aimed at the middle of the next pad from where you stand | 3 shards each, 8 more for all of them (26 to 44) |
| Gust lane | A wind you can see bends along a line of lights and carries you 1.6 times as fast while you go with it | 4 shards a light, 8 more for all of them (20 to 36) |
| Hop trail (step 568) | Five to seven pads climb to a ledge with a small chest under a gold beam. Two pads ahead are up; the one behind sinks as you land on the next, and none holds you more than 2.4 s. A fall puts you on the grass and the trail starts over. On the ledge the pads rise back one by one as the way down | 2 a pad, 8 at the top (18 to 22), and the chest (`DROP_TABLE.wayside`: one roll, 60%) |
| Stampede (step 568) | Eighteen long-eared critters graze until you come within 7 m, then bolt some 30 to 40 m across the field (over the track too; they touch nobody) and dive into burrows. The golden one, under a small gold beam, dashes faster than you run and then stumbles: touch it before it is gone. One try | 22 for the golden one, 1 for each other you brush |
| Leaning ruin (step 568) | Four broken pillars climb round a leaning tower with a gold crystal on its crown, 4.5 m up. Each cracks as you land and falls 1.1 s later; the tower shudders and sheds more stone the higher you are. A fall costs the climb (the pillars are back in 3 s). Take the crystal and the tower collapses with you riding the crown down. Two bigger sizes: "Climbing towers" below | 36, 52 or 66 |

**Climbing towers (step 671, playtest 6 row J).** The leaning ruin comes in three sizes (`Tuning.WAYSIDE_RUIN_SIZES`; `WaysideRuin`). The small one is unchanged.

| Size | The climb | Pays |
|---|---|---|
| Small | 4 pillars, crown at 4.5 m | 36 |
| Middle | Once round the tower: 7 steps, crown at 7.2 m. Two are stubs (worn eight-sided slabs, darker, no shaft) that hold you 0.8 s instead of 1.1; one slides 1.7 m along the ring on a blue light, and can be jumped to and from at either end of its slide | 52 |
| Tall (rare) | Nearly twice round: 11 steps, crown at 10.8 m. Three stubs, two sliding steps, gaps up to 2.2 m, and halfway a wide resting ledge ringed in blue that never breaks | 66 and a full chest on the crown (`DROP_TABLE.wayside_tall`), which rides down with you and opens on the grass |

- **Falls.** Small and middle: back to the grass, the climb is the price. Tall: once you have stood on the ledge, a missed jump puts you back on it, at no HP. Walking off the ledge without a jump (from 2 s after a return), or leaping well clear of the tower, is the way down.
- **How often.** One roll a trip decides what size its ruins go for: middle 24/30/35/40% and tall 5/9/13/17% by mode, and 5% and 3% more for each region past the first. A big one looks up to 9 m round its spot for room; where none fits, the next size down stands. Gloamfen has no dry ground free for a big one, so it only shows the small one (`tools/ruin_room.gd` measures the room).
- **The view.** On the two bigger ones it pulls back to 18 m while you climb: 48 degrees down on the near side, up to 82 on the far side, as steep as it takes to look over the shaft still above you. Steps more than 4 ahead stay folded in the tower and come out as you near them, so the next turn up never hides you. A test holds this for every step from eight camera headings.
- Tests: `tests/unit/test_climbing_towers.gd`. Climb one: `SIZE=1|2 [FALL=<step>]` with `tools/wayside_shot.gd`.

**Chains (step 568).** Finishing any field event has a 34% chance to wake one more wayside: a blue light leaves the event, runs the way you would walk, waits when it is 9 m ahead of you (20 s, then it goes on alone) and dives in at the wayside's start. The place is one of up to 7 the trip keeps ready (`Wayside.spares`), 22 to 80 m off, where the map has uncovered nothing; if there is none, no light. Nothing is marked or revealed on the map. A chained wayside pays 10 more when finished. `FieldArea.forced_chain` (0 never, 1 always), `WaysideChain`.

No kind appears twice in a row, and a kind already placed this trip is wanted less, so most trips show three or more of the five (`Tuning.WAYSIDE_PULL`; gust lanes are rare in Skyreach, whose isles have few long clear strips).

A thin blue beam marks each start, and each is dressed in its region's materials. For scale, a Bloom surge pays 70. Knobs: `Tuning` "Waysides"; tests `tests/unit/test_wayside.gd` and `test_wayside_kinds.gd`; ride or look at one with `tools/wayside_shot.gd`.

**Quiet ground, measured** (`tools/quiet_audit.gd`, 10 trips a field). *Quiet* is a stretch of the main route with nothing to do within 14 m, siege ground left out; the goal is none over 40 m.

| Field | Longest quiet stretch, worst trip: before / after | Over 40 m a trip: before / after | Open ground 25 m or more from anything: before / after |
|---|---|---|---|
| Saltmere | 78 / 40 m | 2.6 / 0 | 13% / 4% |
| Gloamfen | 114 / 99 m | 5.8 / 3.9 | 11% / 7% |
| Aetherworks | 86 / 42 m | 5.0 / 0.2 | 10% / 7% |
| Skyreach | 74 / 41 m | 2.2 / 0.2 | 2% / 1% |

Measured again with all five kinds (step 568): Saltmere 40 m, Aetherworks 38, Skyreach 40, none over 40 m; Gloamfen unchanged at 99 m, 4.0 runs a trip. A stampede at full run costs 6 draw calls and 64k triangles with shadows (`benchmark.gd` `herd` against `herd_bare`).

Gloamfen missed the goal: from cell (16, 2) to (20, 13) the route was 99 m with no open ground beside it that a wayside fits on. The leaf skimmer (below) now fills that stretch: over 4 trips the longest quiet run is 42 m and one a trip is over 40 m (99 m and 3 before it, same trips). What is left is the loop's west side, cells (11, 15) to (11, 23).

**The leaf skimmer (step 623).** Gloamfen's **signature ride** (`MereRide`, look in `RideLook`), the first of one a region. A giant lily leaf waits at each end of a 64 m lane through the mere, beside the walk down the west shore: the north landing by the Lily Idol's way home, the south one at the boardwalk, about cell (20, 12). Stand on a leaf for 0.7 s and it casts off; step back before that and it stays. A ride takes about 7.5 s, against some 14 s on foot. It is always there, always optional, and the shore is walked as before, both ways.

| | |
|---|---|
| Steering | You steer across a lane 6.8 m wide; pushing on or holding back changes the pace (12 or 6.5 m/s, 10 left alone). Jump, guard, blows and spells stay yours |
| Low roots (2) | Lie across the whole lane: hop them. A high light hangs over each |
| Root knots (3) | Stand in the lane, thorned: go round. A light hangs on the clear side |
| Hitting a root | Slows you for 0.9 s, no damage. A **second** one inside that time tips you in: a jump course fall's cost (6% HP and a Poison stack, never fatal), and you are set on the nearest bank |
| Getting off | Ride to the end, or steer to the lane's edge on the bank side, keep pushing and jump: you are thrown ashore. No landing is past the Lily Idol's root wall or on the Lilyreach, so it is no way round a course (tested along the whole lane) |
| Pays | 3 shards a light (10 lights, once each a trip) and 8 more for all ten in one ride: 38 a trip at most, inside the waysides' 18 to 44. Riding again is free and pays only what you missed |

A fight cannot stop it: hits land, shoves do not move you, the leaf never stops short, and a knock-out, a teleport or the field being put away lets go and leaves nothing behind. Everybody else is still walled off the mere; only the rider passes, until back on land. From the bank by a leaf the view leans down the lane to show where it goes; aboard it leans 6 m ahead and draws back 8 m, since the way home runs toward the camera. It never turns by itself. Shapes carry the meaning as well as colour: a ring on the water under each light (a second, small one round a high light), red thorns on what slows you, chevrons out from each landing, a sign naming the far end. The other regions' rides wait for the owner's verdict on this one. It keeps the waysides' contract but stands in `FieldArea.rides`, so waysides that link into one run can take it in. Knobs: `Tuning` `RIDE_*`; tests `tests/unit/test_mere_ride.gd`; play it with real keys, or take a picture, with `tools/ride_play.gd`.

**The hunt (step 43).** Separately from the events, a quarter of trips (`FieldArea.HUNT_CHANCE`)
send a **named Rare** roaming the field: a Gristlehop, Rustcarapace or Brinecrab Sentinel two levels
up, with a name over its head ("Scarback, Rare Rustcarapace"). A message on arrival says a hunt is on.
It starts at least 50 m from the portal home and walks leg after leg between the event spots, pack
meadows, blooms and chests along the field's paths (`nav_path`), pausing a few seconds at each, so
it is never where you left it. It leaves a **trail on the map** (orange prints, older ones fainter,
`Enemy.trail`), shown only on cells you've already explored, and shows as a larger dot when it's on
them. It notices you like any sentry and fights where it's caught (its leash home moves with it).
Run it down for double rewards and a **heart-shard**: a rich aether bloom (50–70 shards) where it
falls. Leave the field and it's gone. Tests: `tests/unit/test_step43.gd`; the bot run keeps it off
(`forced_hunt`), and `SMOKE_HUNT=1 tools/sh/check.sh --smoke` sends one roaming for a check. Two such runs: a Rare
Rustcarapace roamed 43 m before the bot caught it; a Rare Gristlehop was met and run down near
where it started; quick run 16 PASS.

**The Bounty Elite (step 72, `Bounty`).** An opt-in contract. On trips without a hunt (never both; the
tests and tools force it with `FieldArea.forced_bounty`) a **bounty post** stands `Bounty.POST_FROM` (4.5 m)
east of the arrival point. Reading it asks for a tier (once a trip, shown with its odds before you commit):

| Tier | Starts with | Growth | Pay |
|---|---|---|---|
| Patient | 1 trait | +1 every 60 s, to 3 | by traits carried |
| Hardened | 2 traits | third after 60 s | by traits carried |
| Mythic | 3 traits | none | by traits carried, +25% for committing |

The quarry is a named **Elite** (the hunt's roaming, map trail and kinds), levels above the zone. Pay is the Elite's
own rewards times `Bounty.PAY` (1 / 1.5 / 2 / 3 for 0-3 traits), re-set every time it gains a trait; its
heart-shard bloom holds 40 + 25 per trait shards. **Waiting is a choice, not a tax**: the plate always names the
next trait and its countdown ("Bounty · next: Vampiric in 0:45"), a message warns 10 s before it lands, and the
trait order is fixed when you take the contract, so you can read what you will face and strike before the trait
you're weak to, or let it grow for the larger pay. It stops at 3. Traits gained mid-life apply at once
(`Enemy.add_trait`: Warded, Hasted and Shielded change numbers, the rest are read where they act). Leave the field
and it's gone; nothing persists between trips (a persistent nemesis would be a save change, kept for later).
Design sources: Hades' Pact of Punishment (the player picks the risk, shown before they commit, pay at every
tier; RPG Site) and Monster Hunter World's tempered monsters (reward tier follows threat tier; RPG Site).
Tests: `tests/unit/test_step72.gd`.

Trip zones (`z` on the field's map, step 36) are always there: step on one and its `trip_waves` come
out of the ground (spawn styles, GDD 17 D). Saltmere's is on the lake path.

**Open ground (step 443):** whatever comes out does so on floor, clear of walls, pillars and props, on the players' side of any wall
(`SpawnStyle._free_spot`, up to 3 m from where it was meant to). Before, a spot beside a corridor wall could lie inside it, and the enemy
fell out of the world and kept a sealed room shut. `tools/spawn_spots.gd` checks every dungeon room (610 bad spots of 21552 before, 0 after;
run it after changing a map or a spawn style). The net under it: an enemy 12 m below the last ground it stood on is put back there (`Enemy.FELL_FOR`).

The tests and screenshot tools can force the roll (`FieldArea.forced_events`).

### Slice field: Saltmere Flats (level band 3–8; 1–6 before step 209)
A windswept coastal moor, 225 × 200 m (about the Spire's size), from its portal home (south) to the Drowned Spire (north). The valley winds west, north, east and back west again, so the walk is long: 6–9 minutes if you fight and gather everything.

![Saltmere Flats from above](../screenshots/s15-aerial.png)

```
[Portal home: signpost, Scout Tamsin] ─ a canyon north
  ─ west along the first meadow: pack (2) ═ CHASM BRIDGE ═ bloom, chest in a nook, event spot
  ─ north through the reed marsh: pack (3), bloom, chest
  ─ east along the river's south bank: pack (2), bloom, ruins, event spot; a pocket: pack (2) + chest
  ─ optional, north of the track there: the Tide Bell, the region's Ordeal (step 571)
  ─ optional, beside the bridge: the Broken Aqueduct, a jump course over the river (chest)
  ═ RIVER BRIDGE at the far east ═
  ─ back west along the north bank: a pocket with pack (3), chest, bloom; event spot
  ═ CHASM BRIDGE ═ pack (3) ─ the lake: bloom; event spot
  ─ north and east through the pass: Stormwings drop off the cliffs
  ─ [Spire Gate: two towers, braziers, ruins, the waystone] ─ into the Drowned Spire
```

| Content | Detail |
|---|---|
| Packs | 6 (15 enemies): Mirebulb + Gristlehop (first meadow), 2 Mirebulbs + Gristlehop (marsh), Mirebulb + Stormwing (south bank), 2 Gristlehops (south pocket), Stormwing + Rustcarapace + Gristlehop (north pocket), 2 Gristlehops + Stormwing (past the second chasm). Each can roll Rare / Elite / Super Elite like any spawn |
| Bridges | the river bridge (2 cells), 2 chasm bridges (2 cells each) |
| Pass ambush | 2 Stormwings + 1 Gristlehop |
| Event spots | 4; 3 events a trip. Elite pack: Rustcarapace (Elite) + 2 Gristlehops. Rockslide: Gristlehop + Stormwing, then 2 Gristlehops |
| Chests | 5, the dungeon's chest table at the field's level (one at the end of the Broken Aqueduct) |
| Aether blooms | 5: 16, 18, 20, 16 and 18 shards |
| Scout Tamsin | 6 lines: the way, the chasms, events, packs, the waystone, blooms |
| Waystone | Spire Gate; attunement saved |

**The Broken Aqueduct (step 567, revision 1 F2).** The first jump course a player meets, before Gloamfen asks for jumping: optional, over the river just
west of its bridge (`SaltmereCourses`, `k` cells: river with no wall over it). One idea, broken piers that climb, about 20 s for the bot:

| Beat | What you do |
|---|---|
| Introduce | up a ramp off the track, a hop along the bank over grass (a fall costs nothing), a step out onto the first pier |
| Develop | two fallen column drums that sink under you, north then west, and back to a pier |
| Twist | down onto a raft that carries you through the last standing arch |
| Conclude | three rising steps to the span that still stands, its chest, and a drop off its end to the north bank, further along the way to the Spire |

- **The water wakes.** Each pier you reach lights its runnel and spills into the river; the last lets the spring go down the span's face (`Waterway`).
- **Two looks.** Coming along the track, the camera draws back for 3 s, once a trip and never with an enemy within 14 m, so the chest is seen before you start. On the span it draws back again over what you crossed.
- **Easy.** Gaps 1.5 to 2.8 m, rises up to about 1 m, never more than two unsteady landings in a row. A fall costs the usual 6% HP and no Poison (clean water).
- **It stays optional.** Off the track, 10 m or more from packs, events and siege ground, on the waysides' keep-out list. The river is still walled everywhere else, and the span is too high to climb from the north bank, so the chest can't be had from behind.
- Bot: `jump_gallery.gd -- - cross saltmere`; the smoke run crosses it and comes back by the bridge. Views `aqueduct`, `aqueduct_start`, `aqueduct_raft`, `aqueduct_top`.

![The aqueduct from the track](../screenshots/s567-aqueduct.png)

![From the span, the water awake](../screenshots/s567-aqueduct-top.png)

![The Spire's gate](../screenshots/s15-gate.png)

![The river, the south bank and the hills](../screenshots/s15-vista.png)

![The bridge over the Saltmere river](../screenshots/s15-bridge.png)

![A trestle bridge over a chasm](../screenshots/s17-chasm.png)

![A shard meteor comes down](../screenshots/s17-meteor.png)

![An Elite-led pack](../screenshots/s17-elite.png)

![The lost traveller](../screenshots/s17-traveler.png)

### Ordeals (step 571, revision 1 O1)
A region's one optional challenge (what it opens and pays: GDD 22 "Ordeals"). The kit is `scripts/world/ordeal.gd`: a **landmark** in open field that the track passes, with a door that asks
first and says what is tested and paid; a **sealed ring of its own** far south of the field (`FieldArea.place_ordeal`), built the first time you go in, where nothing of the field comes; a goal on
the HUD (`OrdealPanel`); at most `limit` seconds. HP stops at 1 and the try ends, so it never knocks you out. A lost try asks "Go again?" at once, without a loading picture. Gear, disks and
the Gate Disk are shut inside; the pause menu and the lit stone behind you lead out. It is shut while the gate siege runs. It keeps waysides out and stands clear of the route, packs, lanes, events and courses.

**The Tide Bell** (Saltmere, `OrdealTideBell`; tests parrying). A broken arch on the river's south bank with a bell in it and another sunk beside it, which you hear from the track. Inside: a round
drowned court, six bells on broken arches, a great one behind.
- **Rule:** parry a chain and the next bell rings; six bells win. A blow that reaches you ends the chain, **and so does one your guard only holds**, so holding or mashing block never wins. A chain
  ebbs 6 s after its last parry. Kills count for nothing: a fallen echo is back in 1.6 s and gives no XP or loot.
- **Echoes:** Gristlehops made of the tide with one bite each. They never choose when to strike: the Ordeal calls them one at a time (`Enemy.conducted`, `beat_at`), so step 562's gaps always hold, and
  they take no waiting jobs (step 580) and no pack plays. The one about to strike burns pale. A blow is a share of **your** max HP (5.5%; Hard 8%), so it asks the same at any level.
- **Rhythm:** each bell has a phrase, played from its start whenever a chain begins, so it can be learnt.

| Bell | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| Chain, Normal | 3 | 4 | 5 | 5 | 6 | 7 |
| Seconds between blows | 1.9 | 1.7 1.2 | 1.6 1.0 1.3 | 1.5 1.0 1.0 | 1.3 1.0 1.5 .95 | 1.5 .95 .95 1.3 .95 |
| Chain, Hard and up | 3 | 5 | 6 | 6 | 7 | 8 |
| Seconds between blows | 1.4 | 1.3 .95 .95 | 1.3 .92 | 1.1 .9 .9 | 1.3 .9 .9 1.1 .9 | 1.2 .9 .9 |

- **Teaching:** on Normal's first bell a pale ring closes on your feet and meets them as the blow lands. Hard has none, and every third blow is a pounce (a red circle; a parry answers it too); on Normal every fourth is, on the last bell only.
- **Breath:** every third parry is your own Counterburst (step 563) and the crowd reels; each bell gives 1.6 s of quiet and 10% HP.
- Played by `tools/ordeal_play.gd`: the guard held, or block mashed, always loses. Step 583 (owner: "at least mildly difficult at first") made Normal harder with
  longer chains, a beat that changes from the second bell and the teaching ring on the first alone. Its stand-in for someone who has just learned to parry (`err=0.09 miss=0.08 pull=0.2`) went from winning 7 tries of 16 to 7 of 30,
  so about four tries to a win, in 1:40 to 2:40; a practised one (`err=0.05 miss=0.02 pull=0.1`) still always wins, in about 1:10. The limit is 3:30. A bot doesn't learn, tire or panic: play decides.

**The other three (step 572, revision 1 O2).** Blows and touches are a share of your max HP and nothing in them asks for damage, so every form, weapon and level is asked the same. `tools/ordeal_bot.gd` plays them
(`region=`, `react`, `slip`, `err`, `miss`; its defaults stand in for someone who has just learned the skill).

**The Lantern Rite** (Gloamfen, `OrdealLanternRite`; tests status combos). A gate of two roots on the meadow west of the track, before the boardwalk. Inside: a root-woven islet in black water, four lanterns (Burn, Chill, Shock,
Poison, each named) and a dead tree behind that lights one bough a crack.
- **Rule:** no blow marks a husk (`OrdealGuardian`: a Gloomtoad in a shell). It wears the names of two statuses. Struck beside a lantern (3 m) it takes that light for 9 s (Hard 7.5 s) and the lantern goes dark for 7-8 s; the second
  light in time is the combo and cracks a layer. The wrong light is wasted and puts out the first. **You** take the light if you are struck beside a lantern. A status your own build puts on counts as one half.
- **Waves:** one husk (Shatter); two (Blight, Conduct); two (Overload, Shatter); the Elder with three layers, where each crack moves every light one lantern on. Hard: two husks from the start, two layers on most, four on the Elder, the lights
  always move (13 cracks against 8). Limit 3:00; a husk's blow is 9.5% (Hard 10%), a leap 1.3 times that, and a fallen husk gives back 12%.

**The Cold Core** (Aetherworks, `OrdealColdCore`; tests movement). A half-sunk reactor ring in the Cargo Dock, west of the arrival pad. Inside: a pit, a ring of 12 plates (radius 11 m) round a dead core, all of it in one view.
- **Rule:** run the ring in order and come back to the breaker you began at; four breakers wake the core before the clock (0:59; Hard 1:01, whose laps take 5 s longer; the pit wall's lamps go out with it). Each breaker sinks the ring and raises the next.
- **Laps:** 1, two low fences turn against you (jump them; raised plates stand clear); 2, the other way round, a tall fence follows you over grates that give way; 3, both, with a launch pad over the north; then two hops in to the core over a close, fast
  fence. The chasing fence gathers behind you again after a touch. Hard: a third low fence, all of them faster, grates 0.6 s in place of 0.8.
- **It shows its way** (step 647): every plate carries an arrow to the next, the next one is framed with corner studs, a bead of
  light runs round the ring as a lap starts, the HUD line says RIGHT or LEFT, and landing ahead of your turn says "Other way" with a
  soft tick. What counts (in order, one skip allowed), the fences and the clock are as before.
- **Price of a slip:** a fence costs 5 s and 25% HP (Hard 28%); a fall 6% HP and the way back from the last solid plate.

**The Star Stair** (Skyreach, `OrdealStarStair`; tests all three). A white arch round a stopped star clock on the landing isle, west of the track. Inside: three isles climbing north to a dead orrery, one planet lit an isle; the camera is framed afresh at each.
- **Rule:** a **sealed** guardian takes no light. Parry 3, 4, 4 of its blows (some held 0.42 s longer) to open it; a blow that lands puts one back. Open for 14 s (Hard 11.5), its combo at the isle's lanterns cracks a layer, or the seal closes. Then the way north
  rises: crumbling, sinking and sliding plates.
- **Isles:** the Dawn Lion (Shatter), the Starstag (Conduct, with a lantern it doesn't want), the Zenith Marshal (Overload, then Shatter, sealed again between). Hard: 4, 4, 5 parries, six layers against four, plates at 0.55 s. Limit 3:00, a blow 13% (15%),
  an isle gives back 20%.

| Bot wins (tries) | Learner, Normal | Learner, Hard | Practised, Normal | Practised, Hard |
|---|---|---|---|---|
| Lantern Rite | 8 of 30 | 0 of 16 (at a harder blow, 12%) | 9 of 16 | 3 of 16 |
| Cold Core | 8 of 30 | 7 of 24 (at 1:01) | 14 of 16 (at 0:58) | 21 of 24 at 1:01 (0 of 24 at 0:58) |
| Star Stair | 10 of 30 | 0 of 16 | 16 of 16 | 14 of 16 |

- **Cold Core on Hard is a cliff** (step 570): a clean run takes 55-56 s and a slip costs 5, so the clock decides how many slips you may make. 1:01 forgives one; Normal forgives nearly two.
- **The Star Stair can be won with every weapon family** (step 570; practised, Normal, 5 tries each): 5 of 5 with 21 of the 23, 4 of 5 with the Greatblade and the Breakers.

A win takes 58-98 s, about 50 s and 75-115 s. The practised bot on the Core makes the same one slip nearly every try, and on Hard the clock forgives none, so a person's odds there may be better. A bot doesn't learn, tire or panic: play decides.

### One more enemy (step 570, revision 1 Z)
Since attacks are spaced (step 562) a crowd lands about half as many blows, so every place that throws a group at you throws one more. One table,
`Tuning.EXTRA_BODIES`, has a number per place; turn that number down (0 = as before) if the place feels too crowded:

| Place | Key | Covers |
|---|---|---|
| Field packs | `field_pack` | every roaming pack of two or more |
| Field ambushes and events | `field_event` | ambushes and field events with a wave |
| Dungeon waves | `dungeon` | ambush rooms, second floors, hidden Elite rooms, room events, treasure traps, the Lantern Deep |
| Gate sieges | `siege` | each wave, on its largest regular walking group |
| Aether Faults | `fault` | each wave of a room |
| The Long Wager | `wager` | each wave |

- **It is one a wave**, on top of the wave's budget: a two-wave ambush gets two. It is marked on its own entry (`"extra"`), so a wave can't get a second one.
- **Who it is:** another of the room's own regular kind (`Encounter.add_extra`): never a commander, Elite, mimic or underling, never a new Rootstalker, Cablestalker or Voidstalker.
- **Who gets none:** bosses and mini-bosses, a siege's heart, Ordeals (their crowds are set by hand), lone patrols, single-Elite events, and the Proving Range (graded on fixed times).
- **Timed rooms** get 6 s for each extra (`EXTRA_BODY_SECS`): the Trial of the Tide 62 → 74 s. The Fault's clock goes 11 → 12 minutes (`Tuning.fault_time()`): two seeds of a tier 7 Fault took 28 s longer on average (-35 and +90), so the minute covers it.

**Pressure** (`tools/parry_audit.gd secs=40 seeds=2`, standing still, average of the four fields; raw damage a second as % of max HP, regular damage still ×0.72):

| Mode | Before attacks were spaced (step 562's BEFORE) | Spaced | Spaced, one more enemy | Longest wait, without → with |
|---|---|---|---|---|
| Normal | 5.9 | 4.3 | 4.6 | 8.0 → 12.0 s |
| Hard | 13.3 | 7.2 | 7.5 | 10.0 → 10.8 s |
| Very Hard | 20.3 | 10.4 | 10.7 | 16.8 → 20.3 s |
| Nightmare | 27.4 | 13.9 | 14.2 | 14.0 → 16.7 s |

Parrying stays fair: at most 0.2% of blows fall in the gap a parry can't answer, and never more than two are over you. The long waits (the 17.7 s seen on Nightmare after step 580)
are the last enemies of a big pack sharing about one blow a second; they have jobs meanwhile (GDD 17), so they were left alone.

**The tuning diff** (all of it):

| Number | Before | After | Why |
|---|---|---|---|
| `REGULAR_DMG` | 0.72 | **0.82** | a skilled player took clearly less than before step 562. +14% brings Normal to about nine tenths of what it was; on Hard and up about 60%, since the rest was stacked blows nobody could parry |
| Cold Core on Hard | 0:58 | **1:01** | see Ordeals |

No tell and no gap between attacks was touched. `REGULAR_DMG` is the number to raise if crowds still feel soft.

**What it pays** (for step 573's prices; no price or drop rate changed):

| Run | Runs each | Kills | Shards | Gold | XP |
|---|---|---|---|---|---|
| Spire, Normal | 3 | 90 → 108 (+20%) | 9,220 → 10,020 (+9%) | 5,821 → 6,679 (+15%) | 24,055 → 26,162 (+9%) |
| Gloamfen field, Normal | 2 | 84 → 94 | 13,350 → 11,160 | 8,750 → 7,310 | 34,200 → 28,350 |
| Gloamfen field, Hard | 2 | 109 → 129 | 38,600 → 50,600 | 26,100 → 34,600 | 98,700 → 129,400 |
| Gloamfen field, Very Hard | 2 | 121 → 128 | 67,600 → 70,200 | 47,100 → 48,100 | 176,900 → 178,700 |
| Gloamfen field, Nightmare | 1 / 2 | 153 → 141 | 117,200 → 123,400 | 87,400 → 92,400 | - (Lv 99) |

About **a tenth more shards, gold and XP a run** is the figure to plan with. The extra is a plain regular (an Elite pays 8 of them), so a fifth more kills is a tenth more pay; in the field runs, which
Elites and bounties roll moves the total more than the extra enemy does.

**Sieges on Hard and up, hearts included:** GDD 19 "Siege measurements". **Speed:** `docs/perf/README.md` "Step 570".

**Rough:** the bot's own skilled share in fields swings two to one between runs, so the damage change rests on the audit, not on those runs. One Nightmare field run without the extra died 57 times and timed out.

## Dungeon design (the homage core)
A dungeon is a **chain of paths and rooms**:
1. **Paths**: narrower corridors with patrols, chests and branches. Some paths hide **ambush triggers**: enemies drop in from above or spawn from vents.
2. **Ambush rooms**: when you step in, **the gates seal**. Enemies come in **2–3 waves**. The gates open once the room is cleared. These are the high points of the run.
3. **Key doors**: need a key from a mini-boss or a hidden switch.
4. **Mini-boss** at roughly the midpoint, then a **boss arena**.
5. **Checkpoint shrines**: heal, save, and use the Evolution Shrine. One mid-dungeon. (Saving stores your progress, not the run: loading always starts you in camp.)
6. **Exit**: clearing the boss opens a return portal. A Gate Disk works anywhere except boss arenas and sealed rooms: it parks the region and opens a way to camp, and a blue portal there returns you to the same spot (the Realm Portal or any other way out ends the run).

**Every dungeon has secrets** (step 14): secret walls that crumble under any hits (melee, rounds, spells, relic blasts) and lead to hidden rooms (treasure) or challenges (trials). Aim for 2–4 per dungeon on Normal. The first should be near the start to teach the idea. **Hard and Very Hard** add more (Elite rooms, switch puzzles) with Elite packs and extra chests.

### Records
Each dungeon stores the **best clear time** and the **highest mode cleared** for each creature. These feed evolution feats ("clear under 20:00", "clear on Hard"). The run timer starts at the entrance and pauses in menus.

### Slice dungeon: Drowned Spire (a labyrinth; target 20–30 min on a first run)
Step 11 rebuilt it from a straight line into a winding, branching maze, about 155 × 195 m. It's written as a text map in `scripts/world/drowned_spire.gd` (`MAP`, one character per 5 m cell), so the layout is data: floors, walls, room shapes and doorways are all worked out from it (`TileLayout`).

![The Drowned Spire from above](../screenshots/s13-overview.png)

```
[Nook]┄┄secret┄┄[Entrance]─winding path (3 patrols)─[Ambush A]─┬─west─[chest room]┄┄(Hard: cracked wall)┄┄[Hidden Elite room]
                                               ├─east─path ambush─[Ambush B]─┬─north─[side ambush + chest]
                                               │                             └─east─[lever room: raises the floodgate]
                                               └─north─FLOODGATE (barred)─[Shrine hub]
[Shrine hub]─┬─west─(patrol)─[Sluiceguard → Spire Key]─north─[treasure dead end: 2 chests]
             └─north─KEY DOOR─long winding path (2 path ambushes)─[Ambush C]
[Ambush C]─┬─west─shortcut lever ═ SHORTCUT GATE ═ down to the hub's west path (a loop)
           └─north─[second shrine]─[Spire Leviathan]
```

How it plays like the homage's dungeons:
- **You have to find the way on.** The floodgate north of Ambush A is barred, and its lever is in a dead-end room off the east branch, so you explore, then backtrack. The key door north of the hub needs the Spire Key, which the Sluiceguard drops in the west wing, so you backtrack again.
- **Branches and dead ends** (the chest room, the side ambush, the treasure room past the Sluiceguard) pay for exploring with chests and fights.
- **A shortcut and a loop.** From Ambush C, a gate leads back down to the hub, but it only opens from the far side. Pull its lever and the route to the boss from the hub's shrine becomes short.
- **Two checkpoints.** A knock-out sends you back to the last shrine you rested at: the hub, then the one just before the boss.
- **Map.** It uncovers as you explore (step 14): the map is cut into 5 m cells, and the cells around you are revealed as you walk. A long corridor fills in step by step, and a branch you skipped stays dark. Stepping into a room reveals the whole room. **M** (D-pad left) opens the full map, north up, with chests, shrines, doors, gates and levers marked. Secret rooms never show until you break in.

![The full map (here fully revealed; hazards are the outlined tiles)](../screenshots/s12-map.png)

### Floor hazards (step 12)
The shared rules, the full list and the themed sets planned for future dungeons are in [14 · Floor hazards & dungeon themes](14-hazards.md).

In the homage's dungeons the floor itself fights you: electric tiles and the like make a corridor something to time, not just walk. The Spire has three kinds (`FloorHazard`), marked on `MAP` as `x`, `v` and `m`, plus a few placed inside rooms. They hurt players only, and they show on the map as outlined tiles. The timings and damage below are Normal's; Hard changes them (see *On Hard* below).

| Hazard | Where | What it does | How to beat it |
|---|---|---|---|
| **Shock panel** (Thunder) | 6 on the key-door path north of the hub (pairs and singles), 4 in Ambush C's corners | Cycles **dead 2.0 s → amber flicker 0.8 s → live 1.6 s**. While live it zaps anyone on it every 0.5 s for **6% of max HP**, cut by Thunder resistance. Touching panels pulse together; each run of panels is 1.3 s behind the last, so the charge rolls up the corridor in waves | Wait at the edge for a panel to go dark, then cross. A pair (10 m) fits in one dead window if you go straight away. In Ambush C, fight in the middle |
| **Geyser vent** (Water) | 3 on corridors (entrance, the hub's west path, the shortcut path), 2 in Ambush B | Every 3.2 s a red circle (1.8 m) fills for 1.0 s, then it erupts: **10% of max HP**, cut by Water resistance, and you're thrown about 3 m clear | Step around it (there's room at the corridor's edge) or wait for the burst. It never erupts without its circle first |
| **Mire** | the east branch to Ambush B (3 cells) and the path to the treasure room (3 cells) | No damage; you wade at **half speed** | Don't stop in it. The path ambush on the east branch drops in right beside it |

Hazard damage is a share of max HP and ignores Defense and Spirit (you can't out-tank the floor, only out-step it); elemental resistance does cut it. The bot doesn't time the panels and still clears the run; it usually takes a few zaps.

**The swamp set (steps 123, 136, 144-145; GDD 14).** Region 2's field and the Hollow use three more `FloorHazard` kinds (the Hollow's map letters are `FloorHazard.MARKERS`: `t` pool, `r` roots, `s` spore trap; the field's map has its own):

| Hazard | Where | What it does | How to beat it |
|---|---|---|---|
| **Spore trap** (Dark) | Gloamfen's spore flats and loop; the Hollow's entrance corridor (taught alone), hall `A` corners, the combination room | 0.8 s hiss and a red ring, then a 3 s cloud of 2.5 m: **Poison** 2.5% max HP a second for 6 s | step round it, or step straight out (15% of the poison is spent at once); a Cure disk or shrine cleanses |
| **Toxic pool** (Dark) | the Gloam Mere and its edge pools; the Hollow's north pool, rooms `N` and `D`; left by the Gloomtoad's and the Matriarch's flop | half speed; froths with a thin red outline for 0.5 s, then Poison 1.5% a second while you stand in it | walk the boardwalks and pads; valves drain the Hollow's pools |
| **Grasping roots** (Ground) | the Hollow's west gallery and Gloamfen's fen cells; never in a Normal ambush room | 0.8 s rustle with a red ring, then **Bind** 1.5 s (no damage, you can still swing) | stay off the mound; Ground resistance shortens it |

Hard shortens dead windows and grows hits as for the Spire (rule 7 of GDD 14). Puzzles that act on these hazards (valves, bloom plates, rot bulbs) are GDD 14's Puzzle kit.

**On Hard (step 26, [14 rule 7](14-hazards.md#rules-every-hazard-follows)).** Dead windows are 20% shorter (a panel is dead 1.6 s instead of 2.0 s; a vent's cycle is 2.76 s instead of 3.2 s), every hit is 50% bigger (a zap is 9% of max HP, a burst 15%), and the warnings stay the same length. Three more hazard cells appear, marked `h` (shock panel) and `u` (geyser vent) on `MAP`, which are plain floor on Normal:

| Hard-only cell | Where | Why there |
|---|---|---|
| Shock panel | the corner where the key-door path turns north, joining the run of panels above it | the run you already learned grows by one, so the old timing no longer quite fits |
| Shock panel | on the long path beside path ambush 3 | the ambush drops in while the panel is cycling |
| Geyser vent | the west corridor south of the shortcut gate, two cells from the vent already there | two vents out of step, so there's no single quiet moment to walk through |

![Shock panels on the key-door path: one dead, one live](../screenshots/s12-shock.png)

![Ambush B: geyser vents, one about to erupt](../screenshots/s12-ambush.png)

![Mire on the east branch, on the way to Ambush B](../screenshots/s12-maze.png)

### Secrets (step 14)
Secret walls look like the walls around them, built from the same stone. Two things give them away:
- faint cracks that glint aether-blue, for a sharp eye;
- a hint, "The stone here sounds hollow...", when you stand right next to one.

Three hits bring one down, from anything: melee (normal or charged), a round, a Blast round's burst, a spell or a relic blast (step 196, `ShotBreak`; one volley counts once, so a Scattergun's pellets are one hit). Every round stops at the wall. Until it falls, the room behind it is **roofed over**, so you can't spot it from the high camera, and it's **off the map**. Breaking in reports "Secrets found: n / total", and the clear banner shows your count.

| Secret | Where (map letter) | What's inside |
|---|---|---|
| **Treasure nook** | off the entrance path, west (Y → n) | a hidden chest (3 rolls, triple Epic weight). It's the first secret on purpose: it teaches you that walls can hide things |
| **Trial of Sparks** | off the long key path, east (X → g, 20×30 m) | a hazard challenge: four rows of shock panels, each row a beat behind the last. The prize chest (hidden-chest table) waits at the far end |
| **Trial of the Tide** | off the corridor west of Ambush C (V → T, 25×15 m) | a combat challenge: the room seals and a countdown starts. Clear both waves in **74 s** (62, and 6 for each wave's extra enemy) for a rich chest, or finish late for a plain one. A knock-out resets it, so you can retry |
| **Elite room** (Hard and up) | the chest room's west wall (W → H) | 2 waves with 4 forced Elites and 2 rich chests (as before) |

The text map marks each passage (`Y`, `X`, `V`, `W`) and its room. `DrownedSpire.SECRETS` pairs them, and `_seal_secrets()` builds the wall, the roof and the map hiding for every pair. A new dungeon gets secrets by adding letters to its map.

![A secret wall: faint blue cracks and a hint](../screenshots/s14-secret.png)

![The Trial of Sparks](../screenshots/s14-sparks.png)

![The Trial of the Tide, the clock running](../screenshots/s14-trial.png)

![The full map partway through a run: only what you've walked is revealed](../screenshots/s14-fog.png)

### Jump courses (step 124)
Region 2 adds jump puzzles to the route (plan: `docs/PLAN-region2.md` "Jump puzzles"). Step 124 built the kit:
`JumpPlatform` (`scripts/world/jump_platform.gd`), `JumpCourse` (`jump_course.gd`) and `LandingMarker`
(`landing_marker.gd`). Placed since: Saltmere has the Broken Aqueduct (`SaltmereCourses`, step 567, optional), Gloamfen has three (`GloamfenCourses`: lily, roots, caps) and the Hollow has the Rot Shaft and the combination room's crossing (`BlightrootCourses`); the Rot Tide event's crates are a fourth, small one.

**Sizing rules** (`Tuning` "Jump courses"; `test_jump_kit` runs them against `MoveFeel.jump_arc`, the real arc):
route gaps at most **3.5 m** edge to edge (optional sections 4.5 m), rises at most **1.1 m**, landings at
least **2 m** deep, a vent's ledge at most 2.6 m above it and 1.5 m away. The slowest form with a heavy
weapon reaches about 6.4 m, so a route gap is about 55% of it; Chilled you still clear 4.5 m; mired you
don't (3.2 m), so mire, roots, spore traps and Bind sources never sit on a takeoff or landing.
`JumpCourse.validate()` checks every link against these rules and against nearby hazard footprints.

**Platform kinds** (built in code; `advance(delta)` drives each, so tests and the gallery can step it):

| Kind | Look | Behaviour |
|---|---|---|
| Static pad / ledge | mossy grey stone, a pale rim | stands still; the only kind a fall returns you to |
| Sinking pad | lilac fungus | wobbles and bubbles when you land, dips under the water 1.2 s later, rises 3 s after it went under |
| Moving log | a floating log | drifts between two ends (1.5 m/s), resting 2 s at each; carries you |
| Crumbling cap | a tan fungus cap | cracks and shakes when you land, gives way 0.8 s later, grows back 4 s after, never into a body |
| Spore-vent lift | a stone pad round a glowing vent | stand on it: a 0.7 s hiss (the warning), then a puff throws you 3 m straight up onto a higher ledge |

**Movement kit 2 (step 217; Region 3, plan `docs/PLAN-region3.md` "Movement kit 2"; model course `JumpCourse.kit2()`).**
Same rules, new kinds (`JumpPlatform.Kind` after `VENT`; sizes in `Tuning` "Movement kit 2"):

| Kind | Look | Behaviour |
|---|---|---|
| Launch pad | alloy pad, aether chevrons, a landing ring | stand on it: a 0.6 s pulse (ring swells, aether dots draw the arc and landing), then you are thrown along a fixed arc to the marked landing (`launch` link: at most 9 m flat, 3 m up, landing 2 m deep); no steering until you land; `hold_fire` keeps it quiet (a gate's dead window, R3-02) |
| Rail platform | alloy cargo deck, pale stripes, a track beam | the log's clock at 1.8 m/s, resting 2 s at each end; `needs_power` rails only run while their group is powered and stop where they are when it goes off |
| Failing grate | alloy grating, dark slats | the crumbling cap's clock (0.8 s, back in 4 s) |
| Grav lift | alloy pad, aether rings, a blue column | the vent's clock, lifts 3 m (`lift` link, ledge at most 2.6 m up) |
| Extending gantry | truss bridge | tucked away, solid only once powered, slides out 3 m/s; links measure it extended |

Power: a STATIC pad with `powers = "group"` is a latching switch (first landing); `JumpCourse.set_power(group, on)` is
what relays and breakers (R3-09) call. **Fall volumes** (`set_pool(rect, bed, kind)`): `"water"` as above; `"coolant"`
(cold teal sump) adds one Chill stack instead of Poison; `"pit"` (cargo pit, near black) costs HP only; same 6%, never
kills, same floor. The bot's launch waypoint is an ordinary `"jump"` one with `"kind": "launch"` (every route already
dispatches `"jump"`); `JumpBot` stands on the pad and waits for the throw. Gallery: `render.sh jump_gallery out.png kit2`;
bot: `jump_gallery.gd -- - cross kit2`.

**Falling in.** Every course sits over a pool (the fall volume: dark murky water, far from any grass
green). A fall is a height test (inside the pool, feet within 0.3 m of its bed), not a trigger area, so a
fast fall can't pass through it. After a 0.3 s fade you are back on the last static pad you stood on,
with no speed carried over: 6% of max HP (never below 1 HP) and one Poison stack. The stack is skipped
under 30% HP, because Poison ticks can kill and a fall never does.

**Landing marker.** While airborne more than 0.4 m up, a ring sits on the ground straight below you (the
low sun throws the real shadow to one side). A **closed ring** in the safe colour means solid ground; a
**broken ring with a cross** in the danger colour means the pool or nothing at all. The shape carries the
signal; colour only backs it up (GDD 16). It is straight down, not a predicted arc, because air control
changes where you land.

**The bot.** `JumpCourse.bot_waypoints()` gives one `"action": "jump"` waypoint per link (takeoff and
landing marks). `JumpBot` (`tools/jump_bot.gd`, used by the smoke and balance bots) waits for the course
to be ready (a log resting at the near end, a sinking pad only when the log after it is about to arrive),
runs up 1.5 m at the player's real speed, holds jump and steers at the real air speed. After a fall it
carries on from the jump off the pad it was returned to.
Gallery: `tools/sh/render.sh jump_gallery out.png <pad|pool|states>`. Bot check:
`godot --headless --path . --script res://tools/jump_gallery.gd -- - cross` crosses the teaching course
(`JumpCourse.teaching()`, every kind in the taught order). At step 124 it landed 7 of 7 links with 0 falls.

**Course shape (step 124b).** The sizing rules say a course *can* be crossed; these say it is *worth*
crossing, so no course is a straight line of equal hops. From the step 124b research (Nintendo's
kishōtenketsu as used in Super Mario 3D Land/World and the Suzy Cube breakdown; Smith and Whitehead's
rhythm groups; 3D platformer layout guides; the Celeste "too long, not new" critique):
- **One idea, four beats.** Each course is built round one platform kind (its lesson), used four ways:
  *introduce* it where a fall is cheap or impossible, *develop* it (a harder use, over the pool), *twist* it
  (a new direction, a second kind, a drop, the longest gap or fire from an enemy), *conclude* with an easy
  last hop so the player lands feeling good. Cakewalk Flip (3D World) goes across, then over a drop, then
  *up* a passage, then adds a shockwave: a change of direction counts as a beat.
- **Rhythm, not spacing.** Group jumps into short runs (two to four hops) split by a static rest pad; vary
  the beat inside a run (quick short hops, a wait for a log, a long leap). Gaps of one length read as a line
  even when the path bends.
- **A path with a shape.** Zigzags and switchbacks, an S-bend, a climb or a drop (drops of any height are
  free and feel different from climbs), a spiral round a pillar (the Rot Shaft), a fork that rejoins (a
  short risky line and a long safe one). Suzy Cube's S-bridge punishes the player who assumes the next block
  is straight ahead; ours do the same, without hiding anything (every pad is visible before you jump).
- **A goal you see first.** The idol ledge, a chest on a side pad or the next landmark is visible from the
  start ledge; off-route rewards sit one optional jump (4-4.5 m) off a rest pad, with a way back.
- **Short, then over.** A course ends once its idea has been used up; difficulty comes from the twist, not
  from more of the same.
- **Read from the high camera.** The landing ring, pale rims and dark pool carry depth; keep the hardest
  jump onto a wide pad, and never ask for a precise jump straight at the camera's blind side.

`JumpCourse.shape_issues()` checks the measurable part (numbers in `Tuning` "Course shape"), on route links
(optional ones aside): no more than **3 jumps in a straight line** (within 25°); no more than **3 landings in a
row** on sinking, moving or crumbling platforms before a static rest pad; and a course of 4+ route links
**turns at least twice**, **climbs or drops 0.5 m** somewhere (or rides a vent) and has **gaps that differ by
1 m or more**. Every placed course passes `validate()` and `shape_issues()` in a unit test.
`JumpCourse.shaped()` is the model to copy (sinking pads in four beats, a Z-shaped path with a step up and a
drop, a 4.2 m branch to a side pad and back); the teaching course stays a straight catalogue of kinds for the
gallery and is exempt. Gallery: `tools/sh/render.sh jump_gallery out.png shaped`; bot crossing:
`-- - cross shaped` (9 of 9 links, 0 falls at step 124b).

![In the air over a pad: the closed safe ring](../screenshots/s124-jump-safe.png)

![Over the pool: the broken ring with a cross](../screenshots/s124-jump-pool.png)

![The kinds mid-move: sinking pad, log, cracking cap, vent](../screenshots/s124-jump-states.png)

### Gloamfen field (step 136)
Step 546: lighting an idol says what it did, how many are lit and where the rest are; a sign at the causeway's foot counts them. The Spore Idol (east)
and the Root Idol (west) had each other's names.
Region 2's field (`scripts/world/gloamfen_field.gd`, map from `tools/gloamfen_map.py`, 47x47). Stilthome hub (Scout Wren,
cleansing shrine, a stone that only travels home), a loop with spokes to three Bloom Idols, each behind a jump course
(`GloamfenCourses`: lily, roots, caps; the dead-tree hops are optional). Lighting all three idols reveals the causeway
planks to the Hollow gate (locked until the Blight Siege is won, step 130, below). The Leechling nest holds three egg clusters that arm within 9 m.
Packs sit by cell (`PACK_AT`), idol guards by `GUARD_AT`; toxic pools, spore traps and bind roots are the hazards; 8 events,
5 blooms, 5 chests, hunt kinds from `hunt_kinds()` (7 event spots since step 130: the eighth became a ward plinth). Deviations from the sketch: Cap Run has no fork (straight caps, then a
vent); Stilthome's stone only travels home; the idol return is a root wall that withers, so a spoke cannot be skipped.
![Stilthome and the south fen](../screenshots/s136-gloamfen.png)

Check: `tools/sh/check.sh --region gloamfen`; look: `render.sh screenshot_field gloamfen out.png`. Look (steps 141, 180, 191): region fog and height mist, murky water, fen ground and foliage tints, toxic ponds with a rot vat, fungus-cap pads, wet ground, root floors (research and notes in `docs/PLAN-region2.md`). Step 248 finished the look: Stilthome's huts with thatch, nets and a rope walkway, mist cards over the Mere and the Lilyreach (`GloamfenField._build_mist`), and mangrove roots on the Tanglewood walls (`FenWall`).

### Collision audit (step 192)
Playtest: "Region 2 collision detection needs work." `tools/field_audit.gd -- gloamfen` builds the field on six seeds and
three modes and walks a capsule over it on a 1 m grid (idols dark, then lit with the causeway up): LEAK (a reachable spot in
rock, water, a root wall or off the map), PIT (open ground with no floor), PROP (a visible prop with no collider under it),
SHOT (rock a shot flies through, a tall solid with `SHOTS_PASS`), STUCK (a spawn on pools, water, rock or inside a prop;
a nav path a body can't follow). Result: the walls, floor and shot rules were sound; the fault was **spawns**. Packs, the
commander's ring, the Rampager and event rings (scout guard, elite, bloom surge, decoy ambush) put enemies on pool, water,
causeway and rock cells beside the pack's cell, or inside the scout's cage. `FieldArea.settle(p, center)` now keeps a spawn
on open ground clear of props (turn the ring, then draw it in to 70%); the scout builds its cage first. Left as designed:
the Rotbloom maws and ward pods (spawn points, no collider), pickups (blooms, chests' lids), course ramps (slopes). Test:
`test_gloamfen.test_pack_and_event_spawns_stand_on_open_ground`.

### The Blight Siege (step 130)
Region 2's Gate Siege (GDD 19's loop; `GateSiege` configured from `RegionDef.gloamfen().siege`, region 1's numbers
untouched). The arena is the field's north-east corner, rows 1-5, cols 28-45 of the map (`tools/gloamfen_map.py`
`_arena()`): the mere's corner and the rock east of the gate were opened up. Maws `M`, lanes `1`-`4`, plinths `P`,
sap pods `S`; the gate waystone `w` is the Wardheart.
- **Lanes:** 4 (lanes 1 and 2 long, from the west maws; lane 3 round the east wall; lane 4 the short rush lane, about 20 m).
- **Waves:** 6 (Hard 7) in `GloamfenField.SIEGE_WAVES`, 66 walkers against Saltmere's 35 (5, 8, 10, 9, 17, 17); wave 1 is one lane; +10% start sap (44).
- **The flooding lane:** from wave 3 each breather marks one lane (purple discs, "LANE n FLOODS" in the HUD, never the
  same lane twice running); when the wave comes a toxic pool runs along the middle of it (25-85% of its length) and
  sinks when the wave ends. The player takes the pool's Poison; a walker that wades it turns Venom (leaks 1.5x).
- **Sporewings** fly their lane: Thorn Snares and Sentinel posts ignore them (`Enemy.flies()`), the other wards still hit.
- **The Bogmarshal column** (`"burrow": true` on a wave entry): it sinks at its maw, runs under the mud at 4.5 m/s and
  comes up halfway down its lane; mud-coloured ripples show 1.5 s before (`GateSiege._sink_column`, `_tick_burrows`).
- **Leechling columns:** a Leechling within 10 m of a ward leaves its lane and latches onto it (`Enemy.latch_onto`; `Ward`
  is a `Latch` host): while a leech clings the ward is choked. Hit the leech to knock it off.
- **The Blightheart** (`RotHeart.blight`; 1.5x the Rotbloom heart's HP, venom sacs): the same GDD 19 loop, its sac bursts
  and seed pods leave Poison, and from phase 2 the **Leech Tether**: a red line to the nearest ward chokes it at once;
  its knot (a one-hit sac on the line) cuts it, which frees the ward and stuns the heart 3 s; left alone the ward
  stays choked 8 s after 4 s. With no ward to drain the move is a Taproot. Phase elites: Gloomtoad (2), Brinecrab Sentinel (3).
- **Rewards and replays** are GDD 19's: four rot caches (loot at the field's level), sapstones, the attuned waystone, replays
  (wins counted under `kills.siege_wins_gloamfen`, flag `siege_gloamfen`). The gate door opens onto Blightroot Hollow.
- **Pacing (step 199, GDD 19):** waves overlap (`Tuning.SIEGE_WAVE_OVERLAP` 26 s), the Wardheart calls the next wave early for sap,
  and wave 3 sends a sap-swollen Elite whose kill pays sap and upgrades its lane's cache. Both sieges use it.
- **Level:** the siege keeps the plain band (Lv 16 walkers), not the field's raised one (step 209).
- Rough: no balance pass was run on it (row 139 was skipped by the owner, 18 Dec 2026); no new model or sounds (the flood and
  the ripples are primitives); the HUD still says "Wardheart", "sap" as in region 1.
Check: `tools/sh/check.sh --region gloamfen --at siege` (3 min), the whole route is `--region gloamfen` (8 min).

### Blightroot Hollow (steps 144-145, plan rows 134-135)
Step 546: the vat's rim counts its valves, and turning one says what drained and where the ones left are (any order), with a light at the way on.
Region 2's dungeon (`scripts/world/blightroot_hollow.gd`, map from `tools/blightroot_map.py`, 41x47; 489 open cells
besides the 81-cell vat and two jump-course pools: the plan's 440 plus six 3x3 event alcoves). Galleries ring **the Vat**, a 9x9 pit of rot in three nested
stages; each of three valves drains one stage (an invisible rim round each stage, shots pass, until its valve turns),
and the drained floor becomes the shortcut across the ring. Stage 3 bares the stair in the middle; it lands by
shrine 3, outside the Matriarch's arena.

| Where | What it asks |
|---|---|
| Entrance corridor, hall `A` | a spore trap alone, then spores in the hall's corners and its two-wave ambush |
| Shrine 1 `q` | north of the hall, before the ring |
| West | a **rot bulb** rots the vine wall; valve chamber `W` (ambush, Leechling pods, urns with a Hollowstump); valve 1 drains stage 1 **and the north rot pool** (backtrack 1); shrine 2 `u`; a second bulb and wall on a side path to secret `X` |
| North | past the drained pool: secret `V`, then valve chamber `N`, **the combination room**: a Bogmarshal warband among spore traps and toxic pools; two bloom plates (in time) raise the sinking pads of a crossing over a channel to valve 2's island; valve 2 stops the room's spore traps |
| East | three **bloom plates** in 10 s open the gate to `B`, the **Thornwarden**'s room (step 149: a rooted mini-boss, below) which drops the **Rot Key** |
| South-east | the key door (backtrack 2) → **the Rot Shaft** (below) → valve chamber `D`, valve 3, and the Elite room `H` behind secret `Z` (Hard) → back up the shaft's return line to the ring |
| Down | stair → shrine 3 `z` → arena `M`, the Gloam Matriarch's |

**Much harder (step 710, owner: "I'd like for the second dungeon as a whole to be much harder").** The rooms used about half of the 11 points a wave may cost, and every way back was empty.
- **Rooms:** about 7 points a wave in `A`, 9 in `W`, 10-11 in `N` and `D`; a second group drops in once half a wave is down; an Elite Sporewing leads `N`'s last wave, an Elite Gloomtoad `D`'s.
  Mirebulbs, Hexlanterns and a Brinecrab join the region's own kinds, so it is not all Sporewings and poison.
- **The valves wake the ways back** (`_build_wakes`, `AmbushRoom.dormant`): valve 1 the north path, valve 2 the east one before the plates. The valve's line says something stirs.
- **The vat's brood:** the third valve wakes it, whatever order they were turned in. Two waves rise round the stair, the second led by an Elite Rootstalker; the stair stays shut until they
  are beaten (`BROOD_KEY` keeps it open in a saved run; a run saved below the stair owes nothing). No gates, but its enemies neither leave the vat nor give up (`AmbushRoom.holds`).
- **Pay:** more enemies share out what the dungeon paid (`ROOM_REWARD` 0.7, `WAKE_REWARD` 0.3 of XP and shards; loot is whole). Without it you met the bosses 4-5 levels up, and they got easier.
- **Very Hard and Nightmare:** no second group in the rooms (the nest keeps its pods), and the three new fights are as big as on Normal.
- **The Thornwarden:** his own blows ×3.6 Normal and ×3.2 Hard (were ×2), HP ×1.7 and ×1.5; as he was above Hard. Numbers: "The Hollow, much harder (step 710)". Shrine 2 stands off the path now.

Hazards (GDD 14 swamp set): spore traps (taught alone on the entrance corridor), toxic pools (the north pool, `N`,
`D`), grasping roots in the west gallery only (no roots in a room a Rootstalker fights in on Normal, the Bind rule).
Secrets (3 on Normal, 4 on Hard): `Y` the nook by the hall (chest and real urns), `X` the **Trial of the Swarm**
(four clutches pulse as you step in; smash them all before they hatch for the rich chest, else beat the brood for a
plain one), `V` the **Trial of Rot** (four bloom plates among spore traps in time), `Z` the Elite room off the shaft
(Hard). Waves stay within 11 points on Normal and cast every regular kind of the region; Hard grows them with
`HARD_EXTRAS`. Six `e` spots sit in 3x3 alcoves off the ring and corridors (one by the landing); `DungeonBase` wires
`DungeonEvents` over them when `event_set` is set (the Hollow: the `gloamfen` waves; the alcoves at (21,30) and
(26,17) lie on the way back and are never rolled), and the scene shows rewards, messages, the hermit's shop (a visit
completes him) and the minimap's marks.

**The Rot Shaft** (`BlightrootCourses.shaft`, one `JumpCourse` over the 45x45 m edge pool; falls land in it and
return you to your last solid pad). Up: a pad, two sinking pads, a rest pad and a **spore vent** that lifts you onto
the halfway ledge. There the **shaft valve** stops the vent for good and brings the **root pads** up out of the pool
(`JumpPlatform.raised`/`rise()`): the way down (a turn, sinking pads, a rest pad, a cap, three steps south to D's
edge) and a **return line** (west along the south wall, up a step, north up the west wall to the start), which
works both ways, so a reload after the valve can cross either way. Off the start pad, the optional **hard course**
(3.9-4.3 m hops on solid pads, two climbs) runs along the north wall to a chest ledge and back; it is a ledge seen across the pool,
not a fifth secret wall. The combination room's crossing is the same kit (`BlightrootCourses.crossing`). Course
legs (`up`, `hard`, `hard_back`, `down`, `back`; `over`, `back`) are what the bot walks (`course_leg`). The dressing
(`DungeonDressing`, the Hollow's theme) keeps clear of pads, ramps, plates, valves, bulbs, clutches and alcoves.
Puzzle state lasts the run, like the Spire's levers: valves, vine walls and the gate plates mark a run-scoped `PuzzleSave` store and the run's keys, so a Gate Disk's saved run brings them back on a rebuilt Hollow (`restore_run`); a new run starts with the vat full. The stairs ask before they move you (the stair stands on the drained-vat shortcut).

**The Thornwarden** (step 149, `Thornwarden`; GDD 08 table) stands alone in `B` (a placed Normal entry, so Hard adds
no extras), the room's level +2. Its front is bark (half damage); circle it (it turns slowly) or bait **Uproot**: the
charge always ends with it stuck in the mud for 2.5 s, open from every side and taking +50%. Its moves run thorns →
uproot → roots. Clearing the room drops the **Rot Key** once. The bot fight takes about 34 s (stuck 1, 11 hits while
stuck; the bot never circles), and the bot checks it was stuck and hit while stuck.

*His room, the briar bed (step 680, playtest 6 row B6; `BriarBed`, numbers `Tuning.TW_*`; [18](18-bosses.md) "The boss arena standard").* Built by the Hollow over all of `B`, run by him, asleep once he falls.
- **Briars**, from 3 s in: a red strip from wall to wall through where you stand (1.0 s on every mode), then thorns run down it at 14 m/s: step off, or hop the front.
  8% of max HP, x the mode as every hazard. The next runs the other way across, after 2.6 s of quiet (1.8 s from half health). None starts while two red marks are on you or during
  Hard's *Grasping roots*, and a bound player isn't cut.
- **Openings:** each time he is stuck or kneels one comes through him, on the side you stand; one already running that will still pass him counts as it, so two never cross at his side (step 695).
- **Overgrowth** (half health; he had no phases before): a briar leaves root clumps in its wake for 7 s, solid to you and to shots, with gaps to walk through and never on you, him or a bulb.
  A charge into one breaks it and holds him 3.5 s instead of 2.5 ("Tangled!").
- **Three rot bulbs:** burst within 4 m of him, by your blow or by his charge running it over, one rots his bark: 5 s on his knees, open from every side, +50% damage, the room at half pace.
  Fresh bark holds against the next for 14 s after. A burst also withers the hedge in its reach.
- Bot (Normal / Hard, two runs each): his fight 21, 21 / 43, 49 s, before the step 31, 31 / 46, 82 s; the briars cut it once / four times. It never uses a bulb or the hedge: those are proven by unit tests only.

**The Gloam Matriarch** (step 156, `GloamMatriarch`; GDD 18) holds `M`, the boss room (level +3): four root pillars,
lily islands and a mere along the walls (`_build_mere`). Her kill opens a return portal there (`open_portal`). The
bot fights her at the end of the route and checks she leapt and sank, was hit while sunk or lodged, reached the
Bloom and fell. Her three phases, the four arena valves, the brood and the rewards are GDD 18. Step 202: her Bog Flood floods the arena floor in the Bloom and Rot Tide and the arena's six
flood lily pads (`GloamMatriarch.flood_pad_point`) are the safe spots (GDD 18); the bot hops onto the nearest one.

Both dungeons extend `DungeonBase` (step 144): the scene's signals and members, the settings (band, secrets, look,
mimic, affinities) and the building helpers; each dungeon answers `is_blocked`, `route`, `checkpoint_position`.
Check: `tools/sh/check.sh --region gloamfen --at dungeon`.

### The Aetherworks Grounds (steps 226-230, plan rows R3-08 to R3-11)
Step 546: a relay names the ones still dark, and the last one gives the way to the blast doors (the east service lane).
Region 3's field (`scripts/world/aetherworks_field.gd`, map from `tools/aetherworks_map.py`, 51x54): the lab dome stands in the
middle, always in view and never crossable, with the campus ring round it. Level band 30-35, +8 on every mode (`Tuning.AETHERWORKS_LEVEL_BONUS`)
= **Lv 38-43** on Normal (R3-19 changed nothing).

| District | What it asks | Pieces |
|---|---|---|
| Cargo Dock (south, hub) | skirmish pack, a first jump course, the Field Office (Scout, waystone, shrine) | conveyors, containers, a terminal |
| Specimen Gardens (west) | kill zone, escaped experiments, coolant ponds | relay 1 in a walled pocket (prism relay), a pocket with a barred door |
| Test Range (north-west to north) | crossfire pack, laser fences, Sentries on towers | tripwires and the **alarm**, relay 2, the blast-door console, the optional **Proving Range** |
| Reactor Yard (east) | guard pack (Bulwarks), shock gratings, coolant vents, a rail-platform crossing | relay 3 behind breaker panels, Voltoads in the overflow |
| The doors (north) | the **Lockdown Siege** (GDD 19) | the Crucible's gate, the Door Core |

Rules: each relay wakes its district's security (Sentries deploy, gate lasers cycle) once lit; the three lit relays power the console; the
siege then opens the doors and attunes the waystone. Lab terminals study a kind (+10% damage to it, and its Compendium page gains the weakness);
the alarm has three pips (a tripwire, or a Sentry that sees you first, adds one; one falls per 20 s of quiet) and at three a lockdown and a drop pod
come. Look: decayed tech in mythic nature (verdigris alloy, cracked domes, conduits; step 229). Step 274 made the ground a campus, not a
meadow: cracked paving with weeds and a marked tarmac road (`campus_ground` shader, `AetherworksField._pave_map`), concrete retaining
walls and lab building faces where other regions have cliffs, rubble, drums and barriers for boulders, plant on the roofs, ISO
containers, and a geodesic dome with its panes broken (`LabKit.OUTSIDE`). Bench: `aetherworks` (docs/perf).
Bot: `--region aetherworks`.

### The Crucible (step 233, plan row R3-13)
Step 546: the lift shaft is a shaft to look at (`lift_shaft.gdshader`), its rim counts the generators, and each one says what it did and where to go next.
Region 3's dungeon (`scripts/world/crucible.gd`, map from `tools/crucible_map.py`, 47x51; 680 open cells: the plan said about
560, the 9x9 atrium, the boss pocket below the lift and six 3x3 event alcoves make up the rest; the Reactor Climb's 7x5 pool is
not counted). Three wings leave **the Containment Atrium**, whose dead lift shaft is the loop's heart: two stages (a pit with
an invisible rim, shots pass) that **generators 1 and 2** lower, and the lift car in the middle that **generator 3** wakes.
After generator 2 the lowered stages are a shortcut across the atrium; the car lands by shrine 3, outside the boss arena `M`.
Each generator also **re-arms its wing's security** (dormant laser gates start cycling, Sentries deploy at posts): the way
back is harder than the way in.

| Where | What it asks |
|---|---|
| Entrance corridor, hall `A` | a shock floor alone, then shock panels in the hall's corners and its two-wave ambush (no sweep: never the region's first ambush) |
| West: Research Labs | a **laser gate** taught alone, lab `B` (**scan bar** sweep), a **low sweeper** to jump, lab `C` (**twin bars**), generator 1 in `D` (opens the north door `g`: backtrack 1; the way back loops to the hall); shrine 2 `u`; secret `Y` (the vent duct) |
| North: Specimen Holding | tank hall `H` (coolant vents, hatching Splicerlings, Cablestalkers), a conveyor and coolant corridor, cryo lab `I` (**cross** sweep), the combination room `N` (a warband for now; its puzzle is R3-14), Patient Nine's pen `F` (step 246: the mini-boss, six tanks and their pipes; clearing it drops the **Override Key**), generator 2 in `G`; secret `X` the **Trial of the Grid**, secret `V` the **Trial of the Swarm** (both rebuilt in step 678, below) |
| East: the Reactor | the key door `K` (backtrack 2), the **safe room** `Q` (no spawns, a lab terminal; generator 3's Sentry stands outside it, step 430), the reactor lobby `O` (**rotor** sweep), the Climb's pool `f` and the gantry `U` where the **Custodian** guards generator 3 (R3-14, R3-15b); secret `Z` the Hard Elite room `h` |
| Below the lift | `<` shrine 3 `z` then the arena `M` (Specimen Zero's arena, GDD 18) |

**Look (step 274): a run-down lab, never a ruin.** Rooms are grimy lab tiles with patches lifted off the screed, corridors steel deck
and gratings; walls are enamelled panels with rust, a worn stripe and torn-out cavities full of cable (`lab_floor` / `lab_wall` shaders,
`floor_style: "lab"`, `wall_style: 2`). `LabDressing` puts furniture from the lab kit (`LabKit`, `tools/blender/build_lab_kit.py`,
`art/lab/`) along the walls by room theme (`DRESSING.furniture`: benches, specimen tanks whole and burst, server racks, consoles,
gurneys, lockers), bulkhead posts at every doorway, pipes, cable trays, vents and failing lamps in the corridors, paper, glass and
cables on the floor. No stone blocks, columns, coral or crystals. Dressing only: no collision, the approved lighting unchanged.
Check a room with `render.sh screenshot_crucible out.png room <glyph>`.

**Step 244 (R3-14) added:**
- **Reactor Climb** (`CrucibleCourses.climb`, a 5 x 7 coolant pit north of the reactor lobby): a failing grate under a tall laser gate; a launch pad to the upper deck; two failing grates under a tall half-sweeper's arc; a cargo rail; a step pad and the goal on the gantry's bank (Hard adds a second gate across the rail's last hop). Every laser is tall: a low beam's height is absolute (0.5 m), so it never reaches a platform.
- **Combination room `N`:** breakers A, B, C. The east door's fence burns until A and C are up and B is down; a decoy fence over the room's cache answers the other way ("A on = B off"). Two low sweepers and a conveyor lane run through it; a hint terminal gives the combination. Hard adds a ring-pulse security sweep (4 sweep rooms on Normal, 5 on Hard, as planned). The plan's rail crossing in this room is not built.
- **Six events** (`CrucibleEvents`, set `aetherworks`, 4 of the 5 non-backtrack alcoves per run): containment breach, power surge, lost researcher, dormant racks, salvage drone, overclocked Sentry. The researcher's breaker puzzle was simplified to "clear the guard, lift the rack".
- **Dressing:** lab, tank and reactor room themes from the wall kit at first; step 274 replaced them with `LabDressing` and the Blender lab kit (Look, above).
- **Bot:** `--region aetherworks --at dungeon` walks the whole route: Climb, generator 3, the lift down, shrine 3 and the arena's door.

**Step 249 (R3-15b) added the Custodian** (`Custodian`, `custodian.gd`): alone on the gantry `U` (a placed NORMAL entry, no padding adds) with generator 3 behind it; clearing the room frees the generator (locked until then since step 381: `Valve.lock_text`, "The Custodian guards this generator"; before, it could be started mid-fight and the Custodian skipped) and drops its boss unique. A Bulwark's frame at x2, plated (a soft back), Shock-short-circuitable. **Lockdown** (red circle 1.2 s, then four posts on a square that closes from 10 m to 5.5 m over 9 s; two blows break a post and darken its two beams) always ends in a **vent** (back panel open 2.5 s, x1.5 damage, break gauge x2, plates and shield down); a low **sweep** (red circle, then a chest beam turns once: jump it); the shield bash is the basic. Phase 2 (half health) closes the square to 4.2 m in 7 s and turns the beam in 2.0 s. **Playtest 3 E4 (step 291):** **Piston stomp** (phase 1 on: three red circles march toward you, 1.0/1.3/1.6 s, then it stands planted 1.4 s: the opening) and **Static rain** (phase 2: one circle on you and four round the arena, 1.3 s, all together; then 1.2 s recovery). At half health an **elite gate** (`Enemy.begin_elite_gate`, `BossAdds`): it shields (blue shell, hits read "Immune", no heal) while `Tuning.CUSTODIAN_GATE[mode]` = 3/4/5/6 Elites (Gristlehop, Cablestalker, Splicerling) live; the bar reads "Destroy the elites: n/N"; no Lockdown while shielded; when the last dies it vents at once. Break gauge 20% of max HP (x1.25 each time), a short-circuit fills 40% of it, topple 3 s. Numbers: `Tuning.CU_*`, `Custodian` consts.

*Its gantry, the wash-down (step 680, playtest 6 row B6; `WashDown`, numbers `Tuning.CU_BOOM_*`, `CU_SOAK`, `CU_PLATE_BLOWN`; [18](18-bosses.md) "The boss arena standard").* Built by the Crucible over all of `U`, run by it, asleep once it falls.
- **Wash boom**, from 2.5 s in: an arm on rails crosses end to end at 5 m/s with a curtain of coolant under it, too tall to jump, and one dry gap of 5 m whose lane is blue, 4.5 m from where you stood.
  1.0 s of warning on every mode; 8% of max HP (x the mode) and Chill. 3.0 / 2.4 / 2.0 / 1.6 s of rest by mode. It shuts for a Lockdown (the posts pen you in) and none starts while two red marks are on you.
- **Openings:** whenever it vents or topples the boom rushes to its side, dry, warns and crosses it, the gap one step from you.
- **Shock plates:** two go live by turns, four from half health (two at once at most). One beside an open Custodian goes dark, so there is always a side to hit.
- **Against it:** the curtain soaks it for 9 s, unless it stands in the gap. Soaked and on a live plate it short-circuits (40% of its break gauge) and the plate is dead for 10 s. Its boss bar says so.
- Bot (Normal / Hard, two runs each, whole room): 37, 40 / 54, 73 s, before the step 33, 40 / 57, 62 s; the curtain caught it once or twice / four or five times. It never lured a soaked Custodian onto a live plate: that is proven by unit tests only.

Security sweeps (GDD 14): one per ambush room, asleep until its doors slam and again once it is cleared (or reset by a knock-out);
no Voltoad and no Cablestalker fights in a sweep room on Normal.
Bot: `tools/sh/check.sh --region aetherworks --at dungeon`.

**The two trials (step 678)** (`CrucibleTrial` with `GridTrial` and `SwarmTrial`, `scripts/world/crucible_trial.gd`, `crucible_grid.gd`, `crucible_swarm.gd`; why they are so:
[PLAN-crucible-trials.md](../PLAN-crucible-trials.md)). Both start when you stand on their plate, run three quickening rounds with the camera holding the whole hall, and never
lock the door. Any finish unseals the chest (Bronze a plain one, Silver and Gold the rich one, until you open it) and pays shards and gold by grade once a trip. Lost, you stand by the plate again.
- **Grid** (35 x 20 m, 7 x 5 tiles of 3 m): some tiles light, the rest hatch over red and fire; be on a lit one (a jump is no help). 5, 6 and 7 beats, dealt fresh each try, 2.1 s
  down to 1.45 s to move (x0.83 on Nightmare); a low laser bar every third beat in round 2 and every second in round 3 (from Very Hard in round 1 too). Then gather west and follow the lit band east to the main
  fuse. A mistake costs one of three fuses, never health; fuses left are the grade. No beat asks more than a walker at 5.1 m/s can do 0.4 s after seeing it. About 55 s.
  ![The Grid's second round, a bar crossing](../screenshots/s678-grid.png)
- **Swarm** (25 x 30 m, three lines of four tanks): a surge runs along each pipe. A tank struck while it glows takes its whole line with it; a dull one cracks, then breaks, frees a
  Splicerling and is **wasted**, as is any tank left until it hatches. Six wasted lose the try. Waves come out of the vents. Done inside 55 s (64 on Nightmare) the **brood-mother** (an Elite
  Voltoad x1.3) breaks out and twice drops a clutch to smash. Bronze: the rounds; Silver: her; Gold: her and nothing wasted. The best time is kept (`crucible_swarm`). Each wave and the mother pay once a trip, tanks never.
  ![The Swarm's third round](../screenshots/s678-swarm.png)
- A saved run keeps `grid_plates` / `swarm_trial` (finished), the grades and `_taken` (the chest). Play one by script: `tools/screenshot_crucible_trials.gd`.

**The alarm (step 411)** watches wings 1 and 3 (`CrucibleAlarm`, data in `Crucible.ALARMS`; the pips and clock are the Grounds' `LabAlarm`, rules in GDD 14):

| Wing | Raises it | Answers |
|---|---|---|
| Research Labs | a tripwire before lab `B`; once generator 1 runs, two more on the way back to the hall and the two Sentries it deploys | two alarm boxes: by lab `B`'s door, and on the way back between the two wires |
| Reactor | a tripwire behind the key door, one outside the lobby's north door, and a Sentry on watch before the Climb, its back to you | one alarm box just past the second wire (a shot reaches it from the lobby's door) |

Each wire can be jumped and each Sentry passed behind or killed. A lockdown shuts no door: the wing's sleeping laser gates cycle for its 20 s and a drop pod lands
one squad (`aw_skirmish`) on a corridor cell. Generator 1 wakes a silenced wing again if a box still stands.
Look: `render.sh screenshot_crucible out.png alarm <west|east>`.

**Patient Nine** (step 246, R3-15, `PatientNine`; GDD 08 table) waits alone in pen `F` (a placed Normal entry, the room's
level +2). Six specimen tanks stand on a ring 8.5 m out, each piped up to 4.6 m and in to a hub over the centre
(`Crucible._build_patient_pen`; tag `pn_tank`, never armed, apart from the Trial of the Swarm's tanks). Its loop: the
**pipe run** (the opening: a burst that misses leaves it stuck half out of a tank), the **pounce chain** (Shock puddles),
and below half health the **graft surge** (it drinks an unbroken tank to heal 10%; smash the tanks to deny it), while the
pen's two coolant vents wake (tag `pn_vents`). The pen's wall lasers and its two Elite gates came with step 664 ([18](18-bosses.md) "Patient Nine's pen"). Two phases, as fits a mini-boss. Clearing the pen drops the **Override Key**.
Before step 664 the bot's fight took about 38 s (one pipe run whose burst caught it, so no stuck window; one heal denied, its blows broke
the tank; toppled twice); the bot checks it fought in the pen and ran the pipes. Balance is R3-19's.

### The Dawn Sanctum (step 322, plan row R4-15)
Region 4's first sanctum (`DawnSanctum`, `scripts/world/dawn_sanctum.gd`; map and checks `tools/dawn_map.py`; DungeonDef `sun`,
records id `dawn_sanctum`; bot `check.sh --region skyreach --at sun`; unit test `tests/unit/test_dawn_sanctum.gd`). White stone,
gold seams and the R4-05 star-glass props (`SkyKit`) under region 4's night look (step 349, `WorldLook.NIGHT_*`). About 420 open cells, 15-20 minutes.
- **Route:** the glare corridor (a sunlit stretch with one shade pergola, taught alone) -> hall A (a Dawn Lion on watch) ->
  shrine 1 -> the sunbeam corridor (a sun-eye in the wall, one line across the way, taught alone) -> the Sun Hall B (the one
  ambush: glare with two shades, a beam down its length and two flares, all asleep until the doors slam) -> west to the mirror
  room C -> the sun gate g -> the south bank H -> the chasm (a 5 x 4 cell pit; the Starhook crosses it by three anchors) -> the
  north bank N and shrine 2 -> the court M. The exit goes east from the court through the lens room L to the portal alcove P.
- **Cast:** Skyrake, Aurorawing, Starshell Sentinel (wave 1, 7.0 points); Comet Toad, Prism Sentry, Starmote, Cloudmaw
  (wave 2, 8.0), a Starmote reinforcement from the floor. The Dawn Lion patrol is R4-09's.
- **Puzzle 1 (the sunbeam is the light):** before the Sunlens exists, the room's own sun-eye shoots south; two `MirrorPost`s
  (interact turns one 45-degree notch) must send it east then north onto a `SunDial`. The dial needs 0.6 s of live beam
  (`Tuning.LENS_DIAL_TIME`), so two cycles; solved it stays solved (`PuzzleSave`) and the sun gate opens. Presses needed: 2 and 3.
  The dial looks like a sundial (step 355): a round white-stone plate, twelve hour marks, a tall gnomon; while the beam rests
  on it the gnomon's shadow turns from its rest mark to the inlaid target diamond. Locking glows blue-white, lights the
  diamond and chimes; the room then plays one solved beat (`DawnSanctum.solved_beat`): light floods the room, a pillar of
  light rises over the walls at the opened gate, and a HUD line says where it is. The lens room's dial does the same.
- **The chasm:** the first hook chain: anchors at 7, 14 and 21 m (the last hangs over the north bank, so you drop onto floor);
  `Starhook.validate` passes it; a fall returns you to the south bank at the pit's usual cost.
- **Secrets:** Y by the start (an urn vault and a chest), X off the Sun Hall (the flare run).
- **The flare run** (step 672, `FlareRun`, `scripts/world/flare_run.gd`; why it is so: [PLAN-flare-run.md](../PLAN-flare-run.md)): a 70 m hall. Stand on the
  sun-plate and the dawn comes up in the doorway: a front of light follows at 4 m/s (you run 6) while you weave through five broken walls.
  Behind the front everything is a glare (the usual 1.5 s of heat, then a burn a second; shade cools). One pillar past each wall gives shade and falls
  2 s after you first shelter in it. A flare bursts in every gap on one beat (2.75 s on Normal), phased so that a runner who never stops finds
  each has just burst; six more fill the corners, none in a shade. Two mirrors hold the front 2.5 s, one turn each a run. Three burns of
  any kind and you are set down by the plate; everything stands again. The chest is sealed until a finish: plain, or the rich
  `hidden_chest` after a clean run (no burn), and a retry before you open it can still improve it. Time: Gold 13.5 s, Silver 18 s, else Bronze;
  10 / 20 / 40 shards and as much gold, once a trip (a better grade pays the difference). The best time sits in `laser_run_best` as
  `dawn_flare_run`. A clean line takes 11.6 s with a real stick. Test `test_flare_run.gd`; played and pictured by `tools/screenshot_flare_run.gd`.

  ![The flare run: the light behind its red bars, held back by a mirror; outlined shade past each pillar; a flare warning in the gap](../screenshots/s672-flare-run.png)
- **The Royal's court (empty):** a round 40 m sun-court inside the 9 x 9 cell room: four shade pillars on the diagonals
  (`court_pillars`, `court_shades`) and four turnable mirrors on the axes facing the middle (`court_posts`). R4-16 adds the fight.
- **The way out is a lens puzzle:** the Sunlens is won from the Solarch. The lens room is split by a wall; the east half holds a
  big sun-dial and the gate to the portal. The only gaps are a glass pane (shots pass, you do not) and the gate. Stand at the
  marked spot, aim up-right at the mirror (turn it twice) and the light bends back through the pane onto the dial: path 17 m of
  the lens' 18. Until R4-16 exists `DawnSanctum.debug_grant_sunlens()` stands in for the Solarch's fall (emits `lens_granted`,
  which `TestArena` turns into `progress.grant_tool(SUNLENS)`, and opens the portal); R4-16 calls the same function.
- **Wiring:** `TestArena.dungeon_key` picks which of a multi-dungeon region's dungeons to build (`RegionDef.dungeon_script_for`,
  `active_dungeon`); the field's door (R4-13) sets it. Titles, records id and level band follow the key.
- **Not done here:** the Solarch itself and the Sun seal (R4-16), the field door and portal entry (R4-13/14), Region 4's own
  dungeon event set (it borrows `aetherworks`), the map icons for mirrors and dials.

### Region 3 numbers (R3-20, after R3-19: no retune)
*Written at R3-20 from `main` after R3-19 (step 265) closed with no retune: the numbers are the shipped ones, Normal only measured; Hard is not.*

| | Value | Source |
|---|---|---|
| Level bonus | +8 on every mode (`AETHERWORKS_LEVEL_BONUS`) | `Tuning` |
| Grounds / Crucible bands, Normal | Lv 38-43 / 38-52 (base 30-35 / 30-44) | `AetherworksField` |
| Grounds first crossing | 8-11 min planned; not measured | plan |
| Patient Nine | HP 1,150 +100/level ×10 (`PN_HP_MULT`, step 374), pen level +2; bot fight ~42 s on the expected build | `slice_content.gd`, `tuning.gd` |
| Custodian | HP 1,350 +115/level; bot fight ~77 s | step 249 |
| Specimen Zero | the Matriarch's row (3,900 +250/level) by decision D12; Lv 52 on Normal against a Lv 55 player, 67 against 70 on Hard | step 258 |
| Clear time ranks | S 12:00, A 17:00, B 23:00, C 31:00 (provisional) | `Records.TIMES` |
| R3-19 (step 265, Normal, one run per build, no retune) | skilled-player damage share of max HP, field: random gear 703%, crit build 454%, tank build 86%; worst Crucible rooms 105-184% (generators 1 and 2, lab 2) on random gear, 61-134% on the crit build, against region 1's ~45-51% ambush baseline. Arrival: Hollow clear gives Lv 41-42. Hits to kill: Zero 143, Patient Nine 47, Custodian 142. Not measured: Hard, Chill jumps and lasers, repeats | `docs/region3/r3-19-balance.md` |
| Lockdown Siege | 7 waves (Hard 8), 91 walkers | GDD 19 |
| Perf | `aetherworks` 1,742 calls / 1.20M triangles, `crucible` 864 / 255k | docs/perf, step 268 |

### Region 4 balance pass (step 343, plan row R4-27)
*Normal. Bot runs: `balance_run.gd -- --region skyreach --at sun|moon|star|orrery` (the master 3x), `--region aetherworks --at boss|dungeon`
and the Skyreach field; `boss_hits.gd -- boss=<royal|sovereign> lv=55 [chips=N] [res0]`; `hits_table.gd`; `sovereign_run.gd`.*
Two changes. **`Tuning.LUNARCH_DMG_MULT` 1.2 (new)**: the Lunarch hit only 1.09x Zero's blow (its strength is Zero's x1.3, but Zero
carries `SZ_DMG_MULT` 1.2); now its tide ring costs 29% of the arriving player's HP (1.32x, beside the Solarch's and the Astrarch's 1.36x).
**`ZS_CONJ_MULT` 0.6 -> 0.55**: at the arrival level the master's tide + starfall pair reached 101% of a chipless Nightmare player's HP; now 92%.

| | Measured | Target / note |
|---|---|---|
| Arrival level | **at least Lv 50-51** after Zero (both XP runs were partial), chained from kill XP (`ENEMY_XP_PER_LEVEL x level x reward_mult`): Hollow clear 41-42 (R3-19), Grounds +84k XP, Crucible +103k, Zero +16.5k. The `skyreach_entry` fixture (Lv 54) is 3-4 high | plan: the band from this |
| Through the region | field +53k XP (a full route, 14/14), sanctums +31k / +40k / +30k with their Royals; the citadel's rooms are not measured (the `--at orrery` start is at the boss; its 39k is the kill): about Lv 52.5 after the field, 56 after the sanctums, **at least 56 at the master** (about 57 with the citadel's rooms) | |
| The band (unchanged, `SKYREACH_LEVEL_BONUS` 20) | Normal enemies stand at the floor: rooms 54-58, Royals 58 / 61 / 61, master 65. **Gap to the player at most: field +3.5, Sun +5.5, Moon/Star +6-7, master +8-9** (region 3: Zero always player +3) | not tuned, see "Still open" |
| Hits to kill, same player and weapon | non-swarm regulars **+24%** at the field floor, **+38%** at the citadel floor vs the Crucible's kinds; enemy STR **+16% / +30%** | +30% hits, +20% damage |
| Biggest blow, Normal, the Cindrel line (Fire 150, Water -50) at Lv 55 | Solarch 30%, Lunarch 29% (was 24%), Astrarch 30%, master 31% lance / 34% borrowed / pairs 31-36%; Zero's slam 22% | about 1.35x Zero |
| Gear check: biggest blow with 0 / 1 / 2 Beta resist chips (100 each) | Solarch 30 / 26 / 22%; Lunarch 29 / 22 / 18%; Astrarch 30 / 24 / 20%; master (a chip per element) 36 / 31 / 31% (the Neutral lance stays 31%). Hard: 51 / 43 / 37%, 47 / 36 / 30%, 49 / 39 / 33%, 55 / 48 / 48% | one sanctum chip each; three for the master |
| Bot fights (bot Lv 54-55; Royals one run, master three) | Zero 279 s, skilled 443%, 2 would-be KOs; Solarch 164 s, 296%, 2; Lunarch 179 s, 220%, 2 (was 194 s, 140%, 0); Astrarch 118 s, 75%, 0; **master 487-501 s, skilled 803-1240% (median 971%), 5-10 KOs** at an 11-level gap | the master is a wall (owner); the try counts were dropped in step 712 |
| The master at Zero's pace (`sovereign_run.gd`, Lv 51) | **11.8 min** (gems broken; 12.3 `gems=keep`, 12.2 `shield=45`, 14.5 at 160 HP/s); phases 4.3 / 4.5 / 3.0 min. Part A was 11.7. About 3x Zero on this model only; by the bot about 1.8x | about 3x Zero's 3-4 min |
| Mode ladder, the master's worst blow or pair (Cindrel line) | no chip: Normal 36%, Hard 55%, Very Hard 74%, Nightmare 92% (the tide + starfall pair at the arrival-mapped level; 101% before the cut); a chip per element: 31 / 48 / 65 / 81%, then the Neutral lance, which no chip cuts, is the biggest | no one-shot; enrage cap 1.4-2.0 by mode |

**Kept as it is (owner, 23 Dec 2026: region 4 stays this hard; don't ease it):** the master stands up to 8-9 levels over the arriving player, the Royals 5-7; one
`SKYREACH_LEVEL_BONUS` cannot fix both, and Normal at 54+ is what makes every Skyreach drop the mode's top grade (`SkyLoot`), so
the band (or `SkyreachField.CITADEL_BAND`, or a refreshed Lv 50-51 fixture) is the owner's call. By the bot the Royals are shorter
than Zero (Zero's Elite gates cost it time) and the Astrarch is light (one run: 118 s, no would-be KO). The master's room is +3,
not the plan's +5. The Skyreach field is heavy for the skilled player with the entry fixture's gear (field 371%, ambushes 452%,
5 would-be KOs; region 3's field was 454-703% on the crit and random kits). Under load (four bots on four cores) the field bot
once fell into the cloud sea 167 times and the `--at dungeon` Crucible run stalled at the lift; the field rerun alone passed 14/14.

### Royals and late regulars (step 360, owner's playtest)
| | Before | After |
|---|---|---|
| Royal kill, simulated (`royal_run.gd`): Lv 66 build, 3500 dps | 12-13 s | 45-55 s |
| 1000 dps / the bot's 330 dps | 48-55 s / 157-185 s | about 78-91 s / 244-291 s |
| Plain blow of a Skyreach regular, owner's Lv 66 build (HP 2330, DEF 650) | 0.5-1.1% | 1.3-3.1% |
| The same on the bare Lv 54 fixture (HP 922, DEF 280) | 2.4-5.5% | 6.6-15.4% |

Regular enemies' damage climbs from enemy level 44 to x2.8 at 54 and above, on every mode and in every region (`Tuning.regular_dmg`);
below 44 nothing moved. `tools/mob_hits.gd` prints the table. Bot runs (one each, bot Lv 54, at x2.2, before the
owner's raise to x2.8): Solarch 286 s, Lunarch 392 s, Astrarch 174 s, all checks passed. **Still open:** the skilled player of the model in the
fixture's thin gear takes ~970% of max HP in a Royal's fight (4-10 would-be KOs; step 343: 75-296%, 0-2), so an under-geared arrival meets a wall. The Royals' rules: GDD 18 "The Royals' pressure".

### The Skyreach Isles (step 321, plan row R4-13; the portal entry step 332, R4-14)
Region 4's field (`SkyreachField`, map from `tools/skyreach_map.py`, bot `check.sh --region skyreach`). Isles in a cloud sea: the arrival isle (portal home, landing stone), the hub (waystone, the citadel's gate and the great orrery), the **Starhook trial** to the west (altar, zip, chain, pull, a guard pack; its flag opens the sanctum doors), and three spokes, each a launch isle on foot plus a Starhook chain to a sanctum isle and its `DungeonDoor`. Dawn opens first; the Moon and Star bridges lie under veils of shadow that only the Sunlens fades. Four side isles hold secrets (two need the Sunlens). The four shut gates (trial gate, both veils, the glasshouse thornglass) stand 5 m tall with a **ward**, a curtain across the open sky 15 m to each side, so none can be jumped round over the low rails; it goes when the gate opens (step 379, `SkyreachField._ward`). No tree stands within 2 m of a hook line. One cloud-gap hazard covers the sea: a fall returns you to your last ground for 8% max HP (plan D10). The portal lists the region after the Crucible's clear, and the citadel's door (glyph `O`, on the hub's north rim under the orrery, on foot; step 358) holds all three Royal seals. Field level band 54-58 on Normal (`SKYREACH_LEVEL_BONUS`; GDD 09 "Region 4 balance pass" below).

**The citadel's gate (step 673).** An upright ring of star-stone round a tall door on the hub's north rim (`CitadelGate`), with the great orrery behind it (`SkyOrrery`). Three empty sockets on its crown, each in its seal's own shape (rayed Sun left, four-point Star on top, crescent Moon right), and three rings in the ground before it: a seal you win fills its socket and lights its ring, and the shut door says how many you have. Open, the leaves stand back, a stair of light climbs from the threshold to the orrery and its rings turn as one upright dial.
- **The opening:** back on the isles with all three seals, in any order, its film plays once a save ([21](21-polish.md)); the flag is `citadel_opened`. An old save that already holds them gets it on its next visit. Until then the gate stands shut, the citadel has no emblem on the map and the goal line says to bring the seals to the hub; after it the citadel is pinned on the map and the minimap's edge, uncovered or not, and the line says "Enter the Orrery Citadel".
- **The camera** draws back and sinks as you come within 19 m of the gate (`CameraRig.vista`): from the usual height nothing over about 4.5 m is on the screen.
- Look: `render.sh screenshot_field sky_citadel|sky_citadel_open out.png` (two seals; open). The whole chain in the running game: `render.sh citadel_visit [still.png]` prints PASS or FAIL lines.

![The gate with two seals, and open](../screenshots/s673-citadel-gate.jpg)

### The Starfall Sanctum (step 324, plan row R4-19)
The Star Royal's dungeon (`StarfallSanctum`, `tools/starfall_map.py`, test `test_starfall_sanctum.gd`, bot `check.sh --region skyreach --at star`). Star hazards (falling stars, constellation lines, cloud gaps, updrafts; GDD 14) taught one at a time, then combined; a crater corridor where burning stars fall; Sunlens thornglass; the **constellation board** (five hooks in the mural's order) opens the gate to the Astrarch's court. Step 532: a wrong star costs one step, not all; solving it plays the solved beat (light, a pillar at the gate, a line; the Citadel's board too); a mural on the first islet teaches the crater hook. Its fall gives the Star seal (GDD 18).

### The Moonwell Sanctum (step 323, plan row R4-17)
Region 4's Moon sanctum (`MoonwellSanctum`, map and reach check in `tools/moonwell_map.py`, unit test `test_moonwell_sanctum.gd`,
bot `check.sh --region skyreach --at moon`). 31 x 57 cells over a cloud sea; bridges (`b`) and the veil chasm (`v`) have **no floor**
(`DungeonBase.gap_marks`): the Moon hazard is the surface and a fall returns you to the ledge for 8%.
South to north: a gravity well alone → the hall (one ambush, three waves, a well in each corner) → west secret nook, east a lone
moonlight bridge to a chest room → a tide ring alone → shrine q and the event spot → low gravity alone → **the Phase Span**: a
span, the plate ledge (low gravity combined; the **moon-phase plate** turns every bridge half a cycle, `MoonPlate`; secret V →
room m), a span, anchors on both rims → **the Veil Chasm** (20 m, no floor): the middle star anchor is hidden until the **Sunlens**
beam rests on it, then the Starhook chains three anchors across → shrine z → the entrance bridge → the **Royal arena**, EMPTY until
R4-18: five isles (centre L 5x5, N, S, W, R 3x3) joined by 2-cell fading bridges with star anchors on the rims.
Step 532: a mural on the chasm's ledge and a thread of star-dust point at the sleeping middle anchor (the Citadel's veil chasm has the thread);
the plate's mural stands beside the plate, and the plate's prompt says what it does.
Hook sizing is unit-tested (`Starhook.validate` on every chain: gaps <= 14 m, <= 5 anchors; the two visible chasm anchors are 20 m
apart so the lens is required). The bot owns both tools by grant at the moon start (the shared entry fixture has none).
Rough: the arena's isles are walled rooms joined by tunnel-like bridges (the map's wall rule); R4-18 may restyle its rims.

### The Orrery Citadel (step 333, plan row R4-21)
The end of region 4 (`OrreryCitadel`, map and checks `tools/citadel_map.py`, test `test_orrery_citadel.gd`, bot `check.sh --region skyreach --at citadel`).
Entered through the field's citadel door, which holds all three Royal seals. ~30 min, one spine north:
- **Sun wing:** a glare corridor alone, the Sun hall (glare, beam and flares together, asleep until sealed), a mirror room whose sun-eye, two mirrors and dial open the sun gate, thornglass (Sunlens), then a hook chain across the chasm.
- **Moon wing:** a well and a tide ring alone, the Moon hall (both together), a fading span walked in its window, then the veil chasm: the Sunlens shows its middle anchor, the Starhook crosses.
- **Star wing:** falling stars and low lines alone, the hex hall, the constellation board (five hooks in the mural's order) and its gate.
- **The crown hall:** all three sets at once, three waves; its fall opens the **orrery door**. Beyond it a shrine and the **orrery waystone** (plan D11): attuning it (saved flag `orrery_stone`) makes the next entry start beside the shrine with the door open, and a knock-out sends you back to that shrine.
- Three secret walls (urn vault, Moon reward room, Star vault), one event spot, three shrines, a Dawn Lion patrol. Both tools are needed on the route.
- **The arena contract (R4-22 reads these):** the room `O` is a 13 x 13 cell square: a pale dais, the three inlaid ring bands (step 339) and the Sovereign's ambush room. `OrreryCitadel.arena_center()` is its middle; `ARENA_RADIUS` 30 m is the walkable disc, `DAIS_RADIUS` 7, the rings' bands are centred on `RING_RADII` [12, 17, 22] and `RING_WIDTH` 3 (Sun, Moon, Star, inside out), and phase 3's floating isles stand between `ISLE_EDGE` 26 and `ARENA_RADIUS` over the cloud sea. `open_portal()` and `in_boss_arena()` exist; R4-22 adds its own ambush room on `O`.
- **Phase 3's isles (step 342, R4-23; amends the line above):** the band `ISLE_EDGE`..`ARENA_RADIUS` holds the **door ledge** (the isle that runs on to the door and the portal); the fight needs isles further in too, so `OrreryCitadel.ISLES` is five discs round `arena_center()`: the dais (radius 7.5), the Sun, Moon and Star isles (4.5, 18 m out to the south, west and east: 6 m from the dais, too far to jump) and the door ledge (4.5 at 29.5 m south). `SPANS`: four moonlight bridges (MoonHazard BRIDGE, 3 m wide, offset cycles), dais to each Royal isle and Sun isle to the ledge. `HOOKS`: eight rim star anchors, one at each end of every span (7-8 m hooks, inside `HOOK_RANGE`). `SUN_MIRROR` on the Sun isle with `LENS_SPOT`/`LENS_AIM`: the one way to bounce sunlight onto the crown (16 m of beam, inside `LENS_RANGE`). `shatter()` drops room O's floor strips (collision at once, a 2 s sink) and raises all of it with a cloud sea under; `mend()` puts the floor back when the Sovereign falls or the fight resets. Shot: `docs/art/orrery_phase3.png`.

### Second floors (step 427, [PLAN-knellborn](../PLAN-knellborn.md))
From **Hard** up, a dungeon's boss leaves a stair open beside its portal (`UnderTrip`, `UnderStair`). "Yes" writes the dungeon's
clear, sweeps up what lies in it, and builds the floor below in its place, on the same mode and at the same entry level. Built so far: **the Sunken Belfry** under the Drowned Spire, **the Wether Barrow** under Blightroot Hollow (step 434), **the Strike Floor** under the Crucible (step 438) and **the Nadir** under the Orrery Citadel (step 445).
- **Shared by all of them (`UnderFloor`):** enemies stand `KB_FLOOR_LEVELS` (3) over the floor above and an Elite leads each room's last wave; three puzzles, each ending at a **chime**;
  three chimes, in any order, open the great door; a shrine at the foot of the stair and one behind the door; two secrets; a **Knellborn** alone in its hall (GDD 18). The Gate Disk won't
  open; the way out leads to camp and ends the run. Its own record and best time. It is `RegionDef.lower` (key `below`), not one of the region's `dungeons`.
- **Overload and Distorted runs go down too (step 452):** the stair takes the run's level, or its modifiers and curses, with it (`UnderTrip.go_down`, `Distortion.for_floor`) and says so first.
  The floor keeps its own Overload best and caches (three more guaranteed Mythics per floor, at levels 5, 10 and 15), and its own Distorted best; it can't be armed by itself, the stair is the way. Down there Restless halls becomes Shuffled halls (no event spots),
  Borrowed floor lays what the short passages can't hold in the hub (`UnderFloor._mix_ground`), and the Bell Rope's own hazards neither quicken nor spread, as it is a timed run. Roused boss and
  Borrowed fury work on a Knellborn (GDD 18). The Orrery Citadel can't be Distorted, so neither can the Nadir. Check: `tools/under_modes.gd -- region=<key>`.
- **The Sunken Belfry** (`SunkenBelfry`, map and reach check `tools/belfry_map.py`): slate laid in herringbone, bronze inlay, hung and fallen bells.
  - **The Peal:** four bells of four sizes and notes play a phrase of 3, then 4, then 5; strike it back. A wrong bell sends a low ring to jump, and the phrase plays again. New every run.
  - **The Tide Locks:** isles in a flooded hall. Round bronze floats stand at high tide, square stone ones at low; four of the isles have a wheel that turns it. What is under leaves its outline
    on the water. The short way only reaches a chest. A fall puts you on the last isle.
    ![The Tide Locks at high tide](../art/belfry_locks.png)
  - **The Bell Rope:** opens a grille for 20 s, past a run of shock panels and geysers. Too late: walk back and pull again.
- **The Wether Barrow** (`WetherBarrow`, map and reach check `tools/barrow_map.py`): drystone under turf, standing stones, cup-and-ring carvings, hurdles, rams' skulls, roots through
  the roof. The Hollow's toxic pools, root snares and spores, together from the start.
  - **The Lost Flock:** when the yard is won six ghost lambs wake and run from you. Get behind them and drive them into the fold; closer than 2.3 m they bolt past you. They slip out of corners
    by themselves and one that is in stays in. They are not enemies.
    ![Driving the lost flock](../art/barrow_flock.png)
  - **The Grave Lanterns:** three stretches of hollow slabs. Light a lantern and a ghost lamb runs the safe way once, its slabs glowing behind it for 2-3 s; the third comes from the far side. A
    wrong slab hisses for 0.45 s, then bursts (`KB_HOLLOW_SLAB` of max HP, Poison). Light it again as often as you like. New every run.
  - **The Rootways:** turn the root stumps so the sap from the tap washes both galls and reaches the bell. The sap runs live, 1.5 s a stump, and you may still turn those ahead of it. Spilt sap is a toxic
    pool and three Leechlings (worth nothing); the stumps stay as you left them. Never starts solved.
  - Each of the three is framed whole by the camera while it is live (`puzzle_frame`).
- **The Strike Floor** (`StrikeFloor`, map and reach check `tools/strike_map.py`): the works that cast and struck the Crucible's bells: riveted deck, rust and copper, porcelain insulators, worklamps. The
  Crucible's lasers, belts and shock floors, together from the start.
  - **The Test Circuit** (`StrikeCircuit`): fifteen turntables of copper bar. Turn them a quarter at a time until the dynamo's current reaches the bell and both fuses at once: one line must fork. The current shows
    at once where it runs; only a live end that meets nothing arcs, over and over (a red circle first). Any wiring that feeds all three counts. New every run, never starts solved.
    ![The Circuit half joined](../art/strike_circuit.png)
  - **The Proving Belts** (`ProvingBelts`): three prisms ride to and fro on belts. A belt's brake lets it run on to the next marked station and holds it there; a blow or a hand turns the prism. Lead the lamp's
    beam over them to the eye and hold it for a second. It lies low, red before it burns (`KB_PROVING_BEAM`): jump it.
  - **The Hammer Line** (`HammerLine`): 70 m of drop hammers in two lanes, off one beat that never changes: columns by turns, then a wave, then both lanes together. A bed fills red before the head comes down; the iron
    between is safe. A blow costs `KB_DROP_HAMMER` of max HP and throws you back to the last safe plate. The chime at the far end stops it.
- **The Nadir** (`Nadir`, map and reach check `tools/nadir_map.py`): the observatory hung under the Orrery, open to the starry deep: night stone with a silver sky chart let into it, oak and brass, armillaries,
  star globes, telescopes that look down. The Citadel's sun flares, moonwells and falling stars, together from the start. Neither the Starhook nor the Sunlens is needed.
  - **The Unseen Bridge** (`UnseenBridge`): three stretches of glass you can't see over a drop. Ring the bell on a ledge and its echo lights each slab as it passes, for 2-3 s; the second runs quicker, and the
    third comes back **folded**: what it shows is the way mirrored over a silver line. The slab under your feet always shows. A fall costs `KB_NADIR_FALL` of max HP and puts you on the last ledge. Ring as often as
    you like. New every run; the landing marker gives nothing away.
    ![The folded stretch: the echo shows the way mirrored over the silver line](../art/nadir_bridge.png)
  - **The Three Rings** (`ThreeRings`): bring the lenses of three great rings north of the star-lamp, so its light runs clean through to the gate. Each lever turns two rings by a sixth, and wears their two metals.
    Four to eight pulls from any start, never solved at the start. A low comet runs each ring's track: jump it (`KB_RING_COMET`).
  - **The Eclipse Walk** (`EclipseWalk`): 70 m under a star that burns what its light falls on. Small moons cross it; walk in their shade (blue-rimmed). Shades that drift, shades that weave, then shades that stand
    and answer one another. Out of it you have 0.45 s, then `KB_STARBURN` of max HP every 0.45 s and Burn. One clock that never changes; the chime at the far end puts the star out.
    ![In the shade on the Eclipse Walk](../art/nadir_eclipse.png)
- **Bot:** `check.sh --region saltmere --at below`, `--region gloamfen --at below`, `--region aetherworks --at below`, `--region skyreach --at below` (`tests/smoke_under.gd`, one phase for every floor: a floor's `route()` says what to do). About 7 minutes.

### Dungeon events (steps 134, 244, 514)
The dungeon twin of the field events: `e` event spots in a `TileLayout` map (3x3 cells or more, so a ring of props fits),
**up to 4 events a run**, never on a spot the route doubles back through (`backtrack_cells`), so clear times stay
comparable. Hosted by `DungeonEvents` (a node `DungeonBase._build_events` adds when the dungeon names an `event_set`:
`build(layout)` rolls, `advance(delta)` starts, ticks and pays; `forced_events` picks the kinds one per spot in reading
order for tests and the bot). Each event's `set_up`, `fire` and `pay` run once (`ev.calls`); every clock runs through
`advance`. Rewards scale by mode (`Tuning.DEVENT_REWARD_MULT`); numbers: `Tuning` "Dungeon events", `WanderEvents` consts.

**No event is locked to a difficulty.** Hard and up only add an Elite of the dungeon's own to the fight events, one more
swap to the stumps and bigger rewards.

| Dungeon | `event_set` | Spots (rolled) | Pool |
|---|---|---|---|
| Drowned Spire | `saltmere` | 3 (3) | the shared six, rising tide (a live grating), hermit |
| Blightroot Hollow | `gloamfen` | 6 (4) | its own six, the shared six |
| The Crucible | `aetherworks` | 6 (4) | its own six (`CrucibleEvents`), the shared six |
| Dawn, Starfall / Moonwell / Orrery Citadel | `skyreach` | 4 (4) / 3 (3) / 5 (4) | the shared six, hermit |

**The memory** (`EventStage.remember`, on in the real game only): the kinds the last two runs or trips showed come up last,
so back-to-back runs differ. Kept for the sitting, never saved. The fields use it too.

The shared six (`WanderEvents`), met in every dungeon; who they let loose comes from `WanderEvents.FOES`:

| Event | What you do | Reward |
|---|---|---|
| **Runaway hoard** | the field's `HoardRunner` through broken floor: hit the chest as it surfaces, three times | 15 shards and 15 gold a hit; the chest |
| **Falling lights** | 14 fall: catch them in blue rings under a pillar of light, keep off the red closing ones (every third) | 6 shards each; a chest for 6 |
| **Wager flame** | each wave you beat raises the pot (30/75/140 shards, 25/60/110 gold): take it or feed the fire; the third brings an Elite | the pot; a hidden chest after all three |
| **Bargain stone** | one offering: 35% of your health now, a limp until you leave (-15% move), or 80 gold | a chest, a hidden chest, or 110 shards |
| **The hungry skull** | stand in its mouth to pull three jewels (1.25 s each, two an opening); the ring turns red for a second before it snaps (22% of max HP) | 25 shards each, then a chest |
| **Bound champion** | an Elite in three chains: each post you break pays and wakes it stronger; it tears free 9 s after the last one, or when hurt | 25 shards a chain; a chest, a hidden one for all three |

The Hollow's own (the lab's six are the same kinds in lab dress plus the racks and the overclocked Sentry, `CrucibleEvents`):

| Event | What happens (telegraph) | Reward |
|---|---|---|
| **Hatching clutch** | 3 egg clusters pulse (`EggCluster`); smash all within 20 s or the Leechlings hatch as a swarm | shards; a chest if none hatched |
| **Rot bloom** | a giant fungus opens; hold its blue ring 25 s (it fills): red closing circles mark each spore pulse 1.6 s before it bursts, two waves | shards |
| **Cocooned delver** | a pack guards someone wound in roots; clear them, then cut them free (they step out and cheer) | 2 Cure disks, gold, a line of lore |
| **Rising tide** | the floor's exact square turns red for 2.5 s, then a pool for 30 s and a wave; three crates put you above it (`FloorHazard.safe_above`) | a chest on the top crate |
| **Stump circle** | a shell game: the gold shows under one of three stumps, they trade places faster and faster (5 swaps, one more a mode), and you pick | the cache; a Hollowstump if you pick its stump |
| **Mycel hermit** | a trader under a grown cap among glowcaps: Cure disks and Dark/venom chips at `DEVENT_HERMIT_DISCOUNT` (half) | the shop; the first purchase marks the event done |

Gallery: `tools/sh/render.sh event_gallery out.png <kind> [start|live] [saltmere|gloamfen|aetherworks|skyreach]` (any
kind above, stood in the Spire's room C). Unit tests: `tests/unit/test_dungeon_events.gd`. Nothing is saved: events
are rolled per run, so old saves are unaffected.

![Skull, bound champion, wager flame, falling lights, bargain stone, stump circle](../screenshots/s514-dungeon-events.png)

### Hidden-room events (planned, Dec 2026; HR-0 built, step 264; HR-1 built, step 266; HR-3 built, step 270; HR-4 built, step 271; HR-5 built, step 272; in every dungeon, step 534)
A second layer on top of the `e` alcove events: **side rooms that are walled off on most runs** and open only when their
event rolls. On the map they are a new cell letter (a free one in `TileLayout`) behind a plain wall; unrolled, the wall
stays solid and the room never shows on the minimap. Rolled, the opening is telegraphed (rumble, dust, a crack of light,
about 1.5 s) before the wall crumbles, slides or tears, and the room's cells uncover only as you walk in
(`Minimap.reveal_around`). Rolling and running reuse `DungeonEvents` (`roll`, `set_up`, `fire`, `tick`, `pay`, `forced_events`),
with **1-2 hidden rooms a run** from a per-region kind list like `kinds_for`. Never on a backtrack spot; nothing saved;
rewards scale by `DEVENT_REWARD_MULT`; every hurt has a red warning first, blue marks safe ground. Lasting effects reuse the
Distortion's lasting-status path (`lasting_weaken`): shown as a trait on the HUD, cleared when you leave the dungeon.

| Event | What happens (telegraph) | Fail / cost | Reward |
|---|---|---|---|
| **Cave-in vault** | a tremor opens a collapsed treasury with 3-5 chests. The first chest opened starts the collapse: red shadow circles mark each falling rock about 1 s before it lands, and the entrance narrows over ~25 s (rubble piles visibly growing, a deepening rumble) | **Crushed**: still inside when it seals, or hit by the final big fall (a wide red circle over the room's centre, held 2 s): you are dug out at the entrance with an **Injury** for the rest of the dungeon (-15% move speed and a limp; no cure, disk or shrine clears it; a HUD trait). Unopened chests are lost | the chests you opened; greed against an injury |
| **Beast's den** | growls, claw marks and bones in the wall before it tears open. One named Elite of a regular kind in its own arena: a breakable part and one telegraphed special, GDD 18 in miniature, no adds. **The arena fights too**, from the dungeon's own hazard set (Gloamfen: spore vents and a rising rot pool; Crucible: shock coils and a sweeping arc beam; Spire: geysers and a rising tide; Skyreach: falling stars and a starfire pool), on a steady cycle that speeds up at half health, and the Elite's special triggers a hazard burst. The hazards hurt the Elite as well, so baiting its charge into a live vent is the play | leaving resets its health; if you run it follows you out on foot (`Enemy._begin_travel`) | gear one tier up; breaking the part drops a trophy material |
| **Rift pocket** | a rift tears in the wall: blue edges, a hum. Behind it a short jump course over a drop (skill `jump-course`, `validate()` clean). The rift shrinks over ~40 s, its edge turning from blue to red in the last 10 s, and platforms crumble one by one behind you (each shakes 0.8 s first) | falling sets you back at the start (`snap_visual()`); the rift closing pushes you out empty-handed | a relic or rare chest on the far platform |
| **Mimic hoard** | a vault door slides open on 6-8 chests; 2-3 are mimics, each with one subtle tell (the lid rises and falls as it breathes, drool at the seam, a lock with no glint) | a mimic you open lunges with a visible wind-up, then fights | the real chests; a mimic killed *before* it wakes drops double |
| **Sinking sands** | a sandfall pours from a split wall into a room of pale quicksand with a raised treasure plinth in the middle and a few stone stepping slabs (some crack and drop after you stand on them, with a shake and dust first). Quicksand is a zone like the mire, but **you sink**: a sink meter fills while you stand still or move slowly in it (sand rising up the model, a muffled heartbeat), and jumping or keeping moving bleeds it off. Burrowing enemies surface from the sand with a ripple-and-mound tell. Later in the event the sand starts to swirl toward a central vortex (a slow inward pull, a red spiral ring at its lip) | full meter: you are dragged under and spat out at the entrance with **Sand-choked** (-10% attack speed) for the rest of the dungeon, plinth unclaimed | the plinth chest; a material for the region's set |

Build steps (one per session, each its own step number; tests in `tests/unit/test_dungeon_events.gd`, gallery views in
`tools/event_gallery.gd`):
- **HR-0** the hidden-room mechanism: the map letter, the sealed wall and its opening tell, rolling 1-2 a run, minimap
  reveal, the lasting-injury helper (one entry per effect, cleared on leaving), a test that unrolled rooms stay sealed.
  Put the rooms in Blightroot Hollow first. **Built (step 264):** glyph `?` (`TileLayout.SEALED`; each cluster is one
  room meeting the floor through one cell edge, `TileLayout.sealed_rooms()`); `DungeonBase._seal_rooms` puts a plain
  `SealedWall` (no cracks, no hint, not breakable), a roof and hidden map shapes on every one; `DungeonEvents` rolls
  `Tuning.SEALED_PER_RUN` (1-2) from its own seeded rng (`forced_events` entries past the `e` spots pick them), opens a
  rolled one when a player stands in front of it (`Tuning.SEALED_TELL` 1.5 s: rumble, dust, a crack of light) and keeps
  them out of the minimap's event marks; `DungeonEventKit.SEALED_KINDS` holds one placeholder (`cache`, a chest).
  Injuries: `StatusEffects.add_lasting(id)` from `Tuning.LASTING_INJURIES` (`injury` -15% move, `sand_choked` -10%
  attack speed), a HUD trait (`st_injury`), cleared by `PlayerController.in_dungeon = false`. The Hollow has two, off
  the alcoves at (33,13) and (16,32). Gallery: `render.sh event_gallery out.png sealed [start|tell|open]`.
- **HR-1** Cave-in vault. **Built (step 266):** `CaveInVault` (`scripts/world/cave_in_vault.gd`), kind `vault`; it
  replaced the `cache` placeholder in `SEALED_KINDS` (`cache` still opens when forced, for HR-0's test and gallery). The
  room holds `Tuning.VAULT_CHESTS` (3-5) chests over its cells, never the neck; each lid pays `VAULT_CHEST_SHARDS`/`GOLD`
  scaled by `DEVENT_REWARD_MULT`, and the first starts the collapse. A rock every `VAULT_ROCK_EVERY` 1.5 s (half aimed at a
  player inside) on a red closing circle for `VAULT_ROCK_WARN` 1 s, 10% of max HP on landing (`FloorHazard.share_mult`);
  two rubble piles creep in from the mouth's sides over `VAULT_COLLAPSE` 25 s (no collision while growing), a rumble
  every 5 s, each one lower and louder; at 23 s a wide red circle (`VAULT_FINAL_RADIUS` 6 m, held 2 s) lands as the room
  seals and a body plugs the mouth. Hit by it or anywhere in the room's cells (neck included) then: moved to the front
  cell (`snap_visual()`), `add_lasting(&"injury")`, unopened chests lost (hidden, disabled). Left in time: nothing.
  All on `DungeonEvents.advance` (`DungeonEventKit.tick_sealed`). Sounds: `vault_rock_warn`, `vault_rock_fall`,
  `vault_rumble`, `vault_seal`. Gallery: `render.sh event_gallery out.png sealed vault [start|tell|open|collapse]`.
- **HR-2** Mimic hoard. **Built (step 267):** `MimicHoard` (`scripts/world/mimic_hoard.gd`), kind `hoard`, in `SEALED_KINDS`.
  `Tuning.HOARD_CHESTS` (6-8) chests on a 2 x 2 grid per room cell (never the neck, 2.5 m apart), `HOARD_MIMICS` (2-3) of
  them mimics of the dungeon's `mimic_kind` (`DungeonEvents.mimic_kind`, set by `DungeonBase`): a `SpawnStyle.lurk`
  "unfold" in its existing "chest" disguise (the urn mimic's unfold), its own clock stopped (`set_process(false)`) and
  stepped by `DungeonEvents.advance`, so it neither breathes nor wakes as you walk past. Each mimic rolls ONE tell:
  `breath` (the lid lifts and settles, a faint `mimic_breath`), `drool` (a strand at the side seam, a drip, a small pool
  beside it) or `dull` (its lock never glints; every real chest's lock, and every other mimic's, flashes star gold every
  `HOARD_GLINT_EVERY` 2.4 s). Opened (`MimicLid`: a chest's prompt, map mark and body), it unfolds over a red closing
  circle held until it can act (the unfold plus its punish window), then fights. Struck first (melee through the
  SpawnStyle in "breakables"; rounds, spells and blasts through `MimicLid` in `ShotBreak.GROUP`) it wakes at once,
  reeling `SpawnStyle.STRUCK_PUNISH`; slain while still emerging (never awake) it pays `HOARD_ASLEEP_MULT` x2 of
  `HOARD_MIMIC_SHARDS`/`GOLD`; awake kills pay x1; real chests pay `HOARD_CHEST_SHARDS`/`GOLD` on top of their loot roll,
  all scaled by `DEVENT_REWARD_MULT`. Done (`room.done`) when every chest is opened or killed. No shared enemy code changed.
  Gallery: `render.sh event_gallery out.png sealed hoard [start|open|wake]` (start/open inside, the tells caught mid-move;
  the view ticks only the hoard, since stepping every event there crashed the Vulkan renderer now and then).
  **HR-3** Sinking sands. **Built (step 270):** `SinkingSands` (`scripts/world/sinking_sands.gd`), kind `sands`, in
  `SEALED_KINDS`. The quicksand zone and its sink meter are `FloorHazard.Kind.SAND` (GDD 14): one per room cell but the
  neck, ticked by `DungeonEvents.advance`. The meter fills in `SAND_SINK_TIME` 4 s while you move under `SAND_MOVE_SPEED`
  and bleeds while you move on, jump or stand on a slab; full: spat out at the entrance, `add_lasting(&"sand_choked")`,
  plinth unclaimed (try again). A plinth in the cell farthest from the neck holds a `hidden_chest` (extra roll = the
  region material) plus `SAND_PLINTH_SHARDS`/`GOLD`. One slab per other cell; `SAND_SLAB_CRUMBLE` 40% are cracked (darker),
  never the first: stood on they shake 0.8 s with dust, drop, and rise after 8 s. Two Siltmaws (`SAND_BURROWERS`) surface
  every 14 s after the first step in, each after a 1.6 s ripple, growing mound and red circle. At 22 s a vortex pulls
  (`SAND_PULL`) toward the plinth with a red ring at its lip. Sounds: `sand_pour`, `sand_heartbeat`, `sand_drag`,
  `slab_crack`, `sand_ripple`. Gallery: `render.sh event_gallery out.png sealed sands [start|tell|open|sink]`.
  **HR-4** Rift pocket. **Built (step 271):** `RiftPocket` (`scripts/world/rift_pocket.gd`), kind `rift`, in `SEALED_KINDS`.
  The course (`RiftPocket.PADS`, six static pads, one idea in four beats, 3.2 m longest gap, climbs to a high ledge) is built in
  the room's own frame (`to_world`, any of the four facings) over the 3 x 3 body of the room (both Hollow rooms), pool to the
  walls, a ramp from the neck; `validate()` and `shape_issues()` are clean (tested facing every way). The clock starts when
  someone steps past the neck (`Tuning.RIFT_TIME` 40 s): two glowing edges at the mouth close in and turn blue to red over the
  last `RIFT_RED` 10 s (a tick a second, a wobble), and the pad you left shakes `RIFT_PAD_WARN` 0.8 s then drops once you land
  on the next. A fall returns you to the start pad (`JumpCourse.safe_fixed`, signal `fell`) and the pads rise again. The
  `hidden_chest` on the far ledge pays too (`RIFT_SHARDS`/`GOLD` x `DEVENT_REWARD_MULT`) and pulls everyone home after
  `RIFT_EXIT` 1.5 s; when the clock runs out, whoever is inside is set down at the wall, the chest is lost and a plug seals the
  mouth. Sounds `rift_hum`, `rift_tick`, `rift_close`. Gallery: `render.sh event_gallery out.png sealed rift [open|closing]`. **HR-5** Beast's den (skill `enemy-kind` for the Elite's special).
  **HR-5 built (step 272):** `BeastsDen` (`scripts/world/beasts_den.gd`), kind `den`, in `SEALED_KINDS`. One named
  Elite of the set's regular kind (`BeastsDen.ELITES`: Gloamfen's Gloomtoad, titled Den-mother; no adds) with a
  breakable sac (`BeastPart`, `Tuning.DEN_PART_HITS` 3 blows): broken it leaves the Elite Numb for good, stops the
  special's vent burst and pays a `den_trophy` material. The arena fights from the Hollow's own set: `DEN_VENTS` 3 spore
  vents (red closing circle `DEN_VENT_WARN` 1.2 s, then a burst, 10% max HP) and a rot pool rising from the back wall in
  steps (each warned by a red ring, `DEN_POOL_DPS` 3%/s inside); both hurt the Elite too (`DEN_ELITE_SHARE`). The cycle
  runs `DEN_FAST` 1.6x at half health; the Elite's special (rising edge on its SPECIAL state) sets every vent off at once.
  Leaving: the kind's own leash resets its health. Kill: `super_elite` drop table (one tier up). The other
  dungeons' dens came with their rooms (below). Gallery:
  `render.sh event_gallery out.png sealed den [open]`.
- **In every dungeon (step 534).** Each of the other six has its own sealed rooms, on the walked corridors so you pass their
  walls (the Hollow's two stay off its alcoves). Front cells: Spire (19,18) (24,26), Crucible (18,41) (25,17), Dawn (15,23)
  (30,27), Moonwell (8,46) (22,46), Starfall (18,23) (42,12), Orrery (23,106) (30,65) (22,73). All five kinds roll in all of
  them, still 1-2 rooms a run on any difficulty, and the roll remembers this session's last `Tuning.SEALED_MEMORY` 3 kinds
  (`EventStage.fresh_first`, place "sealed"), so quicksand and the rest take turns. `DungeonEvents.open_at` treats a shut
  room as rock and `settle` keeps an open room's foes in it.
  - Dens (`BeastsDen.STYLES`): Spire, a Rustcarapace "Tide-mother", geysers that throw you and a tide that slows
    (`DEN_TIDE_SLOW`); Crucible, a Voltoad "Coil-mother", shock coils and an arc beam from a corner pylon in place of the
    pool (`DEN_BEAM_*`: a red line for 1.2 s, then a 90 degree turn in 3 s, once a sweep, jump it or run ahead of it);
    Skyreach, a Comet Toad "Star-mother", stars that fall where you stand and a rising starfire pool.
  - Quicksand (`SinkingSands.LOOKS`): wet sea sand (Spire), rust filings with Splicerlings (Crucible), stardust with
    Cloudmaws (Skyreach). Its surface is `quicksand.gdshader` (ridges, wet hollows, a whirl that winds up with the vortex)
    and the slabs `sand_slab.gdshader` (worn stone; the cracked ones show their cracks).
  - Rift pads are lily pads in the Hollow, cut stone elsewhere. The den's sac is a beating cluster in a dark cuff.
  - Gallery: a dungeon after the state, `sealed den open crucible` (spire|hollow|crucible|sun|moon|star|citadel).
- Then: a balance check on the injury effects (`balance-pass`).

### The look (step 13)
The Spire is dressed rather than grey boxes, by `DungeonDressing` (`scripts/world/dungeon_dressing.gd`). It reads the same text map, so any future dungeon gets the same treatment by passing its own theme: a dictionary of colours and prop choices (`DrownedSpire.DRESSING`).

- **Surfaces** (shaders in `scripts/visuals/shaders/`, laid out in world space so pieces line up):
  - **Floors:** staggered flagstones with soft grout, cracks, moss patches and glossy wet spots. Kept low-contrast so telegraphs pop.
  - **Walls:** dark ashlar blocks with a wet tide line at the foot, moss on top, and the odd aether vein glowing in the mortar.
  - **Water:** slow, rippling dark teal.
- **Walls:** capstones on every wall, pilasters along room walls, and taller door posts either side of every room doorway, each with a glowing blue rune facing the way through.
- **Rooms:** a cluster in each corner (aether crystals with their own light, coral, rubble or a snapped column) and puddles along the walls. Each room has a soft light: warm in the two shrine rooms, cold in the boss arena. The boss arena is the Crown Chamber (`CrownChamber`, step 44): a storm pylon of aether crystals on a stone plinth and four flooded wells with stone rims.
- **Corridors:** weed hanging over the walls, crystal sconces (some lit) and loose rubble.
- **Outside:** ruin stubs and rocks standing in the water around the spire.
- **Atmosphere:** a low teal haze, and a soft glow on emissive aether (glow needs the Forward+ renderer).

**Rules.** Dressing is purely visual: there's no collision in it, so it can't block a path, a spawn or a fight. Props keep at least 2.2 m from anything you need to see or reach (hazards, chests, shrines, levers, gates, ambush triggers). The boss arena's floor stays bare because it's the storm grid. The dressing is seeded, so the Spire looks the same every visit. Repeated pieces are batched into MultiMeshes, so the whole dressing is about 55 nodes, 30 of them lights, for roughly 950 pieces.

![Ambush B, dressed](../screenshots/s13-ambush.png)

![A corridor bend: weed, a crystal sconce, rubble and mire](../screenshots/s13-maze.png)

![The Sluiceguard's room](../screenshots/s13-sluice.png)

 (Water/Thunder serpent coiled around an aether obelisk), with 3 phases:
- **P1:** tail sweep (cone), water jet (line), surfacing slam (circles that follow you).
- **P2 (60%):** the obelisk charges and makes **safe zones**: rings of lightning leave only marked tiles safe.
- **P3 (25%):** adds Stormwings, and the jets fire in alternating lanes.

### Slice numbers (as built)
| | |
|---|---|
| Zone level | 3–17 (1–15 before step 209), scaled to the player; the Sluiceguard room is +2 levels, the boss +3 |
| Size | 31 × 39 cells of 5 m (about 155 × 195 m); corridors one cell (5 m) wide |
| Rooms | A and B 20×20 m (2 waves each), side ambush 20×20 m (2 waves), Sluiceguard 25×25 m (1 + mode Sluiceguards, each rising with a Warden or Mender bound to it and a Rare Spire regular, step 240; an Elite with the first, and with the second from Hard up, steps 704 and 715), C 25×25 m (3 waves, 12 enemies, forced Elite Rustcarapace), boss arena 30×30 m; plain rooms: chest room and treasure room 15×15 m, lever room 15×10 m, shrine hub 15×15 m, second shrine 20×10 m |
| Floor hazards | 10 shock panels, 8 geyser vents (3 in the Sluiceguard room, step 240), 6 mire cells (see above); on Hard 12 shock panels and 9 geyser vents |
| Gates | Floodgate (lever in the lever room), key door (Spire Key), shortcut gate (lever on its north side) |
| Hidden room (Hard) | 15×15 m west of the chest room, behind a cracked wall that breaks after 3 hits; 2 waves with 4 forced Elites, +2 levels; 2 chests rolling 3 items each with triple Epic weight. It appears on the map only once the wall falls |
| Path triggers | 3 open-floor ambushes (one on the east branch, two on the long path); they don't seal |
| Patrols | 2 Gristlehops on the entrance path and a Mirebulb on the hub's west path, dormant until you're within 8 m or hit them |
| Chests | 5: 2 in the chest room, 1 in the side ambush room, 2 in the treasure room; each 2 rolls from the chest table (floor Common) |
| Sluiceguard | base HP 1300 (+110/level), Water, melee; charge / floodgate / jets in turn; drops the key |
| Spire Leviathan | base HP 3400 (+240/level), Water; rebuilt in step 44 ([18](18-bosses.md#the-spire-leviathan-step-44)): dives between four wells, strings of 2 / 3 / 2 moves 1.9 / 1.7 / 1.5 s apart by phase (step 47), then a lunge that leaves it stranded 3–4 s (×1.5 damage); break gauge (10% of max HP, ×1.25 each time) topples it for 5 s; its crown breaks for an extra roll, and a Prime Heart on every kill after the first (GDD 07) |
| Storm (Storm phase+) | 5×5 grid of 6 m tiles (never the pylon's or a well's), 4 safe tiles (8 once the crown is broken), 3.4 s warning, STR×4 damage; every 18 s |
| Drowning (below 30%) | the water rises: a 3 m band of mire along all four walls; double lunge; no adds |
| First clear | one boss drop is raised to at least Epic, plus a Prime Heart |
| KO | lose carried shards (as in camp), respawn after 2.5 s at the last shrine you rested at (unfinished rooms reset) or at camp (dungeon resets, run abandoned) |
| Portal | opens 9 m south of the obelisk; it arms once nobody is standing in it. Stepping in picks up everything still lying in the Spire (so you can't lose the boss's drops by leaving early; the first clear's Prime drops only once); gear that doesn't fit a full bag is named in a message and left behind |

Bot reference (smoke test, Lv ~9 with an Alpha axe, one Ember Bolt every 4 s): the Sluiceguard falls in about 13 s and the Leviathan in about 25 s (step 44: it topples twice and loses its crown; the bot is immortal and stands in telegraphs, so it never waits out a dive or a storm the way a person must). A person moving and dodging telegraphs should take two to three times as long.

### Balance pass (step 9)
The smoke bot never dodges, so it measures the worst case. Medians of 12 runs, as a share of the bot's real max HP (in brackets: damage from untelegraphed hits, which you can't step out of):

| Room | Damage taken | Untelegraphed |
|---|---|---|
| Ambush A | 19% | 6% |
| Ambush B | 37% | 8% |
| Sluiceguard | 84% | 41% |
| Ambush C | 272% | 58% |
| Spire Leviathan | 460% | 35% |

- **Target:** a player who steps out of about three-quarters of the telegraphs takes roughly 110% of max HP in Ambush C and 140% at the boss. That means a disk or two at each (Minor Mend tops up between telegraphs but, after step 259, does not replace a disk), out of the 3 HP disks you start with. Everything else should be survivable without disks.
- **Change made:** Ambush C was the spike (82–100% untelegraphed with 15 enemies), so it was trimmed to 12 enemies. It now sits in line with the Sluiceguard duel.
- **Hard** adds one enemy to every wave and starts enemies at Lv 16, so expect the disk budget to roughly double. That's intended: Hard is where Beta chips and Gamma gear come in.

### Balance pass (step 31)
Measured with the balance bot: `$GODOT --headless --path . --script res://tools/balance_run.gd -- --full` runs the whole smoke test, then a full Hard run that starts at the level the Normal clear leaves you (Lv 11) with your best gear (an evolved Pyrefang, the +3 Prime Longblade, Beta armor). `python3 tools/balance_report.py <logs>` prints medians: time to kill (first hit to death) by kind and rank, damage per room as a share of real max HP, would-be knock-outs and disks for the bot and for a **dodger** (who steps out of three-quarters of the telegraphs, so takes untelegraphed + 25% of telegraphed damage) carrying 4 HP disks, player and enemy levels by area, loot and economy. Medians of 3 runs each:

| | Normal | Hard before | Hard after (×1.6 HP and damage) |
|---|---|---|---|
| Sluiceguard / Leviathan time to kill | 12.5 s / 34.8 s | 8.7 s / 15.8 s | 10.6 s / 21.8 s |
| Ambush C, dodger | 56–83% | 34% | 91% |
| Boss, dodger | 129–138% | 29% | 58% |
| Hidden Elite room, dodger | n/a | 86% | 189% |
| Whole run, dodger | about 380% | about 260% | about 530% |
| Disks the dodger uses | 2–4 | 0 | 1–3 |
| Player level | boss at Lv 9, Lv 11 after the clear | Lv 11 in, Lv 18–19 out | same |

- **Normal is on target:** the bosses fall as in the bot reference above, the dodger takes about 140% at the boss, and a run uses one to four disks. Fodder dies in 1–3 hits (0.2–0.9 s), Elites in 3–9 s.
- **Hard was easier than Normal:** the Hard entrant has evolved and has the Prime, and Hard only moved the level band. Enemies on Hard now have ×1.6 HP and ×1.6 damage, which doubles the damage a Hard run deals (it lasts longer and hits harder). Hard bosses still fall faster than Normal's, so your gear still shows.
- **Loot and variants** match [07](07-loot.md) and [08](08-enemies-variants.md) (`tools/simulate.sh`, 100k rolls); Legendary sits at about 1.7% because of bad-luck protection.
- **Still open:** Ambush C on Normal is under its 110% target since step 22's attack slots (a content change, not a tuning one); field packs spawn at Lv 1–2 whatever their 1–6 band; disks dropped often (6–7 a run besides the 4 you carry), so their drop weight went from 10% to 6% ([06](06-equipment-items.md)).

### Balance pass (step 45 C): denser fights, harder-to-kill enemies
Step 45 C raised mob density by about 30%: every encounter recipe, the Saltmere packs (22 → 30) and
the Spire's rooms and ambushes, Ambush C 12 → 15. Variant odds stay per spawn, so Rares and Elites
rise with the crowd. Attack tokens (2 melee, now 3, 2 ranged, 2 specials per player) still cap how many
strike at once.

**Minimum hits to kill** (the user's rule for this stage): weak fodder (Gullrake, Gristlehop) at least
2, every other regular kind at least 3, Elites at least 8, on the strongest combo swing without a
crit. Before this pass most fodder died to one blow (a median 0.0 s from first hit to death).
`tools/hits_table.gd` works hits out from the damage formula for each kind and rank at each stage
(starter Lv 1 and 3, the Spire entry, Lv 13, Hard's start). It prints 0 below the minimum with:
- HP by role (`Tuning.ROLE_HP`): swarm and skirmisher ×2.5, emerger, ranged and mimic ×3, caster and
  support ×3.6, commander ×2, brute ×1.5. By kind (`KIND_HP`): Gullrake ×5.5, Stormwing ×4.5. Bosses
  are left alone.
- **Elites** ×5 HP (was 6), ×2.0 damage (was 1.7) and attack and special cooldowns running down
  ×1.4 faster (`VARIANT_MULTS` "cd"). Their tells and recoveries are unchanged. Super Elites ×2.6
  damage, ×1.6 cooldowns.
- Regular enemies hit ×0.65 on every mode (`Tuning.REGULAR_DMG`). Without it, 30% more enemies
  that each take 2–4+ blows doubled the damage taken: Ambush C's dodger figure went to 213%.

In play the bot lands about twice the table's hits (weak swings, blocked blows, chip damage):
medians of 4 for fodder (fewest 2), 5–9 for the rest (fewest 3–4) and 30–60 for Elites at the
first try (Elite ×6, brute ×2). That was too spongy, so Elite HP is now ×5 and brutes ×1.5.

Normal, Spire only (`balance_run.gd -- --spire`, medians of the runs that finished), as a share of
max HP for the dodger:

| Room | A | B | Side | C | Trial | Paths and corridors | Sluiceguard | Boss |
|---|---|---|---|---|---|---|---|---|
| Dodger | 53% | 40% | 42% | 109% | 50% | 88% | 45% | 23% |

- The dodger uses 2–4 disks a run and has no would-be KOs. The bot that never dodges does have some
  (it is the worst case). Ambush C sits on its 110% target.
- **Still open:** the boss (23% for the dodger, target 140%; it was already 53% before this step and
  129–138% at step 31). It needs its own pass.
- **Full runs** (`-- --full`, 2 runs) agree for Normal: dodger C 120%, other rooms 36–67%, the field
  139% over its many fights, 4 disks, no KOs.
- **Hard** (full runs, Lv 15–20, Prime +3, evolved): dodger A 75%, B 78%, C 194% (was about 90%),
  the hidden Elite room 338% (was 189–210%: five Elites, now tougher and faster), paths 94%, 3–4
  disks. One of two runs had two would-be KOs in the hidden room. Hard is meant to need about
  twice Normal's disks; the hidden room is now the hardest fight in the game, the boss included.

### Balance pass (step 69): steps 66-69 together
Three `--full` runs on a clean `main` (steps 66-68) against three on the step 69 branch (pack plays,
guard-break, affinity odds up); medians, Normal dodger / skilled share of max HP taken:

| Area | Before (main) | After (step 69) | Target |
|---|---|---|---|
| Ambush A | dodger 53%, skilled 29% | 46%, 31% | 53% |
| Ambush B | 40%, 30% | 36%, 24% | 40% |
| Ambush C | 116%, 66% (raw 164%, runs 164/205/96) | 77%, 52% (raw 109%, runs 153/49/109) | about 110% |
| Normal run | 260-330 s | 242-305 s | |

- **Room C's 281%** (step 67's report) did not reproduce: three clean runs of `main` read 164% raw,
  dodger 116%, inside the target, with single runs from 96% to 205%. It was a high outlier of a very
  noisy room (the bot stands in melee, so untelegraphed damage is most of it); no bug found in the
  underling or movement changes, so nothing was tuned for it.
- Step 69 lowered Room C by about a third. The likely cause is the shared tell: nobody starts a blow
  for 1.2 s after a play's "!", about 15% of a fight. The guard-break and the affinity odds added
  little in return.
- One lever tried: `REGULAR_DMG` 0.70 → 0.77 (Spire-only, three runs): Room B rose 36% → 66% and
  Room C fell to 60% while its raw runs ranged 53-205%. It did not converge, so it was reverted to 0.70.
- **Still open:** Room C sits about 30% under its target; the Normal boss is far over its "skilled
  ~140%" target both before (368%) and after (394%), unchanged by this step. Needs more than three
  runs per change to read either one.

### Balance pass (weapon damage -15%, Dec 2026)
User play-test: player weapons hit too hard. `Tuning.WEAPON_DAMAGE_MULT = 0.85` scales every weapon hit once, in
`PlayerController.weapon_strike` (enemy HP and damage, spells, dismantle and Prime untouched; the ATK shown in menus is the
item's stat, unscaled). `tools/hits_table.gd` uses it and prints 0 below the minimum hits.

Three `--spire` and three `--full` runs with only the multiplier (Normal dodger share of max HP taken):

| Area | Step 69 | Spire-only | Full | Target |
|---|---|---|---|---|
| Ambush A | 46% | 71% | 63% | 53% |
| Ambush B | 36% | 79% | 118% | 40% |
| Ambush C | 77% | 93% | 160% | about 110% |

Fights run longer, so the crowd hits more (runs are noisy: Room B 111-388%, Room C 111-739%). Normal run 251-354 s
(was 242-305). The Normal boss at a person's pace reads 422-467% skilled (target ~140%), as before this change.
**Lever:** `REGULAR_DMG` 0.70 -> 0.63 (-10%), shipped at the user's go-ahead **without a re-measure**: the Spire-only rerun
was stopped. **Still open:** re-run three `--spire` to confirm Rooms A and B moved toward target; the boss stays far over.

### Balance model: guard and parry count (user's decision)
The game should be challenging, and the challenge is meant to come from playing well: moving out of
telegraphs, guarding blows and shots, and parrying (the skill to master). The old targets measured a
**dodger** who only steps out of telegraphs, so they tuned enemies soft enough that a player who
never guards was fine. From here on the targets are for a **skilled player**, and the dodger is the
reference for someone who ignores the shield. Alongside this: three melee attack slots per player
(was two), and the guard takes 70% off (was 80%); parry still negates a hit completely.

- **Skilled player** (`balance_run.gd` "skilled"): steps out of 3/4 of the telegraphs; of the blows
  and shots it could guard, **parries 1/4** (nothing), **guards 1/2** (30%, or as it was if the
  passive block already caught it) and **eats 1/4** in full; it steps out of **85% of floor-trap
  hits** (traps sit still and keep a rhythm); spells and poison ticks land as they are.
  A guardable hit costs it about 40% of what it costs the dodger.
- **Targets (skilled):** *replaced on Normal by the accepted baseline (step 235) below;* about **110% of max HP in Ambush C and 140% at the boss** (a disk or two
  each), other rooms 40–80%, 2–4 disks a run on Normal. Hard about twice that.
- **Dodger (no guard or parry):** should be hard-pressed: all 4 disks gone by the boss. Being knocked
  out is expected, not a bug.
- `balance_report.py` prints the skilled figure next to the dodger's for every room, trap damage
  in its own column (all of it, as the bot took it), and KOs and disks for all three (bot, dodger,
  skilled).
- **First measurement** (3 full runs, medians, share of max HP; skilled / dodger):

  | | A | B | Side | C | Trial | Paths | Sluiceguard | Boss | Field | Hidden |
  |---|---|---|---|---|---|---|---|---|---|---|
  | Normal | 46 / 67% | 45 / 57% | 39 / 52% | 64 / 115% | 48 / 87% | 85 / 107% | 28 / 48% | 15 / 4% | 110 / 153% | n/a |
  | Hard | 79 / 112% | 33 / 40% | 22 / 23% | 130 / 159% | 78 / 75% | 148 / 163% | 17 / 33% | 3 / 3% | n/a | 359 / 484% |

  The skilled player takes no would-be KOs on Normal; the dodger uses all 4 disks and has a few
  KOs (the trial, the Hard hidden room). Boss figures are not usable: the bot barely gets hit by
  the Leviathan (open since step 45 C).
- **Pressure raised** (user's decision, final for now): regular enemies' cooldowns run ×1.35 faster
  (`Tuning.REGULAR_CD`, about 26% shorter; tells and recoveries unchanged; bosses and mini-bosses
  keep their own loop), and regular damage went from ×0.65 to ×0.70 (`REGULAR_DMG`). With the
  cooldowns alone (Spire-only, 3 runs, skilled): A 32%, B 82%, C 76%, paths 91%, trial 38%,
  Sluiceguard 28%; no skilled KOs on Normal.
- **Still open:** Ambush C is still under its 110% skilled target, and the slots cap how much
  faster cooldowns can add; the boss needs its own measurement (the bot barely gets hit). One full
  run timed out with the bot stuck in the Trial of the Tide.

### Boss balance (step 47): the Leviathan measured at a person's pace
*Step 211:* playtesters found the Leviathan too soft, so its blows rose again (GDD 18, about ×1.25;
pipe ×1.55, tornado ×1.65) and the boss target is now above the 140% below; recheck with a balance pass.

The bot couldn't measure the boss, for three reasons:
- **It walks out of blows by accident.** It keeps moving while it fights, so most aimed blows
  land where it was a moment ago (3–4 of them reached it in a 21 s fight). The skilled model then
  took off its 75% for dodging on top.
- **Its fight is mostly openings.** It deals so much damage that the Leviathan spends about 40% of
  the bot's fight toppled or stranded, so it hardly attacks.
- **A person's fight is longer, but not in openings.** A person takes two to three times as long
  (the bot reference above). Topples come with damage dealt, so they get the same openings; all
  the extra time is time the boss spends attacking.

What the balance run does now:
- **Aimed misses:** the Leviathan reports each telegraphed blow that misses the player it was
  aimed at, when that player stood inside it as the tell began (`SpireLeviathan.aimed_miss`).
  The balance run counts those for the dodger and the skilled player, not for the bot.
- **Open time:** the bot runs record how long the boss is open (`boss_time.boss_open`).
- **A person's fight:** `balance_report.py` takes the boss's damage per second while it isn't
  open, pooled over the runs. It multiplies that by a person's attacking time: the bot's, plus
  1.5 of the bot's fights (`PERSON_PACE` 2.5).
- **Per-blow sizes:** `tools/boss_hits.gd` prints each blow as a share of the player's max HP.

The changes, with the GDD 18 loop otherwise intact:
- every blow but the storm ×1.3 (`SpireLeviathan.BLOWS`: snap 2.1, breach 1.55, volley 1.8 each,
  bolt 1.95, sweep 2.35, lunge 2.85, storm 4.0 on STR);
- the gaps between the moves of a string are 1.9 / 1.7 / 1.5 s (were 2.2 / 1.9 / 1.6).

On Normal (Lv 11 against Lv 15) a blow is 25–46% of max HP, and the storm, if you're off a safe
tile, 56%.

| Normal boss, skilled (6 Spire-only runs) | Bot's fight | Boss attacking | A person's fight | Skilled | Dodger |
|---|---|---|---|---|---|
| Before (step 45 C, old measure) | 22 s | n/a | n/a | 15–25% | 4–32% |
| Step 47 | 31 s | 19 s | 78 s | **155%** | 206% |

- The skilled player lands near its 140% target (a disk or two) and takes no would-be KO at the boss.
- A single run still swings widely, by how many blows reach the bot: judge the boss with 6 runs or more.
- Two full runs agree on Normal (129% skilled). **Still open: Hard.** The Hard player has evolved
  and carries the Prime, so it kills the boss in about 20 s, and the boss reaches only about 70%
  skilled at a person's pace, against Hard's aim of about twice Normal. Hard's boss needs its own
  multiplier, or Hard's ×1.6 HP needs raising for bosses.

### Accepted baseline (step 235): the Normal playtest of 18 Dec 2026
The owner played Normal from a new save through region 1 and region 2 to the Gloamfen dungeon gate and
found the difficulty and the weapon-tech pace right. **Out of date for difficulty (step 712):** the owner has since asked for Normal
"25% harder overall" (step 651) and later asks win, so nothing here may hold a fight back; the tech pace still stands. It was: **these numbers are now the Normal targets**; they
replace the older ones above (skilled ~110% in Ambush C, ~140% at the boss). Tune toward them, and treat
a median more than about 20% off as drift to look at, not as a bug by itself. Three `--full` runs,
medians (range), share of max HP, skilled / dodger; tech is the top weapon type (Slash in every run):

| Area | Skilled / dodger | Bot all-in (runs) | Player Lv | Tech entering |
|---|---|---|---|---|
| Field / field ambush | 95 / 141%, 90 / 129% | 157-390%, 124-537% | 1 | 0 |
| Spire A / B / side | 45 / 63%, 45 / 68%, 26 / 40% | 72-169%, 136-150%, 56-122% | 9 / 10 / 11 | 69 / 74 / 86 |
| Sluiceguard / C / trial | 38 / 70%, 51 / 86%, 34 / 61% | 99-123%, 87-251%, 61-176% | 12 / 13 / 14 | 101 / 117 / 135 |
| Boss (person's pace, 122 s) | 632 / 690% | bot fight 40-56 s | 15 | 146 |

- Disks: skilled 0-2 a run and no would-be KO on Normal; the dodger 1-4 disks and 1-2 KOs, all at the boss.
- Normal run 329-347 s; level after the Normal clear 15-18; **tech after the Normal clear about 160**
  (Beta just opens, 130-164). The tech pace itself is pinned by `test_tech_pace_is_the_accepted_one`.
- Hard was not part of the playtest: its targets (about twice Normal) stand. Region 2 is not measured
  by the balance bot yet (its rooms are not tracked); its accepted state is whatever `main` holds now.
- `balance_report.py` prints tech per area (`== Weapon tech`; Hard tech starts from a bot set-up, ignore it) and
  reactions and debuffs landed on enemies per area (`== Reactions`). First read (1 Spire run, after step 234):
  no reactions at all on Normal; burn 14-37 a room, bleed 1-5, exposed 0-6, weaken 0-3.
- **Step 239 (owner's call, same day):** regular enemies hit 15% harder (`REGULAR_DMG` 0.63 -> 0.72; that
  undoes the untested -10% after the weapon pass). Three more `--full` runs, skilled / dodger: A 31 / 55%, B 34 / 52%,
  side 24 / 40%, Sluiceguard 38 / 72%, C 54 / 83%, trial 30 / 57%, paths 72 / 93%, field 116 / 170% (one run
  stuck at 1459%), boss 692% (bosses are not scaled). Inside the run-to-run swing (C 98-214% bot all-in), so
  three runs can't show a 15% change; the playtest is the judge. Normal run 302-337 s, tech after it ~150.

### The bot that plays (step 598): a second baseline
The older tables here come from a bot that walks at 11 m/s, never defends and has a skilled player's odds taken off its damage afterwards, so halving
every warning didn't move it (456% against 487% of max HP a Spire, noise). `balance_run.gd --hands new|average|skilled` presses the real buttons with a
person's delay and mistakes (`tools/human_hand.gd`), `--seed` repeats a run exactly, `tools/balance_batch.py` compares two sets on the same seeds.
Normal Spire from level 10, six seeds each, mean; share of max HP really taken:

| | New | Average | Skilled | Skilled, half the warning | Skilled, with step 597 |
|---|---|---|---|---|---|
| Falls / HP disks | 9.2 / 11.7 | 2.3 / 11.7 | 0.5 / 6.8 | 3.0 / 11.3 | **0.5 / 6.2** |
| Ambush A / B / C | 92 / 171 / 220% | 49 / 144 / 169% | 50 / 94 / 80% | 84 / 150 / 141% | **47 / 69 / 75%** |
| Sluiceguard / trial | 490 / 181% | 262 / 98% | 161 / 52% | 223 / 110% | **145 / 55%** |
| Leviathan (fight, s) | 437% (97) | 366% (106) | 261% (84) | 547% (70) | **217% (89)** |

- The first four columns are the game before step 597's reactions; the last is `main` after them and is the one to compare with.
- **These numbers don't compare with the tables above**, and the skill levels are assumptions: nobody has fitted them to real play. Trust a difference between two sets, not a level.
- What six seeds can show: the skill levels apart in most rooms and at the boss. Ambush A and the side room swing too much for that.
- It can't bait, kite, use cover or learn a boss's pattern. Only the Normal Spire is measured; Hard and the other regions run (`args=`), unmeasured.
- **Open:** "the owner cleared the Leviathan on 0-2 disks" (step 407 below) looks like the model's own "Disks: skilled 0-2 a run" from step 235, not a count of the owner's. Ask before building on it: `BOSS_CARE` does.

### The fight log and the bot's hands (step 603)
`FightLog` writes one line a fight (damage by cause, disks, falls, what met each blow, when the guard went up, how soon a red mark was left) to
`user://fight_log.jsonl`. **Only on the owner's PC** ("only run it on my PC"): it is off without the empty file `user://fight_log.on`, which no build or menu makes.
The balance bot is watched by the same log, so a person and a bot are measured alike, and `tools/fight_fit.py` turns a person's log into the bot's hands.

- Checked against the bot's own count on whole Spire runs: damage a room within 0.01 of max HP, disks and falls the same.
- `fight_fit.py learn`, from 40 Normal Spires played with hands drawn at random, off by this much on runs it hadn't seen: reaction 0.02 s, parry timing 0.02 s,
  gap between swings 0.02 s, the HP it heals at 0.03, blows missed 0.05, marks misjudged 0.06, parrying a red mark 0.08, parry against guard 0.09.
  How much the reaction varies and how greedy it is can't be told from a log: they stay at the average level.
- **Limits:** learnt on the Normal Spire, so fit from fights there (the default). It copies how a person presses, not what they know: no kiting, no cover, no learning a boss. So
  a fitted bot that takes more than the owner shows what knowledge is worth, not that the fit is wrong.
- **Seeded runs repeat in full since this step.** Step 598 said so after one seed; most runs split after 3 to 10 minutes, on a blast seeded with an instance id and on sparks that
  shared the fights' dice and showed or not by the wall clock. Six seeds at three levels, twice each, now match to the last second. Step 598's averages stand; its paired differences were a little noisier than they should be.

### The scorecard and the tuner (step 621)
`tools/balance_card.py` plays seeded bot runs and holds them against `tools/balance_targets.json`; `tools/balance_tune.py` looks for small number changes that bring a missed goal closer (how to: skill `balance-pass`).
- **Two kinds of target.** The owner's goals (levels per run, a clear step up from the end of one mode to the start of the next: step 728 below) may move a number. Everything else is a *drift line*, how the game measured on
  30 Dec 2026 give or take 25%: it only stops a change from breaking something, it doesn't say the number is good.
- **No target counts falls (step 712, owner).** The card prints them under each part as information: many from full health, or dozens in one room, point to a fault. They never say a fight is hard enough, or too hard.
  The older tables below still show fall goals; those goals are gone. When the owner asks for harder, no line here stands in the way: reach what they asked, then set the lines again.
- **The tuner proposes, the owner decides.** It tries one number at a time in a private copy of the game, then plays the result on seeds it never tuned on. PROVEN means clearly closer there with nothing clearly
  worse, not always on target: the report says when it falls short. It may only touch `tools/balance_levers.json`; the modes' multipliers, level leads, waves and layouts are left out on purpose.
- **Self-test** (`selftest all`): 540 trials on a made-up game, a third of them sound, the rest hitting 60% too hard or 40% too soft. It never proved a wrong change. It proved the right one in 34 and 25 of 60 at the defaults, 47 and 41 with `reach=0.40`, 44 and 36 with `proof=30`: so a miss is common and "nothing proven" doesn't mean "nothing wrong".

**Each mode is judged against the end of the mode before (step 728, owner, 1 Jan 2027).** It replaces "Hard costs about twice Normal" (rooms, Sluiceguard, boss and disks), which compared Hard with Normal's *first*
dungeon, left behind long before. Now the build that starts a mode also plays the last dungeon of the mode it comes from (`--stage hard --in 0`), and the typical (middle) run of each is compared. Below 1 the new mode
starts easier than what was just beaten, which is off target. The owner set the size on 2 Jan 2027 (step 729): **1.2-1.5x**, rooms and boss, every mode. Since step 738 (owner) the rooms half counts
everything outside the boss rooms, paths included (`outside N:boss N:sluice`): damage per room compared big halls with small ones. Skilled hands, damage as % of max HP, 90% range in brackets
(step 738, 2 Jan 2027; 6 to 12 runs a part):

| Step | Outside the boss rooms, last dungeon -> Spire | | Sovereign -> Leviathan | |
|---|---|---|---|---|
| Normal -> Hard | 263 -> 381 | **1.45x** (0.9 to 2.6) | 218 -> 130 | **0.59x** (0.4 to 0.8): too soft |
| Hard -> Very Hard | 573 -> 704 | 1.23x (0.8 to 2.1) | 306 -> 297 | 0.97x (0.4 to 1.7: unclear) |
| Very Hard -> Nightmare | 911 -> 2,440 | 2.7x (1.2 to 6.4: unclear) | 715 -> 512 | 0.72x (0.6 to 1.1): too soft |

- **It replaces step 728's table, which was wrong about the Leviathan** (1.6x and 2.8x on the two later steps): the bot never jumped the Riptide, so it took every wave. It now jumps the ring waves, sees the
  Sovereign's lance, and leaves the Citadel's sun flares and falling stars (`human_hand.gd`, `tests/unit/test_step738.gd`). Nightmare's Leviathan needs no softening.
- **Nightmare's rooms are not a clean reading:** in 2 of the 6 runs one room holds 23 and 32 falls to a Hexlantern the bot can't finish, and a third holds 16 falls, mostly to burning.
- **Hard's Leviathan, tried in private copies, not in the game:** HP x1.75 gave 0.75x (0.6 to 1.1) in whole runs, though 1.16x when fought alone: a whole run brings the player about 4 to 6 levels further, so judge a
  boss by whole runs. HP x2.75 gave 1.18x (0.95 to 1.9; by the mean 1.34x), a fight of 139 to 179 s instead of 61 to 105. More damage instead (`LEVIATHAN_MODE_DMG` 3.5) brought back blows of a full bar.

**The lab's copies had no `art/` from step 621 to 728:** it played with placeholder models (other hitboxes), so drift lines and tables it measured in that time are rough until played again.

Measured with the skilled bot on 30 Dec 2026 (30 of 33 on target, 2 off, 1 unclear):

| Spire | Normal (10 runs) | Hard (10) | Very Hard (6) |
|---|---|---|---|
| Falls a run | 0.5 | 3.1 | **15.8** |
| Rooms, damage as % of max HP | 308 | 1.6x Normal's | 1,608 |
| Sluiceguard's room | 152 | 1.7x | **936** |
| Leviathan | 207 | **0.5x** (0.4 to 0.7; wanted 1.5 to 2.5) | 238 |
| Healing disks | 6.2 | 1.4x (unclear) | 10.2 |
| Level after the clear | **18.4** (wanted 15 to 18) | | |

Falls a run in Blightroot Hollow 0, in the Crucible 0.2 (Normal, 6 runs each).

- **Hard's Leviathan was softer than Normal's** for the build a Hard player brings. The tuner proposed `LEVIATHAN_MODE_DMG` on Hard 1.0 to 2.5 (the most it may use) and **the owner said yes** (30 Dec 2026).
  The table above is from before. On 16 new seeds its damage went from 0.6x to 1.3x Normal's, still short of 1.5. Over all 25 Hard runs with it: a landed hit costs 44% of max HP on average (17% before, Normal 30%),
  it fells the bot 1.4 times a run (0.2 before, Normal 0.3), at least once in 22 of 25 runs, and one blow took more than a full bar (107%).
- **Very Hard follows Hard** (owner: "scale the boss up on very hard relative to how we did hards ... without all the extra testing", then "do like 3.5"): x3.5, and a water tornado after every topple. Its 1.0 had left it softer than
  Hard's (15% of max HP a landed hit against 44%). **Not measured since**: by the old runs a landed hit should cost about 53% and the biggest about 95%, and it lands about twice as many as on Hard. The next Very Hard scorecard resets its drift lines.
  Nightmare: x4.5 and the same tornadoes (owner: "yes, set nightmare to 4.5 with the extra tornadoes"), never measured before or after.
- **Limits:** Hard and Very Hard start from estimated builds (`BuildStages`). Region 4 is missing (the bot sticks at the Dawn Sanctum's light court), so is Nightmare. The hands are the skilled preset, not yet the owner's own.

### Playtest 6: Normal hits harder (step 651)
Owner: "it needs to be 25% harder overall straight up", "im basically never in a position to die against random groups of mobs". Enemies hurt more and have no more health; region 1's first hour is unchanged.
The plan also set "about one fall a dungeon" as a goal; that was its own default, not the owner's words, and step 712 dropped it. `tools/balance_targets.json` is re-centred on the numbers below.
**Finished later:** the Hollow's rooms in step 710, the Crucible's in step 715.
- **Blows of regulars and Elites** (`Enemy.raised_blow`; never a Super Elite or a boss): plain ones x`BLOW_PLAIN` 1.15 / 1.10 / 1 / 1 by mode, red specials x`BLOW_RED` 1.5 / 1.2 / 1 / 1; nothing up to enemy level 8, all of it at 22.
  From region 3 on (level 36 to 38) Normal climbs to 1.4 and 2.0. On Normal nothing is raised past 45% of max HP (`BLOW_CAP`); a few region 4 Elites already stood above it and stay where they were.
- **HP Disk:** 20 s to the next disk, every mode (8 before). **Led packs:** one field pack in five with a commander has an Elite for certain, regions 2 to 4 (`LED_PACK_ELITE`).
- **Bosses:** Specimen Zero `SZ_DMG_MULT` 1.8 / 1.6 / 1.3 / 1.2 by mode (1.2 before); Patient Nine and the Custodian Strength x1.6. **Super Elites:** HP x1 / 0.7 / 0.85 / 1 by mode.

Same seeds before and after, Normal; damage is % of max HP. Skilled hands unless said, 10 runs for the Spire, 6 a dungeon for the others (one stuck run left out where there are 5):

| | Before | After | Wanted |
|---|---|---|---|
| Spire rooms | 325 (9 runs) | 365 | 345 to 385 |
| Hollow rooms | 352 | 366 | 440, **missed** |
| Crucible rooms | 389 (5) | 394 | 445 to 480, **missed** |
| Patient Nine and Custodian | 88 (5) | 124 | |
| Specimen Zero | 99 (5) | 131 | about 195, **missed** |
| Falls: Spire, new hands | 10.2 | 9.8 | no more than 1 more |
| Falls: Spire, skilled | 0.44 (9) | 0.7 | at most 0.5, **missed** |
| Falls: Hollow / Crucible, average hands | not measured | 0.6 (5) / 1.3 | about 1 |
| Standing still in a pack, s to die: Gloamfen / Aetherworks / Skyreach | 17.5 / 23 / 24 | 12.8 / 13.5 / **14.9** | 14 |
| Median kill, s: Spire / Hollow / Crucible | 4.61 / 2.23 / 1.23 | 4.65 / 2.50 / 1.22 | within 10% (Hollow +12%, its mean -3%) |

- **Why the rooms missed:** at the first values enemy blows and marks rose 22% in the Hollow and 50% in the Crucible, but statuses are about 60% of a Hollow room's damage and floor hazards half of a Crucible one's; nothing here touches those. Specimen Zero's is mostly the floor's too.
- One Spire run before the change (49 falls in Ambush C, a loop) is left out. Seven of the eight Crucible falls of the average hands are in one run, most to Bulwarks in the second lab.
- Shards from a field's packs on Normal: Gloamfen +10% (30 builds), Aetherworks +1%, Skyreach -1% (8 builds each).
- The Astrarch's "at least 1.3x Specimen Zero's blows" (step 331) now holds against Nightmare's Zero only: below it Zero was raised and the Astrarch was measured, not raised, in step 666 (GDD 18 "The Astrarch": biggest blow 0.99x Zero's on Normal, 1.11x on Hard).
- **Not measured:** Hard and up (their lines in the targets file are from before), and region 4's dungeons.

### Specimen Zero's room (step 665)
Damage over the fight, % of max HP, Normal, skilled hands, the same 8 seeds, started at his door (`balance_batch.py`, `--region aetherworks --at boss --normal-only`).
The hands could not see a laser before; they now jump sweeping ones (`human_hand.gd`), so **these don't compare with step 651's 131**: untaught, the old fight reads 160 from this start (6 seeds), taught 123.

| | Normal before | after | Hard before | after |
|---|---|---|---|---|
| Him and his room, with Burn and Shock | 54 | 117 | 123 | 216 |
| His Elites | 69 | 50 | 111 | 140 |
| All | 123 | 167 (+2 to +89, 90% range of the change) | 234 | 355 (+41 to +187) |
| Fight, s | 81 | 86 | 95 | 98 |
| Falls a run | 0 | 0.1 | 0.2 | **1.3** |

- Hard is 6 seeds from its estimated build (`--stage hard`). **The 195 wanted on Normal is still missed in all, at 167**, though his own part more than doubled; the rest is his
  Elites, which this step doesn't touch.
- His rotation started over at the sweep with each phase, so topples kept the lunge from coming (one bot run never saw it): the Breach and Meltdown now open with it.
- No multiplier moved. A blow costs 13 to 18% of max HP on Normal and 20 to 26% on Hard (`boss_hits.gd`), not the 24 to 33% the plan expected of step 651.
- Easy to tune: `Tuning.SZ_LINE_*`, `SZ_LUNGES`, `SZ_SPIT*`, `BOSS_TOPPLE_PACE`.

### Balance check after playtest 6 (step 687)
The round rebuilt fourteen boss rooms after step 651 had set the numbers. Skilled hands; damage is % of max HP; "before" is `main` just before steps 679-683, on the same seeds. *Chance* = the 90% range of the difference holds 0.
**The hands had been blind to four of the new hazards** (`human_hand.gd`: the Sovereign's floor beam, Patient Nine's wall lines, the Custodian's curtain, the Lunarch's sea: 264% before it could jump that); taught, in both versions. Numbers from before that read too high.

| Normal | Pairs | Length before / after, s | Damage before / after | Falls a fight |
|---|---|---|---|---|
| Thornwarden | 8 | 32 / 42, longer | 127 / 143, chance | 0.1 / 0.1 |
| Zenith Sovereign | 8 | 142 / 147, chance | 350 / **496** | 0.9 / 1.6 |
| ... with the jump fix below | 8 | 151 | 494 | 1.6 |
| Specimen Zero | 8 | 84 / 84 | 172 / 164, chance | 0.1 / 0.1 |
| Custodian's room | 8 | 46 / 62, longer | 74 / **143** | 0.1 / 0.3, chance |
| Lunarch | 6 | 93 / 86, chance | 123 / 120, chance | 0 / 0 |
| Bellwether (his floor, Hard) | 5 | 158 / 161, chance | not measured | 0 |
| Wickgulper, in his real lair | 8 | 41 / 42, chance | 152 / 143, chance | 2 and 3 of 8 lost |

- **The Thornwarden did not get easier.** The 21 to 28 s (31 before) were the old bot on loose dice: on the same dice (6 pairs) its fights are the same before and after, 12.3 s and 78 blows.
- **Fixed: a jump beside the Sovereign came down on the back of her beam** (16 of 19 hits in two logged fights). At 2.4 to 3.2 m it took up to 0.65 s to pass, and a short jump clears 0.6 s: it turns 10% faster and is 10% narrower
  (`ZS_HAND_RATE` 0.85 to 0.935, `ZS_HAND_WIDTH` 0.70 to 0.63). Of the beams sent, 11% still caught a landing, 33% before. It did not lower the total.
- **Her beam keeps its full damage: the owner's choice** (31 Dec 2026, by way of the front desk: "leave it as B because I want it to be hard"). Offered: 60% of it (438%, 1.1 falls a fight, 8 fights). Don't tune it down in a later pass.
- **The Trial of the Swarm is fair on Hard and up:** 36 of 36 runs Gold, no falls (6 each on Hard, Very Hard, Nightmare; skilled and average hands, a build for the mode). Average hands lost 61 / 46 / 46% of max HP, 124% at most.
  The script times the tanks perfectly, so this judges the fights, not how hard Gold is (`tools/swarm_hands.gd`).
- **Sluiceguard's room** (whole Normal Spires, the same 10 seeds): 122 before, **174** after (+11 to +95), no falls in it either way. His geysers never hit the hands; dodging them lets the rest of the room land more.
  Tried and not kept: a march every 15 s in place of 10 gives 168 (10 runs; the difference is chance), so the wait is no lever. Still inside its line (109 to 182); older "before" sets read 145 and 151, so the true rise is smaller than it looks.

**Against the round's goals** (Normal, skilled hands, % of max HP):

| | Step 651 | Now | Goal |
|---|---|---|---|
| Spire rooms | 365 | 317 (10 runs, 273 to 363) | 345 to 385, unclear |
| Hollow rooms | 366 | 378 (5) | 440, missed |
| Crucible rooms | 394 | 307 (5, 215 to 457) | 445 to 480, missed |
| Patient Nine and Custodian | 124 | 228 (5) | |
| Specimen Zero | 131 | 189 (5) | about 195, **met** |
| Falls: Spire / Hollow / Crucible | 0.7 / 0 / 0.8 | 0.5 / 0 / 1.4 | about 1 a dungeon for average hands |

- The Crucible's rooms read lower than in step 651, most likely because the hands learnt to jump lasers in step 665; no step made the rooms easier. Its bosses more than make up for it.
- Hard, sanity only (10 Spires): rooms 1.3x Normal's, the Leviathan 1.4x, disks 1.1x, against a wish of 1.5 to 2.5x. The disk line is clearly low: the 20 s wait (step 651) caps how many can be used. 5.0 falls a run, in line.
- Left out: one Hollow run whose bot got stuck, two runs that died to Godot's sound crash (skill `test-scope`); the Spire seed was played again.
- Tools: `balance_batch.py` for the pairs, `gulper_hands.gd` for the Wickgulper's real cave.
- **Found by the unit sweep (`TEST_SWEEP=1`), fixed in step 695:** the Thornwarden opening in a corner while an earlier briar still ran had 19% of his edge safe, where the standard wants a third.
- The wide run, 48 jobs: 45 passed at once, the Aetherworks and Gloamfen fields and the Spire on a second go (a stuck bot, 3 jump links missed, a Leviathan felled before her lightning).

### Five weapons moved (step 708)
Warhammer and Double-Head Axe up, Rapier, Scattergun and Burner down ([04](04-weapons-tech.md) Families). Live packs of five, 12 fights each, seconds to clear, before to after (about ±0.6 in the Spire, ±1 on Hard); a Longblade takes 8.7 and 9.8:

| | Warhammer | Double-Head Axe | Rapier | Scattergun | Burner |
|---|---|---|---|---|---|
| Spire, Normal | 10.0 to 9.2 | 10.5 to 8.9 | 8.3 to 8.9 | 3.7 to 6.0 | 6.0 to 6.8 |
| Hard, built | 13.6 to 13.2 | 15.1 to 12.3 | 8.5 to 9.3 | 5.2 to 7.1 | 6.7 to 7.5 |

The axe is a starter weapon, so Normal was played too (`balance_batch.py`, skilled hands, 3 seeds, after only: no set from before to compare): Sluiceguard 37 s, Leviathan 85 s, 0.3 falls a run, no stalls. `hits_table.gd` now counts `damage_scale` and takes `weapon=`.

### The critic's first three (steps 702-704)
Owner: "do the first 3" of the [critic's findings](../reviews/2027-01-01-difficulty.md). One boss alone, same seeds before and after, damage in % of max HP over the fight, falls a fight. Skilled hands from Hard up, average on Normal (6 runs Normal and the Thornwarden's last two modes, else 3).

| Fight | Damage | Falls | Boss and room's share | Biggest blow, boss / helper, after |
|---|---|---|---|---|
| Leviathan, Very Hard | 1429 to 814 | 9.7 to 4.7 | 96 to 94% | 126 (a crit) / 26 |
| Leviathan, Nightmare | 3994 to 1615 | 29.7 to 11.0 | 96 to 96% | 107 (a crit) / 23 |
| Thornwarden, Normal | 206 to 190 | 0.5 to 0.7 | 47 to 66% | 23 / 35 |
| Thornwarden, Hard | 469 to 361 | 2.7 to 1.7 | 43 to 74% | 24 / 38 |
| Thornwarden, Very Hard | 767 to 668 | 4.5 to 3.7 | 59 to 74% | 20 / 44 |
| Thornwarden, Nightmare | 1363 to 1317 | 8.8 to 8.7 | 65 to 79% | 20 / 45 |
| Patient Nine, Normal | 239 to 213 | 0.5 to 0.2 | 41 to 63% | 20 / 23 |
| Custodian, Normal | 208 to 190 | 0.7 to 0.8 | 59 to 78% | 23 / 24 |
| Specimen Zero, Normal | 257 to 258 | 0.8 to 1.0 | 49 to 54% | 24 / 44 |
| Specimen Zero, Hard | 359 to 389 | 1.0 to 1.3 | 55 to 67% | 35 / 37 |
| Sluiceguard, Normal | 320 to 189 | 1.0 to 0.3 | 30 to 53% | 46 / 21 |
| Matriarch, Normal | 151 to 187 | 0 to 0 | her own 73 to 72% | 31 / 15 |

- **The Leviathan's one-shots:** her hardest plain blow is now 91% of a bar; 3 criticals in 6 fights still took a full one.
- **Kept:** Zero with skilled hands on Normal goes 156 to 192, near the owner's 195. The Solarch stays 1.3x Zero. Warnings are not shorter.
- **Missed** (fall goals, dropped since in step 712): the Leviathan's 3 falls or fewer. A third less damage on top (2.0 / 1.4) gave 5.3 and 11.3, so size is no longer the cause; look at her pace, or the bot. The Thornwarden's and Zero's helpers still land the biggest single blow. The Hollow costs 836 to 1016 but only 0.3 falls a run (about one was the aim).
- **Tried and dropped:** the Sluiceguard's Elite swapped for a Rare (155, no falls); Zero's helpers at half (196, too soft); the Thornwarden ×2 on Very Hard and Nightmare (falls went up; put back in step 715).

### The Hollow, much harder (step 710)
Owner: "I'd like for the second dungeon as a whole to be much harder". The whole dungeon without the Matriarch (step 711 rebuilt her), damage in % of max HP. Falls only to look for faults: the bot stands up on the spot, you go back to a shrine outside the fight.

| Hands, mode (runs before, after) | Damage | Falls a run |
|---|---|---|
| New, Normal (2, 2) | 1064 to 3437 | 1 to 18.5 |
| Average, Normal (6, 6) | 815 to 1643 | 0.7 to 3 |
| Skilled, Normal (3, 6) | 486 to 1262 | 0 to 1.2 |
| Skilled, Hard (2, 2) | 1157 to 2066 | 2 to 6.5 |
| Skilled, Very Hard (2, 3) | 1331 to 2910 | 2.5 to 11.3 |
| Skilled, Nightmare (2, 2) | 2659 to 4620 | 11 to 20.5 |

- **By place, average hands on Normal:** hall 47 to 169, west 239 to 235, north 130 to 303, Thornwarden 161 to 201, `D` 125 to 164, the ways between and the brood 111 to 571. No fall came from a full bar. You finish at level 20-22 (was 19-20).
- **With the rebuilt Matriarch at the end** (`main` after 711), her share of a full run: average 206 to 242, skilled 131 to 162, new 174 to 291 on Normal; Hard 148 to 242, Very Hard 85 to 339, Nightmare 186 to 314 or more
  (both Nightmare runs and one new one hit the bot's 25-minute limit in her fight). Every other run beat her; no fall came from a full bar.
- **Open, the boss on Normal:** met at the end of a real run she costs average hands a sixth more, not the 169 to 303 of her fight alone. Her target (230 to 380, skilled hands) stays open.
- **The Thornwarden alone,** same seeds: Normal 190 to 294 (his own share 37 to 53%), Hard 361 to 483.
- **Open:** the west wing costs average hands no more than before. Sporewings and poison are still about two thirds of the damage. New hands fall most in the nest's wave, on the woken north path and against the brood.

### The Gloam Matriarch's overhaul (step 711)
Owner: "much harder". Normal 169 to 303% of max HP a fight, Hard 104 to 197, Very Hard 117 to 425, Nightmare 174 to 467; all won. The table is in GDD 18 "The venom weave".
`tools/balance_targets.json` `gloamfen_boss` is set again around it.

### The Crucible's rooms, the Thornwarden and the Sluiceguard (step 715)
Owner, after step 712 took the death limits away: "yes, include the harder Thornwarden and tougher Sluiceguard", and playtest 6's "25% harder overall". Same seeds before and after, damage in % of max HP; measured on `main` of step 712, so the Thornwarden's rows are without step 710's rooms.

| Fight | Before | After |
|---|---|---|
| Crucible's nine rooms, skilled, Normal (5 and 6 runs) | 273 (183 to 527) | 437 (343 to 541) |
| The same, Hard (3 and 3) | 614 (414 to 835) | 1074 (927 to 1220) |
| The same, Very Hard (3 and 3) | 632 (553 to 731) | 1134 (849 to 1475) |
| Thornwarden, skilled, Very Hard (6 and 6) | 626, his biggest blow 17 | 767, 31 |
| Thornwarden, skilled, Nightmare (6 and 6) | 1212, 21 | 1618, 42 |
| Sluiceguard, average hands, Normal (8 and 8) | 153, 34 | 270, 65 |

- **Rooms:** the waves used about half of what a wave may cost; now most of it, a second group drops into six of the nine mid-fight, an Elite Voltoad leads generator 1's second wave and an Elite Bulwark the reactor's. Each enemy pays ×0.7 (`Crucible.ROOM_REWARD`); you finish at level 46-47, as before. Warnings and lasers are unchanged.
- **The rooms' 25% from playtest 6 (445 to 480 wished) is met** against what they cost before this step; 437 itself is just under the old range.
- **Still easy on Normal:** the first hall (12) and the tank hall (18).
- **Very Hard's runs are long for the bot:** two of the three after reached its 1500 s limit in the last two boss fights, every room cleared; Patient Nine takes it about 190 s before and after.
- **Thornwarden ×2 above Hard** (`BOSS_OWN_DMG`): dropped in step 704 for its falls, which are no target since step 712.
- **Sluiceguard:** his Elite is back on Normal and he keeps ×1.8, so he is the biggest danger in the room (89 of the 270, the next 50).
- **Tried and dropped:** Mirebulbs and Sporewings in the rooms (640, a third of it poison and burn you can't answer); the Sluiceguard ×2.4 alone (186); stronger, quicker geysers and ×2.1 (156); ×2.2 with the Elite (283, one blow of 79).

## Distorted dungeons (step 161 / 166)
Any dungeon may be built Distorted (GDD 22 "Distorted dungeons"; skill `dungeon`, "Distorted runs"). The dungeon
reads it in `DungeonBase._apply_distortion`: Elite odds, pack traits, the boss room's guard, hazards that rest less
(Restless floor), spread or mix (GDD 14), the waves **reshuffled** between rooms (plain waves only: not the boss's,
mini-boss's, hidden or trial rooms, nor waves with fixed spots), a **roaming Rampager** on a far corridor cell,
and the boss twists (GDD 18). Darkness (Lanternlight) is the scene's: see GDD 22.

## Camera
- **High three-quarter view**: a pitch of about 55° down, a distance of about 14 m, following the player with slight lag. This matches the original's high, overhead feel.
- **Yaw**: fixed per area by default, with snap rotation in 45° steps on the shoulder buttons. No free-orbit.
- **Fixes to the original's complaints**: walls and props between the camera and the player **fade out**; a **minimap** (corner; in the slice it rotates with the camera and reveals rooms within 7 m) plus a full map (M / D-pad left) that fills in as you explore; ambush rooms auto-frame so the whole room fits on screen.
- **Zoom**: two levels (default and pulled back). Boss arenas use a wider fixed framing.

### Balance pass (step 385): Hard, from the Hard start's build
First pass with a build a Hard player would bring (`balance_run.gd -- --spire --stage hard`, `--region gloamfen --at dungeon --stage hard --lv 64`; GDD 22's
expected Hard row, Lv 58, 640 tech; the level and tech are estimates). `power_table.gd` now prints every boss on every mode.

**Finding:** from Hard up every region is met at your level +8, so the first two regions' end bosses, with HP set for early builds, fell sooner than on Normal.
**Change:** `Tuning.EARLY_BOSS_HP` from Hard up: Spire Leviathan x2.0, Gloam Matriarch x1.75. Normal, regular enemies, boss blows and every other boss unchanged.

| | Before | After |
|---|---|---|
| Leviathan, bot fight (Pyrefang) | 16, 36 s | 29 s (26 and 34 s at x1.75) |
| Leviathan, bot fight (Magmaul) | 45 s | 52 s at x1.75; x2.0 not run |
| Leviathan, skilled damage at a person's pace (Pyrefang) | 128%, 561% | 629% (accepted on Normal: ~630%) |
| Gloam Matriarch, killed in | 12 s, no leap or Bog Flood seen | 35 s, both seen |

**Step 391 (the Matriarch's rework, GDD 18):** `MATRIARCH_HP_MULT` 1.0 → 1.6 on every mode. Nonstop seconds to kill, thin / expected / strong build
(`power_table.gd`; her own openings not counted): Normal 55/33/24 → 74/45/35, Hard 65/42/23 → 86/55/32, Very Hard 85/52/28 → 113/67/39,
Nightmare 106/69/34 → 142/90/46. She stays at or under Specimen Zero (50 / 55 / 72 / 97 expected). A build far above the band
no longer skips her: 400 dps on Normal takes 80 s and sees all three phases (`royal_run.gd boss="Gloam Matriarch"`).
Bot (`--region gloamfen --at dungeon`, Normal): 172 and 152 s on its fight counter, against 70-90 s before. That counter reads about twice the stages'
own lengths (three 5 s topples show as 32 s), so compare it only with itself. The bot stays close, so it saw the leaps, waves, one bite and one hunt but
no tongue, haul or feast: those are unit-tested and rendered only.

Skilled share of max HP on Hard (Pyrefang, 6 Spire runs): A 37-80%, B 30-92% (one run 800%+), side 45-110%, C 53-101% (one run 419%), trial 9-28%, Sluiceguard's room
117-476%. Most sit at 1-2x Normal's accepted 45-51%, as Hard should. Hollow rooms 42-147%, the Thornwarden's 203-292% (its called Elites and status ticks, not its
own blows). The bot does not dodge what puts a status on it, so status-heavy rooms read high.
**Still open:** one room a run spikes past 400% and it is a different one each time; the Thornwarden's room is the one to watch in play. Very Hard and Nightmare
have the same factors from the table only. Skyreach, the Crucible and the fields were not run on Hard. Magmaul's strong tier is 3.9x its thin one.
The Spire alone took tech from 640 to about 785, so Delta (800) should open around the end of Hard's first dungeon, sooner than the estimate in GDD 04.

**Rerun after step 388** (bosses gain an extra attack and shorter gaps from Hard up, GDD 18 "Hard's extra attack"), Pyrefang, Spire, 4 runs: the Leviathan's
skilled damage at a person's pace 398%, 477%, 496% and one long fight at 1207% (83 s against 27-42 s), so the usual fight is still under Normal's accepted ~630%
and the odd bad one is worse. Bot fights 27-83 s. The extra attack came 1-4 times a Leviathan fight, 2 a Sluiceguard fight, and 1-2 in each of the
Hollow's and the Crucible's boss fights; the Zenith Sovereign fell on Hard in 154 s with 5 of them (one run each).

### Balance pass (step 390): Very Hard and Nightmare
Bot runs from the expected builds (GDD 22: Very Hard Lv 85, 1,040 tech; Nightmare Lv 99, 1,370; both estimates), Pyrefang, plus one Magmaul Spire run each.
Two faults hid the real numbers, on Hard too, so **steps 385 and 388's Hard figures read low**: the unkillable bot's wards (a share of max HP) swallowed whole fights,
now scaled to the real HP; and a **real bug**, a boss's summons (Spout Pups, the Matriarch's Leechlings and Brood Frogs) took the mode's damage twice (×2.6 on Hard, ×4.8, ×7.8).

| Spire, skilled share of max HP, medians of 3-4 runs | Hard | Very Hard | Nightmare before | Nightmare after |
|---|---|---|---|---|
| A / B / C | 53 / 31 / 125% | 132 / 56 / 92% | 184 / 118 / 208% | 96 / 48 / 245% |
| Side / Sluiceguard's room / trial | 35 / 185 / 38% | 107 / 351 / 38% | 453 / 457 / 184% | 45 / 591 / 47% |
| Leviathan at a person's pace (Normal ~630%) | 695% | 780% | 792% | 1067% |
| Biggest blow of a regular kind | 41% | 69% | 118% | 72% |

**Why one room a run spikes:** a random Elite or Super Elite, whose telegraphed specials took 49 / 64% of max HP on Nightmare and half as much again Frenzied.
**Changes:** `Tuning.ELITE_MODE_DMG` ×0.8 on Nightmare only (back to Very Hard's share, `tools/special_hits.gd`); `Tuning.BLAST_CAP`: a flashfire or Volatile corpse takes at most
half your HP, on every mode; summons take the mode's damage once (all modes above Normal). Mode multipliers, level leads, boss HP and blows unchanged.
**Other dungeons, one run each:** the Zenith Sovereign cost a skilled player 373% on Very Hard and 420% on Nightmare in bot time, Solarch 278% and 362%.
The reworked Matriarch (step 391) read 140% and 265% (31% and 60-97% before it). Hollow rooms 59-422% on Very Hard, 96-641% on Nightmare, the Thornwarden's 384% and 487% (954% and 776% before).
Crucible rooms 20-134% on Very Hard (one at 427%), 20-209% on Nightmare (one at 555%); Specimen Zero 250% and 236%, the Custodian 169% and 191%, Patient Nine 48% and 159%.
**Still open:** Leviathan runs swing (Hard 410-1384%, Nightmare 769-1371%). Sluiceguard's room is the heaviest on both modes. The bot never dodges what puts a status on it, so poison and burn
read high. The two builds are estimates until someone plays there; fields, Lunarch and Astrarch were not run.

### The Aether Fault ceiling (step 407)
Whole Faults in the real scene (`tools/fault_ceiling.py`: six rooms, the Warden, 11 minutes), Lv 99, Pyrefang crit build, swinging 60% of the time.
**Clock limit** = the tier a player who is never knocked out closes on the last second, median of 3 layouts (2 for the rows marked *).

| Build | Clock limit (each layout) | Played for real, able to fall |
|---|---|---|
| Entering Nightmare, `expected` (Delta) | **0.5** (-3.9, 0.5, 0.9) | |
| Entering Nightmare, `strong` (Epsilon) | **2.0** (1.7, 2.0, 3.9) | tier 1: 4 of 5 |
| Finished Zeta | **5.8** (5.8, 5.8, 6.5) | |
| Finished Omega | **8.2** (6.3, 8.2, 8.9) | tier 6: 3 of 3, tier 8: 1 of 3 |
| ... ascended | **8.7** (7.0, 8.7, 9.1) | |
| ... and Pure-cut | **9.2** (8.7, 9.2, 11.6) | |
| ... and Aetherforged | **9.9** (7.0, 9.9, 11.2) | tier 7: 3 of 3, tier 9: 3 of 3 |
| Omega, burn / Magmaul / tank * | **9.9 / 8.5 / 5.4** | |
| Omega, never stops swinging * | **11.9** | |
| Everything, burn, never stops swinging * | **15.9** | |

- **The ceiling is about tier 10**, not GDD 11's guess of 40. It is the clock: hitting is 87% of a run (74-96%), and HP grows 18% a tier, so twice the damage is worth four tiers.
- **The expected build can't close tier 1 in time** as it enters Nightmare. Faults open only after the Sovereign falls there, so a real first key is later and stronger; nobody has measured that build.
- **Tech is no gap:** a Fault gave about 100 tech from 1,370-1,580, 80 at 1,900, 60 at 2,600 (Slash): about 6 more Faults to Zeta, then about 10 to Omega.
- **How far to trust it:** layouts swing a build by about 2 tiers; the finished builds are assumed, not saves; spells, parry and guard triggers aren't played. The bot's damage a second matches `power_table.gd` (7,100 against 7,152).
  "Able to fall" takes 30% of the skilled model's Warden blows, because that model puts the Normal Leviathan at 630% of max HP and the owner cleared it on 0-2 disks. The clock limits don't depend on it.
- **Chips past Gamma (step 436, `set=chips`):** the last build (ascended, Pure-cut, Aetherforged) at tier 10, five layouts, each with another Warden, the same five for each chip set.
  Against Gamma chips, damage per second of hitting rises **8% with Delta chips and 20% at Delta +5**: about **0.5 and 1.1 tiers**, as planned. Clock limits, median of five: 10.9 Gamma, 11.8 Delta, 11.2 at +5;
  single layouts swing by up to two tiers (one +5 run was slower than its Gamma run), so trust the damage figures over these. Nothing was tuned.
- Nothing was tuned. The owner keeps the ten-tier ladder for now (22 Dec 2026). **Still open:** Overload shares `OVERLOAD_HP_BASE` ; measured in step 431.

### Balance pass (step 431): fields, Lunarch, Astrarch and Overload; measured, nothing tuned
`tools/hard_pass.py`: a mortal bot (real HP, the skilled player's odds per blow, 10 disks, swinging 60% of the time), three runs a case. A fall is a knock-out.

| Fields, all four regions | Hard | Very Hard | Nightmare | Target (GDD 22) |
|---|---|---|---|---|
| Regular dead, s: thin | 2.9-5.6 | 4.0-**8.1** | 5.0-**9.0** | 1-6 |
| ... expected | 1.9-3.5 | 2.2-**4.5** | 2.3-**4.6** | 1-4 |
| ... strong | 1.0-2.3 | 1.1-2.7 | 1.5-2.5 | 0.7-3 |
| Median falls a route: thin / expected / strong | 2-6 / 0 / 0 | **4-30** / 0-1 / 0 | 1-19 / 0-1 / 0 | |
| Thin build's fights lost with a Super Elite in them | 8 of 14 | **17 of 21** | 13 of 25 | |

- **Very Hard is harder than Nightmare on a thin build in every region:** `ELITE_MODE_DMG` eases Elites on Nightmare only (the likely cause). The expected build lost no fight without an Elite or Super Elite in it.

| Royals, median fight s (thin / expected / strong) | Hard | Very Hard | Nightmare |
|---|---|---|---|
| Lunarch | 299 / 162 / 81 | 476 / 188 / 101 | 504 / 256 / 108 |
| Astrarch | 208 / 174 / 114 | 246 / 169 / 115 | 359 / 228 / 133 |

- Every phase lasted 16 s or more and showed its moves; one fall in 54 fights, biggest blow 48%. Nothing to change.

| Overload, runs cleared (Spire + Hollow) | Clears | Stops |
|---|---|---|
| Expected | level 0: 4 of 6 | 1: 2 of 6; 2: 0 of 6 |
| Strong | 2: 6 of 6; 4: 4 of 6 | 6: 1 of 6; 8: 0 of 6 |
| Finished Omega | 5-9: 17 of 18; 11: 4 of 6 | Spire 15: 0 of 1 |
| ... ascended, Pure-cut, Aetherforged | 7, 9: 12 of 12; 11: 3 of 6; 14: Hollow 3 of 3, Spire 0 of 3 | Spire 20: 0 of 1 |

- **"Stops" = five falls in one room.** It is nearly always one room with a long-lived Elite, not the boss. Single tries at Spire 8 (best build) and 10 (Omega) were lost too.
  Aether Faults (step 407) end at 0.5 / 2.0 / 8.2 / 9.9: Overload has no clock, so all but the first go a little further.
- Spire, strong build, levels 0 / 4 / 8: regular kill 2.2 / 4.7 / 9.7 s, damage taken 102 / 212 / 369% of max HP a minute of fighting. Shards **a minute** stay flat or fall (15,300 / 15,000 / 11,400), since runs get longer.
- **How far to trust it:** assumed builds, one weapon line (Pyrefang crit), a bot; two dungeons. The Hollow runs that hit the bug of step 456 were replayed. **Then (step 458, owner):** the caches
  moved from 25 / 50 / 100, past every build, to 5 / 10 / 15. The owner leaves Very Hard's Elites as they are for now (offered: ×0.85).

### Balance pass (step 105, P1): Very Hard opens
Very Hard unlocks once the Leviathan falls on Hard (`PlayerProgress.mode_unlocked`, no new state). Steps up: siege walkers
x1.35 (Hard 1.2, `GateSiege.VERY_HARD_SPEED`), Leviathan gaps/dives/pipes x0.72 (Hard 0.85), six mire patches at once (four),
Spout Pups wind up x0.75. HP and damage stay x2.2 (`MODE_ENEMY_*`); `hits_table.gd` prints 0 below the minimum at Very Hard Lv 31.
`BALANCE_VERY_HARD=1` makes `balance_run.gd`'s Hard run play Very Hard (three `--spire` runs, bot at Lv 30 but with the
Lv 14 Normal-clear kit, so a gear-starved floor, not a player who cleared Hard). Median share of max HP taken:
rooms A/B/C/sluice/open 930-1400% (skilled 330-490%), side 620% (230%), trial 550% (185%), boss 2820% (skilled 760%).
Run time 860-910 s, boss fight 80-120 s. Read: against that kit Very Hard is not survivable (about 2x the Hard report), but
the kit is the problem, not the multipliers: a real entrant has Gamma+ gear and Lv 30+ stats from the Hard clear. Nothing
was tuned. **Still open:** rerun with a bot that carries Hard-run loot (a chained Hard-then-Very-Hard run) before touching `MODE_ENEMY_*`.

### Balance check (step 128): armor archetypes
Three `--spire` runs before (main at the step 128 claim) and three after the armor archetype pass
(GDD 06: Bark Alpha DEF 18 → 26, Tide 10 → 6, Cinder 14 → 10; own resists scale; Scout haste).
Normal medians, share of max HP taken, skilled / dodger:

| | A | B | C | Side | Trial | Sluiceguard | Paths |
|---|---|---|---|---|---|---|---|
| Before | 21 / 33% | 31 / 50% | 43 / 64% | 17 / 19% | 13 / 22% | 34 / 61% | 53 / 71% |
| After | 17 / 32% | 15 / 25% | 35 / 77% | 23 / 31% | 14 / 26% | 29 / 51% | 60 / 76% |

- Every room moved inside the run-to-run spread (B's "after" runs were 181 / 30 / 41%), and the
  direction is a few percent less damage, as the formula predicts for Bark's +8 DEF (about 3-4%).
  Nothing was tuned.
- The bot wears the highest-DEF pieces, so this checks only the Bark build: Scout haste and the
  Tide/Cinder trade-offs are not exercised. Hard figures from `--spire` aren't usable (no forge or
  evolution) and were not compared.

### Aetherworks regulars hit harder (step 370)
The power table (GDD 22 "Build progression") showed the expected build surviving 56 plain blows entering region 3, against 27 in region 2 and 21 in region 4:
step 360's damage climb began at Lv 44, over region 3's floor (38). It is now `Tuning.REGULAR_DMG_CLIMB`: x1 to Lv 36, x1.9 at 38, x2.8 at 54 and above.
Lv 36 and below and 54 and above are unchanged, so regions 1, 2 and 4 and the harder modes hit as before; bosses never use it.

One bot run each on the expected build (Lv 41), skilled player's share of max HP:

| | Before | After |
|---|---|---|
| Plain blows survived, entering (Pyrefang / Magmaul) | 56 / 82 | 27 / 40 |
| Crucible rooms (halls, labs, generators, tanks, reactor) | 3-37% | 11-31% |
| Custodian's room / Zero's room | 50% / 71% | 91% / 48% (one run each: bosses swing) |
| Skilled would-be KOs, disks | 0, 2 | 0, 3 |
| Grounds field, whole route | not measured | 126%, 0 KOs, 1 disk |

Rooms stay under region 1's accepted 45-51%. 

**Patient Nine (step 374, owner's call):** the expected build killed it in about 18 s of hits, before its pipe burst and hub slam came round,
so its HP goes x5 to x10 (`PN_HP_MULT`) and phase 2 opens on the slam. It now takes about 42 s (as long as Zero), uses every move without the bot holding it, and costs a skilled player 19% of max HP, no KO.

### Balance pass (step 201): Gloamfen's Normal floor +4 (superseded by step 209's bands below)
Playtest: "Normal is barely a challenge; make zone 2 quite a bit harder, maybe a higher start level."
`Tuning.GLOAMFEN_FLOOR_BONUS = [4, 0, 0, 0]` (`RegionDef.floor_bonus`, applied in `TestArena.build_field`
/ `build_dungeon`): on Normal the field is Lv 20–21 and Blightroot Hollow 20–30 (was 16–21 / 16–30); the
Thornwarden (+2) meets you at 22, the Matriarch (+3) at 23. The Blight Siege keeps the plain band (Lv 16
walkers, Blightheart 8640 HP): with +4 the heart had 10176 HP and the bot lost the siege in 1 of 2 full runs. Only the floor moves, so Hard and up keep
their bands and shifts; region 1 is untouched (`test_gloamfen_floor.gd`).

`tools/hits_table.gd`, the Gloamfen entry fixture (Lv 11, Common Alpha axe), strongest swing, no crit:

| Kind | Normal (16 → 20) | Rare | Elite | HP (N) | STR (N) |
|---|---|---|---|---|---|
| Gloomtoad | 8 → 10 | 22 → 27 | 47 → 59 | 713 → 833 | 75 → 87 |
| Leechling | 2 → 2 | 4 → 5 | 8 → 9 | 220 → 260 | 35 → 41 |
| Rootstalker | 8 → 10 | 22 → 27 | 46 → 57 | 870 → 1026 | 64 → 75 |
| Sporewing | 8 → 10 | 20 → 25 | 43 → 53 | 938 → 1109 | 67 → 77 |
| Hollowstump | 10 → 13 | 27 → 34 | 59 → 74 | 977 → 1151 | 68 → 79 |
| Bogmarshal | 11 → 13 | 29 → 36 | 63 → 79 | 1005 → 1177 | 74 → 86 |

- About +17% HP and +15% damage per regular. 0 rows under the GDD 09 minimums before or after.
- Bosses: Thornwarden HP 3170 → 3610 and STR 78 → 89. Matriarch HP 8400 → 9400 and STR 95 → 109 (+12–14%). No boss rule changed.
- Side effects: XP, shards and gold per kill +25% (`Tuning.ENEMY_*_PER_LEVEL` × level). Tech gain per hit is higher for an under-level player (the
  level-gap factor goes from 1.25 to 1.45, capped at 1.5). The loot grade is unchanged (Lv 16 and 20 are both Beta).
- Bot (`--region gloamfen --at dungeon`): Thornwarden 55 s before, 69 and 60 s after. Matriarch 90 and 70 s after.
  One of two runs after left valve 1's room uncleared; the rerun passed. Watch for it.
- Still open: `balance_run.gd` has no region-2 path, so the hits table is the only Gloamfen balance check (no share of HP
  taken per room). Whether the siege should take the bump too. Judge the feel in the next playtest.

### Levels (step 209): Gloamfen +6 and region 1 +2, on every mode
Owner's call, no balance pass: zone 2 two levels harder again on Normal, zone 1 two levels harder, and Hard
and up raised to match. **Region 1:** `DrownedSpire.ZONE_MIN/MAX` 3–17 (was 1–15) and `SaltmereFlats.ZONE_BAND`
3–8 (was 1–6); the widths are unchanged, so Hard is 18–32, Very Hard 33–47, Nightmare 48–62 in the Spire,
and Saltmere's Gate Siege (which reads the field band) moves with it. **Gloamfen:**
`Tuning.GLOAMFEN_LEVEL_BONUS = [6, 6, 6, 6]` (`RegionDef.level_bonus`, which replaced `floor_bonus`) moves each
whole band up 6, so the band widths and the mode shifts are what they were before step 201.

| Mode | Field | Blightroot Hollow |
|---|---|---|
| Normal | 22–27 (was 20–21) | 22–36 (was 20–30) |
| Hard | 28–33 (was 22–27) | 37–51 (was 31–45) |
| Very Hard | 34–39 (was 28–33) | 52–66 (was 46–60) |
| Nightmare | 40–45 (was 34–39) | 67–81 (was 61–75) |

The Thornwarden (+2) and the Matriarch (+3) sit on top of the Hollow's floor. Above the floor, enemies match
the player's level up to the band's top, which is now 6 higher too. The Blight Siege still uses the plain band
(`GloamfenField._build_siege`). Not measured; judge it in the next playtest (`tools/hits_table.gd` for hits).
