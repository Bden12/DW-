class_name Thornglass
extends Node3D
## A wall of thornglass (step 303, plan row R4-03; GDD 14 Puzzles): breakable only by the Sunlens. The beam resting on
## it for Tuning.LENS_BURN_TIME s burns it away for good (saved with `save_id`). It is a StaticBody, so the beam
## stops on it and the player's shots do too.
signal burned(wall: Thornglass)

var size := Vector3(3.0, LevelGeometry.WALL_HEIGHT, 0.6)
var sun_radius := 1.5
var is_burned := false
var save_id: StringName = &""
var save_key := ""
var store: Dictionary = {}
var _heat := 0.0
var _lit := 0.0
var _body: StaticBody3D
var _mesh: MeshInstance3D
var _mat: StandardMaterial3D


func _ready() -> void:
	add_to_group(SunLens.TARGETS)
	sun_radius = size.x * 0.5
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(0.45, 0.2, 0.5)
	_mat.roughness = 0.2
	_mat.emission_enabled = true
	_mat.emission_energy_multiplier = 0.0
	_body = LevelGeometry.box(self, Vector3(0, size.y * 0.5, 0), size, Color.WHITE, _mat)
	_mesh = _body.get_child(0) as MeshInstance3D
	_thorns()
	Interactable.label(self, "Thornglass\nSunlight burns it", Color(0.85, 0.7, 0.95), size.y + 0.6, 40)
	apply_solved()
	if is_burned:
		_gone()


## Spines of glass out of both faces (step 558: it was a plain slab), the same stuff as the wall: they glow and go with it. Looks only.
func _thorns() -> void:
	var spine := CylinderMesh.new()
	spine.top_radius = 0.0
	spine.bottom_radius = 0.17
	spine.height = 1.0
	spine.radial_segments = 5
	spine.rings = 1
	var rng := RandomNumberGenerator.new()
	rng.seed = 303
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = spine
	mm.instance_count = clampi(int(size.x * size.y * 4.0), 8, 80)
	for i in mm.instance_count:
		var face := 1.0 if i % 2 == 0 else -1.0
		var long := rng.randf_range(0.35, 0.95)
		var lean := Basis.from_euler(Vector3(face * PI * 0.5 + rng.randf_range(-0.7, 0.7), 0.0, rng.randf_range(-0.7, 0.7)))
		var at := Vector3(rng.randf_range(-0.47, 0.47) * size.x, rng.randf_range(-0.47, 0.47) * size.y, face * size.z * 0.5)
		mm.set_instance_transform(i, Transform3D(lean * Basis.from_scale(Vector3(1.0, long, 1.0)), at + lean.y * long * 0.4))
	var spines := MultiMeshInstance3D.new()
	spines.multimesh = mm
	spines.material_override = _mat
	_mesh.add_child(spines)


func sun_hit(delta: float) -> void:
	if is_burned:
		return
	_heat += delta
	_lit = 0.25
	if _heat >= Tuning.LENS_BURN_TIME:
		is_burned = true
		PuzzleSave.mark(store, save_key)
		_shatter()
		_gone()
		burned.emit(self)


func sun_progress() -> float:
	return -1.0 if is_burned else clampf(_heat / Tuning.LENS_BURN_TIME, 0.0, 1.0)


## The glass takes the heat (step 386): it glows from violet to white gold, trembles near the end, and cools (looks only: what
## it has burned stays burned) when the light moves off.
func _process(delta: float) -> void:
	if is_burned or _mat == null:
		return
	_lit = maxf(_lit - delta, 0.0)
	var k := clampf(_heat / Tuning.LENS_BURN_TIME, 0.0, 1.0)
	_mat.emission = Color(0.75, 0.25, 0.7).lerp(Color(1.0, 0.7, 0.28), k)
	_mat.emission_energy_multiplier = move_toward(_mat.emission_energy_multiplier, (0.4 + 0.9 * k) if _lit > 0.0 else 0.25 * k, delta * 6.0)
	if _mesh:
		_mesh.position.x = sin(Time.get_ticks_msec() * 0.06) * 0.035 * k if _lit > 0.0 else 0.0


## It cracks and falls in splinters from top to bottom.
func _shatter() -> void:
	if not is_inside_tree():
		return
	Sfx.play("glass_burn", global_position + Vector3(0, 1.4, 0), 1.0)
	get_tree().call_group("camera_rig", "add_trauma", 0.2)
	for i in 6:
		var at := to_global(Vector3((float(i % 3) - 1.0) * size.x * 0.3, size.y * (0.25 if i < 3 else 0.65), 0.0))
		ImpactFx.burst(get_parent(), at, Vector3(sin(i * 2.1), 0.4, cos(i * 2.1)), Color(0.85, 0.5, 0.9) if i % 2 == 0 else Color(1.0, 0.85, 0.5), 9)


func apply_solved() -> void:
	if not is_burned and PuzzleSave.is_solved(store, save_key):
		is_burned = true
		if _body:
			_gone()


func _gone() -> void:
	remove_from_group(SunLens.TARGETS)
	if _body:
		_body.visible = false
		(_body.get_child(1) as CollisionShape3D).set_deferred("disabled", true)
	for c in get_children():
		if c is Label3D:
			c.queue_free()
