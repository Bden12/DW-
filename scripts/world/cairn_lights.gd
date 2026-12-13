class_name CairnLights
extends Node3D
## Cairn lights (step 68): three cairns within RANGE of the spot. Light all of them within
## SECONDS of the first (their glow runs out together if you are too slow, and you start over).
## `tick` is driven by the clock, `light` by the interact button.

signal completed

const COUNT := 3
const RANGE := 25.0
const SECONDS := 30.0

var cairns: Array[EventProp] = []
var done := false
var timer := -1.0
var _label: Label3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # posed every rendered frame in _process: interpolating would smear it
	_label = Interactable.label(self, "", Color(0.7, 0.92, 1.0), 3.0, 40)
	_label.visible = false


func lit_count() -> int:
	return cairns.filter(func(c): return c.lit).size()


func light(c: EventProp) -> void:
	if done or c.lit:
		return
	c.lit = true
	c.refresh()
	if timer < 0.0:
		timer = SECONDS
	if lit_count() >= cairns.size():
		done = true
		timer = -1.0
		completed.emit()
	_say()


func _process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	if done or timer < 0.0:
		return
	timer -= delta
	if timer <= 0.0:
		timer = -1.0
		for c in cairns:
			c.lit = false
			c.refresh()
	_say()


func _say() -> void:
	if timer < 0.0 or done:
		_label.visible = false
		return
	_label.visible = true
	_label.text = "Cairns %d / %d  %d s" % [lit_count(), cairns.size(), ceili(timer)]
	_label.global_position = cairns[0].global_position + Vector3(0, 3.0, 0)
