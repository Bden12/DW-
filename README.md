# ShardFall

An original action RPG that pays homage to the classic creature action RPGs of the mid-2000s. You play as a creature, master weapons by using them, evolve permanently, and push through ambush-filled dungeons, with endless difficulty in the endgame.

- **Design doc:** [docs/gdd/](docs/gdd/README.md)
- **Engine:** Godot 4 (GDScript). The vertical slice is in progress.

All names, creatures, places and assets in this project are original.

## Running it
1. Install **Godot 4.3** (standard build, not .NET): https://godotengine.org/download/archive/4.3-stable/
2. Open Godot → **Import** → choose this folder's `project.godot` → **Import & Edit**.
3. Press **F5** (Run Project). The current build opens a gray-box test arena.

**Controls**
| Action | Keyboard / mouse | Gamepad |
|---|---|---|
| Move | WASD / arrows | Left stick |
| Attack (hold 0.6 s, release = charge attack) | J, Space, left click | X / □ |
| Cast spell | K | Y / △ |
| Swap spell | U | D-pad right |
| Next weapon (skips ones your tech can't use) | Tab | Back / Select |
| Next relic | G | D-pad up |
| Rotate camera 45° | Q / E | LB / RB |
| Restart arena | R | n/a |

## Tests
```bash
GODOT=/path/to/godot tools/run_tests.sh       # unit tests for every formula and system
GODOT=/path/to/godot tools/simulate.sh        # spawn/drop distributions per mode
godot --headless --path . --script res://tests/smoke_arena.gd   # bot plays the arena
```

## Layout
- `docs/gdd/`: game design document
- `scripts/core/tuning.gd`: every balance number in one place
- `scripts/`: stats, combat, progression, loot, creature, items, economy, player, enemies, world, ui
- `tests/`: unit tests and the gameplay smoke test
