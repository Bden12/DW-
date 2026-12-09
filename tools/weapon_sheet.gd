extends SceneTree
## A lineup of every weapon family's stand-in model (docs/art/README.md §7, Weapon models):
## a column per family; rows: side view (axe blades), top view (sword flats, barrels), and the
## weapon in Pyrefang's hand from the game camera.
##   xvfb-run godot --path . --rendering-driver vulkan --script res://tools/weapon_sheet.gd -- <out.png>

const PANEL := Vector2i(220, 240)
const BG := Color(0.86, 0.87, 0.89)
const FAMILIES := ["Longblade", "Twinblades", "Greatblade", "Double-Head Axe", "Honed Axe", "Thin Axe",
	"Handcannon", "Rifle", "Scattergun"]
## [camera direction, ortho size, show the creature]
const ROWS := [[Vector3(1, 0.05, 0), 1.9, false], [Vector3(0.001, 1, 0), 1.9, false], [Vector3(0.35, 1.2, 0.8), 2.9, true]]

var out := "res://docs/art/weapons.png"
var vp: SubViewport
var cam: Camera3D
var stage: Node3D
var _jobs: Array = []
var _cur: Node3D
var _wait := 0
var _sheet: Image
var _job: Array


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	vp = SubViewport.new()
	vp.size = PANEL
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
	env.environment.ambient_light_energy = 0.6
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	stage.add_child(sun)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	stage.add_child(cam)
	cam.current = true
	_sheet = Image.create(PANEL.x * FAMILIES.size(), PANEL.y * ROWS.size(), false, Image.FORMAT_RGB8)
	_sheet.fill(BG)
	for r in ROWS.size():
		for c in FAMILIES.size():
			_jobs.append([r, c])


func _show(job: Array) -> void:
	if _cur:
		_cur.queue_free()
	var row: Array = ROWS[job[0]]
	var w := SliceContent.weapon(FAMILIES[job[1]])
	var at := Vector3.ZERO
	if row[2]:
		var m := ModelLibrary.build(&"pyrefang", SliceContent.form(&"pyrefang").color, Enums.Element.FIRE)
		stage.add_child(m)
		m.set_process(false)
		m.hold(ModelLibrary.weapon_shape(w))
		m.hold_off(ModelLibrary.weapon_shape(w) if MoveSets.of(w.family).get("dual", false) else null)
		_cur = m
		at = Vector3(0, 0.9, -0.3)
	else:
		var wp := ModelLibrary.weapon_shape(w)
		stage.add_child(wp)
		_cur = wp
		at = Vector3(0, 0, -0.55 if not w.ranged else -0.15)
	var dir: Vector3 = (row[0] as Vector3).normalized()
	cam.size = row[1]
	cam.position = at + dir * 10.0
	cam.look_at(at, Vector3.UP if absf(dir.y) < 0.99 else Vector3(0, 0, -1))


func _process(_d: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	if _job:
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		_sheet.blit_rect(img, Rect2i(Vector2i.ZERO, PANEL), Vector2i(PANEL.x * _job[1], PANEL.y * _job[0]))
	if _jobs.is_empty():
		_sheet.save_png(out)
		print("weapons → ", out)
		return true
	_job = _jobs.pop_front()
	_show(_job)
	_wait = 3
	return false
