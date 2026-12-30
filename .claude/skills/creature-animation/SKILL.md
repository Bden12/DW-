---
name: creature-animation
description: Animate an EvoShard creature (CreatureModel): gaits, keyed actions, hitstop/contact frames, held tells, filmstrip review. Use when adding or retiming an action, giving a creature a gait, fixing foot sliding or popping, or reviewing how anything moves.
---

# Creature animation

The rules are in `docs/art/README.md` §7 (read it first); the code is `scripts/visuals/creature_model.gd`. Animation is procedural on the rig's joints, so it works the same for primitives and Blender-built meshes.

## Gaits (getting about)
- `model.gait`: `"walk"` (bipeds alternate; four legs trot in diagonal pairs), `"hop"` (both feet together, e.g. Gristlehop), `"waddle"` (no legs), `"fly"` (wings, banking). Empty means it is decided from the parts. Set it in the recipe in `ModelLibrary` (e.g. `model.gait = "hop"`).
- Gaits are **distance-driven**: a planted foot moves back at exactly the body's speed (`gait_cycle`, `leg_pose`). Walk becomes run at a Froude number of about 0.5; duty is `WALK_DUTY` 0.62 and `RUN_DUTY` 0.38. A unit test measures foot slide; never drive steps from a timer.
- **Legs with knees** (the five player forms, step 553): `LegIk` poses thigh, shin and foot from where the ball of the foot goes;
  `CreatureModel._bend` feeds it. Keep `walk_swing` / `run_swing` inside what the leg can reach (0.45 / 0.42-0.7) or planted feet
  lift off the ground (`test_step553`). Channel `tuck` (0-1) gives a leap the legs of a jump.
- **An enemy's legs with knees** (steps 610-612): `ModelLibrary.hock`; `CreatureModel._own_leg` walks or hops by `gait`; set `walk_swing`/`run_swing` to its flat-footed reach, `land_from` for a high leap. Clawed arms: `elbow()` + `_claw`, straight on contact. Knees alone no longer mean
  the player's run: that is `model.strides`, set by `knee()`. The hip follows `hips.transform`, the foot target is kept in model space. Tests: `test_step610`, `test_step611`.
- **Which joints for a new enemy** (steps 616-620; `ModelLibrary`): `hock` / `walker` (two legs), `splay` (legs out to the side), `hoofed` + `forelegs` (four), `hands` (a hopper), `wing_tip`, `hem`, `model.base` (rooted), `model.staff`. Straight legs
  need `model.sits`. Copy `test_step617`; the lessons are in `docs/PLAN-enemy-joints.md` section 12.
- **A player lunge** (step 614): key `lunge` as big as the blow needs; `_bend` steps the leading foot out and trails the other. Give it a `stance` above 0, which decides who leads.
- **Arms with elbows** (the same five, step 556): key `arm` / `off` as before, for the whole arm; the elbow follows by itself (`CreatureModel._elbow`:
  drawn in, straight at `CONTACT`). Only key `elbow` / `off_elbow` (rad, 0 = straight) for a pose that needs its own. Arm lengths are measured in the
  hips' space: the body's squash stretches world distances by up to 10%.
- Watch a gait or a swing (`PLAY=1`) at full rate: `tools/run_view.gd` with `--write-movie` (header has the command); a filmstrip hides stiffness and patter.
- Footsteps emit `stepped(at, weight)`, and the step sound plays from there (see the `sfx` skill).

## Keyed actions
- `KEYS[action] = [[t, {channel: value}, ease], ...]`. `t` runs 0..1 over the action's time. The pose before the first key is wherever the body already is (`eval_keys` blends from it), so nothing pops. `[1.0, {}, "io"]` returns to rest.
- Channels:
  - `lunge`, `rise`, `lean`, `roll`, `twist`, `sq` (squash and stretch)
  - `arm`, `off`, `arm_yaw`, `head`, `stance`, `fall`
  - weapons add `off_yaw`, `blade`, `spin`, `air`
  - enemies add `tumble`, `vanish`
- Easing: `"in"` for wind-ups and falls, `"out"` for strikes (fast start, settle), `"io"` for recoveries.
- **Four beats.** Anticipation is the other way, with a squash (about 0.15). Strike is ease-out to the contact pose, with a stretch. Follow-through goes past the target. Then recovery.
- `CONTACT[action]` = the share of its time at which the blow lands. Damage, flinch, sparks, hitstop, shake and the hit sound all fire there, not on the button press. Hitstop holds that pose.
- Timing:
  - Player contact lands 0.09–0.13 s after the press (heavy finishers 0.15–0.22 s).
  - Enemies get long, readable tells instead: `HOLDS` poses are reached in 0.3 s and held, trembling, for the whole wind-up.
- `ACTION_TIME` gives default lengths; `UNINTERRUPTIBLE` actions ignore flinches.

## Review loop
1. Edit KEYS / CONTACT / timing.
2. Filmstrips with Vulkan:
   - `tools/sh/render.sh anim_sheet /tmp/a <id>`: walk, run, the attack chain, cast, flinch and fall
   - `... anim_sheet /tmp/a reel <id>`: 30 fps frames for a GIF
   - `... anim_sheet /tmp/a moves <family>`: weapon move sets
   - `... anim_sheet /tmp/a enemies <id>`: enemy moves
3. **Look at the strip**:
   - feet planted on the ground line;
   - a clear anticipation frame before each strike;
   - the contact frame reads as the extreme;
   - no popping between clips;
   - the silhouette readable from the game camera.
4. `tools/sh/check.sh`, then regenerate `docs/art/anim/*` for what changed, shrink the PNGs, and ship (`verify-and-ship`).

## Lessons
- A long weapon held along the arm (a staff, a banner pole) has no wrist: raising the arm overhead turns it upside down. Swing the arm back to tip the top forward instead (the Warcaller's `wc_order`).
- Exaggerate: values that look right in code read as stiff from the high camera. Push `sq`, `lean` and `lunge`.
  - Except leaning back: the body is one rigid piece pivoting at the hips (no spine), so `lean` below -0.3 folds it at the waist over bent legs and reads as a broken back. `CreatureModel.MAX_BACK_LEAN` caps it; put a recoil into `lunge` (step back) and `head` instead (step 256: the flinch).
- Whole-body turns (`spin`, `tumble`) never unwind when the next action blends in; end them on a full turn.
- Moves that travel use real movement (`Enemy._begin_travel` / the player's lunge), and the action only animates the body. Never teleport.
- Someone who walks (Pell, step 498): hang them on `DrawnFrame` (`Npc._carrier`), ease speed and heading in
  the owner, tell `PersonModel.walk_toward` where they head (or they set off backwards), and hold a planted
  foot to its spot on the ground: a stride computed from speed alone slides whenever the speed changes.
- A blow meant to be parried needs a moving cue (rise and draw back) about 0.4 s before contact; a held
  crouch followed by a 0.1 s strike says nothing about when (`gh_bite_slow`).
