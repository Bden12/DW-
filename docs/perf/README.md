# Performance

How ShardFall is measured, the budgets new work must stay under, and the numbers so far. Procedure:
the `benchmark` skill (`.claude/skills/benchmark/SKILL.md`). Tool: `tools/benchmark.gd`.

## What the benchmark measures
Six scenarios in the real game scene (camp, Saltmere Flats and the Drowned Spire are all built
at once, as in play). Each one: teleport, settle, warm up, then sample while the camera circles
the player once.

| Scenario | Where |
|---|---|
| camp | Frontier Camp spawn |
| meadow | the field's south bank, a pack nearby |
| vista | the widest field view (camera 48 m back): the most terrain and grass on screen |
| crowd | the meadow plus 16 extra enemies, all awake and fighting (12 before step 45 C) |
| flock | the meadow plus a Gullrake flock (9) and a Brinecrab Sentinel, all awake (step 39; 7 Gullrakes before step 45 C) |
| dungeon | Ambush room B, sealed, its wave in |
| boss | the boss arena, sealed, the boss awake |

Per scenario, the report has:
- fps (average and 1% low) and frame ms (p50/p95/p99/max);
- GPU ms and render CPU ms;
- script and physics ms;
- draw calls, objects and triangles (average and max).

The header has the adapter, resolution, VRAM and node count.

**Counts vs timings.** Draw calls, objects, triangles, nodes and VRAM depend only on the scene,
so they can be compared between any two runs. Timings only mean something on real hardware, and
only between runs on the same machine and settings.

## Budgets (counts, average over the camera circle)
Set from the first baseline plus about 15% headroom. Going over is a conversation, not a ban (see
the skill, step 4).

| Scenario | Draw calls | Triangles |
|---|---|---|
| camp, meadow, vista | 2,000 | 1.2M |
| dungeon, boss | 2,500 | 1.4M |
| crowd, flock | 3,500 | 1.6M |

Timing targets on real hardware (to be confirmed with the first measurements):
- 60 fps (16.7 ms) with a 1% low above 45 fps on a mid-range desktop GPU at 1080p;
- 30 fps on integrated graphics or the Steam Deck with SSAO and MSAA off.

## Baseline (counts) - 2026-12-09 (`baseline_llvmpipe.json`)
llvmpipe (software Vulkan) at 1600x900, Forward+, full look (SSAO, MSAA 2x, glow, fog, sun
shadows), no ink. 120 frames per scenario. Draw calls and triangles include the shadow and depth
passes.

| Scenario | Draw calls avg / max | Objects | Triangles avg / max | Enemies in world |
|---|---|---|---|---|
| camp | 1,274 / 1,636 | 1,274 | 927k / 994k | 21 |
| meadow | 1,657 / 1,849 | 1,657 | 1,012k / 1,059k | 21 |
| vista | 1,630 / 1,978 | 1,630 | 976k / 1,043k | 21 |
| crowd | 2,923 / 3,183 | 2,923 | 1,358k / 1,407k | 33 |
| dungeon | 2,099 / 2,300 | 2,099 | 1,157k / 1,317k | 38 |
| boss | 1,931 / 2,176 | 1,931 | 598k / 940k | 34 |

VRAM 393 MB, of which 239 MB is textures. The game has no image textures, so the 239 MB is
render targets: SSAO, glow, the shadow atlas and MSAA buffers at 1600x900. The scene has 4,114
nodes.

### What the baseline says
- **Enemies are the most expensive thing on screen.** The 12 extra enemies in `crowd` add about
  1,270 draw calls, roughly **105 per enemy**: one per mesh part and material slot of the
  Blender model, drawn again for the shadow and depth passes. A 12-enemy fight goes from 1,650
  to 2,900 draw calls. Merging each creature's slots into one vertex-coloured material, or into
  fewer meshes, is the biggest available saving (draw calls per enemy would drop several times).
- **Objects equal draw calls everywhere**, so there is no instancing benefit beyond what
  `DungeonDressing` and the foliage MultiMeshes already do.
