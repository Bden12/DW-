extends SceneTree
## Cut-out portraits for the website (docs/website/README.md): one creature a file on a clear background, trimmed to its shape,
## lit by a warm key and a cool rim so it sits on the site's night palette.
##   "$PYTHON" tools/sh/quiet_window.py "$GODOT" --path . --rendering-driver vulkan --audio-driver Dummy --resolution 640x360
##       --script res://tools/site_portraits.gd -- <out dir> <id[:weapon family[:yaw]]> ...
## yaw: degrees round the creature from its front (default 32).

const Sheet := preload("res://tools/model_sheet.gd")
const SIZE := 1400

var out_dir := ""
var queue: Array = []
var vp: SubViewport
var cam: Camera3D
var stage: Node3D
var model: Node3D
var id := &""
var wait := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0]
	queue = Array(args.slice(1))
	DirAccess.make_dir_recursive_absolute(out_dir)
	vp = SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	stage = Node3D.new()
	vp.add_child(stage)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.74, 0.92)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 4.0
	we.environment = env
	stage.add_child(we)
	_light(Vector3(-38, 150, 0), Color(1.0, 0.9, 0.74), 2.0)     # key, from the camera's side
	_light(Vector3(-15, -70, 0), Color(0.45, 0.85, 1.0), 1.5)    # rim
	_light(Vector3(-25, 40, 0), Color(0.5, 0.75, 1.0), 1.1)      # rim, the other side
	cam = Camera3D.new()
	cam.fov = 24.0
	stage.add_child(cam)
	cam.current = true


func _light(turn: Vector3, color: Color, energy: float) -> void:
	var l := DirectionalLight3D.new()
	l.rotation_degrees = turn
	l.light_color = color
	l.light_energy = energy
	stage.add_child(l)


## The box round everything drawn, in the stage's space.
func _bounds(n: Node, box: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).visible and (n as MeshInstance3D).mesh:
		var b: AABB = (n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb()
		box[0] = b if box.is_empty() else (box[0] as AABB).merge(b)
	for c in n.get_children():
		_bounds(c, box)


func _process(_delta: float) -> bool:
	if wait > 0:
		wait -= 1
		return false
	if model:
		var img := vp.get_texture().get_image()
		var used := img.get_used_rect()
		if used.has_area():
			img.get_region(used).save_png(out_dir.path_join("%s.png" % id))
			print(id, " ", used.size)
		else:
			print(id, " EMPTY")
		model.queue_free()
		model = null
		wait = 3
		return false
	if queue.is_empty():
		return true
	var job: PackedStringArray = String(queue.pop_front()).split(":")
	id = StringName(job[0])
	var inf: Array = Sheet.info(id)
	var m := ModelLibrary.build(id, inf[1], inf[2])
	stage.add_child(m)
	m.set_process(false)
	if job.size() > 1 and job[1] != "":
		m.hold(ModelLibrary.weapon_shape(SliceContent.weapon(job[1])))
	model = m
	var box: Array = []
	box.resize(0)
	var h: float = inf[0]
	box.append(AABB(Vector3(-h * 0.3, 0, -h * 0.3), Vector3(h * 0.6, h, h * 0.6)))
	_bounds(m, box)
	var b: AABB = box[0]
	var yaw := deg_to_rad(float(job[2]) if job.size() > 2 else 32.0)
	var dir := Vector3(sin(yaw), 0.16, -cos(yaw)).normalized()
	var reach := b.size.length() * 0.5
	cam.position = b.get_center() + dir * reach / sin(deg_to_rad(cam.fov * 0.5)) * 1.03
	cam.look_at(b.get_center())
	wait = 6
	return false
