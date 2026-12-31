# Creature models: lessons

Part of the `creature-model` skill; `SKILL.md` says when to read this.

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
- **Budgets:** players up to 30k triangles (step 176), regular enemies 7–15k, mini-bosses up to 20k, bosses up to 35k (step 162), a coil segment about 2k. Spend triangles on the silhouette and face first. Raise a single part's `tris` rather than lowering `cell` everywhere.
- Don't decimate with border protection (it folded meshes). The kit already snaps vertices to the surface, splits material borders and sets normals from the surface gradient. If a part looks faceted, raise its `tris`.
- Every creature gets a mouth and readable eyes. Keep element colours and the red-danger / blue-safe language (art README §2).
- Rebuilding changes the glb's bytes even when the shape is the same. Commit only the creatures you meant to change (`git checkout` the others).
- `art/creatures/src/.gdignore` keeps Godot from importing the .blend files. `*.blend1` backups are off and gitignored.
- **Wrapping a builder with several sculpts** (step 126, `warcaller(c, horns=True, pennant=True)`): a switch that skips a sculpt inside a per-side loop needs `continue` only at the loop's end; the wrapper's extra sculpts add to the parent's triangle count (14.96k Warcaller → 16.5k Bogmarshal with ~2.5k of additions at tiny budgets); `export_rig.gd` needs `godot --import` first in a fresh container.
- **An evolved form that wraps its parent's builder** (step 125): give the parent switches (`stormwing(c, crest=False, edge=False)`) and insert the new `def` *after the parent's last line*. Inserting it after a loop inside the parent moved the Stormwing's tail into the Sporewing's builder; the evolved model looked right, but the parent would have lost its tail on its next rebuild. Afterwards rebuild the parent and check its triangle count matches the committed glb, then `git checkout` its files.
- **Detail on a big glowing part** (step 162, the Matriarch's sac): judge it in game, not on the sheet. An emissive slot at
  energy 1.2 washed the whole sac into one flat blob (0.4 plus a rim keeps the shading); painted veins vanished at its grid
  (raise them as `add` limbs, about 0.025 thick: 0.017 broke into dashes, 0.03 read as a watermelon); and a vein drawn as a
  straight limb between two surface points sinks inside a curved part: place its points on the surface (`on_sac` in the
  builder). `_jit(i, k)` scatters warts and blisters the same way every rebuild.
- **Eyes and ears** (step 173, Pyrefang): a bare `c.eyes` ball in a round socket reads as googly/buggy. Sculpt the
  lids into the head after the socket carve (an upper and a lower flattened, tilted `blob` in the mask's slot) for an
  almond eye; keep `iris` at 0.72 or less (a bigger iris ellipsoid swallows the pupil and leaves a glowing bead) and
  raise `pupil` (0.66) instead, so no white ring shows. The kit `lid` ball only works in a deep socket (else it pokes
  out of the skull as bumps). A fox ear is a stack of flattened, tilted blobs narrowing to a `tip`, coloured with
  offset `paint` slabs (back, tip, inside); a round `tip` cone reads as a horn. Judge both on the `face` close-up.
- **Black marks must look like fur, not clean lines** (step 173). Cindrel's fox gets this from its painted
  coat (`hero_kit.py` paints every mark's edge hair by hair, step 483). A sculpted model
  gets it from `kit.fur(shape, amp, period, comb, seed)` around a `paint` shape: the border breaks into pointed tufts
  combed along `comb` (towards the white). Sizes that read: face marks amp 0.035–0.04, period 0.022; gloves and boots
  amp 0.09, period 0.026–0.03; a tail tip amp 0.14. Small amps vanish on the body's coarser grid.
- **A mark on a curved chest** (step 174): build it from blobs that are deep in z (half-depth about 0.15) so every one
  meets the surface; a flame is a wide base plus tilted narrow tongues of uneven height, each wrapped in `fur`. A
  single `fur` blob reads as a plain oval (a target). Tufts that stick out of the tail inflate its mesh boxes, which
  `hitbox_audit` counts as volume: give the reason in `KNOWN` rather than shrinking the tail.
- **An intense face** (step 175): brows and upper lids tilt *down toward the nose* (positive z-roll on the +x side;
  a negative roll reads sad or calm), brows in the mask's slot (white brow slabs read as blocks), a smaller pupil
  (0.5) shows more glowing iris, and a snarl is a short dark gap carve plus `claw`-slot fangs and two thin crease
  limbs on the muzzle. Keep the lip and crease shapes small or the muzzle turns lumpy from the front.
- **Arms that read** (step 178, Pyrefang): stacked round blobs on a constant-radius limb give sausage arms. Taper
  every segment (upper arm 0.072 to 0.052, forearm 0.056 to 0.038), add a small bicep in front and a forearm swell
  just below the elbow, mark the elbow with its own ball, and slope the body's shoulders down from the neck (two
  limbs, not one bar across) so the arm's shoulder ball can stay small. Spikes off the elbow read as a growth: keep
  forearm tufts short and swept close to the arm.
- **A torso that reads** (step 181, Pyrefang): one tall pelvis blob under a pinched waist gives an hourglass with a
  bulge hanging at the crotch. Build ribcage, chest, abdomen, a short pelvis tipped forward and glutes behind as
  separate blobs; thighs as a tapering limb with a quad in front and a hamstring behind; hip tufts point back,
  never out (outward ones widen the hips). Fur-edge the belly paint too, or its outline reads as a pot belly.
- **Put marks on the surface, don't guess it** (step 185, Magmaul): `_hit(sculpt, origin, dir)` in
  `build_creatures.py` marches the sculpt's field and returns the first surface point. Use it for cores, cracks
  and spine tufts on a body built from many blobs. Glowing cracks need a width of about 0.03 on a 0.006–0.007
  grid (0.02 broke into confetti), and ember paint on tuft tips must stay small (0.045) or it reads as extra ears.
- **A painted boss over budget** (step 367, Zenith Sovereign): `tris`, not `max_cell`, sets the count (a finer grid is decimated down to
  `tris`, then colour borders add about half again). Keep `max_cell` fine and lower `tris`. Put thin gold trim in its own sculpt, or the
  decimation chews it. Region 4 is lit by night: gold at metallic .85 goes black and at .25 olive; .45 with a warm tint reads as gold.
- **A machine of many small parts** (step 438, Klaxon: 51k on the first build): every `claw`-slot piece that isn't a cone goes to a second mesh cut to 300 triangles, so pistons and pins in `claw` vanish: give them the body's
  slots. Rivets are six-sided `c.balls`. A thin glowing line is an `add` band at least 0.05 wide, not a `paint` of 0.02. A flared horn needs its own sculpt. Print each part's triangles before trimming.
- **Wings that become something else** (step 445, Vesper): give each wing a second joint (`CreatureModel.wing_tips`, `Tip0`/`Tip1` in the rig) and cup the skin in its own space (a height field, `sail` in `monsters_knell.py`), with bands
  *across* the wing: shut (`"fold"`), they run round the body like a bell's. Keyed `"wing"` lifts and `"sweep"` throws the spread wings; a held wing stops beating. `peek` the filmstrip at full size: the sheet frames a 5.6 m boss by its game height.
- **A big painted mark lost on a flat sheet** (step 652, Vesper's wing panels): `split_borders` only looks along edges, so a mark inside one decimated triangle vanishes. Give that `c.sculpt` a
  `refine` (the longest edge a border may sit in, about .1) and lower its `tris`. Paint the top face alone with a slab just above the surface (`panel` in `monsters_knell.py`).
- **The starter fox's face** (step 483, `cindrel_hero.py`; three owner rounds). "Derpy" was: round eyes with white all round the iris, eyes
  looking apart, a tiny muzzle, a gaping mouth. What fixed it: almond openings with the iris touching both lids, a brow ridge, a longer muzzle, a
  closed smirk laid on the skin in 3D, and black under the eye cut to a thin liner (more reads as a raccoon). Eyes "too picture-like" = glossier and
  smoother than the coat: paint them with the same brush strokes. Shut lids as one dark disc read as sunglasses; a lash line and a dim fur rim fix it.
- **Skinned creatures** (step 483): a glb with a Skeleton3D goes through `ModelLibrary._dress_skinned` + `SkinRig`. Joints must match the builder's
  `JOINTS`; import before running any script after adding a class, or the tool hangs. `FACE=1` builds the fox's head alone (about 1 min).
- **A new form in Cindrel's quality** (step 503, Flarelock): copy `flarelock_takes.py` for posed looks (`hero_preview/forms.gd` renders them with a real gun), then
  `flarelock_hero.py` for the rigged one, about 3 min a build. `Part.scale` wears the same head smaller. Copy the printed grip offset into `_r_<id>`'s `hand(...)`,
  add the id to `ModelLibrary.PAINTED`. `FORM=<id>` puts any form on `weapon_sheet` and `anim_sheet moves`. Dark specks in a bake are NaN: look for a power of a negative number.
- **Redrawing a form in Cindrel's quality** (step 505, Pyrefang and Magmaul): put what the forms share in `grown.py` and keep one `<id>_hero.py` each. Sharp patches of the wrong colour
  on folded fur were texture islands lying over themselves: `hero_kit.unfold` cuts them, so look for overlap there before repainting. The rig stays, only the grips move (copy the printed offsets).
  Rocks read as bricks until they are faceted `boulder`s. Replay `evolution_film.sh` too: it wears the same model.
- **Rebuilding a painted form can re-pack its texture** (step 553: Cindrel and Flarelock came out with scrambled fur). Godot kept the
  old extracted `art/creatures/<id>_<id>_coat.png` and `_fur_n.png`. Write the images inside the new glb over them, then import again.
- **Cindrel's redesign** (step 581, `cindrel_looks.py`): "off-putting" was the mask's angry brow, a small pupil in a bright iris and a long thin muzzle. What fixed it:
  black only above and outside the eye, pupils at 0.6 or more of the iris, a wide short muzzle, an open grin with two even fangs. Several thin upward spikes read as
  eyelashes: make them thick and sweep them back. Heads alone (`FACE=1`, three at once) are the cheap loop. A shorter body fails `test_swing_paths` (weapons in the floor) and the
  run's cadence: keep the shoulder joint near 0.77 m and the hips near 0.5.
- **Recolouring a painted boss** (step 653, Bellwether): the `main` slot's colour is the content `color` in `SliceContent` (`test_step319` wants `HIDES` `main` null).
  Black marks on a thin spun shell were holes: the triangle budget had coarsened its grid. Judge a moved part with `screenshot_under <dir> <region> face,side,back`.
- **Gold that turns green** (step 654, Solarch): `ModelLibrary._hide` divides a `HIDES` colour by 0.52 and cuts it off at 1, so a bright one loses its red first. Keep the red
  at about `c4`-`cc` and raise the slot's tone in `TONES` instead. A thin gold ray reads on a pale floor when it lies on a wider dark one.