- **The whole world is loaded at once:** the camp, the field and the Spire, with 21 field enemies
  alive even when standing in camp. Culling keeps most of it out of the draw list, but it still
  costs memory and script time. Streaming areas, or sleeping enemies far away, are options if the
  world grows.
- **Triangles are moderate**, about 1M including shadow passes. That isn't a concern for a real GPU.
- **Container timings:** about 400-580 ms a frame on llvmpipe. The software GPU dominates, so
  these numbers can't be used. On this driver the script time reads the same as the frame time
  (it includes waiting on the renderer), so don't use it here either.

## Measured on real hardware
None yet. Run on a real machine:
`godot --path . --script res://tools/benchmark.gd -- all out=/full/path/bench.json`
Then add a row here with the GPU, resolution, settings and the fps avg / 1% low per scenario.

## Step 39: the flock scenario (2026-12-09)
Same machine and settings as the baseline, 60 frames each. The benchmark now goes through the
Realm Portal before the field scenarios: since the camp became a hub of its own, `meadow`,
`crowd` and the rest had been measuring the camp side with no field loaded.

| Scenario | Draw calls avg | Triangles avg |
|---|---|---|
| meadow | 1,140 | 1,096k |
| crowd | 2,375 | 1,450k |
| flock | 3,205 | 1,583k |

The flock's eight bodies add about 2,060 draw calls to the meadow (about 260 each), the crowd's
twelve about 1,235 (about 103 each): hovering flyers cast their shadows across more cascades.
Within budget, but a fight shouldn't hold more than one flock.

## Step 45 C: denser fights (2026-12-10) - over budget
Same machine and settings, 60 frames each. Mob density rose about 30%: `crowd` now has 16 extra
enemies (was 12), `flock` 9 Gullrakes (was 7, the Hard swarm pack's size), and the meadow's own
packs are bigger too.

| Scenario | Draw calls avg | Triangles avg | Budget | Step 39 |
|---|---|---|---|---|
| crowd | 3,348 | 1,774k | 3,500 / 1.6M | 2,375 / 1,450k |
| flock | 4,283 | 1,918k | 3,500 / 1.6M | 3,205 / 1,583k |

- **Over budget:** flock by about 22% on draw calls and 20% on triangles; crowd by about 11% on
  triangles (draw calls within). Normal's real swarm (7 Gullrakes and a Hexlantern in the bigger
  meadow) would be roughly 3,700 draw calls.
- **Decision (user, step 45 C):** accept the denser fights and record the overage; the budgets
  stay. **Next performance step:** merge each creature's material slots into one vertex-coloured
  material (or fewer meshes), the saving named under the baseline above (about 105-260 draw calls
  per enemy today, several times fewer after). Rerun `crowd,flock` after it; both should be back
  under budget.

## Step 49: the Frontier Camp built (2026-12-11)
The prop kit (Blender stalls, portal, crates, conduits, kerbs; repeated pieces as MultiMesh),
holo signs and eight creature keepers. `camp`: draw calls 1,206 → 1,472 (+22%, inside the 2,000
budget), triangles 851k → 627k (−26%). The extra draw calls are the keepers' parts and each stall's
material surfaces (drawn again in the shadow pass); if the camp needs room later, keepers without
shadows or merged stall surfaces are the first savings.

## Step 76 E1: field vegetation (2026-12-14)
Trees (bent trunk, branches, six faceted leaf lobes; ~640 tris, was ~400) and grass tufts (15-21 tris,
was 5) are Blender pieces (`tools/blender/build_vegetation.py`), the ground shader gained lush/clover
patches, a worn track lip, wet-sand ripples and more stones. Real GPU (RTX 3080, 1600x900, 120 frames):
`meadow` 952k → 1,134k triangles, 1,424 → 1,378 draw calls, 75 → 94 fps; `vista` 893k → 1,153k
triangles, 1,504 → 1,886 draw calls (varies with the run: enemy counts), 73 → 78 fps. Both inside the
1.2M / 2,000 budget. A first pass with 800-tri trees and 40-tri tufts hit 1.49M and was cut back.
