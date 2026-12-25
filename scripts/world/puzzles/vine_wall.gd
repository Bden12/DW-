class_name VineWall
extends Node3D
## A wall of rotting-away vines that blocks a side path (GDD 14 Puzzles). A RotBulb's burst within
## Tuning.ROT_BULB_REACH of it makes it rot: it sags and decays over Tuning.VINE_DECAY_SECONDS,
## then it is gone for good (a solved wall stays solved when it has a `save_id`).
signal rotted(wall: VineWall)

var size := Vector3(4.0, LevelGeometry.WALL_HEIGHT, 0.8)
var save_id: StringName = &""
var save_key := ""
var store: Dictionary = {}
var is_rotted := false
var rotting := false
var decay_left := 0.0
var _body: StaticBody3D


func _ready() -> void:
	add_to_group("vine_walls")
	_body = LevelGeometry.box(self, Vector3(0, size.y * 0.5, 0), size, Color(0.07, 0.11, 0.05))   # the dark behind the vines
	_grow()
	Interactable.label(self, "Vines\nA rot bulb's burst withers them", Color(0.6, 0.9, 0.5), size.y + 0.6, 40)
	if is_rotted:
		_gone()


## Step 546: a curtain of hanging stems and leaves on both faces (it was a flat green box). Two draw calls, under the body, so
## it sags and goes with it.
const STEMS := 11
const LINKS := 5

func _grow() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 546
	var stems: Array[Transform3D] = []
	var leaves: Array[Transform3D] = []
	for face in [-1.0, 1.0]:
		for i in STEMS:
			var x: float = lerpf(-0.47, 0.47, float(i) / (STEMS - 1)) * size.x
			var z: float = face * (size.z * 0.5 + 0.06)
			var from := Vector3(x, size.y * 0.5 + 0.1, z)
			for k in LINKS:
				var to := Vector3(x + rng.randf_range(-0.28, 0.28), lerpf(size.y * 0.5, -size.y * 0.5, float(k + 1) / LINKS), z + face * rng.randf_range(0.0, 0.16))
				var d := to - from
				var along := Basis(Quaternion(Vector3.UP, d.normalized()))
				var thick := rng.randf_range(0.8, 1.7)
				stems.append(Transform3D(along * Basis.from_scale(Vector3(thick, d.length() * 1.06, thick)), (from + to) * 0.5))
				for n in 3:
					var turn := Basis(Vector3.BACK, rng.randf_range(-1.2, 1.2)) * Basis(Vector3.UP, rng.randf_range(-0.6, 0.6))
					leaves.append(Transform3D(turn * Basis.from_scale(Vector3.ONE * rng.randf_range(0.7, 1.4)),
						from.lerp(to, rng.randf()) + Vector3(rng.randf_range(-0.16, 0.16), 0, face * 0.09)))
				from = to
	var stem := CylinderMesh.new()
	stem.top_radius = 0.06
	stem.bottom_radius = 0.06
	stem.height = 1.0
	stem.radial_segments = 6
	stem.rings = 1
	var leaf := SphereMesh.new()
	leaf.radius = 0.13
	leaf.height = 0.4
	leaf.radial_segments = 6
	leaf.rings = 3
	_many(stem, EnvMaterials.flat(Color(0.17, 0.2, 0.08)), stems)
	_many(leaf, EnvMaterials.flat(Color(0.24, 0.4, 0.13)), leaves)


func _many(mesh: PrimitiveMesh, mat: Material, at: Array[Transform3D]) -> void:
	mesh.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	_body.add_child(mi)


func _physics_process(delta: float) -> void:
	if rotting:
		advance(delta)


## The rot starts. Blocks nothing from the moment it takes hold (the wall is passable once it sags).
func rot() -> void:
	if is_rotted or rotting:
		return
	rotting = true
	decay_left = Tuning.VINE_DECAY_SECONDS
	Sfx.play("vine_rot", global_position if is_inside_tree() else position, -2.0)


func advance(delta: float) -> void:
	if not rotting:
		return
	decay_left -= delta
	if _body:
		_body.scale.y = clampf(decay_left / Tuning.VINE_DECAY_SECONDS, 0.05, 1.0)
	if decay_left <= 0.0:
		rotting = false
		is_rotted = true
		PuzzleSave.mark(store, save_key)
		_gone()
		rotted.emit(self)


func apply_solved() -> void:
	if not is_rotted and PuzzleSave.is_solved(store, save_key):
		is_rotted = true
		_gone()


func _gone() -> void:
	if _body:
		_body.visible = false
		(_body.get_child(1) as CollisionShape3D).set_deferred("disabled", true)
	for c in get_children():
		if c is Label3D:
			c.queue_free()
