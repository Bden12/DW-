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
var _body: StaticBody3D


func _ready() -> void:
	add_to_group(SunLens.TARGETS)
	sun_radius = size.x * 0.5
	_body = LevelGeometry.box(self, Vector3(0, size.y * 0.5, 0), size, Color(0.45, 0.2, 0.5))
	Interactable.label(self, "Thornglass", Color(0.85, 0.7, 0.95), size.y + 0.4, 40)
	apply_solved()
	if is_burned:
		_gone()


func sun_hit(delta: float) -> void:
	if is_burned:
		return
	_heat += delta
	if _body:
		_body.scale.y = clampf(1.0 - 0.5 * _heat / Tuning.LENS_BURN_TIME, 0.5, 1.0)
	if _heat >= Tuning.LENS_BURN_TIME:
		is_burned = true
		PuzzleSave.mark(store, save_key)
		_gone()
		burned.emit(self)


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
