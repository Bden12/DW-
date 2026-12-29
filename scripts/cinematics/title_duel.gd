class_name TitleDuel
extends TitleFilm
## Showdown (step 551): a Cindrel and a Warcaller among old stones, under a moon as wide as the space between them. They size each other
## up; it charges; the fox is quick, then it is thrown; its ember takes the blade; they leap, and the picture goes white as they meet.
## Nobody is slid (step 593): `_tick` gives each a place, and its legs get the speed that place really moves at (`_pace`). No held
## wind-up stands in a quiet shot either: the game makes those tremble, a warning in play and a stutter here.
## Along x: the fox on the left looking right, the Warcaller on the right. 100 bpm (0.6 s a beat).

const WAKE := 1.2          # its eyes open
const HORN := 3.0          # the Warcaller, and its horn
const FACE := 4.8          # the two of them and the moon
const CHARGE := 8.4
const THRUST := 9.6
const SWEEP := 10.2
const CUT := 10.8
const CLASH := 11.4        # blade on spear
const THROWN := 12.0
const KINDLE := 13.8        # the blade takes fire
const RUSH := 15.0
const LEAP := 16.2
const HIT := 17.4          # white
const END := 18.7

var _fox: Actor
var _bull: Actor
var _burn: GPUParticles3D
var _air: GPUParticles3D


func film_name() -> String:
	return "title_duel"


