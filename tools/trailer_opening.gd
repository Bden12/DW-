class_name TrailerOpening
extends TitleFilm
## The trailer's opening (step 590): one duel, told in shots, on the beats of its music. A Cindrel wakes; a Warcaller walks in
## under the moon; they stalk, they run, they meet on the drop; it is thrown; its ember takes the blade and it goes back in.
## Trailer only: recorded by tools/trailer_film.gd (`open duel`), never played in the game.
## Why it moves better than a list of poses: nobody is ever slid. Each fighter has a speed that eases toward what the shot asks
## (`_go`), its place is the sum of that speed, and its legs get the speed it really has. No held wind-up is used either: the game
## makes those tremble (a warning in play, a stutter in a quiet wide shot).
## Along x: the fox on the left looking right. Times are beats of 117.5 bpm.

const BEAT := 60.0 / 117.5
const WALK := 7.0          # the two of them and the moon
const RUN := 12.0
const BULL := 13.5
const CLOSE := 15.0
const CLASH := 16.0        # the drop
const DUCK := 17.75
const SWEEP := 18.6
const FLURRY := 19.6
const CUTS := [20.0, 21.0, 22.0]
const ANSWER := 23.0
const THROWN := 24.0
const KINDLE := 26.0
const LIT := 27.5
const DASH := 29.25
const BACK := 30.75
const HIT := 32.0
const EMBER_LIGHT := Color(1.0, 0.5, 0.14)

var _fox: Actor
var _bull: Actor
var _burn: GPUParticles3D
var _f := Vector3(-6.0, 0, 0)      # where each stands
var _b := Vector3(6.0, 0, 0)
var _fv := 0.0                     # how fast each goes forward, and how fast the shot wants it to
var _bv := 0.0
var _f_to := 0.0
var _b_to := 0.0
var _f_k := 5.0                    # how quickly it gets there
var _b_k := 5.0
var _f_was := Vector3.ZERO
var _b_was := Vector3.ZERO
var _follow: Actor                 # the shot rides along with this one
var _near := 0.0


func film_name() -> String:
	return "trailer_opening"


func _bt(b: float) -> float:
	return b * BEAT


## A shot in beats. `keys` times are beats too.
func _take(b0: float, b1: float, keys: Array, opts := {}) -> void:
	var out := []
	for k in keys:
		out.append([_bt(k[0]), k[1], k[2], k[3]])
	shot(_bt(b0), _bt(b1), out, opts)


func _at(b: float, what: Callable) -> void:
	cue(_bt(b), what)


## A blow whose contact lands on beat `b`.
func _strike(b: float, who: Callable, move: String, secs: float) -> void:
	cue(_bt(b) - CreatureModel.contact_time(move, secs), func(): (who.call() as Actor).act(move, secs))


