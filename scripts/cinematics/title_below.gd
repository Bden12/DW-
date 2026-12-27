class_name TitleBelow
extends TitleFilm
## What Waits Below (step 551): a shard falls out of the night, down through the world. It passes the four masters of the regions, each
## asleep in its own dark (the Zenith Sovereign, Specimen Zero, the Gloam Matriarch, the Spire Leviathan), and each wakes behind it. At
## the bottom somebody small picks it up. 100 bpm (0.6 s a beat).

const CROWN := 2.4
const CROWN_WAKES := 4.2
const LAB := 6.0
const LAB_WAKES := 7.8
const ROOT := 9.6
const ROOT_WAKES := 11.4
const DEEP := 13.2
const SPLASH := 14.1       # it goes into the water
const DEEP_WAKES := 15.0
const LAND := 17.4
const LOOK := 18.6
const GIANTS := 19.8
const RAISE := 21.6
const HIT := 22.8          # white
const END := 24.1

var _shard: Node3D
var _fox: Actor
var _lords: Array[Actor] = []      # in the flesh: sovereign, zero, matriarch, leviathan
var _shades: Array[Actor] = []     # the same four as black giants with burning edges
var _lamps: Array[OmniLight3D] = []
var _motes: GPUParticles3D


func film_name() -> String:
	return "title_below"


