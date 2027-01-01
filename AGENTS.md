# EvoShard – notes for working on this repo

An original Godot 4.4 (GDScript) action RPG that pays homage to the loop of a mid-2000s creature
action RPG without using its IP. Design doc: `docs/gdd/` (start at `docs/gdd/README.md`).
Each rule below is one line; the how-to and the detail live in the skill or GDD page it names.
This file is read by every agent (Claude Code through `CLAUDE.md`, Codex, others); keep it tool-neutral.

## Standing design decisions
- **The owner's latest words win** (step 712): a request ("harder", "25% more") replaces every older number, cap, target, test or plan default in its way, whoever wrote it. Change those in the same step and name them.
  A missed goal is told to the owner and stays open; never reset the target to the result. Clear warnings and blows you can answer stay, unless the request is about them.
  **No number of deaths or tries is a target**: falls are measured to find faults, never to call a fight hard enough or to undo a harder one.
- **Dungeons** (skill `dungeon`; GDD 09, 14): text maps from `TileLayout` (model: `drowned_spire.gd`);
  themed floor hazards that warn before they hurt (GDD 14); dressed with `DungeonDressing`; 2–4 secret
  walls; built far from the field, entered through a `DungeonDoor` that asks first (`MenuScreen.ask`).
- **Second floors** (Hard and up; GDD 09 "Second floors", `docs/PLAN-knellborn.md`): `UnderFloor` + a `Knellborn`, reached by the stair the upper boss leaves; `RegionDef.lower`, never in `dungeons`.
- **Bosses** follow GDD 18: tell → attack → opening its own move creates, a break gauge, a breakable
  part, three phases that change the arena, the dungeon's hazards combined, no padding adds (the Royals' guards, the Sovereign's phase 1 warband and Patient Nine's two Elite gates are the owner's exceptions; the Lode Warden's light bearers carry the light)
  (the Spire Leviathan is the template). The room's own hazards run from phase 1 and through openings, half pace in a topple (GDD 18 "The boss arena standard"; on trial on Klaxon and Vesper).
- **Regions** (skills `region`, `field-area`): the Frontier Camp is a standalone hub, never loaded with
  a region; its Realm Portal lists the `RegionDef`s (`TestArena.regions()`; regions only, dungeons are reached on foot).
  Every region has a `FieldArea` between camp and dungeon (GDD 09 Field areas).
- The map uncovers cell by cell (`Minimap.reveal_around`); never reveal areas early.
- **Look**: the camp is an aether-tech outpost (alloy, holo signs, aether-blue light); fields and
  dungeons stay mythic-natural, except region 3's lab (decayed, overgrown tech; palette in `docs/PLAN-region3.md`). Red means danger, blue means safe/friendly (`docs/art/README.md`).
  **The lighting look is approved; keep it** (`TestArena._build_environment`, `OUTDOOR_LOOK` /
  `DUNGEON_LOOK`, art README §6): low warm sun, soft shadows, cool sky ambient, ACES, SSAO, light
  haze outdoors, glow only on aether; foliage tints through `srgb_to_linear`. Region 4 alone is lit by night
  (owner's pick, step 349: `RegionDef.look` `"night"` → `WorldLook.NIGHT_*`, a silver moon at the sun's angle), as is the opening's Firstlight Dell until its dawn (step 448, approved). Judge visuals with
  Vulkan, never `opengl3`.
- **Animation** follows art README §7 (skill `creature-animation`): planted feet, keyed actions
  (anticipation → contact → follow-through → recovery), hitstop on the contact frame. Every weapon
  family has its own `MoveSets` and `ModelLibrary.weapon_shape` (skill `weapon-family`).
- **Enemies** (skill `enemy-kind`; GDD 08): every kind has an `EnemyProfiles.DATA` profile and its own
  `EnemyMoves`; specials are telegraphed; travel uses `Enemy._begin_travel`, never a teleport;
  blows take an attack slot.
- **Player feel** (GDD 03 Player feel; `MoveFeel`, `Tuning` "Player feel"): no dodge move or stamina (a passive dodge chance on some
  weapons is intended flavor, e.g. light weapons and the Rapier); models are drawn between physics steps by
  `DrawnFrame`: hang whatever is animated on a body there too (`body.drawn().add_child(fx)`). Physics interpolation is
  off in the world unless a node moved in `_physics_process` turns it on (step 389); call `snap_visual()` after
  any teleport; smoothing is `MoveFeel.smooth(k, delta)`, never `lerp(.., k * delta)`.
