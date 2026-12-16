class_name VineWall
extends Node3D
## A wall of rotting-away vines that blocks a side path (GDD 14 Puzzles). A RotBulb's burst within
## Tuning.ROT_BULB_REACH of it makes it rot: it sags and decays over Tuning.VINE_DECAY_SECONDS,
## then it is gone for good (a solved wall stays solved when it has a `save_id`).
signal rotted(wall: VineWall)

var size := Vector3(4.0, LevelGeometry.WALL_HEIGHT, 0.8)
var save_id: StringName = &""
var save_key := ""
var store: Dictionary = {}
var is_rotted := false
var rotting := false
var decay_left := 0.0
var _body: StaticBody3D


func _ready() -> void:
	add_to_group("vine_walls")
	_body = LevelGeometry.box(self, Vector3(0, size.y * 0.5, 0), size, Color(0.2, 0.4, 0.16))
	Interactable.label(self, "Vines", Color(0.6, 0.9, 0.5), size.y + 0.4, 40)
	if is_rotted:
		_gone()


func _physics_process(delta: float) -> void:
	if rotting:
		advance(delta)


## The rot starts. Blocks nothing from the moment it takes hold (the wall is passable once it sags).
func rot() -> void:
	if is_rotted or rotting:
		return
	rotting = true
	decay_left = Tuning.VINE_DECAY_SECONDS
	Sfx.play("vine_rot", global_position if is_inside_tree() else position, -2.0)


func advance(delta: float) -> void:
	if not rotting:
		return
	decay_left -= delta
	if _body:
		_body.scale.y = clampf(decay_left / Tuning.VINE_DECAY_SECONDS, 0.05, 1.0)
	if decay_left <= 0.0:
		rotting = false
		is_rotted = true
		PuzzleSave.mark(store, save_key)
		_gone()
		rotted.emit(self)


func apply_solved() -> void:
	if not is_rotted and PuzzleSave.is_solved(store, save_key):
		is_rotted = true
		_gone()


func _gone() -> void:
	if _body:
		_body.visible = false
		(_body.get_child(1) as CollisionShape3D).set_deferred("disabled", true)
	for c in get_children():
		if c is Label3D:
			c.queue_free()
