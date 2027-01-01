extends SceneTree
## Armor on the creature and on its own (docs/art/armor.md). Vulkan, through tools/sh/render.sh:
##   render.sh armor_sheet out.png worn <core|-> <board|-> <grade> [forms]   a row a form: front, side, back, game camera, its silhouette, raised arms
##   render.sh armor_sheet out.png grades <family,...> [form]                a row a family, Alpha to Omega, from the game camera behind
##   render.sh armor_sheet out.png cards <family,...>                        a row a family, Alpha to Omega, as the item card frames it
## SIZE=200x240 sets the panel.

const FORMS := ["cindrel", "pyrefang", "magmaul", "flarelock", "ashveil"]
var _vp: SubViewport
var _cam: Camera3D
var _stage: Node3D
var _args: PackedStringArray
var _panel := Vector2i(300, 360)


func _initialize() -> void:
	_args = OS.get_cmdline_user_args()
	if OS.get_environment("SIZE") != "":
		var s := OS.get_environment("SIZE").split("x")
		_panel = Vector2i(int(s[0]), int(s[1]))
	_go.call_deferred()


static func _gear(family: String, grade: int) -> GearItem:
	if family == "-" or family == "":
		return null
	return GearItem.of_armor(SliceContent.armor(family, grade))


func _stage_up() -> void:
	_vp = SubViewport.new()
	_vp.size = _panel
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	MenuScreen.light_stage(_vp, _vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.36, 0.42, 0.3)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.68, 0.85)
	env.environment.ambient_light_energy = 0.35
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	_vp.add_child(env)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_vp.add_child(_cam)
	_stage = Node3D.new()
	_vp.add_child(_stage)


func _shot() -> Image:
	for i in 3:
		await RenderingServer.frame_post_draw
	return _vp.get_texture().get_image()


func _clear() -> void:
	for c in _stage.get_children():
		_stage.remove_child(c)
		c.queue_free()


func _look(dir: Vector3, at: Vector3, size: float) -> void:
	dir = dir.normalized()
	_cam.transform = Transform3D(Basis.looking_at(-dir, Vector3.UP), at + dir * 10.0)
	_cam.size = size


func _wearer(form: String, core: GearItem, board: GearItem) -> CreatureModel:
	var f := SliceContent.form(StringName(form))
	var m := ModelLibrary.build(f.id, f.color, f.element)
	_stage.add_child(m)
	m.set_process(false)
	ArmorShapes.dress(m, core, board)
	return m


func _go() -> void:
	_stage_up()
	var rows: Array = []
	var mode := _args[1]
	if mode == "worn":
		var grade := int(_args[4])
		var forms: Array = _args[5].split(",") if _args.size() > 5 else FORMS
		for form: String in forms:
			_clear()
			var m := _wearer(form, _gear(_args[2], grade), _gear(_args[3], grade))
			var h: float = SliceContent.form(StringName(form)).body_height
			var size: float = maxf(h, 1.2) * 1.3
			var at := Vector3(0, h * 0.52, 0)
			var row: Array = []
			for dir in [Vector3(0.6, 0.35, -0.75), Vector3(1, 0.12, 0), Vector3(-0.55, 0.45, 0.75), Vector3(0, 1.25, 0.86)]:
				_look(dir, at, size)
				row.append(await _shot())
			var flat := StandardMaterial3D.new()
			flat.albedo_color = Color.BLACK
			flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
				mi.material_overlay = flat
			row.append(await _shot())
			for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
				mi.material_overlay = null
			for arm: Node3D in m.arms:
				arm.rotation.x = 2.6
			for i in 4:
				await process_frame
			_look(Vector3(-0.55, 0.45, 0.75), at, size)
			row.append(await _shot())
			rows.append(row)
	else:
		for family: String in _args[2].split(","):
			var row: Array = []
			for grade in 7:
				_clear()
				var g := _gear(family, grade)
				if mode == "cards":
					var model := ModelLibrary.item_shape(g)
					_stage.add_child(model)
					GearArt.frame(_cam, model)
				else:
					var form: String = _args[3] if _args.size() > 3 else "cindrel"
					var board := family.ends_with("Board")
					_wearer(form, null if board else g, g if board else null)
					var h: float = SliceContent.form(StringName(form)).body_height
					_look(Vector3(0, 1.25, 0.86), Vector3(0, h * 0.55, 0), maxf(h, 1.2) * 1.15)
				row.append(await _shot())
			rows.append(row)
	var first: Image = rows[0][0]
	var sheet := Image.create(_panel.x * rows[0].size(), _panel.y * rows.size(), false, first.get_format())
	for y in rows.size():
		for x in rows[y].size():
			sheet.blit_rect(rows[y][x], Rect2i(Vector2i.ZERO, _panel), Vector2i(x * _panel.x, y * _panel.y))
	sheet.save_png(_args[0])
	quit()