func _script() -> void:
	length = END
	_build_stones()
	_fox = hero(SliceContent.cindrel(), "Longblade")
	_bull = beast("Warcaller", 1.25)
	_burn = flames(Vector3(0, 0, -0.92), 0.16, 64, 0.16, Vector3.ZERO, _fox.get_meta(&"weapon"))
	_burn.lifetime = 0.38
	_burn.local_coords = true     # it stays on the blade of a runner
	var along: ParticleProcessMaterial = _burn.process_material      # and along it, clear of the face behind it
	along.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	along.emission_box_extents = Vector3(0.03, 0.03, 0.3)
	along.direction = Vector3(0, 0.9, 0.4)
	_air = embers(60, Vector3(0.6, 0.25, 0), Vector3(8, 2.0, 5), Color(0.6, 0.8, 1.0))

	# 1. The blade, then the eyes over it.
	shot(0.0, HORN, [[0.0, Vector3(-1.75, 0.75, 0.95), Vector3(-3.0, 0.85, 0.1), 32.0],
		[HORN, Vector3(-1.55, 1.12, 0.75), Vector3(-3.0, 1.2, 0.0), 30.0]], {"hand": 0.006, "focus": 2.6})
	# 2. What it is looking at.
	shot(HORN, FACE, [[HORN, Vector3(0.7, 0.5, 1.5), Vector3(3.2, 2.0, 0.0), 44.0],
		[FACE, Vector3(1.0, 0.55, 1.3), Vector3(3.2, 2.35, 0.0), 42.0]], {"hand": 0.01})
	# 3. Both, and the moon.
	shot(FACE, CHARGE, [[FACE, Vector3(-0.2, 1.0, 15.2), Vector3(0.45, 2.3, 0.0), 33.0],
		[CHARGE, Vector3(0.6, 0.65, 9.2), Vector3(0.4, 1.95, 0.0), 34.0]], {"hand": 0.008})
	# 4. It comes: over the fox's shoulder.
	shot(CHARGE, THRUST - 0.25, [[CHARGE, Vector3(-4.9, 1.45, 1.15), Vector3(2.0, 1.6, 0.0), 42.0],
		[THRUST - 0.25, Vector3(-5.2, 1.3, 1.5), Vector3(0.0, 1.7, 0.0), 46.0]], {"hand": 0.03})
	# 5. The spear, and nothing on it. Twice.
	shot(THRUST - 0.25, CUT - 0.15, [[THRUST - 0.25, Vector3(-2.4, 0.8, 6.4), Vector3(-2.4, 1.45, 0.0), 40.0],
		[CUT - 0.15, Vector3(-3.0, 0.7, 5.6), Vector3(-2.8, 1.5, 0.0), 40.0]], {"hand": 0.02})
	# 6. Its turn.
	shot(CUT - 0.15, THROWN, [[CUT - 0.15, Vector3(-4.6, 0.7, 3.6), Vector3(-2.0, 1.5, 0.0), 44.0],
		[THROWN, Vector3(-3.6, 0.9, 3.7), Vector3(-2.0, 1.45, 0.0), 42.0]], {"hand": 0.02, "roll": [0.03, -0.03]})
	# 7. Thrown, and down on its feet.
	shot(THROWN, KINDLE, [[THROWN, Vector3(-8.6, 0.55, 3.6), Vector3(-4.6, 1.5, 0.0), 46.0],
		[THROWN + 0.6, Vector3(-8.3, 0.5, 3.3), Vector3(-6.2, 0.9, 0.0), 42.0],
		[KINDLE, Vector3(-7.7, 0.6, 2.9), Vector3(-6.4, 0.95, 0.0), 38.0]], {"hand": 0.015})
	# 8. The ember.
	shot(KINDLE, RUSH, [[KINDLE, Vector3(-4.7, 0.7, 1.25), Vector3(-6.5, 1.0, 0.0), 36.0],
		[RUSH, Vector3(-4.95, 0.85, 1.05), Vector3(-6.5, 1.15, 0.0), 34.0]], {"hand": 0.008, "focus": 3.4})
	# 9-10. They run: one, the other.
	shot(RUSH, RUSH + 0.6, [[RUSH, Vector3(-5.6, 0.5, 2.9), Vector3(-8.1, 1.05, 0.0), 42.0],
		[RUSH + 0.6, Vector3(-1.6, 0.5, 3.1), Vector3(-3.7, 1.05, 0.0), 42.0]], {"hand": 0.012})
	shot(RUSH + 0.6, LEAP, [[RUSH + 0.6, Vector3(-0.6, 0.5, 2.6), Vector3(4.6, 1.8, 0.0), 44.0],
		[LEAP, Vector3(-1.2, 0.5, 2.6), Vector3(2.4, 1.9, 0.0), 48.0]], {"hand": 0.035})
	# 11. The leap, against the moon.
	shot(LEAP, END, [[LEAP, Vector3(0.0, 0.7, 10.0), Vector3(0.0, 2.4, 0.0), 36.0],
		[HIT, Vector3(0.0, 0.9, 7.6), Vector3(0.0, 2.7, 0.0), 34.0]], {"hand": 0.012})

	cue(0.0, func():
		go_to("stones", _CLOSE)
		_air.emitting = true
		_fox.act("evo_wake", 2.2))
	cue(HORN, func():
		mood(_BULL)
		_bull.act("wc_horn", 1.9))
	cue(HORN + 0.75, func(): jolt(0.35))
	cue(FACE, func():
		mood(_WIDE)
		_fox.model.reset()
		_bull.model.reset()
		_fox.model.in_stride(WALK_FOX)
		_bull.model.in_stride(WALK_BULL))
	cue(CHARGE, func():
		mood(_BULL)
		_bull.model.in_stride(4.0)
		_fox.act("evo_brace", 1.6))
	cue(THRUST - 0.25, func():
		mood(_SIDE)
		_bull.act("wc_thrust", 0.62)
		_fox.act("gh_hop_back", 0.55))
	cue(THRUST, func(): slash(Vector3(-2.4, 1.3, 0.1), -PI * 0.5, 1.4, Color(0.7, 0.85, 1.0), 1.5))
	cue(SWEEP - 0.2, func():
		_bull.act("wc_sweep", 0.66)
		_fox.act("evo_leap", 0.6))
	cue(SWEEP, func(): slash(_bull.position + Vector3(-0.4, 0.8, 0), PI * 0.5, 0.0, Color(0.7, 0.85, 1.0), 2.4))
	cue(CUT - 0.15, func(): _fox.act("lb_cut", 0.44))
	cue(CUT, func():
		slash(_fox.position + Vector3(0.5, 1.2, 0), -PI * 0.5, 0.35, Color(1.0, 0.75, 0.4), 1.7)
		_blow(_fox.position + Vector3(1.4, 1.45, 0.2), 0.45)
		_bull.act("hit", 0.45))
	cue(CLASH - 0.16, func():
		_fox.act("lb_back", 0.5)
		_bull.act("wc_sweep2", 0.6))
	cue(CLASH, func():
		slash(_fox.position + Vector3(0.5, 1.2, 0), -PI * 0.5, -0.4, Color(1.0, 0.75, 0.4), 1.7, false)
		_blow(_fox.position + Vector3(1.25, 1.55, 0.2), 0.7)
		flash(0.3)
		slow(0.18, 30.0))
	cue(CLASH + 0.32, func(): slow(1.0, 14.0))
	cue(THROWN - 0.12, func(): _bull.act("wc_thrust", 0.5))
	cue(THROWN, func():
		mood(_LOW)
		jolt(0.6)
		_fox.act("hit", 0.6))
	cue(THROWN + 0.55, func():
		_fox.act("evo_land", 1.7)
		jolt(0.45)
		dust(Vector3(-6.0, 0.1, 0), 26, 4.0, Color(0.16, 0.17, 0.2), 1.3))
	cue(KINDLE, func():
		mood(_CLOSE)
		_fox.act("evo_gather", 1.25))
	cue(KINDLE + 0.45, func():
		_burn.emitting = true
		spray(_fox.position + Vector3(0.5, 1.1, 0), 40, 5.0, 90.0, 0.8)
		jolt(0.3))
	cue(RUSH, func():
		mood(_SIDE)
		_fox.model.reset()
		_fox.model.in_stride(RUN_FOX))
	cue(RUSH + 0.6, func():
		mood(_BULL)
		_bull.model.reset()
		_bull.model.in_stride(RUN_BULL))
	cue(LEAP, func():
		mood(_WIDE)
		_fox.act("evo_leap", 1.5)
		_bull.act("wc_sweep", 1.2)
		dust(Vector3(-3.4, 0.1, 0), 16, 3.0, Color(0.16, 0.17, 0.2), 1.1)
		dust(Vector3(3.4, 0.1, 0), 20, 3.0, Color(0.16, 0.17, 0.2), 1.4)
		slow(0.55, 12.0))
	cue(HIT - 0.3, func():
		_bull.act("wc_thrust", 0.9)
		_fox.act("lb_charge", 0.7))


