class_name TitleRun
extends TitleFilm
## The Long Run (step 551): a star falls at first light, a young Cindrel opens its eyes, and it runs. Every two bars the world under its
## feet changes and so does the body: Cindrel on Saltmere's moor, Pyrefang through Gloamfen with the Matriarch behind it, Magmaul through
## the Aetherworks' wall and Flarelock down its yard, Ashveil on the Skyreach Isles. Then all five, side by side, into the light.
## The beats sit on a 128 bpm grid (0.46875 s a beat).

const WAKE := 2.4          # its eyes open
const SALT := 3.75
const FEN := 7.5
const CRASH := 10.3125     # the Matriarch comes down behind
const LAB := 11.25
const BREAK := 12.1875     # Magmaul goes through the wall
const YARD := 13.125       # Flarelock
const SHOTS := [13.59375, 14.0625, 14.53125]
const SKY := 15.0
const COMETS := [15.46875, 16.40625, 17.34375, 17.8125, 18.28125]
const ALL := 18.75
const FACES := 20.15625
const LEAP := 21.5625
const HIT := 22.5          # white
const END := 23.8

const SPEED := 6.5
const CUB_SPEED := 5.2         # Cindrel on its short legs, alone on the moor
const FOOTFALL := 0.234375     # every half beat, where the score's steps are
const LANE := [0.0, -1.9, 1.9, -3.7, 3.7]     # where the five run

var _cast: Array[Actor] = []
var _hops: Array[Actor] = []
var _birds: Array[Actor] = []
var _drones: Array[Actor] = []
var _matriarch: Actor
var _star: Node3D
var _goal: Node3D
var _dist := 0.0
var _place_at := 0.0
var _wall: Array[MeshInstance3D] = []
var _pieces: Array = []


func film_name() -> String:
	return "title_run"


