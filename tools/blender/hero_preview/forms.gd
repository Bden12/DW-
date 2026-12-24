extends SceneTree
# Grown forms with their gun, in the game's outdoor light. args: out_dir weapons_dir then glb paths (a .json beside each says where the gun sits).
# Writes <take>_<view>.png: q34, face, game (the game camera), side, back.
const SZ := Vector2i(1080, 1200)
const VIEWS := ["q34", "face", "game", "side", "back"]
const SLOTS := {"steel": Color(0.42, 0.44, 0.48), "edge": Color(0.72, 0.74, 0.78), "trim": Color(0.66, 0.52, 0.24), "grip": Color(0.30, 0.19, 0.12), "dark": Color(0.10, 0.10, 0.12), "glow": Color(1.0, 0.55, 0.15)}
var vp: SubViewport; var cam: Camera3D; var jobs: Array = []; var cur: Node3D; var shown := ""; var hold := {}
var wait := 0; var pend: Array = []; var out := ""; var guns := ""
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0]; guns = a[1]
	vp = SubViewport.new(); vp.size = SZ; vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp)
	var W: GDScript = load("res://world_look.gd")
	var l: Dictionary = W.build(vp); W.apply(l.env, l.sun, 1.0)
	(l.env as Environment).background_color = Color(0.36, 0.47, 0.42); (l.env as Environment).fog_enabled = false
	var g := MeshInstance3D.new(); var pm := CylinderMesh.new(); pm.top_radius = 1.7; pm.bottom_radius = 1.7; pm.height = 0.1; g.mesh = pm; g.position.y = -0.05
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.42, 0.5, 0.36); gm.roughness = 1.0; g.material_override = gm; vp.add_child(g)
	cam = Camera3D.new(); vp.add_child(cam); cam.current = true
	for i in range(2, a.size()):
		for v in VIEWS: jobs.append([a[i], v])
func _glb(p: String) -> Node3D:
	var d := GLTFDocument.new(); var s := GLTFState.new(); d.append_from_file(p, s); return d.generate_scene(s)
func _load(p: String) -> void:
	if cur: cur.free()
	cur = _glb(p); vp.add_child(cur); shown = p
	for mi: MeshInstance3D in cur.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if m.resource_name == "fox_fur": m.rim_enabled = true; m.rim = 0.35; m.rim_tint = 0.6
	hold = JSON.parse_string(FileAccess.get_file_as_string(p.get_basename() + ".json"))
	var w := _glb("%s/%s.glb" % [guns, hold.gun]); cur.add_child(w)
	var g: Array = hold.grip; var d: Array = hold.aim
	w.transform = Transform3D(Basis.looking_at(Vector3(d[0], d[1], d[2])), Vector3(g[0], g[1], g[2]))
	for mi: MeshInstance3D in w.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var old := mi.mesh.surface_get_material(i); var nm := old.resource_name if old else ""
			var m := StandardMaterial3D.new(); m.albedo_color = Color(0.42, 0.44, 0.48); m.metallic = 0.45; m.roughness = 0.45
			for k: String in SLOTS:
				if nm.begins_with(k): m.albedo_color = SLOTS[k]; m.metallic = 0.0 if k == "grip" else 0.45; m.emission_enabled = k == "glow"; m.emission = SLOTS[k]
			mi.set_surface_override_material(i, m)
func _process(_d: float) -> bool:
	if wait > 0: wait -= 1; return false
	if pend.size():
		vp.get_texture().get_image().save_png("%s/%s_%s.png" % [out, String(pend[0]).get_file().get_basename(), pend[1]]); pend = []
	if jobs.is_empty(): return true
	var j: Array = jobs.pop_front()
	if j[0] != shown: _load(j[0])
	var mid: float = hold.h; var head: float = hold.head
	var c := {"q34": [Vector3(0.62, 0.20, -1), mid, 5.9, 25.0], "face": [Vector3(0.22, 0.05, -1), head, 3.0, 20.0], "game": [Vector3(0.0, 1.43, 1.0), mid - 0.1, 7.6, 18.0],
		"side": [Vector3(1, 0.08, -0.05), mid, 5.9, 27.0], "back": [Vector3(-0.8, 0.35, 1), mid, 5.9, 27.0]}[j[1]] as Array
	(vp.find_children("*", "DirectionalLight3D", true, false)[0] as Node3D).rotation_degrees = Vector3(-48, -38, 0) if j[1] in ["game", "back"] else Vector3(-42, 152, 0)
	cam.fov = c[3]; cam.position = Vector3(0, c[1], 0) + (c[0] as Vector3).normalized() * float(c[2]); cam.look_at(Vector3(0, c[1], 0))
	pend = j; wait = 6; return false
