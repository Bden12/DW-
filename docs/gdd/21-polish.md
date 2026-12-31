# 21 · Polish: making region 1 look, sound and feel finished (design)

Region 1 (the Frontier Camp, Saltmere Flats, the Drowned Spire) is complete as a game: every
system in GDD 02–20 that it needs is built and the bots play it through. It doesn't yet *look,
sound and feel* finished. This section says what "finished" means for each area, what
well-regarded action RPGs do, how EvoShard compares today, and the changes in the order to make
them. Roadmap Phase 1 (`docs/ROADMAP.md`) is built from the ranked lists here.

How this was judged:
- Four Vulkan renders of `main` at step 46 (`render.sh`, cropped with `peek.py`): the camp, a field
  fight, the Spire gate and a Spire room fight (below).
- The code that draws each piece (named per area), not the GDD's description of it.
- Research from developer talks, style guides and interviews; sources per area, and all of them
  at the end.

| | |
|---|---|
| ![Frontier Camp](../screenshots/s21-camp.png) | ![Field fight](../screenshots/s21-combat.png) |
| Before (step 46) · the camp: a flat tile grid, black boxes for stalls, floating labels | Before (step 46) · a field fight: overlapping solid circles, large white numbers |
| ![Spire gate](../screenshots/s21-gate.png) | ![Spire room](../screenshots/s21-spire.png) |
| Before (step 46) · the gate: the valley and track read well; terraced cliffs, box gate | Before (step 46) · a Spire room: moody and readable; numbers all one size |

Ranking rule for every list below: **what the player meets first and most often, divided by
cost**. A change that touches every fight beats one that touches one room. Each change has an
id (R1, C1 …) the roadmap refers to.

---

## 1. Combat readability: damage numbers, telegraphs, camera

### What well-regarded games do
- **Small numbers, and a hierarchy.** Diablo IV's director said huge numbers are "hard to
  understand" in fast combat, and kept them smaller than Diablo III's; Path of Exile 2's director
  made the same call so players aren't "squinting at zeroes". Diablo IV also lets players show all,
  damage only, or no numbers, and players asked to filter further (crits only).
- **Visual weight matches gameplay weight.** Riot's VFX style guide: a basic attack must not look
  as big as an ultimate; brightness and contrast go to what the player must react to; the
  dangerous part of an effect (the missile tip, the hit zone) is its focal point. Readability wins
  over theme.
- **Telegraphs answer "what, where, when".** A telegraph is the enemy asking a question; the
  player must be able to read the shape, the area and *the moment it lands*, with enough lead time
  and no more (Game Developer, "Enemy attacks and telegraphing"; Bugnet). MMO ground markers that
  overlap stay readable only if each uses its own channel (outline vs fill vs timing ring), and
  ground markers work best *alongside* a body tell, not instead of it.
- **The camera is a setting.** Monster Hunter World and Wilds ship a camera-distance option
  (close / default / far, later a slider); the far setting is the community's advice for awareness
  and motion sickness.
- **Impact is a bundle.** Vlambeer's "Art of Screenshake": hit pause, shake, knockback, flashes
  and sound together make a hit feel heavy; hitstop freezes attacker and target both.

### How EvoShard compares
- **Impact is already strong.** Contact frames with hitstop, sparks, shake and a directional
  flinch (art README §7), layered hit sounds, the swing arc.
