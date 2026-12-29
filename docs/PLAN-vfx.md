# VFX rework: the build-system effects (steps 179, 187, 252, 253: V5–V9 built)

Steps 150–170 (builds plan B2–B14) added reactions, statuses, trigger chips, relics, element
keystones and Distorted dungeons. Most of their effects are blockouts: primitive boxes and spheres
on one flat material that fade out together. This plan ranks what needs work, states the rules
from research, and sets a pilot to try before the rest is built.

## 1. Audit (ranked by how often the player sees it)

| # | Effect | File | Now | Verdict |
|---|---|---|---|---|
| A1 | Statuses on enemies (Bleed, Bind, Blind, Weaken, Exposed) | `SpellFx.STATUS_LOOK` | **nothing**: only 5 of 13 statuses have a body effect (Burn, Shock, Chill, Numb, Poison) | missing |
| A2 | Proc feedback: `damage_buff`, `barrier`, `heal`, `mp`, relic `extra_strike` echo | `BuildEvents.run_effect`, `PlayerController.relic_extra_strike` | **nothing**: the barrier has no shell, the echo has no visible second strike, the chip buff has no glint | missing (the build payoff is invisible) |
| A3 | The five reactions (Shatter, Conduct, Blight Flare, Sunder, Arc Bleed) | `ReactionFx` | BoxMesh bars and SphereMesh blobs on one shared unshaded material, one 0.25 s hold + 0.2 s fade, no build-up or dissipation | placeholder |
| A4 | Player buffs (Rallied, Fortified, Hastened) | `SpellFx.STATUS_LOOK` | nothing on the body | missing |
| A5 | Existing status loops (Burn, Shock, Chill, Numb, Poison) | `SpellFx.status_effect` | small particle puffs; fine, but they float around the body rather than sitting on it | ok, light polish |
| A6 | Element keystone bursts (pyre, tide, storm, maw, quake) | `ElementFx` | the most finished: shape per element, one light flash; still flat solids that fade uniformly | ok, polish last |
| A7 | Distorted runs: the Distortion Engine, Aether Core pickups, curses active | `distortion_engine.gd`, pickups | torus and boxes; curses have no in-world sign | low, a dressing pass |
| A8 | Forge corruption and reroll result | `GameMenus._forge_corrupt_*` | text only | low, a menu flourish like `EvolutionSequence` |

Palette bug: Arc Bleed is `Color(1.0, 0.35, 0.4)`, which is red. Red is reserved for danger (art
README §2), so Arc Bleed must move to a different hue (crimson-violet or bone-white with dark
accents) and keep its curved-slash shape.

## 2. Rules from research

