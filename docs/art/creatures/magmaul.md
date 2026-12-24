# Magmaul: the magma brute (player, Blunt evolution)

![Magmaul](../sheets/magmaul.png)

**Concept:** Cindrel grown into a walking volcano: a top-heavy brute with cooling lava on its back and fists of rock. Redrawn in Cindrel's sculpted and painted style in step 505.

**Original work:** sculpted and painted from nothing by our own scripts, as Cindrel.

**Silhouette keys (game camera):**
- The widest form: two boulder shoulders, and arms that hang to the knees.
- Cracked lava boulders down the spine, lit from inside.
- A short flame crest between small, thick ears.

**What each feature became:**

| Feature | On Cindrel | On Magmaul |
|---|---|---|
| Skull | round, short muzzle | the widest, heavy jaw, tusks, a scowl |
| Ears | very big | small and thick, a flame crest between them |
| Cheek ruff | ragged | a full beard |
| Back | black stripes | faceted boulders with ember seams, on the shoulders and spine |
| Chest | flame mark, ember core | the same, bigger core, glowing cracks |
| Hands and feet | black gauntlets and boots | big fists with rock knuckles and lit seams, heavy clawed feet |
| Tail | bushy, live flame | short and thick, 3 joints, flame tip |

**Palette:** Cindrel's, plus cooled lava with ember seams. No red.

**Motion:**
- A heavy stomp: small bob, big squash. The run is a bound with a moment in the air each step (`run_duty`, `run_swing`, `heft`).
- Swings throw the whole upper body; the charge finisher brings both fists overhead and slams them down.

**How it is built:** `tools/blender/magmaul_hero.py`, on `grown.py` (what the grown forms share) and Cindrel's kit. Joints: `JOINTS` there and
`ModelLibrary._r_magmaul` must match. 2.2 m, radius 0.85, 29,732 triangles (cap 30,000), one 2048 coat and one normal map. Test: `test_step505.gd`.

**Gameplay tie-ins:** Blunt specialty; Flare Burst and Minor Mend; needs Blunt tech, STR and a timed clear. It is the "power" evolution.
