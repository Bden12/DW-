# 13 · Vertical slice content & backlog

## Slice: what's in
| Area | Content |
|---|---|
| World | Hub town, one overworld region with its field area, **Saltmere Flats** (step 15: a 225 × 200 m moor of sculpted hills with a lake, a marsh and a river, six roaming packs, a pass ambush, chests, aether blooms, a scout and the Spire's gate with a waystone; level band 1–6; step 17: the valley winds back and forth so you walk it in order, two chasms crossed on trestle bridges, and random field events: a shard meteor, a lost traveller, an Elite-led pack, a rockslide ambush), the **Drowned Spire** dungeon (level band 1–15): a 155 × 195 m labyrinth built from a text map, with branches, dead ends, a lever-barred floodgate, a key door, a shortcut loop, two shrines and a full map (step 11), floor hazards: shock panels, geyser vents and mire (step 12), set dressing: stone and water shaders, pilasters, door runes, props, lights (step 13), and secrets: three secret walls with a treasure nook and two trials, plus a map that uncovers cell by cell (step 14) |
| Camera | High three-quarter follow camera, occlusion fade, snap rotation, minimap |
| Creature | **Cindrel** (base) → **Pyrefang** or **Magmaul** (Advanced) |
| Spells | Ember Bolt, Flare Burst (Pyrefang/Magmaul), Minor Mend |
| Weapons | Slash, Blunt, Shot × 3 families each × grades Alpha–Gamma = 27 weapons, plus one Prime Longblade |
| Relics | Echo Edge, Quake Brand, Split Chamber |
| Gear | 3 armor cores, 3 boards, Alpha chips (Power, Ward, Focus, Haste, Fire Resist, Keen), HP, MP and Gate disks (Alpha) |
| Economy | Aether shards, the Shardkeeper (stat buys), gold, Disk Shop, Armory, Chip Shop, Arms Dealer, Forge (Prime upgrade only) |
| Enemies | Gristlehop, Mirebulb, Rustcarapace, Stormwing, Hexlantern, each with Rare, Elite and Super Elite variants; Sluiceguard (mini-boss); Spire Leviathan (boss). Step 22: each kind has its own behaviour ([08 Behaviour](08-enemies-variants.md#behaviour-step-22)): sight cones, hearing and a noticing beat before it commits, a leash (gives up, walks home, heals), two attack slots per player so the rest circle, its own movement pattern (skirmish, brute, caster, orbit, support), its own keyed moves and tells, and leaps, rolls, dives, charges and blinks that really travel |
| Modes | Normal and Hard (Hard unlocks after the slice boss so it can be tested) |
| Systems | Tech gain and gating, auto-block, resistances, status effects (Burn, Chill, Shock), loot rarity and affixes, bad-luck protection, dungeon records, save/load (one JSON slot: autosaves in camp, at shrines, on mode change; a run in progress isn't saved) |
| Art | Environments: the Drowned Spire is dressed (step 13: stone and water shaders, pilasters, door runes, props, lights), Saltmere Flats is a sculpted valley with cliffs, shores, foliage and trestle bridges (steps 15 and 17), and both have the approved lighting look (sun shadows, sky ambient, contrast, SSAO; [art README §6](../art/README.md#6-environment-notes)); the camp's look (art README §6) is still to do. Creatures started as stand-in models built from primitives with procedural animation, following the [art direction](../art/README.md) and its design sheets; real glTF models drop in at `art/models/<id>.glb`. Step 25: every creature and the Leviathan's coil are real meshes built in Blender from a script (`tools/blender/build_creatures.py` → `art/creatures/<id>.glb` and an editable `.blend`), dressed onto the procedural rig so the animation is unchanged ([art README §5](../art/README.md#5-blender-built-models-step-25)). Step 18: animation and game feel ([art README §7](../art/README.md#7-motion-and-game-feel-step-18)): planted feet with walk/run/hop/trot gaits, keyed attacks (anticipation, contact, follow-through, recovery) with alternating combo swings and held wind-ups, hits that land on the contact frame with hitstop, sparks, camera shake and directional flinches, and enemies that fall and sink when they die |
| Weapon moves | Step 20: every weapon family has its own move set ([art README §7](../art/README.md#weapon-move-sets-step-20)): its own combo swings, finisher, held wind-up and charged blow (Longblade thrust and rising slash, Twinblades cutting with each hand and whirling, Greatblade's slow sweeps and crushing slam, Double-Head Axe chops and a full spin, Honed Axe chops and a leaping slam, Thin Axe reaching sweeps and a lunge) and guns that come up level and recoil to their size; each family has its own weapon model (a sword, a pair of short blades, a two-hander, three distinct axes and three distinct guns), sized to the form holding it |
| Guard and parry | Step 23: hold block for a big shield (blows and shots do 20%; telegraphed specials go through); raise it just as a hit lands to parry: no damage, and the attacker is stunned (within 4 m) or takes a small counter (far off, or a boss) ([03 Guard and parry](03-stats-combat.md#guard-and-parry-step-23)) |
| Model pass | Step 24: every creature reworked: eyes with iris, pupil and glint (lids for scowls), clawed feet, mouths and teeth, rim-lit materials, smoother meshes; rigs unchanged ([art README §3](../art/README.md#model-detail-pass-step-24)) |
| Audio | Step 19: synthesised sound effects ([audio README](../audio/README.md)), no sample files: layered hits (slash, blunt, shot, block clank, crit ring, hurt, kill boom) on the contact frame, swing whooshes, and footsteps on the foot plant that follow the ground (grass, dirt track, stone, wooden bridges, sand, water), with 5 variants each, pitch and volume jitter, voice limits, size-based pitch and dungeon reverb. No music yet |

## Slice: what's out (on paper only)
Very Hard, Overload, corruption, the other three starters, Apex forms, ROMs, Beta and Gamma chips, co-op, story cutscenes, music, ambience and UI sounds.

## Backlog (after the slice)
1. Other three starters and their Advanced forms
2. Remaining weapon types (Pierce, Crush, Blast, Force) and grades up to Omega
3. Dungeon 2 (a new text map; the TileLayout builder and bot pathfinding carry over; its floor hazards come from a themed set in [14](14-hazards.md), e.g. a swamp with the spore trap, which is already built) and the second field area (a new `FieldArea` map and theme)
4. Very Hard mode, Beta/Gamma chips, ROMs
5. Local co-op
6. Overload, corruption, second relic slot
7. Final art: creature models and animations from the design sheets (docs/art), environment art, VFX; then music, ambience and story. Art direction, design sheets and the import contract are done (step 10).
