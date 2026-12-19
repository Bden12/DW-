class_name BeastPart
extends Node3D
## Step 272 (HR-5): the Beast's den Elite's breakable part (GDD 18 in miniature). A glowing red sac on its
## back: Tuning.DEN_PART_HITS blows (melee or shots) break it. Broken: the Elite goes Numb for good, its
## special no longer sets the room's vents off, and the kill pays a trophy material (`Enemy.module_broken`).
## Same breakable interface as PrototypeModule.

const RIM := Color(1.0, 0.2, 0.1)

var enemy: Enemy
var hits := 0
var broken := false


static func attach(e: Enemy) -> BeastPart:
	var p := BeastPart.new()
	p.enemy = e
	e.add_child(p)
	return p


func _ready() -> void:
	add_to_group("breakables")
	add_to_group(ShotBreak.GROUP)
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.28
	sm.height = 0.5
	m.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.2, 0.15)
	mat.emission_enabled = true
	mat.emission = RIM
	mat.emission_energy_multiplier = 1.1
	m.material_override = mat
	add_child(m)
	position = Vector3(0, maxf(enemy.body_top * 0.7, 0.9), -0.35)


func surface_distance(from: Vector3) -> float:
	return maxf(Vector2(from.x - global_position.x, from.z - global_position.z).length() - 0.3, 0.0)


func hit_by_segment(from: Vector3, to: Vector3, pad: float) -> bool:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	var c := Vector2(global_position.x, global_position.z)
	var ab := b - a
	var t := clampf((c - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return (a + ab * t).distance_to(c) <= 0.3 + pad


func strike() -> bool:
	if broken:
		return false
	hits += 1
	Sfx.play("hit_blunt", global_position, -6.0, 1.3)
	if hits >= Tuning.DEN_PART_HITS:
		break_off()
		return true
	return false


func break_off() -> void:
	if broken:
		return
	broken = true
	remove_from_group("breakables")
	remove_from_group(ShotBreak.GROUP)
	if enemy != null and is_instance_valid(enemy):
		enemy.module_broken = true
		enemy.popup_text("Sac burst", Color(1.0, 0.7, 0.3))
		enemy.apply_status(Enums.Status.NUMB, 0.0, false, 9999.0)
		if is_inside_tree():
			ImpactFx.burst(enemy.get_parent(), global_position, Vector3.UP, Color(0.6, 0.9, 0.3), 12)
	Sfx.play("urn_smash", global_position, -2.0, 0.9)
	visible = false


func break_note() -> String:
	return "Sac burst"
