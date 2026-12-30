---
name: creature-model
description: Build or edit an EvoShard creature model in Blender (scripted bpy, signed-distance shapes): rebuild the .glb, import, model sheets, triangle budgets. Use for how a creature or boss looks, a new creature or evolution form, or "make the models look better".
---

# Creature models (Blender, scripted)

Source of truth: `tools/blender/build_creatures.py` (one builder per creature), using `tools/blender/kit.py`. Output: `art/creatures/<id>.glb` (loaded by the game) and `art/creatures/src/<id>.blend` (editable, but the next scripted build overwrites it). Contract and budgets: `docs/art/README.md` §5. Run the `setup` skill first if `$BPY` is missing.

## Anchors
Read this instead of the code (lean-session skill). Template: the step 39 commit (`brinecrab_sentinel`, `gullrake`).

| What | Where |
|---|---|
| Rig (joints the game animates) | `scripts/visuals/model_library.gd`: `IDS` + `_r_<id>()`; helpers `hips_at`, `pivot`, `part`, `pair`, `limbs` (arms[0] = right = the "arm" channel), `hand`, `eyes`; `model.flyer`, `model.gait` |
| Rig export | `$GODOT --headless --path . --script res://tools/export_rig.gd -- res://tools/blender/rig.json` |
| Builder | `tools/blender/build_creatures.py`: `def <id>(c)` + `BUILDERS`; one `c.sculpt(joint, what, sculpt, cell, tris)` per part |
| A limb that bends (step 610) | recipe: `hock(leg, side, knee, ankle, ball_z)`; sculpt: set `g.bone = f"Shin{i}"` / `f"Foot{i}"` before the shapes of each part, then `c.bend(f"Leg{i}", g)`; a limb built by one call (roots) takes `line={bone: (from, to)}` instead (`stalker_bends`). The rest of the body stays rigid. In `rig.json` replace only your creature's block: others may have drifted |
| Build + sheet | `tools/sh/rebuild_models.sh <dir> <id>` (prints triangles); per mesh: `$BPY tools/sh/glb_tris.py -v art/creatures/<id>.glb` |
| Face close-up | `tools/sh/render.sh model_sheet <dir> <id> face` (head views only; judge eyes and ears here, the sheet is too small) |
| Look cheaply | `python3 tools/sh/peek.py <dir>/<id>.png` (front + game camera, small); `--panels 4` for the game camera alone |
| Budgets | regular enemy 7–15k (up to 25k with a painted hide, step 319), swarm kind about 5k, player up to 30k, mini-boss up to 20k, boss up to 35k; `test_step10` holds every glb at 4k–30k, bosses 35k |
| Hitbox | `tools/hitbox_audit.gd` (0 flagged); `radius` / `hit` in `SliceContent.ENEMIES` |
| Commit | the `.glb`, the `.blend`, `rig.json`, and the sheet in `docs/art/sheets` (shrunk) |

## Props (the camp's kit, step 49)
Hard-surface pieces use the same pipeline without the rig or sculpting: `tools/blender/build_props.py`
(`def <id>(p)` + `BUILDERS` + `BUDGET`; `p.box` bevelled boxes, `p.cyl`, `p.ring` swept rings,
`p.wedge`, all in Godot coordinates, +z = the front). `$BPY tools/blender/build_props.py [id ...]`
prints triangles and fails over budget; then `tools/sh/import.sh`. Slots `alloy alloy_dark trim glow
accent cloth crystal dark` are swapped by name in `PropKit` (`scripts/visuals/prop_kit.gd`); place with
`PropKit.place`, repeat with `PropKit.multi` (one MultiMesh per piece), add collision as plain boxes.
Check in camp: `tools/sh/render.sh screenshot_camp <hub|plaza|street>`.
- A new source folder needs a `.gdignore` (the script writes one in `art/props/src`), or the Godot
  import tries to open the `.blend` files and hangs.
- Judge stalls from the game camera: it is steep, so roofs and awnings are most of what you see;
  keep awnings short and in the stall's colour (a deep grey awning hid the whole stall).

## People (keepers, scouts, the traveller; step 301)
People do not use the creature rig: one skinned mesh each, on a 45-bone skeleton, posed by code.

| What | Where |
|---|---|
| Who they are | `tools/blender/build_people.py`: one function per person (palette, hair, clothes, props) |
| Shared anatomy and clothes | `people_parts.py` (face, hair, hands, legs, trunk, sleeves, belts); shapes, bones, colour baking in `people_kit.py` |
| Build, import, sheets | `tools/sh/rebuild_people.sh <dir> [id ...]` (several Blenders at once; about 100 s for all thirteen) |
| Faces | `tools/sh/render.sh model_sheet <dir> <id ...> face` |
| Motion | `tools/sh/render.sh person_strip <dir> <id> [stand turn greet talk <move> ...]`: one row per move, eight moments |
| In the camp | `tools/sh/render.sh screenshot_camp stall_<vendor id> out.png` |
| Stands, fidgets, greetings | `scripts/visuals/person_moves.gd` (data: poses as hand positions from the chest joint) |
| The animator | `scripts/visuals/person_model.gd`: leg and arm IK, weight shifts, breathing, gaze, blinking, stepping turns, cloth springs |

