# Enemy kinds: special types

Part of the `enemy-kind` skill; `SKILL.md` says when to read this.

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
- Every kind takes part through its pattern and role, with nothing to add: basic wind-ups, strings and plain shots
  book their own landing (a **special** must book itself: next section), melee slots open on a pinned player, shooters (`is_shooter`)
  spread into a crossfire, brute/guard patterns enrage and skirmish/flock patterns falter on morale.
  A new pattern that should join the crossfire calls `_crossfire()`; one that should enrage or
  falter goes in `GroupTactics.morale`.
- A new field kind that should react: a pair in `GroupTactics.REACTIONS` and a branch in `react`;
  a reaction's damage must wait for a red circle (`REACT_WARN`).
- A new class_name in a fresh container: `check.sh` imports it by itself (step 363); running Godot directly, run `tools/sh/import.sh` first, or every
  script fails to parse.
- **A boss method can shadow an `Enemy` one** (step 44: `_dive` and `_surface` already exist in
  `enemy.gd` with other signatures: a parse error that breaks every script). Check names first:
  `for n in $(grep -oE "^(func|var|const) [a-zA-Z_]+" <file> | awk '{print $2}'); do grep -qE "^(func|var|const|static func) $n\b" scripts/enemies/enemy.gd scripts/combat/combatant.gd && echo CLASH $n; done`.
- **A boss that leaves the `enemies` group** (submerged, burrowed) is still in its room's group:
  tools that wait for it (`screenshot.gd`) must look in `room.group_name()`.

## Jobs: what it does while it waits (step 566, GDD 17 H)
- Give a new kind its jobs in `pack_roles`. `herder` and `zoner` only suit a kind with a shot pose (`BASIC` "shot"); every region's recipes need a few zoners (`test_step566` counts them).
- A pattern with a waiting branch calls `_token("melee")` **first**, then `_wait_turn(to)`: a wait that stops asking loses its place in the queue after `WANT_KEEP` s. A new melee pattern also goes in `GroupTactics.BLOCK_PATTERNS`.
- Anything new that lies on the ground and hurts must show up in `GroupTactics.circles` or `lines`, or the way out ignores it.
- An attack nobody waits for (a herding shot) calls `GroupTactics.book` itself: `_fit` claims the next turn when it is refused.
- Check: `parry_audit.gd` with and without `jobs=0` (its last line counts the jobs), and `render.sh fence_shot <region> out.png`.

## A job of its own (step 580, GDD 17 H, KindJob)
- Every kind that waits has a row in `KindJob.JOBS` (`test_step580` checks it); commanders, their helpers and bosses have none. An evolved kind keeps its parent's job with one change in its row.
- A new job is one inner class with `ready_to`, `start`, `step` (false when done), `stop`; `struck` defaults to `caught_out`. `beat` = finish this short pose first; `locked` = red is showing or it is out of its place: its turn waits.
- Pushes go through `book_push`, blows through `book_blow` + `show_blow` + `blow` (light, red, guardable). Nothing red without a booking.
- **A callback that outlives the job** (a travel's `then`, a prop's `ripe`) must be a lambda: `KindJob` is `RefCounted`, and a bare method doesn't keep it alive, so the callback silently never comes (the mouthful's friend stayed untouchable).
- Check: `parry_audit.gd` with and without `kindjobs=0`; `stir=1 spoil=1` gives jobs something to work on (hurt, fallen, stunned friends, loose shards) and spoils some.

## Attack timing: a new special books its contact (step 562, GDD 17 H)
Two enemies' contacts on one player are `Tuning.CONTACT_GAP[mode]` apart or land as one, and at most `SPECIAL_TOKENS` red shapes lie on
them at once. A special that doesn't book breaks both for the whole crowd. In its function, after the geometry and **before any side
effect** (state, telegraph, counter, sound):
- Lands as its tell ends: `tell = _book_tell(tell, centre)` (no centre for a line or cone), then `if tell < 0.0: return`. The tell comes
  back longer when the crowd's rhythm needs it; -1 means it can't start now (the slot is given back, `_start_special` puts the turn
  counters back and it retries). Draw and animate with the returned tell.
- Lands later, or more than once: `_book(tell, hits, shapes, sure)` with `[first, last]` spans and `[shown, lands, centre, how many]`
  shapes, in seconds from now with the unheld tell. A run's contact is `tell + _run_reach(from, dir, length, speed, radius)`; scale its
  speed by `_beat_pace(...)` at launch. A moving pattern books one span from first to last. No blow (a field, clouds): `hits` is `[]`.
- Its tell can't be held (a snare's own ring): `_fit([part], 0.0)`, and `_refuse` below 0. Never `fits` then `_refuse`: only `_fit`
  gives an enemy that has waited `TOKEN_STARVE` s its turn (a Rootstalker once went a whole fight without its snare).
- `sure` true if it lands even when the enemy is stunned meanwhile (its `landed` handler only checks `is_dead`).
- A mate joins in: ask `_slot_free()`, book both parts in **one** `_fit([GroupTactics.part(a, ...), GroupTactics.part(b, ...)])` with the
  same `lands` (a pair) or a gap apart (a relay), and the mate starts with `if not _joins(): return` (its own special slot).