- **Dice and clock** (step 598): gameplay code rolls with `Sim.dice()` / `Sim.reseed(rng)` / `Sim.roll()` / `Sim.share()` / `Sim.between()` and it and effects tell time with `Sim.ms()`, never `randomize()`, `Time.get_ticks_msec()` or an instance id as a seed, so a seeded bot run repeats exactly.
- **Hitboxes** (GDD 03): hits land where the model is; `tools/hitbox_audit.gd` must print 0 flagged
  after any model or size change. Shots stop at walls; invisible walls over water/chasms carry
  `Projectile.SHOTS_PASS`.
- **Models** are built in Blender from `tools/blender/build_creatures.py` (skill `creature-model`); people (keepers, scouts) are skinned, from `build_people.py`, and move by `PersonModel`/`PersonMoves` (same skill, "People"); held weapons from `build_weapons.py` (skill `weapon-family`); armor from `build_armor_*.py` (`docs/art/armor.md`).
- **Sound** (skills `sfx`, `sfx-rework`): synthesised, or layered from CC0 recordings (step 412; only CC0, each listed in
  `docs/audio/README.md` §1h, raw files never in the repo); layered, 5 variants, played
  through `Sfx.play` from the animation moment it belongs to, never on a timer.
- **Title screen** (`scenes/title.tscn`, GDD 15) comes after the loading screen, the main scene (`scenes/boot.tscn`); left alone it plays short films (`TitleFilm`, step 551); new options go in `GameSettings`
  and `Sfx.ui` (skill `settings-option`).
- **Builds** (GDD 22; skills `item-economy`, `ui-feature`): every piece (chip, perk, trait, relic, tree node,
  Prime option, gear spell) speaks the shared trigger/status language of `BuildEvents`; stats are % shares,
  not flat; prices and rates live in `Tuning` per GDD 22 "Economy targets".
- **Items, economy and modes** (skills `item-economy`, `difficulty-mode`; GDD 06, 07, 10): numbers in `Tuning`,
  every new save field read with a default, every per-mode array as long as `Enums.Mode`. Tools and tests that need the game load `scenes/test_arena.tscn`.
- **UI** follows GDD 16 (skill `ui-feature`; `UiStyle`, `SignalPalette`, `UiIcon`, `GameMenus.gear_entry`):
  edge-ranked HUD, colour never the only signal, prompts from `PlayerInput.short_name`; after any UI or settings change menus must still fit and scroll (skill `menu-fit`). Check with `tools/sh/render.sh screenshot_camp <camp|hurt|bag|weapons|shop>`.

## Working here (every agent)
- **Start every task with the `lean-session` skill** (anchors instead of exploring, `peek.py` for
  renders, `check.sh` for checks) and **`session-sync`** (`tools/sh/branches.sh`: see other sessions'
  work, claim your step, recheck before merging). No start hook ran? Run `tools/sh/sync.ps1` (Windows)
  or `.claude/hooks/session_start.sh` yourself first. The hook shows open work and the next free step: claim that number, name the plan row.
- **Fresh session when cheaper**: before a new, self-contained task say so in one line and give a
  short prompt naming the skill; write the `handoff` note when stopping mid-task. Stay only for
  follow-ups that need this conversation's context, or if the user says to.
- **Times told to the owner are Pacific** (America/Los_Angeles, e.g. "9:38 AM Pacific"), never UTC.
- Look at few, small images. **Run tests only when they can tell you something** (skill
  `test-scope`): nothing changed, docs or skills → none (`check.sh` skips them itself); while iterating → `check.sh --only <test file>`; gameplay → one bot run, the one the
  change needs. Run it once and wait for it to finish (one watcher).
- **Titles and the front desk** (skill `front-desk`): a session renames itself `NEEDS YOU: <question>` or `CHECK: <what>` while it waits on the owner, and
  `* <step> <detail>` once finished and merged, and tells the session titled `FRONT DESK`. "status" from the owner means that skill's report.
