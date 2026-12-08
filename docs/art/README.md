# ShardFall — Art Direction

This is the visual bible for ShardFall. It covers how things should look, the colour rules the game already uses, and the contract a real 3D model has to follow so it can replace a stand-in without code changes.

- **Creature design sheets:** [`creatures/`](creatures/).
- **Rendered model sheets:** [`sheets/`](sheets/). Regenerate them with `tools/model_sheet.gd` (see the end of this doc).

![Every creature at true scale](sheets/lineup.png)

*Left to right: Spire Leviathan (head), Sluiceguard, Hexlantern, Stormwing, Rustcarapace, Mirebulb, Gristlehop, Magmaul, Pyrefang, Cindrel. These are the current stand-ins built from primitives.*

---

## 1. Pillars

1. **Readable from the high camera.** The game is played from a high three-quarter camera, as in the homage. Every creature has to be identifiable from its **silhouette alone** at about 120 px tall, seen from above and behind. Each sheet's last panel is the game-camera silhouette, and it is the test that counts. Push one or two big shapes per creature (Magmaul's fists, Rustcarapace's dome and horn, Stormwing's wingspan, Hexlantern's hood) rather than small detail.
2. **Mythic-natural.** The world is old stone, moss, water and crystal, threaded with glowing **aether veins**. The creatures belong to it:
   - bodies are animal and elemental (salamander, wolf, beetle, bulb-plant, heron, lantern spirit)
   - "armour" is grown: rock plates, shell, bone or coral, never bolts and panels
   - the one built thing is the Sluiceguard, an ancient construct of the Spire
3. **Every creature carries an aether core.** A glowing node in its element's glow colour, usually on the chest. It is the series' visual signature and makes the element readable at a glance. Glow parts pulse slowly at rest and flare when the creature casts or uses a special.
4. **Chunky, toy-like proportions.** Big heads and hands on rookies, exaggerated mass on brutes, few large forms. Low-poly with flat or soft-gradient colour; no realistic texturing. Colour and shape carry the read, not texture detail.
5. **Evolution is visible.** An evolution keeps the base form's palette, core and tail flame, then pushes one idea hard:
   - Pyrefang: lean, fast, blades
   - Magmaul: mass, fists, cracks

   A player should see the old creature inside the new one.

## 2. Colour language

### Element palettes

Each creature has its own **main** colour (its body). The element supplies the **accent** (secondary material) and the **glow** (core, veins and eyes). These values come from `ModelLibrary.ELEMENT_PALETTE`.

| Element | Accent (secondary material) | Glow (core / veins / eyes) | Notes |
|---|---|---|---|
| Fire | `#382924` cooled magma rock | `#FF8C1F` ember orange | plates and boulders crack open to the glow |
| Water | `#C7DBD1` pale coral / shell | `#4DE6FF` aqua | wet sheen allowed (low roughness on accent) |
| Thunder | `#4D5266` slate | `#FFEB4D` storm yellow | glow on leading edges: wing edges, crests |
| Dark | `#1F1A29` soot | `#BF59FF` violet | glow from *inside* forms (lantern, hood eyes) |
| Ground | `#6B735A` mossy stone | `#FFB340` amber | moss patches on top surfaces, amber seams |
| Neutral | `#D1C28C` bone | `#B3FF80` pale green | bone spurs and horns |

Derived materials:
- **belly** is the main colour lerped 45% toward warm white.
- **dark** is the main colour darkened 60% (feet, claws, joints, roots).
- **eyes** are the glow colour lerped 60% toward white. They are emissive, so they read in dark rooms.

### Reserved colours: gameplay meaning, never decoration

| Colour | Meaning | Used by |
|---|---|---|
| Red `#FF140D` | **Danger**: an enemy attack is about to land here | AttackTelegraph circles and lines |
| Blue `#598CFF` | **Safe or friendly**: buffs, wards, safe tiles | Hexlantern ward, Leviathan safe tiles |
| Violet `#994DFF` | Summon or spawn incoming | spawn telegraphs |
| Rare blue `#598CFF` · Elite gold `#FFCC33` · Super Elite crimson `#80051A` | Enemy variant tint, aura and nameplate | `Enemy.VARIANT_COLORS` |
| White, blue, purple, orange, red | Loot rarity: Common, Rare, Epic, Legendary, Mythic | `LootFactory.RARITY_COLORS` |

Rules that follow from this:
- **No creature's main colour may be saturated red.** Red on the ground means "move". Fire creatures stay orange to vermilion.
- Large red glow areas are off-limits for the same reason.
- Variant tint is applied to the **main colour only**, so the element glow still reads on an Elite.

## 3. Scale and proportions

1 unit = 1 m.

| Creature | Role | Height | Collision radius | Footprint idea |
|---|---|---|---|---|
| Cindrel | player rookie | 1.6 | 0.5 | upright, big head |
| Pyrefang | player, Slash evolution | 1.9 | 0.5 | tall, narrow, leaning forward |
| Magmaul | player, Blunt evolution | 2.2 | 0.75 | wide, top-heavy, arms to the knees |
| Gristlehop | skirmisher | 1.65 (ears) | 0.45 | crouched spring |
| Mirebulb | caster | 1.7 | 0.5 | ball on roots, bud on top |
| Rustcarapace | brute | 1.6 (horn) | 0.7 | low and wide |
| Stormwing | ranged flyer | 1.6, hovers +0.9 | 0.4 | wingspan about 1.9 |
| Hexlantern | support | 1.65 | 0.45 | tall, narrow, floating |
| Sluiceguard | mini-boss | 2.4 | 0.9 | blocky, shield as wide as its body |
| Spire Leviathan | boss | head about 3 wide; coil wraps a 2.6 m radius | hit size 1.9 | head plus 14 coil segments plus 3 neck segments |