func _script() -> void:
	length = END
	_build_places()
	for row in [["Zenith Sovereign", 2.7], ["Specimen Zero", 2.7], ["Gloam Matriarch", 3.0], ["Spire Leviathan", 3.0]]:
		_lords.append(beast(row[0], row[1]))
	for row in [["Gloam Matriarch", 4.4, Color(0.6, 0.95, 0.35)], ["Zenith Sovereign", 4.2, Color(1.0, 0.8, 0.4)],
			["Spire Leviathan", 4.0, Color(0.3, 0.85, 1.0)], ["Specimen Zero", 4.2, Color(0.75, 0.6, 1.0)]]:
		var a := outline(beast(row[0]), 1.0, row[1])
		a.ghost.set_shader_parameter(&"color", row[2])
		a.ghost.set_shader_parameter(&"alpha", 0.0)
		_shades.append(a)
	_fox = hero(SliceContent.cindrel(), "Longblade")
	_shard = shard(0.8, 7.0, 17.0, 150)
	_motes = embers(70, Vector3(0, 0.35, 0), Vector3(7, 4, 6), AQUA)

	# 1. It falls.
	shot(0.0, CROWN, [[0.0, Vector3(-2.0, 0.6, 5.0), Vector3(-0.6, 0.5, 0.0), 44.0],
		[CROWN, Vector3(1.4, 3.4, 5.6), Vector3(0.2, -0.6, 0.0), 40.0]], {"hand": 0.008})
	# 2-5. The four, each from low down, closing in.
	shot(CROWN, LAB, [[CROWN, Vector3(-2.6, 2.0, 9.5), Vector3(0.0, 4.6, 0.0), 46.0],
		[LAB, Vector3(-1.4, 1.6, 7.6), Vector3(0.0, 5.4, 0.0), 46.0]], {"hand": 0.012})
	shot(LAB, ROOT, [[LAB, Vector3(2.8, 1.2, 9.4), Vector3(0.0, 3.3, 0.0), 46.0],
		[ROOT, Vector3(1.7, 1.0, 7.2), Vector3(0.0, 4.0, 0.0), 46.0]], {"hand": 0.012})
	shot(ROOT, DEEP, [[ROOT, Vector3(-3.4, 1.4, 9.4), Vector3(0.0, 2.8, 0.0), 46.0],
		[DEEP, Vector3(-1.9, 0.9, 7.4), Vector3(0.0, 3.5, 0.0), 46.0]], {"hand": 0.012})
	shot(DEEP, LAND - 0.6, [[DEEP, Vector3(2.4, 2.4, 13.5), Vector3(0.0, 2.6, 0.0), 46.0],
		[DEEP_WAKES, Vector3(1.8, 2.2, 13.0), Vector3(0.0, 3.2, 0.0), 46.0],
		[LAND - 0.6, Vector3(0.8, 2.0, 10.5), Vector3(0.0, 4.6, 0.0), 48.0]], {"hand": 0.015})
	# 6. The bottom.
	shot(LAND - 0.6, LOOK, [[LAND - 0.6, Vector3(2.6, 0.5, 2.6), Vector3(0.0, 1.0, -0.6), 40.0],
		[LOOK, Vector3(2.1, 0.55, 2.0), Vector3(0.0, 0.95, -0.6), 38.0]], {"hand": 0.008})
	shot(LOOK, GIANTS, [[LOOK, Vector3(0.75, 0.95, -1.95), Vector3(0.0, 1.15, 0.0), 34.0],
		[GIANTS, Vector3(0.55, 0.9, -1.75), Vector3(0.0, 1.2, 0.0), 33.0]], {"hand": 0.006, "focus": 3.0})
	# 7. And what is standing there.
	shot(GIANTS, END, [[GIANTS, Vector3(0.0, 1.1, 4.4), Vector3(0.0, 2.4, -6.0), 50.0],
		[RAISE, Vector3(0.0, 1.3, 7.4), Vector3(0.0, 4.0, -8.0), 54.0],
		[HIT, Vector3(0.0, 0.9, 6.6), Vector3(0.0, 3.6, -8.0), 52.0]], {"hand": 0.012})

	cue(0.0, func():
		_only(-1, "sky", _FALL)
		_motes.emitting = true)
	_scene(0, CROWN, CROWN_WAKES, "crown", _CROWN, "zv_raise", 2.4)
	_scene(1, LAB, LAB_WAKES, "lab", _LAB, "evo_loom", 2.2)
	_scene(2, ROOT, ROOT_WAKES, "root", _ROOT, "gm_roar", 1.9)
	_scene(3, DEEP, DEEP_WAKES, "deep", _DEEP, "lev_roar", 2.0)
	cue(SPLASH, func():
		dust(Vector3(-1.7, 0.1, 3.4), 24, 3.0, Color(0.12, 0.22, 0.27), 0.9, 1.0)
		jolt(0.2))
	cue(DEEP_WAKES, func():
		flash(0.75)
		dust(Vector3(0, 0.4, -1.6), 50, 7.0, Color(0.1, 0.18, 0.22), 2.2, 1.6))
	cue(DEEP_WAKES + 0.5, func(): flash(0.4))
	cue(LAND - 0.6, func():
		_only(-1, "bottom", _BOTTOM)
		_fox.visible = true
		stone.visible = true
		_fox.act("evo_look_up", 0.7))
	cue(LAND, func():
		jolt(0.45)
		flash(0.35)
		_fox.act("evo_brace", 0.9)
		dust(Vector3(0, 0.1, -1.5), 22, 3.4, Color(0.16, 0.2, 0.26), 1.0))
	cue(LOOK, func():
		mood(_FACE)
		_fox.act("evo_gather", 3.2))
	cue(GIANTS, func():
		mood(_BEFORE)
		for a in _shades:
			a.visible = true)
	cue(GIANTS + 0.6, func(): jolt(0.5))
	cue(GIANTS + 1.2, func(): jolt(0.5))
	cue(RAISE, func():
		_fox.act("evo_lift", 2.6)
		jolt(0.4))


## One master: asleep as the shard goes by, awake after it.
func _scene(i: int, at: float, wakes: float, id: String, look: Dictionary, move: String, secs: float) -> void:
	cue(at, func():
		_only(i, id, look)
		_lords[i].act("evo_bow", 40.0))
	cue(wakes, func():
		_lords[i].act(move, secs)
		jolt(0.6))


