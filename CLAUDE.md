# ShardFall – notes for working on this repo

An original Godot 4.3 (GDScript) action RPG that pays homage to the loop of a mid-2000s creature
action RPG without using its IP. The design doc is `docs/gdd/` (start at `docs/gdd/README.md`).

## Standing design decisions
- **Every dungeon has floor hazards that fit its theme.** Pick a set from
  `docs/gdd/14-hazards.md` (shock panels, geysers and mire are in the Drowned Spire; the poison
  spore trap is built and waiting for a swamp dungeon; volcanic, frozen, crypt, ruins and sky sets
  are planned), follow its rules (warn before hurting, share of max HP cut by the matching
  resistance, players only, teach then combine) and its new-dungeon checklist, and its look rules (idle
  no red, warning = the hazard's own red outline, live = the element's motion; shared
  `GroundFx` shapes and particles; checked with `tools/sh/render.sh hazard_gallery`).
- **Every boss follows GDD 18** (`docs/gdd/18-bosses.md`): a loop of tell → attack → an opening
  its own move creates, a break gauge that topples it, a breakable part, three phases that change
  the arena, the dungeon's hazards combined, no padding adds (the Spire Leviathan is the template).
- Dungeons are text maps built by `TileLayout` (see `scripts/world/drowned_spire.gd`).
- **A dungeon is its own place, not an extension of the field.** Build it far from its field;
  walking into the field gate's `DungeonDoor` asks "Enter …?" (`MenuScreen.ask`) and only "yes"
  moves you in; its walled mouth has a door that asks before taking you back out.
- **Every dungeon is dressed** with `DungeonDressing` and its own theme dictionary (see
  `DrownedSpire.DRESSING`): no collision in dressing, props keep clear of objectives and hazards.
- **Every dungeon has secrets**: 2–4 secret walls (passage letter + room letter on the text map,
  paired in the dungeon's `SECRETS`) leading to hidden treasure or challenges (hazard or timed
  trials); the first near the start. Roofed over and off the map until found (GDD 09, Secrets).
- **The Frontier Camp is a standalone hub** (`FrontierCamp`): never loaded together with a region.
  Its Realm Portal lists regions (`TestArena.REGIONS`) and drops you in that region's field;
  dungeons are never on the portal, only reached on foot from their field.
- **Every region has a field area** between camp and its dungeons, built with `FieldArea` from a
  text map (see `scripts/world/saltmere_flats.gd`, GDD 09 Field areas), in the homage's style: a
  valley between sculpted hills (one smooth heightfield, never blocks; low lips toward the camera,
  tall rock behind; rounded shores) that winds so it's walked in order, a track to follow,
  something to cross (rivers, chasms on trestle bridges), random field events at `e` spots,
  roaming packs that wake together, a drop-in ambush, chests, aether blooms, an NPC, and the dungeon's gate as a landmark with a waystone for fast travel once reached.
