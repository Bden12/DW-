# Pyrefang: the blade fighter (player, Slash evolution)

![Pyrefang](../sheets/pyrefang.png)

**Concept:** Cindrel grown lean and fast: a tall upright fire-fox with blades of its own. Redrawn in Cindrel's sculpted and painted style in step 505.

**Original work:** sculpted and painted from nothing by our own scripts, as Cindrel.

**Silhouette keys (game camera):**
- Tall and narrow, with a long muzzle and tall ears swept back.
- A flame mane at the nape: the only form with fire between its shoulders.
- Black fur blades down the spine and on the forearms; a long tail with the biggest flame.

**What each feature became:**

| Feature | On Cindrel | On Pyrefang |
|---|---|---|
| Skull | round, short muzzle | narrower, the longest muzzle, bared fangs, a scowl |
| Ears | very big | tall, swept back |
| Cheek ruff | ragged | longer locks that end in embers |
| Back | black stripes | black fur blades under a flame mane |
| Chest | flame mark, ember core | the same, taller flame, smaller core |
| Hands and feet | black gauntlets and boots | the same with claws, a forearm blade |
| Tail | bushy, live flame | longer and thinner, bigger flame |

**Palette:** Cindrel's: white coat, soot black, ember orange to yellow. No red.

**Motion:** a fast loping run with a strong forward lean; a low crouch before the charge finisher; spells snap out with one arm.

**How it is built:** `tools/blender/pyrefang_hero.py`, on `grown.py` (what the grown forms share) and Cindrel's kit. Joints: `JOINTS` there and
`ModelLibrary._r_pyrefang` must match. 1.9 m (2.34 m to the ear tips), radius 0.5, 29,310 triangles (cap 30,000), one 2048 coat and one normal map. Test: `test_step505.gd`.

**Gameplay tie-ins:** Slash specialty; Ember Bolt and Flare Burst; needs Slash tech and a Normal clear. It is the "skill" evolution.
