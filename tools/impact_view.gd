extends SceneTree
## A weapon's combo and charged blow against one body, at the game's real pace: the hit pause, the bite, the sparks and the recoil
## (step 618), a PNG a frame. MISS=1: the same swings through empty air. tools/impact_clip.py puts the two side by side.
##   $GODOT --path . --rendering-driver vulkan --fixed-fps 60 --resolution 560x480 --script res://tools/impact_view.gd -- <out_dir> <family>
## Environment: FORM (pyrefang), KIND (gristlehop: the body that is hit, a model id), MISS=1.

var _dir := ""
var _family := ""
var _w: WeaponDef
var _model: CreatureModel
var _foe: CreatureModel
var _me: Node3D
var _it: Node3D
var _plan: Array = []        # [at, action, length, combo multiple, finisher or charged]
var _t := -0.7
var _end := 0.0
var _frame := 0
var _miss := OS.get_environment("MISS") == "1"
var _log: Array = []


func _env(key: String, other: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else other


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_family = a[1]
	_w = SliceContent.weapon(_family)
	var stage := Node3D.new()
	root.add_child(stage)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.68, 0.72)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.55
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	stage.add_child(sun)
	for i in 40:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(14, 0.02, 0.5)
		m.mesh = b
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.42, 0.5, 0.36) if i % 2 == 0 else Color(0.38, 0.46, 0.33)
		m.material_override = mat
		m.position = Vector3(0, -0.01, 10.0 - i * 0.5)
		stage.add_child(m)
	_me = Node3D.new()
	stage.add_child(_me)
	var f := SliceContent.form(StringName(_env("FORM", "pyrefang")))
	_model = ModelLibrary.build(f.id, f.color, f.element)
	_me.add_child(_model)
	_model.hold(ModelLibrary.weapon_shape(_w))
	if MoveSets.of(_family).get("dual", false):
		_model.hold_off(ModelLibrary.weapon_shape(_w))
	_it = Node3D.new()
	stage.add_child(_it)
	_it.position = Vector3(0, 0, -minf(_w.reach * 0.75, 2.6))
	_it.rotation.y = PI
	_foe = ModelLibrary.build(StringName(_env("KIND", "gristlehop")), Color(0.6, 0.7, 0.5), Enums.Element.NEUTRAL)
	_it.add_child(_foe)
	_it.visible = not _miss
	var at := 0.0
	for i in _w.combo.size():
		var act := MoveSets.combo_action(_family, i, _w.combo.size())
		var last := i == _w.combo.size() - 1
		var cd := _w.swing_time * (1.6 if last else 1.0)
		_plan.append([at, act, MoveSets.length(act, cd), last, false])
		at += maxf(cd, 0.3) + 0.12
	var set_ := MoveSets.of(_family)
	at += 0.35
	_plan.append([at, set_.windup, 0.5, false, null])
	_plan.append([at + 0.5, set_.charge, MoveSets.charge_length(set_.charge), true, true])
	_end = at + 1.4
	var cam := Camera3D.new()
	cam.fov = 38.0
	stage.add_child(cam)
	var mid := _it.position * 0.5 + Vector3(0, 0.75, 0)
	cam.position = mid + Vector3(1.0, 0.45, 0.12).normalized() * 6.4
	cam.basis = Basis.looking_at(mid - cam.position, Vector3.UP)     # not in the tree yet: look_at can't
	cam.current = true


func _process(delta: float) -> bool:
	if _t > -0.3:
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.save_png(_dir.path_join("f_%04d.png" % _frame))
		_frame += 1
	_t += delta
	if not _plan.is_empty() and _t >= _plan[0][0]:
		var p: Array = _plan.pop_front()
		_model.trigger(p[1], p[2])
		if p[4] != null:
			create_timer(CreatureModel.contact_time(p[1], p[2])).timeout.connect(_contact.bind(p[3], p[4], p[1]))
	if _t > _end:
		var f := FileAccess.open(_dir.path_join("contacts.txt"), FileAccess.WRITE)
		f.store_string("\n".join(_log))
		f.close()
		return true
	return false


## On a timer, as PlayerController._until_contact: it runs out after the model has moved. Counted in _process it came a frame early (step 627),
## and a fast slam bit with the blade still overhead.
func _contact(big: bool, charged: bool, act: String) -> void:
	_log.append("%d %s" % [_frame, act])
	if not _miss:
		_land(big, charged, act)


## As PlayerController.swing and weapon_strike do it.
func _land(big: bool, charged: bool, act: String) -> void:
	_foe.trigger("hit", -1.0, _me.global_position)
	_foe.impact(0.1)
	if BlowFeel.bites(_family):
		_foe.recoil(_it.global_position - _me.global_position, BlowFeel.recoil(_w.weight(), big, false, false, false))
		_model.bite(_family, big)
	var size := PlayerController.blow_size(_w, big)
	ImpactFx.contact(_me.get_parent(), _me.global_position, _it.global_position, float(_env("RADIUS", "0.5")), 1.0, Color(1.0, 0.95, 0.75), roundi(6 * size), size)
	ImpactFeel.pause(self, BlowFeel.pause(_w.hitstop, big, Tuning.FINISH_SCALE_BASE, false)
		+ (BlowFeel.lost(_family, act, MoveSets.charge_length(act)) / Tuning.HITSTOP_SCALE if charged else 0.0))