- Aim circles with `_circle_spot(lands)`, not `target.global_position`: it cuts off your path when another's circle is already on you.
- A new turn counter goes in `Enemy.TURNS`. Something nobody times (a mine, a death flare): `GroupTactics.mark`.
- Check: `parry_audit.gd -- solo=<Kind> why=1` prints nothing under "off its booking"; then its recipes: 0% bad, over 2 at most.
Bosses, siege walkers on wards and Rampagers on enemies aren't booked (`_books()`).

## A second special that alternates (step 74)
- Profile keys `<move>_every` (every Nth special swaps in the new move), plus its own lengths, widths, times and `<move>_mult`; `_start_special` branches on the counter. Templates: Siltmaw `_heave` (a red lane that fills over the tell, the body tunnels along it with `_begin_travel`, the burst is queued) and Brinecrab `_scuttle` (crouch tell over a red lane, a fast side-step, then `_scuttle_sweep`).
- Ask `_wall_ahead` before drawing a lane and shorten it (or flip the side) so the telegraph shows what really happens; keep `is_inside_tree()` / `is_dead()` guards in queued callbacks.
- Keyed moves need `KEYS`, `CONTACT` and, for a held tell, `HOLDS` entries in `EnemyMoves`; the blow lands on the contact frame (the Sluiceguard's `sg_swing` is 0.9).
- A guarded/armoured kind overrides `modify_incoming` (see `sluiceguard.gd`): numbers in `Tuning`, a visible state (the steel-blue bubble: blue is never a danger colour) and a text cue when it matters.

## Evolved kinds (step 125)
- A kind with `base: "<Parent>"` in `EnemyProfiles.DATA` gets the parent's profile with its own keys on top (`of` resolves and caches). Give it its own `SliceContent.ENEMIES` row (stats and growth above the parent's), an `Encounter.ROLES` entry and, if the parent has one, a `Tuning.KIND_HP` entry: without them HP falls far below the parent's.
- Its own moves: copy the parent's keys under a new prefix, retimed and reshaped, and map them in `moves` (parent name → own); add `BASIC`, `HOLDS`, `CONTACT` rows. Its own sounds via `sounds` (parent name → own), and the parent's brain calls `_snd(...)`.
- A parent special that hard-codes its element, colour, sound or partner kind must read it from the profile or `kind` (`_special_elem`, `_free_allies(kind, ...)`): otherwise the evolved kind silently plays the parent's.
- The change is a profile flag the parent's code branches on (`dive_spores`, `jet_status`, `clam_style`) plus a second special by `<move>_every` (`rain_every`, `roots_every`).
- A commander kind (step 126, Bogmarshal): the parent's squad code is shared, so a squad move that sinks or sends members must work through each member's own callbacks (`_burrow_go` / `_burrow_up`: `_begin_travel` with a `then`, a watchdog timer, `_burrow_gen`) so it survives the commander; `_set_buried` drops the melee token, so ask for it again when surfacing. Check commanders through `EnemyProfiles.is_commander`, never `"Warcaller"`.
- Model: `_r_<id>()` calls the parent's rig, the Blender builder calls the parent's with switches off for what it replaces (`stormwing(c, crest=False, edge=False)`); re-export `rig.json`. A flyer copies the parent's `hitbox_audit` `KNOWN` note.

## Region 3's evolved experiments (step 222, R3-07)
Voltoad / Splicerling / Cablestalker evolve the region 2 trio (`family: "experiment"`, Thunder). Pieces to copy:
- A pool that changes what it does: `FloorHazard.shock_puddle` (`charged` TOXIC, group `shock_puddles`; `Enemy.in_puddle`); `Enemy.shock_player(pc, n)` is the one way an enemy adds Shock (a latched Splicerling makes it count +1, meta `conductive_until`).
- A second special by `croak_every` (`_croak`: red `AttackTelegraph.line`s chained puddle to puddle, then the arc). It waits (leaps instead) while no puddle lies.
- MP drain: `drain_mp` in the latch tick (`_drain_mp`). A tank is an `EggCluster` with `style "tank"` (`place_tank`, drains `TANK_DRAIN` s once armed).
- Cable drag: `_cable_start/_cable_step` (not `_drag`: a subclass owns that name); goes toward the nearest laser line (<10 m) else the nearest ally and stops at `LaserHazard.danger_near` (warn line). `under_style "conduit"` swaps the ridge for a sparking line.
- Region 3's set: `Encounter.SETS.aetherworks` (`aw_*`, `budget_mult` 1.25 via `Encounter.set_budget`); `Encounter.lasers_allowed` / `roots_allowed` keep Cablestalkers out of laser and Bind rooms on Normal. Not built yet: the junction-box surfacing prop and authored conduit paths (R3-08/13); the set has no robots until R3-05/06.