- The map uncovers cell by cell as you explore (`Minimap.reveal_around`); never reveal areas early.
- **The camp is an aether-tech outpost** (user's decision; art README §6, GDD 01): alloy, holo signs,
  aether-blue light. Only the camp is techy; fields and dungeons stay mythic-natural.
- Colours: red means danger, blue means safe/friendly (`docs/art/README.md`).
- **The lighting look is approved; keep it** (`TestArena._build_environment`, `OUTDOOR_LOOK` /
  `DUNGEON_LOOK`, art README §6 Lighting): low warm sun with readable soft shadows, sky ambient
  (cool shade), ACES + a little contrast, SSAO, light haze outdoors, glow only on aether. New
  areas and materials should fit it (theme tints on instanced foliage go through `srgb_to_linear`;
  small foliage casts no shadow). Judge visuals with the Vulkan renderer, not `opengl3`.
- **Animation follows art README §7** (`CreatureModel`): feet planted (distance-driven gaits),
  actions keyed as anticipation → contact → follow-through → recovery and blended from the
  current pose, blows land on the contact frame with hitstop, sparks, shake and a directional
  flinch. New creatures pick a gait; new actions get KEYS and a CONTACT share. Check motion with
  `tools/anim_sheet.gd` filmstrips. **Every weapon family has its own move set** (`MoveSets`):
  a new family gets its own combo swings, finisher, held wind-up and charged blow, timed to its
  weight, checked with `anim_sheet.gd -- <dir> moves <family>`, and its own weapon model in
  `ModelLibrary.weapon_shape` (checked with `tools/weapon_sheet.gd`).
- **Every enemy kind has its own behaviour and moves** (GDD 08 Behaviour): a profile in
  `EnemyProfiles.DATA` (sight, cone, hearing, notice, leash, turn, pattern, special with range,
  cooldown and tell) and its own actions in `EnemyMoves` (held tell, contact frame, recovery),
  checked with `anim_sheet.gd -- <dir> enemies <id>`. Specials are telegraphed; moves that cross
  the ground use `Enemy._begin_travel`, never a teleport; blows take an attack slot.
- **Hits land where the model is** (GDD 03 Hitboxes): a body's hit radius comes from its capsule ×
  size, or a per-kind `hit` where the model is wider; `tools/hitbox_audit.gd` must print 0 flagged
  after any model or size change. Shots stop at walls; invisible walls over water and chasms carry
  `Projectile.SHOTS_PASS`.
- **Creature models are built in Blender from a script** (art README §5): edit
  `tools/blender/build_creatures.py`, rebuild with `python tools/blender/build_creatures.py <id>`
  (needs `pip install bpy scikit-image`), let Godot import, then check the model sheet and filmstrips.
  Meshes are named `<Joint>__<what>` with material slots; keep within the triangle budgets.
- **Sound effects are synthesised** (`SfxSynth`, docs/audio/README.md): no recorded samples. Footsteps,
  swings and hits are baked at 48 kHz by `tools/audio/sfx_forge.py` into `assets/audio/sfx/` (the
  GDScript recipe is the fallback); judge them by ear on an old-vs-new listening page (`sfx-rework` skill). Each sound
  is layered (transient, body, tail), has 5 variants and plays through `Sfx.play` (pitch/volume
  jitter, voice limits). Play it from the animation moment it belongs to (foot plant, contact
  frame, swing), never on a timer; new floor materials get a `step_<surface>` sound.

- **The title screen is the main scene** (`scenes/title.tscn`, GDD 15): a live backdrop of the
  game world with the save's creature, Continue first. New options go in `GameSettings` (and its
  Options page), new menu sounds through `Sfx.ui`; check with `tools/sh/render.sh screenshot_title`
  and `tests/smoke_title.gd`. Tools and tests that need the game load `scenes/test_arena.tscn`.

- **In-game UI follows GDD 16** (`UiStyle` palette/fonts/panels, `UiIcon` glyphs): HUD items ranked
  and kept at the edges, situational ones shown only when they matter; colour never the only
  signal (rarity pips, signed deltas); gear rows built with `GameMenus.gear_entry` (icon, rarity,
  comparison with what you wear). Check with `tools/sh/render.sh screenshot_camp <camp|hurt|bag|weapons|shop>`.

## Advisor (Opus) use
- The default model is Sonnet 5.5; Opus is the `advisor`. **Call it only for big or tough decisions**: a new
  system or architecture, a design choice that is hard to undo, a bug that has resisted two real attempts,
  or a risky change to saves, balance or the boss/dungeon rules. Do **not** call it for routine steps:
  edits, renders, test runs, docs, small fixes, commits, or checking work that passed its checks.
- When you do call it, make it once per decision, with the question already settled down to the choice.

## Saving the user's usage
- **Start every task with the `lean-session` skill**: read the task skill's Anchors table instead of
  exploring code or old commits, look at renders through `tools/sh/peek.py`, run checks through
  `tools/sh/check.sh`, and suggest a lighter model for mechanical work.
- **Recommend a fresh session when it would be cheaper.** In a long session, before starting a new,
  self-contained task (a new enemy, dungeon, weapon family, model pass, docs, a bug that needs no
  history from this conversation), say so in one line and suggest starting a fresh session with a
  short prompt naming the skill to use. Keep going here only for follow-ups that need this
  conversation's context, or if the user says to.
- Look at as few and as small images as a check needs (`peek.py`: the game-camera view rather than
  the full sheet, unless judging the model itself).
