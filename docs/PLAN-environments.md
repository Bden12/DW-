# Richer, more varied environments (plan, step 626; Saltmere Flats first)

**Status: all four fields have the richer look: Saltmere (EN1 to EN4, steps 628, 629, 634), Gloamfen (step 640), the Aetherworks (step 643) and the Skyreach (step 656, section 15). Open: frame rates on the owner's PC, Saltmere's own stretches (EN5, EN6) and the last check (EN7).** Seen in the game's own camera at a0c3d01a (steps 622-624 in), 16 views of Saltmere; counts measured there.
The other three regions were not rendered for this plan.

Decided by the owner (30 Dec 2026): bring the scenery's detail up towards the enemies'; make places richer and more varied; pay with the draw calls step 622 gave back; Saltmere goes first.

**The aim: two pictures from different legs of the walk can't be mixed up, and an enemy no longer looks pasted onto the ground.**

## 1. What is wrong now
![Six places along the track](screenshots/s626-saltmere-walk.jpg)

| # | What you see | Where | Why |
|---|---|---|---|
| 1 | **The ground is smooth paint.** Blurry green and brown under carved shell and bristled fur. It fills most of every picture | everywhere; worst beside an enemy (below) | `ground.gdshader` only changes colour: no bumps, one roughness (0.95) |
| 2 | **Every leg is the same place.** Pictures 2, 3 and 4 differ only by what stands on them. Nothing says salt, coast or drowned kingdom | canyon, both banks, lake path, gate yard | one recipe for all meadow: the same tufts, flower dots and pebbles, spread evenly |
| 3 | **Grass is sprinkled, not grown.** Lone star-shaped tufts at even gaps, no drifts, no bare or tall areas | all meadow | `_build_grass`: ten tufts a 5 m cell, three near-identical shapes |
| 4 | **The track is a flat ribbon.** Its faint ruts always run north-south, so on the long east-west legs they cross the road like stripes. Its stones are identical white dots | both river banks, first meadow | ruts and stones are drawn by world position, not along the track |
| 5 | **Trees are balloons**: smooth lobes, no leaves | canyon, groves, cliff tops | `tree_a/b/c`: plain lobes, 640 triangles |
| 6 | **Rock is clean facets with drawn lines.** Good shapes, no surface. Thin **green lines** float along the big cliff (a fault), and chasm edges are ruler-straight | first meadow, wide view below | kit rocks carry no baked shading (enemies do); `cliff.gdshader` has no bumps |
| 7 | **Water meets sand in a jagged cut**: no foam, no wet edge | river, lake | the ground is cut away against a 1 m mask |
| 8 | **The track stops for about 5 m at the lake's bloom**, then starts again | picture 5 | `_on_track` doesn't count the bloom's cell |

What already works, and stays: the approved light, cliff outlines, the aqueduct, the gate, the ruins' dark stone.

| Beside an enemy | Wide |
|---|---|
| ![Beside an enemy](screenshots/s626-saltmere-enemy.jpg) | ![Wide](screenshots/s626-saltmere-wide.jpg) |

## 2. Two findings that shape the plan
**Enemy detail costs no texture files.** A Gristlehop is shading baked into the mesh plus three small noise tiles the game makes for itself (`ModelLibrary.rough_skin`). The same trick on ground, rock and bark adds almost nothing to the download.

**Triangles are the tight limit, not draw calls.** Each kind of scenery is one batch covering the whole 225 m map (`FieldArea._flush`), so the game draws nearly all of it wherever you stand. Cutting the batches into 25 m squares spends draw calls and saves triangles.
Measured on the same frozen frame, High, 1600x900, seen + shadows:

| View | Draw calls, now → in squares | Triangles, now → in squares |
|---|---|---|
| first meadow | 864 → 1,079 | 1,548k → 841k |
| river bank, west | 741 → 939 | 1,478k → 740k |
| north bank | 964 → 1,189 | 1,533k → 815k |
| gate yard | 496 → 671 | 1,271k → 521k |
| wide, river | 1,243 → 1,472 | 1,421k → 720k |
| wide, north | 838 → 1,157 | 1,400k → 751k |

So about 175-320 draw calls buy back 650-750k triangles, and that is what pays for the new scenery. It was tried in a throwaway script; EN1 built it with 35 m squares and checked that no pixel changes.