func _only(i: int, id: String, look: Dictionary) -> void:
	go_to(id, look)
	for k in 4:
		_lords[k].visible = k == i
		_shades[k].visible = false
	_fox.visible = false
	stone.visible = false


const _BLACK := {"zenith": Color(0.004, 0.006, 0.014), "horizon": Color(0.012, 0.02, 0.035), "cloud": Color(0.012, 0.02, 0.035), "stars": 0.0,
	"ridge": 0.0, "lift": 1.0, "moon": 0.0, "glow_at_horizon": 0.0}
const _STARS := {"zenith": Color(0.01, 0.014, 0.05), "horizon": Color(0.08, 0.11, 0.26), "cloud": Color(0.09, 0.1, 0.22), "stars": 1.8, "ridge": 0.0,
	"lift": 1.0, "moon": 0.0, "glow_at_horizon": 0.0}
const _FALL := {"sky": _STARS, "key": [Color(0.6, 0.8, 1.0), Vector3(2, 3, 2), 0.3], "rim": [Color(0.6, 0.7, 1.0), Vector3(-2, 1, -3), 0.6],
	"fog": [Color(0.03, 0.05, 0.12), 0.01], "air": [Color(0.4, 0.5, 0.8), 0.3]}
const _CROWN := {"sky": _STARS, "key": [Color(1.0, 0.86, 0.6), Vector3(-3, 2.5, 3), 0.16], "rim": [Color(0.6, 0.7, 1.0), Vector3(2.5, 2.5, -3), 0.9],
	"fog": [Color(0.04, 0.06, 0.15), 0.012], "air": [Color(0.4, 0.48, 0.8), 0.16]}
const _LAB := {"sky": _BLACK, "key": [Color(0.7, 0.95, 0.9), Vector3(-3, 3, 2), 0.1], "rim": [Color(0.6, 0.95, 0.9), Vector3(-2.5, 2.5, -3), 0.7],
	"fog": [Color(0.04, 0.065, 0.065), 0.03], "air": [Color(0.45, 0.6, 0.62), 0.12]}
const _ROOT := {"sky": _BLACK, "key": [Color(0.8, 0.95, 0.6), Vector3(3, 3, 2), 0.1], "rim": [Color(0.7, 1.0, 0.55), Vector3(2.5, 2.5, -3), 0.7],
	"fog": [Color(0.045, 0.06, 0.04), 0.03], "air": [Color(0.5, 0.6, 0.45), 0.12]}
const _DEEP := {"sky": {"zenith": Color(0.01, 0.016, 0.03), "horizon": Color(0.04, 0.08, 0.12), "cloud": Color(0.06, 0.09, 0.13), "stars": 0.0, "ridge": 0.0, "moon": 0.0},
	"key": [Color(0.6, 0.85, 1.0), Vector3(-3, 3, 2), 0.12], "rim": [Color(0.5, 0.85, 1.0), Vector3(-2.5, 2.5, -3), 1.5],
	"fog": [Color(0.03, 0.06, 0.09), 0.02], "air": [Color(0.4, 0.55, 0.7), 0.3]}
const _BOTTOM := {"sky": _BLACK, "key": [Color(0.6, 0.8, 1.0), Vector3(-2, 3, -1), 0.25], "rim": [Color(0.5, 0.7, 1.0), Vector3(-3, 2, -3), 0.8],
	"fog": [Color(0.02, 0.03, 0.05), 0.04], "air": [Color(0.4, 0.5, 0.75), 0.14]}
const _FACE := {"sky": _BLACK, "key": [Color(0.6, 0.85, 1.0), Vector3(1.0, 0.7, -3), 0.5], "rim": [Color(0.5, 0.7, 1.0), Vector3(-3, 2, 3), 1.2],
	"fog": [Color(0.02, 0.03, 0.05), 0.04], "air": [Color(0.4, 0.5, 0.75), 0.18]}
