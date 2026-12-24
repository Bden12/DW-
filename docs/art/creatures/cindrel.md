# Cindrel: rookie fire fox (player, the game's mascot)

![Cindrel](../sheets/cindrel.png)

**Concept:** A young white fox who stands upright and thinks it is already a hero. Plucky and friendly with a cocky
smirk. It is the first form of Pyrefang and Magmaul, and the face on the store page (step 483, owner's pick: take A,
"plucky", with some of the cocky take's eyes; the final face approved 23 Dec 2026).

**Original work:** sculpted and painted from nothing by our own Blender scripts. No picture, AI image or 3D generator,
downloaded model or earlier fox mesh was used as a source. The fox it replaces was not ours to sell everywhere (`docs/PLAN-steam.md`).

**Silhouette keys (game camera):**
- Two very big ears, black behind, and a white hair tuft between them.
- A big head with ragged cheek fur, on a small body.
- Three black stripes on the back of the head; a bushy tail with a black end and a live flame.

**Parts:**

| Part | Shape | Notes |
|---|---|---|
| Eyes | almond, amber, looking inward at you | under a brow ridge and sculpted lids; the iris touches the lids, so no white ring shows |
| Muzzle | short fox wedge, black nose with nostrils | closed smirk that climbs one cheek, one fang |
| Mask | black, swept up and back | only a thin liner under the eye: more black there turns it into a raccoon |
| Ears | tall, black backs, ember-orange insides, white fluff | they lag and spring behind the head |
| Chest | layered ruff over a black flame mark | **ember core** in the middle |
| Arms and legs | white fur into black gauntlets and boots | cuffs end in ragged tufts |
| Tail | 4 joints, big and bushy | black end; the flame has its own shader |

**Palette:** white coat (`#D9D1C7` in paint), soot black, ember orange to yellow. No red.

**Motion:** the shared walk, run and strikes (art README §7). On top: it blinks, its eyes shut when hit and when it falls,
and the ears and tail follow the body late.

**How it is built:**
- `tools/blender/cindrel_hero.py` (the fox: every measure of the face is in `P`), on `cindrel_takes.py` (head, arm, tail,
  colours) and `hero_kit.py` (painting, skinning, fur normal map). `blender --background --factory-startup --python
  tools/blender/cindrel_hero.py` writes the `.glb` and `.blend`; `FACE=1` and an output path builds the head alone.
- One skinned model: `ModelLibrary._dress_skinned`, and `SkinRig` copies `CreatureModel`'s joints onto the bones. The joints in
  `ModelLibrary._r_cindrel` and `JOINTS` in `cindrel_hero.py` must match.
- 29,902 triangles (cap 30,000), one 2048 coat texture and one fur normal map. Tests: `test_step483.gd`.

**Gameplay tie-ins:**
- Ember Bolt leaves from the chest, in the glow colour.
- Takes the Slash (Pyrefang) or Blunt (Magmaul) branch at level 15 (GDD 02).
