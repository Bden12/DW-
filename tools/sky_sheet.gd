extends SceneTree
## Renders the Skyreach look kit (step 299, plan row R4-05) under the approved outdoor look and saves a PNG.
##   tools/sh/render.sh sky_sheet out.png [terrain|trees|sea]
## terrain: white stone, cliff face, gold-veined crystal and hanging rock; trees: star-glass trees and the star
## anchor; sea: isles over the cloud sea with an aurora behind. Lit by WorldLook (OUTDOOR_LOOK, unchanged).

var out_path := "user://sky_sheet.png"
var shot := "terrain"
var frames := 0
var root3: Node3D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	if args.size() > 1:
		shot = args[1]
	root3 = Node3D.new()
	root.add_child(root3)
	var look := WorldLook.build(root3)
	WorldLook.apply(look.env, look.sun, 1.0, {})
	var cam := Camera3D.new()
	cam.fov = 40.0
	root3.add_child(cam)
	_ground()
	match shot:
		"terrain":
			_terrain()
			_cam(cam, Vector3(1.0, 4.5, 0), 34.0, 38.0)
		"trees":
			_trees()
			_cam(cam, Vector3(0.0, 3.0, 0), 24.0, 40.0)
		_:
			_sea()
			_cam(cam, Vector3(0, -2, 0), 60.0, 28.0)


func _cam(cam: Camera3D, target: Vector3, dist: float, pitch: float) -> void:
	cam.current = true
	var p := deg_to_rad(pitch)
	cam.look_at_from_position(target + Vector3(0, sin(p), cos(p)) * dist, target)


func _put(id: StringName, pos: Vector3, yaw: float = 0.0, scale: float = 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = SkyKit.mesh(id)
	mi.position = pos
	mi.rotation.y = deg_to_rad(yaw)
	mi.scale = Vector3.ONE * scale
	root3.add_child(mi)
	return mi


func _ground() -> void:
	if shot == "sea":
		return
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 40)
	m.mesh = pm
	m.material_override = SkyKit.material("turf")
	root3.add_child(m)


func _terrain() -> void:
	_put(&"isle_cliff", Vector3(-9, 0, -4))
	_put(&"isle_cliff", Vector3(3, 0, -9), 0.0)
	_put(&"vein_crystal", Vector3(-3, 0, 3))
	_put(&"vein_crystal", Vector3(9, 0, 2), 70.0, 1.4)
	_put(&"isle_rock", Vector3(-12, 12, 6))
	_put(&"isle_spire", Vector3(2, 8, 8))


func _trees() -> void:
	_put(&"star_tree_a", Vector3(-7, 0, 0))
	_put(&"star_tree_b", Vector3(0, 0, 0))
	_put(&"star_sapling", Vector3(5, 0, 3))
	_put(&"star_sapling", Vector3(6.5, 0, -1), 80.0, 1.3)
	_put(&"star_anchor", Vector3(9, 0, 0), 0.0, 1.5)


func _sea() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 26:
		_put(&"cloud_bank", Vector3(rng.randf_range(-45, 45), rng.randf_range(-11, -9), rng.randf_range(-35, 25)), rng.randf_range(0, 360), rng.randf_range(1.2, 2.4))
	var sea := MeshInstance3D.new()
	var sp := PlaneMesh.new()
	sp.size = Vector2(400, 400)
	sea.mesh = sp
	sea.material_override = EnvMaterials.shader_material(SkyKit.CLOUD_SHADER, {"top_color": Color(0.74, 0.8, 0.9), "under_color": Color(0.52, 0.6, 0.76)})
	sea.position = Vector3(0, -13, 0)
	root3.add_child(sea)
	var isle := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 11.0
	cm.bottom_radius = 9.0
	cm.height = 1.2
	isle.mesh = cm
	isle.material_override = SkyKit.material("turf")
	isle.position = Vector3(0, -0.6, 0)
	root3.add_child(isle)
	_put(&"isle_rock", Vector3(0, -1.2, 0), 0.0, 2.2)
	_put(&"star_tree_a", Vector3(-3, 0, -1))
	_put(&"star_tree_b", Vector3(3, 0, 1))
	_put(&"vein_crystal", Vector3(0, 0, 4))
	_put(&"star_anchor", Vector3(-1, 0, 5.5))
	_put(&"aurora_curtain", Vector3(0, 6, -30), 0.0, 1.5)
	_put(&"aurora_curtain", Vector3(15, 8, -38), 10.0, 1.2)


func _process(_delta: float) -> bool:
	frames += 1
	if frames < 30:
		return false
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out_path)
	print("saved ", out_path, " ", img.get_size())
	return true