- **Run tests only when they can tell you something.** Nothing changed (a review, a status question,
  planning) means no tests: the last commit already passed them. Docs or text changes need the unit
  tests at most. Run a bot run only for a gameplay change, and only the one that change needs
  (quick for camp, field and menus; full for the dungeon, bosses, forge, evolution, saves or Hard).
  Run it once, wait on its own completion notice, and never attach more than one watcher.
- **Merge each step to `main` once it is verified** (unit tests green and the bot run it needs
  passing): fast-forward `main` to the step's branch (or merge it if `main` has moved), push, and
  check the push. A step that fails its checks or is half done stays on its branch. The user
  approved this (it is the standing permission to push verified steps to `main`).
- **Start every session with the `session-sync` skill** (`tools/sh/branches.sh`): see what other
  sessions have in flight, claim your task and the next free step number, and check overlap again
  before merging to `main`.
- **Check every branch before reviewing or planning.** Work often sits on other session branches
  that aren't merged into `main` yet: `git fetch origin` and `git log HEAD..origin/<branch>` for each
  one, so a review covers everything that's been made.

## Skills and scripts
Step-by-step procedures live in `.claude/skills/` (use them): `setup`, `creature-model`,
`creature-animation`, `enemy-kind`, `weapon-family`, `dungeon`, `field-area`, `sfx`, `sfx-rework` (rework sounds by ear: research, forge, listening page, verdicts),
`benchmark`, `trailer`, `verify-and-ship`, `lean-session`, `test-scope` (which check or bot run a change needs), `session-sync` (what other sessions have in flight),
`handoff` (end a step with a note in `docs/handoff/` and a prompt for a fresh session), `balance-pass` (hits table, then 3 Spire-only runs against the GDD 09 targets; for a lighter model), `region` (a new region as 8 sessions, with the portal-entry details and cross-cutting checklist; its first step is making `TestArena` per-region). Their helper scripts are in `tools/sh/`: `setup.sh` (Godot 4.3, Vulkan, xvfb,
bpy; `~/.local/shardfall`), `env.sh` (source it: `$GODOT`, `$BPY`), `check.sh [--smoke|--full]`,
`render.sh <tool> [args]` (Vulkan under xvfb), `branches.sh [--overlap]` (what other sessions have in flight), `peek.py` (a small crop of a render to look at), `bench.sh` / `bench_compare.py` (performance), `trailer.sh` (the gameplay trailer), `import.sh`, `rebuild_models.sh`, `glb_tris.py`,
`shrink_pngs.py`. When a process changes or teaches a lesson, update its skill.

## Checks
- Fresh container: `tools/sh/setup.sh`, then `. tools/sh/env.sh`.
- Unit tests: `tools/sh/check.sh` (`$GODOT --headless --path . --script res://tests/run_tests.gd`)
- Bot runs, only when the change needs them ("Parameter m is null" errors are noise):
  - **Gameplay or menu changes:** `tools/sh/check.sh --smoke` (quick: camp and field, stops once the Spire loads).
  - **Spire rooms, waves, hazards, bosses or enemy stats while iterating:** `tools/sh/check.sh --spire`
    (the dungeon alone, from the player the last full run walked in with; see the `test-scope` skill).
  - **Dungeon, boss, hazard, forge, evolution, save or Hard changes:** `tools/sh/check.sh --full` (whole playthrough).
  - **Text, docs, tests or tools only:** unit tests alone.
- Balance pass: `$GODOT --headless --path . --script res://tools/balance_run.gd -- --full > run.log` (`--full`, or it stops in the Spire; the smoke
  run plus a full Hard run, about 9 minutes; run 3 at once), then `python3 tools/balance_report.py
  run*.log` for medians (time to kill, damage per room, would-be KOs, levels, loot). Targets and
  the last results: GDD 09 Balance pass.
- Real-renderer screenshots: `tools/sh/render.sh screenshot_field vista out.png` (about a minute
  each; render one or two at a time, they use a lot of memory). Judge visuals with Vulkan only.
- Performance: `tools/sh/bench.sh [scenarios]` against the budgets in `docs/perf/README.md`. In this
  container only the counts (draw calls, objects, triangles) are meaningful, not fps.
