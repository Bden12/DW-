---
name: enemy-kind
description: Add or rework a ShardFall enemy kind - its behaviour profile (perception, pattern, leash, special), its own keyed moves with telegraphed tells, travel moves, attack tokens, variants, model and sounds. Use for any new enemy, boss, mini-boss, or change to how an enemy notices, moves or attacks.
---

# Enemy kinds

Design rules: GDD 08 (Behaviour), and `docs/art/README.md` §7 Enemy moves. Every kind has its **own behaviour and its own moves**; no kind reuses another's.

## Anchors: where a new kind plugs in
Read this instead of the code or an old commit (lean-session skill); open only the spots you edit.
The template is the step 39 commit (Brinecrab Sentinel and Gullrake): `git log --grep "Step 39:"`; for a mimic, step 40 (Tidepot).

| What | File | Where |
|---|---|---|
| Data | `scripts/content/slice_content.gd` | `ENEMIES{}`: role, element, stats, growth, color, speed, radius, hit, height, reward |
| Profile | `scripts/enemies/enemy_profiles.gd` | `DATA{}` (and the pattern list in the header comment) |
| Brain | `scripts/enemies/enemy.gd` | `_pattern()` match → `_pattern_<name>()`; `_special_ready()`; `_start_special()` match → `_<special>(tell)`; reset wind-up flags in `stun()`; per-frame timers next to `_blink_cd -= delta` in `_physics_process`; new code goes above `# --- Commanders and squads` |
| Group instincts | `scripts/enemies/group_tactics.gd` | beat, opening, crossfire, morale, field reactions (GDD 17 H) |
| Hover | `enemy.gd` | `_flyer()`: patterns that hover |
| On your hits | `scripts/player/player_controller.gd` | `weapon_strike()`, before `progress.tech.add_hit` (the claw guard hook) |
| Moves | `scripts/visuals/enemy_moves.gd` | `KEYS` (prefix `xx_`), `CONTACT`, `HOLDS`, `BASIC` |
| On-death effect (optional) | `enemy_profiles.gd` `death{}`; `scripts/enemies/death_effect.gd` (`effect` match in `blast()`); moves in `EnemyMoves.DEATH` (held fuse + pop with a CONTACT); filmstrip `_death_row(kind)` in `anim_sheet.gd`; test_step46 | Few kinds only (GDD 08 On-death effects) |
| Rig | `scripts/visuals/model_library.gd` | `IDS` + `_r_<id>()`; id is the name lower-cased, spaces → `_` |
| Model | `tools/blender/build_creatures.py` | `def <id>(c)` + `BUILDERS` (creature-model skill) |
| Filmstrip | `tools/anim_sheet.gd` | `enemy_clips()`: a row per move `[name, [[t, action, length]...], [[t, m/s]...]]` |
| Placement | `scripts/world/saltmere_flats.gd` `PACKS` / events; `scripts/world/drowned_spire.gd` `PATROLS` / room waves / `URNS`+`MIMICS` (mimics) | |
| In-game view | `tools/screenshot_field.gd` | a view like `flock` (`_flock`, `_flock_act`) |
| Tests | `tests/unit/test_stepNN.gd` | copy test_step39's helpers (`_player`, `_enemy`, `_run`, `_telegraphs`) |
| Counts to bump | `tests/unit/test_enemies_rooms.gd` roster size; `tests/unit/test_step15.gd` field pack total; `tests/smoke_arena.gd` "N enemies" pack line and its `>=` | |
| Bot counter | `tests/smoke_arena.gd` `_report()` (`check.sh` prints it) | |
| Docs | GDD 17 as-built + step row ✓; `13-slice-backlog.md` row; art README size table + filmstrip list; this skill if a process changed | |

When a step moves one of these spots, fix its line here.

## Checklist
1. **Data:** the enemy's stats and drops in `scripts/content/slice_content.gd`, alongside the others. Variants (Rare, Elite, Super Elite) come from `variant_roller.gd` / `elite_traits.gd` automatically.
   - `radius` is its collision capsule; add `hit` where the model is wider than that (a shell, wings), so blows and shots land on the model. Both grow with the variant's size. Once the model exists, `$GODOT --headless --path . --script res://tools/hitbox_audit.gd` must print 0 flagged (a deliberate difference goes in its `KNOWN`, with the reason); `test_step28` runs the same audit.
2. **Profile:** `EnemyProfiles.DATA[kind]` (`scripts/enemies/enemy_profiles.gd`):
   - perception: `sight`, `cone`, `hearing`, `notice`
   - `leash`, `turn`
   - `pattern`: one of `skirmish`, `brute`, `caster`, `orbit` or `support`, or a new `_pattern_<name>` in `enemy.gd`
   - basic attack: `reach`, `windup`, `recover`
   - `special` with `special_range`, `special_cd` and `tell`
