# ShardFall – notes for working on this repo

An original Godot 4.4 (GDScript) action RPG that pays homage to the loop of a mid-2000s creature
action RPG without using its IP. Design doc: `docs/gdd/` (start at `docs/gdd/README.md`).
Each rule below is one line; the how-to and the detail live in the skill or GDD page it names.

## Standing design decisions
- **Dungeons** (skill `dungeon`; GDD 09, 14): text maps from `TileLayout` (model: `drowned_spire.gd`);
  themed floor hazards that warn before they hurt (GDD 14); dressed with `DungeonDressing`; 2–4 secret
  walls; built far from the field, entered through a `DungeonDoor` that asks first (`MenuScreen.ask`).
- **Bosses** follow GDD 18: tell → attack → opening its own move creates, a break gauge, a breakable
  part, three phases that change the arena, the dungeon's hazards combined, no padding adds
  (the Spire Leviathan is the template).
- **Regions** (skills `region`, `field-area`): the Frontier Camp is a standalone hub, never loaded with
  a region; its Realm Portal lists `TestArena.REGIONS` (regions only, dungeons are reached on foot).
  Every region has a `FieldArea` between camp and dungeon (GDD 09 Field areas).
- The map uncovers cell by cell (`Minimap.reveal_around`); never reveal areas early.
- **Look**: the camp is an aether-tech outpost (alloy, holo signs, aether-blue light); fields and
  dungeons stay mythic-natural. Red means danger, blue means safe/friendly (`docs/art/README.md`).
  **The lighting look is approved; keep it** (`TestArena._build_environment`, `OUTDOOR_LOOK` /
  `DUNGEON_LOOK`, art README §6): low warm sun, soft shadows, cool sky ambient, ACES, SSAO, light
  haze outdoors, glow only on aether; foliage tints through `srgb_to_linear`. Judge visuals with
  Vulkan, never `opengl3`.
- **Animation** follows art README §7 (skill `creature-animation`): planted feet, keyed actions
  (anticipation → contact → follow-through → recovery), hitstop on the contact frame. Every weapon
  family has its own `MoveSets` and `ModelLibrary.weapon_shape` (skill `weapon-family`).
- **Enemies** (skill `enemy-kind`; GDD 08): every kind has an `EnemyProfiles.DATA` profile and its own
  `EnemyMoves`; specials are telegraphed; travel uses `Enemy._begin_travel`, never a teleport;
  blows take an attack slot.
- **Player feel** (GDD 03 Player feel; `MoveFeel`, `Tuning` "Player feel"): no dodge move or stamina (a passive dodge chance on some
  weapons is intended flavor, e.g. light weapons and the Rapier); models are
  smoothed by hand between physics steps on every version (`VisualSmoother`; the model opts out of native
  interpolation, so turning it off makes the character judder/blur); call `snap_visual()` after
  any teleport; smoothing is `MoveFeel.smooth(k, delta)`, never `lerp(.., k * delta)`.
- **Hitboxes** (GDD 03): hits land where the model is; `tools/hitbox_audit.gd` must print 0 flagged
  after any model or size change. Shots stop at walls; invisible walls over water/chasms carry
  `Projectile.SHOTS_PASS`.
- **Models** are built in Blender from `tools/blender/build_creatures.py` (skill `creature-model`); held weapons from `build_weapons.py` (skill `weapon-family`).
- **Sound** is synthesised, never recorded (skills `sfx`, `sfx-rework`): layered, 5 variants, played
  through `Sfx.play` from the animation moment it belongs to, never on a timer.
- **Title screen** is the main scene (`scenes/title.tscn`, GDD 15); new options go in `GameSettings`
  and `Sfx.ui` (skill `settings-option`).
- **Items, economy and modes** (skills `item-economy`, `difficulty-mode`; GDD 06, 07, 10): numbers in `Tuning`,
  every new save field read with a default, every per-mode array as long as `Enums.Mode`. Tools and tests that need the game load `scenes/test_arena.tscn`.