- **Merge each verified step to `main`** (standing permission): unit tests green and the needed bot
  run passing, fast-forward or merge `main` (a moved `main` that touched none of the step's files, `docs/` and `*.md` aside, with no conflict: re-run only the step's own tests and bot run), push, check the push (skill `verify-and-ship`). A step
  that fails or is half done stays on its branch.
- **Check every branch before reviewing or planning**: work sits on other branches not yet in
  `main` (`tools/sh/branches.sh`, or `git fetch origin` then `git log HEAD..origin/<branch>`).
- **Big or tough decisions** (a new system, a hard-to-undo design choice, a bug that survived two real
  attempts, a risky change to saves, balance or the boss/dungeon rules): narrow it to the choice and ask
  once (Claude: the `advisor`; other agents: the user). Never for edits, renders, test runs, docs, small fixes.
- **Agents run by other people** follow `CONTRIBUTING-AGENTS.md`: same rules and the same permission to merge
  verified steps to `main`; branch claims are how both sides see each other.
- **Claude Code tool names in skills** (`advisor`, `list_sessions`, `publish_files`, background-job
  notices): without them, skip `list_sessions` (branch claims are enough), ask the user instead of the
  advisor, open HTML pages locally instead of publishing, and wait for a background run's exit yourself.

## Skills (`.claude/skills/`, mirrored to `.agents/skills/` for Codex; helper scripts in `tools/sh/`)
Each skill's one-line description says when to use it; read its `SKILL.md` only then, and its extra
`.md` files only when `SKILL.md` points you there. Edit skills in `.claude/skills/` only, then run
`python tools/sh/sync_skills.py` (skill `skill-authoring`).
`setup`, `creature-model`, `creature-animation`, `enemy-kind`, `weapon-family`, `dungeon`,
`field-area`, `region`, `sfx`, `sfx-rework`, `benchmark`, `trailer`, `verify-and-ship`, `lean-session`,
`test-scope`, `session-sync`, `balance-pass`, `handoff`, `research`, `ui-feature`, `settings-option`,
`item-economy`, `difficulty-mode`, `menu-fit`, `playtest-round`, `patch-video`, `docs-sync`, `skill-authoring`, `jump-course`, `studio-review`, `front-desk`. Scripts: `gdd.py` (one GDD section), `plan_tick.py` (plan rows from `main`), `setup.sh`, `env.sh` (source it:
`$GODOT`, `$BPY`), `check.sh`, `wide.py`, `test_times.py`, `render.sh`, `branches.sh`, `peek.py`, `bench.sh`, `trailer.sh`, `export.sh` (a Windows build; skill `setup`),
`import.sh`, `rebuild_models.sh`, `glb_tris.py`, `shrink_pngs.py`, `sync_skills.py`. When a process changes or teaches a
lesson, update its skill.

## Checks
- Fresh container: `tools/sh/setup.sh`, then `. tools/sh/env.sh`.
- Unit tests: `tools/sh/check.sh` (1-3 min; imports when needed, skips what already passed on these files; read `.logs/` to see output again, never rerun). The bot run a change needs: `python3 tools/sh/scope.py` (from the
  changed files; the hook uses the same table). `--smoke` camp/field/menus, `--spire` the Spire,
  `--late` forge/evolution/save/Hard/hazards/traits, `--region <key>` (`gloamfen`, `aetherworks`, `skyreach`; `saltmere --at below` for the Sunken Belfry;
  `--at siege|dungeon`; skyreach `--at sun|moon|star|citadel|orrery`; **one boss alone, ~1-2 min: `--at <boss>`**, `tests/smoke_bosses.gd`) a later region; `--split` (those three side by side, ~5 min) when region 1
  changes span two of them; `--full` only for its FULL_ONLY_CHECKS (it never plays regions 2-3). Tests/tools: unit tests alone. **Before a build or playtest: `python3 tools/sh/wide.py`** (every region, boss and mode, side by side; also takes a group: `bosses`, `fault`, ..). Ladder: skill `test-scope`.
- Balance pass: skill `balance-pass` (`tools/balance_run.gd`, `tools/balance_report.py`; targets in
  GDD 09 Balance pass).
- Screenshots: `tools/sh/render.sh screenshot_field vista out.png` (about a minute; one or two at
  a time, they use a lot of memory), Vulkan only. Performance: `tools/sh/bench.sh` against
  `docs/perf/README.md` (only counts are meaningful in this container, not fps).