func _script() -> void:
	length = _bt(HIT) + 1.2
	_build_stones()
	_fox = hero(SliceContent.cindrel(), "Longblade")
	_bull = beast("Warcaller", 1.25)
	_burn = flames(Vector3(0, 0, -0.92), 0.16, 64, 0.16, Vector3.ZERO, _fox.get_meta(&"weapon"))
	_burn.lifetime = 0.4
	_burn.fixed_fps = 240
	_burn.local_coords = true     # it stays on the blade: left behind by a runner it falls apart into puffs
	var along: ParticleProcessMaterial = _burn.process_material
	along.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	along.emission_box_extents = Vector3(0.03, 0.03, 0.3)
	along.direction = Vector3(0, 0.9, 0.4)      # up, and swept back a little
	var air := embers(70, Vector3(0.6, 0.25, 0), Vector3(9, 2.0, 5), Color(0.6, 0.8, 1.0))

	# 1. Someone wakes.
	_take(0, 4, [[0, Vector3(-4.62, 0.86, 1.02), Vector3(-6.0, 0.98, 0.02), 31.0], [4, Vector3(-4.78, 1.06, 0.84), Vector3(-6.0, 1.16, 0.0), 29.0]],
		{"hand": 0.0, "focus": 2.6, "ease": "io"})
	# 2. Somebody big has come.
	_take(4, WALK, [[4, Vector3(-8.7, 1.05, 1.05), Vector3(3.0, 2.0, -0.15), 30.0], [WALK, Vector3(-8.35, 1.25, 0.95), Vector3(3.0, 2.0, -0.15), 28.0]],
		{"hand": 0.0, "near": 3.2})
	# 3. They walk; the moon between them.
	_take(WALK, RUN, [[WALK, Vector3(-0.8, 0.5, 13.6), Vector3(0.4, 2.1, 0.0), 32.5], [RUN, Vector3(0.9, 0.62, 9.2), Vector3(0.35, 1.8, 0.0), 32.0]], {"hand": 0.0})
	# 4-5. They run. The camera runs with them.
	_take(RUN, BULL, [[RUN, Vector3(2.9, 0.42, 2.5), Vector3(0.1, 0.95, 0.0), 40.0], [BULL, Vector3(2.0, 0.5, 2.9), Vector3(0.2, 0.95, 0.0), 40.0]],
		{"hand": 0.012, "ride": "fox"})
	_take(BULL, CLOSE, [[BULL, Vector3(-5.2, 0.4, 1.9), Vector3(0, 2.0, 0.0), 42.0], [CLOSE, Vector3(-4.2, 0.45, 1.7), Vector3(0, 2.1, 0.0), 44.0]],
		{"hand": 0.012, "ride": "bull"})
	# 6. The drop: blade on spear, and time stops for it.
	_take(CLOSE, DUCK, [[CLOSE, Vector3(-1.5, 0.75, 7.6), Vector3(-0.9, 1.7, 0.0), 40.0], [CLASH, Vector3(-1.2, 0.8, 5.9), Vector3(-0.85, 1.55, 0.0), 38.0],
		[DUCK, Vector3(-0.3, 0.9, 5.3), Vector3(-1.3, 1.5, 0.0), 40.0]], {"hand": 0.008})
	# 7. The spear comes round; it goes over it.
	_take(DUCK, FLURRY, [[DUCK, Vector3(1.9, 0.45, 5.6), Vector3(-1.6, 1.85, 0.0), 44.0], [FLURRY, Vector3(0.7, 0.55, 5.8), Vector3(-1.6, 1.75, 0.0), 44.0]], {"hand": 0.012})
	# 8. Three cuts, the camera coming round with them.
	_take(FLURRY, ANSWER, [[FLURRY, Vector3(-5.4, 0.7, 3.7), Vector3(-1.2, 1.75, 0.0), 42.0], [21.2, Vector3(-3.0, 0.65, 5.2), Vector3(-0.8, 1.75, 0.0), 42.0],
		[ANSWER, Vector3(-0.2, 0.7, 5.8), Vector3(-0.2, 1.8, 0.0), 42.0]], {"hand": 0.012})
	# 9. The answer.
	_take(ANSWER, KINDLE, [[ANSWER, Vector3(-6.2, 0.5, 3.6), Vector3(-0.6, 1.7, 0.0), 42.0], [THROWN, Vector3(-6.6, 0.5, 3.5), Vector3(-1.2, 1.6, 0.0), 42.0],
		[KINDLE, Vector3(-8.6, 0.55, 3.0), Vector3(-5.6, 0.95, 0.0), 42.0]], {"hand": 0.012})
	# 10. The ember.
	_take(KINDLE, DASH, [[KINDLE, Vector3(-5.05, 0.72, 1.35), Vector3(-6.9, 0.98, 0.0), 34.0], [DASH, Vector3(-5.35, 0.92, 1.05), Vector3(-6.9, 1.15, 0.0), 32.0]],
		{"hand": 0.0, "focus": 3.4, "ease": "io"})
	# 11-12. Back in.
	_take(DASH, BACK, [[DASH, Vector3(3.2, 0.4, 2.0), Vector3(0.0, 1.0, 0.0), 42.0], [BACK, Vector3(2.4, 0.45, 2.5), Vector3(0.1, 1.05, 0.0), 42.0]],
		{"hand": 0.014, "ride": "fox"})
	_take(BACK, HIT + 3, [[BACK, Vector3(5.3, 1.1, 3.1), Vector3(-1.6, 2.0, 0.0), 42.0], [HIT, Vector3(4.7, 1.2, 2.9), Vector3(-1.0, 2.4, 0.0), 42.0]], {"hand": 0.012})

	_at(0, func():
		go_to("stones", _CLOSE)
		_stand_at(-6.0, 6.0)
		air.emitting = true
		_fox.act("evo_wake", 2.5))
	_at(4, func():
		mood(_FAR)
		_fox.model.reset()
		_stand_at(-6.0, 5.4)
		_bull.model.in_stride(1.5)
		_bv = 1.5
		_b_to = 1.5)
	_at(WALK, func():
		mood(_WIDE)
		_stand_at(-5.6, 6.9)
		_fox.model.in_stride(1.35)
		_bull.model.in_stride(1.5)
		_fv = 1.35
		_f_to = 1.35
		_bv = 1.5
		_b_to = 1.5)
	_at(WALK + 4.0, func():    # they lean into it, then go: still five metres apart at the cut
		_f_k = 3.0
		_b_k = 2.4
		_f_to = 6.5
		_b_to = 5.0)
	_at(RUN, func():
		mood(_SIDE)
		_stand_at(-8.2, 9.0)
		_fox.model.in_stride(8.0)
		_fv = 8.0
		_f_to = 8.4)
	_at(BULL, func():
		mood(_CHARGE)
		_stand_at(-8.0, 9.4)
		_bull.model.in_stride(6.2)
		_bv = 6.2
		_b_to = 6.6)
	_at(CLOSE, func():
		mood(_SIDE)
		_stand_at(-5.75, 3.0)
		_fv = 7.6
		_f_to = 7.6
		_bv = 3.8
		_b_to = 3.6
		_f_k = 5.0
		_b_k = 5.0)
	_strike(CLASH, func(): return _fox, "lb_cut", 1.05)
	_strike(CLASH, func(): return _bull, "wc_thrust", 1.1)
	_at(CLASH, func():
		_f_to = 0.0
		_b_to = 0.0
		_fv = 0.0
		_bv = 0.0
		slash(_f + Vector3(0.5, 1.25, 0), -PI * 0.5, 0.35, Color(1.0, 0.75, 0.4), 1.7)
		_blow(_f + Vector3(1.15, 1.4, 0.25), 0.9)
		dust((_f + _b) * 0.5 + Vector3(0, 0.1, 0), 34, 6.0, Color(0.16, 0.18, 0.22), 1.2, 1.4)
		slow(0.08, 40.0))
	_at(CLASH + 0.75, func(): slow(1.0, 9.0))
	_at(CLASH + 1.05, func():
		_fox.act("gh_hop_back", 0.6)
		_hop(_f + Vector3(-1.55, 0, 0), 0.45, 0.42))
	_at(DUCK - 0.45, func():
		_b_k = 9.0
		_b_to = 2.9)
	_at(SWEEP, func(): _b_to = 0.0)
	_strike(SWEEP, func(): return _bull, "wc_sweep", 1.0)
	_at(SWEEP, func(): slash(_b + Vector3(-0.4, 0.75, 0), PI * 0.5, 0.0, Color(0.7, 0.85, 1.0), 2.4))
	_at(SWEEP - 0.4, func():
		_fox.act("evo_leap", 0.75)
		_hop(Vector3(-2.35, 0, 0), 1.35, 0.62))
	_at(FLURRY, func(): mood(_BULL))
	_strike(CUTS[0], func(): return _fox, "lb_cut", 0.62)
	_strike(CUTS[1], func(): return _fox, "lb_back", 0.62)
	_strike(CUTS[2], func(): return _fox, "lb_rise", 0.95)
	for i in 3:
		_at(CUTS[i], func():
			var last := i == 2
			slash(_f + Vector3(0.5, 1.2, 0), -PI * 0.5, [0.35, -0.3, 1.2][i], Color(1.0, 0.75, 0.4), 1.9 if last else 1.6, i != 1)
			_blow(_f + Vector3(1.4, 1.5, 0.2), 0.75 if last else 0.45)
			_bull.act("hit", 0.6 if last else 0.42)
			_bv = -3.4 if last else -2.0
			_b_to = 0.0
			_fv = 2.6 if not last else 1.2      # it steps in with every cut
			_f_to = 0.0)
	_at(ANSWER, func():
		mood(_SIDE)
		_stand_at(-1.9, 0.9)
		_b_to = 2.4)
	_strike(THROWN, func(): return _bull, "wc_sweep2", 1.15)
	_at(THROWN, func():
		_b_to = 0.0
		slash(_b + Vector3(-0.5, 1.2, 0), PI * 0.5, 0.25, Color(0.7, 0.85, 1.0), 2.4, false)
		_blow(_f + Vector3(0.5, 1.2, 0.2), 0.85)
		_fox.act("hit", 0.7)
		_hop(Vector3(-5.4, 0, 0), 1.0, 0.62)
		slow(0.3, 40.0))
	_at(THROWN + 0.3, func(): slow(1.0, 10.0))
	_at(THROWN + 1.15, func():
		_fox.act("evo_land", 1.9)
		jolt(0.4)
		_fv = -3.4
		_f_to = 0.0
		_f_k = 4.5
		dust(_f + Vector3(0, 0.1, 0), 26, 4.0, Color(0.16, 0.17, 0.2), 1.3))
	_at(KINDLE, func():
		mood(_CLOSE)
		_stand_at(-6.9, 5.0)
		_fox.act("evo_gather", 1.7))
	_at(LIT, func():
		_burn.emitting = true
		spray(_f + Vector3(0.5, 1.1, 0), 50, 5.0, 90.0, 0.8)
		glint(_f + Vector3(0.6, 1.2, 0.4), EMBER_LIGHT, 2.6, 7.0, 0.6)
		jolt(0.25))
	_at(DASH, func():
		mood(_SIDE)
		_stand_at(-8.6, 9.0)
		_fox.model.reset()
		_fox.model.in_stride(8.6)
		_fv = 8.6
		_f_to = 9.0)
	_at(BACK, func():
		mood(_CLOSE)
		_stand_at(-6.6, 1.6)
		_fv = 8.0
		_f_to = 8.0
		_bull.act("wc_sweep", 1.0))
	_at(BACK + 0.3, func():
		_hop(Vector3(0.05, 1.5, 0), 0.9, _bt(HIT - BACK - 0.3)))
	_strike(HIT, func(): return _fox, "lb_charge", 1.05)