- **UI** follows GDD 16 (skill `ui-feature`; `UiStyle`, `SignalPalette`, `UiIcon`, `GameMenus.gear_entry`):
  edge-ranked HUD, colour never the only signal, prompts from `PlayerInput.short_name`. Check with `tools/sh/render.sh screenshot_camp <camp|hurt|bag|weapons|shop>`.

## Using the model and the user's usage
- Default model is Sonnet 5.5; Opus is the `advisor`. **Call it only for big or tough decisions**
  (a new system, a hard-to-undo design choice, a bug that survived two real attempts, a risky change
  to saves, balance or the boss/dungeon rules), once per decision, with the question already narrowed
  to the choice. Never for edits, renders, test runs, docs, small fixes or commits.
- **Start every task with the `lean-session` skill** (anchors instead of exploring, `peek.py` for
  renders, `check.sh` for checks) and **`session-sync`** (`tools/sh/branches.sh`: see other sessions'
  work, claim your step, recheck before merging).
- **Fresh session when cheaper**: before a new, self-contained task say so in one line and give a
  short prompt naming the skill; write the `handoff` note when stopping mid-task. Stay only for
  follow-ups that need this conversation's context, or if the user says to.
- Look at few, small images. **Run tests only when they can tell you something** (skill
  `test-scope`): nothing changed → none; docs/text → unit tests; gameplay → one bot run, the one the
  change needs. Run it once and wait for its own completion notice (one watcher).
- **Merge each verified step to `main`** (standing permission): unit tests green and the needed bot
  run passing, fast-forward or merge `main`, push, check the push (skill `verify-and-ship`). A step
  that fails or is half done stays on its branch.
- **Check every branch before reviewing or planning**: work sits on other branches not yet in
  `main` (`tools/sh/branches.sh`, or `git fetch origin` then `git log HEAD..origin/<branch>`).
- Hooks in `.claude/settings.json` keep the cheap defaults (see `.claude/hooks/`); don't work around them.
- **Agents run by other people** follow `CONTRIBUTING-AGENTS.md`: same rules and the same permission to merge
  verified steps to `main`; branch claims are how both sides see each other.

## Skills (`.claude/skills/`; helper scripts in `tools/sh/`)
`setup`, `creature-model`, `creature-animation`, `enemy-kind`, `weapon-family`, `dungeon`,
`field-area`, `region`, `sfx`, `sfx-rework`, `benchmark`, `trailer`, `verify-and-ship`, `lean-session`,
`test-scope`, `session-sync`, `balance-pass`, `handoff`, `research`, `ui-feature`, `settings-option`,
`item-economy`, `difficulty-mode`, `playtest-round`, `docs-sync`. Scripts: `setup.sh`, `env.sh` (source it:
`$GODOT`, `$BPY`), `check.sh`, `render.sh`, `branches.sh`, `peek.py`, `bench.sh`, `trailer.sh`,
`import.sh`, `rebuild_models.sh`, `glb_tris.py`, `shrink_pngs.py`. When a process changes or teaches a
lesson, update its skill.

## Checks
- Fresh container: `tools/sh/setup.sh`, then `. tools/sh/env.sh`.
- Unit tests: `tools/sh/check.sh`. Bot runs only when the change needs them ("Parameter m is null"
  is noise): `--smoke` for gameplay/menus (camp, field); `--spire` while iterating on Spire rooms,
  waves, hazards, bosses, enemy stats; `--full` for dungeon, boss, hazard, forge, evolution, save or
  Hard changes; docs/text/tests/tools: unit tests alone. Ladder: skill `test-scope`.
- Balance pass: skill `balance-pass` (`tools/balance_run.gd`, `tools/balance_report.py`; targets in
  GDD 09 Balance pass).
- Screenshots: `tools/sh/render.sh screenshot_field vista out.png` (about a minute; one or two at
  a time, they use a lot of memory), Vulkan only. Performance: `tools/sh/bench.sh` against
  `docs/perf/README.md` (only counts are meaningful in this container, not fps).