## 3. The changes, ranked by what a player notices for the cost
| Rank | Change | Notice | Cost |
|---|---|---|---|
| 1 | Ground with relief: grass, trodden earth, sand, salt; a track with ruts along it and mixed stones | every second | GPU time per pixel; no triangles or draw calls |
| 2 | Six stretches with a character of their own (below) | every leg | the largest share of the triangles |
| 3 | Grass in drifts: short, tall, dry and bare areas, 3-4 new plants | every second | triangles |
| 4 | Rock with baked shading and bumps; broken chasm edges; the green lines gone | at every cliff | little |
| 5 | Trees with leaf clumps, bent by the sea wind | at groves and cliff tops | triangles and their shadows |
| 6 | Shoreline: foam line, wet sand, smooth edge | four of the six stretches | GPU time per pixel |

**The six stretches** (same palette and sun; what grows and lies there changes):
| Stretch | Character |
|---|---|
| Canyon and first meadow | windswept moor: heather (dusty, not violet), yellow gorse, low cairn stones |
| Marsh | tall reed beds, black pools, sunken posts |
| South bank | salt flats: pale cracked salt pans, driftwood, tide wrack |
| North bank | the drowned kingdom: old paving showing through the grass, wall footings |
| Lake and pass | ferns and tall dry grass, gull-white rocks, feathers |
| Gate yard | barnacled flagstones, kelp; the plainest ground, because the siege is fought there |

## 4. Rules for every row
- **Warnings win.** No red, safe blue, violet or glow in scenery. Ground light and dark stay within today's range. Within 9 m of a pack, event spot, ambush, trip zone or Ordeal, and across the siege yard and lanes: nothing taller than 0.35 m, and calmer ground.
- **Enemies stay the sharpest thing.** Ground relief at about half the strength of an enemy's hide.
- **Paths, collision and `MAP` stay as they are.** New pieces are soft (plants), flat (paving, salt) or stand on ground that is already blocked. Jump courses are untouched. Anything solid waits for the owner's answer (section 8).
- **Shared things default off.** `ground.gdshader`, `cliff.gdshader` and the field kit also draw the camp, the Dell, the title and the other regions: new shader switches default to today's look, new trees are new pieces chosen by `theme.trees`.
- **Dice:** new dressing has its own generator with a fixed seed (as `AmbientLife.field` has), after everything else is placed, so events, packs and seeded bot runs don't shift. Before and after pictures need `Sim.repeat(626)` before the game loads, or the field differs each time.
- The approved light is not touched. Judge in Vulkan.

## 5. The budget (High, 1600x900, seen + shadows)
| | Now | In squares | Ceiling for this plan | Standing budget ([perf](perf/README.md)) |
|---|---|---|---|---|
| Play views, draw calls | 496-964 | 671-1,189 | **1,500** | 2,000 |
| Play views, triangles | 1.27-1.55M | 0.52-0.84M | **1.1M** | 1.2M |
| Wide view, draw calls | 1,415 (2,590 before 622) | about 1,650 | **1,800** | 2,000 |
| Wide view, triangles | 1.42M (over) | 0.72M | **1.1M** | 1.2M |
| Crowd, draw calls | 1,410 (3,726 before 622) | not measured | **2,000** | 3,500 |
| Crowd, triangles | 2.62M at step 485 (over) | not measured | **no higher than before the row** | 1.6M |
| Video memory | 321 MB textures, 82 MB meshes | - | **+12 MB and +8 MB** | none set |
| Download | 199 MB zipped (step 628's build); `art/field` models 0.8 MB | - | **+1.5 MB Saltmere, +5 MB all four regions** | none set |

If a row goes over, thin its plants or pieces; don't raise the ceiling.

**What only the owner's PC can tell** (no graphics card in the cloud, so the ground's per-pixel cost is invisible here):
- Frame rate, 1% low and GPU ms for `meadow,vista,crowd`, before and after, at 1920x1080 on High, then on Low. Target: 60 fps, 1% low above 45, GPU ms no more than 15% up.
- The time to enter Saltmere, and whether walking the track stutters.
- Command: `godot --path . --script res://tools/benchmark.gd -- meadow,vista,crowd frames=600 out=<file>`.
- The ground works out 42 noise samples for every pixel today. If GPU ms rises, swap some for noise-tile reads first.

