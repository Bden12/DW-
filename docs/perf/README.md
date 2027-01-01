# Performance

How EvoShard is measured, the budgets new work must stay under, and the numbers so far. Procedure:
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

## Step 115 X1: frame pacing and performance pass (2026-12-15)
Playtesters reported "frameyness". Measured on the real GPU (RTX 3080, Vulkan Forward+, 1600x900,
600 frames after a 120 frame warm-up, vsync off, two runs each; reports saved as
`baseline_rtx3080_before_step115.json` and `rtx3080_after_step115.json`; command:
`godot --path . --rendering-driver vulkan --script res://tools/benchmark.gd -- all frames=600 warmup=120 out=...`).
Run-to-run noise is about ±10% fps (different enemy rolls); every number below is the mean of two runs.

### Finding: the game is CPU-bound, and vsync turns 45-55 fps into judder
GPU time is only 1-8 ms in every scenario, but frames take 10-21 ms, so the CPU (enemy scripts,
physics, model posing) sets the pace. The game ships with vsync on (`GameSettings` `vsync`), so any
scene that runs at 45-58 fps misses the 16.7 ms refresh and alternates between 60 and 30 fps: that is
the choppy motion. Before: `crowd`, `flock`, `dungeon` and `boss` all sat at 45-58 fps with 1% lows of
29-36 fps.

