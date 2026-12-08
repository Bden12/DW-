# ShardFall

An original action RPG that pays homage to the classic creature action RPGs of the mid-2000s. You play as a creature, master weapons by using them, evolve permanently, and push through ambush-filled dungeons, with endless difficulty in the endgame.

- **Design doc:** [docs/gdd/](docs/gdd/README.md)
- **Engine:** Godot 4 (GDScript). The vertical slice is in progress.

All names, creatures, places and assets in this project are original.

## Running it
1. Install **Godot 4.3** (standard build, not .NET): https://godotengine.org/download/archive/4.3-stable/
2. Open Godot → **Import** → choose this folder's `project.godot` → **Import & Edit**.
3. Press **F5** (Run Project). The current build opens a gray-box map: the **Frontier Camp** (Disk Shop, Chip Shop, Armory, Arms Dealer and the Shardkeeper), then Room A (2 waves), then Room B (3 waves and a guaranteed Elite). Step into a room and the gates seal until every wave is down. Enemies drop shards, gold and items you pick up from the floor.

**Enemies in the slice**
| Enemy | Role | Special (telegraphed, unblockable) |
|---|---|---|
| Gristlehop | melee rusher | ground slam (red circle) |
| Rustcarapace | melee tank | ground slam (red circle) |
| Mirebulb | caster, water bolts | three bursting bulbs (red circles at your feet) |
| Stormwing | ranged flyer, thunder bolts | dash strike (red line) |
| Hexlantern | support, shade bolts | ward (blue ring): gives nearby enemies a barrier |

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
| Talk to a stall | F | A |
| Rotate camera 45° | Q / E | LB / RB |
| Restart arena | R | n/a |
| Dev: spawn a random enemy as Normal / Rare / Elite / Super Elite | F1 / F2 / F3 / F4 | n/a |

## Tests
```bash
GODOT=/path/to/godot tools/run_tests.sh       # unit tests for every formula and system
GODOT=/path/to/godot tools/simulate.sh        # spawn/drop distributions per mode
godot --headless --path . --script res://tests/smoke_arena.gd   # bot fights through both rooms
xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/screenshot.gd -- out.png
xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/screenshot_camp.gd -- camp|menu|shop|loot out.png
```

## Layout
- `docs/gdd/`: game design document
- `scripts/core/tuning.gd`: every balance number in one place
- `scripts/`: stats, combat, progression, loot, creature, items, economy, player, enemies, world, ui
- `tests/`: unit tests and the gameplay smoke test