## 6. The rows
One fresh session each. Take the next free step number (`tools/sh/branches.sh`) and name the row in the claim.

| Row | What | Size | Needs | Status |
|---|---|---|---|---|
| **EN1** | **Pilot:** canyon to the first chasm bridge | M | owner's OK | ✅ step 628 |
| **Owner gate** | Before and after pictures, a Windows build, frame rates on the PC | - | EN1 | ☐ |
| **EN2** | Ground, track and grass over all of Saltmere; batches in squares for every field | M | the gate | ✅ step 629 |
| **EN3** | Rock, cliffs and chasm edges | M | EN2 | ✅ step 629 |
| **EN4** | Trees and tall plants | M | EN2 | ✅ step 634 |
| **EN5** | Stretches, south half: moor, marsh, salt flats | L | EN3, EN4 | ☐ |
| **EN6** | Stretches, north half: drowned kingdom, lake and pass, gate yard | L | EN5 | ☐ |
| **EN7** | The whole field checked and trimmed to budget | S | EN6 | ☐ |

`field_area.gd` is shared by EN1 to EN6: **one session holds it at a time** (step 623, which also changed it, is on `main`).

| Row | Files it touches |
|---|---|
| EN1 | `scripts/world/field_area.gd` (`_flush`, `_build_grass`), `saltmere_flats.gd`, `scripts/visuals/env_materials.gd`, `shaders/ground.gdshader`, `shaders/cliff.gdshader`, `tools/blender/build_vegetation.py`, `art/field`, new `tools/saltmere_tour.gd`, new `tests/unit/test_field_look.gd` |
| EN2 | as EN1 without the cliff shader and Blender, plus `_paint_mask` and `_on_track` in `field_area.gd`, `water.gdshader` |
| EN3 | `tools/blender/build_field_props.py`, `art/field`, `cliff.gdshader`, `field_kit.gd`, `field_area.gd` (`_build_cliff_faces`, `_terrain_chunk`, `_build_chasms`), `test_field_kit.gd` |
| EN4 | `build_vegetation.py`, `art/field`, `foliage.gdshader`, `field_kit.gd`, `saltmere_flats.gd` (`THEME.trees`), `test_field_kit.gd` |
| EN5, EN6 | `saltmere_flats.gd` (`_build_dressing`), new `scripts/world/saltmere_dressing.gd`, `build_field_props.py`, `build_vegetation.py`, `art/field`, `ground.gdshader`, `test_field_look.gd` |
| EN7 | numbers only, `docs/perf/README.md`, `docs/art/README.md` §6, GDD 09 |

