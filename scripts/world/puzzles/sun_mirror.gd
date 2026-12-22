class_name SunMirror
extends Node3D
## A mirror the Sunlens' beam bounces off (step 303, plan row R4-03; GDD 14 Puzzles). It faces its node's -Z (so
## `normal()` is where the light goes out); `turn(steps)` rotates it by TURN_DEG steps, so a puzzle can ask the
## player to aim it. The sunbeam hazard (R4-10) reuses `normal()` and `half_width`. Lit while the beam rests on it.

const TURN_DEG := 45.0
const TURN_TIME := 0.26

var half_width := 1.0
var lit := false
var _glow := 0.0
var _mesh: MeshInstance3D
var _swing: Tween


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


## The light answers at once (`normal()` is the node's own facing); the glass swings after it with a click and a small overshoot.
func turn(steps: int = 1) -> void:
	var by := deg_to_rad(TURN_DEG) * steps
	rotation.y += by
	if _mesh == null or not is_inside_tree():
		return
	_mesh.rotation.y = wrapf(_mesh.rotation.y - by, -PI, PI)
	if _swing != null and _swing.is_valid():
		_swing.kill()
	_swing = _mesh.create_tween()
	_swing.tween_property(_mesh, "rotation:y", 0.0, TURN_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("mirror_notch", global_position + Vector3(0, 0.9, 0), -4.0)


func sun_hit(_delta: float) -> void:
	lit = true
