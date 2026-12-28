extends SceneTree
## The five player forms running past the camera, weapons in hand, over ground that moves at their speed (step 553): for judging a
## gait at full rate, which a filmstrip can't show. With --write-movie <out.avi> --fixed-fps 60 it records and quits.
##   godot --path . --rendering-driver vulkan --resolution 1600x900 --write-movie out.avi --fixed-fps 60 --script res://tools/run_view.gd -- [id ...]
## Environment: SPEED (m/s, 6), SECS (4), VIEW side | front | game | close, SLOW (time scale, 1), ARMS "Family,Family,..." (in the order of the ids, "-" = empty hands),
## PLAY=1: each plays its weapon's combo, finisher (or shots) and a cast over and over (with SPEED=0: standing).

const ARMS := {"cindrel": "Longblade", "pyrefang": "-", "magmaul": "-", "flarelock": "Handcannon", "ashveil": "Staff"}

var _t := 0.0
var _speed := 6.0
var _secs := 4.0
var _ground: Node3D
var _movers: Array[CharacterBody3D] = []
var _acts: Array = []        # PLAY: [model, [[action, seconds], ...], next index, time it starts]


func _env(key: String, other: String) -> String:
	var v := OS.get_environment(key)
	return v if v != "" else other


func _initialize() -> void:
	_speed = float(_env("SPEED", "6"))
	_secs = float(_env("SECS", "4"))
	Engine.time_scale = float(_env("SLOW", "1"))
	var ids: Array = Array(OS.get_cmdline_user_args())
	if ids.is_empty():
		ids = ARMS.keys()
	var arms := _env("ARMS", "").split(",", false)
	var view := _env("VIEW", "side")
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.62, 0.68, 0.74)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	we.environment.ambient_light_energy = 0.7
	we.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 60, 0)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	root.add_child(sun)
	_ground = Node3D.new()
	root.add_child(_ground)
	for i in 60:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(40, 0.1, 0.5)
		mi.mesh = b
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.40, 0.43, 0.38) if i % 2 else Color(0.46, 0.49, 0.43)
		mi.material_override = m
		mi.position = Vector3(0, -0.05, -15.0 + 0.5 * i)
		_ground.add_child(mi)
	var gap := 2.3
	for i in ids.size():
		var f := SliceContent.form(StringName(ids[i]))
		var c := CharacterBody3D.new()
		root.add_child(c)
		var mid := i - (ids.size() - 1) * 0.5
		c.position = Vector3(gap * 0.75 * mid, 0, 0) if view in ["front", "game"] else Vector3(0, 0, gap * mid)
		var model := ModelLibrary.build(f.id, f.color, f.element)
		model.mover = c
		c.add_child(model)
		var fam: String = arms[i] if i < arms.size() else ARMS.get(ids[i], "-")
		if fam != "-":
			var w := SliceContent.weapon(fam)
			model.hold(ModelLibrary.weapon_shape(w))
			if MoveSets.of(fam).get("dual", false):
				model.hold_off(ModelLibrary.weapon_shape(w))
		c.velocity = Vector3(0, 0, -_speed)
		if _env("PLAY", "") != "":
			var s := MoveSets.of(fam)
			var list := []
			var cd: float = SliceContent.weapon(fam).swing_time if fam != "-" else 0.5
			for act: String in ([s.shot, s.shot, s.windup, s.shot] if s.has("shot") and fam != "-" else s.combo + [s.finisher]) + ["cast"]:
				list.append([act, 0.6 if act == s.windup else MoveSets.length(act, cd * (1.6 if act == s.get("finisher", "") else 1.0))])
			_acts.append([model, list, 0, 0.5])
		_movers.append(c)
	var cam := Camera3D.new()
	root.add_child(cam)
	var wide := gap * ids.size()
	match view:
		"front":
			cam.look_at_from_position(Vector3(0, 1.3, -wide * 0.62 - 1.5), Vector3(0, 0.95, 0))
			cam.fov = 45.0
		"game":
			cam.look_at_from_position(Vector3(0, 7.4, 7.6), Vector3(0, 0.6, -0.4))
			cam.fov = 50.0
		_:
			cam.look_at_from_position(Vector3(wide * 1.05 + 0.6, 1.25, 0), Vector3(0, 1.0, 0))
			cam.fov = 32.0
	cam.current = true


func _process(delta: float) -> bool:
	_t += delta
	_ground.position.z = fposmod(_t * _speed, 1.0)
	for a in _acts:
		if _t >= a[3]:
			var k: Array = a[1][a[2] % a[1].size()]
			(a[0] as CreatureModel).trigger(k[0], k[1])
			a[2] += 1
			a[3] = _t + float(k[1]) + (0.45 if a[2] % a[1].size() == 0 else 0.03)
	return _t > _secs * Engine.time_scale
