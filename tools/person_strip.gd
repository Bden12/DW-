extends SceneTree
## Filmstrips of people (step 301): one row per move, eight moments across it, so you can judge the motion.
##   tools/sh/render.sh person_strip <out_dir> <id> [move ...]     (no moves = stands, hello, talk and every idle)
## Writes <out_dir>/<id>.png. "stand" shows 16 s of just standing; "turn" walks a player round them; "walk" is one stride, from the side.

const PANEL := Vector2i(170, 300)
const FRAMES := 8

var vp: SubViewport
var who: StringName
var out_dir := ""
var moves: Array = []
var m: PersonModel
var sheet: Image
var row := 0
var col := -1
var walker: Node3D
var cam: Camera3D
var wait := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0]
	who = StringName(args[1])
	moves = Array(args.slice(2))
	if moves.is_empty():
		moves = ["stand", "turn", "greet", "talk"]
		for i in PersonMoves.PEOPLE[who].idles:
			if not moves.has(i):
				moves.append(i)
	DirAccess.make_dir_recursive_absolute(out_dir)
	vp = SubViewport.new()
	vp.size = PANEL
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.86, 0.87, 0.89)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.55
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 150, 0)
	vp.add_child(sun)
	cam = Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.25
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(2.2, 2.4, -5.5), Vector3(0, 0.98, 0))
	cam.current = true
	walker = Node3D.new()
	vp.add_child(walker)
	sheet = Image.create(PANEL.x * FRAMES, PANEL.y * moves.size(), false, Image.FORMAT_RGB8)


func _start() -> void:
	if m:
		m.free()
	walker.position = Vector3(0, 0, -3)
	m = PersonModel.make(who)
	vp.add_child(m)
	m.set_process(false)
	m._seen = walker
	m._scan = 1e9
	m._idle_left = 1e9
	m._stand_left = 2.0 if moves[row] == "stand" else 1e9
	m.settle(2.0)
	cam.look_at_from_position(Vector3(2.2, 2.4, -5.5), Vector3(0, 0.98, 0))
	if moves[row] == "walk":
		m._seen = null
		_stroll(1.5)
		return
	if not moves[row] in ["stand", "turn"]:
		m.trigger(moves[row], 3.0 if moves[row] == "talk" else -1.0)


## Moves them on at Pell's pace, the camera beside them.
func _stroll(seconds: float) -> void:
	for i in int(seconds * 60.0):
		m.position.z -= 2.7 / 60.0
		m._pose_body(1.0 / 60.0)
	cam.look_at_from_position(m.position + Vector3(5.5, 1.6, -0.6), m.position + Vector3(0, 0.98, 0))


func _process(_d: float) -> bool:
	if wait > 0:
		wait -= 1
		return false
	if col >= 0:
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, PANEL), Vector2i(PANEL.x * col, PANEL.y * row))
		if col == FRAMES - 1:
			row += 1
			col = -1
	if row >= moves.size():
		var path := out_dir.path_join(String(who) + ".png")
		sheet.save_png(path)
		print(who, " ", moves, " → ", path)
		return true
	if col < 0:
		_start()
	col += 1
	var span := 16.0 if moves[row] == "stand" else (6.0 if moves[row] == "turn" else maxf(m._action_len, 3.0 if moves[row] == "talk" else 0.5))
	var t := 0.0
	if moves[row] == "walk":
		_stroll(0.075)
		wait = 3
		return false
	while t < span / FRAMES:
		if moves[row] == "turn":
			walker.position = Vector3(0, 0, -3).rotated(Vector3.UP, (m._t - 2.5) / span * 3.6)
		m._pose_body(1.0 / 60.0)
		t += 1.0 / 60.0
	wait = 3
	return false
