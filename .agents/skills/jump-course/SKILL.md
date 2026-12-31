---
name: jump-course
description: Build or change an EvoShard jump course (platforms over a fall pool, sizing rules, landing marker, fall return, bot jump waypoints). Use for a jump puzzle or a new platform kind.
---

# Jump courses

Design: GDD 09 "Jump courses (step 124)"; plan rules in `docs/PLAN-region2.md` "Jump puzzles".
Template: `JumpCourse.shaped()` (a placed course's model: one idea in four beats, a path that turns and climbs).
`JumpCourse.teaching()` is only the gallery's straight catalogue of kinds; never copy its line.

## Anchors
| What | Where |
|---|---|
| Sizing rules (gap, rise, landing depth, vent lift, fall cost) | `Tuning` "Jump courses" (after `JUMP_COYOTE`) |
| The real jump arc, vent launch speed | `MoveFeel.jump_arc`, `apex_of`, `launch_speed_for` |
| Platform kinds, clocks, looks | `scripts/world/jump_platform.gd` (`advance`, `_advance_*`, `_build`, `_animate`) |
| Course: platforms, links, pool, ramps, validator, fall return, bot marks | `scripts/world/jump_course.gd` (`add`, `link`, `set_pool`, `add_ramp`, `validate`, `return_player`, `bot_waypoints`, `ready_for`, `drift`) |
| Shape rules (straight runs, rest pads, turns, height, gap spread) | `JumpCourse.shape_issues`; `Tuning` "Course shape"; GDD 09 "Course shape" |
| Vent launch into the player | `PlayerController.launch` (applied in `_update_jump`, never cut by letting go) |
| Landing marker | `scripts/world/landing_marker.gd` (made by `PlayerController._update_landing`) |
| Bot jump waypoint | `tools/jump_bot.gd`; `smoke_arena._jump_step` (balance_run inherits it) |
| Starhook (anchors over gaps, step 299): flight, pick, sizing | `scripts/player/starhook.gd`, `scripts/world/star_anchor.gd`, `Tuning` "Starhook"; bot `tools/hook_bot.gd`; test `tests/unit/test_starhook.gd` |
| Tests | `tests/unit/test_jump_kit.gd` |
| Gallery, bot crossing | `tools/jump_gallery.gd` |

## Build a course
1. Build it in the course's local space (the node stays unrotated): `add(JumpPlatform.make(kind, at, size, pillar))`,
   `make_log(a, b)` for logs; `link(a, b)` in route order (`"lift"` from a vent; `optional` for secret or chest branches).
2. `set_pool(rect, bed_y)` under every gap; `add_ramp` where the start ledge is higher than the ground.
3. **Taught then combined**: static, sinking, log, crumbling, vent, then under fire (Hard only; never on
   Normal's first course). Rest pads (static) between hard links: a fall returns you to the last static pad.
4. **Shape it** (GDD 09 "Course shape"): sketch it first as one idea in four beats (introduce, develop,
   twist, conclude) on a path that turns, climbs or drops, in runs of 2-4 hops split by rest pads, gaps of
   different lengths, the goal visible from the start, an optional branch with a way back.
5. `validate(hazard_rects)` and `shape_issues()` must both return nothing (a unit test per placed course).
   Never mire, roots, a spore trap or a Bind source on a takeoff or landing.
6. Bot: append `course.bot_waypoints()` to the route (field or dungeon `route()`); enemies never cross a course.
7. Check: a gallery-style render of the course from the game camera (Vulkan), then the bot crossing
   (`jump_gallery.gd -- - cross`, or the region's bot run once it is on the route).

## Lessons (step 124)
- Platforms move in **local** space (`position`, `_home`, `end_b`); mixing in `global_position` put a sunk
  pad's body at the world origin and the bot fell through the risen pad.
- The bot needs the log's pause to fit landing + run-up + flight: `LOG_PAUSE` 2 s with 1.2 s left at takeoff;
  a sinking pad before a log is jumped only when the log is 0.5-0.9 s from arriving.
- Pool water must be dark and far from grass green, or the drop doesn't read from the high camera; the
  marker over the pool sits on the water surface (`surface_y`), not the bed.
- Only `JumpPlatform` carries whoever stands on it: any other moving floor needs `collision_layer |= Combatant.CARRIER_LAYER` (step 683).
- Moving platforms need no hand smoothing: `JumpPlatform` turns physics interpolation on for itself (it is off in the world by default, step 389).
- The bot walks links in list order: an optional branch is linked out *and back* in route order
  (`shaped()`), or the bot walks across the pool to it and falls forever (step 124b).
- A test that adds a course to the tree must `free()` it (not `queue_free`): later tests in the same
  frame hit its bodies (step 27's blast test did).
- A long run-up hop never takes off from a CRUMBLE cap: it gives way before the run-up ends and the bot
  falls forever (repeated falls stack Poison until even the immortal bot dies; step 145).
- In a dungeon (step 145, `BlightrootCourses`): the pool is one rect of `f` cells (no other cell inside it,
  or standing there is a fall); `is_blocked` returns true on `f`; ramp feet sit off the pool on floor. Pads can
  start under the pool (`raised = false`, `rise()`) and a vent can die (`stop_vent()`); split links into legs
  (`set_meta("legs")`) so the route walks one at a time, and keep a way back both ways after anything that
  kills a lift.
- Pads outside a course (step 202, the Matriarch's Bog Flood, `GloamMatriarch._make_flood_pads`): a lone
  `JumpPlatform.make(STATIC, ...)` with `skin = "fen"`, `raised = false` before it enters the tree, `rise()` to bring it up and
  `sink(warn)` to take it away (it shakes `warn` s first: a cue besides colour). A floor hazard with `safe_above`
  below the pad top treats pad and jump as safe. The bot hops by pressing jump within 3.6 m and steering in the air
  (`smoke_arena._hollow_phase`); never `Input.action_release(jump)` every frame, it cancels the jump bot's courses (step 202 cost a run).
- Saltmere's Broken Aqueduct (step 567, `saltmere_courses.gd`) is the model for a course over a real river: `k` cells (water with no
  wall), `pool` and `pool_y` set by hand over the river's own water, and the walls put back round it except at the way in.
  A rise near 1 m needs a gap of about 1.8 m or more: at 1.5 m the jumper meets the ledge's side before clearing it. A platform's look is
  `JumpPlatform.dress`. From the track the camera only sees about 9 m ahead: show a far goal with one short `frame_room` glimpse.
- A climb round a tower (step 671, `WaysideRuin.tower`): place steps by angle until the gap is right, and let a sliding step (`make_log`) be in
  reach at **both** ends, since the crumbling step before it won't wait. Pads one turn up need short undersides (`HANG`) or you hit your head.
  Fold away the steps of the next turn (`AHEAD`) and let the pitch follow the side you are on (`view_of`); test it with sight lines, not renders. Look at it with `UNDRAWN=1` and `--fixed-fps 60` on `wayside_shot.gd`, which then draws only the frames it saves.