func _script() -> void:
	length = END
	_build_moor()
	_build_fen()
	_build_works()
	_build_isles()
	for form in [SliceContent.cindrel(), SliceContent.pyrefang(), SliceContent.magmaul(), SliceContent.flarelock(), SliceContent.ashveil()]:
		_cast.append(hero(form, {&"cindrel": "Longblade", &"flarelock": "Handcannon", &"ashveil": "Staff"}.get(form.id, "")))
	for i in 5:
		_hops.append(beast("Gristlehop", 1.0))
	for i in 5:
		_birds.append(beast("Stormwing", 1.0))
	for i in 3:
		_drones.append(beast("Guard Drone", 1.5))
	_matriarch = beast("Gloam Matriarch", 3.0)
	_star = shard(1.3, 5.0, 26.0, 160)
	_goal = shard(15.0, 9.0, 80.0, 0)

	# 1. First light: a star comes down over the moor.
	shot(0.0, 1.875, [[0.0, Vector3(-3.0, 1.5, 9.0), Vector3(-1.0, 6.6, -30.0), 46.0],
		[1.875, Vector3(-2.2, 1.0, 7.4), Vector3(1.0, 3.6, -30.0), 44.0]], {"hand": 0.008})
	# 2. The face it wakes.
	shot(1.875, SALT, [[1.875, Vector3(0.95, 0.95, -1.95), Vector3(0.0, 1.02, -0.1), 34.0],
		[SALT, Vector3(0.5, 0.95, -1.7), Vector3(0.0, 1.12, -0.05), 33.0]], {"hand": 0.006, "focus": 3.0})
	# 3-4. Saltmere: beside it in the grass, then ahead of it.
	shot(SALT, SALT + 1.875, [[SALT, Vector3(5.8, 0.75, 1.2), Vector3(0.0, 1.0, -0.4), 40.0],
		[SALT + 1.875, Vector3(4.6, 0.6, -2.4), Vector3(0.0, 1.1, -0.2), 40.0]], {"hand": 0.03})
	shot(SALT + 1.875, FEN, [[SALT + 1.875, Vector3(-1.3, 0.55, -5.6), Vector3(0.0, 1.25, 0.6), 44.0],
		[FEN, Vector3(1.0, 0.9, -4.6), Vector3(0.0, 1.35, 0.6), 46.0]], {"hand": 0.03, "roll": [-0.03, 0.03]})
	# 5-6. Gloamfen: from behind through the trees, then what is behind.
	shot(FEN, FEN + 1.875, [[FEN, Vector3(1.6, 1.0, 5.6), Vector3(0.0, 1.35, -3.0), 48.0],
		[FEN + 1.875, Vector3(-1.0, 1.5, 4.6), Vector3(0.0, 1.3, -3.0), 48.0]], {"hand": 0.035})
	shot(FEN + 1.875, LAB, [[FEN + 1.875, Vector3(1.5, 0.6, -6.0), Vector3(-0.7, 1.8, 1.5), 48.0],
		[LAB, Vector3(0.9, 0.5, -5.2), Vector3(-0.8, 2.1, 1.5), 52.0]], {"hand": 0.035, "roll": [0.03, -0.02]})
	# 7. The Aetherworks: a wall, and then no wall.
	shot(LAB, YARD, [[LAB, Vector3(-4.6, 0.9, -5.2), Vector3(0.0, 1.4, 0.0), 44.0],
		[BREAK, Vector3(-3.4, 0.7, -6.8), Vector3(0.0, 1.4, -0.4), 46.0],
		[YARD, Vector3(-1.8, 0.7, -5.2), Vector3(0.0, 1.4, 0.0), 48.0]], {"hand": 0.03})
	# 8. Three drones, three shots.
	shot(YARD, SKY, [[YARD, Vector3(1.7, 1.75, 3.3), Vector3(-0.5, 1.5, -6.0), 50.0],
		[SKY, Vector3(1.3, 1.5, 2.6), Vector3(-0.3, 1.7, -6.0), 47.0]], {"hand": 0.03})
	# 9-10. The isles by night, stars coming down round it.
	shot(SKY, SKY + 1.875, [[SKY, Vector3(-6.4, 0.8, 0.8), Vector3(0.0, 1.7, -0.6), 44.0],
		[SKY + 1.875, Vector3(-5.2, 0.6, -2.6), Vector3(0.0, 1.7, -0.2), 44.0]], {"hand": 0.03})
	shot(SKY + 1.875, ALL, [[SKY + 1.875, Vector3(1.4, 0.5, -5.6), Vector3(0.0, 1.9, 1.0), 52.0],
		[ALL, Vector3(-0.9, 0.45, -5.2), Vector3(0.0, 2.15, 1.0), 54.0]], {"hand": 0.03, "roll": [-0.03, 0.03]})
	# 11. All of them, toward it.
	shot(ALL, FACES, [[ALL, Vector3(0.0, 0.8, 8.0), Vector3(0.0, 2.6, -12.0), 50.0],
		[FACES, Vector3(0.0, 2.6, 9.0), Vector3(0.0, 3.4, -12.0), 50.0]], {"hand": 0.025})
	# 12. Their faces, lit by it.
	shot(FACES, LEAP - 0.12, [[FACES, Vector3(3.0, 0.7, -7.0), Vector3(0.2, 1.4, 0.0), 46.0],
		[LEAP - 0.12, Vector3(-1.4, 0.6, -6.6), Vector3(0.0, 1.4, 0.0), 46.0]], {"hand": 0.03})
	# 13. Over, and into the light.
	shot(LEAP - 0.12, END, [[LEAP - 0.12, Vector3(0.0, 0.5, 7.4), Vector3(0.0, 3.4, -8.0), 54.0],
		[HIT, Vector3(0.0, 0.7, 6.4), Vector3(0.0, 4.9, -8.0), 58.0]], {"hand": 0.03})

	cue(0.0, func(): _cut("moor", _MOOR_EARLY, []))
	cue(1.7, func(): flash(0.45))
	cue(1.875, func():
		_cut("moor", _MOOR_FACE, [0])
		_cast[0].act("evo_wake", 2.6))
	cue(SALT, func():
		_cut("moor", _MOOR, [0])
		_cast[0].model.reset()
		flash(0.5))
	cue(SALT + 1.875, func(): _light(_MOOR_FRONT))
	cue(FEN, func():
		_cut("fen", _FEN, [1])
		flash(0.6))
	cue(FEN + 1.875, func(): _light(_FEN_FRONT))
	cue(CRASH - 0.62, func(): _matriarch.act("gm_leap", 0.62))
	cue(CRASH, func():
		_matriarch.act("gm_flop", 0.9)
		jolt(0.8)
		dust(anchor + Vector3(-4.0, 0.1, 5.8), 46, 7.0, Color(0.16, 0.17, 0.12), 2.4))
	cue(LAB, func():
		_cut("works", _WORKS, [2])
		flash(0.6))
	cue(BREAK - 0.2, func(): _cast[2].act("charge", 0.7))
	cue(BREAK, _break_wall)
	cue(YARD, func(): _cut("works", _YARD, [3]))
	for i in SHOTS.size():
		cue(SHOTS[i], _shoot.bind(i))
	cue(SKY, func():
		_cut("isles", _ISLES, [4])
		flash(0.6))
	for i in COMETS.size():
		cue(COMETS[i] - 0.3, _comet.bind(i))
	cue(SKY + 1.875, func():
		_light(_ISLES_FRONT)
		_cast[4].act("evo_lift", 2.6))
	cue(ALL, func():
		_cut("isles", _GOAL, [0, 1, 2, 3, 4])
		flash(0.7))
	cue(FACES, func(): _light(_GOAL_FACES))
	cue(LEAP - 0.12, func():
		_light(_GOAL)
		for i in 5:
			_cast[i].act("evo_leap", 1.3)
		slow(0.6, 10.0))