const _BEFORE := {"sky": _BLACK, "key": [Color(0.6, 0.85, 1.0), Vector3(0.4, 1.4, -3), 0.5], "rim": [Color(0.5, 0.7, 1.0), Vector3(-3, 2, 3), 0.35],
	"fog": [Color(0.02, 0.03, 0.05), 0.012], "air": [Color(0.4, 0.5, 0.75), 0.16]}


func _tick(_dt: float) -> void:
	var lamp: OmniLight3D = _shard.get_meta(&"light")
	var body: Node3D = _shard.get_meta(&"body")
	body.rotation.y = t * 2.6
	body.rotation.x = 0.25 * sin(t * 1.7)
	lamp.light_energy = 7.0
	lamp.omni_range = 17.0
	_shard.visible = true
	if t < CROWN:
		_shard.position = Vector3(0.2 * sin(t * 2.0), 0.9 - 0.35 * t * t * 0.4, 0)
		lamp.light_energy = 2.0
		_places["sky"].position.y = 15.0 * t      # it falls: the clouds go up past it
	elif t < LAND - 0.6:
		# Down past each of them, between it and you.
		var starts := [CROWN, LAB, ROOT, DEEP]
		var i := 3 if t >= DEEP else (2 if t >= ROOT else (1 if t >= LAB else 0))
		var u: float = t - starts[i]
		var side := -1.0 if i % 2 == 1 else 1.0
		var high: float = [11.0, 9.5, 8.5, 9.0][i]
		_shard.position = Vector3(1.7 * side, high - 5.0 * u - 1.6 * u * u, 3.4)
		if i == 3 and t > SPLASH:   # under water: the light goes on down
			body.visible = false
			lamp.light_energy = 5.0 * (1.0 - ramp(SPLASH, DEEP_WAKES))
		_wake_light(i, t - [CROWN_WAKES, LAB_WAKES, ROOT_WAKES, DEEP_WAKES][i])
		_lords[i].position = Vector3(0, 0, -1.6)
		if i == 3:
			_lords[3].position.y = lerpf(-10.0, 0.5, 1.0 - pow(1.0 - clampf((t - DEEP_WAKES + 0.12) / 0.6, 0.0, 1.0), 3.0))
		_lords[i].rotation.y = PI + (0.85 if i == 3 else 0.0)
		# A roar throws the head back, out of a low camera's sight: the body tips forward against it.
		_lords[i].rotation.x = -[0.0, 0.0, 0.35, 0.5][i] * smoothstep(0.0, 0.25, t - [CROWN_WAKES, LAB_WAKES, ROOT_WAKES, DEEP_WAKES][i])
	else:
		body.visible = true
		body.scale = Vector3.ONE * lerpf(0.8, 0.4, ramp(LAND, LOOK))
		lamp.light_energy = lerpf(3.2, 1.1, ramp(LAND + 0.4, LOOK))
		lamp.omni_range = 8.0
		for l in _lamps:
			l.light_energy = 0.0
		var rest := Vector3(-0.62, 0.8, -0.9)
		if t < LAND:
			_shard.position = Vector3(0, lerpf(7.0, 0.7, (t - LAND + 0.6) / 0.6), -1.5)
		else:
			_shard.position = Vector3(0, 0.7, -1.5).lerp(rest, ramp(LAND + 0.4, LOOK)) + Vector3(0, 0.04 * sin(t * 3.0), 0)
		if t >= RAISE:
			var up := ramp(RAISE, RAISE + 0.9)
			_shard.position = rest.lerp(Vector3(0, 3.0, -0.2), up)
			lamp.light_energy = 1.1 + 12.0 * up
			lamp.omni_range = 8.0 + 22.0 * up
		_fox.position = Vector3.ZERO
		_fox.rotation.y = 0.0
		var come := ramp(GIANTS + 0.2, RAISE)
		var spots := [Vector3(-10.5, 0, -11.5), Vector3(-3.9, 0, -15.5), Vector3(4.0, -1.0, -14.5), Vector3(10.6, 0, -11.5)]
		for i in 4:
			var a := _shades[i]
			a.position = spots[i]
			a.rotation.y = atan2(spots[i].x, spots[i].z) + (0.75 if i == 2 else 0.0)
			a.ghost.set_shader_parameter(&"alpha", smoothstep(0.18 * i, 0.18 * i + 0.45, come))
			a.ghost.set_shader_parameter(&"power", 1.0 + 1.2 * ramp(RAISE, HIT))
		ground.set_shader_parameter(&"rune_color", AQUA)
		ground.set_shader_parameter(&"rune", ramp(GIANTS, RAISE))
		ground.set_shader_parameter(&"rune_power", 0.8 + 1.4 * ramp(RAISE, HIT))
		if t >= HIT - 0.35:
			white = maxf(white, ramp(HIT - 0.35, HIT))


