class_name StarNode
extends Node3D
## Step 305 (PLAN-region4 R4-09): one star node of the Starstag's constellation. A small white star
## that the lines run between. One blow, a shot or the Starhook breaks it, and its lines go dark.
## It is in the "breakables" group like a Lockdown post, so swings, rounds and blasts reach it.

signal broken_down(node: StarNode)

const HEIGHT := 0.7
const RADIUS := 0.35

var is_broken := false


func _ready() -> void:
	add_to_group("breakables")
	add_to_group(ShotBreak.GROUP)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.92, 0.95, 1.0)
	glow.emission_enabled = true
	glow.emission = Color(0.85, 0.92, 1.0)
	glow.emission_energy_multiplier = 1.8
	for k in 3:   # a three-axis star: two crossed bars and a core
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.62, 0.07, 0.07) if k < 2 else Vector3(0.07, 0.62, 0.07)
		m.mesh = b
		m.material_override = glow
		m.rotation.y = PI * 0.5 * k if k < 2 else 0.0
		m.position.y = HEIGHT
		add_child(m)
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.14
	sm.height = 0.28
	core.mesh = sm
	core.material_override = glow
	core.position.y = HEIGHT
	add_child(core)
	scale = Vector3(1, 0.01, 1)
	if is_inside_tree():
		create_tween().tween_property(self, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Where a line starts and ends (the star's centre).
func tip() -> Vector3:
	return global_position + Vector3(0, HEIGHT, 0)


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


## A blow: true when it breaks the node (one is enough).
func strike() -> bool:
	if is_broken:
		return false
	Sfx.play("hit_blunt", global_position + Vector3(0, 0.8, 0), -6.0, 1.6)
	break_down()
	return true


## The Starhook's pull tears it free the same way.
func hook_break() -> void:
	break_down()


func break_down() -> void:
	if is_broken:
		return
	is_broken = true
	remove_from_group("breakables")
	remove_from_group(ShotBreak.GROUP)
	Sfx.play("star_node_break", global_position + Vector3(0, 0.8, 0), -2.0)
	if is_inside_tree():
		ImpactFx.burst(get_parent(), tip(), Vector3.UP, Color(0.85, 0.92, 1.0), 10)
	broken_down.emit(self)
	queue_free()


func break_note() -> String:
	return "Star node down"