const _SUN := Vector3(-3.2, 1.0, -2.6)
const _MOOR_SKY := {"zenith": Color(0.24, 0.36, 0.58), "horizon": Color(0.95, 0.66, 0.42), "cloud": Color(0.85, 0.62, 0.52), "stars": 0.0,
	"ridge": 0.09, "lift": 1.0, "glow_at_horizon": 0.35, "glow_color": Color(1.0, 0.6, 0.25), "moon": 1.0, "moon_size": 0.045,
	"moon_dir": Vector3(-0.5, 0.1, -1.0), "moon_tint": Color(1.0, 0.82, 0.55)}
const _MOOR_DARK := {"zenith": Color(0.03, 0.06, 0.16), "horizon": Color(0.36, 0.3, 0.38), "cloud": Color(0.22, 0.2, 0.3), "stars": 1.0,
	"ridge": 0.1, "lift": 1.0, "glow_at_horizon": 0.22, "glow_color": Color(1.0, 0.5, 0.25), "moon": 0.0}
const _MOOR_EARLY := {"sky": _MOOR_DARK, "key": [Color(0.7, 0.78, 1.0), Vector3(2, 3, -2), 0.25], "rim": [Color(1.0, 0.6, 0.35), Vector3(-1, 0.5, -4), 0.35],
	"fog": [Color(0.2, 0.19, 0.27), 0.014], "air": [Color(0.4, 0.48, 0.75), 0.3]}
const _MOOR_FACE := {"sky": _MOOR_DARK, "key": [Color(0.6, 0.85, 1.0), Vector3(2.6, 1.6, -3.0), 0.5], "rim": [Color(1.0, 0.62, 0.34), Vector3(-2.5, 1.6, 3.0), 1.7],
	"fog": [Color(0.2, 0.19, 0.27), 0.014], "air": [Color(0.4, 0.48, 0.75), 0.35]}
const _MOOR := {"sky": _MOOR_SKY, "key": [Color(1.0, 0.8, 0.55), _SUN, 2.0], "rim": [Color(0.7, 0.8, 1.0), Vector3(4, 3, 1), 0.55],
	"fog": [Color(0.72, 0.58, 0.48), 0.006], "air": [Color(0.62, 0.68, 0.78), 0.55]}
const _MOOR_FRONT := {"sky": {"moon": 0.0, "horizon": Color(0.62, 0.68, 0.76), "zenith": Color(0.22, 0.38, 0.62), "cloud": Color(0.8, 0.72, 0.68), "glow_at_horizon": 0.0},
	"key": [Color(1.0, 0.8, 0.55), Vector3(-3.4, 1.7, -2.0), 1.9], "rim": [Color(0.7, 0.8, 1.0), Vector3(3, 2, 3), 0.7],
	"fog": [Color(0.6, 0.62, 0.64), 0.006], "air": [Color(0.62, 0.68, 0.78), 0.6]}
const _FEN_SKY := {"zenith": Color(0.2, 0.27, 0.26), "horizon": Color(0.42, 0.52, 0.44), "cloud": Color(0.36, 0.43, 0.38), "stars": 0.0, "ridge": 0.05,
	"lift": 0.85, "glow_at_horizon": 0.0, "moon": 0.0}