1. **Three phases for every effect**: build-up (fade-in), impact (biggest contrast, highest
   saturation, most elements), dissipation (low contrast, low opacity, short, so it does not
   just stop). [80.lv, Jevremović](https://80.lv/articles/vfx-staples-shape-color-and-motion/),
   [80.lv, Schwartz](https://80.lv/articles/from-realism-to-stylization-game-vfx-production/)
2. **Grow on an ease-out (log) curve**: fast at first, then slow, so the eye registers the final
   size, which is the radius that matters for the reaction.
   [Game Developer, GoW Ragnarök / Halo Infinite](https://www.gamedeveloper.com/design/vfx-as-game-design-tools-the-ludology-of-vfx-in-god-of-war-ragnarok-and-halo-infinite)
3. **Shape first, then one palette per element or status**: two effects that share a hue are
   separated by accent colour and silhouette (Bifrost indigo with rainbow accents vs Hex magenta
   with black accents). (same source)
4. **Meshes with scrolling or eroding textures beat piles of particles**: a mesh revealed by a
   gradient mask grows from its source, two layers panning at different speeds give depth, and
   emitters at mesh junctions add sparkle. (both 80.lv pieces)
5. **Clarity, then theme, then delight; routine stays quiet, big moments may be noisy**: procs
   and statuses are small and low-alpha, reactions and keystones get the noise.
   [Riot VFX style guide](https://nexus.leagueoflegends.com/en-us/2017/10/dev-leagues-vfx-style-guide/),
   [Clarity in League](https://www.leagueoflegends.com/en-us/news/dev/clarity-in-league/)
6. **Statuses live on and in the body, never floating beside it**: the monster should look on
   fire or poisoned, and floating icons are the known failure. Keep the HUD chip as the second
   channel.
   [Last Epoch dev update](https://forum.lastepoch.com/t/closed-multiplayer-testing-begins-development-update/48809/1),
   [Last Epoch feedback](https://forum.lastepoch.com/t/curse-or-debuff-on-enemies-need-better-indications/38701)
7. **Don't hide boss tells**: bright, opaque effects that cover cues are the most common complaint
   in the genre.
   [Last Epoch forum](https://forum.lastepoch.com/t/option-to-tone-down-visual-effects-flashes-headache/65574)
8. **A core defensive state must read in every environment** (Atreus's shield): the barrier
   shell must read on wet stone, swamp and the alloy deck. (Game Developer piece)

House rules that still hold: glow on aether only (light flashes allowed, as `ElementFx` does);
red means danger and blue means friendly; colour is never the only signal; judge in Vulkan; the
sound plays from the effect's own moment (`Sfx.play`).

## 3. Approach

- **One shared FX shader** (`scripts/visuals/shaders/fx_erode.gdshader`): unshaded, additive or
  alpha, with a tiled noise in alpha. `erode` 0→1 eats the shape from thin to thick (soft
  `smoothstep` edge), `reveal` sweeps a gradient along UV.x so slashes and bolts grow from their
  source, and UVs scroll. It is driven by instance uniforms so one material serves every effect
  (no per-effect material, which keeps batching).
- **A few reusable meshes** built once in code and cached: a curved ribbon for slashes and arcs,
  a cone or shard for spikes, a ground disc and ring with radial UVs, a lightning strip (a ribbon
  through jittered points), and a soft quad for flipbook-free puffs.
- **One timing helper** (`FxTime.play(node, build, impact, fade)`): eased tweens for the three
  phases, so every effect follows rule 1 without rewriting tweens.
- **Body attachments**: statuses and buffs ride on the creature (`hit_radius()`, body height): a
  shell, ground decal or skin-hugging emitter per status, capped at the two strongest statuses
  drawn at once.
- **Cost**: today each reaction bar is its own draw call. Measure with `tools/sh/bench.sh` before
  and after (count-based in this container), and keep every effect under ~1 s except loops.
- **Switch**: `EVOSHARD_NO_BUILDFX`, as `SpellFx` has, for before/after renders.

## 4. Look per effect (first proposal, to be judged in the gallery)

| Effect | Build-up → impact → dissipation |
|---|---|
| Shatter | frost creeps over the body (erode in) → 8 ice shards burst out on a log curve, a ground frost ring → shards tumble and erode, frost decal fades |
| Conduct | a bright pinch on the body → forked ribbon bolts to each linked enemy (reveal sweep, 2 flickers) → afterglow sparks on each target |
| Blight Flare | the body swells green-black → a toxic cloud of overlapping soft quads expands to the reaction radius, a ground stain ring marks it → cloud thins with scrolling noise |
| Sunder | two armour plates flash on the body → an X of curved ribbons slams down with hitstop, plates crack off as debris → dust ring |
| Arc Bleed (new hue) | a dark line traces the body → curved crimson-violet slashes leap target to target (reveal) → ribbons erode from the tail |
| Bleed | dark droplets drip from the wound point, a small stain under the body |
| Bind | root or chain bands wrap the legs (rings with eroding texture), a ground ring |
| Blind | a smoky band over the eyes and head, a slow swirl |
| Weaken | a dim, downward-drifting grey haze, a desaturated rim |
| Exposed | cracked plates on the body with a pulsing gap (a target-me read, not red) |
| Rallied / Fortified / Hastened | blue-family: a rising banner swirl / a hex-panel shell / speed streaks at the feet |
| Barrier | an aether-blue hex shell that flashes when hit and cracks on break |
| Chip damage buff | the weapon edge glints with a ribbon trail for the duration |
| Heal / MP proc | a small rising ring at the feet (green / blue) |
| Relic echo | a ghost copy of the last swing arc replays at the target, a soft chime |

## 5. Order

1. **V5 pilot**: `tools/fx_gallery.gd` (modelled on `hazard_gallery.gd`) spawns each effect on a
   dummy and saves a 4-frame strip; `fx_erode.gdshader`, `FxTime`; rebuild **the five
   reactions** (with Arc Bleed's new hue). Old vs new strips → owner verdict (as `sfx-rework`).
2. **V6 statuses**: the 8 missing on-body statuses and buffs, plus the cap of 2 drawn at once.
3. **V7 procs**: barrier shell, echo strike, chip glint, heal or MP ring.
4. **V8 polish** (built, step 252): `ElementFx` on the shared shader, and the existing 5 status loops moved onto the skin.
5. **V9** (built, step 253): Distortion Engine, Aether Cores, curse sign, and the Forge corruption flourish.

Each step: gallery strips plus one Vulkan screenshot, `bench.sh` counts, unit tests, then a
`--smoke` run.

## Built (step 179: V5 pilot, approved by the owner)

- `tools/fx_gallery.gd`: `tools/sh/render.sh fx_gallery out.png reactions [ms,ms,..]` plays each
  reaction on a Gloomtoad with two Gristlehops beside it in Spire room C, seen from the game camera,
  and stitches frames at 60/180/360/600 ms into one row per reaction (about 5 minutes). Game time
  runs at 0.15 while effects play, so the frames land on time under the software renderer.
  `EVOSHARD_NO_BUILDFX=1` turns the new effects off.
- `fx_erode.gdshader` (ribbon, solid and puff modes; reveal, tail, erode, two colours per
  instance) and `FxKit` (cached ring, shard, puff and shell meshes, crossed ribbons through points,
  bolt and arc paths, and `life()` for the three phases).
- `ReactionFx` rebuilt on them: a see-through frost crust, then shards and a frost ring (Shatter);
  a pinch, then bolts that flicker twice (Conduct); a swell, then a cloud over a ring at the
  reaction radius (Blight Flare); crossed crescents that slam down, plates and a dust ring (Sunder);
  a crescent, then slashes that leap to each target (Arc Bleed, now rose, not red). Each is gone by
  about 0.6 s (Blight Flare's cloud by 0.75 s) and stays see-through over the body.
- Old vs new: `docs/art/fx/reactions_old_vs_new.png`; the new strip: `docs/art/fx/reactions_new.png`.
- Lesson: `shrink_pngs.py` quantises to a palette and washes FX colours out; save FX strips
  resized, not shrunk.
- Not measured: `bench.sh` has no reaction scenario; each reaction is 10 to 25 meshes for under
  a second (the old ones were 8 to 20 boxes).

## Built (step 187: V6 statuses and V7 procs)

- `StatusFx` (`scripts/visuals/status_fx.gd`): looping on-body looks for the eight statuses that had
  none: Bleed (rose droplets running down to a stain, not red), Bind (two root bands round the legs),
  Blind (a smoky band and puffs over the eyes), Weaken (grey rings and haze sinking down the body),
  Exposed (four gold points closing on the body, pulsing), Rallied (a blue spiral rising), Fortified
  (four blue plates circling), Hastened (teal streaks whipping round the feet). `Combatant._sync_status_fx`
  draws them beside the SpellFx particles: every buff, and at most two debuffs in `StatusFx.PRIORITY`
  order (Exposed, Bind, Blind, Shock, Burn, Bleed, Poison, Numb, Chill, Weaken). An ending status
  fades out (`StatusFx.end`) instead of vanishing.
- `ProcFx` (`scripts/visuals/proc_fx.gd`), called from `BuildEvents.run_effect`: `surge` (a damage
  buff starting: amber ribbons whip up the body over a ring), `mend` (heal: a green ring rises with
  motes; MP: the same in blue), `echo` (a relic's extra strike: a pale ghost crescent and a ring on the
  enemy, from `PlayerController.relic_extra_strike`). Each plays at most twice a second per body.
- `BarrierShell` (`scripts/visuals/barrier_shell.gd`, a child of the player from `setup`): watches
  `PlayerController.barrier`, so every source shows the same: a see-through blue shell grows while a
  barrier holds, flashes when a blow eats into it and bursts into shards when it breaks.
- Gallery sets: `tools/sh/render.sh fx_gallery out.png statuses` and `... procs`; frames in
  `docs/art/fx/statuses.png` and `docs/art/fx/procs.png`. Test: `tests/unit/test_step187.gd`.
## Built (step 252: V8 polish)

- `ElementFx.play` rebuilt on `FxKit`/`fx_erode` (pyre: flame tongues, ring and thrown embers; tide: two
  rings and arcing droplet ribbons; storm: a slanted bolt with a soft wide twin, forks and a ring; maw:
  a collapsing dark core, a tilted rim and shards pulled in; quake: two rings and a ring of rock slabs).
  Same shapes, same single light flash, but built up, held and eroded away. The flat-solid version stays
  as `_play_old` for `EVOSHARD_NO_BUILDFX`.
- The five old status loops now live in `StatusFx` beside the other nine: Burn (flame tongues up the skin),
  Shock (flickering jagged arcs round the torso), Chill (see-through frost crust with crystals), Numb
  (pale rings settling over the legs), Poison (stain ring and rising green clouds). `Combatant._sync_status_fx`
  uses `StatusFx` when `FxKit.enabled`, else the `SpellFx` particles (still there as the fallback).
- Gallery sets: `render.sh fx_gallery out.png loops` and `... elements`; frames in `docs/art/fx/loops.png`
  and `docs/art/fx/elements.png`.

## Built (step 253: V9 Distorted-run effects and the Forge flourish)

- `DistortFx` (`scripts/visuals/distort_fx.gd`): the Distortion Engine gets two ribbon rings turning
  against each other over its core and six violet motes that rise and erode (`DistortionEngine._ready`);
  an Aether Core pickup gets an orbiting ring, a crown of five shards and rising motes
  (`Pickup._ready`, for material ids `aether_core_*`; the beam, pips and label are unchanged).
- `CurseSign` (`scripts/visuals/curse_sign.gd`, a child of the player from `setup`): while
  `PlayerController.distortion` holds curses, a slow violet rune ring turns under the player with one
  bead per curse (the count is the second cue). It fades in on the way into the dungeon and out on every
  way out, since it only watches the property the scene already sets and clears.
- `ForgeFlourish` (`scripts/ui/forge_flourish.gd`, `MenuScreen.play_forge`): a 1 s see-through burst over
  the Forge page on a corruption result (reroll: blue ring with six spokes; twist: violet jagged star;
  nothing: a faint grey ring collapsing inward) and when a reroll's new value is revealed. It never
  blocks input.
- Gallery: `tools/sh/render.sh fx_gallery out.png distort` (engine, core, curse) or `curse` alone;
  frames in `docs/art/fx/distort.png`. Test: `tests/unit/test_step253.gd`. `fx_gallery.gd` sets the
  distortion on the dungeon, not the player: the arena rewrites `player.distortion` every frame.
- Not covered: the flourish is menu-only (no render of it; it is plain `_draw`). V8 landed in step 252.

## Built (step 565: combo impact, Shatter as the pilot; docs/PLAN-revision-1.md V1)

Owner: the combos are great but don't pay off; each needs its own moment. Shatter first; the other five wait for the owner's verdict (step 569).
**Verdict (28 Dec 2026):** sound and look both better than the old ones; go ahead with the other combos.

- **`ImpactFeel`** (`scripts/visuals/impact_feel.gd`), the layer every combo uses: `strike()` on the contact frame (a hit pause on
  `PlayerController._hitstop`'s `time_scale` route with `HITSTOP_SCALE`, a camera kick through `camera_rig` so the Screen shake option
  scales it, one soft light that rises and falls) and `mark()` (a ground decal that stays about 2 s; at most 8). Only the first combo in
  half a second gets the pause, kick and light; every combo keeps its mark.
- **`FxDebris`** (`fx_debris.gd`): chunks that fly, bounce, skid and melt, ground spikes (a MultiMesh each, one draw each) and body
  parts flown as their own nodes. New meshes in `FxKit`: `ice_block`, `ice_chunk`, `spike`, and the drawn `frost_texture`.
- **`ShatterFx`** (`shatter_fx.gd`): a see-through ice block (`fx_ice.gdshader`) and crystals lock round the enemy, cracks race over it,
  and at 0.1 s it bursts: chunks, the frost sheet, a thin line and leaning spikes at the burst's reach, and a run of spikes to each
  enemy it hurt. An enemy it killed comes apart: each joint's meshes fly off (the torso in four, cut by whole triangles, solid ice
  inside). A kind whose corpse holds a death blast's warning (Rustcarapace, Mirebulb) does not break. A boss or mini-boss is cracked,
  not frozen: `fx_crack.gdshader` on copies of its own meshes. Damage, radii and timing are unchanged.
- **Lessons:** a dead enemy hands its model to its corpse inside `receive`, so anything that wants it must take it before the damage
  (`ShatterFx.remember`); packed arrays held in an `Array` are copied on each read, so build them as plain arrays; a flying body part
  draws every surface again for each overlay, inner pass and shadow, so it gets one inner pass and no shadow.
- **Gallery:** `render.sh fx_gallery out.png shatter` runs the whole reaction (one enemy, a kill, three splashed with a red tell, a
  mini-boss) with the camera pinned and the HUD off, and prints the draw calls and triangles each adds. Old against new:
  `docs/art/fx/shatter_old_vs_new.png`.
- **Counts** (peak over the standing scene, old → new): one enemy +13 draws / +672 triangles → +20 / +1,176; three splashed
  +17 / +752 → +24 / +1,429; a kill +34 / +32,648 → +27 / +18,003; a mini-boss +13 / +672 → +46 / +29,033 (the cracked skin draws the
  boss a second time for about a second).

## Built (step 569: the other five combos and the two ground reactions; docs/PLAN-revision-1.md V2)

**Verdict on the sound (28 Dec 2026):** all twelve rows of the old-against-new page "new is better"
(https://claude.ai/artifact/7RMFnExgPuZGEXSRnxFzwn). The look: the owner approved it the same day.

- **`ComboFx`** (`scripts/visuals/combo_fx.gd`): what every combo's moment shares, lifted out of `ShatterFx` (which now extends it):
  the clock and its events, `remember()`, breaking a body into its parts, the cracked skin, puffs, rings and streaks. `FxMarks`
  (`fx_marks.gd`) draws the ground marks and the debris materials. Damage, radii and timing are unchanged.
- **Conduct** (`conduct_fx.gd`): a thin leader, then at 0.08 s a strike from the sky; a fern mark; flickering arcs crawl along the
  ground from enemy to enemy, one `conduct_zap` each. Kill: charred, then crumbling to ash and smoke.
- **Blight Flare** (`blight_fx.gd`): the body swells and blisters, pops at 0.16 s into a rolling green fireball; embers rise, drift
  and die. No ice-like shards and no crack. Kill: it swells and bursts.
- **Sunder** (`sunder_fx.gd`): a blade's crescent, at 0.09 s the ground splits (a fissure with lit lips, slabs standing up) while
  armour plates fly off, bounce and lie flat. Kill: cloven into two halves that fall apart.
- **Arc Bleed** (`arc_bleed_fx.gd`): three cuts (0.06 / 0.17 / 0.28 s), then slashes that leap enemy to enemy 0.11 s apart, at
  most five. Rose, never red. Kill: sliced into three bands.
- **Overload** (`overload_fx.gd`): streaks, grit and a ring drawn inward, at 0.15 s the blast; sparks bounce on the floor; a robot's
  plates shed by the hit fly off. Kill: the body is squeezed, then blown apart.
- **Flashfire and steam** (`ground_reaction_fx.gd`): a wall of flame rolls out to the warning circle's edge (a kill burns to ash);
  steam freezes nothing (no hit pause): ice pieces, a column and a low cloud. The warning circle and its timing are unchanged.
- **Primed** (`StatusFx.sync_primed`): a small gem (two points base to base, a shape as well as the reaction's colour) pulses over an
  enemy whose status your weapon or a ready spell would set off; the nearest three within 14 m.
- **Lessons:** a debris piece is tuned after it is thrown (`FxDebris.chunk/spike/part` return it: gravity, drag, bounce, streak,
  flat); a weapon family's rules are only synced on an attack, so "what could I set off" reads the weapon itself.
- **Gallery:** `render.sh fx_gallery out.png <conduct|blight|sunder|arc_bleed|overload|ground|primed|shatter>`. Old against new:
  `docs/art/fx/<name>_old_vs_new.png`; the gem: `docs/art/fx/primed.png`.
- **Counts** (peak over the standing scene, draws / triangles, old → new):

  | | one enemy | a kill | three splashed | a mini-boss |
  |---|---|---|---|---|
  | Conduct | 24 / 516 → 36 / 1,386 | 37 / 32,414 → 60 / 33,194 | 44 / 704 → 57 / 2,130 | 22 / 500 → 27 / 1,098 |
  | Blight Flare | 20 / 628 → 49 / 14,686 | 41 / 32,592 → 57 / 55,538 | 36 / 756 → 63 / 14,846 | 21 / 628 → 52 / 28,256 |
  | Sunder | 27 / 544 → 39 / 1,671 | 38 / 31,960 → 30 / 17,944 | 40 / 1,108 → 58 / 1,985 | 20 / 900 → 35 / 1,607 |
  | Arc Bleed | 15 / 440 → 23 / 1,400 | 33 / 32,328 → 25 / 18,008 | 23 / 564 → 28 / 1,892 | 15 / 440 → 20 / 440 |
  | Overload | 10 / 632 → 34 / 1,618 | 30 / 32,612 → 40 / 18,600 | 23 / 832 → 43 / 1,706 | 10 / 632 → 34 / 1,618 |

  Flashfire 17 / 19,256 → 58 / 23,825; steam 15 / 4,392 → 8 / 696; the primed gems 16 / 1,796 for three.

## Built (step 578: a combo kill's work is done on the loading screen)

- **Found:** every combo kill cut the body's meshes again (20-110 ms a kill), not only the first: each spawn loads its own copy of the
  model, so a cache keyed by mesh never matched.
- **Fixed:** cuts are kept by the mesh's file; the split is four times faster; `ComboFx.warm_kind` / `warm_art` make every breaking
  kind's cuts and the ground marks on the title's loading screen ("Readying the creatures"), sliced so the bar moves.
- **Measured** (`render.sh warm_audit [warm]`, RTX 3080): a kill's work 20-110 ms → 6-15 ms. It costs about 3 s of loading and about
  40 MB of video memory. A new creature kind is covered by itself (`ComboFx.warm_list` reads `EnemyProfiles`).

