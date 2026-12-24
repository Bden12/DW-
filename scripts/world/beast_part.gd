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
var _t := 0.0


static func attach(e: Enemy) -> BeastPart:
	var p := BeastPart.new()
	p.enemy = e
	e.add_child(p)
	return p


func _ready() -> void:
	add_to_group("breakables")
	add_to_group(ShotBreak.GROUP)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.2, 0.15)
	mat.emission_enabled = true
	mat.emission = RIM
	mat.emission_energy_multiplier = 1.1
	# Step 534: a clutch of swollen sacs in a dark cuff, not one ball; it beats (_process).
	for b in [[Vector3(0, 0.05, 0), 0.24], [Vector3(0.2, -0.02, 0.1), 0.16], [Vector3(-0.17, -0.03, 0.13), 0.14], [Vector3(0.04, -0.02, -0.2), 0.15]]:
		var m := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = b[1]
		sm.height = b[1] * 1.9
		m.mesh = sm
		m.material_override = mat
		m.position = b[0]
		add_child(m)
	var cuff := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.2
	tm.outer_radius = 0.4
	cuff.mesh = tm
	cuff.material_override = EnvMaterials.flat(Color(0.16, 0.1, 0.08))
	cuff.position.y = -0.12
	add_child(cuff)
	position = Vector3(0, maxf(enemy.body_top * 0.7, 0.9), -0.35)


func _process(delta: float) -> void:
	_t += delta
	scale = Vector3.ONE * (1.0 + 0.07 * maxf(sin(_t * 5.0), 0.0))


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
	Sfx.play("strike_wood", global_position, -6.0)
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
	Sfx.play("break_flesh", global_position, -2.0)
	visible = false


func break_note() -> String:
	return "Sac burst"