const _FEN := {"sky": _FEN_SKY, "key": [Color(0.86, 0.95, 0.76), Vector3(-2.0, 2.6, -3.0), 1.15], "rim": [Color(0.65, 0.95, 0.75), Vector3(3, 1.5, -3), 0.8],
	"fog": [Color(0.3, 0.38, 0.32), 0.034], "air": [Color(0.55, 0.66, 0.6), 0.5]}
const _FEN_FRONT := {"sky": _FEN_SKY, "key": [Color(0.9, 0.95, 0.78), Vector3(3.0, 2.4, -3.0), 1.2], "rim": [Color(0.65, 1.0, 0.7), Vector3(-2.5, 2.2, 3), 1.6],
	"fog": [Color(0.3, 0.38, 0.32), 0.03], "air": [Color(0.55, 0.66, 0.6), 0.45]}
const _WORKS_SKY := {"zenith": Color(0.15, 0.2, 0.26), "horizon": Color(0.5, 0.58, 0.58), "cloud": Color(0.34, 0.4, 0.44), "stars": 0.0, "ridge": 0.07,
	"lift": 0.9, "glow_at_horizon": 0.0, "moon": 0.0}
const _WORKS := {"sky": _WORKS_SKY, "key": [Color(1.0, 0.92, 0.78), Vector3(-3.0, 2.4, -3.0), 1.6], "rim": [Color(0.6, 0.95, 0.9), Vector3(2.5, 2.0, 3), 1.3],
	"fog": [Color(0.36, 0.43, 0.43), 0.016], "air": [Color(0.55, 0.64, 0.66), 0.5]}
const _YARD := {"sky": _WORKS_SKY, "key": [Color(1.0, 0.92, 0.78), Vector3(3.0, 2.6, 1.6), 1.5], "rim": [Color(0.6, 0.95, 0.9), Vector3(-2.5, 1.6, -3), 1.2],
	"fog": [Color(0.36, 0.43, 0.43), 0.016], "air": [Color(0.55, 0.64, 0.66), 0.5]}
const _ISLE_SKY := {"zenith": Color(0.015, 0.02, 0.08), "horizon": Color(0.13, 0.17, 0.38), "cloud": Color(0.13, 0.14, 0.3), "stars": 1.6, "ridge": 0.0,
	"lift": 1.1, "glow_at_horizon": 0.0, "moon": 1.0, "moon_size": 0.1, "moon_dir": Vector3(1.0, 0.42, -0.35), "moon_tint": Color.WHITE}
const _ISLES := {"sky": _ISLE_SKY, "key": [Color(0.78, 0.84, 1.0), Vector3(3.4, 2.6, -2.0), 1.35], "rim": [Color(0.55, 0.65, 1.0), Vector3(-3, 1.6, -2.5), 0.7],
	"fog": [Color(0.07, 0.09, 0.2), 0.008], "air": [Color(0.44, 0.47, 0.68), 0.6]}
const _ISLES_FRONT := {"sky": _ISLE_SKY, "key": [Color(0.8, 0.86, 1.0), Vector3(2.8, 2.2, -3.0), 1.1], "rim": [Color(0.6, 0.7, 1.0), Vector3(-2.6, 2.2, 3), 1.8],
	"fog": [Color(0.07, 0.09, 0.2), 0.008], "air": [Color(0.44, 0.47, 0.68), 0.5]}
const _GOAL := {"sky": {"moon": 0.0, "horizon": Color(0.2, 0.4, 0.62), "glow_at_horizon": 0.5, "glow_color": Color(0.35, 0.8, 1.0)},
	"key": [Color(0.7, 0.92, 1.0), Vector3(0.1, 0.9, -4.0), 2.2], "rim": [Color(0.6, 0.7, 1.0), Vector3(-3, 2.4, 3), 0.5],
	"fog": [Color(0.12, 0.24, 0.4), 0.009], "air": [Color(0.44, 0.52, 0.75), 0.5]}
const _GOAL_FACES := {"sky": {"moon": 0.0, "horizon": Color(0.12, 0.16, 0.34), "glow_at_horizon": 0.0},
	"key": [Color(0.75, 0.94, 1.0), Vector3(0.6, 0.9, -4.0), 1.7], "rim": [Color(0.75, 0.7, 1.0), Vector3(-1.6, 2.4, 3.4), 1.5],
	"fog": [Color(0.07, 0.1, 0.22), 0.008], "air": [Color(0.44, 0.52, 0.75), 0.5]}