const _NIGHT := {"zenith": Color(0.012, 0.02, 0.06), "horizon": Color(0.12, 0.18, 0.34), "cloud": Color(0.14, 0.18, 0.32), "stars": 1.0, "ridge": 0.07,
	"lift": 1.0, "moon": 1.0, "moon_size": 0.17, "moon_dir": Vector3(0.0, 0.17, -1.0), "glow_at_horizon": 0.0}
const _FOG := [Color(0.07, 0.1, 0.19), 0.02]
const _AIR := [Color(0.35, 0.45, 0.75), 0.4]
const _WIDE := {"sky": _NIGHT, "fog": _FOG, "air": [Color(0.35, 0.45, 0.75), 0.22], "key": [Color(0.75, 0.84, 1.0), Vector3(0.3, 1.0, -4.0), 2.2],
	"rim": [Color(0.55, 0.66, 1.0), Vector3(-0.5, 1.6, 4.0), 0.6]}
const _CLOSE := {"sky": _NIGHT, "fog": _FOG, "air": _AIR, "key": [Color(0.75, 0.84, 1.0), Vector3(-0.6, 1.8, -4.0), 2.2],
	"rim": [Color(1.0, 0.8, 0.6), Vector3(3.5, 1.4, 2.6), 0.55]}
const _BULL := {"sky": _NIGHT, "fog": _FOG, "air": _AIR, "key": [Color(0.75, 0.84, 1.0), Vector3(1.5, 1.9, -4.0), 2.4],
	"rim": [Color(0.8, 0.86, 1.0), Vector3(-3.5, 1.2, 2.6), 0.6]}
const _SIDE := {"sky": _NIGHT, "fog": _FOG, "air": _AIR, "key": [Color(0.75, 0.84, 1.0), Vector3(0.8, 1.6, -4.0), 2.4],
	"rim": [Color(0.8, 0.86, 1.0), Vector3(-1.5, 2.0, 4.0), 0.5]}
const _LOW := {"sky": _NIGHT, "fog": _FOG, "air": _AIR, "key": [Color(0.75, 0.84, 1.0), Vector3(1.4, 1.5, -4.0), 2.4],
	"rim": [Color(0.8, 0.86, 1.0), Vector3(-3.5, 1.8, 2.6), 0.55]}


func _blow(at: Vector3, k: float) -> void:
	jolt(k)
	glint(at, Color(1.0, 0.75, 0.4), 9.0 * k + 3.0, 9.0, 0.4)
	spray(at, int(90 * k), 9.0, 180.0, 0.7)


const WALK_FOX := 1.15
const WALK_BULL := 1.2
const RUN_FOX := 7.4
const RUN_BULL := 5.6

var _was := {}


## How fast this one really moves toward the other: what its legs are given. A cut puts it somewhere else at once, and that is no stride.
func _pace(a: Actor, at: Vector3, dt: float) -> float:
	var before: Vector3 = _was.get(a, at)
	_was[a] = at
	var v := absf(at.x - before.x) / dt if dt > 0.0 and at.y < 0.02 else 0.0
	return v if v < 14.0 else 0.0


