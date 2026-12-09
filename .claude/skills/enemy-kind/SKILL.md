---
name: enemy-kind
description: Add or rework a ShardFall enemy kind - its behaviour profile (perception, pattern, leash, special), its own keyed moves with telegraphed tells, travel moves, attack tokens, variants, model and sounds. Use for any new enemy, boss, mini-boss, or change to how an enemy notices, moves or attacks.
---

# Enemy kinds

Design rules: GDD 08 (Behaviour), and `docs/art/README.md` §7 Enemy moves. Every kind has its **own behaviour and its own moves**; no kind reuses another's.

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
   - Every telegraph aimed at a player takes a **tell slot** first (the telegraph budget, GDD 17 §A):
     `claim_tell(tell)` returns false when two others are already winding up on that player, and the
     special waits. The base `MOVE` state does it for `_start_special`; a new telegraphed move outside
     it (like the Mirebulb's puff) must call it itself. Bosses always get one (their adds wait); a
     boss with its own `_physics_process` calls `_tick_tell(delta)`.
   - Statuses go through `Combatant.apply_status(kind, stacks, hit_damage)` (never
     `statuses.apply` directly), so resistance, wards, words and sounds apply. Ground effects that
     linger are fields: `FieldEffect.spawn(parent, kind, at, self, target, power)` (it may return
     null: a limit said no; carry on without it). New field kinds go in `FieldEffect.KINDS`.
4. **Moves:** in `EnemyMoves` (`scripts/visuals/enemy_moves.gd`), with KEYS prefixed by kind (`gh_`, `rc_`, `mb_`, `sw_`, `hx_`, `sg_`, `lev_`, …).
   - Add the held tells to `HOLDS` and each blow's `CONTACT`.
   - Map its basic wind-up, strike and shot in `BASIC`.
   - Follow the four beats (`creature-animation` skill). Enemy tells are long and readable; recoveries leave a punish window.
5. **Model:** a recipe and rig in `ModelLibrary` (add the id to `IDS`), then a Blender builder (`creature-model` skill). Pick a gait.
6. **Sound:** the blow plays the hit sounds at its contact frame; a special can add its own sound (`sfx` skill).
7. **Where it lives:** field packs (`_pack` in the field area), patrols, ambush rooms (`AmbushRoom` waves), or a dungeon's boss arena. Bosses get their own script (see `sluiceguard.gd`, `spire_leviathan.gd`) with phases.
8. **Tests:** unit-test the profile values and special (pattern after `tests/unit/test_step22.gd`). The bot run must still clear every room.
9. **Check:** `tools/sh/render.sh anim_sheet /tmp/a enemies <id>` (a row per move at in-game timing), plus an in-game shot (`screenshot_field combat` or a dungeon view). Then `verify-and-ship`, regenerating `docs/art/anim/enemy_<id>.png`.

## Rules worth repeating
- Red means danger: tells and telegraph shapes are red. Blue is safe or friendly.
- A hit wakes a sentry at once; waking one wakes its pack. Leash resets it home (it heals), but hitting it on the way turns it back.
- Hazards ignore enemies (players only).