func _light(look: Dictionary) -> void:
	mood(look)


## Another place, from its start, with these of the five on the lane.
func _cut(id: String, look: Dictionary, who: Array) -> void:
	go_to(id, look)
	_dist = 0.0
	_place_at = t
	for i in who:
		if t >= SALT:
			in_step(_cast[i], _pace(), FOOTFALL)
	for i in 5:
		_cast[i].visible = who.has(i)
	for a in _hops + _birds:
		a.visible = id == "moor" and t >= SALT
	for a in _drones:
		a.visible = id == "works" and t >= YARD
	_matriarch.visible = id == "fen"
	_goal.visible = t >= ALL
	_star.visible = t < 1.875


func _pace() -> float:
	return CUB_SPEED if t < FEN else SPEED


func _tick(dt: float) -> void:
	var run := ramp(SALT - 0.05, SALT + 0.1)
	_dist += _pace() * run * dt
	var z := -_dist
	# The yard is the far end of the works: the wall it came through is behind.
	if t >= YARD and t < SKY:
		z -= 30.0
	anchor = Vector3(0, 0, z)
	for i in 5:
		var a := _cast[i]
		if not a.visible:
			continue
		var x: float = LANE[i] if t >= ALL else 0.0
		var back := 0.45 * absf(x) if t >= ALL else 0.0
		var at := anchor + Vector3(x, 0, back)
		if t >= LEAP:
			var u := clampf((t - LEAP - 0.03 * i) / 1.4, 0.0, 1.0)
			at += Vector3(-x * 0.35 * u, 2.3 * sin(u * PI * 0.55), -2.0 * u)
		put(a, at, Vector3.FORWARD, _pace() * run)
	if _cast[0].model.skin and t < SALT:
		_cast[0].model.skin.hold_blinks()
		_cast[0].model.skin.lids = 1.0 - smoothstep(WAKE - 0.08, WAKE + 0.14, t)
	if t < 1.875:
		var u := t / 1.75
		_star.position = Vector3(lerpf(-22.0, 9.0, u), lerpf(26.0, 1.0, u * (0.7 + 0.3 * u)), -34.0)
		(_star.get_meta(&"body") as Node3D).rotation.y = t * 7.0
		core.light_energy = 0.0
	elif t < SALT:
		core.light_color = AQUA
		core.position = Vector3(1.2, 1.6, -2.0)
		core.light_energy = 0.9 * beat(WAKE - 0.5, 1.6)
	else:
		core.light_energy = 0.0
	if t >= SALT and t < FEN:
		for i in _hops.size():
			var side := -1.0 if i % 2 == 0 else 1.0
			var lag := 0.6 + 1.7 * i - 0.6 * (t - SALT)
			put(_hops[i], anchor + Vector3(side * (2.0 + 0.55 * i), 0, lag), Vector3.FORWARD, _pace())
		for i in _birds.size():
			var fly := (t - SALT) * 1.6 - 4.0 + 1.1 * i
			put(_birds[i], anchor + Vector3(-3.6 + 1.7 * i, 2.3 + 0.35 * (i % 3) + 0.2 * sin(t * 3.0 + i), 4.5 - fly * 1.5), Vector3.FORWARD, SPEED + 2.0)
	elif t >= FEN and t < LAB:
		# Two leaps: one that nearly has it, and the one that lands on camera.
		var u := clampf((t - CRASH + 0.62) / 0.62, 0.0, 1.0)
		var from := Vector3(-6.4, 0, 15.0)
		var to := Vector3(-4.0, 0, 5.4)
		var at := arc(from, to, 3.4, u) if u < 1.0 else to + Vector3(0, 0, (t - CRASH) * SPEED * 0.35)
		_matriarch.visible = t > FEN + 1.875
		put(_matriarch, anchor + at, Vector3.FORWARD)
	elif t >= YARD and t < SKY:
		for i in _drones.size():
			if _drones[i].visible:
				put(_drones[i], anchor + Vector3([-2.6, 1.5, -0.6][i] + 0.4 * sin(t * 2.4 + i * 2.0), [0.9, 1.7, 2.3][i], -9.5 - i), Vector3.BACK)
	elif t >= ALL:
		_goal.position = anchor + Vector3(0, 15.0, -70.0 + 34.0 * ramp(ALL, HIT))
		(_goal.get_meta(&"body") as Node3D).rotation.y = t * 0.5
		if t >= LEAP + 0.35:
			white = maxf(white, ramp(LEAP + 0.35, HIT))
	for p in _pieces:
		p[1].y -= 11.0 * dt
		var n: MeshInstance3D = p[0]
		n.position += p[1] * dt
		n.rotation += p[2] * dt
		if n.position.y < 0.15 and p[1].y < 0.0:
			p[1] = Vector3(p[1].x * 0.5, -p[1].y * 0.3, p[1].z * 0.5)
			n.position.y = 0.15
	sky.set_shader_parameter(&"slide", 0.0)