3. **Special:** add a branch in `Enemy._start_special` (`scripts/enemies/enemy.gd`).
   - It must be **telegraphed**: a held tell pose and an `AttackTelegraph` circle or line in red, for the `tell` time, before any damage.
   - Anything that crosses the ground uses `_begin_travel(dir, length, speed, action, radius, ...)`; never set the position directly.
   - Blows take an attack token (`MELEE_TOKENS` / `RANGED_TOKENS`), so a crowd doesn't all swing at once.
4. **Moves:** in `EnemyMoves` (`scripts/visuals/enemy_moves.gd`), with KEYS prefixed by kind (`gh_`, `rc_`, `mb_`, `sw_`, `hx_`, `sg_`, `lev_`, …).
   - Add the held tells to `HOLDS` and each blow's `CONTACT`.
   - Map its basic wind-up, strike and shot in `BASIC`.
   - Follow the four beats (`creature-animation` skill). Enemy tells are long and readable; recoveries leave a punish window.
5. **Model:** a recipe and rig in `ModelLibrary` (add the id to `IDS`), then a Blender builder (`creature-model` skill). Pick a gait.
6. **Sound:** the blow plays the hit sounds at its contact frame; a special can add its own sound (`sfx` skill).
7. **Where it lives:** field packs (`_pack` in the field area), patrols, ambush rooms (`AmbushRoom` waves), or a dungeon's boss arena. Bosses get their own script (see `sluiceguard.gd`, `spire_leviathan.gd`) and follow GDD 18's rules: a loop with an opening its own move creates (2.5–5 s, ×1.5 damage), a break gauge that topples it, a breakable part that weakens a move and pays loot, three phases that each change the arena, the dungeon's hazards combined, no padding adds. The template is the step 44 commit (`git log --grep "Step 44:"`): a `Stage` state machine in `_physics_process` (not timers, so a topple can cut in), `modify_incoming`/`receive` for the opening, gauge and part, `hit_radius() < 0` and out of the `enemies` group while it is out of reach, a `hold` flag for tests and tools, `drop_point()` for loot.
8. **Tests:** unit-test the profile values and special (pattern after `tests/unit/test_step22.gd`). The bot run must still clear every room.
9. **Check:** `tools/sh/render.sh anim_sheet /tmp/a enemies <id>` (a row per move at in-game timing), plus an in-game shot (`screenshot_field combat`, `flock`, or a dungeon view). Then `verify-and-ship`, regenerating `docs/art/anim/enemy_<id>.png`.

## Commanders (step 35)
- A commander has role `commander`, pattern `command` and a `Squad` (`scripts/enemies/squad.gd`); it musters its room (or the pack within `Squad.MUSTER_RANGE`). Members read `squad.order` in `Enemy._follow_order`. A new order needs a `choose_order` rule, a branch in `_follow_order`, an `ord_<name>` glyph in `UiIcon` and a test.
- A field with two statuses sets `FieldEffect.also`. Fields follow the field area's ground (`height_at`); never move one after `place()`.
- A taller-than-usual kind sets `"height"` in its data, so its capsule, nameplate and marks sit right.
- Staged screenshots under the software renderer run at a few fps: set timed things up close to the shot frame, or they will have run out.

## Emergence (step 36)
- How a kind arrives is a wave entry's `"style"` (`SpawnStyle`): burrow for diggers, rise for
  swamp/crypt kinds, hatch or swarm for small swarmers, unfold for mimics. A new style needs a tell
  of at least 0.6 s, its own sound (sfx skill), a 0.5–0.8 s punish window and a case in
  `Enemy.emerge`; test it in the style of `tests/unit/test_step36.gd` (drive `_process` by hand).