- People walk by themselves when their owner moves them (step 469, `PersonModel._walk_feet`; sheet: `person_strip <dir> <id> walk`). No `BLENDER` found in a worktree: `export BLENDER=/d/CLAUDESF/blender/blender-5.3.1-windows-x64/blender.exe`.
- A new person = a builder + `PersonMoves.PEOPLE` row + `ModelLibrary.NPC_IDS`; `test_people` holds one mesh, 6-22k triangles, known channels.
- Colour is baked per vertex (alpha = glow, UV = roughness/metal), so everyone shares `person.tres`: one draw each.
- Heads are modelled life-size, then enlarged and lowered at the end (`HEAD_SIZE`, `HEAD_DROP`), hats and hair with them. Judge hands-to-face moves on the filmstrip, not from the numbers.
- Things held are modelled for a hanging arm (`P.hand`: wrist at the origin, fingers down, palm in, thumb forward).
- From the game camera you see hats, hair, shoulders and backs: put the character there.

## How the game uses it
- The recipe in `ModelLibrary` (`scripts/visuals/model_library.gd`) still builds the **rig**: the joints `Hips`, `Head`, `Arm0..`, `Leg0..`, `Wing0..`, `Tail0..` that `CreatureModel` animates. `_dress` then removes the recipe's primitives and parents each glb mesh to the joint named before `__` in its name (`Head__face`).
- Materials are replaced **by slot name**: `main belly dark accent glow eye sclera pupil glint claw metal`. That keeps variant tints, hit flashes and glows working. Colours in Blender are only a preview.
- `ModelLibrary.use_art = false` brings the primitives back; `ink` / `toon` are style toggles (also `ink toon` args to `model_sheet` and `screenshot_field`).

## Design sheet first (new creature, new form or a redesign)
Before the first builder edit, settle the design on one page and get it approved; it is cheaper than a rebuild cycle.
1. **Feature table**: one row per feature (skull, head fins/crest, back, chest/core, hands, tail, colour), one column per form of the line, as in art README §3 (Player evolution lines). Every change from the base form needs a reason (reshaped, not just added); keep the skull, belly, core and tail tip across a line.
2. **Size contract from the code, not the docs**: height, `body_radius`/`radius`, hips height and joint positions (`rig.json`, `slice_content.gd`, `ModelLibrary._r_<id>`). The rig does not move in a redraw; a moved joint means re-exporting `rig.json` and re-checking animation.
3. **Rough silhouettes**: front and game-camera (from above and behind) per form, drawn as simple SVG shapes (an artifact page or a file in the scratchpad), plus the feature table. Each form needs a different silhouette from above. There is no image model here; if the user has reference art, match proportions against it.
4. **Show it, wait for a yes** (or a redirect), then build. Blockouts in the kit (one rebuild plus a sheet is about 25 s) are the real iteration tool; the sheet is only for agreeing the direction.
5. Build one form, look at its sheet, then the rest; finish with the hitbox audit and one filmstrip for gaps at the joints.

## Painted hides (step 319, the current look for monsters)
Templates: `tools/blender/monsters.py`, `monsters_wild.py` (feathers, shell, plants), `monsters_guard.py` (armour, cloth, the boss), `monsters_gloam.py` (wound `roots`, `drip` moss, `shelf`/`shroom` fungus, `warts`, toad limbs), `monsters_lab.py` (machines: `bolts`, `cable`, `vine`, `moss`, `gash`; grafts: `jar`, `stitches`), `monsters_sky.py` (the Ascended look: `seam`, `star`, `halo`, `shard`), `crescent`). A mesh whose name holds `disk` stays its own part (`kit._merge`), like `eyes`/`crown`/`array`, so a fight can hide it. New redraws go there; the old builder stays in `build_creatures.py` while an evolved form wraps it.
- End the builder with `c.paint_hide(TONES[id])`, add the id to `ModelLibrary.HIDES` (colour, streak scale, bump, roughness per slot). `c.detail` scales every part's budget.
- `spikes=("dark",)` on `c.sculpt` turns that slot's tips into crisp cones (mane, shell spikes); small tips melt away on the grid. `ribbon(...)` for cloth, ears and leaves; `c.balls` for chains.
- Concept first: `OUT=<dir> python tools/blender/concepts/designs.py <id> [small|big]` renders kit shapes without Blender (4 s small).
- Production builders preview the same way: `OUT=<dir> python tools/blender/concepts/preview.py <id ...>` (about 10 s each). Fix shapes there, then build.
- `paint_hide` merges each joint into one mesh. Parts named `eyes*`, `crown*`, `sac*`, `array*`, `mane*`, `antlers*`, `staff*`, `banner*`, `shield*`, `gem_sun*`/`gem_moon*`/`gem_star*` stay apart: what breaks off must be its own node, and held things would widen the hitbox audit's body.
- Thin work (grilles, wheels, water) vanishes on a big part's coarse grid: give it its own `c.sculpt` with a small `max_cell`. Big spiky designs need a low `detail` (1.0-1.5) to stay under 25k; caps in `test_step10.gd` are 30k, bosses 35k.
- All-white slots flatten in the game's sun: keep `main` a real colour and leave white for `belly` or `accent`. Metallic above about .3 on `main` goes black outdoors.
- Judge in the game's light, not on the sheet: `KINDS="Gristlehop,Mirebulb" tools/sh/render.sh screenshot_field kinds out.png`.
- On Windows `rebuild_models.sh` uses the portable Blender in `../blender` by itself.

