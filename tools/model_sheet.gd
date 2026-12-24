extends SceneTree
## Renders design-sheet views of every creature model (docs/art/creatures/*.md):
##   one PNG per creature with six panels, left to right:
##   front · three-quarter · side · back · game camera (high, from behind) · game-camera silhouette
## and a lineup of every creature at true scale.
##   add `face` for close-ups of the head (eyes, ears) instead of the whole body (no lineup).
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/model_sheet.gd -- <out_dir> [id ...]

const PANEL := Vector2i(360, 450)
const BG := Color(0.86, 0.87, 0.89)
## [name, camera direction from the target (x, y, z), ortho size factor]
const VIEWS := [
	["front", Vector3(0, 0.15, -1), 1.0],
	["three_quarter", Vector3(0.75, 0.35, -0.75), 1.0],
	["side", Vector3(1, 0.15, 0), 1.0],
	["back", Vector3(-0.55, 0.35, 0.85), 1.0],
	["game", Vector3(0, 1.25, 0.8), 1.05],
]

var out_dir := "res://docs/art/sheets"
var ids: Array = []
var vp: SubViewport
var cam: Camera3D
var stage: Node3D
var _queue: Array = []   # [kind, data]
var _wait := 0
var _sheet: Image
var _panel_i := 0
var _current: Node3D
var _cur_id: StringName
var _cur_h := 1.0
var face := false   # close-up of the head


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	for i in range(1, args.size()):
		if args[i] == "ink":
			ModelLibrary.ink = true
		elif args[i] == "face":
			face = true
		elif args[i] == "toon":
			ModelLibrary.toon = true
		else:
			ids.append(StringName(args[i]))
	if ids.is_empty():
		ids = ModelLibrary.IDS.duplicate()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	vp = SubViewport.new()
	vp.size = PANEL
	vp.own_world_3d = true
	vp.transparent_bg = false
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
	stage.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20, 150, 0)
	fill.light_energy = 0.35
	stage.add_child(fill)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # it jumps between views
	stage.add_child(cam)
	cam.current = true
	for id in ids:
		_queue.append(["creature", id])
	if not face:
		_queue.append(["lineup", null])


## [height, color, element] for a model id, from the slice content.
static func info(id: StringName) -> Array:
	if id in [&"cindrel", &"pyrefang", &"magmaul", &"flarelock", &"ashveil"]:
		var f := SliceContent.form(id)
		return [f.body_height, f.color, f.element]
	if ModelLibrary.NPC_IDS.has(id):
		return [1.85, Color(0.55, 0.5, 0.62), Enums.Element.WATER]
	if id == &"glimmerwick":   # the Lantern Deep's guide (GDD 20): not an enemy, so no SliceContent row
		return [2.1, Color("4a5148"), Enums.Element.GROUND]
	if id == &"wickgulper":    # its look alone so far (step 464): its row comes with its fight
		return [1.7, Color("c4b9ac"), Enums.Element.DARK]
	var name := String(id).capitalize()
	var d: Dictionary = SliceContent.enemy_data(name)
	var h: float = d.get("height", 1.2 + d.radius)
	if id == &"spire_leviathan":
		h = 2.9
	if id == &"zenith_sovereign":
		h /= ZenithSovereign.MODEL_SCALE   # the boss scales its model up; the sheet shows it at its own size
	return [h, d.color, d.element]


func _spawn(id: StringName, at: Vector3) -> Node3D:
	var inf := info(id)
	var m := ModelLibrary.build(id, inf[1], inf[2])
	m.position = at
	stage.add_child(m)
	if m is PersonModel:
		(m as PersonModel).settle(1.5)
	m.set_process(false)   # rest pose: the procedural idle stays still for the sheet
	if m.shutters >= 0.0:   # wing-case shutters stand open, as they do in the game
		for i in m.wings.size():
			m.wings[i].rotation.z = (-1.0 if i % 2 == 0 else 1.0) * CreatureModel.SHUTTER_SWING * 0.7
	var w := ModelLibrary.weapon_shape(SliceContent.weapon("Longblade")) if id in [&"cindrel", &"pyrefang"] else null
	if id == &"magmaul":
		w = ModelLibrary.weapon_shape(SliceContent.weapon("Double-Head Axe"))
	if id == &"flarelock":
		w = ModelLibrary.weapon_shape(SliceContent.weapon("Launcher"))
	if w:
		m.hold(w)
	return m


