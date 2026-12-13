---
name: creature-model
description: Build, edit or add a ShardFall creature model in Blender (scripted with bpy) - sculpting with signed-distance shapes, rebuilding the .glb, importing into Godot, reviewing model sheets, keeping triangle budgets. Use for any change to how a creature or boss looks, a new creature or evolution form, or "make the models look better".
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
| Build + sheet | `tools/sh/rebuild_models.sh <dir> <id>` (prints triangles); per mesh: `$BPY tools/sh/glb_tris.py -v art/creatures/<id>.glb` |
| Look cheaply | `python3 tools/sh/peek.py <dir>/<id>.png` (front + game camera, small); `--panels 4` for the game camera alone |
| Budgets | regular enemy 7–15k, swarm kind about 5k, player 12–15k, boss up to 20k; `test_step10` holds every glb at 4k–20k |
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

## The loop
0. **Judge and show close-ups, not sheet thumbnails.** The sheet panels are 360 px: a 3 cm change on a 1.6 m model is a few pixels, so passes look like nothing changed and real faults (lumpy surface, goggle eyes, thorn-like tufts) stay hidden. Use `tools/sh/render.sh model_closeup <dir> <id>` (head, upper body, legs, full at 1100 px) and send before/after from the same camera.
1. If a recipe's rig changed (new joint, moved pivot), re-export it:
   `$GODOT --headless --path . --script res://tools/export_rig.gd -- res://tools/blender/rig.json`
2. Edit the builder. Coordinates are **Godot model space, in the joint's local frame** (+Y up, forward is −Z, metres). The kit converts to Blender (x, −z, y). The joint's rest position is in `rig.json`.
3. `tools/sh/rebuild_models.sh /tmp/sheets <id>`: builds and prints `id: N triangles, M parts`, imports into Godot, then renders `/tmp/sheets/<id>.png` (front, 3/4, side, back, game camera, silhouette).
4. **Open the sheet and look.** Check from the game camera too (the 5th view): the silhouette must read at that size. Compare against the design sheet notes in art README §3.
5. In-game check: `tools/sh/render.sh screenshot_field guard /tmp/f.png` (field enemies) or `screenshot /tmp/b.png boss` / `sluice`. Filmstrips: `tools/sh/render.sh anim_sheet /tmp/a enemies <id>` or `anim_sheet /tmp/a <id>`. Moving parts must follow their joints.
6. Hitboxes: `$GODOT --headless --path . --script res://tools/hitbox_audit.gd` compares the model's size with its capsule and hit radius (0 flagged, or a reason in `KNOWN`). A model that grew or shrank needs its `radius` / `hit` (enemies) or `body_radius` (forms) updated.
   `$BPY tools/sh/glb_tris.py -v art/creatures/<id>.glb` for per-mesh triangle counts. Then `tools/sh/check.sh`: `test_step10` holds every glb between 4k and 20k triangles.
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

## Lessons (each cost a rebuild cycle)
- **Evolution lines** (step 65): reshape the base form's features per branch (same skull, belly, core, tail
  tip) instead of drawing a new animal; the feature table is in art README §3 and the research in
  `docs/art/research-player-forms.md`. `peek.py` writes `<name>_peek.png` next to its input: send its output
  to the scratchpad (`--out`) so the untracked-files hook is not tripped. Edge-loop/pole advice from skinned
  mesh tutorials does not apply here (rigid parts per joint); check for gaps in one filmstrip instead.
- **Faceted crystals** (step 44's crown): call `c._cones(joint, what, [("add", tip(a, b, r), "glow", 0), ...], segs=6)`
  directly; a `tip` in a sculpt comes out as a smooth rounded cone. A part you hide in game
  (a breakable crown) needs its own mesh name to find it (`Hips__crown`).
- **A boss body that bends** (the Leviathan) is not a glb: it is `SerpentBody`, a tube rebuilt
  each frame with a shader for scales and belly; only its fins are modelled.
- **The budget asks for the whole creature, but each part overshoots its own `tris` by up to half**
  at its `cell` floor (step 39: 17.2k from parts summing to 12k). Set part budgets about a third
  under the target, and lower `segs` on eyes (10, or 8 on small kinds) before cutting the silhouette.
- **Fanned feathers need to point out and back** (yaw from about 95° down to 35°). Aimed along the
  wing they merge into one rod.
- **A paint the slot of the body around it adds nothing.** Pick a slot that differs (a dark mantle on
  a pale gull read as cow spots; leave it plain).
- **Thin grooves and seams: `paint`, not `carve`.** A carve narrower than about 2 grid cells breaks into dashes at the budget's grid. Paint a stripe instead (or carve wider and shallower).
- **A stripe on a curved body: paint a thin slab** (`rbox` with half-width about 0.02–0.026 through the centre), not a torus. A torus only meets the surface where its radius matches, so the line comes out broken.
- **Thin sheets** (wings, fins, leaves, petals, streamers) need their own sculpt with a small `max_cell` (0.007–0.016). Otherwise they vanish or turn to holes. The default cap is 0.06.
- **Claws and spikes as cones**, never on the fine grid (about 500 triangles each there).
- **Openings:** to show something inside a shell (Hexlantern's lantern), carve a flat `rbox` through the shell, not a ball.
- **Budgets:** players 12–15k triangles, regular enemies 7–15k, the mini-boss and boss up to 20k, a coil segment about 2k. Spend triangles on the silhouette and face first. Raise a single part's `tris` rather than lowering `cell` everywhere.
- Don't decimate with border protection (it folded meshes). The kit already snaps vertices to the surface, splits material borders and sets normals from the surface gradient. If a part looks faceted, raise its `tris`.
- Every creature gets a mouth and readable eyes. Keep element colours and the red-danger / blue-safe language (art README §2).
- Rebuilding changes the glb's bytes even when the shape is the same. Commit only the creatures you meant to change (`git checkout` the others).
- `art/creatures/src/.gdignore` keeps Godot from importing the .blend files. `*.blend1` backups are off and gitignored.
