# ShardFall

An original action RPG that pays homage to the classic creature action RPGs of the mid-2000s. You play as a creature, master weapons by using them, evolve permanently, and push through ambush-filled dungeons, with endless difficulty in the endgame.

- **Design doc:** [docs/gdd/](docs/gdd/README.md)
- **Engine:** Godot 4 (GDScript). The vertical slice (steps 1–15) is playable end to end.
- **Art direction and creature design sheets:** [docs/art/](docs/art/README.md)

All names, creatures, places and assets in this project are original.

## Running it
1. Install **Godot 4.3** (standard build, not .NET): https://godotengine.org/download/archive/4.3-stable/
2. Open Godot → **Import** → choose this folder's `project.godot` → **Import & Edit**.
3. Press **F5** (Run Project). You start in the **Frontier Camp** (Disk Shop, Chip Shop, Armory, Arms Dealer, the Shardkeeper, the **Forge**, the **Evolution Shrine** and the **Mode Stone**). Head north across **Saltmere Flats** (step 15), the open country between camp and the dungeon: a valley of sculpted hills (225 × 200 m) that winds back and forth, so you walk it in order along a dirt track: two chasms crossed on old trestle bridges, a reedy marsh, a river with one bridge at the far east, a lake, and a pass where Stormwings drop off the cliffs. Six packs of enemies roam the meadows (they wake together when you get close), with four chests, five **aether blooms** to harvest for shards and **Scout Tamsin** by the camp gate. **Field events** change every trip (step 17): three of four spots roll a shard meteor, a lost traveller with gifts, an Elite-led pack or a rockslide ambush. At the far end stand the Spire's gate towers and a **waystone**: touch it once, and from then on the waystone in camp takes you straight there (and back). Then go through the gate into the **Drowned Spire**, a flooded labyrinth of about 155 × 195 m:
   - a winding entrance path with patrols leads to **Ambush A**, where it branches: west to a **chest room**, east past a path ambush to **Ambush B**, a side ambush room and the **lever room**, and north to the **floodgate**, which stays barred until you pull that lever;
   - past the floodgate is the **shrine hub** (heals you and becomes your checkpoint). West of it the **Sluiceguard** mini-boss drops the **Spire Key**, with a treasure room behind it;
   - the **key door** north of the hub opens a long winding path with two more ambush triggers, then **Ambush C** (3 waves, one forced Elite). A **shortcut lever** there opens a gate straight back down to the hub, and a **second shrine** waits before the **Spire Leviathan**.

   **Watch the floor.** Shock panels flicker amber, then go live and zap you; cross while they're dark. Geyser vents show a red circle, then erupt and throw you clear. Mire slows you to half speed.

   Ambush rooms seal until every wave is down. Beating the Leviathan opens a return portal that ends the run and records your time. The run clock starts at the entrance; the HUD shows it with your best time. The map uncovers cell by cell as you explore, and **M** opens the full map.

   **Secrets.** Some walls are hollow: look for faint blue cracks, and strike them three times. Behind them are a treasure nook, the **Trial of Sparks** (a shock-panel floor with a prize at the end) and the **Trial of the Tide** (clear the waves within 50 s for a rich chest).

   **If you go down** you lose part of your carried shards, then wake 2.5 s later at the last shrine you rested at (unfinished rooms reset), or back at camp if you haven't rested yet (the dungeon resets). A Gate Disk also takes you to camp and ends the run, but not while a room is sealed.

![Saltmere Flats from above](docs/screenshots/s15-aerial.png)

