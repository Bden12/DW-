class_name WarBanner
extends Node3D
## A commander's war banner (GDD 17 C): planted in the middle of its gold buff field. Its squad
## inside is Rallied and Fortified while it stands. Break it (HITS melee blows) to end the field at
## once. It joins the "breakables" group, so any melee swing that reaches it chips it, as a
## cracked wall does (PlayerController._hit_breakables).

signal broken_down(banner: WarBanner)

const HITS := 3
const HEIGHT := 2.4

var hits_to_break := HITS
var hits := 0
var is_broken := false
var field: FieldEffect
var _cloth: MeshInstance3D


## Plants a banner at the middle of `p_field` (it falls when the field ends).
static func plant(p_field: FieldEffect, tough: bool = false) -> WarBanner:
	var b := WarBanner.new()
	b.field = p_field
	b.hits_to_break = HITS + (1 if tough else 0)
	p_field.get_parent().add_child(b)
	b.global_position = p_field.global_position
	p_field.ended.connect(b._on_field_ended)
	return b


func _on_field_ended(_f: FieldEffect) -> void:
	fall()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # posed every rendered frame in _process: interpolating would smear it
	add_to_group("breakables")
	var wood := _mat(Color(0.3, 0.22, 0.14))
	var gold := _mat(Color(1.0, 0.78, 0.3), 0.6)
	_part(CylinderMesh.new(), Vector3(0.07, HEIGHT, 0.07), Vector3(0, HEIGHT * 0.5, 0), wood)
	_part(SphereMesh.new(), Vector3(0.18, 0.18, 0.18), Vector3(0, HEIGHT + 0.06, 0), gold)
	_part(BoxMesh.new(), Vector3(0.9, 0.06, 0.06), Vector3(0, HEIGHT - 0.12, 0), wood)
	_cloth = _part(BoxMesh.new(), Vector3(0.82, 1.1, 0.03), Vector3(0, HEIGHT - 0.72, 0), gold)
	# The squad's mark on the cloth, in red: it is the enemy's.
	_part(BoxMesh.new(), Vector3(0.3, 0.3, 0.04), Vector3(0, HEIGHT - 0.68, 0), _mat(Color(0.75, 0.12, 0.08)),
		Vector3(0, 0, 45))
	scale = Vector3(1, 0.01, 1)
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("banner_plant", global_position + Vector3(0, 0.5, 0), -3.0)


## Step 304: the Zenith Marshal's aspect colours the cloth (the aspect itself is `meta aspect`).
func tint_cloth(c: Color) -> void:
	if _cloth:
		var m := _cloth.material_override.duplicate() as StandardMaterial3D
		m.albedo_color = c
		m.emission = c
		_cloth.material_override = m


func _process(_delta: float) -> void:
	if _cloth and not is_broken:
		_cloth.rotation.y = 0.12 * sin(Time.get_ticks_msec() * 0.003 + get_instance_id())


## How far a swing from `from` has to reach to touch it.
func surface_distance(from: Vector3) -> float:
	return maxf(Vector2(from.x - global_position.x, from.z - global_position.z).length() - 0.3, 0.0)


## A melee blow: true when it breaks.
func strike() -> bool:
	if is_broken:
		return false
	hits += 1
	Sfx.play("hit_blunt", global_position + Vector3(0, 1.2, 0), -6.0, 1.3)
	var tw := create_tween()
	tw.tween_property(self, "rotation:z", 0.12 * (1 if hits % 2 else -1), 0.06)
	tw.tween_property(self, "rotation:z", 0.0, 0.12)
	if hits >= hits_to_break:
		break_down()
		return true
	return false


func break_down() -> void:
	if is_broken:
		return
	Sfx.play("banner_break", global_position + Vector3(0, 1.0, 0), 0.0)
	broken_down.emit(self)
	fall()
	if field and is_instance_valid(field):
		field.end()


## Topples and goes (broken, or its field ran out, or its commander fell).
func fall() -> void:
	if is_broken:
		return
	is_broken = true
	remove_from_group("breakables")
	if not is_inside_tree():
		queue_free()
		return
	var tw := create_tween()
	tw.tween_property(self, "rotation:x", PI / 2.2, 0.45).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "scale", Vector3(1, 1, 0.01), 0.3)
	tw.tween_callback(queue_free)


func _part(mesh: PrimitiveMesh, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	if mesh is CylinderMesh:
		(mesh as CylinderMesh).top_radius = 0.5
		(mesh as CylinderMesh).bottom_radius = 0.5
		(mesh as CylinderMesh).height = 1.0
	elif mesh is SphereMesh:
		(mesh as SphereMesh).radius = 0.5
		(mesh as SphereMesh).height = 1.0
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.scale = size
	m.position = pos
	m.rotation_degrees = rot
	add_child(m)
	return m


func _mat(c: Color, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.7
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emission
	return m