# --- Getting about ------------------------------------------------------------------------------------

func _stand_at(fox: float, bull: float) -> void:
	_f = Vector3(fox, 0, 0)
	_b = Vector3(bull, 0, 0)
	_f_was = _f
	_b_was = _b
	_fv = 0.0
	_bv = 0.0
	_f_to = 0.0
	_b_to = 0.0
	_f_k = 5.0
	_b_k = 5.0


## The fox off the ground to `to`, `high` at the top, over `secs` of body time.
func _hop(to: Vector3, high: float, secs: float) -> void:
	var from := _f
	_fv = 0.0
	_f_to = 0.0
	over(secs, func(u: float): _f = arc(from, to, high, u))


func _blow(at: Vector3, k: float) -> void:
	jolt(k)
	glint(at, Color(1.0, 0.75, 0.4), 9.0 * k + 3.0, 9.0, 0.4)
	spray(at, int(110 * k), 9.0, 180.0, 0.7)


func _tick(dt: float) -> void:
	var b := t / BEAT
	if _fox.model.skin and b < 4.0:
		_fox.model.skin.hold_blinks()
		_fox.model.skin.lids = 1.0 - smoothstep(1.25, 1.62, t)
	_fv = lerpf(_fv, _f_to, 1.0 - exp(-_f_k * dt))
	_bv = lerpf(_bv, _b_to, 1.0 - exp(-_b_k * dt))
	_f.x += _fv * dt
	_b.x -= _bv * dt
	# The legs get what the body really did.
	put(_fox, _f, Vector3.RIGHT, (_f.x - _f_was.x) / dt if dt > 0.0 and _f.y < 0.02 else 0.0)
	put(_bull, _b, Vector3.LEFT, (_b_was.x - _b.x) / dt if dt > 0.0 else 0.0)
	_f_was = _f
	_b_was = _b
	var lit := ramp(_bt(LIT), _bt(LIT + 0.7))
	core.light_color = EMBER_LIGHT
	core.omni_range = 6.0
	core.position = _f + Vector3(0.7, 1.0, 0.45)
	core.light_energy = 0.7 * (1.0 - step_at(_bt(4))) + 1.25 * lit * (0.88 + 0.12 * sin(t * 19.0))
	if b >= HIT - 0.2:
		white = maxf(white, ramp(_bt(HIT - 0.2), _bt(HIT)))