## 7. The prompts
### EN1 Pilot: one stretch, before and after
```
Use lean-session, session-sync, field-area and benchmark. Plan: docs/PLAN-environments.md, row EN1 (read sections 2, 4 and 5 first). Check no open branch holds scripts/world/field_area.gd.
Only the canyon and first meadow, up to the first chasm bridge (map columns 12-26, rows 28-38); the rest of Saltmere and every other place looks as today, fading over about 5 m.
1) tools/saltmere_tour.gd: Sim.repeat(626), one load, a picture and the draw calls and triangles (seen, shadows) per spot, HUD hidden, packs stopped. Cells (column,row) from the game camera (14 m back, 55 degrees): 22,37 22,33 19,31 15,31 9,25 16,21 33,21 39,19 31,14 12,11 12,5 22,3; wide (48 m back, 38 degrees): 30,21 (turned 25 degrees) 18,31 24,13; and 22,33 at 7.5 m, 40 degrees, a Rustcarapace and a Gristlehop beside the player. Take the before set first.
2) Batches in 25 m squares in _flush, switched on by Saltmere only. The picture must be pixel-identical on a frozen frame.
3) Relief on the ground and rock there: seamless noise tiles made by the game as in ModelLibrary.rough_skin, normals and roughness, about half an enemy's strength. Ruts follow the track, stones vary in size and tone.
4) Grass in drifts with bare gaps, plus heather and gorse (new pieces, budget 60 triangles each).
Keep MAP, collision and event rolls as they are.
Done: before and after pictures side by side of 22,33 19,31 15,31, the enemy one and the wide 18,31; four red warnings (circle, line, cone, overlapping) on the new ground in colour and in grey, as readable as before; counts inside section 5; tests (same colliders as before, nothing over 0.35 m within 9 m of the pack, other fields unchanged); field_audit saltmere clean; the bot run scope.py names. Then a Windows build and the benchmark command of section 5 for the owner. Stop there: EN2 waits for their answer.
```
### EN2 Ground, track and grass everywhere in Saltmere
```
Use lean-session, session-sync and field-area. Plan: docs/PLAN-environments.md, row EN2. Only after the owner has judged EN1; use what they said.
The approved ground, track and grass over the whole field, calmer in fight ground and the siege yard. Batches in squares for all four fields (pictures identical there). Smooth shoreline with a foam line and wet sand; no blue glow. If the owner said yes: paint the track through the lake's bloom cell (paint only: on_track, walking and events must not change).
Done: the 16 tour pictures before and after; counts for all four fields inside the standing budget or no worse than before; the warnings picture on grass, track, sand and mire; field_audit clean for all four; tests and the bot run scope.py names.
```
### EN3 Rock, cliffs and chasm edges
```
Use lean-session, session-sync, field-area and creature-model (its Props part). Plan: docs/PLAN-environments.md, row EN3.
Boulders and cliff pieces get baked shading as vertex colour (kit.py paint_hide is the enemies' version) and the relief of EN1; two more cliff pieces and two more boulder shapes. Find and fix the thin green lines along the first meadow's north cliff (tour 18,31 wide). Chasm edges get a broken lip that never stands past the invisible wall. The camp, the Dell and the title use these pieces too: show each before and after.
Done: tour pictures; a face piece still buried at its back; collision unchanged (field_audit, test_field_kit); counts inside section 5.
```
### EN4 Trees and tall plants
```
Use lean-session, session-sync, field-area and creature-model (its Props part). Plan: docs/PLAN-environments.md, row EN4.
Three new Saltmere trees (new ids, chosen by THEME.trees; tree_a/b/c stay for the camp): leaf clumps instead of balloons, bent one way by the sea wind, at most 900 triangles, trunk foot 0.28 m so the collider still fits. Fern, tall dry grass, reed bed (60 triangles each at most). Shadows from the crown, not from each leaf.
Done: grove and cliff-top pictures from the game camera; no tree hides the player where today's doesn't; counts inside section 5; tests.
```
### EN5 The south half's stretches
```
Use lean-session, session-sync and field-area. Plan: docs/PLAN-environments.md, row EN5 (sections 3 and 4). Model: GloamfenField._build_dressing.
SaltmereDressing: a table of stretches by map rectangle (plants, share, ground tint, pieces), blending over about 8 m. Build moor, marsh and salt flats. Solid pieces only as the owner answered in section 8, each with a matching collider and clear of the route, packs, events, waysides, the course and the Ordeal.
Done: tour pictures in which the three stretches can't be mixed up; four warnings on the pale salt; field_audit, quiet_audit and the wayside tests clean; counts inside section 5; the bot run scope.py names.
```
### EN6 The north half's stretches
```
Use lean-session, session-sync and field-area. Plan: docs/PLAN-environments.md, row EN6 (sections 3 and 4). Add drowned kingdom, lake and pass, and gate yard to SaltmereDressing.
The yard is the plainest: flat pieces only, nothing on the lanes, plinths or sap pods.
Done: as EN5, plus screenshot_siege pictures with the last wave on its lanes, every lane and warning readable; siege1 counts no more than 10% up.
```
### EN7 The whole field, checked
```
Use lean-session, session-sync and benchmark. Plan: docs/PLAN-environments.md, row EN7.
Bench meadow, vista, crowd, flock and siege1 one at a time against section 5; trim what is over. The 16 tour pictures against EN1's before set. Low and Medium: still the same place, warnings readable. Write art README section 6, GDD 09 and the perf README; add what the rows taught to the field-area skill.
Done: the tables, a Windows build, and the owner's frame rates.
```

