extends SceneTree
# args: out_dir then glb paths. Renders q34, face, game, front, back for each in the game's outdoor light.
var vp: SubViewport; var cam: Camera3D; var jobs: Array = []; var cur: Node3D; var wait := 0; var out := ""; var shown := ""
const SZ := Vector2i(1080, 1200)
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0]
	vp = SubViewport.new(); vp.size = SZ; vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp)
	var W: GDScript = load("res://world_look.gd")
	var l: Dictionary = W.build(vp); W.apply(l.env, l.sun, 1.0)
	(l.env as Environment).background_color = Color(0.36, 0.47, 0.42)
	(l.env as Environment).fog_enabled = false
	pass   # key light from the front for judging the face
	var g := MeshInstance3D.new(); var pm := CylinderMesh.new(); pm.top_radius = 1.5; pm.bottom_radius = 1.5; pm.height = 0.1; g.mesh = pm; g.position.y = -0.05
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.42, 0.5, 0.36); gm.roughness = 1.0; g.material_override = gm; vp.add_child(g)
	cam = Camera3D.new(); vp.add_child(cam); cam.current = true
	for i in range(1, a.size()):
		for v in (OS.get_environment("VIEWS").split(",") if OS.get_environment("VIEWS") else PackedStringArray(["q34", "face", "game", "front", "back"])): jobs.append([a[i], v])
func _load(p: String) -> void:
	if cur: cur.free()
	var d := GLTFDocument.new(); var s := GLTFState.new(); d.append_from_file(p, s); cur = d.generate_scene(s); vp.add_child(cur)
	for mi: MeshInstance3D in cur.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if m.resource_name == "fox_fur": m.rim_enabled = true; m.rim = 0.35; m.rim_tint = 0.6
	shown = p
var pend: Array = []
func _process(_d: float) -> bool:
	if wait > 0: wait -= 1; return false
	if pend.size():
		vp.get_texture().get_image().save_png("%s/%s_%s.png" % [out, String(pend[0]).get_file().get_basename(), pend[1]]); pend = []
	if jobs.is_empty(): return true
	var j: Array = jobs.pop_front()
	if j[0] != shown: _load(j[0])
	var c := {"q34": [Vector3(0.62, 0.22, -1), 0.86, 4.6, 26.0], "face": [Vector3(0.18, 0.06, -1), 1.14, 2.6, 24.0], "game": [Vector3(0.0, 1.43, 1.0), 0.72, 6.2, 15.0],
		"fface": [Vector3(0, 0.03, -1), 1.14, 2.6, 26.0], "sface": [Vector3(1, 0.05, -0.12), 1.14, 2.6, 26.0], "face2": [Vector3(0.45, 0.06, -1), 1.14, 2.6, 26.0], "front": [Vector3(0, 0.1, -1), 0.86, 4.6, 26.0], "back": [Vector3(-0.8, 0.35, 1), 0.86, 4.6, 26.0]}[j[1]] as Array
	var h: float = c[1]
	(vp.find_children("*", "DirectionalLight3D", true, false)[0] as Node3D).rotation_degrees = Vector3(-48, -38, 0) if j[1] == "game" else Vector3(-42, 152, 0)
	if j[1] == "face" and "puff" in j[0]: h -= 0.12
	cam.fov = c[3]; cam.position = Vector3(0, h, 0) + (c[0] as Vector3).normalized() * float(c[2]); cam.look_at(Vector3(0, h, 0))
	if j[1] == "game": cam.position.x += 0.07; cam.fov = 16.6
	if j[1] == "face" and "puff" in j[0]: cam.fov = 26.0
	pend = j; wait = 6; return false
