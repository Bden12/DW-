class_name SunDial
extends Node3D
## A sun-dial (step 303, plan row R4-03; GDD 14 Puzzles): a switch. The Sunlens' beam on it for Tuning.LENS_DIAL_TIME s
## lights it; lit = on, and it stays lit (a solved dial is saved with `save_id` like the other puzzles). Gold
## when lit, pale stone when not (never red).
signal lit_changed(dial: SunDial)

var sun_radius := 0.55
var is_lit := false
var save_id: StringName = &""
var save_key := ""
var store: Dictionary = {}
var _t := 0.0
var _mesh: MeshInstance3D


func _ready() -> void:
	add_to_group(SunLens.TARGETS)
	add_to_group("sun_dials")
	_mesh = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.45
	c.bottom_radius = 0.55
	c.height = 1.0
	_mesh.mesh = c
	_mesh.position.y = 0.5
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.72, 0.7, 0.62)
	m.emission = Color(1.0, 0.85, 0.4)
	_mesh.material_override = m
	add_child(_mesh)
	apply_solved()
	_paint()


func sun_hit(delta: float) -> void:
	if is_lit:
		return
	_t += delta
	if _t >= Tuning.LENS_DIAL_TIME:
		light()


func light() -> void:
	if is_lit:
		return
	is_lit = true
	PuzzleSave.mark(store, save_key)
	_paint()
	lit_changed.emit(self)


func apply_solved() -> void:
	if not is_lit and PuzzleSave.is_solved(store, save_key):
		is_lit = true
		_paint()


func _paint() -> void:
	if _mesh:
		var m := _mesh.material_override as StandardMaterial3D
		m.emission_enabled = is_lit
		m.emission_energy_multiplier = 1.4