Variants scale the whole creature by `Tuning.VARIANT_SIZE`, so models must hold up at roughly 1.4× size.

## 4. Animation set

Game code only ever calls these names (`CreatureModel.ACTIONS`). Stand-ins animate them procedurally; imported models must provide clips with these exact names.

| Clip | Loop | When it plays | Length guide |
|---|---|---|---|
| `idle` | yes | standing still | 2–3 s breathing loop |
| `move` | yes | moving (speed > 0.5 m/s) | one stride cycle |
| `attack` | no | basic swing, shot or bolt | 0.22 s, the contact frame early |
| `charge` | no | wind-up before a melee hit; a combo finisher; a charged attack | 0.4 s |
| `cast` | no | spell, or an enemy spell bolt | 0.45 s, arms or head up, core flares |
| `hit` | no | took damage (never interrupts attack or cast) | 0.18 s flinch |
| `special` | no | the enemy's telegraphed special starts | 0.6 s, a big readable pose |
| `die` | no, holds | knocked out | 0.6 s |

Hit flashes are handled by code: white albedo on stand-ins, a white overlay on imported meshes. Don't bake one into the clips.

## 5. Import contract: replacing a stand-in with a real model

1. Export **glTF binary** as `art/models/<id>.glb`. A `.gltf` or a Godot scene (`.tscn`) at the same path also works. The ids are `cindrel`, `pyrefang`, `magmaul`, `gristlehop`, `mirebulb`, `rustcarapace`, `stormwing`, `hexlantern`, `sluiceguard` and `spire_leviathan`.
2. **Origin** goes on the ground between the feet; for a flyer, under its body. **Forward** is **−Z**, **up** is +Y, and the scale is meters, matching the table in §3. In Blender with glTF export "+Y Up", the model faces −Y in Blender.
3. Include an `AnimationPlayer` with the clips in §4. Missing clips just hold the last pose. Nothing crashes.
4. Add an empty node named **`hand_r`** at the weapon grip, oriented so −Z runs along the blade. The game parents the equipped weapon to it.
5. **Budget** per creature:
   - players: up to 6k triangles
   - regular enemies: up to 3k triangles
   - bosses: up to 15k triangles
   - one or two materials, a texture of 1024² at most

   Emissive parts go in a separate material so the core and veins glow.
6. Nothing else changes: `ModelLibrary.build` picks the file up automatically, which sets `imported = true`.

The Leviathan's coil segments stay procedural (`ModelLibrary.coil_segment`) until a segment model is designed.

## 6. Environment notes

Built in step 13 for the Drowned Spire (see [GDD 09, The look](../gdd/09-world-dungeons.md#the-look-step-13)). The camp notes below are still to do.

- **Floors:** worn flagstone in desaturated green-grey. Keep the floors low-contrast so red and blue telegraphs pop.
- **Walls:** dark stone with moss on top edges. Aether veins (thin emissive lines) lead toward exits and objectives.
- **Drowned Spire:** standing water at the edges (blue-green, reflective), coral crusts and a central aether obelisk.
- **Field areas (step 15, `FieldArea`):** open sky, warm sun, pale haze and slow cloud shadows. Weathered rock cliffs with strata and a grassy cap that spills over the lip; meadow with dry patches; a worn dirt track with soft edges; sand along the water; grass tufts and reeds that sway in a gusting wind; flower clumps in white, yellow, pale blue and lilac (never red). Ruins use the Spire's dark stone with aether veins, so the field reads as the drowned kingdom's outskirts. Cliffs between the path and the camera stay low.
- **Camp:** warm. Wood stalls, cloth awnings and lantern light, with each stall's colour matching its menu accent.
- **Lighting (Forward+):** a warm, strong sun about 48° up from the south-west, so shadows fall away from the camera and across the ground (4-split soft shadows out to 90 m, 4096 map). Ambient light comes from an undrawn sky, so shade is cool blue from above and dim, warm bounce from below. ACES tone mapping with a little extra contrast (1.12) and saturation, SSAO for contact shading, and only a light haze outdoors; the Spire eases to flat cool ambient and teal fog. Glow starts at 1.4, so aether glows but sunlit white flowers don't. Grass blades are lit as if facing up (so they match the ground), and theme tints on instanced foliage are converted to linear. Small foliage casts no shadow. Check the look with the Vulkan renderer: the `opengl3` fallback has no SSAO and lighter shading.

  ![Before the lighting pass](../screenshots/s16-lighting-before.png)
  ![After: sun shadows, sky ambient, contrast](../screenshots/s16-lighting-after.png)

## 7. Regenerating the sheets

```
xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 \
  --script res://tools/model_sheet.gd -- res://docs/art/sheets [id ...]
```

This writes one PNG per creature: front, three-quarter, side, back, game camera and silhouette. It also writes `lineup.png`.