## The loop
1. If a recipe's rig changed (new joint, moved pivot), re-export it:
   `$GODOT --headless --path . --script res://tools/export_rig.gd -- res://tools/blender/rig.json`
2. Edit the builder. Coordinates are **Godot model space, in the joint's local frame** (+Y up, forward is −Z, metres). The kit converts to Blender (x, −z, y). The joint's rest position is in `rig.json`.
3. `tools/sh/rebuild_models.sh /tmp/sheets <id>`: builds and prints `id: N triangles, M parts`, imports into Godot, then renders `/tmp/sheets/<id>.png` (front, 3/4, side, back, game camera, silhouette).
   The import also bakes a shadow shape per part (`tools/import/shadow_shapes.gd`, step 622); `test_step622` fails for a part without one: run `tools/sh/import.sh`, which bakes them again when the baker changed.
4. **Open the sheet and look.** Check from the game camera too (the 5th view): the silhouette must read at that size. Compare against the design sheet notes in art README §3.
5. In-game check: `tools/sh/render.sh screenshot_field guard /tmp/f.png` (field enemies) or `screenshot /tmp/b.png boss` / `sluice`. Filmstrips: `tools/sh/render.sh anim_sheet /tmp/a enemies <id>` or `anim_sheet /tmp/a <id>`. Moving parts must follow their joints.
6. Hitboxes: `$GODOT --headless --path . --script res://tools/hitbox_audit.gd` compares the model's size with its capsule and hit radius (0 flagged, or a reason in `KNOWN`). A model that grew or shrank needs its `radius` / `hit` (enemies) or `body_radius` (forms) updated.
   `$BPY tools/sh/glb_tris.py -v art/creatures/<id>.glb` for per-mesh triangle counts. Then `tools/sh/check.sh`: `test_step10` holds every glb between 4k and 30k triangles (bosses 35k).
7. Ship with the `verify-and-ship` skill: regenerate `docs/art/sheets` (`tools/sh/render.sh model_sheet res://docs/art/sheets`) and shrink the PNGs.

## Sculpting API (kit.py)
- Shapes (Godot coords; `rot` in degrees, YXZ):
  - `ball(c, r)`
  - `blob(c, radii, rot)` (ellipsoid)
  - `limb(a, b, ra, rb)` (tapered capsule)
  - `tip(a, b, r)` (a cone to a point)
  - `rbox(c, half, round_r, rot)`
  - `cyl(a, b, r, round_r)`
  - `torus(c, R, r, rot)`
- `s = Sculpt("main")`, then:
  - `s.add(shape, slot=None, k=0.04, sym=False)`: smooth union; `k` is the blend radius.
  - `s.carve(shape, k, slot=None, sym=False)`: smooth subtraction; `slot` colours the cut walls.
  - `s.paint(shape, slot, sym=False)`: colour only, no change in shape.
  - `sym=True` mirrors across x.
- `c.sculpt(joint, what, s, cell, tris, max_cell=None)` meshes it as `<joint>__<what>`. `cell` is the finest grid; `tris` is the triangle budget the grid is sized to. `max_cell` caps the grid for thin parts.
- `c.eyes(joint, r, pos, look, lid, lid_slot, iris)`: layered eyes (sclera, iris, pupil, glint). `lid` 0–1 gives a scowl.
- `c.balls(joint, what, [(c, radii, slot)], segs)`: small separate spheres (cores, rivets).
- `tip(...)` added in the `"claw"` slot becomes a separate **low-poly cone** (claws, teeth, spikes, horns). Other claw-slot shapes go to a fine `_teeth` mesh.
- Register new builders in `BUILDERS`; `main(ids)` writes the files.

## Lessons (in `LESSONS.md`)
Read `LESSONS.md` once before your first rebuild in a session: each lesson there cost a rebuild cycle.
