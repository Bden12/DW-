# Cindrel: rookie fire fox (player, the game's mascot)

![Cindrel](../sheets/cindrel.png)

**Concept:** A young white fox who stands upright and thinks it is already a hero. Bright-eyed, eager and scrappy: a friend who
is good in a fight. It is the first form of Pyrefang and Magmaul, and the face on the store page. Redesigned in step 581: the owner
liked the theme and colours of the step 483 fox but found it off-putting (a scowling mask, a hard stare, a long thin muzzle). He
picked "Hero" from three looks (`docs/art/cindrel-looks.jpg`) and the "Fang" eye markings from four (`docs/art/cindrel-eyes.jpg`).

**Original work:** sculpted and painted from nothing by our own Blender scripts. No picture, AI image or 3D generator,
downloaded model or earlier fox mesh was used as a source. The fox it replaces was not ours to sell everywhere (`docs/PLAN-steam.md`).

**Silhouette keys (game camera):**
- Two very big ears, black behind, and a white hair tuft between them.
- A big round head on a short, sturdy body, with oversized gauntlets and boots.
- Three black stripes on the back of the head; a bushy tail with a black end and a live flame.

**Parts:**

| Part | Shape | Notes |
|---|---|---|
| Eyes | large, open, dark pupils in amber | the iris fills the opening, so no white ring shows; both look at you |
| Muzzle | short and wide, black nose with nostrils, cream lower face | an open grin with two small even fangs |
| Eye markings | black above the eye, one long spike up and out, a small one under the outer corner | never a spike towards the nose: that is the scowl. Never a ring round the eye: that is a lemur |
| Forehead | a small ember flame | matches the core and the tail |
| Ears | tall, black backs, ember-orange insides, white fluff | they lag and spring behind the head |
| Chest | layered ruff over a black flame mark | **ember core** in the middle |
| Arms and legs | white fur into black gauntlets and boots | cuffs end in ragged tufts |
| Tail | 4 joints, big and bushy | black end; the flame has its own shader |

**Palette:** warm white coat (`#E6DCCF` in paint), soot black, ember orange to yellow. No red.

**Motion:** the shared walk, run and strikes (art README §7). On top: it blinks, its eyes shut when hit and when it falls,
and the ears and tail follow the body late.

**How it is built:**
- `tools/blender/cindrel_hero.py` (the fox; every measure of the face is `hero_face()` in `cindrel_looks.py`), on `cindrel_takes.py` (head, arm, tail,
  colours) and `hero_kit.py` (painting, skinning, fur normal map). `blender --background --factory-startup --python
  tools/blender/cindrel_hero.py` writes the `.glb` and `.blend`; then write its two images over
  `art/creatures/cindrel_cindrel_coat.png` and `_fur_n.png` and import; `FACE=1` and an output path builds the head alone.
- One skinned model: `ModelLibrary._dress_skinned`, and `SkinRig` copies `CreatureModel`'s joints onto the bones. The joints in
  `ModelLibrary._r_cindrel` and `JOINTS` in `cindrel_hero.py` must match.
- 29,902 triangles (cap 30,000), one 2048 coat texture and one fur normal map. Tests: `test_step483.gd`.

**Gameplay tie-ins:**
- Ember Bolt leaves from the chest, in the glow colour.
- Takes the Slash (Pyrefang) or Blunt (Magmaul) branch at level 15 (GDD 02).