func _place_camera(delta: float) -> void:
	var o: Dictionary = _shot_now().get("opts", {})
	var who: String = o.get("ride", "")
	anchor = Vector3(_f.x, 0, 0) if who == "fox" else Vector3(_b.x, 0, 0) if who == "bull" else Vector3.ZERO
	super(delta)
	var lens := camera.attributes as CameraAttributesPractical
	var near: float = o.get("near", 0.0)
	lens.dof_blur_near_enabled = near > 0.0
	lens.dof_blur_near_distance = near
	lens.dof_blur_near_transition = maxf(near * 0.7, 0.3)


# --- The place ----------------------------------------------------------------------------------------

const _NIGHT := {"zenith": Color(0.012, 0.02, 0.06), "horizon": Color(0.12, 0.18, 0.34), "cloud": Color(0.14, 0.18, 0.32), "stars": 1.0, "ridge": 0.07,
	"lift": 1.0, "moon": 1.0, "moon_size": 0.17, "moon_dir": Vector3(0.0, 0.17, -1.0), "glow_at_horizon": 0.0}
const _NIGHT_AHEAD := {"zenith": Color(0.012, 0.02, 0.06), "horizon": Color(0.12, 0.18, 0.34), "cloud": Color(0.14, 0.18, 0.32), "stars": 1.0, "ridge": 0.05,
	"lift": 1.0, "moon": 1.0, "moon_size": 0.15, "moon_dir": Vector3(1.0, 0.13, -0.1), "glow_at_horizon": 0.0}
