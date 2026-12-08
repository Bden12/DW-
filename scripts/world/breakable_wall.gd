class_name BreakableWall
extends Interactable
## A cracked wall that hides a room (GDD 09, Hard and up). It looks almost like the walls
## around it, with darker cracks. Melee hits (normal or charged) chip it; it crumbles after
## HITS_TO_BREAK of them. Ranged shots and spells bounce off.

signal broken(wall: BreakableWall)

const HITS_TO_BREAK := 3

## Size of the wall piece: x across the doorway, y height, z thickness.
var size := Vector3(4.0, LevelGeometry.WALL_HEIGHT, LevelGeometry.WALL_THICK)
var hits := 0
var is_broken := false
var _body: StaticBody3D
var _mat: StandardMaterial3D


func _ready() -> void:
	add_to_group("breakables")
	talk_range = 2.8
	_body = LevelGeometry.box(self, Vector3(0, size.y * 0.5, 0), size, LevelGeometry.WALL_COLOR.lightened(0.06))
	_mat = (_body.get_child(0) as MeshInstance3D).material_override
	# Cracks: thin dark slabs on both faces.
	for side in [-1.0, 1.0]:
		for c in [[-0.6, 1.2, 0.5], [0.4, 0.8, -0.6], [0.9, 1.6, 0.3]]:
			var crack := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.08, 0.9, 0.02)
			crack.mesh = bm
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.12, 0.11, 0.1)
			crack.material_override = m
			crack.position = Vector3(c[0], c[1], side * (size.z * 0.5 + 0.011))
			crack.rotation.z = c[2]
			add_child(crack)


## Shown when you stand next to it (no button needed; the scene doesn't prefix it).
func prompt() -> String:
	return "" if is_broken else "A cracked wall... strike it!"


func needs_button() -> bool:
	return false


## Distance from p to the wall's surface on the ground plane (for melee reach checks).
func surface_distance(p: Vector3) -> float:
	var local := to_local(p)
	var dx := maxf(absf(local.x) - size.x * 0.5, 0.0)
	var dz := maxf(absf(local.z) - size.z * 0.5, 0.0)
	return Vector2(dx, dz).length()


## One melee hit. Returns true if this hit broke it.
func strike() -> bool:
	if is_broken:
		return false
	hits += 1
	if _mat:
		_mat.albedo_color = LevelGeometry.WALL_COLOR.lerp(Color(0.55, 0.45, 0.35), float(hits) / HITS_TO_BREAK)
	if hits < HITS_TO_BREAK:
		if not is_inside_tree():
			return false
		var tw := create_tween()
		tw.tween_property(self, "position:x", position.x + 0.06, 0.04)
		tw.tween_property(self, "position:x", position.x, 0.06)
		return false
	is_broken = true
	enabled = false
	remove_from_group("breakables")
	for ch in get_children():
		if ch is MeshInstance3D or ch is StaticBody3D:
			ch.queue_free()
	if is_inside_tree():
		_rubble()
	broken.emit(self)
	return true


func _rubble() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 7:
		var r := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var s := rng.randf_range(0.25, 0.5)
		bm.size = Vector3(s, s * 0.7, s)
		r.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = LevelGeometry.WALL_COLOR.darkened(rng.randf_range(0.0, 0.3))
		r.material_override = m
		r.position = Vector3(rng.randf_range(-1.6, 1.6), s * 0.35, rng.randf_range(-0.9, 0.9))
		r.rotation.y = rng.randf() * TAU
		add_child(r)
