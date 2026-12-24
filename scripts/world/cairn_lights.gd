class_name CairnLights
extends Node3D
## Cairn lights (step 68): three cairns within RANGE of the spot. Light all of them within
## SECONDS of the first (their glow runs out together if you are too slow, and you start over).
## `tick` is driven by the clock, `light` by the interact button.
## Step 513: every cairn lit throws a beam to the sleeping stone in the middle and sounds the next note
## of a rising chord, so from any of them you can see how many you have and where home is; with the
## third the stone wakes and gives up what it was keeping.

signal completed

const COUNT := 3
const RANGE := 25.0
const SECONDS := 30.0

var cairns: Array[EventProp] = []
var done := false
var timer := -1.0
var stone: Node3D
var _label: Label3D
var _beams := {}
var _tick := 0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # posed every rendered frame in _process: interpolating would smear it
	_label = Interactable.label(self, "", Color(0.7, 0.92, 1.0), 3.0, 40)
	_label.visible = false
	stone = Node3D.new()
	add_child(stone)
	EventStage.sky(stone, &"star_anchor", Vector3.ZERO, 0.9)
	EventStage.solid(self, 0.7, 2.0)


func lit_count() -> int:
	return cairns.filter(func(c): return c.lit).size()


func light(c: EventProp) -> void:
	if done or c.lit:
		return
	c.lit = true
	c.refresh()
	if is_inside_tree():
		Sfx.play("moon_chime", c.global_position + Vector3(0, 1.4, 0), 1.0, [1.0, 1.26, 1.5][clampi(lit_count() - 1, 0, 2)])
		WaveRing.pulse(self, c.global_position, 0.5, 4.0, 0.6, EventStage.AETHER, 0.25)
		var b := LightBeam.make(EventStage.AETHER, 0.04, 0.16)
		add_child(b)
		b.set_path(PackedVector3Array([c.global_position + Vector3(0, 1.5, 0), global_position + Vector3(0, 2.2, 0)]))
		_beams[c] = b
	if timer < 0.0:
		timer = SECONDS
	if lit_count() >= cairns.size():
		done = true
		timer = -1.0
		if is_inside_tree():
			EventStage.payoff(self, global_position, EventStage.AETHER, 2)
		completed.emit()
	_say()


func _process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	if done or timer < 0.0:
		return
	timer -= delta
	if is_inside_tree() and timer < 10.0 and ceili(timer) != _tick:   # the last ten seconds are counted out loud
		_tick = ceili(timer)
		Sfx.play("rift_tick", global_position + Vector3(0, 1.5, 0), -4.0)
	if timer <= 0.0:
		timer = -1.0
		for c in cairns:
			c.lit = false
			c.refresh()
		for b in _beams.values():
			b.queue_free()
		_beams.clear()
		if is_inside_tree():
			Sfx.play("flame_out", global_position + Vector3(0, 1, 0), 0.0)
	_say()


func _say() -> void:
	if timer < 0.0 or done:
		_label.visible = false
		return
	_label.visible = true
	_label.text = "Cairns %d / %d  %d s" % [lit_count(), cairns.size(), ceili(timer)]
	_label.position = Vector3(0, 3.4, 0)
