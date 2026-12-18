class_name LockdownPost
extends Node3D
## Step 225 (plan row R3-06, GDD 14): one post of the Overseer's Lockdown ring. A short grey pylon with
## an amber cap; two melee blows (or one round) break it, and the beams on both sides go dark. It is in
## the "breakables" group like a war banner, so swings, rounds and blasts reach it (PlayerController).

signal broken_down(post: LockdownPost)

const HITS := 2
const HEIGHT := 1.5
const RADIUS := 0.3

var hits := 0
var is_broken := false
var _cap: MeshInstance3D


func _ready() -> void:
	add_to_group("breakables")
	add_to_group(ShotBreak.GROUP)
	var pylon := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.16
	cm.bottom_radius = 0.24
	cm.height = HEIGHT
	pylon.mesh = cm
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.2, 0.22, 0.23)
	dark.metallic = 0.6
	dark.roughness = 0.5
	pylon.material_override = dark
	pylon.position.y = HEIGHT * 0.5
	add_child(pylon)
	_cap = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.2
	sm.height = 0.4
	_cap.mesh = sm
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.3, 0.12)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.3, 0.12)
	glow.emission_energy_multiplier = 1.6
	_cap.material_override = glow
	_cap.position.y = HEIGHT + 0.05
	add_child(_cap)
	scale = Vector3(1, 0.01, 1)
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The beam's end: where a beam to a neighbour starts (cap height).
func tip() -> Vector3:
	return global_position + Vector3(0, HEIGHT + 0.05, 0)


# --- Breakable interface (PlayerController._hit_breakables, ShotBreak) ------------------------------

func surface_distance(from: Vector3) -> float:
	return maxf(Vector2(from.x - global_position.x, from.z - global_position.z).length() - RADIUS, 0.0)


func hit_by_segment(from: Vector3, to: Vector3, pad: float) -> bool:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	var c := Vector2(global_position.x, global_position.z)
	var ab := b - a
	var t := clampf((c - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return (a + ab * t).distance_to(c) <= RADIUS + pad


## A blow: true when it breaks the post.
func strike() -> bool:
	if is_broken:
		return false
	hits += 1
	Sfx.play("hit_blunt", global_position + Vector3(0, 1.0, 0), -6.0, 1.4)
	if hits >= HITS:
		break_down()
		return true
	return false


func break_down() -> void:
	if is_broken:
		return
	is_broken = true
	remove_from_group("breakables")
	remove_from_group(ShotBreak.GROUP)
	Sfx.play("urn_smash", global_position + Vector3(0, 0.6, 0), -2.0, 1.3)
	if is_inside_tree():
		ImpactFx.burst(get_parent(), tip(), Vector3.UP, Color(1.0, 0.5, 0.2), 10)
	broken_down.emit(self)
	queue_free()


func break_note() -> String:
	return "Post down"
