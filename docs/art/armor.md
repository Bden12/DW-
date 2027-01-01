# Armor models: one direction for cores and boards

The art director's recommended designs (step 697; the owner asked for them to be taken as they are).
**Cores widen the shoulders; boards spread low on the back.** Presentation only: no stat, price or save reads any of it.

## Files and plumbing

| What | Where |
|---|---|
| Shared build kit (primitives are the weapons') | `tools/blender/armor_kit.py` |
| Core builders / board builders | `tools/blender/build_armor_cores.py` / `build_armor_boards.py` |
| Models | `art/armor/<family>.glb` (`bark_plate`, `scout_board`, ...), sources `art/armor/src/` |
| Load, wear, card shape, fit per form, palettes | `scripts/visuals/armor_shapes.gd` (`ArmorShapes`) |

`ArmorShapes.dress(model, core_item, board_item)` wears them (the player, films, menu and title previews call it);
`ModelLibrary.item_shape(g)` gives the piece on its own for cards and Bag rows (`GearArt`, `GearThumbs`).
A family shows as soon as its `.glb` exists: until then it keeps the emblem and is not worn.

Build: `$BPY tools/blender/build_armor_cores.py [id ...]`, then `tools/sh/import.sh`. Look:
`tools/sh/render.sh armor_sheet out.png worn "Bark Plate" - 6` (all five forms), `... grades "<family,...>" pyrefang`,
`... cards "<family,...>"`.

### Parts (a glb's object names)

| Part | Hangs from | Origin, as modelled (metres, -z forward) |
|---|---|---|
| `chest` | torso | on the spine at shoulder height (nape collar, short collar straps) |
| `shoulder` | torso, a mirrored pair | the RIGHT pauldron's centre, +x outward; rolls out up to 25 degrees when the arm is raised past level |
| `cap` | upper arms, a mirrored pair | the RIGHT shoulder joint |
| `belt` | torso | the hips joint |
| `mark_l`, `mark_r`, `mark` | torso | Deep gear's one mark: on the left or right pauldron (modelled as `shoulder`), or on a board (as `back`) |
| `back` | torso | the board's centre, its face toward +z, upright (the game leans it 38 degrees, face up to the camera: step 698) |

Reference body (1.6 m): pauldron centre x 0.28; waist half-width 0.20, front z -0.17; hips 0.29 under the pauldrons.

## Zones

| Piece | Owns | Rule |
|---|---|---|
| Core pauldrons | shoulders, outward and a little up | nothing below shoulder height - 0.08 on the back |
| Core collar, arm caps, straps | neck sides, upper arms | collar under 0.06 tall, open in front; keep a 0.12 circle clear round the chest core (0.18 Magmaul) |
| Core belt | front and side waist | top below hips - 0.02; never behind the hip line |
| Board slate and wings | mid and lower back, tail root upward | top 0.10 under shoulder height; wholly behind the body; a 0.14 notch for the tail |

The board is a **rigid aether slate** on a stubby dark spine post, no chest straps. The tail hides its middle, so
**every board's identity is in its wings and outline**.

Forms: **Magmaul**'s rocks are torso-fixed, so its pauldron is an outer brim under and beside them; upward parts only
beyond x 0.95. **Flarelock**: pauldrons outboard of the barrels, nothing behind z 0.05. **Cindrel**'s head hides
anything inside x 0.30. **Ashveil**'s mane drapes over the slate's top. Nothing covers a face, a tail flame or the
chest core.

## Shared language

- 2 or 3 thick bevelled slabs over a dark under-frame that shows as a 3 cm rim (it separates armor from white fur).
- Plates are the middle value with a light edge. Armor is coloured satin (roughness about 0.55, metallic 0.3); weapons stay polished steel.
- Slots: `metal` main plates, `edge` lips, `grip` under-frame, straps, post and slate face, `cloth` rigid hanging panels,
  `dark` the grade trim (as on weapons), `bone` natural accents, `glow` unused below Omega.
- Trim sits on the pauldron rim and buckle, or the slate's outer frame.
- **Omega**: aether trim with emission. No haze and no particles (three auras would fog the face and chest core).
- **Ascended, Aetherforged**: the weapons' layer shader on `metal` and `edge`, veins at 60%.
- **Deep variants** (lantern layer) are the family model plus one mark, the same size at every grade: Wickbearer (Scout)
  a caged wick lamp at the chevron's point; Duskward (Bulwark) a dark crescent brow over the slab's top; Lampwright
  Plate (Bark) a lantern on the left pauldron's top ledge; Hushglass Mail (Tide) a dark glass disc standing on the right shell.
  Lab Leyline and Lab Endurance are the plain Sage and Bulwark models.
- **Triangles** shown at one grade: a core 3000 (both pauldrons; built at 1200-2900), a board 2200.
- Bag rows and gear slots show a core as one pauldron, large; the item card shows both pauldrons close together, without collar or belt (they read as thin hoops).
- Siege parts point sideways or down, never up (they must not read as Flarelock's barrels). Boards grow out and back, never up.

## Palettes

metal / edge / grip / cloth, then the trim ladder Alpha to Zeta (Omega is aether #73D9FF for all).

| Family | Hook (black shape) | metal edge grip cloth | Trim | Card view |
|---|---|---|---|---|
| Bark Plate | stacked square ledges | #6B5A3A #A4915E #332A1F #4F6137 | #3A3630 #85572C #9AA0A6 #B8923A #3F7A52 #1F1A14 | front three-quarter |
| Tide Mail | drooping rounded shells | #3F7F72 #A5D3C0 #1D3836 #2E5A55 | #38424A #8A5E34 #B9C4C8 #C58A78 #5A4C8A #15272A | yaw 35 |
| Cinder Coat | backswept flame-cut tongues | #5F514B #C08A52 #251F1E #7A4A2A | #3A3434 #95562E #A5A29E #C89432 #6A4A6E #141010 | yaw 60, tails trailing |
| Storm Harness | forked prongs, up and out | #4B5578 #D5CB8C #23273A #39415F | #34363E #8E6230 #C4C9D2 #C9A84A #2E7A80 #111320 | dead front |
| Gloam Shroud | hanging pointed pennants | #5D5066 #A595A8 #27222C #453A4E | #36333A #7C5A40 #98949E #8F8A5A #4A6A62 #120F16 | front three-quarter |
| Bloodrust Cage | open ribs with holes through | #7D5236 #BC906A #30221B #57483A | #3B332E #9A6434 #8C9094 #B08A3C #4C6470 #1A100C | yaw 45 |
| Scout Board | swept chevron | #5F7A4A #BCD092 #222B20 #42573A | #34383A #8E6030 #B5BCC0 #C29A38 #2F6E70 #10150F | top-down, point up |
| Sage Board | open ring | #9B8455 #DCC890 #2C2720 #6E5C7A | #3C3834 #8C5C30 #C2C4CC #C9A040 #3E4A88 #17130E | face on, hole clear |
| Bulwark Board | broad rounded slab | #7A7D70 #BABEAE #2A2D2A #55604E | #353535 #90602F #ACB2B8 #B89240 #35587A #121312 | yaw 25, thickness shows |
| Catalyst Board | three canisters | #7E8A3A #C6CF6C #272B18 #56632E | #393A30 #986A2E #A9B0A4 #C4A244 #2E7C6A #13160A | yaw 30 from above |
| Siege Board | anvil with side rams | #6E6450 #B3A27A #26231D #4E4434 | #33312E #86502A #93989E #AE8434 #3C4C66 #100E0B | low yaw 30 |
| Longsight Board | one long diagonal rail | #56606A #AEB9C0 #20252B #5E5140 | #2F3134 #946634 #BFC6CC #BE983E #286068 #0E1013 | face on, corner to corner |

## Per-form fit (from the hips joint: x out, y up, z back)

| Form | Core: scale, x, y | Board: scale, y, z |
|---|---|---|
| Cindrel | 0.85, 0.30, 0.29 | 1.3, 0.04, 0.42 |
| Pyrefang | 1.1, 0.42, 0.70 | 1.35, 0.30, 0.40 |
| Magmaul | 1.3, 0.92, 1.00 | 1.7, 0.55, 0.78 |
| Flarelock | 1.15, 0.46, 0.47 | 1.3, 0.14, 0.46 |
| Ashveil | 1.0, 0.30, 0.41 | 1.25, 0.10, 0.40 |

Every core at every grade, and a few worn: ![armor cores](armor_cores.png)

`ArmorShapes.FIT` holds these with whatever the renders corrected (step 697: Cindrel's core 0.95 and x 0.33, Magmaul's x 1.00).

## Grade ladders

Each grade keeps the one before unless it says "replaces". Sizes are per side on the reference body; "out" is the total
half-width from the centre line.

### Cores (pauldrons)

| Grade | Bark Plate | Tide Mail | Cinder Coat |
|---|---|---|---|
| Alpha | one flat square slab, out 0.40, 0.22 deep | one round dome shell, out 0.40 | one wedge plate, one back point 0.08 |
| Beta | second slab stacked beneath, out 0.45 | scalloped lower lip, three lobes 0.05 | three back tongues, longest 0.14 |
| Gamma | top slab tilts up; 0.07 notch between layers | second shell overlaps below, out 0.47 | short rigid coat tail 0.18 behind each shoulder |
| Delta | three ledges, widest on top, out 0.50 | one side fin 0.10 per shell | tongues in two tiers, upper rising 20 degrees |
| Epsilon | two stubby branch knots 0.09 on outer corners | three shells cascading down the arm, out 0.53 | coat tail splits into two blades, 0.26 |
| Zeta | slabs split into overhanging bark shelves, out 0.55, 0.32 deep | fin becomes a 0.18 wave crest curling outward | tall outer tongue 0.22 up-back, out 0.54 |
| Omega | crown of three rising ledges plus antler branch 0.18, out 0.58 | great curled breaker, hollow gap beneath, out 0.58 | fan of five long blades swept back 0.34, tails 0.32, out 0.58 |

| Grade | Storm Harness | Gloam Shroud | Bloodrust Cage |
|---|---|---|---|
| Alpha | small plate, one stud prong 0.07 | soft peaked cap, one hanging point 0.10 | two curved bars over the shoulder |
| Beta | prong splits into a fork, 0.11 | three points, uneven lengths | third bar and an outer hoop, out 0.45 |
| Gamma | flat coil drum under the fork, out 0.47 | bone hook 0.10 rising from the crest | square studs 0.05 on each rib |
| Delta | second shorter fork aimed outward | second layer of pennants, longest 0.22 | bars become a double row, gap between |
| Epsilon | long prong 0.22, bent like a bolt | crest peaks up-out 0.14, out 0.52 | short chain of three links hanging outside |
| Zeta | forks joined by an arched bridge, open under | hooks become two curved thorns 0.18 | outer spikes 0.12 radiating, out 0.55 |
| Omega | three forks fanned like a burst, longest 0.28, out 0.58 | tattered wing-like mantle, five points to 0.32, thorn crest, out 0.58 | birdcage dome, crossing arches, spike crown 0.16, out 0.58 |

### Boards (half-width of the whole board)

Picture sheet: `docs/art/armor_boards.png` (every board at every grade, and worn).

**As built (step 698, after the art director's look at the renders):** the half-widths are a ladder of 0.23, 0.26, 0.29,
0.33, 0.36, 0.40, 0.46 (Alpha to Omega), so the lowest grades show past the tail; heights stay. Where a number below is
smaller, the builder widens the grade (`spread`). Longsight's rail is 0.52 to 0.90. Bulwark's top lame is the widest at
Epsilon, its Zeta edges run straight between the corner blocks, its Omega has three round scallops a side; Siege Omega's
hammer heads flare; Catalyst Zeta is a thick eight-sided pipe.

| Grade | Scout Board | Sage Board | Bulwark Board |
|---|---|---|---|
| Alpha | small arrowhead slate, half 0.17 | disc with small centre hole, radius 0.16 | rounded square, half 0.17, 0.05 thick |
| Beta | notched tail: two swept points, half 0.22 | hole widens to a true ring | lower edge rounds; thick rim, half 0.22 |
| Gamma | detached second chevron below, gap 0.04 | four square tabs 0.06 round the ring | two side flaps with seams, half 0.27 |
| Delta | swept wing 0.12 each side, half 0.30 | outer second ring segment each side, half 0.28 | flaps wrap forward round the flanks; central ridge |
| Epsilon | wing splits into two feather blades | two small tablets on short arms, half 0.32 | turtle shell of three lames, half 0.34 |
| Zeta | wingtips turn outward-back 0.14, half 0.38 | ring breaks into four arcs, radius 0.34 | four corner bastions 0.10, notched outline |
| Omega | three-blade swallow wings, half 0.44 | double concentric ring with eight points, radius 0.42 | great scalloped fortress shield, half 0.42, two layered rims |

| Grade | Catalyst Board | Siege Board | Longsight Board |
|---|---|---|---|
| Alpha | one sideways canister on slate, half 0.17 | thick block with flared top, half 0.18 | diagonal rail 0.40 long |
| Beta | three canisters in a triangle | one square ram stub each side, half 0.23 | lens drum 0.10 on the upper end |
| Gamma | bent pipes loop out each side, half 0.27 | rams gain wide flat heads | counterweight at lower end, rail 0.52 |
| Delta | outer canisters splay like petals | two stacked rams per side, half 0.31 | folded bipod legs splay from the lower end |
| Epsilon | five vessels, centre one a large sphere | toothed wheel radius 0.12 at each lower corner | second parallel rail, visible slot, length 0.66 |
| Zeta | coiled ring of pipe round the sphere, half 0.38 | pile anchors down-back 0.18, half 0.39 | three stabiliser vanes at the upper tip, length 0.76 |
| Omega | orrery: sphere in two rings, six flasks radiating, half 0.44 | twin great hammers out sideways, anvil spine, half 0.44 | observatory rail 0.90, stacked lens rings, crossbar: a long off-centre X |

## Risks and their checks

1. **Tail and head swallow the board** (worst on Cindrel): from the game camera behind, in silhouette, every board
   breaks the outline on both sides and is tellable apart. Try Scout and Sage at Alpha and Omega first.
2. **Grades blur at 120 px**: each family Alpha to Omega side by side from above at game size, then greyscale and
   squint. Two neighbours that match need a different part count or notch, not a bigger scale.
3. **Armor erases the form or clips**: all five forms in silhouette in Omega Gloam Shroud and Omega Bulwark must still
   be named; then an overhead swing, a run and a two-handed gun hold.