## Region 4's Ascended batch 2 (step 304, R4-07)
Aurorawing / Zenith Marshal / Starmote evolve Sporewing / Bogmarshal / Splicerling (`family: ""`: not an experiment, so no Burn weakness and no lab unlock; set it explicitly, since `base` inherits it). Pieces to copy:
- A wall that waits for its warning: `Enemy._aurora` draws red `AttackTelegraph.line`s, and each line's `landed` stands an `AuroraCurtain` (`scripts/world/aurora_curtain.gd`: Chill + a share on touch, once per gap, `advance(delta, players)` for tests). Second special by `curtain_every`.
- An aspect on a pack: `Enemy._give_aspect(banner)` sets `meta aspect` (cycles Sun/Moon/Star) and `WarBanner.tint_cloth`; `_deal` calls `_aspect_hit` for any member whose `aspect()` is its squad's standing banner within `aspect_radius`. Moon only pulls, never past the striker (edge rule).
- A death that arms the rest: `_starmote_chain` (from `_on_died`) -> `start_flare` (red ring, then a blast on whoever is in it; a mote dead before the ring fills never blasts). Husk look: `EggCluster.place_husk`.
- Brain names, not parent names, key `moves` and `sounds` (Zenith maps the Warcaller's `wc_*`, Aurorawing the Stormwing's `sw_*`, Starmote the Leechling's `lt_*`); a sound played with a bare `Sfx.play("name")` ignores `sounds`, so route it through `_snd`.

## Latch and egg clusters (step 127)
A kind that clings (Leechling): `Latch` (`scripts/enemies/latch.gd`) holds seats, drain share and shake rules; the host needs `latch_drain`. Player attacks call `Latch.shake` (`swing`, `shoot`, charged). Hatching kinds come from `EggCluster` (`scripts/world/egg_cluster.gd`; GDD 08 New kinds 1).

## A grappler that springs a hazard (step 128)
The Rootstalker's grab reuses a hazard rather than a telegraph: `FloorHazard.root_snare` is the grasping roots,
one-shot and sprung on creation, so its ring, sounds, Bind and refresh rule are the dungeon's. Gate any Bind source
that can repeat (`Enemy.grab_free`: not while Bound, a grace after), or two of them chain it. A region's recipes
(`fen_*`) name their commander with `commander_kind`; never write `"Warcaller"` in recipe or test code, use
`EnemyProfiles.is_commander`. Unit tests move no bodies: check a travel's end (`_travel` dir × speed × left), not
the position.

## Region 4's Ascended batch 3 (step 312, R4-08)
Comet Toad / Voidstalker / Prism Sentry evolve Voltoad / Cablestalker / Sentry (`family: ""`; Prism Sentry also `plates: 0`). Pieces to copy:
- Out of reach mid-move: `_in_air` (like `buried`, but no ripple; `hit_radius()` < 0, children hidden by `_comet_hidden`). `Enemy._comet_*`: crouch tell, a faint ring follows at `comet_speed` within `comet_range`, then locks into a red `AttackTelegraph.circle` (`comet_lock`) whose `landed` lands it; `stun()` calls `_comet_end`. The crater is a timed `StarAnchor`.
- A drag that respects edges: `_edge_goal` probes 16 directions with `_floor_at` (a ray down; tests set `floor_probe`), `drag_run(edge, drag, pad)` stops `edge_pad` m short, and `_cable_step` re-probes ahead. Voidstalker also counts in `Encounter.roots_allowed` (Bind rule).
- A beam that bounces: `_prism` traces with `SunLens.trace` (mirrors group `SunLens.MIRRORS`), draws one red line per leg, damages on the drawn legs, then traces again at fire time: a leg back through the Sentry is a backfire (damage + stun). A Blind status at fire time fizzles the shot.

## Ascended batch 1 (step 311, R4-06): breach, shell, cross
Helper `scripts/enemies/ascended1.gd` (`Ascended1`), called from `Enemy._surface`, `claw_guards(from, shot)`, the `"rake"` special and `_physics_process`.
- **Cloudmaw** (`breach: true`): `_surface` becomes `Ascended1.breach`: a red shadow fills under you; within `breach_probe` m of an isle edge (ground rays via `RoyalGuards.has_ground` / `Enemy.ground_probe`) it is pulled toward the rim and `breach_edge_radius` big. Damage only: `heave_every` 0, `no_shove`. No move may push or drag a player off an isle (PLAN-region4).
- **Shell** (`shell_off`): `claw_guards(from, shot)` catches SHOT/BLAST from every side; the player's `weapon_strike` calls `Ascended1.reflect` (a small unblockable hit back, `reflect_gap`). The Starhook pull (`Starhook.pick_pull`, `PlayerController._try_pull`, Tuning `HOOK_PULL_*`) calls `Ascended1.tear_shell`: Exposed + claw guard down for `shell_off` s, a `ShellPlate` (group `hook_light`) flies to you. The pull moves the thing, never you; same gating as the zip.
- **Cross** (`cross`): a `rake` also calls `Ascended1.cross_partner`: on Hard+ a mate whose bearing from you differs by `cross_angle` dives down its own red line at once.