func _tick(dt: float) -> void:
	if _fox.model.skin and t < HORN:
		_fox.model.skin.hold_blinks()
		_fox.model.skin.lids = 1.0 - smoothstep(WAKE - 0.08, WAKE + 0.14, t)
	var right := Vector3.RIGHT
	var fox := Vector3(-3.0, 0, 0)
	var bull := Vector3(3.2, 0, 0)
	if t < FACE:
		pass
	elif t < CHARGE:
		# In from both sides at a walk, never looking away.
		fox.x = -2.9 - WALK_FOX * (CHARGE - t)
		bull.x = 3.6 + WALK_BULL * (CHARGE - t)
	elif t < THROWN:
		var run := clampf((t - CHARGE) / (THRUST - CHARGE), 0.0, 1.0)
		bull.x = lerpf(3.6, -1.15, run * run * (2.2 - 1.2 * run))      # from a walk into a run, and still rolling as the spear goes in
		var back := clampf((t - THRUST + 0.2) / 0.42, 0.0, 1.0)
		var over_ := clampf((t - SWEEP + 0.18) / 0.5, 0.0, 1.0)
		fox = arc(Vector3(-2.85, 0, 0), Vector3(-4.3, 0, 0), 0.45, back)
		if over_ > 0.0:
			fox = arc(Vector3(-4.3, 0, 0), Vector3(-2.95, 0, 0), 1.25, over_)
		fox.x += 0.35 * ramp(CUT - 0.15, CUT)
		bull.x += 0.45 * ramp(CUT, CUT + 0.2) - 0.3 * ramp(CLASH - 0.16, CLASH)
	elif t < RUSH:
		bull.x = -1.0 + 5.4 * step_at(KINDLE)
		var u := clampf((t - THROWN) / 0.55, 0.0, 1.0)
		fox = arc(Vector3(-2.6, 0, 0), Vector3(-5.6, 0, 0), 0.9, u)
		fox.x -= 0.9 * ramp(THROWN + 0.55, THROWN + 1.0)
	elif t < LEAP:
		fox.x = minf(-8.1 + RUN_FOX * (t - RUSH), -3.6)
		bull.x = 3.8 + RUN_BULL * (LEAP - t)
	else:
		var u := clampf((t - LEAP) / (HIT - LEAP), 0.0, 1.0)
		var e := 1.0 - pow(1.0 - u, 1.6)
		fox = Vector3(lerpf(-3.6, -0.55, u), 2.1 * e, 0)
		bull = Vector3(lerpf(3.8, 0.75, u), 1.3 * e, 0)
	put(_fox, fox, right, _pace(_fox, fox, dt))
	put(_bull, bull, -right, _pace(_bull, bull, dt))
	# The ember in its chest: a glow in the first shot, then it takes the blade.
	var lit := ramp(KINDLE + 0.2, KINDLE + 0.6) if t < HIT else 0.0
	core.light_color = EMBER_LIGHT
	core.omni_range = 6.0
	core.position = _fox.position + Vector3(0.7, 1.0, 0.45)
	core.light_energy = (0.5 + 0.35 * beat(0.4) + 0.35 * beat(1.6)) * (1.0 - ramp(HORN, HORN + 0.1)) + 2.6 * lit * (0.85 + 0.15 * sin(t * 23.0))
	if t >= HIT - 0.12:
		white = maxf(white, ramp(HIT - 0.12, HIT))


const EMBER_LIGHT := Color(1.0, 0.5, 0.14)


func _build_stones() -> void:
	var n := place("stones")
	var th := SaltmereFlats.THEME.duplicate()
	ground_of(n, th)
	grass(n, th.tuft, strip(3600, 0.0, 17.0, 11.0, -22.0, 0.6, 1.3))
	grass(n, th.reeds, strip(260, 5.0, 14.0, 8.0, -14.0, 0.9, 1.5))
	# A broken ring of standing stones, open toward the moon.
	var up := []
	for a in [-1.4, -1.12, -0.86, 0.92, 1.18, 1.45, 1.8, -1.75]:
		var s := _rng.randf_range(0.8, 1.15)
		up.append(Transform3D(Basis(Vector3.BACK, _rng.randf_range(-0.09, 0.09)) * Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(0.42 * s, 2.3 * s, 0.4 * s)),
			Vector3(sin(a) * 9.5, -0.1, -cos(a) * 9.0)))
	many(n, FieldKit.mesh(&"boulder_l", th), FieldKit.material("rock", th), up)
	trees(n, th, FieldKit.TREES, strip(20, 16.0, 40.0, -14.0, -45.0, 1.0, 1.5))
