extends SceneTree
## Large close-up renders of one model, to judge form and finish (the sheet panels are too small):
##   tools/sh/render.sh model_closeup <out_dir> <id> [weapon]
## Writes <out_dir>/<id>_head.png, _upper.png, _legs.png, _full.png (each 1100 x 1100, three-quarter light).

const SIZE := Vector2i(1100, 1100)
const BG := Color(0.86, 0.87, 0.89)
## id: {part: [target (x, y, z), ortho size, camera direction]}
const SHOTS := {
	&"cindrel": {"head": [Vector3(0, 1.15, -0.1), 0.95, Vector3(0.55, 0.12, -1.0)],
		"upper": [Vector3(0, 0.85, 0), 1.5, Vector3(0.7, 0.2, -1.0)],
		"legs": [Vector3(0, 0.35, 0.05), 1.3, Vector3(0.8, 0.15, -0.8)],
		"full": [Vector3(0, 0.85, 0.35), 2.9, Vector3(0.75, 0.3, -0.75)]},
	&"pyrefang": {"head": [Vector3(0, 1.8, -0.15), 0.95, Vector3(0.55, 0.12, -1.0)],
		"upper": [Vector3(0, 1.4, 0), 1.9, Vector3(0.7, 0.2, -1.0)],
		"legs": [Vector3(0, 0.5, 0.05), 1.8, Vector3(0.8, 0.15, -0.8)],
		"full": [Vector3(0, 1.1, 0.35), 3.6, Vector3(0.75, 0.3, -0.75)]},
	&"magmaul": {"head": [Vector3(0, 1.75, -0.55), 1.3, Vector3(0.55, 0.12, -1.0)],
		"upper": [Vector3(0, 1.3, -0.1), 2.8, Vector3(0.7, 0.2, -1.0)],
		"legs": [Vector3(0, 0.3, 0.0), 2.0, Vector3(0.8, 0.15, -0.8)],
		"full": [Vector3(0, 1.1, 0.4), 4.6, Vector3(0.75, 0.3, -0.75)]},
}

var vp: SubViewport
var cam: Camera3D
var _queue: Array = []
var _wait := 0
var _cur := ""
var _out := "user://closeups"
var _id: StringName


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	_id = StringName(args[1])
	var with_weapon := "weapon" in args
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	vp = SubViewport.new()
	vp.size = SIZE
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var stage := Node3D.new()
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
	stage.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20, 150, 0)
	fill.light_energy = 0.35
	stage.add_child(fill)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	stage.add_child(cam)
	cam.current = true
	var inf := load("res://tools/model_sheet.gd").info(_id) as Array
	var m := ModelLibrary.build(_id, inf[1], inf[2])
	stage.add_child(m)
	m.set_process(false)
	if with_weapon:
		var w := ModelLibrary.weapon_shape(SliceContent.weapon("Double-Head Axe" if _id == &"magmaul" else "Longblade"))
		if w:
			m.hold(w)
	for part in SHOTS[_id]:
		_queue.append(part)


func _process(_delta: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	if _cur != "":
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var path := _out.path_join("%s_%s.png" % [_id, _cur])
		img.save_png(path)
		print(_id, " ", _cur, " → ", path)
		_cur = ""
	if _queue.is_empty():
		return true
	_cur = _queue.pop_front()
	var s: Array = SHOTS[_id][_cur]
	cam.size = s[1]
	cam.position = s[0] + (s[2] as Vector3).normalized() * 20.0
	cam.look_at(s[0], Vector3.UP)
	_wait = 4
	return false