![The Spire's gate at the north end of Saltmere Flats](docs/screenshots/s15-gate.png)

![A trestle bridge over a chasm in Saltmere Flats](docs/screenshots/s17-chasm.png)

![A field event: a shard meteor comes down](docs/screenshots/s17-meteor.png)

![Animation (step 18): walk, run, stop, the combo, a flinch and a fall](docs/art/anim/cindrel_reel.gif)

![The Drowned Spire from above](docs/screenshots/s13-overview.png)

![Ambush B](docs/screenshots/s13-ambush.png)

![Spire Leviathan, phase 1, lightning tiles](docs/screenshots/s7-leviathan.png)

**Evolution.** Cindrel evolves permanently into **Pyrefang** (Lv 15, Slash tech 300, clear the Spire) or **Magmaul** (Lv 15, Blunt tech 300, STR 120, clear the Spire in under 20:00; its specialty becomes Blunt). Choosing one closes the other for good. Level, tech, gear and shards carry over. Evolve at the Evolution Shrine in camp, or at the dungeon shrine once you've rested there.

**Prime weapons and the Forge.** Prime weapons are rare drops (0.5%). Your first Leviathan clear always gives a Prime Longblade. At the Forge, feed it spare weapons to raise it +1 to +10 (+6% ATK a level; a Spire Core at +3, +6, +8, +10). At +3, +6 and +10 it unlocks effects, e.g. every 4th swing of a Prime Longblade releases a slash wave.

![The Evolution Shrine page](docs/screenshots/s8-evolve.png)

**Hard mode.** Beating the Leviathan on Normal unlocks Hard at the Mode Stone. Enemies move up to Lv 16–30, every wave gets an extra enemy, Elites and Rares are more common, and drops are better. The shops start selling Beta chips and Gamma gear. On Hard, one wall of the chest room is cracked: hit it three times with a melee weapon to open a hidden room of Elites with two rich chests.

**Saving.** The game saves by itself whenever you're back in camp, close a menu in camp, rest at a shrine or change mode, and it loads your save on start. You can also save from the bag (I), or start a new game there. A run in progress isn't saved: loading puts you in camp.

![The hidden Elite room on Hard](docs/screenshots/s9-hidden.png)

**Creature models.** Every creature has a stand-in model built from primitive parts, animated in code: idle and walk, swing, wind-up, cast, flinch and special poses, and a glowing aether core in its element's colour. Your equipped weapon shows in your creature's hand. When a real model is dropped in at `art/models/<id>.glb`, it replaces the stand-in with no code changes; see the import contract in [docs/art](docs/art/README.md#5-import-contract-replacing-a-stand-in-with-a-real-model).

![Every creature at true scale](docs/art/sheets/lineup.png)

**Enemies in the slice**
| Enemy | Role | Special (telegraphed, unblockable) |
|---|---|---|
| Gristlehop | melee rusher | ground slam (red circle) |
| Rustcarapace | melee tank | ground slam (red circle) |
| Mirebulb | caster, water bolts | three bursting bulbs (red circles at your feet) |
| Stormwing | ranged flyer, thunder bolts | dash strike (red line) |
| Hexlantern | support, shade bolts | ward (blue ring): gives nearby enemies a barrier |
| **Sluiceguard** (mini-boss) | melee | rotates a charge (line), floodgate (big circle) and 4 water jets (cross / X) |
| **Spire Leviathan** (boss) | coiled round the obelisk | P1 tail sweep (cone), water jet (line), 3 slams that follow you · P2 (60%) lightning grid: only the blue tiles are safe · P3 (25%) alternating lane jets and Stormwing adds |

Elites roll 1 trait and Super Elites roll 2: Shielded, Volatile, Hasted, Vampiric, Frenzied, Warded. Super Elites also call in adds at half HP.

**Controls**
| Action | Keyboard / mouse | Gamepad |
|---|---|---|
| Move | WASD / arrows | Left stick |
| Attack (hold 0.6 s, release = charge attack) | J, left click | X / □ |
| Jump | Space | L3 (stick click) |
| Block (hold: shield; press as a hit lands: parry) | Shift, right click | R1 / RB or R2 / RT |
| Cast spell | K | Y / △ |
| Swap spell | U | L1 / LB or D-pad right |
| Next weapon (skips ones your tech can't use) | Tab | L2 / LT or D-pad left |
| Next relic | G | D-pad up |
| Use a disk | 1 / 2 / 3 / 4 (quick slots) | B (D-pad down picks the slot) |
| Bag & equipment (equip, chips, quick slots, stats) | I | Start |
| Talk / open chest / use shrine or key door | F | A |
| Turn camera | Q / E (45° steps) | Right stick (smooth) |
| Full map | M | Select / Create |
| Reload the last save | R | n/a |

Every binding can be changed: **Options > Controls** on the title screen (keyboard, mouse and gamepad; a button already in use swaps). Choices are kept in `user://controls.cfg`. PlayStation pads show Cross / Circle / Square / Triangle in menus and prompts. **Options > Controls > Gamepad layout** switches between a PlayStation layout (R1/R2 guard, L1 swap spell) and an Xbox layout (LB/LT guard, RT strike, RB swap spell); a first run picks the one that matches your pad, and every button can still be rebound.
| Dev: spawn a random enemy as Normal / Rare / Elite / Super Elite | F1 / F2 / F3 / F4 | n/a |

## Tests
```bash
GODOT=/path/to/godot tools/run_tests.sh       # unit tests for every formula and system
GODOT=/path/to/godot tools/simulate.sh        # spawn/drop distributions per mode
godot --headless --path . --script res://tests/smoke_arena.gd   # bot crosses Saltmere Flats, paths through the whole labyrinth, then checks disks, lightning, floor hazards, KO, traits, the Forge, evolution, saving and Hard
# Screenshots: opengl3 works anywhere; for the real look (SSAO, ACES) use --rendering-driver vulkan
# (headless Linux: install mesa-vulkan-drivers and set VK_ICD_FILENAMES to lvp_icd.json).
xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/screenshot.gd -- out.png ambush|sluice|boss|wall|hidden|map|maze|shock|poison|secret|sparks|trial|fog
xvfb-run godot --path . --rendering-driver opengl3 --resolution 1000x1200 --script res://tools/dungeon_overview.gd -- out.png [normal|hard]   # the whole Spire from above
xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/screenshot_field.gd -- meadow|bridge|pass|gate|bloom|scout|vista|chasm|meteor|elite|traveler|combat|aerial|map|fullmap out.png
xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/screenshot_camp.gd -- camp|menu|shop|loot|evolve|forge|forms|modes out.png
xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/model_sheet.gd -- res://docs/art/sheets [id ...]   # creature design-sheet renders
xvfb-run godot --path . --rendering-driver vulkan --script res://tools/anim_sheet.gd -- res://docs/art/anim [id ...]   # animation filmstrips (or: <dir> reel <id> for GIF frames)
xvfb-run godot --path . --rendering-driver vulkan --script res://tools/anim_sheet.gd -- res://docs/art/anim moves   # weapon move-set filmstrips
godot --headless --path . --script res://tools/export_sfx.gd                # sound previews → docs/audio/*.wav
```

## Layout
- `docs/gdd/`: game design document
- `docs/art/`: art direction, creature design sheets and their renders
- `scripts/visuals/`: creature models (stand-in recipes, procedural animation, glTF override)
- `scripts/audio/`: synthesised sound effects and the voice pool ([docs/audio](docs/audio/README.md))
- `scripts/core/tuning.gd`: every balance number in one place
- `scripts/`: stats, combat, progression, loot, creature, items, economy, player, enemies, world, ui
- `tests/`: unit tests and the gameplay smoke test
