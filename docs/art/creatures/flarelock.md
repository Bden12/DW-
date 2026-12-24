# Flarelock: the gunner (player, Shot and Blast evolution)

![Flarelock](../sheets/flarelock.png)

**Concept:** Cindrel grown into a grim, patient gunner whose body is a battery: slag chimneys on its shoulders vent the heat, and its tail is a
powder keg with the flame as the fuse. The owner's pick, "B Cannoneer", from [three looks](../concepts/flarelock_takes.jpg) (step 503).

**Status:** in the game since step 530: Cindrel's third evolution. Its balance pass (row F5 of `docs/PLAN-new-forms.md`) is next.

**Original work:** sculpted and painted from nothing by our own scripts, as Cindrel.

**Silhouette keys (game camera):**
- Four glowing chimneys behind the head: no other form has lights on its shoulders.
- Broader than Cindrel, about half as wide as Magmaul; no slabs.
- A round, fat black tail end with a small flame on a thin fuse.

**What each feature became:**

| Feature | On Cindrel | On Flarelock |
|---|---|---|
| Skull | round, short muzzle | the same, wider, heavier jaw, small tusks |
| Ears | very big | shorter and thicker |
| Cheek ruff | ragged | a full beard with singed black ends |
| Back | black stripes | the same, plus four chimneys of cooling slag with fire inside |
| Chest | flame mark, ember core | the same, bigger core |
| Hands and feet | black gauntlets and boots | the same, bigger, on jointed hocks |
| Tail | bushy, live flame | a fat keg, the flame on a fuse |

**Palette:** Cindrel's, plus slag (`#211C22`, ash on top, ember cracks). No red.

**How it is built:** `tools/blender/flarelock_hero.py`, on `flarelock_takes.py` (the grown face, legs, chimneys) and Cindrel's kit. Joints: `JOINTS` there and
`ModelLibrary._r_flarelock` must match. 1.85 m, radius 0.55, 29,110 triangles (cap 30,000), one 2048 coat and one normal map. Weapons are held at 1.2x. Test: `test_step503.gd`.
