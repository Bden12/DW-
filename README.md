# ShardFall

An original action RPG that pays homage to the classic creature action RPGs of the mid-2000s. You play as a creature, master weapons by using them, evolve permanently, and push through ambush-filled dungeons, with endless difficulty in the endgame.

- **Design doc:** [docs/gdd/](docs/gdd/README.md)
- **Engine:** Godot 4 (GDScript). The vertical slice is in progress.

All names, creatures, places and assets in this project are original.

## Running it
1. Install **Godot 4.3** (standard build, not .NET): https://godotengine.org/download/archive/4.3-stable/
2. Open Godot → **Import** → choose this folder's `project.godot` → **Import & Edit**.
3. Press **F5** (Run Project). The current build opens a gray-box test arena.

**Controls:** WASD / left stick to move · J, Space, left click or X/□ to attack · Q/E or shoulder buttons to rotate the camera · R to restart.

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
