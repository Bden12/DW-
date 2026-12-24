extends SceneTree
## Every coat (Coats, step 468) on every player form, one row a form, from the front and a little above:
##   tools/sh/render.sh coat_sheet <out.png>

const CELL := Vector2i(200, 260)

var vp: SubViewport
var frames := 0


func _initialize() -> void:
	var forms: Array[StringName] = [&"cindrel", &"pyrefang", &"magmaul", &"flarelock", &"ashveil"]
	var coats: Array = Coats.ALL.keys()
	vp = SubViewport.new()
	vp.size = Vector2i(CELL.x * coats.size(), CELL.y * forms.size())
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.42, 0.45, 0.48)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.82, 0.95)
	env.environment.ambient_light_energy = 0.5
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 150, 0)
	sun.light_energy = 1.3
	vp.add_child(sun)
	for r in forms.size():
		var f := SliceContent.form(forms[r])
		for c in coats.size():
			var pivot := Node3D.new()
			pivot.position = Vector3(((coats.size() - 1) / 2.0 - c) * 2.0, ((forms.size() - 1) / 2.0 - r) * 2.6 - 0.9, 0)
			pivot.rotation_degrees = Vector3(12, 25, 0)
			pivot.scale = Vector3.ONE * 1.5 / f.body_height
			vp.add_child(pivot)
			pivot.add_child(ModelLibrary.build(f.id, f.color, f.element, Coats.ALL[coats[c]][1]))
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.6 * forms.size()
	cam.position = Vector3(0, 0, -12)
	cam.rotation.y = PI
	vp.add_child(cam)
	cam.current = true


func _process(_d: float) -> bool:
	frames += 1
	if frames == 20:
		vp.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
		return true
	return false
