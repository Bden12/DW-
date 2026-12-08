# ShardFall

An original action RPG that pays homage to the classic creature action RPGs of the mid-2000s. You play as a creature, master weapons by using them, evolve permanently, and push through ambush-filled dungeons, with endless difficulty in the endgame.

- **Design doc:** [docs/gdd/](docs/gdd/README.md)
- **Engine:** Godot 4 (GDScript). The vertical slice is in progress.

All names, creatures, places and assets in this project are original.

## Running it
1. Install **Godot 4.3** (standard build, not .NET): https://godotengine.org/download/archive/4.3-stable/
2. Open Godot → **Import** → choose this folder's `project.godot` → **Import & Edit**.
3. Press **F5** (Run Project). You start in the **Frontier Camp** (Disk Shop, Chip Shop, Armory, Arms Dealer, the Shardkeeper, the **Forge** and the **Evolution Shrine**). Head north into the **Drowned Spire**:
   - a path with two patrols, then **Ambush A**, a side room with two chests, **Ambush B** and a **shrine** (heals you and becomes your checkpoint);
   - the **Sluiceguard** mini-boss, which drops the key for the **key door**;
   - a long path with two ambush triggers, **Ambush C** (3 waves, one forced Elite), then the **Spire Leviathan**.

   Ambush rooms seal until every wave is down. Beating the Leviathan opens a return portal that ends the run and records your time. The run clock starts at the entrance; the HUD shows it with your best time, and a rotating minimap fills in as you explore.

   **If you go down** you lose part of your carried shards, then wake 2.5 s later at the shrine if you've used it (unfinished rooms reset), or back at camp (the dungeon resets). A Gate Disk also takes you to camp and ends the run, but not while a room is sealed.

![Spire Leviathan, phase 1, lightning tiles](docs/screenshots/s7-leviathan.png)

**Evolution.** Cindrel evolves permanently into **Pyrefang** (Lv 15, Slash tech 300, clear the Spire) or **Magmaul** (Lv 15, Blunt tech 300, STR 120, clear the Spire in under 12:00; its specialty becomes Blunt). Choosing one closes the other for good. Level, tech, gear and shards carry over. Evolve at the Evolution Shrine in camp, or at the dungeon shrine once you've rested there.

**Prime weapons and the Forge.** Prime weapons are rare drops (0.5%). Your first Leviathan clear always gives a Prime Longblade. At the Forge, feed it spare weapons to raise it +1 to +10 (+6% ATK a level; a Spire Core at +3, +6, +8, +10). At +3, +6 and +10 it unlocks effects, e.g. every 4th swing of a Prime Longblade releases a slash wave.

![The Evolution Shrine page](docs/screenshots/s8-evolve.png)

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
| Attack (hold 0.6 s, release = charge attack) | J, Space, left click | X / □ |
| Cast spell | K | Y / △ |
| Swap spell | U | D-pad right |
| Next weapon (skips ones your tech can't use) | Tab | Back / Select |
| Next relic | G | D-pad up |
| Use a disk | 1 / 2 / 3 / 4 (quick slots) | B (D-pad down picks the slot) |
| Bag & equipment (equip, chips, quick slots, stats) | I | Start |
| Talk / open chest / use shrine or key door | F | A |
| Rotate camera 45° | Q / E | LB / RB |
| Restart (back to camp, new dungeon) | R | n/a |
| Dev: spawn a random enemy as Normal / Rare / Elite / Super Elite | F1 / F2 / F3 / F4 | n/a |

## Tests
```bash
GODOT=/path/to/godot tools/run_tests.sh       # unit tests for every formula and system
GODOT=/path/to/godot tools/simulate.sh        # spawn/drop distributions per mode
godot --headless --path . --script res://tests/smoke_arena.gd   # bot clears the whole dungeon, then checks disks, lightning, KO, traits, the Forge and evolution
xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/screenshot.gd -- out.png ambush|sluice|boss
xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/screenshot_camp.gd -- camp|menu|shop|loot|evolve|forge|forms out.png
```

## Layout
- `docs/gdd/`: game design document
- `scripts/core/tuning.gd`: every balance number in one place
- `scripts/`: stats, combat, progression, loot, creature, items, economy, player, enemies, world, ui
- `tests/`: unit tests and the gameplay smoke test