const _FOG := [Color(0.07, 0.1, 0.19), 0.02]
const _AIR := [Color(0.35, 0.45, 0.75), 0.4]
const _WIDE := {"sky": _NIGHT, "fog": _FOG, "air": [Color(0.35, 0.45, 0.75), 0.3], "key": [Color(0.75, 0.84, 1.0), Vector3(0.3, 1.0, -4.0), 2.1],
	"rim": [Color(0.55, 0.66, 1.0), Vector3(-0.5, 1.6, 4.0), 0.75]}
const _CLOSE := {"sky": _NIGHT, "fog": _FOG, "air": _AIR, "key": [Color(0.75, 0.84, 1.0), Vector3(-0.6, 1.8, -4.0), 2.2],
	"rim": [Color(1.0, 0.8, 0.6), Vector3(3.5, 1.4, 2.6), 0.55]}
const _FAR := {"sky": _NIGHT_AHEAD, "fog": _FOG, "air": _AIR, "key": [Color(0.75, 0.84, 1.0), Vector3(4.0, 1.5, -0.6), 2.6],
	"rim": [Color(0.8, 0.86, 1.0), Vector3(-2.5, 1.6, 3.0), 0.3]}
const _BULL := {"sky": _NIGHT, "fog": _FOG, "air": _AIR, "key": [Color(0.75, 0.84, 1.0), Vector3(1.5, 1.9, -4.0), 2.4],
	"rim": [Color(0.8, 0.86, 1.0), Vector3(-3.5, 1.2, 2.6), 0.6]}
const _CHARGE := {"sky": _NIGHT_AHEAD, "fog": _FOG, "air": _AIR, "key": [Color(0.75, 0.84, 1.0), Vector3(3.0, 1.9, -2.6), 2.6],
	"rim": [Color(0.8, 0.86, 1.0), Vector3(-3.5, 1.4, 2.0), 0.65]}
const _SIDE := {"sky": _NIGHT, "fog": _FOG, "air": _AIR, "key": [Color(0.75, 0.84, 1.0), Vector3(0.8, 1.6, -4.0), 2.4],
	"rim": [Color(0.8, 0.86, 1.0), Vector3(-1.5, 2.0, 4.0), 0.55]}


func _build_stones() -> void:
	var n := place("stones")
	var th := SaltmereFlats.THEME.duplicate()
	ground_of(n, th)
	grass(n, th.tuft, strip(4600, 0.0, 19.0, 13.0, -24.0, 0.6, 1.3))
	grass(n, th.reeds, strip(260, 5.0, 14.0, 8.0, -14.0, 0.9, 1.5))
	var up := []
	for a in [-1.4, -1.12, -0.86, 0.92, 1.18, 1.45, 1.8, -1.75]:
		var s := _rng.randf_range(0.8, 1.15)
		up.append(Transform3D(Basis(Vector3.BACK, _rng.randf_range(-0.09, 0.09)) * Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(0.42 * s, 2.3 * s, 0.4 * s)),
			Vector3(sin(a) * 11.0, -0.1, -cos(a) * 9.5)))
	many(n, FieldKit.mesh(&"boulder_l", th), FieldKit.material("rock", th), up)
	trees(n, th, FieldKit.TREES, strip(20, 16.0, 40.0, -14.0, -45.0, 1.0, 1.5))
