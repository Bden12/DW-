# Ashveil: the caster (player, Cast evolution)

![Ashveil](../sheets/ashveil.png)

**Concept:** Cindrel grown slight and wild, leaning into its spell while its own coat burns off behind it as smoke. The owner's pick, "C Smoulder", from
[three looks](../concepts/ashveil_takes.jpg) (step 521).

**Status:** the body is in the game's files, but nobody can become it yet (rows A1, A2 and A4 of `docs/PLAN-new-forms.md`).

**Original work:** sculpted and painted from nothing by our own scripts, as Cindrel.

**Silhouette keys (game camera):**
- A mane of long curls streaming back over the shoulders, white to ash to black.
- A tail that opens at the end like a black flower with the flame inside.
- The slimmest of the four forms.

**What each feature became:**

| Feature | On Cindrel | On Ashveil |
|---|---|---|
| Skull | round, short muzzle | the same, leaner, both fangs, a scowl |
| Ears | very big | set wide, swept a little back |
| Hair and nape | a tuft, black stripes | the same, then the smoke mane |
| Chest | flame mark, ember core | the same |
| Hands and feet | black gauntlets and boots | the same, bigger, on jointed hocks |
| Tail | bushy, live flame | curls of smoke wound round the flame |

**Palette:** Cindrel's, plus ash (`#A39A9C`), smoke (`#6C646C`) and char (`#2A252C`). No red.

**Motion:** the mane has its own bone, `Mane`: `SkinRig` lifts it in a run, throws it up on a blow and lets it trail the head. Loose sparks are effects, not part of the body (row A2).

**How it is built:** `tools/blender/ashveil_hero.py`, on `ashveil_takes.py` (the mane's and plume's curls), `grown.py` and Cindrel's kit. Joints: `JOINTS` there and
`ModelLibrary._r_ashveil` must match. 1.75 m (1.95 m to the ear tips), radius 0.5, 29,732 triangles (cap 30,000), one 2048 coat and one normal map. Weapons are held at 1.1x;
the staff and wand are still to be checked when they exist (rows SP5, SP6). Test: `test_step521.gd`.