## 8. For the owner to decide (all four answered yes, 30 Dec 2026)
| Question | Recommendation |
|---|---|
| How much ground detail? The art guide says "no realistic texturing" | **Clear relief at half an enemy's strength**, still painted-looking. The pilot shows it; the guide's line is updated if you like it |
| Six stretches with a character each? | **Yes**, one sun and one palette, different plants and ground |
| May EN5 and EN6 add a few solid things beside the track (driftwood, wall footings), with colliders? This is the one change to collision | **Yes, up to about 20**, never in fight ground or on the track. A no means plants and flat pieces only |
| Join the track where it stops at the lake? | **Yes**, paint only; walking doesn't change |

## 9. How the other regions follow (sketch; plan each when it starts, from its own pictures)
They get relief and batches in squares almost free after EN2; each then needs its own ground, plants and stretches, about three or four rows.
- **Gloamfen next:** it already has swamp dressing, so it needs surface first: wet peat, bark, moss; then stretches (mere shore, dead wood, Stilthome).
- **Aetherworks:** broken concrete, rust, moss in the seams; stretches by campus quarter. Dressing has no red or blue there.
- **Skyreach last:** lit by night, so relief must read under the moon: pale stone, star-dust road; stretches by isle.
- Dungeons and the camp are outside this plan.

## 10. What the pilot built (EN1, step 628)
![Before and after](screenshots/s628-pilot-track.jpg)
![Wide](screenshots/s628-pilot-wide.jpg)
![Warnings, in colour and without](screenshots/s628-pilot-warnings.jpg)

