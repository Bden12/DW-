# 14 · Floor hazards & dungeon themes

In the homage's dungeons the floor fights you too: electric tiles and other traps mean a corridor is something you time and read, not just walk down. **Every dungeon gets floor hazards that match its theme.** This page lists the shared rules, the hazards that are built, and the themed sets planned for future dungeons.

The code lives in `scripts/world/floor_hazard.gd` (`FloorHazard`). A new hazard is a new `Kind` with its own update and visual. It's placed by a marker character on the dungeon's text map (see [09](09-world-dungeons.md)), or from code for hazards inside rooms.

## Rules every hazard follows
1. **Readable before it hurts.** Every damaging hazard warns first: a flicker, a red telegraph circle, a hiss. No hazard ever hits without its warning. Red means danger (see [docs/art](../art/README.md)).
2. **Out-step it, don't out-tank it.** Damage is a **share of max HP**, so hazards stay relevant at every level. Defense and Spirit don't reduce it. The **matching elemental resistance** does, which gives armor and chips with resistances a real job in themed dungeons.
3. **Players only.** Enemies ignore hazards. That makes "fight on the safe ground" a decision, and stops enemies from being lured onto traps for free kills. A later "lure" variant could change this deliberately.
4. **Teach, then combine.** A hazard's first appearance in a dungeon sits on a quiet corridor where you can watch it cycle. Later it overlaps a path ambush, sits in an ambush room, or covers the way to a lever.
5. **Three to four per dungeon.** Use one signature hazard (shown off most), one or two supporting ones, and optionally one shared hazard from another theme. That keeps each dungeon's floor recognisable.
6. **On the map.** Hazards show on the minimap and full map as outlined tiles in their own colour, so they read as ground, not items.
7. **Difficulty (step 26).** On Hard and above: the dead windows are 20% shorter (a shock panel's dead time, a vent's quiet time between bursts, a spore trap's re-arm), every hit takes a 50% bigger share of max HP, and more hazard cells are placed (map markers that only exist on Hard, like the cracked wall). Overload multiplies the share again by its damage scaling. **Warnings never get shorter**, so rule 1 holds on every mode. In code: `FloorHazard.dead_mult` / `share_mult` (`HARD_DEAD_MULT`, `HARD_SHARE_MULT`), and a hazard is told its dungeon's mode by `FloorHazard.make`.

## Building blocks
Most hazards are one of a few patterns with a theme painted on. New ones should reuse these:

| Pattern | How it behaves | Built as |
|---|---|---|
| **Cycling tile** | dead → warning → live on a timer, with a phase offset per group so the danger moves in waves | Shock panel |
| **Erupting point** | a red circle fills on a timer, then a burst (damage, push) | Geyser vent |
| **Pressure trap** | idle until stepped on → warning → effect → spent → re-arms | Spore trap |
| **Zone** | always on while you stand in it: a slow, a drain, a status | Mire |
| *Line sweep* (planned) | a telegraphed line across a corridor fires on a timer: jets, rolling boulders | uses `AttackTelegraph.line` |
| *Falling* (planned) | a circle under a ceiling feature, then something drops | `AttackTelegraph.circle`, no timer pattern |

## Built
| Hazard | Theme / element | Pattern | Effect | Where |
|---|---|---|---|---|
| **Shock panel** | Flooded ruin · Thunder | cycling tile (2.0 s dead, 0.8 s amber flicker, 1.6 s live) | 6% max HP every 0.5 s while live | Drowned Spire |
| **Geyser vent** | Flooded ruin · Water | erupting point (3.2 s cycle, 1.0 s warning, 1.8 m) | 10% max HP and a throw of about 3 m | Drowned Spire |
| **Mire** | Flooded ruin / swamp | zone | half speed | Drowned Spire |
| **Spore trap** | Swamp · Dark | pressure trap (0.6 s hiss, 3 s cloud of 2.5 m, re-arms after 4 s) | **Poison**: 2.5% max HP a second for 6 s (15% if you step straight out). Staying in the cloud keeps refreshing it, and it keeps ticking after you leave | built and tested, **not placed yet**: waiting for a swamp dungeon |

![A spore trap's cloud, just after it burst](../screenshots/s12-poison.png)

## Planned themed sets (for future dungeons)
Each set is a signature hazard plus supporting ones. Items marked **(new status)** need a status effect that `Enums.Status` names but the game doesn't apply yet; build the status when the dungeon is built.

### Swamp / toxic (Dark) — e.g. a rotting mangrove maze
- **Spore trap** *(signature, built)*: pressure trap that poisons.
- **Toxic pool**: a zone like mire, but it also poisons while you stand in it (a weaker, refreshing DoT). Slower than walking around, faster than the long way.
- **Grasping roots** (new status: Bind): a pressure trap that roots you in place for 1.5 s after a warning rustle. Nasty under an ambush, so keep them out of ambush rooms on Normal.

### Volcanic (Fire) — e.g. a magma foundry
- **Lava cracks** *(signature)*: a cycling tile that glows orange, then flares. It burns while live and leaves **Burn** (DoT) on you.
- **Flame jets**: a line sweep across a corridor on a timer. Run through in the gap.
- **Crumbling floor**: a pressure trap that cracks when stepped on and falls 1.5 s later. If you're on it, you drop back to the tile you entered from and take 8%. Gone for the rest of the run, so the way you came can close behind you.

### Frozen (Water / ice) — e.g. a glacier vault
- **Ice sheet** *(signature)*: a zone where you slide. Your movement keeps momentum and turns slowly. A geyser's throw plus ice sends you far.
- **Icicle drop**: falling. A circle appears under ceiling icicles, then they drop. It hurts and leaves **Chill** (new status: slower attacks).
- **Frost vent**: an erupting point that chills instead of throwing.

### Crypt (Dark) — e.g. a sunken catacomb
- **Cursed sigil** *(signature)*: a cycling tile that drains MP instead of HP while live, which keeps spellcasters honest.
- **Spike plate**: a pressure trap with a short click, then spikes. Physical damage, the one hazard Defense does reduce, as the exception that teaches the rule.
- **Gloom tile** (new status: Blind): a zone that shrinks your camera's view and hides the minimap while you're in it.

### Ruins / earth (Ground) — e.g. a collapsing temple
- **Rolling boulder** *(signature)*: a line sweep down a long corridor, with alcoves to step into. The boulder crushes any enemies in its path too (the planned "lure" exception to rule 3).
- **Sand sink**: a zone that slows you and pulls you toward its centre.
- **Dart wall**: a line sweep fired from the side walls when you cross a tripwire marker.

### Sky / storm (Thunder) — e.g. an airship graveyard
- **Lightning rod** *(signature)*: an erupting point that strikes the nearest player within 6 m when it fires. Stand away from it, or bait it and then step out.
- **Wind gust**: a zone that pushes you sideways along a lane, toward edges (or a long fall, which counts as a knock-out with a short respawn).
- **Shock panels** (shared from the Spire).

## Checklist for a new dungeon
1. Pick the theme and its set above (or design a new set using the building blocks and rules).
2. Add marker characters to the dungeon's `MAP` for corridor hazards. They must be corridor floor, not room letters.
3. Place in-room hazards from code: away from doors and from where enemies spawn.
4. Group touching cycling tiles so they share a phase; stagger the groups.
5. Add map colours to `Minimap.KIND_COLORS` and `HAZARD_KINDS`.
6. Unit-test the new kinds, and add a smoke phase that checks each one does its thing.
7. Update the dungeon's section in [09](09-world-dungeons.md) with the hazard table and a screenshot.