The cause is that **every enemy in the world is simulated all the time**. The camp, the field and the
Spire are all loaded at once, so even deep in a dungeon the 40-50 dormant field sentries (and all
other rooms' enemies) run AI, `move_and_slide`, procedural model posing and plate ticks. With
all enemies disabled, `meadow` went 97 → 188 fps; enemy upkeep is about half the frame there.
Per-frame script cost in `crowd` (instrumented): enemy `_physics_process` about 3.6 ms,
`CreatureModel._process` about 3.0 ms, `VisualSmoother` 0.3 ms, `Combatant._process` 0.1 ms, floor
hazards 0.2 ms, player 0.2 ms, projectiles 0.1 ms. The rest of the 6-8 ms "physics" time is the engine's
step with 30-60 active bodies.

### Before / after (median of two runs; fps avg / 1% low; frame p50 / p99 ms; GPU ms)
| Scenario | Before fps / 1% low | After fps / 1% low | Before p50 / p99 | After p50 / p99 | GPU ms before / after |
|---|---|---|---|---|---|
| camp | 235 / 169 | 243 / 168 | 4.2 / 5.7 | 4.1 / 5.3 | 1.0 / 1.0 |
| meadow | 97 / 52 | 126 / 63 | 10.9 / 16.1 | 7.8 / 12.3 | 3.0 / 2.7 |
| vista | 88 / 56 | 122 / 75 | 11.9 / 16.1 | 8.3 / 11.9 | 3.6 / 2.7 |
| crowd | 58 / 40 | 76 / 54 | 16.9 / 24.4 | 13.4 / 17.6 | 5.6 / 4.3 |
| flock | 46 / 30 | 58 / 39 | 20.4 / 30.5 | 17.0 / 24.3 | 7.2 / 5.9 |
| dungeon | 53 / 35 | 95 / 56 | 18.0 / 28.1 | 10.3 / 16.7 | 5.7 / 3.3 |
| boss | 57 / 33 | 129 / 59 | 17.2 / 26.0 | 7.5 / 11.3 | 5.5 / 2.4 |

Draw calls, objects and triangles are unchanged within noise (sleeping enemies are still drawn when in
view; they stop thinking, not rendering). Camp has no enemies in range, so it is the control.

### What changed (does not touch the approved lighting look)
**Distance sleeping** (`Enemy._sleep_check`, `SLEEP_DIST` 65 m / `SLEEP_WAKE_DIST` 55 m): a calm,
untouched dormant sentry (not a boss, quarry, commander or rampager; full HP; not noticing you) more
than 65 m from every living player has its processing switched off, and a half-second timer (which
keeps running) wakes it when someone comes within 55 m, when it is hurt, or when `wake()` is called.
The farthest the camera can look is about 50 m (room framing, `vista` benchmark), so nothing sleeping is
ever the focus of the screen. Test: `tests/unit/test_enemy_sleep.gd`.

### Smoothing audit (judder at good fps)
- `DrawnFrame` (`VisualSmoother` until step 389) is on every `Combatant`: the player and all enemies (and the Leviathan, pups) call
  `snap_visual()` after jumps. The camera follows `visual_position()`, so rig and model move together.
- `CameraRig` is processed every rendered frame with native interpolation off; yaw, follow, look-ahead,
  aim lead, zoom, C1 recenter and auto-behind all use `MoveFeel.smooth(k, delta)`.
- Pickups and projectiles are plain `Node3D`s moved in `_physics_process`; they use Godot's native
  physics interpolation (`physics/common/physics_interpolation=true`), which is correct for them.
- Since step 389 the world has native interpolation off by default; those two (and `JumpPlatform`, `Combatant`) turn it on.
- No `lerp(.., k * delta)` remains. The matches are `move_toward(.., rate * delta)` (rates, not
  smoothing), the `exp(-k * delta)` decays, and a `lerpf(..clampf(k * delta..))` in
  `CreatureModel._read_mover` for `_air`, which is frame-rate dependent (small, an air blend; left alone).
- So judder at good fps is not a smoothing gap; the visible stutter is the vsync cliff above.

### The new playtest features (H1, H2, H3, H5, M8, D1, RoundFx, reticle)
Not a measurable cost: with all enemies disabled `meadow` still has GPU 1.8 ms and the plates, bars,
damage numbers and reticle live in that remainder. Plate and bar updates run on the 0.25 s tick
inside the enemy's own physics step (included in the 1.4-3.6 ms above). No feature stands out; the cost
is the number of simulated enemies.

### Top 3 fixes
1. **Distance sleeping (done, above).** `dungeon` 53 → 95 fps, `boss` 57 → 129, `meadow`/`vista` +30%,
   `crowd` +30%.
2. **Pose only what is on screen.** `CreatureModel._process` is about 3 ms a frame in `crowd`. Skip or
   halve the rate of posing for models outside the camera frustum or beyond about 40 m (cull by
   `Camera3D.is_position_in_frustum` on the 0.5 s timer, not `VisibleOnScreenNotifier3D`, which is
   unreliable headless). Expected gain: 1-2 ms a frame in fights, `crowd`/`flock` to about 70 / 65 fps.
3. **Fewer draw calls per enemy** (about 105 each, shadow pass included): merge each creature's
   material slots into one vertex-coloured material, or cast enemy shadows only within about 25 m.
   Expected gain: `flock` and `crowd` render CPU 2.2-2.7 → about 1.5 ms and back under the draw call
   budget. This is the pending "next performance step" from step 45 C. The shadow option changes
   the look slightly (distant enemies lose their shadow), so ask before doing it.

Also worth offering: a frame-rate cap option (for example 60 / 90 / 120 / off) or adaptive vsync, so
the rare dip below 60 fps drops to 45 rather than 30 fps.

## Step 116 X1 part 2: off-screen posing and eye shadows (2026-12-15)
Same machine and command as step 115 (RTX 3080, 1600x900, 600 frames, two runs, mean shown; report
`rtx3080_after_step116.json`). "Before" is step 115's result.

| Scenario | Step 115 fps / 1% low | Step 116 fps / 1% low | Draw calls 115 → 116 |
|---|---|---|---|
| camp | 243 / 168 | 265 / 185 | 1,131 → 1,077 |
| meadow | 126 / 63 | 146 / 65 | 1,430 → 1,380 |
| vista | 122 / 75 | 130 / 76 | 1,674 → 1,644 |
| crowd | 76 / 54 | 83 / 55 | 3,184 → 3,021 |
| flock | 58 / 39 | 67 / 45 | 4,166 → 3,730 |
| dungeon | 95 / 56 | 104 / 54 | 1,494 → 1,354 |
| boss | 129 / 59 | 143 / 62 | 1,193 → 1,154 |

- **Off-screen posing** (`CreatureModel._process`): a model further than 14 m from the camera with none of
  six points around its body in the view frustum (checked about every 0.2 s per model) is posed at 10 Hz with
  the time it gathered; the clock, action timing, footsteps, phase and springs keep going, so nothing pops
  when it comes back. No camera (headless) means full rate.
- **Eyes out of the shadow passes** (`ModelLibrary._skin`): meshes made only of eye, sclera, pupil and glint
  surfaces cast no shadow (4 surfaces times the sun's cascades per creature; the shadow of an eye is not visible).
- **Merging material slots: not done.** Each creature's meshes hang under different animated joints, and
  per joint the slot materials are already one surface each (25 surfaces for 25 joint/slot pairs on a
  Gristlehop), so there is nothing to merge at runtime without changing materials. A true merge means
  one vertex-coloured material per creature (Blender rebuild of every model, and the per-slot sheen, glows,
  tints and hit flashes would have to move into shaders). That changes the look, so it needs the user's
  decision and Blender (not installed on this machine). Remaining per-enemy cost: about 25 surfaces times
  about 4 passes.
- Tests: `tests/unit/test_model_lod.gd`. Hitbox audit 0 flagged (no model changed).

## Step 142: Gloamfen look (2026-12-16)
New `gloamfen` scenario (Gloamfen's widest view, camera 48 m back over the mere and Stilthome). llvmpipe,
1600x900, 120 frames. The swamp dressing adds about 30k triangles (213 cattails, 57 glowcaps, 33 lily pads,
21 stumps, 7 sunk logs; MultiMesh like the tufts); most of the count is the shared tufts and cliffs.

| Scenario | Draw calls avg | Objects | Triangles avg |
|---|---|---|---|
| vista (Saltmere) | 1,771 | 1,991 | 1,237k |
| gloamfen | 1,489 | 1,715 | 1,221k |

Both sit at the field budget's triangle line (1.2M, already reached by Saltmere's vista before this step).

## Step 145: Blightroot Hollow (2026-12-17)
New `hollow` scenario: camera 40 m back over the Rot Shaft from valve chamber 3 (the pool, both lines of pads,
the dressing). The `gloamfen` and `hollow` scenarios now give the bench's throwaway profile the Spire's clear first,
so region 2 opens even when they run alone (before, `gloamfen` alone stopped with an error). llvmpipe, 1600x900.

| Scenario | Draw calls avg | Objects | Triangles avg |
|---|---|---|---|
| hollow | 1,068 | 1,309 | 294k |
| gloamfen (alone) | 1,461 | 1,689 | 1,031k |

The Hollow sits well under the dungeon budget (2,500 / 1.4M). Step 188 (fungus, roots, stumps): hollow 1,083 draws,
1,418 objects, 716k triangles. Run `hollow` and `gloamfen` in separate calls:
after `hollow`, `gloamfen` measures with the dungeon run's leftovers (2,040 draws in one combined call).

## Step 244: the Crucible (2026-12-18)
New `crucible` scenario: camera 40 m back over the Reactor Climb (the coolant pit, its pads, the gate and the sweeper,
the lab dressing). The bench's throwaway profile is given the Spire's and the Hollow's clears so region 3 opens when it
runs alone. llvmpipe, 1600x900.

| Scenario | Draw calls avg | Objects | Triangles avg |
|---|---|---|---|
| crucible | 847 | 1,127 | 248k |

Well under the dungeon budget (2,500 / 1.4M). The packs (+25%) are not in this view: R3-20 adds a fight-heavy count.

## Step 268: region 3 (R3-20, 2026-12-19)
New `aetherworks` scenario: camera 48 m back from the Cargo Dock's track, the lab dome and the campus ring in view (the
widest Grounds view; a camera inside the dome's rock draws only 178 calls, so the spot matters). `crucible` is unchanged
(the Reactor Climb view, re-measured). Both open region 3 for the throwaway profile. llvmpipe, 1600x900, run one scenario per call.

| Scenario | Draw calls avg | Objects | Triangles avg |
|---|---|---|---|
| aetherworks | 1,742 | 2,084 | 1,196k |
| crucible | 864 | 1,147 | 255k |

The Grounds sit on the field budget's line (2,000 / 1.2M), like Saltmere's vista and Gloamfen; the Crucible well under the
dungeon budget (2,500 / 1.4M). Region 3's bigger packs (+25%) are not in either view: no fight-heavy count was added, since
`crowd` and `flock` already stand for the densest field fights. Counts as shipped: a balance pass that changes pack sizes
moves them a little.

## Step 274: region 3 as a run-down lab (2026-12-19)
Vulkan on a desktop GPU, 1600x900, `aetherworks` view. The field's random packs move the count by up to 100k a run, so each
row is the average of several runs, `main` and the new look side by side.

| Version | Runs | Draw calls avg | Triangles avg |
|---|---|---|---|
| main before step 274 | 3 | 1,500 | 1,405k |
| lab look, faces casting shadows | 3 | 1,646 | 1,740k |
| lab look as shipped (faces cast none) | 4 | 1,703 | 1,168k |

The building faces lie flat on walls that already cast, so their own shadows only cost (about 570k triangles).
`crucible`, one run: 1,170 draws, 1,723 objects, 444k triangles (864 / 255k before), within the dungeon budget.

## Camp rebuilt (step 309, RTX 3080, 1600x900, 240 frames)
| camp | draw calls | objects | triangles | GPU ms | p99 ms |
|---|---|---|---|---|---|
| before | 785 | 1,289 | 684k | 0.9 | 7.1 |
| after | 930 | 1,448 | 499k | 1.3 | 6.4 |
| stalls rebuilt (step 310) | 1,042 | 1,561 | 537k | 1.3 | 6.3 |
| holo signs rebuilt (step 317) | 1,042 | 1,562 | 537k | 1.3 | 7.7 |
| north terrace (step 417, 120 frames, with everything since 317) | 1,460 | 2,023 | 581k | 1.3 | 8.5 |

The blob trees (a sphere per lobe) became MultiMeshes, which paid for the new pieces. Counts here are from a real
GPU, so compare them with each other, not with the llvmpipe tables above.

## Step 319: painted-hide monsters (about 23k triangles each, was 5-8k)
`crowd`, RTX 3080, 1600x900, 300 frames, two runs each (62-66 enemies):

| Models | fps avg | 1% low | GPU ms | Draw calls avg | Triangles avg |
|---|---|---|---|---|---|
| Old four | 77 / 72 | 44 / 43 | 2.8 / 3.0 | 2,809 / 2,930 | 1.59M / 1.72M |
| New, one mesh per joint | 64 / 77 | 32 / 49 | 3.5 / 2.8 | 3,477 / 3,136 | 2.33M / 2.21M |

Inside run-to-run noise on this GPU. Not measured on integrated graphics or the Steam Deck.

## Step 320: all fifteen region 1 monsters redrawn
Same scene and machine as step 319, two runs: 68 / 75 fps average, 39 / 44 1% low, 3.0 / 2.9 GPU ms, 3,372 / 3,157 draw
calls, 2.40M / 2.25M triangles. The old models ran at 77 / 72 fps, so the cost stays inside the scene's noise.

## Step 344: region 4 (R4-28, 2026-12-21)
Three new scenarios in `tools/benchmark.gd`; each opens region 4 for the throwaway profile (the chain of clears, the Starhook
trial and the three seals), so the citadel's door is open:
- `skyreach`: the Skyreach field's widest view (cell 40,30; camera 48 m back, pitch 38): isles, cloud sea, star-glass dressing, packs.
- `citadel`: the Orrery Citadel's arena from the Moon ring, sealed, the Zenith Sovereign awake in phase 1 (rings, dais, inlay).
- `sovereign3`: the same view with the master sent to phase 3 on the first frame it exists (`tools/screenshot_orrery.gd phase3`):
  the shattered isles, bridges and anchors, the Royal echoes' ground. Counts depend a little on how far the shatter has run.

llvmpipe, 1600x900, 120 frames, 30 warm-up, one run each (timings are not meaningful here: 1-2 fps).

| Scenario | Draw calls avg | Objects avg | Draw calls max | Triangles avg | Enemies in world |
|---|---|---|---|---|---|
| skyreach | 1,086 | 1,381 | 1,494 | 870k | 66 |
| citadel | 532 | 1,186 | 636 | 278k | 73 |
| sovereign3 | 618 | 1,288 | 729 | 373k | 63 |

The field sits under the field budget (2,000 / 1.2M); the arena well under the dungeon budget (2,500 / 1.4M) (the
arena is mostly bare dais and rings). Phase 3 adds about 90 draw calls and 95k
triangles over phase 1 (the isles and their anchors). No budget change. Re-measure these three after any look or
pack-size change in region 4; the master's own fight (echoes, shards, beams in flight) is not in the numbers, only its stage.

## Step 429: the three gate sieges (2026-12-22)
New scenarios in `tools/benchmark.gd`: `siege1`, `siege2`, `siege3` (Saltmere, Gloamfen, Aetherworks: the last wave out on its lanes, tier 2 wards on the plinths) and
`siege1_heart` ... (the heart awake). By name only: `siegeN_bare` (nothing built or spawned), `siegeN_yard` (wards, no walkers). Options: `prim` draws the old primitive shapes, `nospores` drops the walkers' drifting spores.

RTX 3080, Vulkan, 1600x900, 120 frames, 300 warm-up, one run each. The machine was shared, so only counts are given. VRAM 551 MB.

| Scenario | Draw calls avg | Objects avg | Triangles avg | Same with the old primitives (calls / triangles) |
|---|---|---|---|---|
| siege1 | 1,261 | 1,610 | 1,610k | 1,304 / 1,808k |
| siege1_heart | 1,078 | 1,593 | 1,534k | 1,590 / 1,749k |
| siege2 | 2,422 | 2,755 | 2,983k | 2,409 / 3,020k |
| siege2_heart | 1,491 | 2,013 | 1,348k | 2,047 / 1,741k |
| siege3 | 2,137 | 2,483 | 3,190k | 2,074 / 3,394k |
| siege3_heart | 1,455 | 2,147 | 1,484k | 1,370 / 1,794k |

- **The Blender siege models cost about the same as, or less than, the primitives they replaced.** Wards add 40-235 draw calls and at most about 215k triangles.
- Draw calls are inside the crowd budget (3,500). **Triangles are not** (1.6M): sieges 2 and 3 draw about twice that. The yards alone are 1.25-1.3M; most of the rest is not models but the
  spores `Enemy.make_rot` hangs on each walker, 10 particles that are each a full-detail `SphereMesh` for a 5-9 cm ball. With `nospores`: siege1 1,363k, siege2 1,674k, siege3 1,851k, so 1.3M triangles in sieges 2 and 3.
  A sphere with 8 segments and 4 rings saves most of it (step 442, below).
- The triangle budgets above are out of date: on the same machine and day `meadow` draws 1,652k (budget 1.2M) and `crowd` 2,560k at 3,622 calls (budget 1.6M / 3,500).

### Step 442: lighter walker spores
`Enemy.make_rot`'s motes are spheres of 8 segments and 4 rings; close-up renders (3.5 m) look the same. Both versions with `--fixed-fps 60`, so they are counted at the same moment
of the siege (without it the counts drift by hundreds of thousands of triangles with the machine's load). Draw calls / triangles:

| Scenario | Full spheres | Light spheres |
|---|---|---|
| siege1 | 1,319 / 1,755k | 1,305 / 1,396k |
| siege2 | 2,369 / 2,807k | 2,426 / 1,857k |
| siege3 | 2,286 / 2,995k | 2,503 / 1,979k |

Sieges 2 and 3 are still over the old 1.6M crowd budget. The full-sphere counts differ from the step 429 table because the lane fix lets the walkers move up.

## Step 485: the Graphics quality levels (2026-12-23)
`bench.sh vista,crowd frames=24 warmup=10 quality=<level>` in this container (llvmpipe, 1600x900), one run each. Counts only: other work ran beside it, so its
timings mean nothing. Real frame rates per level are still to be measured (PLAN-steam S10).

| Level | vista: draw calls / triangles | crowd: draw calls / triangles | What it draws |
|---|---|---|---|
| High (default) | 2,099 / 1,475k | 3,491 / 2,620k | The approved look: SSAO, MSAA 4x, 4096 shadow map, 4 blended shadow steps to 90 m |
| Medium | 1,211 / 1,211k | 2,541 / 1,980k | SSAO, MSAA 2x, 2048 map, 4 steps to 70 m without blending |
| Low | 907 / 810k | 1,590 / 1,255k | No SSAO, FXAA for MSAA, 2048 map, 2 steps to 50 m, no damp air in the Lantern Deep |

- The sun's shadows are the draw calls: each step draws the casters in it again, and blending makes the steps overlap. That is why Medium saves so much for so little change in the picture.
- Counts drift between runs with where the enemies stand, so read the gaps, not the last digits.
- Render scale changes no counts; it saves GPU time per pixel only.

## Step 522: cheaper crowds (2026-12-24)
CPU only: `crowd` run with `--headless --fixed-fps 60` on the owner's PC (nothing is drawn, so these are script, physics and layout
times, not frame rates). Other work ran on the machine, so old and new enemy behaviour were switched every 24 frames inside the same
fight: read the differences, not the totals. Median ms per frame, three runs each:

| Awake enemies within 40 m | Old | New | Saved |
|---|---|---|---|
| 20-22 | 13.5 / 10.8 / 11.3 | 12.1 / 9.7 / 10.2 | 1.4 / 1.1 / 1.1 |
| 52-55 | 21.6 / 22.9 / 24.4 | 18.0 / 20.0 / 21.0 | 3.6 / 3.0 / 3.5 |

- **Paced decisions** (`Enemy._decide`, `PACED`): an ordinary enemy on the move picks what to do every other tick and holds its course
  (same walk, same turn) in between. Cooldowns, tells, blows and recoveries still run every tick; bosses, titled enemies, rampagers and
  patterns not in `PACED` decide every tick. Most of the saving in a big pack (2.5-3.4 ms of it).
- **Calm sentries past 40 m** (`Enemy.CALM_DIST`, `CALM_TICKS`) look about every fourth tick, and one standing still skips
  `move_and_slide`: 0.3-1.1 ms with 17-29 of them awake. Past 65 m they sleep, as before.
- **The HUD** (`Hud._process`, not in the table): 1.52 → 0.66 ms. The largest part was `RelicDef.slot2_open`, which built the whole goals
  list every frame to read one goal; the rest was text colours and boxes set again every frame, which makes Godot lay them out again.
- **Still the largest costs in a crowd:** the enemies' physics step (about 7-8 ms with 52), then posing (about 4 ms). Not measured here: real
  frame rates (`tools/benchmark.gd` in a window), and any weaker PC.

## Step 577: the Gloam Matriarch's freezes (2026-12-28)
`render.sh matriarch_lab frames` on the owner's PC (Vulkan, 1600x900, Dungeon look): every move is played twice, and the worst frame of each
is kept, in ms. "Cold" is an empty shader cache, as on the first day after an update. Before is one cold run; other work shared the GPU, so a
few ms either way is noise. The goal is nothing over 33 ms.

| Worst frame | Before, first / second time | After, first / second time |
|---|---|---|
| Her entrance | 138 / - | under 28 / - |
| Tongue lash | 110 / 19 | 20 / 20 |
| Glob | 52 / 17 | 20 / 18 |
| Brood call | 50 / 25 | 23-36 / 24 |
| Pillar pulled down | 50 / 40 | 24 / 25 |
| Feast | 31 / 25 | 31 / 26 |
| The tide rises | 25 / 27 | 19 / 20 |
| A web of six burns | - / - | under 28 (its first frame is the lab laying the pools) |
| Her death | 25 / - | 28 / - |
| Everything else | 30 or less | 29 or less |
- **Cause: first use.** A material whose shader has never been drawn costs its pipeline in that frame. `GloamWarmup` draws each of her
  effects once, tiny, at the player's feet, one a frame while the Hollow is new, and **keeps the materials**: Godot frees a
  `StandardMaterial3D`'s shader with its last user, so a warm-up that frees its props warms nothing.
- **Cause: many nodes in one frame.** A phase's pools, valves and tide, and the big bursts, now come one every 0.05 s or so (`_add_piece`, `_chips`).
- **Cause: a node per pool.** All the gloom is one node with one sheet, so a new pool builds nothing.
- **Not hers, found on the way:** the "parry now" ring (step 563) made its paint anew each time and froze the frame you parry on for 62 ms with an
  empty cache, in every fight. `AttackTelegraph` keeps the paint now.
- **Left:** three Brood Frogs climbing out at once can still take 36 ms in one run of four.

## Step 570: one more enemy in every pack (2026-12-29)
`tools/benchmark.gd` on the owner's PC (Vulkan, 1600x900, High, 600 frames), with and without the extra (`extra=0`). Other work shared the GPU, so read the counts; frame times are rough.

| Scenario | Draw calls, without → with | Triangles, without → with | Budget |
|---|---|---|---|
| meadow | 1,394 → 1,796 | 1.42M → 1.72M | 2,000 / 1.2M |
| crowd | 3,167 → 3,664 | 2.34M → 2.65M | 3,500 / 1.6M |
| flock (run by itself) | 2,383 → 2,367 | 1.83M → 1.90M | 3,500 / 1.6M |
| herd (step 568's stampede) | 1,252 → 1,357 | 1.39M → 1.44M | none set |

- **Over:** `crowd` by 5% in draw calls. Triangles were over before this step (step 485 measured 2.62M). Medium quality is well under in draw calls.
- `flock` run after `crowd` in one list keeps crowd's 16 enemies (4,023 → 4,695): run it by itself.
- **Cheapest saving, tried and not kept:** the sun's shadows are three quarters of it (`off=shadows`: 809). Each body part casts once per paint slot, 3-6 times, in every shadow step, though a shadow has no paint. One merged shadow
  shape per part gave the same picture for **1,870-2,050 draw calls instead of about 3,400**. But the merged shape has no coarser copies for far shadows, so triangles rose 40%, and building it in the game takes up to 46 ms a part the
  first time a kind appears. Bake it with the models, coarser copies included, and it is worth doing.

## Step 622: cheaper sun shadows, same picture (2026-12-30)
`tools/shadow_view.gd` in this container (llvmpipe, 1600x900, High): the very same stopped frame drawn both ways. Draw calls of the shadow passes; "all" adds what you see.

| Scenario | Shadows, before → after | All draw calls, before → after | Pixels that changed |
|---|---|---|---|
| camp | 1,462 → 378 | 1,613 → 529 | 0 |
| vista | 1,743 → 568 | 2,590 → 1,415 | 0 |
| crowd | 3,288 → 972 | 3,726 → 1,410 | 0 |
| gloamfen | 1,804 → 738 | 2,692 → 1,626 | 16 (the shine on one water shot) |
| aetherworks | 1,811 → 643 | 2,288 → 1,120 | 0 |
| sovereign3 | 339 → 212 | 508 → 381 | 0 |

- **Why:** the engine draws a part's shadow once per paint on it, in every step of the sun's shadow, and every box of its own size is a mesh of its own. A shadow has neither paint nor a need for its own box.
- **Painted models** (creatures, held weapons, props): one shape per part, baked when Godot imports the .glb (`tools/import/shadow_shapes.gd`), of the part's own triangles **and its own coarser copies**, so far shadows cost no more triangles than before (step 570's try had none and cost 40% more). `ShadowShape` hangs it on the part.
- **Built scenery** (`ShadowShape.build`, once when the camp, a field or a dungeon stands): boxes all cast through one unit box stretched to size, round things through one per proportion; the engine draws equal shapes together.
- **Left alone:** see-through, two-sided, cut-out and moving paint (leaves, water, rot), MultiMeshes (already one draw) and terrain.
- **Cost:** about 14 ms once when a region loads, 0.13 ms per enemy built. Real frame rates are not measured (no GPU here).
- **Triangles** are the same per part; in a scene up to 14% fewer were counted, because parts at the edge of a shadow step are kept or dropped slightly differently.
- **See it again:** `tools/sh/render.sh shadow_view crowd out=<dir> vary=shapes` (or `who`, `find`).

## Step 628: Saltmere's look pilot, batches in squares (2026-12-30)
`tools/saltmere_tour.gd` in this container (llvmpipe, 1600x900, High), fixed dice, seen + shadows:

| View | Draw calls, before → after | Triangles, before → after |
|---|---|---|
| canyon | 621 → 769 | 1,359k → 707k |
| first meadow | 801 → 957 | 1,478k → 820k |
| chasm bridge | 527 → 680 | 1,232k → 538k |
| beside two enemies | 842 → 990 | 1,667k → 998k |
| north bank (old look) | 1,048 → 1,241 | 1,682k → 999k |
| gate yard (old look) | 540 → 644 | 1,316k → 543k |
| wide, south | 956 → 1,195 | 1,328k → 792k |
| wide, river | 1,376 → 1,577 | 1,462k → 879k |

- **Why fewer triangles with more plants:** a piece's one batch for the whole map was always on screen. `FieldArea.batch_square` cuts it in 35 m squares, so only those near the view are drawn. Same picture: 0 colour bytes changed on a frozen frame (`LOOK=check`, two views).
- `bench.sh crowd` (16 frames, packs differ by run), with 25 m squares: 1,553 → 1,798 draw calls, 2,349k → 1,764k triangles.
- Video memory: textures 321 → 326 MB at most, meshes the same. New models: under 40 KB.
- **Not measured:** GPU time of the ground's new relief. On a real card: `godot --path . --script res://tools/benchmark.gd -- meadow,vista,crowd frames=600 out=<file>`, against a build from before step 628.
- Gloamfen, the Aetherworks and the Skyreach still draw whole-map batches (EN2).

## Step 629: all of Saltmere in the new look, squares in every field (2026-12-30)
`tools/saltmere_tour.gd`, as step 628; "before" is before step 628.

| View | Draw calls, before → now | Triangles, before → now |
|---|---|---|
| first meadow | 801 → 967 | 1,478k → 852k |
| river bank, east | 824 → 1,023 | 1,588k → 979k |
| north bank, a flock | 1,048 → 1,253 | 1,682k → 1,096k |
| gate yard | 540 → 712 | 1,316k → 643k |
| wide, river | 1,376 → 1,569 | 1,462k → 1,017k |
| wide, north | 804 → 1,119 | 1,351k → 993k |

- The other fields look the same and draw less (a pack seen wide, before step 629's `lod_bias`, so now a little more): Gloamfen 1,520 → 1,759 draw calls, 1,416k → 720k triangles; the Skyreach 744 → 901, 1,366k → 662k.
- Video memory: textures 325 MB, meshes 83 MB. Building Saltmere takes about 0.3 s longer (1.0-1.35 → 1.3-1.4 s here, once the first mask is painted).
- **Still not measured:** GPU time and frame rate (no graphics card here).

## Step 634: Saltmere's trees and tall plants (2026-12-30)
`tools/saltmere_tour.gd`, against step 629:

| View | Draw calls | Triangles |
|---|---|---|
| river bank, east | 1,023 → 1,117 | 979k → 944k |
| north bank, a flock | 1,253 → 1,284 | 1,096k → 1,011k |
| wide, south | 1,190 → 1,274 | 873k → 800k |
| wide, river | 1,569 → 1,558 | 1,017k → 893k |
| wide, north | 1,119 → 1,224 | 993k → 902k |

More leaves, fewer triangles: a tree's leaves are drawn once and only its core casts (shadows draw every caster again). Meshes 83 → 85 MB.

## Step 640: Gloamfen in the richer look (2026-12-30)
`FIELD=gloamfen tools/sh/render.sh saltmere_tour`, High, 1600x900, seen + shadows, before this step and after:

| View (cell) | Draw calls | Triangles |
|---|---|---|
| Sporefields, wide (40,22) | 1,906 → 1,608 | 990k → 1,056k |
| mere's north shore, wide (23,14) | 1,571 → 1,512 | 651k → 703k |
| east loop (34,20) | 1,382 → 1,231 | 794k → 830k |
| Sporefields with their pack (41,24) | 1,446 → 1,345 | 1,353k → 1,451k |

- The pack view was over the 1.2M field budget before and is 7% further over; its six painted enemies are most of it.
- Video memory: textures 327 → 331 MB, meshes 105 → 106 MB. Frame rate not measured (no graphics card here).

## Step 643: the Aetherworks in the richer look (2026-12-30)
`FIELD=aetherworks tools/sh/render.sh saltmere_tour`, High, 1600x900, seen + shadows, before this step and after:

| View (cell) | Draw calls | Triangles |
|---|---|---|
| Cargo Dock, wide (25,46) | 1,455 → 1,372 | 658k → 740k |
| north road, wide (25,12) | 1,503 → 1,545 | 708k → 847k |
| Gardens, wide (9,32) | 1,335 → 1,320 | 692k → 871k |
| Gardens (9,36) | 901 → 906 | 670k → 830k |
| Dock with a pack (17,43) | 1,168 → 1,113 | 958k → 1,028k |

Inside the field budget (2,000 / 1.2M). Video memory: textures 323 → 328 MB, meshes 90 → 92 MB. Frame rate not measured; the slabs add 9 noise-tile reads a pixel.

## Step 656: the Skyreach in the richer look (2026-12-31)
`FIELD=skyreach tools/sh/render.sh saltmere_tour`, High, 1600x900, seen + shadows, before this step and after:

| View (cell) | Draw calls | Triangles |
|---|---|---|
| hub, wide (40,36) | 1,708 → 1,737 | 781k → 962k |
| landing isle, wide (40,52) | 767 → 781 | 293k → 387k |
| Dawn isle, wide (40,6) | 909 → 915 | 663k → 721k |
| Dawn isle with its pack (40,6) | 1,034 → 1,031 | 1,132k → 1,185k |
| hub with its pack (36,38) | 1,178 → 1,229 | 989k → 1,115k |

Inside the field budget (2,000 / 1.2M); the Dawn isle's fight is close to it. Video memory: textures 322 → 326 MB, meshes 84 → 85 MB. Frame rate not measured.

## Step 697: Armor Cores worn (2027-01-01)
`CORE="Bloodrust Cage" tools/sh/bench.sh camp` (an Omega core, the heaviest in draws), lavapipe, counts only:

| camp | Draw calls | Objects | Triangles |
|---|---|---|---|
| no core | 635 | 1,737 | 650k |
| core worn | 690 | 1,792 | 659k |

+55 draws and about +9k triangles (seen + shadows) for the one player. The collar, arm caps and belt cast no
shadow: with it the cost was +88.