func _aim(target: Vector3, dir: Vector3, size: float) -> void:
	cam.size = size
	cam.position = target + dir.normalized() * 20.0
	cam.look_at(target, Vector3.UP if absf(dir.normalized().y) < 0.99 else Vector3.FORWARD)


func _process(_delta: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	if _current == null and _queue.is_empty():
		return true
	if _current == null:
		var job: Array = _queue.pop_front()
		if job[0] == "creature":
			_cur_id = job[1]
			_cur_h = info(_cur_id)[0]
			_current = _spawn(_cur_id, Vector3.ZERO)
			_sheet = Image.create(PANEL.x * (VIEWS.size() + 1), PANEL.y, false, Image.FORMAT_RGB8)
			_panel_i = 0
			_set_view(0)
		else:
			_lineup()
		_wait = 4
		return false
	# Grab the panel that has just rendered.
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	if _cur_id == &"__lineup":
		img.save_png(out_dir.path_join("lineup.png"))
		print("lineup → ", out_dir.path_join("lineup.png"))
		_current.queue_free()
		_current = null
		vp.size = PANEL
		_wait = 2
		return false
	_sheet.blit_rect(img, Rect2i(Vector2i.ZERO, PANEL), Vector2i(PANEL.x * _panel_i, 0))
	if _panel_i == VIEWS.size() - 1:
		_sheet.blit_rect(_silhouette(img), Rect2i(Vector2i.ZERO, PANEL), Vector2i(PANEL.x * VIEWS.size(), 0))
		var path := out_dir.path_join(String(_cur_id) + ".png")
		_sheet.save_png(path)
		print(_cur_id, " → ", path)
		_current.queue_free()
		_current = null
		_wait = 2
		return false
	_panel_i += 1
	_set_view(_panel_i)
	_wait = 3
	return false


func _set_view(i: int) -> void:
	var v: Array = VIEWS[i]
	var size := maxf(_cur_h * 1.35, 2.0) * float(v[2])
	if _cur_id == &"spire_leviathan":
		size = 4.6
	var hd: Node3D = _current.find_child("Head", true, false) if face else null
	if _current is PersonModel and face:
		var pm := _current as PersonModel
		_aim(pm.skel.global_transform * pm.skel.get_bone_global_pose(pm.skel.find_bone("Head")).origin + Vector3(0, 0.1, 0), v[1], 0.62 * float(v[2]))
		return
	if hd:
		_aim(hd.global_position + Vector3(0, 0.12, 0), v[1], 0.95 * float(v[2]))
		return
	_aim(Vector3(0, _cur_h * 0.5, 0), v[1], size)


## Everything that isn't background turns black: what the shape reads as from the game camera.
func _silhouette(img: Image) -> Image:
	var s := img.duplicate() as Image
	for y in s.get_height():
		for x in s.get_width():
			var c := s.get_pixel(x, y)
			var d := absf(c.r - BG.r) + absf(c.g - BG.g) + absf(c.b - BG.b)
			s.set_pixel(x, y, Color(0.08, 0.08, 0.1) if d > 0.06 else BG)
	return s


## Every creature side by side at true scale, three-quarter view.
func _lineup() -> void:
	_cur_id = &"__lineup"
	var holder := Node3D.new()
	stage.add_child(holder)
	var x := 0.0
	var list: Array = ModelLibrary.IDS
	for id in list:
		var w := 1.2 if id != &"spire_leviathan" else 2.4
		if id in [&"magmaul", &"rustcarapace", &"sluiceguard"]:
			w = 1.9
		x += w * 0.5
		var m := _spawn(id, Vector3(x, 0, 0))
		m.reparent(holder)
		x += w * 0.5 + 0.35
	holder.position.x = -x * 0.5
	_current = holder
	vp.size = Vector2i(2000, 560)
	cam.size = maxf(3.4, (x + 0.6) / (2000.0 / 560.0))
	cam.position = Vector3(0, 1.45, 0) + Vector3(0.18, 0.12, -1).normalized() * 20.0
	cam.look_at(Vector3(0, 1.45, 0), Vector3.UP)
