extends SceneTree
## args: out_png form variant grade yaw_list...  variant: today | a | b | c . One row per request line in JOBS file.
var _vp: SubViewport
var _cam: Camera3D
var _stage: Node3D
const DIR := "/tmp/claude-0/s/958326328569/scratchpad/mock/out/"
const PANEL := Vector2i(560, 620)


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	_vp = SubViewport.new()
	_vp.size = PANEL
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	MenuScreen.light_stage(_vp, _vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.23, 0.27, 0.22)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.68, 0.85)
	env.environment.ambient_light_energy = 0.35
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment.glow_enabled = true
	env.environment.glow_intensity = 0.5
	env.environment.glow_hdr_threshold = 0.95
	_vp.add_child(env)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_vp.add_child(_cam)
	_stage = Node3D.new()
	_vp.add_child(_stage)
	var views := {"front": Vector3(0.62, 0.30, -0.72), "back": Vector3(-0.55, 0.55, 0.70), "game": Vector3(0, 1.25, 0.86)}
	# job: form:variant:top:view
	for job: String in OS.get_cmdline_user_args():
		var p := job.split(":")
		var form := p[0]
		var top := int(p[2])
		for c in _stage.get_children():
			_stage.remove_child(c)
			c.queue_free()
		var f := SliceContent.form(StringName(form))
		var m := ModelLibrary.build(f.id, f.color, f.element)
		_stage.add_child(m)
		m.set_process(false)
		var grade := Enums.Grade.OMEGA if top else Enums.Grade.BETA
		var core := GearItem.of_armor(SliceContent.armor("Storm Harness", grade))
		var board := GearItem.of_armor(SliceContent.armor("Longsight Board", grade))
		if p[1] == "today":
			ArmorShapes.dress(m, core, board)
		else:
			_mock(m, p[1], form, top)
		var h: float = f.body_height
		var dir: Vector3 = (views[p[3]] as Vector3).normalized()
		var at := Vector3(0, h * 0.54, 0.05)
		_cam.transform = Transform3D(Basis.looking_at(-dir, Vector3.UP), at + dir * 10.0)
		_cam.size = maxf(h, 1.2) * (1.62 if form == "magmaul" else 1.28)
		for i in 4:
			await RenderingServer.frame_post_draw
		_vp.get_texture().get_image().save_png(DIR + job.replace(":", "_") + ".png")
	quit()


func _mock(m: CreatureModel, v: String, form: String, top: int) -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	doc.append_from_file(DIR + "%s_%s_%d.glb" % [v, form, top], state)
	var scene := doc.generate_scene(state)
	var finish := {
		# metal, edge, grip, metallic, roughness
		"a": [Color("#2F4A86"), Color("#E9EEF6"), Color("#151A28"), 0.65, 0.22],
		"b": [Color("#2E4374"), Color("#D5DDEB"), Color("#161A26"), 0.55, 0.3],
		"c": [Color("#46557C"), Color("#E6CF8A"), Color("#1A1E2E"), 0.55, 0.3],
	}
	var l: Array = finish[v]
	var mats := {
		"metal": ModelLibrary._weapon_mat(l[0], l[3], l[4], 0.0),
		"edge": ModelLibrary._weapon_mat(l[1], 0.3, 0.3, 0.0),
		"grip": ModelLibrary._weapon_mat(l[2], 0.1, 0.6, 0.0),
		"accent": ModelLibrary._weapon_mat(Color("#C9A855"), 0.75, 0.28, 0.0),
		"glow": ModelLibrary._weapon_mat(Color("#36BFFF"), 0.0, 0.3, 0.8 if top else 0.6),
	}
	var back := ModelLibrary.rest_in_model(m.hips, m).affine_inverse()
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var c := MeshInstance3D.new()
		c.mesh = mi.mesh
		for i in mi.mesh.get_surface_count():
			var slot: String = mi.mesh.surface_get_material(i).resource_name
			c.set_surface_override_material(i, mats.get(slot, mats.metal))
		c.transform = back
		m.hips.add_child(c)
	scene.free()