## What a master is lit by once it is up: its own colours, from below and behind.
func _wake_light(i: int, since: float) -> void:
	var c: Color = [Color(1.0, 0.8, 0.42), Color(0.72, 0.92, 0.9), Color(0.75, 0.95, 0.4), Color(0.35, 0.85, 1.0)][i]
	var k := smoothstep(0.0, 0.25, since) * (0.85 + 0.15 * sin(t * 17.0))
	if i == 1 and since < 0.5:       # the lab's lamps come on badly
		k *= step_at(LAB_WAKES) * (1.0 if sin(t * 70.0) > -0.2 else 0.15)
	for n in 2:
		var l := _lamps[n]
		l.light_color = c
		l.position = [Vector3(-3.2, 1.2, 2.6), Vector3(3.4, 5.0, 1.8)][n]
		l.light_energy = k * [5.0, 4.0][n] * [0.7, 1.2, 1.0, 2.2][i]


# --- The places ---------------------------------------------------------------------------------------

func _build_places() -> void:
	for i in 2:
		var l := OmniLight3D.new()
		l.omni_range = 13.0
		l.light_energy = 0.0
		add_child(l)
		_lamps.append(l)
	var up := place("sky")
	var banks := []
	for i in 9:
		banks.append(Transform3D(Basis(Vector3.UP, i * 1.9).scaled(Vector3.ONE * (0.7 + 0.12 * (i % 4))),
			Vector3([-7.0, 6.0, -2.0, 9.0, -10.0, 3.0, -5.0, 7.0, 0.0][i], -4.0 - 4.2 * i, -7.0 - 2.5 * (i % 3))))
	many(up, SkyKit.mesh(&"cloud_bank"), null, banks, [], false)
	place("bottom")
	# The top of the world: an isle among the stars.
	var n := place("crown")
	many(n, SkyKit.mesh(&"isle_rock"), null, [Transform3D(Basis.IDENTITY.scaled(Vector3(1.1, 0.9, 1.1)), Vector3(0, 0, -2.0)),
		Transform3D(Basis(Vector3.UP, 1.0).scaled(Vector3.ONE * 1.2), Vector3(-13, -1.0, -14)), Transform3D(Basis(Vector3.UP, 2.2).scaled(Vector3.ONE), Vector3(12, 2.0, -17))])
	many(n, SkyKit.mesh(&"star_tree_a"), null, [Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3.ONE * 0.9), Vector3(-12.6, -1.0, -14)),
		Transform3D(Basis(Vector3.UP, 1.9).scaled(Vector3.ONE * 0.8), Vector3(12, 2.0, -17))])
	many(n, SkyKit.mesh(&"aurora_curtain"), null, [Transform3D(Basis(Vector3.UP, 0.25).scaled(Vector3.ONE * 1.3), Vector3(-14, 1, -34)),
		Transform3D(Basis(Vector3.UP, -0.3).scaled(Vector3.ONE * 1.4), Vector3(16, 4, -38))], [], false)
	many(n, SkyKit.mesh(&"cloud_bank"), null, [Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.6), Vector3(-7, -4, -8)),
		Transform3D(Basis(Vector3.UP, 2.0).scaled(Vector3.ONE * 1.9), Vector3(9, -5, -10))], [], false)
	# The Crucible: a dead lab, and one thing in it that is not.
	n = place("lab")
	_ledge(n, EnvMaterials.lab_floor(Color(0.34, 0.38, 0.36), Color(0.15, 0.2, 0.12), 0.3, 0))
	for i in 5:
		_stand_piece(n, LabKit.mesh(LabKit.FACES[i % 3]), Vector3(-20.0 + 10.0 * i, 0, -7.5), 0.0)
	for row in [[&"tank", -5.2, -3.4, 1.5], [&"tank_broken", 5.4, -3.6, 1.5], [&"tank", 8.4, -2.6, 1.4], [&"server", -8.8, -2.8, 1.4], [&"console", 3.4, 0.0, 0.9], [&"debris", -3.2, 0.2, 1.1]]:
		_stand_piece(n, LabKit.mesh(row[0]), Vector3(row[1], 0, row[2]), 0.0, row[3])
	# Under the roots.
	n = place("root")
	var fen := GloamfenField.THEME
	_ledge(n, EnvMaterials.root_floor(Color(0.13, 0.1, 0.07), Color(0.14, 0.18, 0.09), Color(0.2, 0.15, 0.1), 0.5))
	var trunks := []
	for i in 16:
		var x := -17.0 + 2.3 * i
		trunks.append(Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3(2.0, 2.6, 2.0)), Vector3(x, -0.4, -6.0 - 2.2 * (i % 3) + 0.03 * x * x)))
	trees(n, fen, FieldKit.SWAMP_TREES, trunks)
	var caps := []
	for i in 34:
		caps.append(Transform3D(Basis(Vector3.UP, i * 2.1).scaled(Vector3.ONE * _rng.randf_range(1.0, 2.6)), Vector3(_rng.randf_range(3.2, 10.0) * (1.0 if i % 2 else -1.0), 0, _rng.randf_range(-5.0, 1.0))))
	many(n, FieldKit.part(&"glowcap", "grass"), EnvMaterials.foliage(Color.WHITE, 0.0, 0.6), caps, [Color(0.4, 0.42, 0.3)], false)
	many(n, FieldKit.part(&"glowcap", "cap"), FieldKit.material("cap", fen), caps, [], false)
	# The drowned dark.
	n = place("deep")
	var sea := PlaneMesh.new()
	sea.size = Vector2(120, 120)
	sea.subdivide_width = 60
	sea.subdivide_depth = 60
	_mesh(sea, EnvMaterials.water(Color(0.01, 0.035, 0.05), Color(0.04, 0.12, 0.15)), Vector3.ZERO, n)
	var spire := {"wall": Color(0.2, 0.24, 0.28)}
	for i in 6:
		var c := CylinderMesh.new()
		c.top_radius = 0.9
		c.bottom_radius = 1.05
		c.height = 9.0 - 1.3 * (i % 3)
		_mesh(c, EnvMaterials.stone_wall(spire.wall, Color(0.12, 0.2, 0.16), Color(0.3, 0.65, 1.0), 20.0, 0.1), Vector3([-9.0, 9.5, -13.0, 13.5, -6.5, 7.0][i], c.height * 0.5 - 0.6, [-4.0, -5.0, -9.0, -10.0, -13.0, -14.0][i]), n)


## Floor up to an edge in front: the shard goes down past it.
func _ledge(parent: Node3D, mat: Material) -> void:
	var b := BoxMesh.new()
	b.size = Vector3(70, 6, 30)
	_mesh(b, mat, Vector3(0, -3.0, -13.2), parent)


func _stand_piece(parent: Node3D, mesh: Mesh, at: Vector3, yaw: float, size := 1.0) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * size
	parent.add_child(mi)
