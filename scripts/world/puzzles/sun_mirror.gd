class_name SunMirror
extends Node3D
## A mirror the Sunlens' beam bounces off (step 303, plan row R4-03; GDD 14 Puzzles). It faces its node's -Z (so
## `normal()` is where the light goes out); `turn(steps)` rotates it by TURN_DEG steps, so a puzzle can ask the
## player to aim it. Only the front reflects, so the front is what shows (step 386: a chrome slab with nothing to mirror drew black,
## the same on both sides): bright glass in a gilt frame, dark stone behind, a gilt pointer on the floor the way it faces.
## The sunbeam hazard (R4-10) reuses `normal()` and `half_width`. Lit while the beam rests on it.

const TURN_DEG := 45.0
const TURN_TIME := 0.26
const SHEEN := Color(0.5, 0.68, 0.95)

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
	m.albedo_color = Color(0.72, 0.86, 1.0)
	m.metallic = 0.2
	m.roughness = 0.12
	m.emission_enabled = true
	m.emission = SHEEN
	m.emission_energy_multiplier = 0.45
	_mesh.material_override = m
	add_child(_mesh)
	var gilt := _flat(Color(0.86, 0.66, 0.28), 0.25)
	var stone := _flat(Color(0.3, 0.3, 0.36), 0.0)
	var w := half_width * 2.0
	_part(Vector3(w + 0.16, 1.96, 0.12), Vector3(0, 0, 0.1), stone)
	for sy in [-1.0, 1.0]:
		_part(Vector3(w + 0.24, 0.12, 0.2), Vector3(0, sy * 0.96, 0.04), gilt)
	for sx in [-1.0, 1.0]:
		_part(Vector3(0.12, 2.04, 0.2), Vector3(sx * (half_width + 0.06), 0, 0.04), gilt)
	var tip := PrismMesh.new()   # flat on the floor, its point along the normal
	tip.size = Vector3(0.7, 0.6, 0.04)
	var arrow := MeshInstance3D.new()
	arrow.mesh = tip
	arrow.material_override = gilt
	arrow.rotation.x = -PI * 0.5
	arrow.position = Vector3(0, -0.86, -0.75)
	arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.add_child(arrow)


static func _flat(c: Color, glow: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.7
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m


func _part(size: Vector3, at: Vector3, mat: Material) -> void:
	var b := BoxMesh.new()
	b.size = size
	var n := MeshInstance3D.new()
	n.mesh = b
	n.material_override = mat
	n.position = at
	_mesh.add_child(n)


func _physics_process(delta: float) -> void:
	_glow = move_toward(_glow, 1.0 if lit else 0.0, delta * 6.0)
	lit = false
	if _mesh:
		var m := _mesh.material_override as StandardMaterial3D
		m.emission = SHEEN.lerp(Color(1.0, 0.88, 0.5), _glow)
		m.emission_energy_multiplier = 0.45 + _glow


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
