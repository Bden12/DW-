---
name: enemy-kind
description: Add or rework an EvoShard enemy kind: behaviour profile (perception, pattern, leash, special), keyed moves with telegraphed tells, travel, attack tokens, variants, model and sounds. Use for any new enemy, boss or mini-boss, or how an enemy notices, moves or attacks.
---

# Enemy kinds

Design rules: GDD 08 (Behaviour), and `docs/art/README.md` §7 Enemy moves. Every kind has its **own behaviour and its own moves**; no kind reuses another's.

## Anchors: where a new kind plugs in
Read this instead of the code or an old commit (lean-session skill); open only the spots you edit.
The template is the step 39 commit (Brinecrab Sentinel and Gullrake): `git log --grep "Step 39:"`; for a mimic, step 40 (Tidepot).

| What | File | Where |
|---|---|---|
| Data | `scripts/content/slice_content.gd` | `ENEMIES{}`: role, element, stats, growth, color, speed, radius, hit, height, reward |
| Profile | `scripts/enemies/enemy_profiles.gd` | `DATA{}` (and the pattern list in the header comment); read through `of`/`lookup`, never `DATA` (evolved kinds) |
| Overseer, drones, modules (step 225) | `enemy.gd` `_overseer_special` (Lockdown `_lockdown`, Focus `_focus`; hover = profile `hover`), `lockdown_ring.gd` / `lockdown_post.gd` (breakable posts), `prototype_module.gd` (Elite robot modules; attached at the end of `Enemy.setup` and in `Squad.add`), underling odds `Encounter.underling(rng, lead_kind)` from profile `underlings`; reboot is `RobotWreck` reading profile `reboots` | Template: step 225 |
| Mini-boss with its own loop (step 246) | `scripts/enemies/patient_nine.gd`: a `pn` stage over `Enemy`'s states, hidden travel (out of `enemies`, `hit_radius() < 0`, `receive` ignored, model hidden, a stand-in mesh shows the path), a break gauge, arena props found by tag (`EggCluster` tanks) | Template: step 246 (Patient Nine; the arena: `Crucible._build_patient_pen`) |
| Siege hearts (step 574) | `scripts/world/rot_heart.gd` (bare side `is_bare_to`, `_tick_side`; phase hold `own_move`, `_owes_move`), `heart_sweep.gd` (the root), `bare_mark.gd` (the ground arc); where it stands `GateSiege.heart_spot` | Length: `tools/siege_run.gd`; look: `render.sh siege_heart_shot out.png rot\|blight\|core [field]`; test `test_step574.gd` |
| Boss move kit (step 299, R4-04) | `scripts/enemies/boss_move.gd` (`BossMove`: TELL → ACTIVE → OPENING → DONE, `hits()` is the drawn shape, host methods `move_*` listed in its header, `finished(hit, opening_s)` proposes the opening), `boss_move_set.gd` (one `moves_body` move at a time), `comet_charge.gd` (the sample); numbers `Tuning.RK_*`. A Royal runs a move with its own opening; the Sovereign borrows it with `own_opening` false. New Royal moves copy `comet_charge.gd`; Specimen Zero keeps its inline moves | Template: step 299; test `test_step299.gd` (its Host stub) |
| A Royal that runs the kit (step 329, R4-16) | `scripts/enemies/solarch.gd` (a `Stage` machine over a `BossMoveSet`; it is the host: `move_*`, `move_deal` adds its damage mult and the Fire bonus; the kit's own OPENING beat is its pant, so `is_open()` is `moves.is_open()`; phases hold while `moves.committed()`), moves `corona_beam.gd` (reflects through `SunLens.trace`; `mirrors` set before `start`), `sunfall_pounce.gd` + `molten_ring.gd`, `glare.gd`; arena hooks on the dungeon (`DawnSanctum.live_shades/fall_pillar/wake_court_flares/grant_sunlens`); test `test_step329.gd` (an `Arena` stub) | Template: step 329 |
| A Royal over the kit (step 331, R4-20) | `scripts/enemies/astrarch.gd`: a `Stage` machine with a `BossMoveSet`; the boss implements the kit's `move_*` host methods (`move_beat` maps a move's beats to its own clips, `move_deal` is its Thunder blow), starts moves with `_start_move`, takes the opening from `finished(hit, opening_s)`. New kit moves take their inputs as fields/Callables (`starfall_move.gd`, `constellation_lines.gd`; opt-in flags on `comet_charge.gd`), never new host methods. `StarCrater` = pullable star + anchor; a hook-pull target is any node in `ShellPlate.GROUP` with `can_hook_pull()`/`hook_pulled()`. Boss room: `_ambush("M", &"boss")` in the sanctum; death branch in `TestArena._on_enemy_died`; `tools/boss_hits.gd -- boss=astrarch` | Template: step 331; test `test_step331.gd` |
| The Zenith Sovereign (step 334, R4-22) | `scripts/enemies/zenith_sovereign.gd` (`Stage` machine IDLE/OWN/ALIGN/BORROW/LOCK/RETURN/TOPPLED; host methods like the Royals; `_aligned_rings(phase)` (two rings in phase 2: `CONJUNCTIONS`, the lead locks) and `_on_phase_start` (phase 3: `_shatter`, isle host rules, `OrreryShield`); echoes `royal_echo.gd` (a kit host that hands clamp/shove/blow to the Sovereign); the citadel's `shatter()`/`mend()` and `ISLES`/`SPANS`/`HOOKS` (step 342); `set_arena(c, r)` takes the citadel's constants), own moves `zenith_lance.gd`, `orbit_move.gd`, `crown_pull.gd` (`Tuning.ZS_*`); it borrows the six Royal kit moves with `own_opening` false. Don't name a field `_tether` (`Enemy` has one). A kind in `ModelLibrary.HIDES` needs a Blender mesh (test_step319): a recipe-only boss stays out of it. Tools: `tools/sovereign_run.gd` (scripted fight, time to kill), `boss_hits -- boss=sovereign` | Template: step 334 (part B: step 342); tests `test_step334.gd`, `test_step342.gd` |
| Royal that hosts kit moves (step 330, R4-18) | `scripts/enemies/lunarch.gd` (`Lunarch` is the host: `move_*` methods, a `BossMoveSet`, the opening from `finished`, `move_shove` stops at the isle's warn line), `gravity_well.gd`, `tide_ring.gd` (kit moves), `moon_copy.gd` (a puppet `Enemy` with no damage); numbers `Tuning.RK_WELL_*`, `RK_TIDE_*`, `LUNARCH_HP_MULT` | Template: step 330; test `test_step330.gd`; the sanctum gives the arena through `lunarch_arena()` |
| Robots (family `robot`, step 221) | `enemy_profiles.gd` `family`, `plates`, `plate_arc`; `enemy.gd` `plates_cover`/`is_open` (read by `RobotRules.incoming`: plates are off while open or hit from behind a `plate_arc`) | Template: step 221 (Sentry: `_pattern_post`, `_lock`, `SentryLine`, `alarm_seen`; Bulwark: `_pound`, `_charge`, `SpawnStyle` disguise `"rack"`) |
| Evolved kind (a `base`) | `enemy_profiles.gd` `base` + `moves` + `sounds`; `enemy.gd` `animate` / `_snd` / `_special_elem`; builders wrap the parent's | `kinds.md` "Evolved kinds"; template step 125 (Sporewing, Hollowstump) |
| Brain | `scripts/enemies/enemy.gd` | `_pattern()` match → `_pattern_<name>()`; `_special_ready()`; `_start_special()` match → `_<special>(tell)`; reset wind-up flags in `stun()`; per-frame timers next to `_blink_cd -= delta` in `_physics_process`; a pattern in `Enemy.PACED` runs every other tick (step 522), so count down by its `delta` argument or `_dt()`, never `get_physics_process_delta_time()`, and leave a pattern out of `PACED` if it must act every tick; new code goes above `# --- Commanders and squads` |
| Attack timing (step 562) | `enemy.gd` `_book_tell` / `_book` / `_fit`; rules in `group_tactics.gd` "Attack timing", numbers in `Tuning` "Attack timing" | every special books its contact before it starts: `kinds.md` "Attack timing"; `tools/parry_audit.gd` |
| Group instincts | `scripts/enemies/group_tactics.gd` | opening, crossfire, morale, field reactions, jobs (GDD 17 H) |
| Jobs while it waits (step 566) | `pack_roles`: `flanker`/`brute`/`striker` block, `herder` shoots beside you, `zoner` raises `zone_fence.gd`; `GroupTactics.tick_jobs`, `Enemy._wait_turn` | `kinds.md` "Jobs"; `tools/fence_shot.gd` |
| Its own waiting job (step 580) | `kind_job.gd` `JOBS` (kind -> job + what is its own), `WHERE` (job -> `jobs/face_jobs.gd` / `pack_jobs.gd` / `ground_jobs.gd` class); `Enemy.take_job/_job_step/end_job/caught_out`; `job_prop.gd` (strikeable thing), `job_ground.gd` (laid ground); poses `jb_*`; numbers `Tuning.KIND_JOB*`; `CompendiumText.WAITING_TEXT` | `kinds.md` "A job of its own"; `test_step580.gd`; `JOBS=<Kind>,<Kind> render.sh screenshot_field jobs out.png` |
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
   - It **books the moment it lands** before it starts (`_book_tell`; `kinds.md` "Attack timing"), so every blow can be parried.
4. **Moves:** in `EnemyMoves` (`scripts/visuals/enemy_moves.gd`), with KEYS prefixed by kind (`gh_`, `rc_`, `mb_`, `sw_`, `hx_`, `sg_`, `lev_`, …).
   - Add the held tells to `HOLDS` and each blow's `CONTACT`.
   - Map its basic wind-up, strike and shot in `BASIC`.
   - Follow the four beats (`creature-animation` skill). Enemy tells are long and readable; recoveries leave a punish window.
5. **Model:** a recipe and rig in `ModelLibrary` (add the id to `IDS`), then a Blender builder (`creature-model` skill). Pick a gait.
6. **Sound:** the blow plays the hit sounds at its contact frame; a special can add its own sound (`sfx` skill).
7. **Where it lives:** field packs (`_pack` in the field area), patrols, ambush rooms (`AmbushRoom` waves), or a dungeon's boss arena. Bosses get their own script (see `sluiceguard.gd`, `spire_leviathan.gd`) and follow GDD 18's rules: a loop with an opening its own move creates (2.5–5 s, ×1.5 damage), a break gauge that topples it, a breakable part that weakens a move and pays loot, three phases that each change the arena, the dungeon's hazards combined, no padding adds. The template is the step 44 commit (`git log --grep "Step 44:"`; a compact one: `gloam_matriarch.gd`, step 156, a boss that moves by its own leap stage): a `Stage` state machine in `_physics_process` (not timers, so a topple can cut in), `modify_incoming`/`receive` for the opening, gauge and part, `hit_radius() < 0` and out of the `enemies` group while it is out of reach, a `hold` flag for tests and tools, `drop_point()` for loot.
   - **Price it** (step 396, GDD 08 Threat points): give it a role in `Encounter.ROLES`, run
     `$GODOT --headless --fixed-fps 60 --path . --script res://tools/threat_table.gd -- "kinds=<Kind>"` and put its points in `Encounter.THREAT`
     (`THREAT_BONUS` only for orders, wards, heals, Bind or a front guard). Re-measure after changing its stats, tells or cooldowns.
8. **Tests:** unit-test the profile values and special (pattern after `tests/unit/test_step22.gd`). The bot run must still clear every room. Two traps: a GDScript lambda copies plain locals, so a `_run(e, func(): seen = true ...)` flag never changes (use a Dictionary); and bodies don't move in unit tests (no physics step), so check a travel by its state and `velocity`, and leave distances to the bot. A mini-boss (`thornwarden.gd`, `sluiceguard.gd`) that overrides an `Enemy` method name by accident (e.g. `_thorns`) fails to parse: prefix its own helpers (step 156: the Matriarch hit `_pools`, `_pull`, `_make_pool`, `_lash`; step 157 `_stomp`; step 247 `_slam`; a parse error there cascades into unrelated test failures, e.g. `test_rot_heart_attacks`). Specials compete with basic blows (a boss in reach mostly swings), so check in the bot how often its key move really comes, and put the opening move early in the rotation. A boss's adds: a level-1 test player dies to one boss blow and the boss then idles (move the player out of the circle); boss-built arena pieces (valves, bands) are added deferred only inside a physics frame (`Engine.is_in_physics_frame()`) so tests can see them at once; adds that pay nothing set `reward_mult = 0` (TestArena then skips their drops). A boss that drives its adds as puppets (step 258, Specimen Zero's repair drones) turns their brain off with `set_physics_process(false)` *after* `add_child`: entering the tree turns it back on.
9. **Check:** `tools/sh/render.sh anim_sheet /tmp/a enemies <id>` (a row per move at in-game timing), plus an in-game shot (`screenshot_field combat`, `flock`, or a dungeon view). Then `verify-and-ship`, regenerating `docs/art/anim/enemy_<id>.png`.

## Special types (in `kinds.md`)
Read only the section for the type you are building: commanders, emergence, attack patterns, burrowers and rooted kinds, guards and swarms, mimics, group instincts, attack timing, a second special that alternates.

## Rules worth repeating
- Red means danger: tells and telegraph shapes are red. Blue is safe or friendly.
- A hit wakes a sentry at once; waking one wakes its pack. Leash resets it home (it heals), but hitting it on the way turns it back.
- Hazards ignore enemies (players only).
- **To turn or lift a whole body, move `body_mesh`, never `model`** (step 668): the model hangs at `-height / 2` under it and writes its own `rotation` every frame. Tolmarrow floated 2.8 m up for months because of it. Check `model.global_position.y` is 0 when it stands.
