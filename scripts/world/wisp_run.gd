class_name WispRun
extends Node3D
## Step 513: a wisp hangs over the grass. Touch it and it bolts down the valley, leaving a line of light
## rings; run through each before its glow gives out. Every ring puts seconds back (never past BANK) and
## pays; miss one and the wisp fades, but what you caught is yours. All of them opens a hidden chest.
## The one field event that is about moving, not fighting. `tick` steps it.

signal ringed(index: int, at: Vector3)
signal over(caught: int, all: bool)

enum State { WAIT, RUN, OVER }

const BANK := 5.0
const PER_RING := 2.1
const REACH := 2.4
const RINGS_MAX := 11
const RINGS_MIN := 4

## World spots, in order. The first is where the wisp waits.
var rings: Array[Vector3] = []
var state := State.WAIT
var next := 0
var left := BANK
var _marks: Array[Node3D] = []
var _wisp: Node3D
var _trail: LightBeam   # a thread of light from you to the next two rings, so the way is never off screen
var _label: Label3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in rings.size():
		var m := Node3D.new()
		m.position = rings[i]
		add_child(m)
		EventStage.safe_ring(m, Vector3.ZERO, REACH * 0.7)
		var hoop := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 1.25
		t.outer_radius = 1.36
		t.rings = 28
		t.ring_segments = 6
		hoop.mesh = t
		hoop.material_override = EnvMaterials.flat(EventStage.AETHER, EventStage.AETHER, 1.4, 0.3)
		hoop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hoop.position.y = 1.35
		hoop.rotation.x = PI * 0.5
		var way: Vector3 = rings[mini(i + 1, rings.size() - 1)] - rings[maxi(i - 1, 0)]
		var turn := Node3D.new()
		turn.rotation.y = atan2(way.x, way.z)
		turn.add_child(hoop)
		m.add_child(turn)
		EventStage.beacon(m, Vector3.ZERO, EventStage.AETHER, 7.0)
		m.visible = i < 1
		_marks.append(m)
	_wisp = Node3D.new()
	add_child(_wisp)
	var core := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.2
	s.height = 0.4
	core.mesh = s
	core.material_override = EnvMaterials.flat(Color(0.8, 0.95, 1.0), EventStage.AETHER, 2.4, 0.3)
	_wisp.add_child(core)
	EventStage.light(_wisp, EventStage.AETHER, 2.0, 7.0, 0.0)
	_wisp.position = rings[0] + Vector3(0, 1.35, 0)
	_trail = LightBeam.make(EventStage.AETHER, 0.025, 0.12)
	add_child(_trail)
	_label = Interactable.label(_wisp, "", Color(0.7, 0.92, 1.0), 1.1, 40)


func tick(delta: float, players: Array[Vector3]) -> void:
	if state == State.OVER:
		return
	if state == State.RUN:
		left -= delta
	if _wisp:
		var home := rings[next] + Vector3(0, 1.35 + 0.18 * sin(Time.get_ticks_msec() * 0.004), 0)
		_wisp.position = _wisp.position.lerp(home, MoveFeel.smooth(7.0, delta))
		_label.text = "" if state == State.WAIT else "%d / %d   %.1f" % [next, rings.size(), maxf(left, 0.0)]
	for p in players:
		if EventStage.flat(p, rings[next]) <= REACH:
			_through()
			break
	if state == State.RUN and left <= 0.0:
		_end(false)


func _through() -> void:
	var at := rings[next]
	state = State.RUN
	next += 1
	left = minf(left + PER_RING, BANK)
	if is_inside_tree():
		Sfx.play("moon_chime", at + Vector3(0, 1.2, 0), 0.0, 0.85 + 0.09 * next)
		WaveRing.pulse(self, at, 0.6, 3.2, 0.4, EventStage.AETHER, 0.2)
		RewardFx.burst(self, at + Vector3(0, 1.2, 0), EventStage.AETHER, 14, 3.5, 0.6)
	_marks[next - 1].visible = false
	for k in [next, next + 1]:   # always the next one and the one after it, so you can plan the turn
		if k < _marks.size():
			_marks[k].visible = true
	if is_inside_tree():
		var way := PackedVector3Array()
		for k in range(next - 1, mini(next + 2, rings.size())):
			way.append(rings[k] + Vector3(0, 0.25, 0))
		if way.size() > 1:
			_trail.set_path(way)
	ringed.emit(next - 1, at)
	if next >= rings.size():
		_end(true)


func _end(all: bool) -> void:
	state = State.OVER
	for m in _marks:
		m.visible = false
	if _wisp:
		_wisp.queue_free()
		_wisp = null
	_trail.visible = false
	if is_inside_tree() and not all:
		Sfx.play("rift_tick", rings[mini(next, rings.size() - 1)] + Vector3(0, 1, 0), -2.0, 0.6)
	over.emit(next, all)