func _break_wall() -> void:
	jolt(0.9)
	flash(0.35)
	for n in _wall:
		n.visible = false
	var chunk := LabKit.mesh(&"chunk")
	for i in 26:
		var mi := MeshInstance3D.new()
		mi.mesh = chunk
		mi.scale = Vector3.ONE * _rng.randf_range(0.25, 0.8)
		_places["works"].add_child(mi)
		mi.position = Vector3(_rng.randf_range(-3.2, 3.2), _rng.randf_range(0.3, 3.2), _wall_z())
		_pieces.append([mi, Vector3(mi.position.x * 1.6, _rng.randf_range(1.0, 5.5), _rng.randf_range(-15.0, -5.0)),
			Vector3(_rng.randf_range(-6, 6), _rng.randf_range(-6, 6), _rng.randf_range(-6, 6))])
	dust(Vector3(0, 0.6, _wall_z()), 50, 6.0, Color(0.34, 0.35, 0.33), 2.6, 1.5)
	spray(Vector3(0, 1.4, _wall_z() - 0.4), 60, 11.0, 70.0, 0.8, Vector3(0, 0.4, -1))


## Where the runner is at BREAK.
static func _wall_z() -> float:
	return -SPEED * (BREAK - LAB) - 0.9


func _shoot(i: int) -> void:
	var gun := _cast[3]
	gun.act("hc_shot", 0.36)
	var from := gun.position + Vector3(0.35, 1.25, -0.9)
	var to := _drones[i].position + Vector3(0, 0.6, 0)
	bolt(from, to, Color(1.0, 0.62, 0.2), 0.12)
	glint(from, Color(1.0, 0.6, 0.2), 6.0, 7.0, 0.2)
	glint(to, Color(1.0, 0.6, 0.25), 8.0, 10.0, 0.5)
	spray(to, 60, 9.0, 180.0, 0.7)
	dust(to, 14, 2.0, Color(0.2, 0.2, 0.21), 1.4, 1.0)
	jolt(0.4)
	_drones[i].visible = false


## A star comes down beside the runner: 0.3 s of streak, then its light on the ground.
func _comet(i: int) -> void:
	var side: float = [1.0, 1.0, -1.0, 1.0, -1.0][i]
	var ahead: float = [-6.0, -5.0, 3.0, 5.0, 2.0][i]
	var to := anchor + Vector3(side * [5.5, 7.5, 4.0, 5.0, 6.5][i], 0.0, ahead - SPEED * 0.3)
	bolt(to + Vector3(side * 5.0, 14.0, -9.0), to, AQUA, 0.3)
	over(0.3, func(u: float):
		if u >= 1.0:
			glint(to + Vector3(0, 0.8, 0), AQUA, 9.0, 13.0, 0.8)
			var p := embers(40, Vector3(0, 2.4, 0), Vector3(0.6, 0.3, 0.6), AQUA)
			p.position = to + Vector3(0, 0.4, 0)
			p.one_shot = true
			p.explosiveness = 0.9
			p.emitting = true
			jolt(0.35))


# --- The four places ----------------------------------------------------------------------------------

