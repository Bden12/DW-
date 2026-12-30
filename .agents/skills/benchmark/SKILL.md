---
name: benchmark
description: Measure EvoShard performance with tools/benchmark.gd: frame times, draw calls, triangles per scenario, feature cost toggles, budgets in docs/perf. Use for "how does it run", before/after adding geometry, enemies, lights, foliage or effects, or to find what is slow.
---

# Performance benchmark

Tool: `tools/benchmark.gd`. Runner for this container: `tools/sh/bench.sh`. Compare: `tools/sh/bench_compare.py`.
Budgets and the baseline: `docs/perf/README.md`.

## 1. Know what this container can measure
- The only GPU here is **llvmpipe** (software Vulkan), about 100 times slower than a real GPU and limited by the CPU.
- **Counts are real here:** draw calls, objects, triangles, nodes and VRAM depend only on the scene. Use them for every change.
- **Timings are not.** fps and ms here say nothing about a player's machine. Compare timings only between runs on the same machine with the same settings (A/B a feature toggle), and only as a rough guide.
- For real fps, the user runs it on their own machine (step 5). Never report container fps as how the game runs.

## 2. Run it
```
tools/sh/bench.sh                                     # every scenario (camp, meadow, vista, crowd, flock, dungeon, boss, gloamfen, hollow, aetherworks, crucible, skyreach, citadel, sovereign3), report /tmp/bench.json (~8 min)
tools/sh/bench.sh crowd,dungeon out=/tmp/after.json   # just the scenarios the change touches
```
- Scenarios:
  - `camp`
  - `meadow` (a field pack nearby)
  - `vista` (the widest field view: the most grass and terrain)
  - `crowd` (16 extra enemies awake and fighting; 12 before step 45 C)
  - `flock` (a Gullrake flock of 7 and a Brinecrab, awake: many cheap bodies at once; step 39)
  - `dungeon` (a sealed ambush room)
  - `boss` (the boss arena)
  - `siege1|2|3` (last wave with tier 2 wards) and `siegeN_heart` (step 429); by name only `siegeN_bare`, `siegeN_yard`; options `prim`, `nospores`; compare sieges with Godot's `--fixed-fps 60`, or the walkers are counted at different moments
- Each scenario: teleport, settle, warm up (`warmup=`, default 30 here), then sample `frames=` frames (default 120 here, 600 on a real machine) while the camera circles the player once.
- Run one benchmark at a time (memory), and not alongside renders or the smoke run. Run it in the background: `tools/sh/bench.sh > /tmp/b.txt 2>&1 &`.
- The table is printed and the JSON is written. Each scenario has fps avg and 1% low, frame ms p50/p95/p99/max, GPU ms, render CPU ms, script (process) and physics ms, and draw calls, objects and triangles (avg and max). The header also has the adapter, resolution, VRAM, node count and settings.

## 3. Find what costs what (feature A/B)
Same scenario, one feature off at a time, same machine:
```
tools/sh/bench.sh vista out=/tmp/v_base.json
tools/sh/bench.sh vista off=ssao out=/tmp/v_nossao.json
tools/sh/bench.sh vista scale=0.5 out=/tmp/v_half.json    # pixel-bound if this roughly halves GPU ms
python3 tools/sh/bench_compare.py /tmp/v_base.json /tmp/v_nossao.json
```
- **Shadows** (step 622): `tools/sh/render.sh shadow_view <scenario> out=<dir> vary=shapes` draws one stopped frame with and without `ShadowShape`; the pictures must match. A new kit or place: `ShadowShape.build(root)` once it stands; to take a model's shadow away use `ShadowShape.none(model)`, never `cast_shadow = OFF` in a loop over its meshes.
- `off=` takes `ssao,msaa,glow,fog,shadows,ink`. `scale=` sets the 3D render scale. `ink` turns on the ink outlines.
- The toggles exist to measure. Don't change the approved lighting look (AGENTS.md) because of a number. Instead, propose a graphics-quality option and ask the user.

## 4. Check a change against the budgets
1. Benchmark before the change (or compare against `docs/perf/baseline_llvmpipe.json`) and after it, using the same scenarios.
2. `python3 tools/sh/bench_compare.py before.json after.json`. On different machines only counts are compared. Counts more than 5% higher, or timings more than 10% worse on the same machine, are marked `REGRESSION`.
3. Check the budgets in `docs/perf/README.md`. If a scenario goes over:
   - **Draw calls / objects too high:**
     - batch repeated props into MultiMesh (`DungeonDressing` does);
     - merge static geometry (`TileLayout` wall runs);
     - share materials through `EnvMaterials`;
     - fewer material slots per creature (each slot is a draw call; ink doubles five of them);
     - `visibility_range_end` on small props and foliage.
   - **Triangles too high:**
     - the creature budgets (art README §5);
     - foliage density, or culling it by distance.
   - **GPU ms (real machine):**
     - fewer shader noise octaves (`common.gdshaderinc` `fbm`);
     - fewer overlapping transparent pixels (grass);
     - SSAO and MSAA are the post-effect costs.
   - **Script / physics ms:**
     - enemy AI and `CreatureModel` animation per enemy;
     - profile with the Godot editor's profiler on a real machine.
4. A bigger scene that's worth its cost can raise a budget. Say so, update the budget and the baseline in `docs/perf/README.md`, and give the reason.

## 5. Real hardware (the user's machine)
Give the user this command (nothing to install beyond Godot 4.4):
```
godot --path . --script res://tools/benchmark.gd -- all out=/full/path/bench.json
```
- It opens a window and runs about 6 x (600 + 120) frames.
- Vsync and the fps cap are off.
- Ask them to send back the printed table or the JSON, and the GPU and resolution.
- Record their results in `docs/perf/README.md` under Measured on real hardware.

## 6. Ship
Use the `verify-and-ship` skill. When a change moves the counts on purpose, update the baseline table in `docs/perf/README.md` (run all scenarios) and name the cause in the commit.

## Hunting a freeze (one bad frame, not a low average)
- Time each event by itself, its first and its second use, with a cold shader cache and a warm one; keep the worst frame and the node count
  of that frame. Model: `tools/matriarch_lab.gd frames` (step 577).
- First use bad, second fine: a shader pipeline. Draw it once, tiny, before the fight (`GloamWarmup`) and keep the material: Godot frees a
  `StandardMaterial3D`'s shader with its last user. Both bad: too many nodes in one frame; bring them in one every 0.05 s.
- An empty shader cache: point `APPDATA` at an empty folder for the run. Never clear the owner's own.
