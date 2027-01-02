# EvoShard — Art Direction

This is the visual bible for EvoShard. It covers how things should look, the colour rules the game already uses, and the contract a real 3D model has to follow so it can replace a stand-in without code changes.

- **Creature design sheets:** [`creatures/`](creatures/).
- **Rendered model sheets:** [`sheets/`](sheets/). Regenerate them with `tools/model_sheet.gd` (see the end of this doc).

![Every creature at true scale](sheets/lineup.png)

*Left to right: Warcaller, Spire Leviathan (head), Sluiceguard, Hexlantern, Stormwing, Rustcarapace, Mirebulb, Gristlehop, Magmaul, Pyrefang, Cindrel. These are the current stand-ins built from primitives.*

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
| Red `#FF140D` | **Danger**: an enemy attack is about to land here, or a hazard is about to fire | AttackTelegraph shapes, field rims, a hazard's warning outline (GDD 14); never on an idle hazard |
| Blue `#598CFF` | **Safe or friendly**: buffs, wards, safe tiles | Hexlantern ward, Leviathan safe tiles, the player's lobbed-round landing circle (`Projectile.show_landing`), the Waystone's range ring, the Sluiceguard's steel-blue guard bubble (blue = its armour is up, never a danger mark) |
| Violet `#994DFF` | Summon or spawn incoming | spawn telegraphs |
| Buff gold `#FFD159` | **An enemy's buff** (good for them): Rallied, Fortified, Hastened | glyphs over its head, motes, the Fortified shell (`Enemy.BUFF_GOLD`) |
| Rare blue `#598CFF` · Elite gold `#FFCC33` · Super Elite crimson `#80051A` | Enemy variant tint, aura and nameplate | `Enemy.VARIANT_COLORS` |
| Venom green · Ember orange · Frost ice-white (cyan rim, never blue) · Shade violet | Elemental affinity (GDD 17 B): body tint, rim light, aura, nameplate and glyph | `Affinity.DATA` |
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
| Magmaul | player, Blunt evolution | 2.2 | 0.85 | wide, top-heavy, arms to the knees |
| Flarelock | player, gun evolution (not playable yet) | 1.85 | 0.55 | broad fox, four glowing chimneys on the shoulders |
| Gristlehop | skirmisher | 1.65 (ears) | 0.45 | a starved marsh-hare: hunched ribcage, snarling jaw, dark mane, bone spurs, jointed hocks (23.7k tris) |
| Mirebulb | caster | 1.7 | 0.5 | a carnivorous bulb on root legs: husk leaves, ringed toothed maw, four eyes, hooked lure (23.1k tris) |
| Rustcarapace | brute | 1.6 (horn) | 0.7 | a low siege ram: shingled spiked plates over furnace light, forked horn, crusher pincers (21.6k tris) |
| Stormwing | ranged flyer | 1.6, hovers +0.9 | 0.4 | a storm raptor in ragged slate feathers: hooked beak, charged quills down its back, a lightning vein on each wing, big talons (23.4k tris) |
| Hexlantern | support | 1.65 | 0.45 | a floating drowned lamplighter: iron ribs round a hex-flame, a skull in a torn cowl, bone hands (24.6k tris) |
| Sluiceguard | mini-boss | 2.4 | 0.9 | a drowned lock-keeper: riveted diving plate and helmet, weed, barnacles, anchor mace, a gate shield with a valve wheel and running water (29.9k tris) |
| Custodian | mini-boss (robot) | 4.6 (the Bulwark x2) | 1.85 (hit 1.95) | the Bulwark's loader frame with a glowing chest emitter ring, a back vent panel and a sensor mast; rusted orange paint on its shoulders and back (step 639), matte, never glowing |
| Warcaller | commander | 2.3 (horns 2.8, staff 2.6) | 0.42 | a horned war-shaman: skull mask, one broken horn, fur mantle, rib-bone breastplate, war drum, torn banner on a staff (25k tris) |
| Warden | underling (support flyer) | 1.7, hovers | 0.32 | empty gilded armour round a column of light: hanging plates, split halo, battered tower shield (25k tris) |
| Mender | underling (support flyer) | 1.6, hovers | 0.5 | a moth-like leaf priest: three tiers of veined leaves, antlered bark mask, feathered antennae, a living staff (24.1k tris) |
| Siltmaw | emerger | 1.7 | 0.55 (hit 0.65) | a sand-lamprey in armoured segments, rearing out of broken ground; a four-petal toothed jaw round a glowing throat; digging hooks (24.3k tris) |
| Brinecrab Sentinel | guard brute | 1.9 (claw fingers 1.95) | 0.9 (hit 1.05) | a walking reef: coral, barnacles and wreck timber on a craggy shell; a scarred claw the size of a gate held up in front, a small pincer (23.3k tris) |
| Gullrake | swarm flyer | hovers; 1.0 wingspan | 0.42 (hit 0.55) | a carrion gull: bald scabbed head on a bare neck, broken feathers, oversized talons (19.6k tris) |
| Tidepot | mimic | 1.4 (eyestalks 1.5) | 0.45 (hit 0.48) | a cracked funerary amphora on spined crab legs, light in the breaks, weed over the lip, stalked eyes and a siphon (23.9k tris); folded, it is the plain `Urn` look |
| Sporewing | ranged flyer (evolved Stormwing) | as Stormwing | 0.4 (hit 0.7) | redrawn in step 325: a Stormwing the fungus finished off: puffball sacs split and lit inside, a gilled cap for a skull, moth-eaten feathers, frills along the wings (25.3k tris) |
| Hollowstump | mimic (evolved Tidepot) | 1.4 | 0.45 (hit 0.5) | redrawn in step 325: a rotten stump on root legs with a face carved by the rot, bracket fungus, light in the hollow; folded, it is a plain stump (25.9k tris) |
| Gloomtoad | brute (new, step 127) | 1.7 | 0.85 (hit 1.0) | redrawn in step 325: a warty bog toad under hooded eyes: swollen lit pustules, skin folds, thorned haunches, webbed claws (24.7k tris) |
| Brood Frog | swarm (the Matriarch's young) | the Gloomtoad rig, small | – | its own sculpt since step 325: a wet, big-eyed froglet, half tadpole (9.7k tris) |
| Leechling | swarm (new, step 127) | 0.95 | 0.45 | redrawn in step 325: a ribbed leech with a ring of teeth round a lit throat, two-part tail (9.5k tris) |
| Sentry | region 3 robot, rooted (step 221) | 1.9 | 0.58 | redrawn in step 326: a turret the jungle has half pulled down: a cracked dome round one lens, a railgun, roots climbing the base (26.5k tris) |
| Bulwark | region 3 robot, guard (step 221) | 2.3 | 0.95 (hit 1.1) | redrawn in step 326: a loader mech in pitted plate behind a vault-door shield, a pile-driver fist, exhaust stacks, moss on its shoulders (27.0k tris) |
| Overseer | region 3 robot, commander (step 225) | 1.7 (+0.9 hover) | 0.45 | redrawn in step 326: a surveillance core dressed as a warlord: one eye in an armoured cowl, antler aerials, a robe of cables, a sceptre (23.3k tris) |
| Guard Drone | region 3 robot, underling (step 225) | 1.2 (+0.9 hover) | 0.6 | redrawn in step 326: a beetle-backed riot drone with mandibles and a battered round shield (15.0k tris) |
| Repair Drone | region 3 robot, underling (step 225) | 1.2 (+0.9 hover) | 0.4 | redrawn in step 326: a caged glass heart under a bent rotor, folded surgical legs, a welding wand (15.6k tris) |
| Thornwarden | mini-boss (step 149) | 3.0 (hump thorns 3.3) | 1.0 | redrawn in step 325: a walking thicket: bark slabs over a lit heart-knot, a thorned hump, a root maul and root claws (28.9k tris) |
| Patient Nine | mini-boss (step 246, R3-15) | 3.3 (the Gristlehop rig, drawn 1.8x) | 0.9 (hit 1.2) | step 655: a bleached hare that still wears the rim of its tank, broken glass and feed cells standing in it; a big glass skull with the brain showing, one ear docked and capped (29.4k tris) |
| Gloam Matriarch | boss (steps 156, 162) | 5.0 (×3.0 the Gloomtoad rig) | 2.7 (hit 3.1) | redrawn in step 325: a colossal toad queen: a rot-bark crown, shrine stones sunk in her back, a swollen throat sac (`sac`, its own mesh because the fight breaks it) (34.7k tris) |
| Astrarch | boss (step 331) | 7.0 (×2.6 the Starstag rig) | 2.4 (hit 2.6) | redrawn in step 642: a stag-shaped hole in the night sky on the Starstag's skeleton: near-black, a few large stars, a pale mane, its two antlers closed into one great gold-tined ring behind the head; the crown inside it is its own mesh (`crown`: it breaks off) (29.2k tris) |
| Solarch | boss (step 329) | 4.2 (×2.4 the Dawn Lion rig) | 2.7 (hit 3.1) | redrawn in step 654, the Sunburst (`monsters_solarch.py`) on the Dawn Lion's skeleton: cream head in a dark hood, gold-bronze shoulders, dark-bronze hindquarters; the `mane` a sun of gold rays with dark edges (it breaks off), each wing half a sunrise (it stays); no red (33.8k tris) |
| Specimen Zero | boss (step 247) | 5.4 (×2.2 its rig) | 1.6 (hit 1.9) | redrawn in step 326: the first graft that lived, outgrowing its harness: tumours lit from inside, a wired jaw, steel legs and ram; the emitter array is its own mesh (`array`) because it breaks off (33.0k tris) |
| Voltoad, Splicerling, Cablestalker | evolved experiments (step 222, R3-07) | – | – | redrawn in step 326, their own sculpts: a toad with glass cells sunk in its back and tesla coils; a leech closed round a light tube; a golem wound from wiring in a welder's mask (26.2k, 9.4k, 26.0k tris) |
| Cloudmaw, Starshell Sentinel, Skyrake | Ascended batch 1 (step 311, R4-06) | – | – | redrawn in step 327: a sky-eel in marble scutes with a lotus jaw; a crab under a gold-ribbed star-glass dome; a white shrike with gilded talons (24.1k, 26.0k, 22.8k tris) |
| Aurorawing, Zenith Marshal, Starmote | Ascended batch 2 (step 304, R4-07) | – | – | redrawn in step 327: a long-plumed sky hawk with star-glass quills; a horned herald in marble plate with a star standard; a split glass husk full of light (26.6k, 27.6k, 7.7k tris) |
| Comet Toad, Voidstalker, Prism Sentry | Ascended batch 3 (step 312, R4-08) | – | – | redrawn in step 327: a toad carrying its meteor; pale wood round an eclipse, a porcelain mask; a carved watch-shrine holding a great lens (25.1k, 24.5k, 23.9k tris) |
| Dawn Lion | Sun guard (step 305) | 1.6 | 0.8 (hit 0.95) | redrawn in step 327: a temple lion, half flesh and half gilded stone, its mane a crown of sun rays (26.2k tris) |
| Tidemoth | Moon guard (step 305) | 1.9 | 0.5 (hit 0.9) | redrawn in step 327: an owl-moth in ermine, the moon's phases on its wings (26.7k tris) |
| Starstag | Star guard (step 305) | 2.9 | 0.55 (hit 0.62) | redrawn in step 327: a slate stag with constellations in its flank and a lit sky in its antlers (24.9k tris) |
| Rootstalker | emerger (new, step 128) | 1.5 | 0.55 | redrawn in step 325: a hunched golem of wound roots: a split bark skull, raking arms, broken roots thrown up off the back (24.9k tris) |
| Bogmarshal | commander (evolved Warcaller) | 2.4 | 0.40 | redrawn in step 325: a drowned commander: rusted mail, a hole through the ribs, a bracket-fungus helm with antlers, a reed cloak, a standard hung with spore lanterns (25.4k tris) |
| Reedlash | rooted ranged plant | 1.9 | 0.5 | a drowned reed-idol: plaited, rope-bound stalk in a ring of blades, a split seed head with a toothed maw, two barbed whips (24.4k tris) |
| Spire Leviathan | boss | head about 3.4 long, 1.5 wide (crown 1.6 over the skull); body a tube 1.15 → 0.74 m thick from its well to the head | hit size 1.6 | head (redrawn in step 320: an abyssal eel-dragon with scutes, scars, two rows of fangs, torn gill fans; the crown is its own mesh because it breaks; 32k tris) plus `SerpentBody`: a tube rebuilt each frame from the well to the head, six sail fins |
| Spout Pup | the Leviathan's young, in a well | 2.6 over the water | 1.15 | the parent's head small: lamp eyes, too many teeth, a first stub of crown; skull, hinged jaw and neck are hung on `SpoutPup`'s own nodes by `ModelLibrary.pup_parts` (step 327, 18.3k tris) |

**Painted hides** (steps 319-327, the redraw in `tools/blender/monsters.py`, `monsters_wild.py` and `monsters_guard.py` for region 1, `monsters_gloam.py` for region 2, `monsters_lab.py` for region 3, `monsters_sky.py` for region 4, plan in `concepts/region1_monsters.md`): `c.paint_hide` bakes contact shadow, worn edges and mottling into a vertex colour that multiplies the slot colours; `ModelLibrary.HIDES` gives each slot its fur, shell, wet, cloth, metal or bone surface. Slots stay the tracked materials, so tints and flashes work. These kinds may use up to 25k triangles: the game is CPU-bound, so triangles are cheap and draw calls are not (one mesh per joint).

Variants scale the whole creature by `Tuning.VARIANT_SIZE`, so models must hold up at roughly 1.4× size.

### Player evolution lines (step 65)
A form is the **same animal grown**, not a new animal. Rules from research (sources in the step 65 commit message and `docs/art/research-player-forms.md`) and what the pipeline needs:
- **One reason per change** (Masuda, Game Freak: ask "why does that happen?" and avoid adding parts for their own sake): each feature of the base form is *reshaped* by the branch, so the player can say what it became.
- **Same skull, same belly, same core, same tail tip** on every form. The cheapest thread of resemblance is the head shape, the pale belly with the ember core, and the flame at the end of the tail.
- **A different silhouette from above at each stage** (the game camera is what counts): a pear with a tail, a narrow blade-crested line, a wide trapezoid of slabs.
- Rigs, hips heights, heights and radii do not move when a form is redrawn; joints are rigid parts, so "deformation" means no gaps at the shoulders, hips and tail (check one walk/strike filmstrip).
- Colour: one main colour, a pale belly, dark rock accents; red stays off the body.

Cindrel line, feature by form:

| Feature | Cindrel (1.6 m) | Pyrefang (1.9 m, Slash) | Magmaul (2.2 m, Blunt) |
|---|---|---|---|
| Skull | round, short fox muzzle, ragged cheek fur | same skull, narrower, muzzle longer | same skull, widest, jaw heavy, brow ridge |
| Head frill | big ears, black behind, ember inside | tall, swept back | small and thick |
| Crest flame | a white hair tuft, a small flame mark on the forehead | a flame mane at the nape | short, between the ears |
| Spine plates | black fur stripes on head and back | black fur blades | cracked lava boulders, on the shoulders too |
| Chest | white ruff, black flame mark, ember core | same, core smaller | same, core bigger, glowing cracks |
| Hands and feet | black fur gauntlets and boots with ragged cuffs | longer claws, forearm blade, same gauntlets and boots | big fists with rock knuckles, heavy clawed feet |
| Tail | big and bushy, black end, flame tip | long, thinner, bigger flame | short and thick, flame tip |

Cindrel is our own sculpted and painted fox (step 483, redrawn in step 581, `tools/blender/cindrel_hero.py`, [cindrel.md](creatures/cindrel.md)); the whole line follows the fox.
Pyrefang and Magmaul were redrawn with the same kit in step 505: [pyrefang.md](creatures/pyrefang.md), [magmaul.md](creatures/magmaul.md). On every
form: a white coat, the black mask with a scowl over amber eyes, black gauntlets and boots that end in ragged tufts, and a black chest flame round the ember core.
Flarelock (step 503) is made with Cindrel's own kit, skinned and hand-painted: feature by feature in [flarelock.md](creatures/flarelock.md); so is Ashveil (step 521, [ashveil.md](creatures/ashveil.md)).

**Step 337:** the Lunarch has its own art (`monsters_sky.lunarch`: the Tidemoth's body with a cratered moon-disk, mesh `Hips__disk`, wing crescents, a crescent crown and tail veils). A redraw of the player's line was tried and reverted; the line above stands.

**Step 367:** the Zenith Sovereign, the last boss still made of primitives, is drawn in Blender (`monsters_sky.zenith_sovereign`): a tall robed monarch with a calm marble mask cracked with gold under a night-blue hood, an ivory mantle split into long tails over a robe of night sky with gold constellations, a sunburst collar, a small sun in an open marble breastplate, bell sleeves with gilded hands, a gilded armillary of three rings behind the head and a planet ring round the waist. The crown claws hold a diamond, a hoop and a four-point star, meshes `Head__gem_sun`, `gem_moon`, `gem_star`, each lit in its ring's colour and hidden when it breaks. Its light is warm starlight, not the neutral green. Sheet: [`sheets/zenith_sovereign.png`](sheets/zenith_sovereign.png).

### Model detail pass (step 24)
All ten stand-ins in `ModelLibrary` were reworked so they read as characters rather than stacks of primitives, without changing their rigs (the pivots `CreatureModel` animates, their heights and gaits are unchanged):
- **Eyes** come from one helper, `eyes(parent, r, pos, look, lid, lid_mat, iris)`: a white, an iris in the element colour (faint glow), a dark pupil and a glint, aimed along `look`. A lid (0–1) closed over the top gives a scowl (Magmaul, Pyrefang, the Leviathan).
- **Feet** come from `foot(...)`: a rounded pad with claw tips along the front, instead of a box.
- **Materials**: a soft rim light on main, belly and dark parts so silhouettes hold up against the dungeon floor; element accents differ by surface (water and thunder a little glossy and metallic, fire and ground matte); new shared `sclera`, `pupil`, `glint`, `claw` and `metal` materials.
- **Smoother meshes** (more segments on spheres, capsules, cylinders and cones) and a cap-less `tip` cone for claws, teeth and horns.
- **Per creature**: Cindrel gets nostrils, cheeks, clawed hands and a layered tail flame; Pyrefang a tapered muzzle, fangs, knee guards and shoulder plates with a glowing seam; Magmaul knuckled fists, boulder shoulders, a V-shaped scowl and tusks; Gristlehop hare feet, buck teeth and kinked ears; Mirebulb rib seams, root tips and leaf arms; Rustcarapace jointed legs, a shell rim with glowing seams, mandibles and pincers; Stormwing talons, a hooked beak and fanned feathers; Hexlantern a metal cage, layered flame and bell sleeves; Sluiceguard plated armour, rivets, a visor slit and a banded shield; the Leviathan teeth, horns, gill fins and barbels.

Keep new models in this style: use `eyes` and `foot`, give every creature a mouth, and add detail along the silhouette before adding it inside it.

## 4. Animation set

Game code only ever calls these names (`CreatureModel.ACTIONS`). Stand-ins animate them procedurally; imported models must provide clips with these exact names.

| Clip | Loop | When it plays | Length guide (contact frame) |
|---|---|---|---|
| `idle` | yes | standing still | 2–3 s breathing loop |
| `move` | yes | moving (speed > 0.5 m/s) | one stride cycle |
| `attack` | no | forehand swing (1st, 3rd... combo hit) | the weapon's swing time, 0.28–0.42 s (contact 32%) |
| `attack2` | no | backhand swing (2nd, 4th... combo hit) | as `attack` |
| `charge` | no | a combo finisher (overhead); a charged blow out of a held `windup` | 0.34–0.5 s (contact 44%) |
| `windup` | no, holds | holding attack to charge; an enemy's melee wind-up | reaches its pose in 0.3 s, then holds and trembles |
| `recover` | no | a charge let go too early | 0.22 s back to rest |
| `strike` | no | an enemy's blow after its wind-up | 0.4 s (contact 22%) |
| `shoot` | no | a shot (player or enemy) | 0.2–0.35 s recoil (contact 12%) |
| `cast` | no | a spell, or an enemy spell bolt | 0.45 s (release 52%), arms up, core flares |
| `hit` | no | took damage (never interrupts an attack, wind-up or cast) | 0.4 s, steps back away from the attacker, head snapped back (backward lean capped at 0.3 rad, `MAX_BACK_LEAN`: a deeper one folds the rigid body at the waist) |
| `special` | no | the enemy's telegraphed special | timed so its slam (52%) lands with the telegraph |
| `die` | no, holds | knocked out; an enemy's corpse | 0.9 s: knocked up, falls, bounces once |

The player's weapons add their own clips on top of these (§7, Weapon move sets): an imported model
that has a clip named after a family move (`gb_sweep`, `rf_shot`...) plays it; otherwise the
stand-in's keyed pose is used.

Hit flashes are handled by code: white albedo on stand-ins, a white overlay on imported meshes. Don't bake one into the clips.

## 5. Blender-built models (step 25)

Every creature, plus the Leviathan's coil segment, is now a real mesh modelled in Blender from a script. The procedural rig and animation are kept. The recipe in `ModelLibrary` still builds the joints that `CreatureModel` animates. `ModelLibrary.build` then swaps the recipe's primitive meshes for the meshes in `art/creatures/<id>.glb`. Variant tints, hit flashes, glows, gaits, the weapon grip and every move set still work, because the game re-skins each mesh with its own materials.

**Pipeline**
1. `tools/export_rig.gd` writes `tools/blender/rig.json`: each creature's joints (name, parent, rest transform), weapon anchors and slot colours, read from the recipes.
   ```
   godot --headless --path . --script res://tools/export_rig.gd -- res://tools/blender/rig.json
   ```
   Re-run it only when a recipe's rig changes.
2. `tools/blender/build_creatures.py` sculpts each creature and writes `art/creatures/<id>.glb`, plus an editable `art/creatures/src/<id>.blend`. It needs Python with `pip install bpy scikit-image`.
   ```
   python tools/blender/build_creatures.py [id ...]
   ```
   Each part is a sum of smooth signed-distance shapes from `tools/blender/kit.py` (`ball`, `blob`, `limb`, `tip`, `rbox`, `cyl`, `torus`): added with a blend radius, carved, or painted with a material slot. It is meshed with marching cubes on a grid sized to the part's triangle budget, then its vertices are snapped onto the true surface. Material borders are split so the colour edges stay crisp, and the normals come from the surface's gradient. Claws, teeth, spikes and horns are separate low-poly cones. Eyes are layered spheres: sclera, iris, pupil and glint.
3. Open the project in the Godot editor once, or run `tools/sh/import.sh`, so it imports the `.glb` files. Then check them with the model and animation sheets (§8).

**Contract for the glb files** (also for anyone replacing one by hand in Blender):
- Name each mesh `<Joint>__<what>`, e.g. `Head__face` or `Arm0__fist`. The loader parents it to that joint of the rig. Joint names are `Hips`, `Head`, `Arm0..`, `Leg0..`, `Wing0..` and `Tail0..`; `tools/blender/rig.json` lists each creature's joints. Use Godot's axes in model space (+Y up, forward −Z): a Godot point (x, y, z) is (x, −z, y) in Blender, and the exporter uses "+Y Up".
- Name each material after its slot: `main`, `belly`, `dark`, `accent`, `glow`, `eye`, `sclera`, `pupil`, `glint`, `claw` or `metal`. The game replaces them with its own materials for that slot (tints, flashes, glow), so the colours in Blender are only for previewing.
- `spire_leviathan_coil.glb` is the Leviathan's dorsal sail fin (step 44): `Segment__body` (membrane and ribs, unit size) and `Spine__crystal` (aether tips); `SerpentBody` places six along the spine. The head's crown is `Hips__crown` (faceted six-sided cones), hidden in game when it breaks.
- **Budgets:** players up to 30k triangles (step 176; they are on screen the whole game); regular enemies 7–15k; mini-bosses up to 20k, bosses up to 35k (step 162: a boss fills the screen, one at a time); a coil segment about 2k. A unit test (`test_step10`) holds every glb between 4k and 30k triangles, bosses 35k. No textures: colours come from the slots.

To edit a creature, change its builder in `build_creatures.py` and rebuild it; that is the source of truth. Opening the `.blend` to try a change and re-exporting it also works, but the next scripted build overwrites it.

**People** (step 301: nine keepers, three scouts, the Lost Traveller) are built apart from the creatures: one continuous skinned body each on a skeleton (`tools/blender/build_people.py` → `art/people/<id>.glb`, 12-17k triangles, one draw), with colour, painted shading and glow baked per vertex. Slightly large heads so faces read from the high camera; every person has their own hat or hair, shoulders, back and held thing. They are animated in code by `PersonModel`: feet planted by IK and stepping to turn, weight drifting from hip to hip, breathing, eyes-then-head-then-body looking, blinking, cloth on springs, and their own stands, fidgets, greeting and talk gestures (`PersonMoves`). How to work on them: skill `creature-model`, "People".

`ModelLibrary.use_art = false` turns the procedural primitives back on. Two look switches are for trying styles: `ModelLibrary.ink` (inverted-hull outlines) and `ModelLibrary.toon` (toon shading). `model_sheet.gd` and `screenshot_field.gd` also take them as `ink` and `toon` arguments.

## 5b. Import contract: replacing a stand-in with a fully rigged model

1. Export **glTF binary** as `art/models/<id>.glb`. A `.gltf` or a Godot scene (`.tscn`) at the same path also works. The ids are `cindrel`, `pyrefang`, `magmaul`, `gristlehop`, `mirebulb`, `rustcarapace`, `stormwing`, `hexlantern`, `sluiceguard` and `spire_leviathan`.
2. **Origin** goes on the ground between the feet; for a flyer, under its body. **Forward** is **−Z**, **up** is +Y, and the scale is meters, matching the table in §3. In Blender with glTF export "+Y Up", the model faces −Y in Blender.
3. Include an `AnimationPlayer` with the clips in §4. Missing clips just hold the last pose. Nothing crashes.
4. Add an empty node named **`hand_r`** at the weapon grip, oriented so −Z runs along the blade. The game parents the equipped weapon to it.
5. **Budget** per creature:
   - players: up to 12k triangles
   - regular enemies: up to 10k triangles
   - bosses: up to 35k triangles (mini-bosses 20k)
   - one or two materials, a texture of 1024² at most

   Emissive parts go in a separate material so the core and veins glow.
6. Nothing else changes: `ModelLibrary.build` picks the file up automatically, which sets `imported = true`.

A model at `art/models/<id>.glb` replaces the recipe and its animation entirely, and it needs its own clips. Prefer §5, which keeps the procedural animation.

**Armor** (step 697) has its own page: [armor.md](armor.md).

## 6. Environment notes

Built in step 13 for the Drowned Spire (see [GDD 09, The look](../gdd/09-world-dungeons.md#the-look-step-13)); the camp's look was built after the hub became its own area.

- **Floors:** worn flagstone in desaturated green-grey. Keep the floors low-contrast so red and blue telegraphs pop.
- **Walls:** dark stone with moss on top edges. Aether veins (thin emissive lines) lead toward exits and objectives.
- **Drowned Spire:** standing water at the edges (blue-green, reflective), coral crusts and a central aether obelisk.
- **Field areas (step 15, `FieldArea`):** open sky, warm sun, pale haze and slow cloud shadows. Weathered rock cliffs with strata and a grassy cap that spills over the lip; meadow with dry patches; a worn dirt track with soft edges; sand along the water; grass tufts and reeds that sway in a gusting wind; flower clumps in white, yellow, pale blue and lilac (never red). Ruins use the Spire's dark stone with aether veins, so the field reads as the drowned kingdom's outskirts. Cliffs between the path and the camera stay low.
- **Trees, grass and ground (step 76 E1):** trees are Blender models (`tree_a/b/c`: a bent trunk, branches, layered faceted lobes) and grass is `tuft_a/b/c`, from `tools/blender/build_vegetation.py`; the ground shader has lush and clover patches, a worn track lip, wet-sand ripples and more stones. Foliage tints still go through `srgb_to_linear`. A grove tree collides on its trunk only. Counts: `docs/perf/README.md`.
- **Relief, drifts and crags (steps 628-629, all of Saltmere; [plan](../PLAN-environments.md)):** ground and rock get bumps and tone from small noise tiles the game makes, at about half the strength of an enemy's hide (`relief.gdshaderinc`, `theme.relief`), so creatures stay the sharpest thing on screen. Ruts follow the track; shores have wet sand and a foam line. Grass grows in drifts with heather (dusty pink, never violet) and gorse; nothing over 0.35 m within 9 m of a fight. Cliffs are jointed blocks with ledges and baked light (`theme.cliffs`, `crag_*`: vertex colour R open, G worn edge, B turf may grow); a chasm's edge is a ledge of bare rock (`rim_*`), never green, so it doesn't look walkable. Before and after: `render.sh saltmere_tour`.
- **Trees and tall plants (step 634, Saltmere):** `wind_tree_*` have crowns of leaves over a dark core, lit as a ball with each leaf tilted a little, bent one way by the sea wind; leaves cast no shadow. Ferns at the foot of rock, dry grass in patches, reeds in beds by the water, none near a fight (`FieldArea._build_tall`).
- **Gloamfen in the same system (step 640):** wet peat with relief (puddles stay flat), mossy crags, moss cushions, sedge, reed walls on the mere, crooked trees hung with moss (`fen_tree_*`). Same murk and light as before. Baked shading must be in a mesh's first colour channel (`COLOR_0`), the only one the game reads.
- **The Aetherworks in the same system (step 643):** slabs with grain, tilt and worn joints, a few holding water; ivy, weeds, ferns and rubble along broken edges and wall feet, never on a laser run, a vent or the road.
- **The Skyreach in the same system (step 656):** a road of fitted star-stone with gold in some joints, star flowers, silver sedge and feather grass, trees of star-glass leaves, ragged isle edges that stop just past the ground. Leaves need the foliage shader: a standard material lights a leaf's back wrongly and shows black shards.
- **Spire gate and Waystone (steps 76 E2/E2b, 77):** the gate is two hewn monolith piers (the monolith shader: streaks, cracks, waterline salt, sparse aether seams) with leaning obelisk spires, a crystal keystone, floating shards, runes and barnacles around a pointed ogive doorway that the void fills (`EnvMaterials.void_portal` cut by `DungeonDoor.arch_spring`), 11,000 triangle cap. The field Waystone is a leaning monolith (5 degrees) on a cracked two-tier base with rune bands, a crystal core in a cleft, kelp and roots (1,656 triangles, cap 3,200): its core glows dim while asleep, brighter and pulsing when attuned and faster during the siege, and a thin blue 3 m ring shows its range only then. Glow stays aether blue, never red.
- **Collisions (step 76):** every boulder, cliff face, grove trunk and the gate tower has a collider that matches what you see; the doorway stays open. Check with `tools/sh/render.sh screenshot_field <view> out.png collisions`.
- **Region 2 look (step 180; PLAN-region2 "Region 2 look overhaul"):** toxic pools are rounded ponds with a mud bank and shore scum (the liquid always covers the hurt area); fungus-cap jump pads; Gloamfen's ground has mud shores and puddles (`ground.gdshader` `wet`); Blightroot Hollow is dug and grown, not built: peat floors under roots (`root_floor.gdshader`), root-bound peat walls (`stone_wall` style 1), a vat of dark sludge in root-lipped terraces. Saltmere and the Spire are unchanged (every new switch defaults off).
- **Region 4 look, the Skyreach Isles (step 299, plan row R4-05; `SkyKit`, `tools/blender/build_sky_kit.py` → `art/sky`):** natural celestial wild, never tech (the camp keeps alloy and holo). Planned under the golden-hour `OUTDOOR_LOOK` / `DUNGEON_LOOK`; since step 349 region 4 is lit by night (`WorldLook.NIGHT_*`, next entry). Slots swapped by name: `stone` sunlit white, `stone_shade` cool grey-white strata, `vein` and `crystal` gold seams and clear gold-white shards (a faint inner glow: they are aether), `turf` pale high meadow, `trunk` pale bark, `glass` star-glass leaf (pale champagne, translucent, barely lit), `glyph` blue-white, `cloud`, `aurora`. Pieces (tris): `isle_rock` hanging underside with gold seams (232), `isle_spire` stalactites (180), `isle_cliff` 10 x 9 m face of uneven white strata with a gold seam and turf cap (500), `vein_crystal` (99), `star_tree_a` tall tiered (344), `star_tree_b` broad, wind-bent (512), `star_sapling` (104), `star_anchor` plinth, ring and eight-point star glyph (284), `cloud_bank` puffs with flat undersides for the cloud sea (314), `aurora_curtain` (32). The cloud sea is `sky_cloud.gdshader` (white tops, cool blue undersides, never glows); the aurora is `sky_aurora.gdshader` (unshaded additive ribbon, green-teal to violet, slow waves, no flicker; it counts as aether, so it is the one sky thing that glows besides seams and the glyph). **Palette rules:** the star anchor glyph is the safe blue-white and steady; gold is scenery (a hazard gets a red edge, never gold alone); the moon set is silver-violet, never blue; no red anywhere in the look. Material colours are plain sRGB as in `LabKit`; any per-instance foliage tint (MultiMesh colour) goes through `srgb_to_linear`. View: `tools/sh/render.sh sky_sheet out.png terrain|trees|sea` (lit by `WorldLook`, Vulkan); sheet: `docs/art/sheets/sky-terrain.png`, `sky-trees.png`, `sky-sea.png`. Not done yet: wiring the pieces into a `FieldArea` (rows R4-10 on), a ground shader for the isle tops, stone-bridge and star-bridge pieces.
- **Region 4 celestial pass (step 349):** the isles float in a starry deep, and region 4 is lit by night. Between and under them is `sky_void.gdshader` (`SkyKit.material("void")`): unshaded and fog-free, a dark indigo night with a teal/indigo nebula, a faint gold star-dust band and three layers of slowly twinkling gold-white and blue-white stars (starlight is aether, so only the stars glow). It is never the bright safe blue and never red, and violet stays a faint edge. It replaces the white cloud planes in the field (60 m down), the Starfall and Moonwell sanctums and the citadel (and its phase-3 sea). **Night (the owner's pick, same step):** `RegionDef.look` `"night": true` makes `WorldLook.apply` use `NIGHT_OUTDOOR_LOOK` / `NIGHT_DUNGEON_LOOK` and the `NIGHT_SKY` ambient colours in region 4 only (field, sanctums, citadel). The moon is silver, not the safe blue, and sits at the sun's angle so shadows still read. The indigo sky light is a little stronger than the day's so shapes keep their form. Glow is unchanged: stars, aurora, seams and glyphs carry the night. Every other area keeps the approved day look (`DAY_SKY` restores the ambient sky). Field (`SkyreachField`): `_chasm_floor()` false drops the ravine walls and floor so the gaps are open sky; `isle_rock` hangs under every second rim cell and `isle_spire` under the bridges (no collision); 7 aurora ribbons and up to 70 cloud banks drift below. Star-bridges replace the planks: a white stone deck with a gold seam, a grey-white keel, stone rails on blue-white glyph posts (blue = safe). Collision, walls and map marks are the shared bridge's, footsteps are `stone`. Trees are star-glass trees. The `THEME` turf is silver-sage with gold patches, the road is white star-dust, and the tufts and flowers are silver, gold and blue-white. Sanctum and citadel `moss`/`weed` are now gold lichen (Dawn, citadel), silver (Moonwell) or pale gold-white (Starfall), with no green.
- **Siege kit (steps 413-415, `SiegeKit`; `tools/blender/build_siege_kit.py` → `art/siege`):** wards (own silhouette per ward, tier and fork), plinths, the Rotbloom (maws, heart, sacs, caches, pods) and region 3's lab versions. Rot glows red, wards and plinths blue; glow comes from `ward_fire.gdshader`, which keeps its hue under the bloom. Views: `render.sh screenshot_siege <view>`.
- **Field kit (step 55, `FieldKit`):** boulders in three sizes, cliff faces and the Spire's gate front are built in Blender from `tools/blender/build_field_props.py` (`art/field`), slots `rock stone kelp glow dark` swapped by name (rock keeps the world-space cliff shader), placed through `FieldArea._add` (MultiMesh) or as one mesh for the gate.
- **Camp (`FrontierCamp`):** an aether-tech outpost, the one built, modern place in the world. A 56 × 54 m walled outpost on two levels: a raised terrace along the north end (step 417, 1.6 m up, three stairs) with the Realm Portal on its dais in the middle and the endgame devices either side (you arrive in front of the portal; GDD 21 §2), and below it the plaza with the holo table inside the deck's ring of light, the Market street (west) and Services street (east) with stalls facing across them under MARKET / SERVICES holo banners, the Shardkeeper at the south end of the main walkway, lit walkways, planters with trees and shrubs, and lamp posts. Alloy deck and wall plating in square panels (`tech_panel.gdshader`: seams, bevels, two close tones, brushed grain, a few seams lit as aether conduits with a slow pulse), dark trim caps with a conduit along the wall tops, pylons with light strips, stalls, crates, canisters, conduit runs, a lit skirting and floor vents from the camp's prop kit (built in Blender from a script, `tools/blender/build_props.py` → `art/props`; slots swapped by name in `PropKit`), each stall with a silhouette of its own, a holo sign in its colour (`HoloSign`, drawn with the UI's fonts and glyphs) and a small creature keeper that greets you, the Realm Portal as the centrepiece (an alloy ring of segments with lit gaps, finned pylons, a turning aether sheet), and dark station towers with lit seams beyond the north wall. Glow is aether blue only (blue: safe); no stall glows red (the Arms Dealer is steel blue). Floor tones stay close so telegraphs read. Footsteps: `step_metal`.
- **Camp, made a place (step 309):** the camera looks down, so the deck is the camp's main surface. It is one slab with one shader (`camp_deck.gdshader`) laid out by district: pale ceramic ring paving round the holo table, dark runners for the walkways, warm composite planks in the Market, tread plate in Services, mixed alloy plates elsewhere, with worn rims and grime. The **aether spring** (GDD 01) runs under glass in a ring and eight runnels, drawn with parallax so it looks deep and stays flat to walk on; light runs outward along the walkway edges. `CampDressing` adds beds of the field's own trees, tufts and flowers, pennants (Market warm, Services cool, never red), wall banners with the camp's shard, motes, and the **frontier outside the walls** (meadow, trees, rocks, a cliff line north, low to the south), one MultiMesh per piece. `CampDrones` are the service drones; `CampFolk` the people passing through. The holo table shows a relief map (`holo_relief.gdshader`). Cloth never glows; the only glow is still aether blue and the stalls' own colours. View: `screenshot_camp look:<x>:<z>[:<distance>[:<stage>]]`.
- **Camp stalls (step 310):** what the camera sees of a stall is its counter top, canopy and deck, so that is where the detail goes: goods lie on the counter or on trays tipped toward you, canopies are striped and scalloped and stop short of the counter. Warm slots set the stalls off from the alloy deck: `wood`, `canvas`, `brass`, `stone`, `leather`, `plate` (clean painted metal). `accent` is for thin strips only; anything wider uses `lamp` (the same colour, softly lit), because a wide `accent` washes out to white; pools use `water`. Each stall keeps its shape: disk racks, the chip shop's circuit roof and dish, armour stands, a weapon wall and spears, the forge's open coals and chimney, the shrine's arch, the mode monolith, the vault, and the Curio Trader's round tent (`stall_curio`, its own since this step). One small piece turns on five of them (`Vendor.MOVING`); the forge has a flickering fire, sparks and smoke. Keep the keeper's corner clear (`test_step310`). Build with Blender: `blender --background --python tools/blender/build_props.py -- stall_forge`.
- **Camp holo signs (step 317, `HoloSign`):** a stall's sign is a dark glass board on a brass-cornered frame (`holo_frame`); street banners and the portal's name are projected between two rails (`holo_rail`). All lean back (`HoloSign.LEAN`) toward the game's high camera and face world +z. `holo_sign.gdshader` draws the panel (fine grid, light from the foot, corner brackets, the name's own light) a little behind the name, so it has depth as you walk past. The name stays steady, is set as large as fits (`fit_text`: one line, or broken at a space) and is never cut off (`test_step317`). It brightens while you stand at the stall. The colour is the stall's, never red.
- **Treasure chest (step 71, `Chest.build_look`):** fallen-star tech. Research (how chests read in games: a hinged lid on a visible axis, a lock, a latch and corner caps say "container" at a glance; consistent visual signalling of value; a distinct glow/sound moment on opening; Tang & Kirman 2025, plus shipped sci-fi crate props) became these rules: the **silhouette stays a chest** (wide box, domed lid, four feet) so it reads from the high camera, and the "star" comes from **a scorched meteoric-iron shell** (`meteor` slot, near-black with a cool cast), **amber star-gold seams** (the `accent` slot at `Chest.STAR_GOLD`; a deeper amber because the paler `RewardFx.GOLD` bleaches to cream under ACES), **crystal shards grown out of the corners and lid** and a **crystal lock core**. Open, it shows a glowing hollow. Gold is loot's colour, so it is never red (danger) or blue (safe). Two props, `chest_body` and `chest_lid` (hinge on the lid's origin), 792 + 350 tris; the Mimic's disguise uses the same builder. View: `tools/sh/render.sh screenshot_field chest|chest_open out.png`. Not done yet: chest tiers (`loot_table`) with their own accent.
- **Lighting (Forward+):** a warm, strong sun about 48° up from the south-west, so shadows fall away from the camera and across the ground (4-split soft shadows out to 90 m, 4096 map). Ambient light comes from an undrawn sky, so shade is cool blue from above and dim, warm bounce from below. ACES tone mapping with a little extra contrast (1.12) and saturation, SSAO for contact shading, and only a light haze outdoors; the Spire eases to flat cool ambient and teal fog. Blightroot Hollow keeps that light but tints its fog olive-grey (`GloamfenField.LOOK` `dungeon_fog_color` / `dungeon_background`, step 191; decided: colour only, never green, since its glowcaps already light it green). Glow starts at 1.4, so aether glows but sunlit white flowers don't. Grass blades are lit as if facing up (so they match the ground), and theme tints on instanced foliage are converted to linear. Small foliage casts no shadow. Check the look with the Vulkan renderer: the `opengl3` fallback has no SSAO and lighter shading.

  ![Before the lighting pass](../screenshots/s16-lighting-before.png)
  ![After: sun shadows, sky ambient, contrast](../screenshots/s16-lighting-after.png)

## 7. Motion and game feel (step 18)

What makes animation read well, from the classic principles (anticipation, squash and stretch,
follow-through and overlapping action, slow in and slow out, arcs, exaggeration, timing) and from
how action games make hits land. The stand-ins' procedural animation (`CreatureModel`) is built
on these rules; real clips should follow them too.

**Getting about**
- **Feet don't slide.** The walk is driven by distance, not time. A planted foot sweeps back
  under the body at exactly the body's speed, and steps get longer and quicker as speed rises.
  At a crawl, steps get shorter rather than slow-motion (`gait_cycle`, `leg_pose`; a unit test
  measures the slide).
- **Walk, then run.** Animals switch gait at a Froude number (v² / g·leg) of about 0.5, so short
  legs start running sooner.
  - **Walking:** feet are down about 62% of the time. The body vaults over the planted leg,
    lowest just after contact and highest at passing.
  - **Running:** feet are down about 38% of the time, with a moment in the air each step. The
    body is lowest mid-stance and squashes a little there.
  - **Heavy bodies on short legs** (Magmaul) bound: 26% on the ground, a wider swing and a deeper
    bob (`run_duty`, `run_swing`, `heft`), so they take fewer, longer steps at the same speed.
- **The player forms run on knees (step 553).** All five have a shin and a foot joint under each leg (`LegIk`,
  `CreatureModel.knees`), where their `*_hero.py` drew the knee and the hock. `LegIk.stride` says where the ball of
  the foot goes: down flat, rolling onto the toes, kicked up behind, folded under the hip, reaching out. The knee is
  solved from that.
- **A lunge is a stride (step 614).** The hip joints go wherever an action throws the hips, so the body never stretches. The leading
  foot (the side `stance` puts in front) steps out with it, the other stays behind on its toes as far as the leg reaches, and the
  hips sink up to 0.2 leg lengths. Before, the Lance's charged blow left Cindrel's legs 2.9 leg lengths behind. `test_step614`
  checks every weapon move on every form. So `lunge` may be keyed as big as the blow needs; no key was changed.
- **Some enemies' legs bend too (`docs/PLAN-enemy-joints.md`):** every enemy with legs has knees or hocks (steps 610-612, 616, 619, 620), four-legged ones plant their front feet too, wings have an outer half, worms bend out of a still base, robes trail (617).
  - The leg's socket rides on the hips, whatever a lunge or lean does with them, and the foot stays where it stands (`CreatureModel._own_leg`, `_splay_leg`, `_foreleg`).
  - A hop lands (cycle 0.85), stays down for 40% of it, pushes off the toes, trails, folds and reaches. The step sound and dust come at the landing.
  - It keeps its own way of going: only `CreatureModel.strides` (the player forms) switches on the run's bounce, shoulders, arms and tail.
  - The body rises and falls about 13% of a leg length each step, rocks forward as a foot takes the weight, and turns
    its shoulders against its legs. The face stays forward and the tail swings with the stride.
  - A held weapon is levelled at the wrist and points up a little (`CARRY`), and its arm swings less
    (`WEAPON_ARM`). Talons have no wrist, so those arms sweep back.
- **And they have elbows (step 556).** `ElbowIk`, `CreatureModel.elbows`: a forearm joint (`Fore0/1`) where the `*_hero.py` drew it (`ARM`).
  - The keyed poses still say where the whole arm points. A bend keeps the hand on that line and only draws it in, and the wrist
    keeps the weapon at its keyed angle, so every swing keeps its path.
  - A blow bends the elbow as it is cocked and has it straight on the contact frame (`_elbow`, from the action's own keys and
    `CONTACT`). At a run the arms pump bent. A move can say its own bend with the channels `elbow` and `off_elbow`.
  - Look at gaits and swings at full rate, not on a strip: `tools/run_view.gd` (`PLAY=1` for attacks; side, front and game camera; its header says how).
- **Weight and balance.** Hips sway and roll over the planted foot and twist with the leg, and
  arms counter-swing. Bodies lean into speed, acceleration and turns (banking), and overshoot and
  settle when they start or stop.
- **Secondary motion.** The head steadies against the body's pitch and leads into turns. Tails
  trail on springs, each segment a beat behind the one before. Idle creatures breathe, shift their
  weight and glance about.
- **Gaits by body.**
  - Bipeds walk.
  - Four-legged creatures trot in diagonal pairs.
  - The Gristlehop hops, with both feet together. Its hop height comes from its air time
    (g·T²/8, exaggerated 2.5×), with a squash on landing and a stretch at take-off.
  - Legless bodies waddle.
  - Flyers beat their wings fast on the downstroke and slowly on the upstroke, and bank into
    turns.

**Attacks**
- **Four beats:** anticipation, strike, follow-through, recovery.
  1. **Anticipation:** a short wind-up the other way, with a squash.
  2. **Strike:** a fast, ease-out move to the contact pose, with a stretch.
  3. **Follow-through:** carries past the target.
  4. **Recovery:** eases back.
- **Every action starts from the pose the body is already in**, so a combo flows and nothing
  pops (`eval_keys` blends from the current pose).
- **Fast enough to feel good.** Too much anticipation reads as input lag, so the player's
  contact frame comes 0.09–0.13 s after the press (0.15–0.22 s for the heavy finisher). Enemies
  get long, readable wind-ups instead: a crouch with the arms cocked, trembling, held until they
  strike.
- **The blow lands on the contact frame.** Damage, flinch, sparks and hitstop all happen at that
  moment, not on the button press.
- **Combo swings alternate:** forehand, backhand, then an overhead finisher. Holding attack draws
  back into a held wind-up, and letting go slams out of it.

**Impact (juice)**
- **Hitstop:** the game freezes for the weapon's hitstop on the contact pose. It's 1.5× for a
  finisher and 1.6× for a killing blow, 160 ms at most; overlapping pauses end with the last one (`ImpactFeel.pause`).
- **Victims react:**
  - They shake in place through the freeze, flash white, and flinch away from the attacker:
    back from the front, forward from behind, sideways from the side.
  - The dead fall over. Bipeds go onto their backs; everything else keels over sideways. They
    lie for a moment, then sink away (corpses no longer just vanish).
- **Sparks** (step 613, `ImpactFx.contact`): a burst of short streaks flies back off the near surface of
  the body, already open while the pause holds it, bigger for heavier weapons and finishers, pale
  gold (blue when blocked). They're unshaded, with no glow, because glow is reserved for aether.
- **A hit doesn't look like a miss (step 618, every melee family since step 627; `BlowFeel`).** Blades drag, blunt weapons stop and bounce, thrusts stick, then the pose catches up; the struck body is knocked back whole, legs too. A four-pointed star, not a ball, marks the contact.
- **Camera shake (trauma):**
  - Hits add trauma: 0.12 for a swing, 0.22 for a finisher, 0.3 for a charged blow, 0.35 for a
    landed slam. Getting hurt adds 0.18 plus 0.8 × the share of HP lost.
  - The shake is trauma², so small knocks barely register and big ones really move it. It
    drains in about 0.6 s and keeps running through hitstop.
- **Dust:** the player kicks up small puffs where its feet land when running.

Filmstrips from `tools/anim_sheet.gd`. Each row is one clip, left to right: walk, run, the attack
chain, cast, and a flinch and fall.

![Cindrel's filmstrip](anim/cindrel.png)
![Gristlehop's filmstrip](anim/gristlehop.png)
![Rustcarapace's filmstrip](anim/rustcarapace.png)

![Cindrel: walk, run, stop, combo, flinch, fall](anim/cindrel_reel.gif)
![Gristlehop: hops, attacks, flinch, fall](anim/gristlehop_reel.gif)

### Weapon move sets (step 20)
Every weapon family moves its own way (`MoveSets`, `scripts/visuals/move_sets.gd`): each combo
hit has its own keyed swing, the last hit is the family's finisher, holding attack draws the
family's wind-up, and letting go throws its charged blow. Guns raise the gun level to fire and
recoil to their size.

**The swing arc** (step 45 B, `PlayerController._show_arc` / `arc_mesh`): at the contact frame
a soft sector the shape of the weapon's arc blooms out to its reach and fades within 0.2 s. It is
faint at the body, brightest in a band just inside the reach, and feathered to nothing at the
rim and both ends (peak alpha 0.55, never a hard disc), so it shows the reach without hiding the
blow or the enemy's red telegraphs. Crush impact rings use the same mesh as a full circle.

| Family | Combo | Finisher | Hold → charged blow |
|---|---|---|---|
| Longblade | a cut down from the right shoulder, a level backhand, a straight thrust | rising slash onto the toes | blade cocked high → overhead slam |
| Twinblades | a figure of eight: right then left cut down and in, then right then left back up and out; a whirl with both arms out | both blades down in an X | blades crossed in guard → a double whirl off the ground |
| Greatblade | a two-handed sweep off the shoulder, right to left, then a heave back up onto it | overhead slam that crushes the body down | blade over the shoulder → the slam |
| Double-Head Axe | a diagonal chop, then back up the same line with the other bit | a full spin, axe held out (it hits all round) | coiled back → the spin |
| Honed Axe | overhead chop into the ground, a second from the other shoulder | a leap that comes down axe first | axe overhead, crouched → the leap |
| Thin Axe | mowed like a scythe: long arcs that dip through the target, right then left; a crouched one at the legs | a step back and a full-length lunge | drawn back → the lunge |
| Handcannon | one-handed: up level, a punchy kick up the arm | — | gun raised, braced |
| Rifle | shouldered, both hands: aim, a push back through the shoulder | — | aim held |
| Scattergun | both hands at the waist: a big kick and a step back | — | aim held |
| Spear | two hands, level: a level thrust, an overhand stab angled down, a sweep with the haft | a twirl all the way round that drives the point home | drawn back, point forward → the twirl and drive |
| Rapier | one hand, the other up behind: jab, lunge, jab, a jab up at the throat (every blow a thrust; passive dodge, 20% +4% a grade) | a running fleche, off the ground | en garde, crouched → the fleche |
| Lance | couched under the arm: a deep-loaded thrust, then a heavier body-driven thrust (a thrust leaves a streak along its line, not an arc) | a charge that carries the whole body through | crouched behind the couched lance → the charge |
| Warhammer | two hands: dragged up from low behind like a mallet; an overhead that lands the head on the ground | a spinning leap that comes down head first | hammer over the back, deep crouch → the leap |
| Mace | one hand, short: a hammer blow that rebounds, a head-high backhand, an upswing | an overhead crash with the free arm thrown out | mace high, free arm forward → the crash |
| Flail | the ball keeps circling: once round overhead into a flat blow, back across and up, a full wheel over the shoulder | two full turns with the arm out | ball raised behind the head → the turns |
| Launcher | tube on the shoulder: a heavy shove back through the whole body | — | braced, aimed |
| Lobber | aimed up high to arc the shell, a kick down through the body | — | braced, aimed |
| Burner | low at the hip, sprayed across | — | braced, aimed |
| Gauntlets | a fist in each hand: left jab, right cross, left hook, right uppercut | a double hammer-fist | fists drawn back at the hips → a double palm thrust |
| Talons | crouched: rakes down, right then left, ×2; a low rake at the legs; a rising double rake | a pounce, claws first | crouched low → the pounce |
| Breakers | a wide right hammer, a driving left | both fists pounded into the ground | fists raised high together → the pound |
| Staff (step 528) | two hands: a sweep rising from low right to high left, then back down the same line | heaved upright and its foot driven into the ground: a ring of light and a crown of crystals all round you | upright before the chest, its crystals brightening → the ring tips over at the target and your spell goes, bigger; with no spell to charge, the plant |
| Wand (step 535) | one hand, all wrist: a flick in from the right, one back from the left, the first again; a star bolt leaves the tip as each points at the target | drawn back over the shoulder and thrown with a step: a bigger star | raised high, its star brightening → swept down across the front: five stars at once |

What makes a weapon feel like itself is timing as much as shape: light weapons snap (short
anticipation, contact at about 30% of a 0.22–0.3 s swing), heavy ones load up (long, deep
anticipation, contact at 42–46% of a 0.55–0.85 s swing, a big squash and a long recovery). The
combo is played as a player mashing it plays it: each press as soon as the weapon is ready, so
the next swing cuts the last one's recovery short. Weapon channels on top of §7's: `off_yaw`
(the other arm's sweep), `edge` (the weapon's roll, Swing paths below), `blade` (the weapon's tilt in the hand, so a gun stays level as the arm
comes up), `spin` (the whole body turns; a full turn ends at 360°) and `air` (the whole body
leaves the ground). The Twinblades put a blade in each hand (`hold_off`, the `hand_l` marker).

**One-handed weapons use one arm** (step 372). In the Longblade, axe, Mace, Flail, Rapier and Lance
sets the free arm stays low or swings back as a counterweight; it never goes up with the weapon.

### Swing paths (step 394)
Judge a swing by where the weapon goes, not by its key numbers. `SwingPath` steps the real model and
measures it; `tools/swing_trace.gd` prints a line per action and `tools/swing_plot.py` draws the paths
(top, side, front; red = the contact frame). Before this step most sweeps had already stopped, 60-90° to
the side, when they hit; blades stood half upright; axes struck with the flat; slams went through the floor.
- The contact pose is **straight ahead at arm's length, at speed**: ease "in" to it, "out" past it.
  Thrusts and punches land at full stretch instead.
- **Level blade**: `blade` = `arm` + `lean`. **Edge first**: `edge` rolls the weapon in the hand (swords cut
  with their sides, axes and hammers with their underside).
- **The floor stops it**: `CreatureModel._keep_off_floor` tilts the wrist, so one key set fits every form.
- **No two families share a swing** or trace the same combo; only true equals look alike (a Longblade's thrust and
  a Spear's). `tests/unit/test_swing_paths.gd` holds all of this on Cindrel, Pyrefang and Magmaul.

### Two-handed weapons (step 256)
The Greatblade, Spear, Staff, Warhammer, Rifle, Scattergun, Launcher, Lobber and Burner are held in both
hands (`ModelLibrary.TWO_HAND_GRIP`: a segment on the weapon for the off hand, and a swing budget).
The player forms' off arm bends at the elbow until its hand is on the grip (`_grip_with_elbow`, step 556). For arms without one,
after the keyed pose `CreatureModel._two_hand_grip` turns the off arm at
the shoulder until its hand lands on the point of the segment it can reach. Where nothing is in
reach (a short-armed form such as Cindrel, whose hands barely meet), the weapon arm turns in as
well: freely standing, moving, aiming, firing and in held wind-ups, and in a swing at most the
family's budget (Greatblade 0.5 rad, Warhammer 0.75, Spear 0.3), so the approved
swing paths still read. What is still out of reach is brought in by `_bring_in` (step 641): the weapon arm comes in, round the
front of the body, just as far as the off hand needs, and the wrist turns back by as much, so the weapon keeps its keyed
direction and edge and only the grip moves. So both hands stay on through every swing, guard and parry, on every form
(before, a wide-shouldered Magmaul's off hand was up to 1 m off mid-sweep). The off hand lets go only to cast,
for a special, a tool, a flinch and death. `tests/unit/test_two_hand_grip.gd` measures the gap on every
form and move. A new two-handed family adds its row there; a long haft gets a long segment and no budget.

### Weapon models
Every family is its own Blender model (step 64: `tools/blender/build_weapons.py` →
`art/weapons/<family>.glb`, 460–1,900 triangles each), loaded by `ModelLibrary.weapon_shape`. The
first stand-ins were stacks of boxes and cones; they read as sticks from the game camera and had
no edges to catch the sun. The weapons are now built like the camp props: bevelled hard surface
with real blade sections, swept guards, lathed pommels and bores, curved claws and chain links.
`ModelLibrary.use_art = false` (and any unknown family) still gives the primitive stand-ins.

**Design rules.** These are this project's own rules, drawn from general practice. A research
pass was attempted for the other games, but the build container's network could not open the
sources (Blizzard, Wowhead, UESP, Capcom/Namco interviews), so only search-result summaries were
seen, never the pages. What those summaries said, **unverified**: Diablo III's GDC art talk asks
for an easily readable silhouette per weapon *type*, with flourishes telling individual weapons
apart; Blizzard's Diablo III "Design a Legendary" posts describe concept → high-poly sculpt →
low-poly model; players note WoW blades turned chunkier after Wrath; Skyrim's wiki describes
Daedric weapons as jagged, saw-like blades with glowing red filigree. Re-check against the sources
before leaning on any of that.
- **One silhouette hook per family**, readable at the game camera's steep angle: from above you see
  the outline, so the shape is carried by the plan view (a swept guard, a bearded blade, a cup
  hilt, a bell vamplate, a pennon), not by a thin edge. Chunkier blades and heavier heads than the
  real thing, because the camera is far.
- **Three values**: bright honed edge, mid steel flat, dark trim and a warm grip or wrap. A weapon
  is never one colour; the edge bevels are what the low sun picks out.
- **Materials as language**: leather or wood grips (`grip`), cloth cords, tassels and pennons in the
  weapon's own colour (`cloth`), horn on the greatblade's guard (`bone`), and **aether in `glow`**
  only where the weapon is aether-fed (a fuller channel, a rune, a lens, vents): glow stays for
  aether (CLAUDE.md, the approved look).
- **No borrowed designs**: shapes come from real arms history (arming sword, kukri, cup-hilt
  rapier, bearded and double-bit axes, flanged mace, tourney lance, revolver, longrifle, drum
  launcher) with our own details, never a recognisable game weapon.

**How they are built.** `build_weapons.py` extends the props kit (`build_props.Prop`) with:
`blade` (a loft along the blade with real sections: bevel/flat/fuller/spine/ridge, taper, curve and a
glowing or dark fuller), `plate` (a 2D outline made a bevelled slab: axe heads, guards, stocks,
pennons), `lathe` (revolved shapes with optional twist: pommels, bells, barrels, fluted lances),
`tube` (a bar swept along a path: claws, chain links, hoses, quillons) and `ball`/`gem`/`spike`.
Slots (`metal edge dark grip cloth glow bone`) are swapped for the game's materials by name in
`ModelLibrary._weapon_from_art`, so the family tint, the grade's trim (`dark`) and Omega's glowing
trim work unchanged; tier parts (`w.tier(n)`) show from their grade up. Reach and bounds of each family are kept (hits land where the model is,
GDD 03); the tests pin the orderings.

| Family | Model |
|---|---|
| Longblade | arming sword: tapering fullered blade, swept quillons ending in balls, ribbed leather grip, wheel pommel, small aether stone |
| Twinblades | a pair of kukri-like skirmishers: forward-curved belly blades, disc guards, ring pommels with cloth cords |
| Greatblade | cleaver-slab: a broad blade with a stepped back and a clipped point, an aether-lit fuller, horn guard wings, faceted pommel |
| Double-Head Axe | two crescent bits about a socket, an aether rune on each, a spiked haft end |
| Honed Axe | bearded battle axe: hooked beard, hammer poll and spike, iron langets, an engraved chevron, a cloth tassel |
| Thin Axe | glaive-axe: long slender haft, a small hooked crescent, a back beak and a spearpoint, a tassel |
| Handcannon | heavy revolver: fat steel cylinder with six chambers, ribbed barrel with a lit seam, hammer, wooden grip |
| Rifle | longrifle: wood stock and fore-end, scope with an aether lens, banded barrel and muzzle brake, a lit receiver seam |
| Scattergun | double barrel with flared muzzles and a rib, pump fore-end, a hooked stock, lit receiver vents |
| Spear | leaf head with a midrib and swept lugs, a ringed socket, a swallow-tailed pennon, a butt spike |
| Rapier | long diamond needle, cup guard, knuckle bow, quillon arms with balls, a faceted pommel stone |
| Lance | a huge bell vamplate, a twist-fluted tapering shaft, an aether band at its root, a pennon |
| Warhammer | block head with a collared striking face below and a curved pick above, cheek plates, langets |
| Mace | ball head ringed with seven swept flanges and a spike, ringed collar, wrapped haft |
| Flail | wrapped handle with a guard ring, five iron chain links, a studded ball with fourteen spikes |
| Launcher | fat olive tube with a flared blast bell, bands, aether rings, a shell's nose, a flip sight |
| Lobber | a six-chamber drum with lit shell caps, a short fat flared barrel, wooden stock, carry handle |
| Burner | banded brass fuel tank, a looping hose, a long nozzle flaring at the mouth, a pilot flame, a gauge |
| Gauntlets | stacked flared vambrace bands, a heavy fist block, four spiked knuckle plates, a thumb guard, an aether stone |
| Talons | ribbed bracer, a knuckle bar and three long curved claws of different lengths plus a thumb hook |
| Breakers | thick cuff with a hydraulic piston, a block fist plated in layers, lit vents, a studded striking plate |
| Staff | a broken silver ring, thick below and sharp above, a long crystal floating in the gap with a shard either side, a fin on each flank, violet wraps for two hands, an iron foot (the owner's pick of [three](concepts/staff_takes.jpg)); [its grades](staff_grades.png) |
| Wand | the staff's little sibling: a slim fluted rod, a small crescent across its end, a four-pointed star of light between the horns, a violet wrap for one hand (the owner's pick of [three](concepts/wand_takes.jpg)); [its grades](wand_grades.png) |

Thrusts and shots land level: a lean into the blow tips the whole arm down, so the weapon is
tipped back up in the hand by as much (`blade = arm + lean`); a unit test measures each one's
real angle at its contact frame (within 10°). Filmstrips widen for the long spear and lance.

Fist weapons are worn, not held: along the arm is the weapon's −Y (the fist leads a punch), so
their moves need no `blade` tilt. Blast launchers keep their own metal (`FAMILY_METAL`) instead
of being tinted from the colour of their rounds.

**The grade is in the trim, the finish and one small part (step 138).** Each family has its own trim
ladder (`ModelLibrary.FAMILY_GRADE_TRIM`, Alpha → Zeta; e.g. the Rapier goes steel, brass, rose gold,
silver, pearl, black; the Warhammer iron, copper, bronze, steel, slate, blackened). Omega is the shared
aether trim (`GRADE_TRIM`), the only one that glows, so the top grade reads the same on every family.
No saturated red (danger), and gold only where it fits. Steel gets smoother and edges brighter with
each grade (`grade_polish`). Each grade also adds one small part, stacking, with the same meaning in
every family: **Beta** bands on the grip or haft, **Gamma** a bright collar, **Delta** studs,
**Epsilon** a dark plate or inlay, **Zeta** spurs, **Omega** aether lines plus an aura (`ModelLibrary.omega_aura`: a faint aether haze
clinging to the weapon and motes rising off it, in world space so a swing leaves a trail of them). They are built in
`build_weapons.py` inside `with w.tier(n):` (slots named `dark_g3` and so on, one glb per family) and
`ModelLibrary._weapon_mesh_at` leaves out the parts above the weapon's grade. The reach never changes
(a test checks Omega reaches no further than Alpha), nor does the silhouette, except in a family with three shapes (below). View a ladder with
`GRADES=1 tools/sh/render.sh weapon_sheet out.png <family ...>`.

![Five families from Alpha to Omega: side, top, in hand](weapon_grades.png)

**A model at every grade (steps 625-635; the owner's decision, 30 Dec 2026).** Every weapon family gets a blade, head or
barrel of its own at each of the seven grades, Alpha keeping what it had. All 23 are built (Rifle and Lobber's weak grades made bolder in step 637, which also joined up Alpha's Mace haft and Twinblades ring): Twinblades (kukri, leaf blade, wavy kris, hooked
crescent, curled moon with a back hook, split fork, Omega's feathered blade round a lit core), Longblade (arming sword, falchion, sabre, sword-breaker, winged partisan, lightning
bolt, halo sword) and Greatblade (stepped cleaver, executioner, giant scimitar, flame-edged, axe-sword, toothed jaws, three-bladed
fan; step 632). Step 635, Beta to Omega:

| Family | Beta | Gamma | Delta | Epsilon | Zeta | Omega |
| --- | --- | --- | --- | --- | --- | --- |
| Double-Head Axe | square cleavers | long beards | moons on slender necks | four stacked bits | bat wings | rayed sun |
| Honed Axe | butcher's cleaver | bardiche | wide dane axe | wave-toothed | three claws | great moon and wing |
| Thin Axe | halberd | war scythe | three beaks | glaive | saw-backed hook | moon spade |
| Spear | winged boar spear | trident | harpoon | hollow diamond | entwined serpents | raised wings |
| Rapier | estoc | shelled colichemarde | rose stem | sai tines | serpent's tongue | split needle on a moon |
| Lance | stepped tiers | great screw | broad arrowhead | sawfish bill | two closing rails | winged drill of light |
| Warhammer | drum mallet | anvil | spiked crusher | cogwheel | ram's horns | blocks held apart by light |
| Mace | studded club | gothic wings | ribbed bulb | cube on its corner | basket of claws | caged star |
| Flail | iron block | pinecone | toothed wheel | grapnel | three stars | comet |
| Rifle | horn-fed musket | spear-bladed bayonet carbine | twin flat drums | crossbow | coil gun | split barrel |
| Handcannon | pepperbox | dragoon pistol | slab with an axe | crowned mortar | beast's jaws | star wheel |
| Scattergun | blunderbuss | triple barrel | square four | fan of four | duckbill | lotus |
| Launcher | four-cell box | finned rocket | clover of three | shielded tube | ribbed cage | rails and rings |
| Lobber | pot-bellied mortar | pan-fed | shell tray out to one side | forked sling | spiked wheel | orb in claws |
| Burner | twin tanks | three nozzles | dragon's head | brazier | horned still | phoenix |
| Gauntlets | iron bell | punching blade | buckler | swept arm blades | pincers | floating shards |
| Talons | two tines | spread four | one sickle | webbed wing | forked claws | lit blades |
| Breakers | round ram | plough wedge | three pistons | wrecking ball | drill | flung plates |
| Staff | crook | lantern cage | rayed sun | winged lyre | antlers | gate of light |
| Wand | clasped orb | looped key | twisted horn | moth | talon and orb | snowflake |

No two families share an idea at the same grade. Trims and finishes stay on top, and the parts of the grades so far are refitted to each
shape. Reach, grip and hit area stay the family's. Still one glb: geometry inside `with w.shape(g):` gets slots named `metal_g3to3`
(Delta alone; `w.shape(a, b)` for a range), and `_weapon_mesh_at` leaves out the other grades' shapes. What reads at the steep game
camera is the outline seen from above: a hook, a wave, a hole at least 0.25 m wide (a narrower gap closed up, and Omega's haze
filled it). Bevels, studs and inlays don't show from there, nor does anything stacked above or hung below a barrel: guns
grow out to the sides (step 637). Omega alone may build with `glow` (the Alpha models keep the lit parts they had).

![Twinblades, Alpha to Omega: from above, and at the game camera](weapon_shapes_twinblades.png)

![Longblade and Greatblade, the same way](weapon_shapes_swords.png)

![Every melee family, Alpha to Omega](weapon_shapes_melee.png)

![Guns, fists and casters, Alpha to Omega](weapon_shapes_ranged.png)

**Boss Mythics (step 740)** don't wear their family's model: each piece has one of its own, made from its boss (`tools/blender/build_mythics.py` →
`art/weapons/mythic/<id>.glb`, `art/armor/mythic/<id>.glb`; colours and wiring `MythicLooks`). Grip, off-hand grip, reach and moves stay the
family's (`test_step740`), one shape serves every grade, and the `dark` slot wears the grade's metal. The ideas taken, and the rules for a new one:
`docs/PLAN-boss-mythics.md` section 8. View: `tools/sh/render.sh mythic_sheet out.png <boss> [grade] [form]` (the family beside the piece, in hand, blacked
out), `FORMS=1` for all five forms.

![The Spire Leviathan's six beside their families](boss_mythics_leviathan.jpg)

![The Gloam Matriarch's six](boss_mythics_matriarch.jpg)

![Specimen Zero's six](boss_mythics_zero.jpg)

**The endgame layers (step 419)** are one second pass over the steel (slots `metal` and `edge`; `weapon_layers.gdshader`,
`ModelLibrary.item_shape` / `dress_layers`), two draws per weapon and only on one that has a layer. **Ascended**: cracked-crystal
veins in the power's colour (`VEIN_COLORS`: never red, never Omega's aether blue). **Aetherforged**: a faint gold wash, a brighter
rim and a gleam running to the tip every 3 s. **Lantern Deep gear** (step 676): soot-dark steel with pockets of lamplight (`LAYERS=deep`). Pure-cut has no look of its own. View: `LAYERS=1 tools/sh/render.sh weapon_sheet out.png <family ...>`.

![Omega bare, Aetherforged, two Ascended, two with both](weapon_layers.png)

Weapons are modelled for a 1.6 m creature; bigger forms hold them scaled to their size
(`ModelLibrary.WEAPON_SCALE`: Pyrefang 1.15×, Magmaul 1.4×, Flarelock 1.2×). Anything without a family model
falls back to a primitive shape by weapon type.

![Every weapon family: side, top, and in Pyrefang's hand from the game camera](weapons.png)

![The first nine families: combo, then a held charge and its release](anim/weapon_moves.gif)

Filmstrips, one per family (top row: the combo at its real pace; bottom row: a held charge and
its release): [Longblade](anim/moves_longblade.png), [Twinblades](anim/moves_twinblades.png),
[Greatblade](anim/moves_greatblade.png), [Double-Head Axe](anim/moves_double_head_axe.png),
[Honed Axe](anim/moves_honed_axe.png), [Thin Axe](anim/moves_thin_axe.png),
[Handcannon](anim/moves_handcannon.png), [Rifle](anim/moves_rifle.png),
[Scattergun](anim/moves_scattergun.png); step 27: [Spear](anim/moves_spear.png),
[Rapier](anim/moves_rapier.png), [Lance](anim/moves_lance.png), [Warhammer](anim/moves_warhammer.png),
[Mace](anim/moves_mace.png), [Flail](anim/moves_flail.png), [Launcher](anim/moves_launcher.png),
[Lobber](anim/moves_lobber.png), [Burner](anim/moves_burner.png), [Gauntlets](anim/moves_gauntlets.png),
[Talons](anim/moves_talons.png), [Breakers](anim/moves_breakers.png); step 528: [Staff](anim/moves_staff.png); step 535: [Wand](anim/moves_wand.png).

![Greatblade filmstrip](anim/moves_greatblade.png)

### Enemy moves (step 22)
Each enemy kind has its own keyed actions in `EnemyMoves.KEYS` (prefixed by kind: `gh_`, `rc_`,
`mb_`, `sw_`, `hx_`, `sg_`, `lev_`, `wc_`), built like the player's: a held tell (`HOLDS`: reached in
0.3 s and held, trembling, for as long as the tell lasts), a contact frame (`CONTACT`) that the
blow, shot or burst is timed to, then a recovery. Two channels exist only for enemies:
**tumble** (the whole body rolls forward over its own middle, for the beetle's roll; whole turns
never unwind when the next action blends in) and **vanish** (the body shrinks away to nothing and
back, for the lantern's blink). A flinch never interrupts an enemy move. Moves that travel (the
pounce, roll, dive, charge and blink) are real movement in `Enemy._begin_travel`, so the model's
action plays while the body actually crosses the ground.

Filmstrips, one per kind, a row per move at its in-game timing and speed:
[Gristlehop](anim/enemy_gristlehop.png) (bite → bite and hop back; pounce),
[Rustcarapace](anim/enemy_rustcarapace.png) (jab; curl, roll, dazed; stomp),
[Mirebulb](anim/enemy_mirebulb.png) (spit; puff; plant; ring root; trail),
[Stormwing](anim/enemy_stormwing.png) (spit; rear and dive; Hard feint and dive),
[Hexlantern](anim/enemy_hexlantern.png) (bolt; ward; tether; blink),
[Sluiceguard](anim/enemy_sluiceguard.png) (swing; shield charge; brace),
[Spire Leviathan](anim/enemy_spire_leviathan.png) (rise; snap; tide sweep; spit; rear → lunge → stranded; topple; roar),
[Warcaller](anim/enemy_warcaller.png) (staff string; order; throw; rally horn),
[Siltmaw](anim/enemy_siltmaw.png) (gape, bite → snap; burst up; sink),
[Reedlash](anim/enemy_reedlash.png) (lash; thorn fan; sprout),
[Brinecrab Sentinel](anim/enemy_brinecrab_sentinel.png) (ready → snip; block; slam; stuck),
[Gullrake](anim/enemy_gullrake.png) (rear → rake; land),
[Tidepot](anim/enemy_tidepot.png) (unfold; ready → snap; aim → jet; clam → burst),
[Sporewing](anim/enemy_sporewing.png) (spit; rear → dive; shake), [Hollowstump](anim/enemy_hollowstump.png) (unfold; ready → snap; aim → spit; dig → pull; root → burst), [Gloomtoad](anim/enemy_gloomtoad.png) (swipe; leap; tongue → slam; flop), [Leechling](anim/enemy_leechling.png) (hop; cling → drain → jolt; fling), [Rootstalker](anim/enemy_rootstalker.png) (ready → rake → drag; burst; sink), [Voltoad](anim/enemy_voltoad.png) (swipe; leap; tongue → slam; croak → flop), [Splicerling](anim/enemy_splicerling.png) (hop; cling → drain → jolt; fling), [Cablestalker](anim/enemy_cablestalker.png) (ready → rake → drag; burst; sink), [Cloudmaw](anim/enemy_cloudmaw.png) (bite; breach; sink), [Starshell Sentinel](anim/enemy_starshell_sentinel.png) (snip; block; slam; stuck; shell torn), [Skyrake](anim/enemy_skyrake.png) (rear → rake; land), [Aurorawing](anim/enemy_aurorawing.png) (spit; rear → dive; draw), [Zenith Marshal](anim/enemy_zenith_marshal.png) (ready → sweep → thrust; banner throw; order; slam), [Starmote](anim/enemy_starmote.png) (hop; cling → drain → jolt; flare; fling), [Thornwarden](anim/enemy_thornwarden.png) (ready → smash; root → rip; stamp; heave → charge → stuck; bark block), [Gloam Matriarch](anim/enemy_gloam_matriarch.png) (swell → leap → flop → sunk → rise; aim → lash; aim → lodged; rain; topple; roar), [Astrarch](anim/enemy_astrarch.png) (starfall → stamp → kneel; lines; coil → dash → pinned; topple; roar), [Specimen Zero](anim/enemy_specimen_zero.png) (flare → sweep; vent → recover; coil → lunge → slam; pinned; topple; roar), [Dawn Lion](anim/enemy_dawn_lion.png) (ready → swipe; crouch → leap → land), [Tidemoth](anim/enemy_tidemoth.png) (spit; pulse → pull → rest), [Starstag](anim/enemy_starstag.png) (ready → swing; bolt; link → rest)., [Comet Toad](anim/enemy_comet_toad.png) (swipe; leap; comet crouch → flop; tongue → slam), [Voidstalker](anim/enemy_voidstalker.png) (ready → rake → drag; burst; sink), [Prism Sentry](anim/enemy_prism_sentry.png) (deploy; aim → lock → recoil)
[Sporewing](anim/enemy_sporewing.png) (spit; rear → dive; shake), [Hollowstump](anim/enemy_hollowstump.png) (unfold; ready → snap; aim → spit; dig → pull; root → burst),
[Bogmarshal](anim/enemy_bogmarshal.png) (string; order; throw; horn; burrow → slam).
[Sentry](anim/enemy_sentry.png) (deploy; aim → lock → recoil), [Bulwark](anim/enemy_bulwark.png) (bash; block; pound → open; brace → charge → stuck; boot),
[Overseer](anim/enemy_overseer.png) (lash; order; lockdown; focus), [Guard Drone](anim/enemy_guard_drone.png) (bolt), [Repair Drone](anim/enemy_repair_drone.png) (pulse),
[Patient Nine](anim/enemy_patient_nine.png) (ready → swipe; crouch → leap; burst → stuck; pounce; gulp; topple).
[Custodian](anim/enemy_custodian.png) (bash; plant; vent; topple), [Overseer](anim/enemy_overseer.png) (lash; order; lockdown; focus), [Guard Drone](anim/enemy_guard_drone.png) (bolt), [Repair Drone](anim/enemy_repair_drone.png) (pulse).

The Brinecrab Sentinel (step 39, `bc_`) holds its claw pointing up at rest, so "arm" pitch rocks
it: a raise of about −0.9 rad rears it back (more lays it flat over the shell), and +0.85 brings it
down onto the ground in front. The Gullrake (`gr_`) is a flyer that already tilts with its speed:
its rake keeps `lean` near 0.3 and puts the swoop in `rise` and the talons ("arm"/"off" forward),
or it dives nose-first.
The Tidepot (step 40, `tp_`) is one round urn, so it reads through the whole body: the jet's tell
rears it back on its legs (`lean` −0.4, `rise`, `head` up) with the spout on you, and the jet
recoils it before it sags forward; clamming up is a deep squash (`sq` −0.35, `rise` −0.2) with the
head and pincers pulled in, held with a small tremble (`roll`), then a burst up. Its unfold (emerge)
starts from that squat.
The evolved kinds (step 125) run their parent's brain with their own keys (`moves` in the profile
swaps the names): the Sporewing (`sp_`) is heavier than the Stormwing, so its rear sways in `roll`
while the sacs swell, its dive rolls side to side as it shakes bombs loose, and its spore rain is a
climb and a shiver (`sp_shake`). The Hollowstump (`hs_`) is a stiff stump: it creaks over in `lean`
and `roll` where the urn bobbed, its spit tips the whole stump back then throws the head forward,
and its root lane digs in (`hs_dig`, a wide `stance` squat) and heaves up (`hs_pull`). The Bogmarshal
(`bm_`) is the Warcaller sitting lower and leaning harder into every blow (more `lean`, `stance` and `sq`);
its Burrow order is a held, shaking raised staff (`bm_burrow`, the tell) then the staff driven into the
ground (`bm_slam`, contact on the strike).

The Siltmaw and the Reedlash (step 38, `sm_`, `rl_`) carry their ground with them (a soil collar,
a root mound) in the body, and every body lean tilts it: their moves keep `lean` and `lunge` small
and put the motion in the head and arms, so the base stays on the ground.

The Warcaller (step 35, `wc_`) holds its banner-staff along its arm with no wrist, so raising the
arm overhead would turn the staff upside down: its order gesture swings the arm *back*, tipping the
banner forward over its head toward you, while the off hand strikes the drum-gourd.

![Rustcarapace filmstrip](anim/enemy_rustcarapace.png)

### Finisher effects (`FinisherFx`)
Every melee combo finisher and every 3rd gun shot carries an effect built from layers that read
contact -> spread -> settle (flash, ring/main shape, dust/debris/embers). Player effects use warm
white, gold, tan or pale blue, never red. Blunt/Crush: `quake` (jagged ground cracks, two rings, dust
ring and cloud, 12 tumbling rock chunks). Slash: `crescent_wave`. Pierce: `needle`. Force:
`pressure_cone` (three arcs). Handcannon ricochet: `ricochet_spark` + `streak`. Rifle/Scattergun:
`muzzle` (+ a tracer for the Rifle). Launcher `bomblet`, Lobber `afterburst`, Burner `ground_fire`.
Preview one: `tools/sh/render.sh screenshot_finisher <quake|wave|needle|cone|ricochet|rifle|afterburst|fire> out.png`.

### Weapon feel, batch A (steps 72-74)
The Rapier and Lance have thrust keys only (`rp_stab`, `ln_drive`, each with a thrust streak): the body drives along the line, never an arc. Spells fire on the cast pose's contact frame. The Sluiceguard's `sg_swing` / `sg_follow` hold the tell and land the blow on contact 0.9; its steel-blue guard bubble flickers back for the last second of its parry window. Siltmaw and Brinecrab second moves (`_heave`, `_scuttle`) use real travel with a red lane; the Brinecrab's `bc_crouch` / `bc_scuttle` / `bc_sweep` keys carry the crab-walk. None of these has a filmstrip yet.

### Weapon effect shots (`ShotFx`)
A relic's wave (Wind Seam, Gale Tip) and a Prime wave or spike are not plain balls: `ShotFx.EFFECTS` names each effect's
default shape (crescent, needle) and the shape each element swaps in (water: ripple wave, thunder: zig-zag bolt, ground: thorn
volley, dark: shard fan); colours come from `SpellFx.LOOK`. Each has a launch burst (`SpellFx.cast_flash`), a trail
(`SpellFx.trail`) and its own impact (`Projectile.impact_fx`). Look: `SHOT_FX=wind_wave:2,prime_spike:3 tools/sh/render.sh screenshot_field combat out.png`.

### Prime effects (`PrimeFx`, step 730)
One sign for all of it: a pale four-pointed star, on what flies, where it lands, and under a Prime drop (with two crossing rings and its name). Shapes: Slash twin crescents, Blunt two rings racing out, Crush split
ground and chunks, Force crescents as wide as the cone that hits, Pierce a long needle, Shot and Blast the star on the middle round, Cast a star under the burst. Always `PrimeFx.COLOR`, never orange: that reads as an enemy's warning.
**On the weapon** it is a layer like the three above it in section 7 (`prime`, `bands`, `ready` in `weapon_layers.gdshader`): bands run from the tip down, where every family has steel. Look:
`LAYERS=prime tools/sh/render.sh weapon_sheet out.png <family ...>` and `FIXED_FPS=60 tools/sh/render.sh screenshot_finisher prime_longblade,prime_warhammer,prime_drop out.png`.

![Plain, Prime, +3, +10, and +10 with its blow ready](prime_look.png)

### Gun rounds (`RoundFx`)
The player's six gun families fire their own round, not the plain ball: `RoundFx.LOOKS` gives each a core capsule, additive halo
and tail (Handcannon a solid lit brass slug with a glowing drive band, a faint shock front and a fading streak (step 238), Rifle a long thin tracer longer than one physics step, Scattergun short pellet sparks,
Launcher a rolling rocket, lit alloy body, painted nose, glowing band, four fins, a two-layer exhaust and a grey smoke trail left in the world (step 238), Lobber a spinning banded canister, Burner a flickering amber flame ball), tinted with the
weapon's colour (red stays danger, so the Burner is amber). Mesh only per round (no particles per pellet); one small muzzle burst
per pull (`RoundFx.muzzle`, the Rifle and Scattergun specials keep their bigger one), a flash and sparks on impact, a flash at a
blast's burst. Enemy shots keep `Projectile`'s ball. Look: `GUN_ROUNDS=Handcannon,Rifle,Scattergun,Launcher,Lobber,Burner tools/sh/render.sh screenshot_field combat out.png` (the pack and HUD are cleared first; the log prints a `round <family> crop x y w h` box per family for crops, step 237; `GUN_SPEED=8` fires faster from behind the player and saves after `GUN_TRAVEL` m, so trails show).

## 8. Regenerating the sheets

```
xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver vulkan \
  --script res://tools/model_sheet.gd -- res://docs/art/sheets [id ...]
```

This writes one PNG per creature: front, three-quarter, side, back, game camera and silhouette. It also writes `lineup.png`.

Animation filmstrips (§7) need the Vulkan renderer (headless Linux: `mesa-vulkan-drivers`, `VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json`):

```
xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver vulkan \
  --script res://tools/anim_sheet.gd -- res://docs/art/anim [id ...]   # filmstrips
... --script res://tools/anim_sheet.gd -- <dir> reel <id>                # 30 fps frames for a GIF
... --script res://tools/anim_sheet.gd -- res://docs/art/anim moves [family ...]   # weapon move sets
... --script res://tools/anim_sheet.gd -- <dir> moves reel [family ...]   # their GIF frames
... --script res://tools/anim_sheet.gd -- res://docs/art/anim enemies [id ...]   # enemy moves
... --script res://tools/weapon_sheet.gd -- res://docs/art/weapons.png        # weapon model lineup
```
