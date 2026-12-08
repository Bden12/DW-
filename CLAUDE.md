# ShardFall – notes for working on this repo

An original Godot 4.3 (GDScript) action RPG that pays homage to the loop of a mid-2000s creature
action RPG without using its IP. The design doc is `docs/gdd/` (start at `docs/gdd/README.md`).

## Standing design decisions
- **Every dungeon has floor hazards that fit its theme.** Pick a set from
  `docs/gdd/14-hazards.md` (shock panels, geysers and mire are in the Drowned Spire; the poison
  spore trap is built and waiting for a swamp dungeon; volcanic, frozen, crypt, ruins and sky sets
  are planned), follow its rules (warn before hurting, share of max HP cut by the matching
  resistance, players only, teach then combine) and its new-dungeon checklist.
- Dungeons are text maps built by `TileLayout` (see `scripts/world/drowned_spire.gd`).
- **Every dungeon is dressed** with `DungeonDressing` and its own theme dictionary (see
  `DrownedSpire.DRESSING`): no collision in dressing, props keep clear of objectives and hazards.
- **Every dungeon has secrets**: 2–4 secret walls (passage letter + room letter on the text map,
  paired in the dungeon's `SECRETS`) leading to hidden treasure or challenges (hazard or timed
  trials); the first near the start. Roofed over and off the map until found (GDD 09, Secrets).
- **Every region has a field area** between camp and its dungeons, built with `FieldArea` from a
  text map (see `scripts/world/saltmere_flats.gd`, GDD 09 Field areas), in the homage's style: a
  valley between sculpted hills (one smooth heightfield, never blocks; low lips toward the camera,
  tall rock behind; rounded shores), a track to follow,
  something to cross, roaming packs that wake together, a drop-in ambush, chests, aether blooms,
  an NPC, and the dungeon's gate as a landmark with a waystone for fast travel once reached.
- The map uncovers cell by cell as you explore (`Minimap.reveal_around`); never reveal areas early.
- Colours: red means danger, blue means safe/friendly (`docs/art/README.md`).

## Checks
- Unit tests: `godot --headless --path . --script res://tests/run_tests.gd`
- Full bot run: `godot --headless --path . --script res://tests/smoke_arena.gd` (a few minutes)