- A kind that calls help mid-fight (like the horn's `horn_call`) builds its adds with a maker that
  doesn't need the caller to survive, emits `summoned` so the scene tracks them, and sets `by` so the
  call fizzles if the caller dies during the tell.

## Attack patterns (step 37, GDD 17 E)
- Give a kind rhythm, not just one swing: a `string` (with `string_time` and per-blow
  `string_mult` / `string_reach` / `string_arc`), a follow-up (a travel's `then` callable chains a
  second leg or a stomp), shaped volleys with a way out, or a delay (`delay_chance`, the tell held).
- Pack moves call free allies with `_free_allies(kind, range, count)` (awake, moving, same target)
  and take one special token between them; both tells must be visible at once.
- Unit tests run no physics steps: anything that ray-casts takes a stand-in (`wall_probe`).

## Burrowers and rooted kinds (step 38)
- A kind that goes under the ground (`pattern` burrow, the Siltmaw) uses `Enemy._set_buried`:
  hidden but for its ripple, no collision layer (it passes under players), and `hit_radius()`
  far below zero, so every blow, shot and blast misses it without touching the player code. It
  only surfaces through a telegraphed special and leaves a punish window coming up and going down.
- A rooted kind (`"rooted": true`, leash 0) never moves (`_move_dir` stops it); make everything it
  does face one way and give it a slow `turn`, so going round it is the answer. A `ranged` kind
  that isn't a flyer must not hover: `Enemy._flyer()` is the orbit pattern only.
- Kinds that can't follow orders carry `"no_squad": true`; `Squad.muster` skips them.
- A base that is part of the body (a soil collar, a root mound) tilts with every body `lean`:
  keep lean and lunge small in their moves and put the motion in the head and arms.
- The kind's own emerge action goes in `BASIC[kind].emerge` (`Enemy.emerge` plays it).

## Guards and swarms (step 39)
- A kind that blocks from one side sets `guard_arc` (and `guard_mult`) in its profile:
  `Enemy.claw_guards(from)` decides, and `PlayerController.weapon_strike` turns the hit into a
  blocked one (`claw_block`). Open the guard during its big tell and for a while after (`_claw_up`,
  `_open_t`), and when it's stunned, so there is always a way in besides going round.
- A special the player should parry is dealt blockable (`_deal(..., true)`): a parry window stuns
  any blow from an Enemy; unblockable specials can only be stepped out of.
- A swarm kind (pattern `flock`) takes turns: `flock_busy()` keeps its mates from starting while one
  is `raking`; `first_rake` makes a woken flock open quickly. Keep its model small (about 5k
  triangles) and check the `flock` benchmark scenario: a hovering flyer costs about twice a
  walker's draw calls.
- A swarm the bot kills in one sweep never attacks: check the bot report's counters
  (`smoke_arena._report`), not just that the pack went down.

## Mimics (step 40)
- A mimic waits as a `SpawnStyle.lurk(parent, "unfold", at, maker, 1, &"", disguise)`; the
  disguise ("chest", "urn") must be set before it enters the tree (`lurk` does). Give it a tell a
  sharp eye can learn (breath, drips, a faint sound) and put it among real props that look the
  same (`Urn.build_look`). It joins `breakables`, so striking it first wakes it with a longer
  punish (`STRUCK_PUNISH`). Its `loot` drops what the prop would hold (the scene rolls it via the
  dungeon's `treasure_dropped`).
- Keep it more than `WAKE` + 0.5 m from any chest, or opening the chest springs it by accident.
- A reaction (the Tidepot's clam-up) starts from `receive()`: count only blows that weren't guarded,
  only while it moves or winds up (never in a punish window), and give it a cooldown.
- An all-round guard reuses `claw_guards` (a flag checked before the `guard_arc` test).
- GDScript 4.3 has no `when` guards in `match`: branch with `if` inside the case.

## Group instincts (step 42, GDD 17 H)
- Every kind takes part through its pattern and role, with nothing to add: basic wind-ups keep the
  beat (`GroupTactics.book_beat`), melee slots open on a pinned player, shooters (`is_shooter`)
  spread into a crossfire, brute/guard patterns enrage and skirmish/flock patterns falter on morale.
  A new pattern that should join the crossfire calls `_crossfire()`; one that should enrage or
  falter goes in `GroupTactics.morale`.
- A new field kind that should react: a pair in `GroupTactics.REACTIONS` and a branch in `react`;
  a reaction's damage must wait for a red circle (`REACT_WARN`).
- A new class_name in a fresh container: run `tools/sh/import.sh` before `check.sh`, or every
  script fails to parse.
- **A boss method can shadow an `Enemy` one** (step 44: `_dive` and `_surface` already exist in
  `enemy.gd` with other signatures: a parse error that breaks every script). Check names first:
  `for n in $(grep -oE "^(func|var|const) [a-zA-Z_]+" <file> | awk '{print $2}'); do grep -qE "^(func|var|const|static func) $n\b" scripts/enemies/enemy.gd scripts/combat/combatant.gd && echo CLASH $n; done`.
- **A boss that leaves the `enemies` group** (submerged, burrowed) is still in its room's group:
  tools that wait for it (`screenshot.gd`) must look in `room.group_name()`.

## A second special that alternates (step 74)
- Profile keys `<move>_every` (every Nth special swaps in the new move), plus its own lengths, widths, times and `<move>_mult`; `_start_special` branches on the counter. Templates: Siltmaw `_heave` (a red lane that fills over the tell, the body tunnels along it with `_begin_travel`, the burst is queued) and Brinecrab `_scuttle` (crouch tell over a red lane, a fast side-step, then `_scuttle_sweep`).
- Ask `_wall_ahead` before drawing a lane and shorten it (or flip the side) so the telegraph shows what really happens; keep `is_inside_tree()` / `is_dead()` guards in queued callbacks.
- Keyed moves need `KEYS`, `CONTACT` and, for a held tell, `HOLDS` entries in `EnemyMoves`; the blow lands on the contact frame (the Sluiceguard's `sg_swing` is 0.9).
- A guarded/armoured kind overrides `modify_incoming` (see `sluiceguard.gd`): numbers in `Tuning`, a visible state (the steel-blue bubble: blue is never a danger colour) and a text cue when it matters.

## Rules worth repeating
- Red means danger: tells and telegraph shapes are red. Blue is safe or friendly.
- A hit wakes a sentry at once; waking one wakes its pack. Leash resets it home (it heals), but hitting it on the way turns it back.
- Hazards ignore enemies (players only).
