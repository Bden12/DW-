# Armor models: Carapace (cores and boards)

Smooth layered plates that hug the body (step 699; the owner's pick of three looks, after "sleek and cool", with
Ratchet: Deadlocked's armor as loose inspiration, never copied). **Cores cap the shoulders; boards run down the
spine and stand their family's shape off the back.** Presentation only: no stat, price or save reads any of it.

## Files and plumbing

| What | Where |
|---|---|
| Build kit: the forms' bodies, `Piece` (domed lames, shells fitted to a body; the weapons' primitives) | `tools/blender/armor_kit.py` |
| Core builders / board builders | `tools/blender/build_armor_cores.py` / `build_armor_boards.py` |
| Models | `art/armor/<family>.glb`, sources `art/armor/src/` |
| Load, wear, card shape, pauldron fit per form, palettes | `scripts/visuals/armor_shapes.gd` (`ArmorShapes`) |

Build: `$BPY tools/blender/build_armor_cores.py [id ...]` (boards alike), then `tools/sh/import.sh`. Look:
`tools/sh/render.sh armor_sheet out.png worn "Bark Plate" - 6` (all five forms), `... grades "<family,...>" pyrefang`,
`... cards "<family,...>"`, `... moves "<core>" "<board>" 6`. **Reshaped a form?** Run `$BPY tools/blender/armor_kit.py`,
paste its rows into `ArmorShapes.FIT`, and rebuild all twelve.

### Parts (a glb's object names)

| Part | Hangs from | Modelled |
|---|---|---|
| `shoulder` | torso, a mirrored pair; rolls up to 25 degrees with a raised arm | once, in "pad space" (the right pivot at the origin), scaled per form |
| `cap` | upper arms, a mirrored pair (the lower lame) | once, in pad space |
| `chest__<form>` | torso (collar yoke, flank bands) | per form, ray-fitted to its body |
| `back__<form>` | torso (the board) | per form: fitted spine lames, the family's shape behind them |
| `mark_l`, `mark_r`, `mark__<form>` | torso: Deep gear's one mark | pauldron marks in pad space, board marks per form |

Draws, worn set, average over the six pairs (step 699 against the step 697-698 models): Alpha 13.7 surfaces from
24.5, Omega 20.0 from 26.2. `part_mesh` joins a grade's slots of one material into one surface; keep it so.
Triangles (all forms' parts of one wearer): a core at most 8500, a board 6000. One wearer is on screen, so draws
matter more than triangles.

## Look

- One large smooth plate per shoulder, glossy (metallic 0.55, roughness 0.3), one lower lame on the arm; no
  stacks of bands and no dark under-frame. Every part of a piece that shares a material is one surface.
- The grade's trim colour is the main plate's rim; **Omega**: aether trim with emission. No haze, no particles.
- A thin aether inlay line on the plates (blue: friendly). No saturated red.
- **Ascended, Aetherforged, Deep**: the weapons' layer shader on `metal` and `edge`.
- **Deep variants**: Wickbearer (Scout) a caged wick lamp at the chevron's point; Duskward (Bulwark) a dark crescent
  brow; Lampwright Plate (Bark) a lantern on the left pauldron; Hushglass Mail (Tide) a dark glass disc on the right.
  Lab Leyline and Lab Endurance are the plain Sage and Bulwark models.
- Every grade changes the outline by a part of its own; the plates also grow in three sizes (Alpha, Gamma, Epsilon).
- Boards sit behind the tail and under the head: they must break the outline on both sides from the game camera
  (`SIZE` in `build_armor_boards.py` sets the shape's size per form; a card shows Cindrel's, at most 1.4 wide). Boards grow out and back, never up.

## Families

| Family | Shape on the plate or back |
|---|---|
| Bark Plate | squared plates, stacked ledges, square pegs, a crown of squared fins |
| Tide Mail | round shells cascading down the arm, a side fin, a curling breaker |
| Cinder Coat | teardrop plates with backswept flame tongues, coat tails from Epsilon |
| Storm Harness | forks up and out: one prong, forked, a second fork, a burst of three |
| Gloam Shroud | peaked hood, hanging points, curved thorns, a swept mantle |
| Bloodrust Cage | open arches with gaps, an outer hoop, studs, spikes, a crown |
| Scout Board | swept chevron wings, notched tail, second chevron, feathers, swallow blades |
| Sage Board | open ring, tabs, outer arcs, ring broken into four, a second pointed ring |
| Bulwark Board | broad rounded slab, flaps, keel, three lames, bastions, scalloped rim |
| Catalyst Board | canisters: one, three, pipes, a sphere and vessels, a ring of flasks |
| Siege Board | anvil, side rams, heads, wheels, pile anchors, great hammers |
| Longsight Board | one long diagonal rail, lens, weight, legs, second rail, vanes, a crossbar |

Every grade of every family, and worn: ![armor cores](armor_cores.png) ![armor boards](armor_boards.png)

## Palettes

metal / edge / grip / cloth, then the trim ladder Alpha to Zeta (Omega is aether #73D9FF for all).

| Family | Hook (black shape) | metal edge grip cloth | Trim | Card view |
|---|---|---|---|---|
| Bark Plate | stacked square ledges | #7A6038 #D9BE7A #2A2118 #4F6137 | #3A3630 #85572C #9AA0A6 #B8923A #3F7A52 #1F1A14 | front three-quarter |
| Tide Mail | drooping rounded shells | #237F74 #BDF0DC #102B2A #2E5A55 | #38424A #8A5E34 #B9C4C8 #C58A78 #5A4C8A #15272A | yaw 35 |
| Cinder Coat | backswept flame-cut tongues | #6B4A42 #F0A85A #241815 #7A4A2A | #3A3434 #95562E #A5A29E #C89432 #6A4A6E #141010 | yaw 60, tails trailing |
| Storm Harness | forked prongs, up and out | #3B4C8C #EBD98A #151A30 #39415F | #34363E #8E6230 #C4C9D2 #C9A84A #2E7A80 #111320 | dead front |
| Gloam Shroud | hanging pointed pennants | #5E4478 #C3AEDB #1E1628 #453A4E | #36333A #7C5A40 #98949E #8F8A5A #4A6A62 #120F16 | front three-quarter |
| Bloodrust Cage | open ribs with holes through | #8A5230 #E3B083 #261812 #57483A | #3B332E #9A6434 #8C9094 #B08A3C #4C6470 #1A100C | yaw 45 |
| Scout Board | swept chevron | #4F7D3C #CDEB94 #172417 #42573A | #34383A #8E6030 #B5BCC0 #C29A38 #2F6E70 #10150F | top-down, point up |
| Sage Board | open ring | #B08A3E #F4E0A0 #2B2313 #6E5C7A | #3C3834 #8C5C30 #C2C4CC #C9A040 #3E4A88 #17130E | face on, hole clear |
| Bulwark Board | broad rounded slab | #48586A #D9E2E6 #1E2428 #55604E | #353535 #90602F #ACB2B8 #B89240 #35587A #121312 | yaw 25, thickness shows |
| Catalyst Board | three canisters | #7F9426 #DDF06A #20260F #56632E | #393A30 #986A2E #A9B0A4 #C4A244 #2E7C6A #13160A | yaw 30 from above |
| Siege Board | anvil with side rams | #7A6648 #D8C08C #251F16 #4E4434 | #33312E #86502A #93989E #AE8434 #3C4C66 #100E0B | low yaw 30 |
| Longsight Board | one long diagonal rail | #4A6272 #C4DAE8 #151E26 #5E5140 | #2F3134 #946634 #BFC6CC #BE983E #286068 #0E1013 | face on, corner to corner |