- **Numbers are all one size** (before step 48). `Combatant.popup_text` draws every number at `font_size` 56,
  `pixel_size` 0.01. A crit is yellow with "!", a block is blue "Block 12", damage to you is red:
  colour alone tells them apart (against GDD 16's "colour never the only signal"). In a pack fight
  two or three numbers cover the enemy you're fighting (field-fight render).
- **Telegraphs fill, but stack into blobs** (before step 48). Step E made `AttackTelegraph` fill
  toward a held rim (`GroundFx`), so a single one reads well. Several at once (a pack's slams)
  overlap at 32% fill each into one solid red mass, and the moment of landing is lost.
- **One camera distance** (before step 48). `CameraRig.distance` 14 m at 55°, no option. The trailer review asked
  for a closer camera for drama; fights in packs want the far one.

### Built (step 48)
R1–R4 are done, R5 is checked. Render: `docs/screenshots/s21-combat.png` (made with
`DEMO_FX=1 tools/sh/render.sh screenshot_field combat out.png`).
- **R1** `DamageNumbers` (`scripts/combat/damage_numbers.gd`): normal hits at size 34 (was 56) living
  0.5 s; crits 84 with a pop-in and a burst sprite behind; blocks 30, grey-blue, with a shield glyph
  (`UiIcon.shield_polygon`); damage to you drawn behind you, away from whoever hit you, higher up.
  Hits on one target from one source within 0.5 s merge into one number that ticks up (`merge`).
- **R2** `AttackTelegraph` draws two layers: the fill (own height and draw order, depth written, so
  overlapping fills show once) and the rim plus bright front above them all. The rim brightens,
  thickens and pulses in the last 0.25 s (`flash_amount`). Timing is untouched. Charge lanes
  (Rustcarapace roll, pincer, jet) were already one line shape; no code draws a lane as circles
  (the Mirebulb's trail is separate drops, each its own timed telegraph).
- **R3** Options: Camera distance Near 11 / Normal 14 / Far 17 (`GameSettings` "camera";
  `CameraRig.base_distance`). Room and boss framing still use `max(distance, room × factor)`: `Tuning.CAMERA_ROOM_FRAME` 1.05, Blightroot Hollow `CAMERA_ROOM_FRAME_HOLLOW` 0.9 (Step 202).
- **R4** Options: Damage numbers All / Crits and big hits (a crit, or ≥ 12% of max HP) / Off.
- **R5** (read from the code, each telegraph's function against its `animate` call; no filmstrip
  run). Every move with a ground telegraph has a wind-up pose except four whose body isn't there
  to pose: the Volatile elite's death blast (`_volatile_blast`), the burrower's surfacing circle
  (`_surface`, it travels underground), the Leviathan's breach ring (`_breach_tell`, submerged,
  foam only) and the Flashfire reaction (`GroupTactics`, no body): no body to pose, so no wind-up to add.

### Changes, ranked
| id | Change | Why first |
|---|---|---|
| R1 | **Number hierarchy.** Normal hits small (about 60% of today) and short-lived; crits large, with a pop and a distinct shape (a burst behind the number); blocks small and grey-blue with a shield glyph; damage to you only on the HUD side of the player. Numbers from one swing on one target merge into one rising total. | Every hit of every fight. Cheap: one function and one shader. |
| R2 | **Telegraph stacking.** Fills of overlapping telegraphs cap at one fill's alpha (draw fills max-blended or into a shared mask), each keeps its own rim; the last 0.25 s flashes the rim brighter so "now" is always visible; charge lanes drawn as one line shape, never a row of circles. | Every pack fight; the main clutter in the renders. |
| R3 | **Camera distance option** in Options: Near (11 m), Normal (14 m), Far (17 m), saved in `GameSettings`. Boss framing (`frame_distance`) keeps working on top. | Players pick their own trade of drama vs awareness. |
| R4 | **Damage-number setting**: All / Crits and big hits only / Off (Diablo IV's model plus the filter its players asked for). | Cheap once R1 exists. |
| R5 | **Enemy body tells checked against the ground marker**: every move with a ground telegraph also has a visible wind-up pose (most do, GDD 08); list any that don't with `anim_sheet.gd`. | Keeps ground circles from replacing reading the creature. |

**Done when** a still of a pack fight with 4+ telegraphs lets a new player tell each landing moment apart (one fill per overlap, each rim visible, the nearest-to-landing rim brightest), and a crit, a block and damage to you differ by size and shape as well as colour.

---

## 2. The Frontier Camp

### What well-regarded games do
- **The hub is a home you want to come back to.** Supergiant made returning to the House of Hades
  feel "less like losing and more like coming home": it changes after every run (new dialogue,
  new rooms, decorations the player buys), and the surprises come *between* runs.
- **A hub has a mood that contrasts with the field.** Diablo IV's Kyovashad: "thick and
  lived-in", warm earthy tones as a break from the cold region around it; laid out as districts
  (waypoint square, market, smithy, inn). Reviewers still found it forgettable because no one in it
  mattered: mood alone isn't enough.
- **Every stall is a landmark.** You recognise the smith, the vendor and the portal by shape and
  light from across the hub, not by reading labels.

### How EvoShard compares
- The camp is the first place a new player stands after the title, and it was **grey-box** (before
  step 49; camp render): a flat grid of metal tiles with cyan seams, stalls as black boxes with a
  floating label each ("Disk Shop", "Armory"), a tree in a planter, a lamp post (before step 49).
- Its layout is good (the laid-out hub), the art direction is decided (aether-tech outpost,
  art README §6), and the lighting look is approved. What was missing was the built pieces and life (before step 49).
- Nothing in it changes as you progress.

### Changes, ranked
| id | Change | Why |
|---|---|---|
| C1 | **A camp prop kit built in Blender from a script** (a `build_props.py` beside `build_creatures.py`): alloy deck plates with trim, a stall frame with an awning, crates, cable runs, aether conduits, a holo-sign frame. Each stall gets a silhouette of its own (the forge's chimney and anvil, the disk shop's racks, the armory's weapon wall). | The single biggest "unfinished" tell; the kit is reused by later camps and the siege's wards. |
| C2 | **Holo signs instead of floating labels**: a sign panel on each stall (the `tech_panel` shader), with the name and an icon, readable from the spawn. | Landmarks by shape and light, not text. |
| C3 | **The Realm Portal as the centrepiece**: a ring of alloy and aether in the middle of the deck, lit, with a low hum (§4). | Where every run starts; it should look like it. |
| C4 | **A keeper at each stall** (small idle creatures from the existing models with a looping idle and a greet bark on approach). | A hub with no one in it reads as a menu. |
| C5 | **The camp changes with progress** (hooks built in step 49; the pieces are a later step): the Spire's banner when it's cleared, the Leviathan's trophy on the deck, a new stall line when the siege is won (GDD 19), lights that come on as the camp grows. | Hades' lesson: coming back shows you what you've done. |

**Done when** a `screenshot_camp` still from the spawn shows every stall's service by silhouette and holo sign with no floating label and no black box, and a still of the same view with `apply_progress` at stage 1 differs from stage 0 in at least one placed piece.

### Built (step 49)
C1–C4 are done; C5 has its hooks. Renders: `tools/sh/render.sh screenshot_camp <hub|plaza|camp|street>`.
- **C1 prop kit** (`tools/blender/build_props.py` → `art/props/<id>.glb`, `.blend` sources in
  `art/props/src`): hard-surface pieces modelled in Godot coordinates from bevelled boxes,
  cylinders and swept rings, with material slots by name (`alloy`, `alloy_dark`, `trim`, `glow`,
  `accent`, `cloth`, `crystal`, `dark`) that `PropKit` (`scripts/visuals/prop_kit.gd`) swaps for
  the camp's own materials (alloy keeps the world-space `tech_panel` shader; `accent` and
  `cloth` take the stall's colour). 18 pieces: deck plate, kerb, vent; small and long crates,
  canister; conduit and junction box; holo-sign frame; a stall per service, each with its own
  silhouette (disk racks and a disk badge, a lit chip cabinet and dish, armour stands and a shield
  wall, a weapon wall and a spear barrel, the forge's chimney, firebox and anvil, the shrine's
  arch over a floating crystal, the Mode Stone's monolith in a cradle, the Shardkeeper's vault
  door and shard case); the portal. Budgets in `BUDGET`, checked by the build and by
  `test_step49`: small pieces ≤ 500 triangles, stalls ≤ 3,500 (Shardkeeper 4,000), portal ≤ 7,000;
  built: 56–408, 544–1,428 and 3,008. Repeated pieces are one `MultiMesh` each (`PropKit.multi`):
  the lit skirting round the walls (96 kerbs), 26 conduits behind the stall rows, crates,
  canisters, vents. Collision is plain boxes, never the meshes.
- **C2 holo signs** (`HoloSign`): the kit's frame with the name and a `UiIcon` glyph drawn once
  into a texture with the UI's fonts and panel colours (`UiStyle`), shown through
  `holo_sign.gdshader` (drifting scanlines, soft flicker, an edge in the stall's colour). Stall
  signs are blades over the stall turned to face the camera's way, so every name reads from the
  walkway; MARKET / SERVICES hang from their lamp posts; no `Label3D` is left in camp.
- **C3 the Realm Portal** moved to the middle of the plaza (since step 417 it stands on the north terrace), inside the deck's ring of light, at
  1.4× the kit piece: a shallow octagonal dais with lit rings, an upright ring of twelve alloy
  segments over a lit core, keystones, finned pylons with light strips, conduits into the cradle,
  a turning aether sheet (`portal_sheet.gdshader`, blue: friendly), its lights and a holo sign.
  You arrive just off its dais (`SPAWN`); it is used from the front step (talk range 4.6). The
  holo table moved to the north square. The low hum waits for the ambience step (§4).
- **C4 keepers** (rebuilt in step 301; art README, "People"): a person at each counter's corner, dressed
  for the trade, who shifts weight, fidgets with what they hold (the disk runner tosses a disk, the smith
  wipes their brow, the Shardkeeper writes in the ledger), watches you go by, greets you once as you come
  within 4.5 m (their own wave, bow or salute, and `keeper_chirp`) and gestures when you talk. The Curio
  Trader has their own body, and also stands at the wandering trader's cart; a scout stands in the caged
  scout's cage and cheers when freed. **Hooks for C5**:
  `FrontierCamp.HOOKS` (spire_banner, trophy, stall_line, growth_lights) as markers,
  `grow(node, min_stage, hook)`, and `apply_progress(progress)` (stage 0 new, 1 the Spire cleared,
  2 cleared on Hard; re-read each time the camp is entered; `grown` signal).
- Benchmark (camp, llvmpipe counts, `tools/sh/bench.sh camp`): draw calls 1,206 → 1,472 (+22%, budget
  2,000: the keepers' parts and the stalls' material surfaces), triangles 851k → 627k (−26%).

### Built (step 309): a place, and C5's first pieces
- **The look** (art README §6, "Camp, made a place"): a deck by district with the aether spring under glass,
  real planting, pennants and banners, the frontier outside the walls, stepped relay towers, a deeper portal
  sheet with shards turning round the ring, a relief map on the holo table.
- **Life:** four service drones on fixed rounds over head height (scenery), and two pairs of people passing
  through (Wren and Imre by the holo table, Maro and Tamsin in the Market) who chat with each other and talk to
  you; what they say follows `FrontierCamp.stage_of` (`FOLK`). They stand clear of every stall's prompt.
- **C5, first pieces:** at stage 1 the Spire's banner hangs on the north wall and the Leviathan's likeness turns
  on the trophy plinth (empty until then); at stage 2 shards of light come on over the plaza's beds. Still open:
  a reward for the siege (the stall line is dropped unless the owner wants it back).

### Built (step 488): notes for the watch test
`FirstTenLog` writes how a new game's first minutes went to `user://first_ten.log`, on this computer only ([PLAN-first-ten](../PLAN-first-ten.md) T8 and section 12).

### Built (step 561): the game shows that statuses combine
Reactions worked from the first fight, but only the Compendium said so, and none of the starting weapons' statuses reacts with Cindrel's Burn. Now:
- **Cards** name the status and its partners: weapons (family and element), spells, Element chips (`GearItem.applied`, `Reactions.reacts_text`).
- **The popup** adds the pair under a reaction's name the first 3 times you set each one off (`Reactions.PAIR_SHOWN`, counted in `kills`).
- **Two later cards**: the first reaction names its pair and the Compendium; Twinblades in the bag say what they do with your Burn.
- **The first pack** beaten in Saltmere always leaves Common Twinblades with *Sting* (`FirstPair`; not in a Challenge Run), about 15% Poison a hit.
- **A goal**, *Two at Once*: set off a reaction (80 shards).
- **Primed** (step 569): a small gem (two points base to base, in the reaction's colour) pulses over an enemy whose status your weapon or
  a ready spell would set off (`StatusFx.sync_primed`); the nearest three within 14 m.

### Built (step 481): later cards
Four one-line cards after the opening, each once per save: the first aether bloom, the first plainly better gear, a second favourite weapon, and being
one step from evolving. Never in a fight, never two together. Options > Tips turns them off.
Step 563 adds one after the first pack: a parry, and what three in a row do (GDD 03).

### Built (step 473): the first armor explains itself
The last enemy of the opening drops a Common core and board. Four boxes stop the game (armor, your gear, reading gear, the Compendium), with
something to do between each, and a gold arrow in the menu marks the next row until both are worn and New players is open. Nothing is locked.

### Built (step 469): Pell and the two taught fights
From [PLAN-first-ten.md](../PLAN-first-ten.md) T3. Pell the forager leads you from the crater to the road. One Gristlehop teaches striking and guarding
(you can't drop below 1 HP), then two teach red circles and the charged blow, with the parry as a bonus. One card at a time, with your
own buttons; a lesson ends when you do it, or lets go after 20 s. Pell lives in camp afterwards.

### Built (step 455): a new game starts under a falling star
From [PLAN-first-ten.md](../PLAN-first-ten.md) T2. Three lines of story, the star's fall, and you come up out of its crater in Firstlight
Dell at night; it is dawn by the end of the road, which leads to camp with a first core and board on. No save until then; a fall there
costs nothing. The test keys (R, F1-F4) now work in developer builds only.

### Built (step 454): the quiet camp
From [PLAN-first-ten.md](../PLAN-first-ten.md) T6. A device you can't use yet **sleeps** (`CampSleep`): its glow, light, motion and sign go
dark, it leaves the map, and in reach it shows a line, not a button. `FrontierCamp.apply_progress` asks on every return to
camp; what woke is named once in the message log (`woke`).

| Device | Wakes when |
|---|---|
| Distortion Engine, Blightwell, the job board (step 467) | any dungeon is cleared |
| Mode Stone | the Zenith Sovereign falls (or an old save already has a mode above Normal) |
| The Long Wager | the Zenith Sovereign falls |
| Aether Fault gate | the Sovereign falls on Nightmare |

A new game's first message now has one job: the portal ahead leads to Saltmere Flats.

### Built (step 417): the north terrace
The owner's idea: every portal and endgame activity in one raised place on the camp's north side.
- **The terrace** (`FrontierCamp._build_terrace`; `RISE` 1.6 m, `TERRACE_D` 14 m): past the old north wall, so the two
  streets kept their room. A 9 m stair ends the main walkway and a 4 m one each street (`STAIRS`); they are smooth
  ramps to walk on, with drawn steps. A rail closes the edge between them. `floor_y` gives the ground's height.
- **On it, west to east:** Distortion Engine, Aether Fault gate, Mode Stone, Realm Portal, the Lantern Deep's shaft,
  The Long Wager, and an open spot by the records plaque for the Hall of Records.
- **The Deep's shaft** (`CampShaft`): the mine's own frame, stores and lamp. Boarded up and dark until
  `deep_open`; then it opens the Deep Chart. The Realm Portal no longer lists the Deep: each gate does one thing.
- **You arrive on the terrace** in front of the portal, the stalls down the stairs behind you.
- **Below:** the holo table took the portal's place in the plaza, and the Blightwell the Mode Stone's on the Services street.

### Built (step 310): the stalls and counters
- All nine stalls rebuilt to match (art README §6, "Camp stalls"): framed counters with goods laid out on top,
  striped canopies, a shape of their own each, the Curio Trader in a tent instead of the Armory's counter.
- **Life:** the disk spins on its player, the shrine's crystal and the Mode Stone's halo turn and bob, the vault
  wheel and the curio orb turn, and the forge burns. Positions, prompts and collision are unchanged.

### Built (step 317): the holo signs
- Framed glass boards and railed banners that lean to the camera, with real depth behind the name (art README §6,
  "Camp holo signs"). Long names used to be cut off ("Shard" for Shardkeeper); every name now fits whole.

---

## 3. Environment art (Saltmere Flats and the Drowned Spire)

### What well-regarded games do
- **A dense, living place first, then the fight.** Monster Hunter World's GDC 2018 postmortem:
  the Ancient Forest began as a test of how dense a living environment could be, with small
  creatures placed through the scene, and light filtering and reflection as the main tool for
  making it feel alive.
- **Environmental storytelling across maps.** MHW's rivers in the Ancient Forest feed the next
  map's wetlands: places connect, and the player reads a world, not levels.
- **A mood that deepens.** The forest gets eerier the deeper you go; Kyovashad's warm tones
  contrast its cold region.

### How EvoShard compares
- **The field reads well from the game camera**: the valley, the winding track, the river and
  bridges, waystones and lit lamps at the gate (gate render). Ground cover and grass tufts are
  good.
- **The cliffs are terraced bands** (stepped rings of the heightfield) and loose rocks are simple
  shapes. The Spire's gate is a plain stone box with a portal in it: the landmark the whole field
  points to doesn't look like a landmark.
- **The Spire is moody and readable** (room render): mossy flagstones, stone walls, water, its
  own hazards. Walls are straight blocks with no trim; rooms of one theme look alike.
- **Little life**: no birds, insects or small animals in the field; nothing moves in the Spire
  but enemies and water.

### Changes, ranked
| id | Change | Why |
|---|---|---|
| E1 | **The Spire gate as a landmark**: a drowned tower front with a broken stair, arches and kelp, seen from the field's entrance. | The goal of the whole field; it is on every trailer frame. |
| E2 | **Sculpted cliff faces and rocks** for Saltmere (Blender kit, instanced): rock faces placed along the tall back lips of the heightfield where they're seen, boulders in three sizes replacing the simple rocks. Heightfield stays the collision. | Removes the stepped look nearest the track. |
| E3 | **Spire wall kit**: a wall section with trim and a broken variant, a pillar, an arch, rubble, chains, kelp. Each room theme (flooded hall, chest room, shrine) gets two or three signature props in `DungeonDressing`. | Rooms you can tell apart; no collision changes. |
| E4 | **Ambient life**: gulls and dragonflies in the field (particles or tiny instanced meshes on paths), fish shadows in the river, drips and floating motes in the Spire. Cheap, no gameplay. | MHW's lesson: life is what makes a place read as real. |
| E5 | **Ruins along the track** that hint at the Spire's story (sunken pillars, a drowned shrine, an old chart table near the scout), set up for Phase 3's story. | Storytelling in the world; cheap once E2/E3 exist. |

**Done when** a still of the gate from the field's entrance shows a tower front (arches, stair, kelp) with no stepped cliff band beside the track, and two Spire room stills of different themes differ by their props alone.

All within `docs/perf` budgets (`benchmark` skill), the approved lighting, and theme tints through
`srgb_to_linear`.

### Built (step 55: E1 and E2)
- **Kit** (`tools/blender/build_field_props.py` -> `art/field/*.glb`, `.blend` sources in `art/field/src`,
  loaded by `FieldKit`): boulders in three sizes (80, 320 and 320 triangles), three cliff faces
  (about 700 each: columns, ledges, creases, a fallen block) and the Spire's gate front (5.6k).
  The build fails over budget; `tests/unit/test_field_kit.gd` holds the same caps.
- **E1:** the gate is a drowned tower front 31 m wide and 24 m tall: a tall pointed doorway with the
  `DungeonDoor` inside, a crenelled crown with an aether crystal beacon, a blind-arched wing, a
  crumbled wing, a broken stair climbing to a landing that ends in air, fallen blocks and kelp.
  Stair collision is one invisible box; the wings stand against rock cells that are already walled.
  `screenshot_field approach` shows it from the last leg of the track.
- **E2:** `FieldArea._build_cliff_faces` stands a face piece in front of the heightfield's steep
  face on the tall back lips and the sides (never the low lips): its foot is found by walking into
  the rock to 1.5 m of height, its height follows the lowest terrain along its back plane so no
  corner or top shows, and it is skipped inside `face_keep_out()` (the gate). `_boulder` replaces
  the squashed spheres (three sizes, kit meshes). Heightfield stays the collision.
- **Counts** (llvmpipe, vs the step-33 baseline; main has moved since): meadow 1,624 draw calls /
  955k triangles (was 1,657 / 1,012k), vista 1,904 / 956k (was 1,630 / 976k), crowd 3,289 / 1,385k
  (was 2,923 / 1,358k). Triangles fell (kit boulders are cheaper than the old spheres); draw calls
  rose by the new MultiMesh batches. All under the budgets.
- **Rough:** the upper part of the tallest faces still shows the heightfield's terrace bands (the
  pieces only reach 85% of the lowest terrain behind them). Next: raise them, or soften the strata
  in the cliff shader; E3-E5 are not started.

![Gate before](../screenshots/s55-gate-before.png)
![Gate after](../screenshots/s55-gate-after.png)
![Approach after](../screenshots/s55-approach-after.png)

### Built (steps 76 and 77: E1 and E2 redone, the Waystone)
User play-test: the trees collided before the model touched, the grass and ground looked flat, the
Spire gate had lost its void-hole entrance and the Waystone was a plain slab. Built in Blender
(`tools/blender/build_field_props.py`, `build_vegetation.py`; `art/field/*.glb`, sources in
`art/field/src`; the Blender build and `test_field_kit.gd` share the same triangle caps).
- **Trees and grass (step 76 E1):** `tree_a/b/c` (bent trunk, branches, layered faceted lobes) and
  `tuft_a/b/c` replace the primitive trunk-and-blobs tree and the 5-triangle tuft. The ground shader
  has lush/clover patches, a worn track lip, wet-sand ripples and more stones. A grove tree's
  collider is its own trunk (`FieldArea._solid_cylinder`), no box around the grove. Counts: see
  `docs/perf/README.md` (inside the 1.2M / 2,000 budget).
- **The gate (step 76 E2, E2b):** `spire_gate` (cap 11,000 triangles) is two hewn monolith piers
  (new monolith shader: streaks, cracks, waterline salt, sparse aether seams) with leaning obelisk
  spires, a crystal keystone, floating shards, runes and barnacles, around a pointed ogive doorway.
  The doorway is filled by the void (`EnvMaterials.void_portal` cut to the arch by `DungeonDoor.arch_spring`), with an aether rim
  and open ground in front, and the rot that shuts the gate during the siege follows the arch. Colliders
  match the stone (`SaltmereFlats._gate`); the doorway stays walkable to the door prompt.
- **The Waystone (step 77):** a leaning monolith (5 degrees) on a cracked two-tier base, rune bands
  with glow grooves, a crystal core in a cleft, barnacles, kelp, rubble and roots: `waystone` (1,656
  triangles, cap 3,200). Its glow surface is its own material (`Waystone._build_stone`): dim while
  asleep, brighter and slowly pulsing when attuned, pulsing faster during the Gate Siege. A thin blue
  ring on the ground marks the 3 m interaction range, shown only when attuned or during the siege
  (blue = friendly). Two cylinder colliders (base and shaft). Interaction, minimap icon and the siege
  hooks are unchanged. Views: `screenshot_field waystone` and `waystone_asleep`.
- **Check collisions by eye:** `render.sh screenshot_field <view> out.png collisions` draws every
  collision shape (the Spire gate, `grove` and `pass` views show the new colliders).
- **Rough:** the Waystone's kelp reads as plain sticks, and its asleep state and pulse in motion were
  not looked at on screen when it shipped.

### Built (step 56: E3)
- **Kit** (`tools/blender/build_spire_kit.py` -> `art/spire/*.glb`, `.blend` sources in `art/spire/src`,
  loaded by `SpireKit`, which swaps each material slot for the dungeon's own): a wall section with
  trim (244 triangles), a broken variant (320), a pillar (196), a blind arch with an aether line
  (332), rubble (108), a chain (200) and kelp (30). The build fails over budget;
  `tests/unit/test_spire_kit.gd` holds the same caps.
- **Room themes** (`DrownedSpire.DRESSING.room_themes` / `signatures`, placed by
  `DungeonDressing._signatures` on its own random stream, so the old props did not move): the
  flooded halls (A, B, C) get pillar pairs, kelp curtains and broken wall sections; the vaults
  (chest room, treasure dead end) get trimmed wall panels, hanging chains and rubble heaps; the
  shrines get blind arches and a pillar pair. Pieces hug the wall faces or stand a metre and a half
  off them, keep clear of `avoid`, and are batched (one MultiMesh per piece). No collision anywhere.

- **Counts** (llvmpipe, same machine, room themes off vs on): dungeon 1,637 -> 1,672 draw calls and
  322k -> 330k triangles (+2.2% / +2.4%), boss arena 1,296 -> 1,332 and 296k -> 303k (+2.7% / +2.4%).
  Timings on llvmpipe are noise (single runs); counts are far under the 2,500 / 1.4M budget.
- **Check:** `tools/sh/render.sh screenshot out.png <hall|vault|shrine>` (add `_before` for the same
  view without the kit's pieces).
- **Rough:** the vault's trim panels and arches are mostly on walls facing away from the steep camera,
  so they read best from the south side; the pieces are plain shapes (no chips or wear yet). E4 and E5
  are not started.

Hall (flooded): before / after
![Hall before](../screenshots/s56-hall_before.png)
![Hall after](../screenshots/s56-hall.png)
Shrine: before / after
![Shrine before](../screenshots/s56-shrine_before.png)
![Shrine after](../screenshots/s56-shrine.png)
Vault: before / after
![Vault before](../screenshots/s56-vault_before.png)
![Vault after](../screenshots/s56-vault.png)

### Built (step 57: E4, not yet merged)
- **`AmbientLife` + `ambient_life.gdshader`**: every kind is one MultiMesh and all motion runs in the
  vertex shader from `TIME` (no node per creature, no per-frame script, no collision, no shadows).
  Field: 5 gulls circling 9-15 m up over the river, 14 dragonflies hovering at the shores, 13 fish
  shadows (soft dark, on the water surface) swimming up and down the river runs. Spire (in
  `DungeonDressing._ambient`, its own random stream): a drip over each of the 24 puddles with the
  ripple it leaves (same phase) and 96 aether motes in the rooms (the only faint glow).
- **Exact cost** (counted from the placements): field +3 draw calls, +134 triangles; Spire +3 draw
  calls, +1,008 triangles. Whole-scene benchmark numbers (A/B with `EVOSHARD_NO_AMBIENT=1`, same
  tree, llvmpipe) are dominated by per-run random events: meadow 1,923 -> 1,545 draw calls, vista
  1,607 -> 1,585, dungeon 1,679 -> 1,682 (+0.2%); dungeon triangles +2.5%. Only the dungeon, whose
  content is fixed, is a fair A/B; all stay under the budgets.
- **Checked:** unit tests (375, 0 failures; `test_ambient_life.gd`), the shader compiles on Vulkan
  with no errors. **Not yet checked by eye:** three stills (meadow, hall, bridge) happened to
  contain none of the new life, so gull height, dragonfly size and fish-shadow strength still need
  a look at a frame that shows them.

---

## 4. Music and ambience

### What well-regarded games do
- **Layers, not separate tracks.** Vertical layering is the most common adaptive technique:
  stems in one key and tempo, mixed up and down with intensity (Just Cause 4 by combat intensity,
  Final Fantasy XV by enemies engaged). For open areas, layers sound better than switching between
  explore and battle cues. FTL's battle version of each track is the same track with drums and
  darker timbres.
- **Don't thrash.** Music that switches whenever a fight starts or ends sounds broken; hold a
  state for a minimum time and smooth transitions (short stingers, fades).
- **Ambience is a first-class sound.** Diablo IV's audio pillar is "living audio": ambience gets
  the same detail as hero sounds, never plays back the same way twice (wind, air pressure, place),
  and has its own beds per region (Dry Steppes, Scosglen coast and rain, Fractured Peaks). Its
  composer put every stem into the engine because players spend most of their time in the open.

### How EvoShard compares
- Sound effects are good and layered (`SfxSynth`, docs/audio): hits per weapon, footsteps per
  surface, hazards (step E).
- **There is no music or ambience outside the title theme** (`TitleTheme`, 24 s synthesised loop
  on the `Music` bus). The camp, the field and the Spire play in silence between sound effects.
  After the camp, this is the biggest "unfinished" tell.

### Changes, ranked
| id | Change | Why |
|---|---|---|
| M1 | **Ambience beds** (synthesised, no samples): camp machinery hum and aether whine; moor wind, gulls, the river near water; Spire drips, deep hum, distant water. Each bed is 3–4 loops with randomised one-shots on top, so it never repeats exactly (Diablo IV's rule). | Fills the silence everywhere, cheapest per minute heard. |
| M2 | **An adaptive score per area**, built like `TitleTheme`: one key and tempo per area with three layers, *explore* (pad and bells), *combat* (adds percussion and bass), *boss* (adds a lead and heavier drums). Layers cross-fade on combat state with a minimum hold (about 6 s) and a 2 s fade. | The game's feel follows the fight. |
| M3 | **Stingers**: ambush sealed, room cleared, boss phase change, level-up, evolution, chest. | Rewards land; also covers the transitions M2 needs. |
| M4 | **The camp theme** distinct from the field: calmer, warmer, the title theme's motif. | The "coming home" feeling of §2. |

**Done when** (a render can't judge sound, so by log and test): the audio bus log for a camp, field and Spire visit shows a bed playing in each with no silent gap longer than 2 s, and the layer log of one pack fight shows combat in and out once, with the minimum hold kept.

Extend `docs/audio/README.md` with the score's design before building (`sfx` skill).

**Built (step 53): M1 and M3.** Ambience beds for the camp, Saltmere Flats and the Drowned Spire
(3–4 synthesised loops each plus random one-shots, a river that follows nearby water, the Realm
Portal hum) and the six stingers, on new `Ambience` and `Music` buses with an Ambience option;
design in `docs/audio/README.md`. M4 (a camp theme) is covered by the owner's own Treblo track, by their decision: the camp has no synth score.

**Built (step 54): M2** for Saltmere Flats and the Drowned Spire: calm, rhythmic scores (the Spire
darker) in explore, combat and boss layers that cross-fade on combat state with a 6 s minimum hold,
a 4 s release and a 2 s fade; design in `docs/audio/README.md`, "The adaptive score".

**Step 557: Gloamfen and Blightroot Hollow have their own** scores and ambience beds (`RegionDef.sound`). Until then every region played
region 1's. **Step 560** did the same for regions 3 and 4 (the Grounds, the Crucible, the Isles, the sanctums, the citadel).

---

## 5. VFX

### What well-regarded games do
- **Clarity first, then theme, then delight** (Riot's VFX style guide, in that order); minimise
  clutter.
- **Weight matches importance**: big moments can and should be noisy ("Clarity in League");
  routine ones must stay quiet so they don't hide the fight.
- **Brightness and saturation draw the eye**: spend them on what the player must react to and on
  rewards, not on ambient effects.

### How EvoShard compares
- Hit sparks, the swing arc, hazards (`GroundFx`), emergence and on-death effects (step 46) are
  built and fit the look. Particles appear in only five scripts (title, ground FX, hazards,
  enemies, affinities).
- **The big moments have no effect at all:** level-up is a green "LEVEL UP" label
  (`test_arena.gd`), "EVOLUTION READY" a gold label, aether blooms a "+N shards" label, chests and
  pickups just appear. Spell casts have no cast flash.

### Changes, ranked
| id | Change | Why |
|---|---|---|
| V1 | **Level-up and evolution moments**: a column of aether light, a ring on the ground, a stinger (M3), a brief camera push-in; evolution gets its own film (step 502). | The game's biggest rewards; the genre's signature moment. |
| V2 | **Pickups and chests**: chests open with a lid kick and a rarity-coloured burst (rarity pips as well, GDD 16); loot beams by rarity; shards fly to the player. | Every room's reward; also teaches rarity. |
| V3 | **Spell casts**: a cast flash at the hands, a trail per element, an impact matched to the spell's weight (Riot's rule: a bolt is small, a nova is big). | Spells are half of combat (GDD 05). |
| V4 | **Status effects on bodies**: a small looping effect per status (sparks for Jolt, frost for Numb, bubbles for Poison) beside today's labels. | Status reads at a glance without labels. |

**Done when** a still taken at a level-up, an opened chest and a Jolted enemy each shows its own effect (column and ring, a rarity-coloured burst, sparks on the body) with no text label needed to see what happened.

Glow on aether only (approved look). Check each in the Vulkan renderer.

**V5–V9 (step 179)**: the build-system effects (reactions, missing statuses, procs, keystones,
Distorted runs) are reworked on one erosion shader and three-phase timing; plan, rules and sources
in `docs/PLAN-vfx.md`, frames in `docs/art/fx/` (`tools/sh/render.sh fx_gallery`).

### Built (step 58: V1 and V2)
- `RewardFx` (`scripts/visuals/reward_fx.gd`): additive, unshaded shapes (glow stays on aether):
  a column, a ground ring, a one-shot spark burst, motes that curve into the player, a pip row.
- **Level-up**: aether column + two rings + sparks + the M3 stinger + a camera push-in.
  **Evolution**: the same in gold, bigger, with a second ring. `CameraRig.push_in()` pushes 1.7 m
  relative to the wanted distance, never closer than 85% of it (Near 11 m holds at 9.35 m); while a
  room or boss is framed it does nothing, so `max(distance, room x Tuning.CAMERA_ROOM_FRAME)` stands; off with Screen
  shake off.
- **The evolution films** (step 502; before it, a 2.2 s name change on a dark screen): becoming a new form plays a filmed scene of
  about 15 s, full screen, wide format, with its own score. `EvolutionSequence` (the player: bars, flashes, name card, skipping, sound)
  shows an `EvolutionStage` (the set, actors, camera and effects, in a world of its own, so camp and dungeon look the same); the game stands still
  and isn't drawn meanwhile, and its light, rings and sparks above wait until the menu has closed.
  - **The Hunt** (Pyrefang, `EvolutionHunt`): two wolves of flame circle the fox before a huge moon, run with it while it burns
    white, leap into it; it jumps over the camera as a fox-shaped light and lands as the wolf, howls, stands with its pack.
  - **The Mountain** (Magmaul, `EvolutionMountain`): the ground opens, a giant rises behind the fox and opens its eyes, rock slams shut
    around it in five blows; silence and two slow heartbeats; it breaks out, stands up, brings both fists down.
  - **The Battery** (Flarelock, `EvolutionBattery`, step 530): four guns of slag stand up behind the fox, a fuse runs round it and lights them, they fire
    straight up; silence and four new stars, which come down on it; in the smoke four chimneys light, then two eyes; it walks out, levels its gun at you, fires.
  - **The Wick** (Ashveil, `EvolutionWick`, step 541): the fox writes a ring of burning letters on the air, bigger rings answer, all of them fall into it and
    it burns like a candle; a wind blows it out; dark, one thread of smoke; a spark lands on its top and the flame runs down it; in the smoke two eyes;
    Ashveil stands with its staff under a ring that stays broken, brings it down, and an alley of fire opens.
  - **Skipping**: the first press shows "Press again to skip", a second within 3 s skips. Camera shake follows the Screen shake option.
  - **A film for another form**: extend `EvolutionStage` with the beats as `const`s, `cue`s and `shot`s, name it in `film_name()`, add it to
    `EvolutionSequence.film_of()` and `seconds()` (a form without one plays the Hunt), compose it in `tools/audio/evolution_score.py`
    (it reads the beats from the script), poses go in `EvolutionMoves`. Watch it with `tools/sh/evolution_film.sh <form> out.mp4 sheet.png`.
    Tongues of fire add up to flat white: few of them, and behind the body, not in front. Metal in a hand mirrors the key light as a white ball: lower `key.light_specular`. Bake without the `soundfile` package on Windows (it breaks on long files; ffmpeg takes over).
- **Chests**: lid dip, kick past open, settle; a burst, column and (epic+) ring in the best drop's
  rarity colour, and pips over the chest.
- **Loot beams** by rarity: taller and wider (1.6 to 6.2 m), pulsing from epic, plus 1 to 5 floating
  pips, so rarity is never colour alone (GDD 16). **Shards** lift and shrink as they fly in; a bloom
  bursts and sends motes to you.
- Stills: `docs/screenshots/s58-*.png` (`screenshot_camp levelup|chest|evoseq|loot`). Tests: `test_step58`, `test_step502`.

---

### Built (step 59: V3 and V4)
- `SpellFx` (`scripts/visuals/spell_fx.gd`): additive, unshaded particles (glow stays on aether).
  **Cast flash** at the hands (bigger for a heavy spell), a **trail** on each projectile in the
  element's way (embers climb, water drops, sparks crackle short, dark motes drift), and an
  **impact sized to the weight**: `SpellFx.weight` is ~0.3 for a bolt (a small pop) and 0.6 to 1.0
  for a burst (wide puff plus a ring). Hooked in `PlayerController.cast` and `spell_strike`.
  **Ember Bolt body:** `SpellFx.fire_bolt` replaces the plain ball with a pale core, a crossed teardrop
  flame and a darker red tail (visual only; hit radius unchanged). Other elements still fly as balls.
  **Minor Mend** (`SpellFx.mend`, `mend_release`) plays in phases: motes drawn in to the chest while casting, a mint ring pulse
  and a soft body glow at the release, then a few motes rising off the body. Few, soft, slow, never pure white. Preview:
  `tools/sh/render.sh screenshot_camp mend out.png`.
- **Statuses on bodies**: `Combatant._sync_status_fx` (four checks a second) adds one small looping
  effect per status: sparks for Shock (Jolt), frost for Chill and Numb, bubbles for Poison, embers
  for Burn. 6 to 8 small, low-alpha motes on the body's skin; Weaken, Exposed and the rest keep to
  their labels. Routine effects are kept quiet so telegraphs stay readable.
- `EVOSHARD_NO_SPELLFX=1` turns it all off (before/after renders). Still:
  `tools/sh/render.sh screenshot_camp spells out.png`. Tests: `test_step59`.

## 6. Onboarding (the first ten minutes)

### What well-regarded games do
- **Teach by doing, not by telling.** Portal introduces each mechanic in a room built to need it;
  Super Metroid's opening teaches movement, shooting and exploring while hinting at what's deeper;
  Celeste's first chapter teaches its movement and introduces its themes at once.
- **One thing at a time, then combine** (the "hierarchy of learning"): see it, try it safely,
  use it under pressure, then combine it with what you know.
- RPGs with many systems can't teach everything in level design; they stage a system when the
  player first needs it (tutorial design for multi-system games).

### How EvoShard compares
- A new player gets a prompt box ("Gear up at the stalls (F), check your bag (I), then step
  through the Realm Portal…", camp render) and a Controls list (H). Guard, parry, charged blows,
  weapon swap, tech and evolution are never taught; the hazards follow GDD 14's teach-then-combine
  rule already.

### Changes, ranked
| id | Change | Why |
|---|---|---|
| O1 | **A practice ring in camp**: a training dummy that attacks slowly with a visible tell, and a sequence of short prompts that each complete when done: hit, charge, guard, parry, swap weapon. Skippable; remembered in the save. | The core skills, taught by doing, before the field. |
| O2 | **First-time prompts in the field**: the first pack (wake together), the first ranged enemy (guard), the first telegraph (step out), the first bloom and chest. One line each, shown once. | Teaching at the moment of need. |
| O3 | **Evolution explained when it's close**: at "EVOLUTION READY", a one-screen explainer in the menu and the forms previewed. | The genre's defining system, currently a label. |

**Done when** a menu still at "EVOLUTION READY" shows the explainer with the next forms previewed, and a camp still of the practice ring shows its current prompt and the dummy's tell.

Built with the story frame (roadmap Phase 3), but O1 can ship on its own. **The owner replaced O1's ring with an intro zone** (a star lands, a villager guides you, real enemies). The plan, beat by beat and in rows:
[PLAN-first-ten.md](../PLAN-first-ten.md) (step 440).

---

### Built (step 479): the Skyreach's story and the ending, "The Hand That Held the Sky"
`QuestLog.CHAPTERS`, fourth and last row. The owner approved the lines and the ending (23 Dec 2026).

| Step | Done when |
|---|---|
| Speak to Aurelle in the Skyreach | Aurelle tells you what the Sovereign did to the sky |
| Win the Starhook | the trial's three rooms are passed |
| Win the Sun seal | the Solarch falls |
| Win the Moon seal, Win the Star seal | in either order, so neither is on the chapter's road |
| Bring the three seals to the hub (until its gate has opened, step 673), then Enter the Orrery Citadel | the Orrery Citadel is cleared |
| Go home | the ending: 2000 banked shards |

- **The ending** (`beat`'s `"end"`): no shop opens after it; `TestArena._story_told` plays the cleared stinger, the banner "The sky is still" and one line
  saying the game goes on. Shards still fall ("that is only weather"), so later modes make sense, and the bell under the Spire points at the
  [Knellborn](../PLAN-knellborn.md) on Hard.
- **Old saves** past the Sovereign count Aurelle as heard but still get the ending, and its shards, once. Every other chapter pays them nothing.

### Built (step 478): the Aetherworks' story, "The One They Left"
`QuestLog.CHAPTERS`, third row; built as Gloamfen's (below). The owner approved the lines (23 Dec 2026).

| Step | Done when |
|---|---|
| Find Scout Imre at the Field Office | Imre tells you what the founders did here |
| Wake the three power relays | the third is lit (all in one visit: the field forgets them when you leave) |
| Reach the Crucible's blast doors | you touch the waystone and the siege wakes |
| Break the Lockdown | the siege is won |
| Quiet the Crucible | the Crucible is cleared |
| Tell the Shardkeeper about the Crucible | 1000 banked shards, and word of the Skyreach Isles |

- **New to the story here:** the Shardkeeper knew the founders, who said they had left nothing behind; and the Sovereign has now noticed you (region 1's
  closing beat promised it would).
- See it: `render.sh screenshot_camp talk3 out.png` (the longest page).

### Built (step 476): Gloamfen's story, "What the Mere Swallowed"
`QuestLog.CHAPTERS`, second row. The owner approved the lines (23 Dec 2026).

| Step | Done when |
|---|---|
| Take the portal to Gloamfen and find Wren | Wren tells you what became of the village |
| Light the three Bloom Idols | the third is lit and the causeway rises |
| Reach the Hollow's gate | you touch the waystone and the siege wakes |
| Break the blight at the gate | the siege is won |
| Quiet Blightroot Hollow | the Hollow is cleared |
| Tell the Shardkeeper about the Hollow | 600 banked shards, and word of the Aetherworks |

- **Opens** when the Spire is cleared, and leads the goal line as soon as the Shardkeeper has heard about the Spire (step 550). The old mine is an errand (`QuestLog.ERRANDS`): it stays in the log, tagged ANY TIME, and only leads once the story is told.
- **Saves:** `quests_aware` counts the chapters a save knows. One from before a chapter that has cleared its dungeon counts it as heard, nothing paid.
- **Add a chapter:** its steps, road and pages, a row in `CHAPTERS`, its talks in `beat`, its reward in `PAID`, its gate in `GATES`, its scout in `SCOUTS`, a block in `settle`.
- See it: `render.sh screenshot_camp quests2 out.png`.

### Built (step 558): the films of the tools
Winning a region 4 tool used to be a line of text. Now each has a film the first time you win it: the **Starhook** at its altar (22.6 s), the
**Sunlens** when the Solarch falls (27.6 s). `ToolFilm` is the stage, `ToolFilmHook` and `ToolFilmLens` the films, `ToolFilmPlayer` the glass.

![The Starhook and the Sunlens](../screenshots/s558-tool-films.jpg)
- **You won this:** the tool comes to your hand and its name lands (NEW TOOL, STARHOOK). **This is what it is for:** one use a shot, each with the
  button, one word and one line. Hook, chain, pull; light, burn, bounce, reveal, blind. It closes on the button once more (the Sunlens adds the one that swaps tools).
- **You play it:** your form, your coat, your weapon and its own last blow. The button is your own binding on the device in your hands, and goes down as it is pressed.
- **The arm:** every key of a `tool_*` pose says its `off_elbow` (step 559): straight when it carries you or the line, bent when it is cocked or hauling.
- **It cannot lie:** the flight is `Starhook.arc_point`, the light `SunLens.trace`, the dials, mirrors, thornglass and hidden star are the real nodes doing their own work, and
  the marks on the targets are `HookFx.paint_mark` and `AimReticle.sun_mark`. `test_step558.gd` checks every throw is in reach and every beat happens when the score says.
- The world stands still behind it; two presses skip. Never headless, never in a Challenge Run (`TestArena._shows_tool_film`).
- See it: `FORM=magmaul WEAPON=Handcannon tools/sh/tool_film.sh <starhook|sunlens> out.mp4 sheet.png`. After moving a beat: `tools/audio/tool_score.py`.
- **A new tool:** a prop in `ToolProp`, a film beside these two, a row in `ToolFilmPlayer.film_for`, a call of `_show_tool_film` where it is won.

### Built (step 673): the Orrery Citadel opens
Eleven seconds, once a save, when you are back on the Skyreach isles with all three Royal seals: you before the shut gate, the seals tear loose, each wakes its ring
of the orrery, the rings stand up into one dial, its light opens the door, the stair rises out of the clouds and the name lands. `CitadelFilm` is the stage (a `ToolFilm`, so you play it), `CitadelFilmPlayer` the glass.

![Five moments of it](../screenshots/s673-citadel-film.jpg)
- The gate and the orrery are the field's own (`CitadelGate`, `SkyOrrery`), so what you see is what you walk up to.
- `SkyreachField.citadel_ready` asks every half second; `TestArena._open_citadel` answers once you stand on the ground with no menu, cover or other film. The flag is saved as the film starts. Never headless, never in a Challenge Run, never in tools (there the gate just opens).
- Two presses skip. Stills: `render.sh citadel_film out_ 1.4 2.3 5.5 7.2 10`. After moving a beat: `tools/audio/citadel_score.py`. The sound is not yet judged by ear.

### Built (step 586): boss finishers
Fell a boss and a short film (about 9 s) shows your creature ending it, each form in its own way. The killing blow goes white and the film comes up out of it.

| Form | Film | How it outpaces the boss |
|---|---|---|
| Cindrel | Ember Dance (`FinishDance`) | slips two blows, five cuts from five sides, one through the middle; the boss goes up as the blade comes to rest, behind its back |
| Pyrefang | Red Hunt (`FinishHunt`) | runs a ring of fire round it, always behind it, then over the top with three claws; howls |
| Magmaul | Mountainfall (`FinishMountain`) | does not dodge: stops the blow in one hand, knocks the boss off the ground, rides a pillar of rock up past it and comes down |
| Flarelock | Full Battery (`FinishBattery`) | shoots, vaults over its blow shooting, fires four shells straight up and walks away before they land |
| Ashveil | Last Candle (`FinishCandle`) | is smoke where the blows land; binds it in three rings of script, burns it from the top down and shuts its hand: dark |

![The five finishers](../screenshots/s586-boss-finishers.jpg)
- `BossFinish` is the stage: any of the twelve bosses stands in any film, brought to a size that fits (at most 4.4 m tall), with its own roar, two blows and
  collapse (`MOVES`). **A new boss** needs a row there, and in `SUNK` if it comes up out of the ground.
- **You play it:** your coat, and your own weapon if it suits the film (`_arms()`), else that form's classic one.
- **When:** bosses only, never a mini-boss; never headless, never in a Challenge Run, never in a tool (`TestArena._shows_finish`, `tool_films`). The world stands still behind it.
- **Option "Boss finishers"** (`finishers`): Every time, First kill only (of each boss), Off. Two presses skip one; presses in the first 1.3 s don't count, as you are still mashing.
- See it: `BOSS="Klaxon" tools/sh/finish_film.sh magmaul out.mp4 sheet.png`. After moving a beat: `tools/audio/finish_score.py`. Tests: `test_step586.gd`.

### Built (step 550): the road to Gloamfen
Region 1 used to end on "cleared in ..." and a goal line pointing back into the Spire. Now the win points forward:
- **The first look** (`GloamfenGlimpse`, 7.4 s): the return portal after your *first* Spire clear goes dark, then shows the dead tree over the mere, a far croak, a near one
  that shakes the picture, two eyes on the water, and the name. Two presses skip it. The world is paused behind it and you wake in camp with the clear's banner still to read.
  A small set of its own, not the field; never headless and never in a Challenge Run (`TestArena._shows_glimpse`).
- **The camp's portal calls:** it glows in the region's colour until your first trip (`RegionDef.is_new`, `seen_flag`, `new_glow`; `RealmPortal.call_to`), its prompt names the region
  and its row says NEW. Only Gloamfen sets a `seen_flag` so far; another region needs that and a colour.
- See it: `render.sh glimpse_film out_ 1.5 3.4 5.2`. Tests: `test_step550.gd`.

### Built (step 458): region 1's story, "The Drowned Light"
Seven steps in `QuestLog` (`scripts/progression/quest_log.gd`), which holds every word of it. The owner approved the lines (23 Dec 2026).

| Step | Done when |
|---|---|
| Talk to the Shardkeeper | you hear why shards fall |
| Find Scout Tamsin in Saltmere | Tamsin tells you what the Rotbloom is |
| Reach the Drowned Spire's gate | you touch the waystone and the siege wakes |
| Break the Rotbloom at the gate | the siege is won |
| Quiet the Drowned Spire | the Spire is cleared |
| Tell the Shardkeeper it is done | the closing beat: 300 banked shards, word of the old mine, and Gloamfen last |
| Find the old mine under the Spire | you go down into the Lantern Deep |

- **Someone talking** is a menu page with their portrait (`GameMenus.talk`, `MenuScreen.speaker`): one page of text at a time. Leave early and they
  say it again next time. The Shardkeeper's shop opens straight after.
- **The goal line** shows the step after a pinned goal, the First steps and a goal waiting to be claimed (`QuestLog.line`).
- **Nothing blocks:** reaching the gate, the siege or the clear settles the steps before it. The game's own flags drive it; the talks and the gate are `quests_done` flags.
- **Old saves:** one that has cleared the Spire counts the talks as heard (nothing paid) and is sent on to Gloamfen (step 550).
- See it: `render.sh screenshot_camp talk|quests out.png`.

## 7. Goals between runs

### What well-regarded games do
- **Every run counts.** Supergiant's rule for Hades: a player should never feel a run was wasted;
  every return to the hub has something new.
- **A list of small, visible goals with rewards.** Hades' Fated List of Minor Prophecies is an
  achievement list *inside* the game with resource rewards claimed in the hub; some goals are
  hidden until met, and the list grows with progress. Hades II added more ways to set your own
  goals after players made their own.
- **Progress you can see.** Visual progress (cosmetics, the hub changing) motivates about as much
  as stats (the roadmap's engagement research).

### How EvoShard compares
- Between runs there is the forge, the shop, evolution, levels, and one dungeon record (best time
  per dungeon, shown in the HUD). No list of goals, no bestiary, no cosmetic rewards, and the camp
  doesn't change.

### Changes, ranked
| id | Change | Why |
|---|---|---|
| G1 | **A goal list in camp** (a board or a Shardkeeper's ledger): 20–30 small goals for region 1 (defeat each kind, find each secret, clear the Spire on Hard, parry 50 hits, beat the Leviathan without a disk…), some hidden; rewards claimed in camp (shards, disks, cosmetics). | Gives every run a small goal; data-only on top of existing counters. |
| G2 | **A bestiary**: kills per kind, a model viewer, a line of lore unlocked at 1/10/30 kills. | Uses the 11-kind cast and its models; pairs with story. |
| G3 | **Cosmetic rewards**: creature colour variants and camp decorations from G1 and records. | Visible progress (the camp change of C5). |
| G4 | **Records on show**: the dungeon best time and rank on a plaque in camp and on the gate's waystone. | Cheap; makes records a goal. |

**Done when** a camp still shows the goal board with at least one claimable and one hidden entry, and a still of the plaque shows the Spire's best time and rank.

### Built (step 61: G1 and G4)
- **The ledger** is a page of the Shardkeeper's menu ("Ledger of goals", with a count of what can
  be claimed). `Goals` (`scripts/progression/goals.gd`) is the data: 29 goals, each reading one
  existing counter (`PlayerProgress.kills`, the dungeon records, the attuned stones, level):
  a hunt per region 1 kind (10 each), Elites, a Super Elite, both bosses, the crown, the Leviathan
  without a disk, clearing the Spire (Normal, Hard, under 12 minutes), parries (10, 50), secrets
  (one, all four), chests, the waystone, disks used and levels. Five are hidden and show as
  "? ? ?" until met. Rewards (banked shards, sometimes disks) are claimed in camp, once; the
  claimed ids are saved as `goals_claimed`.
- New counters: `kill:<Kind>`, `parry`, `disk_used`, `chest`, `secret:<mark>` (one per wall),
  `crown_broken`, `leviathan_no_disk` (no disk used since walking into the Spire).
- **Records on show**: `Records` ranks the best time S/A/B/C/D (Spire: 7, 10, 14, 20 minutes;
  each harder mode judges against times 25% longer). The camp plaque (north wall, hook `plaque`)
  and a plate on the gate's waystone read "Best 08:32.3 · Rank A · Hard", or "Not cleared yet".
- The bestiary (G2) came later: step 457, [the plan](../PLAN-bestiary.md); its model viewer step 462; region 2's lore step 466, region 3's step 472, region 4's step 475, the Knellborn's and the Lode Warden's step 480.
- The coats (G3) came later: step 468, below.
- **First steps** (step 454): *Reach the Frontier Camp*, *Step through the Realm Portal*, *Beat your first pack* (30 shards each)
  come before the hunts on the goal line, and a done one hands the line to the next (`Goals.FIRST_STEPS`, flags in `quests_done`).
  A save from before them counts all three as done and claimed (`Goals.settle_first_steps`).

### Built (step 467): the job board
Three small repeatable jobs on a board by the foot of the camp stairs (`Jobs` for the rules, `JobBoard` for the slab). The field's **bounty post** is another thing.
- **What it asks:** more of something the game already counts, and only what you have met, beaten or won before: a hunt (2-15 of a kind, by its role),
  Elites, chests, parries, a boss again, a siege again. At most two hunts at once. Kills from before a job went up don't count.
- **Pay** (`Jobs.PAY`): 150 shards for a hunt or a count, 250 for a mini-boss, 400 for a boss or a siege, times 1-4 by the highest mode open. Three
  jobs are about an eighth of a Normal Spire clear, so they sweeten a run and never replace one. Every fifth also pays a targeted chest.
- **No clock:** collect one and the next goes up. Each dungeon clear lets you swap one job.
- **Seen from anywhere:** a finished job's card burns gold with a tick, a message says so in the field, and the Quest log lists the jobs with their counts.
- **First guesses,** not measured: the pay and the hunt sizes.
- See it: `render.sh screenshot_camp jobs|jobboard out.png`.

### Built (step 468: G3, the coats)
Nine colours for your creature (`Coats`), one to start with. Looks only, never stats.
- **How they look:** the fur is white with black markings, so a coat washes the white; markings, eyes and flame stay. One coat fits every form.
- **Earned** from goals: Russet (clear the Spire), Tide (every Spire secret), Moss (the Hollow), Brass (the Crucible), Dusk (the Zenith Sovereign),
  Gold (the Spire on Nightmare). From the job board: Sand (5 jobs), Rose (15). The ledger names the coat in the goal's reward.
- **Worn** from Equipment > Coat, anywhere; the figure beside the list, the title screen and the field all change. A coat whose goal is still hidden shows as "? ? ?".
- What you own is worked out from claimed goals and jobs, so old saves have theirs at once; only the one worn is saved (`coat`).
- The camp decorations are step 470, below.
- See them: `render.sh screenshot_camp coats out.png`, `render.sh coat_sheet out.png` (every coat on every form).

### Built (step 470: G3 and C5, camp decorations)
The camp shows where you have been (`Trophies`).
- **The trophy** by the stairs (`TrophyPlinth`) is any of the 16 bosses and mini-bosses you have beaten: use it to choose. The Leviathan stands there until you
  do. The plinth is empty until the first one falls; the page counts the rest without naming them. Saved as `trophy`.
- **A banner per region** on the north wall once its dungeon is cleared, beside the Spire's: the Hollow (a toadstool, green), the Crucible (a cog, copper),
  the Citadel (a star in its orbit, indigo), and the Lantern Deep once the Lode Warden falls (a lamp, gold). Emblems are drawn in `camp_cloth.gdshader`.
- See them: `render.sh screenshot_camp banners|trophies|trophy:<boss> out.png`.

The siege and the Deep (GDD 19, 20) are the large between-run structure; these are the small
ones that run under everything.

---

## The order (roadmap Phase 1)
Ranked across all areas by first-contact and cost. Each line is about one fresh session.

1. **Combat readability** ✓ (step 48): R1, R2, R3, R4 (R5 as a check). Every fight; small and contained.
2. **The camp, built**: C1, C2, C3, C4 (C5 once there is something to show; its hooks now).
3. **Music and ambience**: M1, M2, M3, M4 (docs/audio first).
4. **Environment kit**: E1, E2, E3, E4 (E5 with the story in Phase 3).
5. **VFX moments**: V1, V2, V3, V4.
6. **Goals between runs, first pass**: G1, G4 (G2 and G3 with Phase 3 and the Leviathan's
   balance done).

Onboarding (O1–O3) stays with the story frame in Phase 3, where the scout and the Shardkeeper
can deliver it; O1 can move up if a playtester gets lost.

## Sources
Combat readability
- [MeinMMO: Diablo 4 avoids absurd damage numbers](https://mein-mmo.de/en/diablo-4-solves-an-annoying-problem-from-its-predecessor-avoids-absurd-damage-numbers,954618)
- [PC Gamer: Path of Exile 2 avoiding Diablo 4's damage numbers](https://pcgamer.com/games/rpg/we-dont-have-to-worry-about-trillions-of-damage-path-of-exile-2-is-trying-to-avoid-diablo-4s-game-breaking-damage-numbers-director-says)
- [Icy Veins: are Diablo 4's damage numbers a visual problem?](https://www.icy-veins.com/d4/news/are-diablo-4s-many-many-damage-numbers-becoming-a-visual-problem)
- [Game Developer: designing for difficulty readability in ARPGs](https://www.gamedeveloper.com/game-platforms/designing-for-difficulty-readability-in-arpgs)
- [Game Developer: enemy attacks and telegraphing](https://gamedeveloper.com/design/enemy-attacks-and-telegraphing)
- [Bugnet: how to design enemy attack telegraphs](https://bugnet.io/blog/how-to-design-enemy-attack-telegraphs)
- [FFXIV wiki: common mechanics and markers](https://ffxiv.consolegameswiki.com/wiki/Common_mechanics_and_markers)
- [Steam: MHW camera distance setting](https://steamcommunity.com/app/582010/discussions/0/1863867970694690269)
- [Game8: Monster Hunter Wilds camera settings](https://game8.co/games/Monster-Hunter-Wilds/archives/500371)
- [Game Developer: squeezing more juice out of your game design](https://gamedeveloper.com/design/squeezing-more-juice-out-of-your-game-design-)
- [Art of Screenshake recreation: breakdown of the effects](https://dkliao.itch.io/the-art-of-screenshake-recreation/devlog/451576/quick-breakdown-of-all-the-effects)

The camp and goals between runs
- [PC Gamer: Early Access helped make Hades a masterpiece](https://www.pcgamer.com/a-journey-through-early-access-helped-make-hades-a-masterpiece)
- [GameDaily: Greg Kasavin on Hades](https://www.gamedaily.biz/?p=588)
- [GamesRadar: Hades 2 director on runs](https://gamesradar.com/games/hades/hades-2-director-challenges-roguelike-convention-if-you-dont-finish-the-run-it-doesnt-mean-that-you-failed)
- [Game Developer: how Supergiant weaves narrative rewards into Hades](https://gamedeveloper.com/design/how-supergiant-weaves-narrative-rewards-into-i-hades-i-cycle-of-perpetual-death)
- [Hades wiki: Fated List of Minor Prophecies](https://hades.fandom.com/wiki/Fated_List_of_Minor_Prophecies/Hades_II)
- [Blizzard: Diablo IV quarterly update, March 2022 (Kyovashad)](https://news.blizzard.com/en-us/article/23788294/diablo-iv-quarterly-updatemarch-2022)
- [Paste: Diablo IV review](https://www.pastemagazine.com/games/diablo-iv/diablo-iv-review)

Environment art
- [Inven Global: Yuya Tokuda, creating a dense open world](https://www.invenglobal.com/articles/6549/creating-a-dense-open-world-a-lecture-from-yuya-tokuda-the-director-for-monster-hunter-world)
- [Siliconera: MHW developers at GDC 2018](https://www.siliconera.com/monster-hunter-world-developers-show-off-prototype-lagiacrus-gdc-2018/)
- [Capcom: Creative Minds, Monster Hunter World](https://www.capcom.co.jp/ir/english/feature/2017_mh_crvoice.html)
- [Game Informer: the Coral Highlands map](https://gameinformer.com/b/features/archive/2017/11/08/the-lowdown-on-monster-hunter-world-s-stunning-coral-highlands-map)

Music and ambience
- [Wikipedia: adaptive music](https://en.wikipedia.org/wiki/Adaptive_music)
- [Berklee Online: adaptive music for games](https://online.berklee.edu/takenote/?p=14985)
- [Bugnet: adaptive music, a beginner's guide](https://bugnet.io/blog/adaptive-music-a-beginners-guide)
- [Game Developer: adaptive music in competitive games](https://gamedeveloper.com/audio/adaptive-music-in-competitive-games)
- [Blizzard: Diablo IV quarterly update, October 2021 (sound design)](https://news.blizzard.com/en-us/article/23731236/diablo-iv-quarterly-updateoctober-2021)
- [PCGamesN: Diablo 4 composer interview](https://www.pcgamesn.com/diablo-4/composer-interview)

VFX
- [Riot: League's VFX style guide](https://nexus.leagueoflegends.com/en-us/2017/10/dev-leagues-vfx-style-guide/)
- [Riot: Clarity in League](https://www.leagueoflegends.com/en-us/news/dev/clarity-in-league/)
- [Riot: behind the scenes of VFX updates](https://www.leagueoflegends.com/en-pl/news/dev/dev-behind-the-scenes-of-vfx-updates/)

Onboarding
- [PC Gamer: how developers build the tutorials you skip](https://www.pcgamer.com/how-developers-build-the-tutorials-you-skip)
- [Game Developer: examining organic tutorials](https://gamedeveloper.com/design/examining-organic-tutorials)
- [Game Developer: teaching game mechanics, a hierarchy of learning](https://www.gamedeveloper.com/design/teaching-game-mechanics-a-hierarchy-of-learning)
- [Game Developer: tutorial design for multi-system games](https://www.gamedeveloper.com/design/tutorial-design-for-multi-system-games)
- [Game Developer: Inside, teaching through level design](https://www.gamedeveloper.com/design/inside-teaching-through-level-design)
