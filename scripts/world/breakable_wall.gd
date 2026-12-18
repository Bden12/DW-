class_name BreakableWall
extends Interactable
## A secret wall that hides a room (GDD 09, secrets). Built from the same stone as the walls
## around it, with faint cracks (glinting blue on a secret, so a sharp eye can spot it) and a
## hint when you stand right next to it. Every hit chips it, adding cracks: melee (normal or
## charged), and since step 196 rounds, spells and relic blasts too (ShotBreak, one strike per
## volley); it crumbles after HITS_TO_BREAK of them.

signal broken(wall: BreakableWall)

const HITS_TO_BREAK := 3

## Size of the wall piece: x across the doorway, y height, z thickness.
var size := Vector3(4.0, LevelGeometry.WALL_HEIGHT, LevelGeometry.WALL_THICK)
var hits := 0
var is_broken := false
## The dungeon's wall material (else a plain colour). With it, hits add cracks instead of tinting.
var wall_material: Material
## Shown when you're right next to it.
var hint := "A cracked wall... strike it!"
## The colour of its cracks: a faint aether glint gives a secret away to a sharp eye.
var crack_color := Color(0.12, 0.11, 0.1)
var crack_glow := 0.0
var _body: StaticBody3D
var _mat: StandardMaterial3D


func _ready() -> void:
	add_to_group("breakables")
	add_to_group(ShotBreak.GROUP)
	talk_range = 2.8
	_body = LevelGeometry.box(self, Vector3(0, size.y * 0.5, 0), size, LevelGeometry.WALL_COLOR.lightened(0.06),
		wall_material)
	_mat = (_body.get_child(0) as MeshInstance3D).material_override as StandardMaterial3D
	for c in [[-0.6, 1.2, 0.5], [0.4, 0.8, -0.6], [0.9, 1.6, 0.3]]:
		_crack(c[0], c[1], c[2], 0.9)


## A thin crack on both faces.
func _crack(x: float, y: float, angle: float, length: float) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = crack_color
	if crack_glow > 0.0:
		m.emission_enabled = true
		m.emission = crack_color
		m.emission_energy_multiplier = crack_glow
	for side in [-1.0, 1.0]:
		var crack := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.06, length, 0.02)
		crack.mesh = bm
		crack.material_override = m
		crack.position = Vector3(x, y, side * (size.z * 0.5 + 0.011))
		crack.rotation.z = angle
		add_child(crack)


## Shown when you stand next to it (no button needed; the scene doesn't prefix it).
func prompt() -> String:
	return "" if is_broken else hint


func needs_button() -> bool:
	return false


## Distance from p to the wall's surface on the ground plane (for melee reach checks).
func surface_distance(p: Vector3) -> float:
	var local := to_local(p)
	var dx := maxf(absf(local.x) - size.x * 0.5, 0.0)
	var dz := maxf(absf(local.z) - size.z * 0.5, 0.0)
	return Vector2(dx, dz).length()


## True if a round flying `from` -> `to` (padded by `pad`) meets the wall (a slab test in the
## wall's own space; ShotBreak, step 196). Geometric, so it holds before physics has run a frame.
func hit_by_segment(from: Vector3, to: Vector3, pad: float) -> bool:
	if is_broken:
		return false
	var a := to_local(from) if is_inside_tree() else transform.affine_inverse() * from
	var b := to_local(to) if is_inside_tree() else transform.affine_inverse() * to
	var lo := Vector3(-size.x * 0.5, 0.0, -size.z * 0.5) - Vector3.ONE * pad
	var hi := Vector3(size.x * 0.5, size.y, size.z * 0.5) + Vector3.ONE * pad
	var t0 := 0.0
	var t1 := 1.0
	var d := b - a
	for i in 3:
		if absf(d[i]) < 0.00001:
			if a[i] < lo[i] or a[i] > hi[i]:
				return false
			continue
		var ta := (lo[i] - a[i]) / d[i]
		var tb := (hi[i] - a[i]) / d[i]
		t0 = maxf(t0, minf(ta, tb))
		t1 = minf(t1, maxf(ta, tb))
		if t0 > t1:
			return false
	return true


## One hit (melee, or a round/blast through ShotBreak). Returns true if this hit broke it.
func strike() -> bool:
	if is_broken:
		return false
	hits += 1
	if _mat:
		_mat.albedo_color = LevelGeometry.WALL_COLOR.lerp(Color(0.55, 0.45, 0.35), float(hits) / HITS_TO_BREAK)
	if hits < HITS_TO_BREAK:
		if not is_inside_tree():
			return false
		# Each hit splits it further.
		for i in 3:
			_crack(randf_range(-1.8, 1.8), randf_range(0.5, 2.0), randf_range(-1.0, 1.0), randf_range(0.6, 1.3))
		var tw := create_tween()
		tw.tween_property(self, "position:x", position.x + 0.06, 0.04)
		tw.tween_property(self, "position:x", position.x, 0.06)
		return false
	is_broken = true
	enabled = false
	remove_from_group("breakables")
	remove_from_group(ShotBreak.GROUP)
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
		m.albedo_color = Color(0.3, 0.31, 0.35).darkened(rng.randf_range(0.0, 0.3))
		r.material_override = m
		r.position = Vector3(rng.randf_range(-1.6, 1.6), s * 0.35, rng.randf_range(-0.9, 0.9))
		r.rotation.y = rng.randf() * TAU
		add_child(r)