func _build_moor() -> void:
	var n := place("moor")
	var th := SaltmereFlats.THEME
	ground_of(n, th)
	trees(n, th, FieldKit.TREES, strip(46, 8.0, 34.0, 18.0, -80.0, 0.9, 1.5))
	grass(n, th.tuft, strip(3400, 0.7, 15.0, 16.0, -70.0, 0.7, 1.5))
	grass(n, th.reeds, strip(700, 1.0, 12.0, 16.0, -70.0, 0.9, 1.7))
	for id in FieldKit.BOULDERS:
		many(n, FieldKit.mesh(id, th), FieldKit.material("rock", th), strip(9, 6.5, 24.0, 10.0, -75.0, 0.7, 1.3))


func _build_fen() -> void:
	var n := place("fen")
	var th := GloamfenField.THEME
	ground_of(n, th)
	trees(n, th, FieldKit.SWAMP_TREES, strip(70, 4.2, 26.0, 24.0, -75.0, 1.0, 1.7))
	grass(n, th.tuft, strip(1500, 0.9, 13.0, 16.0, -65.0, 0.8, 1.5))
	many(n, FieldKit.part(&"cattail", "grass"), EnvMaterials.foliage(Color.WHITE, 0.1, 0.6), strip(260, 2.2, 10.0, 14.0, -65.0, 0.8, 1.2), [th.reeds], false)
	var caps := strip(90, 1.8, 8.0, 14.0, -65.0, 0.8, 1.9)
	many(n, FieldKit.part(&"glowcap", "grass"), EnvMaterials.foliage(Color.WHITE, 0.0, 0.6), caps, [Color(0.4, 0.42, 0.3)], false)
	many(n, FieldKit.part(&"glowcap", "cap"), FieldKit.material("cap", th), caps, [], false)
	for id in [&"stump", &"sunk_log"]:
		many(n, FieldKit.mesh(id, th), null, strip(8, 3.0, 9.0, 8.0, -65.0, 0.9, 1.3))


func _build_works() -> void:
	var n := place("works")
	var th := AetherworksField.THEME
	ground_of(n, th, Vector2(180, 180), 0.55)
	grass(n, th.tuft, strip(900, 1.4, 11.0, 14.0, -90.0, 0.7, 1.4))
	# Two rows of dead buildings, a yard between them.
	for side in [1.0, -1.0]:
		for i in 11:
			var mi := MeshInstance3D.new()
			mi.mesh = LabKit.mesh(LabKit.FACES[(i + (1 if side > 0.0 else 0)) % 3])
			mi.position = Vector3(side * 13.0, 0, 12.0 - 10.2 * i)
			mi.rotation.y = -side * PI * 0.5
			n.add_child(mi)
	for row in [[&"container", 7, 6.5, 9.5], [&"silo", 5, 8.0, 10.5], [&"mast", 6, 5.0, 9.0], [&"drums", 9, 3.6, 8.0], [&"debris", 10, 3.2, 8.0], [&"barrier", 10, 3.4, 7.5]]:
		many(n, LabKit.mesh(row[0]), null, strip(row[1], row[2], row[3], 8.0, -88.0, 0.9, 1.1))
	for x in [-2.2, 0.0, 2.2]:
		for y in 4:
			_wall.append(_mesh(LabKit.mesh(&"barrier"), null, Vector3(x + (0.4 if y % 2 else -0.4), 0.78 * y, _wall_z()), n))


func _build_isles() -> void:
	var n := place("isles")
	var th := SkyreachField.THEME
	ground_of(n, th)
	var spots := strip(34, 6.5, 26.0, 16.0, -70.0, 0.8, 1.25)
	for k in 3:
		many(n, SkyKit.mesh(SkyKit.TREES[k]), null, spots.filter(func(s): return spots.find(s) % 3 == k))
	many(n, SkyKit.mesh(&"vein_crystal"), null, strip(16, 4.5, 15.0, 12.0, -70.0, 0.5, 1.1))
	grass(n, th.tuft, strip(2200, 0.8, 13.0, 16.0, -70.0, 0.7, 1.4))
	var veil := []
	for i in 6:
		veil.append(Transform3D(Basis(Vector3.UP, 0.4 * (i % 3) - 0.4).scaled(Vector3(1.5, 1.5, 1.5)), Vector3(-45.0 + 18.0 * i, 9.0 + 3.0 * (i % 2), -74.0)))
		veil.append(Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.3 * (i % 2)).scaled(Vector3(1.4, 1.4, 1.4)), Vector3(52.0, 8.0, 20.0 - 22.0 * i)))
	many(n, SkyKit.mesh(&"aurora_curtain"), null, veil, [], false)
