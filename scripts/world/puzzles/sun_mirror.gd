class_name SunMirror
extends Node3D
## A mirror the Sunlens' beam bounces off (step 303, plan row R4-03; GDD 14 Puzzles). It faces its node's -Z (so
## `normal()` is where the light goes out); `turn(steps)` rotates it by TURN_DEG steps, so a puzzle can ask the
## player to aim it. The sunbeam hazard (R4-10) reuses `normal()` and `half_width`. Lit while the beam rests on it.

const TURN_DEG := 45.0

var half_width := 1.0
var lit := false
var _glow := 0.0
var _mesh: MeshInstance3D


func _ready() -> void:
	add_to_group(SunLens.MIRRORS)
	_mesh = MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(half_width * 2.0, 1.8, 0.08)
	_mesh.mesh = b
	_mesh.position.y = 0.9
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.82, 0.9, 1.0)
	m.metallic = 1.0
	m.roughness = 0.08
	m.emission_enabled = true
	m.emission = Color(1.0, 0.9, 0.55)
	m.emission_energy_multiplier = 0.0
	_mesh.material_override = m
	add_child(_mesh)


func _physics_process(delta: float) -> void:
	_glow = move_toward(_glow, 1.0 if lit else 0.0, delta * 6.0)
	lit = false
	if _mesh:
		(_mesh.material_override as StandardMaterial3D).emission_energy_multiplier = _glow * 1.2


## The unit direction the mirror faces (flat).
func normal() -> Vector3:
	var f := -global_transform.basis.z
	return Vector3(f.x, 0.0, f.z).normalized()


func turn(steps: int = 1) -> void:
	rotation.y += deg_to_rad(TURN_DEG) * steps


func sun_hit(_delta: float) -> void:
	lit = true