- **Relief** (`relief.gdshaderinc`, four 512-pixel noise tiles the game makes for itself): grass, trodden earth and rock, only inside `theme.relief` (`SaltmereFlats.PILOT`), fading over 5 m. Ruts follow the track (the mask's alpha is the distance from its middle); stones differ in size and tone.
- **Drifts** (`FieldArea._build_drifts`): low grass, heather and gorse (34-56 triangles each), nothing over 0.35 m within 9 m of a fight. Own fixed dice; the old tufts' rolls are still made, so events, colliders and everything outside the stretch are as before.
- **Batches in 35 m squares** (`FieldArea.batch_square`, Saltmere only): `LOOK=check` shows 0 changed pixels. 25 m squares put the widest bench view over the ceiling (1,900 draw calls).
- **See it:** `tools/sh/render.sh saltmere_tour <dir> [spots]`, with `LOOK=old` for before.
- **Counts:** [perf README](perf/README.md), step 628. Every view is inside section 5's ceilings.
- **What it shows up:** the smooth balloon trees and the clean cliff facets now stand out (EN4, EN3), and from far away the meadow is calmer than before, because the old light tufts are gone: EN2 should add contrast between drifts. Without colour, thin warning outlines are slightly less crisp on the grass, still readable.
- **Not known:** frame rate and GPU time. Relief adds 6 texture reads a pixel to the ground and 8 to rock, inside the stretch. The owner's PC has to say.

## 11. All of Saltmere, and the cliffs (EN2 and EN3, step 629)
![Cliffs](screenshots/s629-cliffs.jpg)
![The field](screenshots/s629-field.jpg)

- **The look over the whole field** (`SaltmereFlats.LOOK`): drifts are brighter at their heart, so the meadow reads from far away; the siege yard and lanes are the thinnest, and everything there stays under 0.35 m.
- **Shoreline:** wet, darker sand and a slow foam line, in the ground shader. The track is painted on through the lake's bloom (`_track_painted`, paint only).
- **Cliffs** (`crag_a` to `crag_d`, chosen by `theme.cliffs`): jointed blocks that step back in ledges, 1,490 triangles, with baked light in the vertex colour (R open, G worn edge, B may grow turf). Soft uneven beds, water streaks, lichen and moss instead of drawn lines.
- **Chasm edges** (`rim_a`, `rim_b`): a broken ledge of bare rock on the drop's side of the invisible wall.
- **The green lines** were the flat top of each old cliff piece, which the shader grew grass on. Fixed in `cliff_a` to `cliff_c` too, so the camp, the Dell, the title and Gloamfen lose them as well.
- **Batches in squares in all four fields.** `lod_bias` keeps the full models: the engine's coarse copies shaded the Aetherworks' rooftop units badly. Same picture: exact in Saltmere and the Aetherworks, rounding (1 of 255) in Gloamfen, 45 pixels on one tree tip in the Skyreach.
- **Left out of EN3:** new boulder shapes; the boulders have the new surface only. The chasm's end wall is still plain terrain.

## 12. Trees and tall plants (EN4, step 634)
![Trees and tall plants](screenshots/s634-trees.jpg)

- **Three trees of Saltmere's own** (`wind_tree_a` to `c`, `theme.trees`): crowns of 640-825 leaves over a dark core, all bent east by the sea wind. About 1,000 triangles (the plan said 900: smaller leaves looked right), but only bark and core cast shadows, so a view with trees costs less than with the balloons. `tree_a/b/c` stay for the camp and the Dell.
- **Tall plants** (`FieldArea._build_tall`, `theme.tall`): ferns at the foot of rock and round groves, dry grass in patches, reed beds along the water. None within 9 m of a fight or 3.6 m of the track's middle.
- The cliff tops' star tufts are low patches of grass now.
- **A batching bug found:** `_add` filed pieces by name and material, so every tree was drawn in the *first* tree's shape, and the same for tufts. Fixed where `theme.relief` is set (Saltmere). **For the owner:** fixing it in the other fields gives Gloamfen and the Aetherworks back their second swamp tree, and every field its other two grass tufts; it changes how they look.
- Counts: [perf README](perf/README.md), step 634.

## 13. Gloamfen (step 640)
![Gloamfen](screenshots/s640-gloamfen.jpg)

- **Saltmere's system in the fen's own stuff** (`GloamfenField.RICH`): relief on peat and rock with the puddles left flat and glossy, broken mossy crags, dull grass in drifts, moss cushions and sedge, ferns, reed beds along the mere, and three trees hung with moss (`fen_tree_a` to `c`). The flat mud plates along the shore are gone.
- **Nothing hides a trap:** no plant within 1 m of a root, spore trap or pool (`_drift_ok`, tested). Colliders, events and packs are unchanged.
- **Squares of 55 m** here: the fen's many kinds of dressing cost draw calls.
- **An old export fault:** Blender wrote our painted shading to the second colour channel and white to the first, the only one the game reads. So the light baked into Saltmere's crags (step 629) never showed. Fixed in both builders, and every piece since step 628 is rebuilt. **For the owner:** the pieces from before (`tree_*`, `tuft_*`, `swamp_tree_*`, `glowcap`, `lily_pad`, `cattail`) still show no shading; rebuilding them darkens the camp's and other regions' plants.
- **Step 629's own fault, fixed:** a cliff piece facing sideways had a dark slit along its top.

![Saltmere's cliffs with their baked light](screenshots/s640-saltmere-cliffs.jpg)

## 14. The Aetherworks (step 643)
![The Aetherworks](screenshots/s643-aetherworks.jpg)

- **The slabs carry it** (`campus_ground.gdshader`): concrete grain, worn joints, every slab with its own tone and tilt, rust and lichen bloom, a few sunk ones holding water. Tarmac has grain; the wild parts have the grass relief.
- **What grows back** (`AetherworksField.RICH`, `_drift_ok`): everything where the paving has gone, much along broken edges and wall feet, the odd sprig in a joint. New piece `ivy`, a flat creeping mat, also where flat green plates lay beside the road. Rubble along the broken edges, ankle-high, no collider.
- **Bare on purpose:** laser runs, vents, traps and the road (tested). Colliders, events and packs unchanged. No red or blue in the dressing.
- The buildings, dome and puzzle walls are as they were; the concrete banks have grain, streaks and moss.

## 15. The Skyreach (step 656)
![The Skyreach](screenshots/s656-skyreach.jpg)

- **The road is fitted star-stone** with gold dust in some joints (`ground.gdshader` `flags`); turf and stone have relief that reads under the moon; star-dust lies in grainy drifts, not soft blobs.
- **Plants** (`SkyreachField.RICH`): star flowers (`starbloom`, new), silver sedge, feather grass. None over an isle's edge, on a bridge or in an updraft; the tall ones stay out of the hook's lines (tested).
- **Trees of star-glass leaves** (`star_leaf_a`, `star_leaf_b`) stand where the old ones stood, drawn in batches.
- **Isle edges** are ragged ledges, at most about 0.4 m past the ground: you can walk off an isle, so a wider one would look safe to stand on.
- Colliders, events and packs unchanged. Bridges, sanctum doors, the orrery, the undersides and the night are as they were.
