extends SceneTree
## Animation filmstrips (docs/art/README.md §7): one PNG per creature, a row per clip, frames
## left to right at a fixed step, so timing, arcs and spacing can be judged on paper.
##   xvfb-run godot --path . --rendering-driver vulkan --script res://tools/anim_sheet.gd -- <out_dir> [id ...]
##   ... -- <out_dir> reel <id>   one PNG per frame at 30 fps (run, stop, the attack chain, a
##                                flinch and a fall), for making a GIF.
## Clips: walk, run (the creature's real top speed), the attack chain (forehand → backhand →
## finisher), cast, and a flinch then a death.

const PANEL := Vector2i(200, 240)
const COLS := 12
const DT := 1.0 / 60.0
const BG := Color(0.86, 0.87, 0.89)

var out_dir := "res://docs/art/anim"
var ids: Array = []
var vp: SubViewport
var cam: Camera3D
var stage: Node3D
var ground: Node3D
var _jobs: Array = []     # [id, clip]
var _sheet: Image
var _row := 0
var _col := 0
var _model: CreatureModel
var _mover: CharacterBody3D
var _clip: Dictionary
var _sim_t := 0.0
var _wait := 0
var _cur_id: StringName
var _h := 1.0
var _reel := false
var _frame := 0


static func clips(id: StringName) -> Array:
	var top := 6.0 if id in [&"cindrel", &"pyrefang", &"magmaul"] else \
		float(SliceContent.enemy_data(String(id).capitalize()).get("speed", 3.0))
	return [
		{"name": "walk", "speed": 1.2, "warm": 1.0, "step": 0.06},
		{"name": "run", "speed": maxf(top, 2.0), "warm": 1.0, "step": 0.035},
		{"name": "combo", "speed": 0.0, "warm": 0.4, "step": 0.08,
			"actions": [[0.0, "attack", 0.3], [0.3, "attack2", 0.3], [0.6, "charge", 0.5]]},
		{"name": "cast", "speed": 0.0, "warm": 0.4, "step": 0.045, "actions": [[0.0, "cast", 0.45]]},
		{"name": "hit_die", "speed": 0.0, "warm": 0.4, "step": 0.09,
			"actions": [[0.0, "hit", 0.32], [0.36, "die", 0.9]]},
	]


## [height, color, element] for a model id (as tools/model_sheet.gd).
static func info(id: StringName) -> Array:
	if id in [&"cindrel", &"pyrefang", &"magmaul"]:
		var f := SliceContent.form(id)
		return [f.body_height, f.color, f.element]
	var d: Dictionary = SliceContent.enemy_data(String(id).capitalize())
	return [1.2 + d.radius if id != &"spire_leviathan" else 2.9, d.color, d.element]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	for i in range(1, args.size()):
		if args[i] == "reel":
			_reel = true
		else:
			ids.append(StringName(args[i]))
	if ids.is_empty():
		ids = [&"cindrel", &"pyrefang", &"magmaul", &"gristlehop", &"rustcarapace", &"stormwing"]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	vp = SubViewport.new()
	vp.size = Vector2i(480, 420) if _reel else PANEL
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	stage = Node3D.new()
	vp.add_child(stage)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = BG
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.55
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	stage.add_child(sun)
	# A striped floor, so the feet can be seen to stay put as the body passes over them.
	ground = Node3D.new()
	stage.add_child(ground)
	var light := StandardMaterial3D.new()
	light.albedo_color = Color(0.72, 0.74, 0.7)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.6, 0.62, 0.58)
	for i in 200:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(4, 0.02, 0.5)
		m.mesh = b
		m.material_override = light if i % 2 == 0 else dark
		m.position = Vector3(0, -0.01, 10.0 - i * 0.5)
		ground.add_child(m)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	stage.add_child(cam)
	cam.current = true
	for id in ids:
		if _reel:
			_jobs.append([id, {"name": "reel", "speed": 0.0, "warm": 0.5, "step": 1.0 / 30.0, "frames": 150,
				"speeds": [[0.0, 1.4], [1.2, 6.0], [2.6, 0.0]],
				"actions": [[3.0, "attack", 0.3], [3.3, "attack2", 0.3], [3.6, "charge", 0.5],
					[4.3, "hit", 0.4], [4.6, "die", 0.9]]}])
			continue
		for c in clips(id):
			_jobs.append([id, c])


func _start(id: StringName, clip: Dictionary) -> void:
	if _model:
		_mover.queue_free()
	if id != _cur_id:
		_cur_id = id
		_h = info(id)[0]
		_sheet = Image.create(PANEL.x * COLS, PANEL.y * clips(id).size(), false, Image.FORMAT_RGB8)
		_sheet.fill(BG)
		_row = 0
	_clip = clip
	_mover = CharacterBody3D.new()
	stage.add_child(_mover)
	var inf := info(id)
	_model = ModelLibrary.build(id, inf[1], inf[2])
	_model.mover = _mover
	_mover.add_child(_model)
	_model.set_process(false)   # after add_child: becoming ready turns processing back on
	if id in [&"cindrel", &"pyrefang"]:
		_model.hold(ModelLibrary.weapon_shape(SliceContent.weapon("Longblade")))
	elif id == &"magmaul":
		_model.hold(ModelLibrary.weapon_shape(SliceContent.weapon("Double-Head Axe")))
	if _model.flyer:
		_model.position.y = 0.9
	_mover.velocity = Vector3(0, 0, -float(clip.speed))
	_sim_t = 0.0
	_col = 0
	_advance(float(clip.warm))


func _advance(seconds: float) -> void:
	var n := roundi(seconds / DT)
	for i in n:
		var t0 := _sim_t - float(_clip.warm)
		for sp in _clip.get("speeds", []):
			if t0 < sp[0] and t0 + DT >= sp[0]:
				_mover.velocity = Vector3(0, 0, -float(sp[1]))
		for a in _clip.get("actions", []):
			if t0 < a[0] and t0 + DT >= a[0]:
				_model.trigger(a[1], a[2], _mover.global_position + Vector3(0, 0, -3))
		_mover.position += _mover.velocity * DT
		_model._process(DT)
		_sim_t += DT
	var at := _mover.global_position + Vector3(0, _h * 0.5, 0)
	cam.size = maxf(_h * 1.5, 2.0)
	var dir := Vector3(1, 0.35, -0.35).normalized()
	cam.position = at + dir * 20.0
	cam.look_at(at, Vector3.UP)


func _process(_delta: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	if _reel and _model:
		var shot := vp.get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		shot.save_png(out_dir.path_join("%s_%03d.png" % [_cur_id, _frame]))
		_frame += 1
		if _frame >= int(_clip.frames):
			print(_cur_id, " reel → ", out_dir)
			return true
		_advance(float(_clip.step))
		_wait = 1
		return false
	if _model == null or _col >= COLS:
		if _model and _col >= COLS:
			_row += 1
			if _row >= clips(_cur_id).size():
				var path := out_dir.path_join(String(_cur_id) + ".png")
				_sheet.save_png(path)
				print(_cur_id, " → ", path)
		if _jobs.is_empty():
			return true
		var job: Array = _jobs.pop_front()
		_start(job[0], job[1])
		_wait = 3
		return false
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	_sheet.blit_rect(img, Rect2i(Vector2i.ZERO, PANEL), Vector2i(PANEL.x * _col, PANEL.y * _row))
	_col += 1
	_advance(float(_clip.step))
	_wait = 2
	return false
