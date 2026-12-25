class_name BloomPlates
extends Node3D
## A group of bloom plates (GDD 14 Puzzles): step on every plate before the clock runs out and
## its gates open. The clock starts on the first plate (Tuning.BLOOM_PLATE_SECONDS, per mode); when
## it runs out every plate pops back up and you start again. Plate state is never colour alone: a
## stepped plate sits low with a check mark, a waiting one stands high with a ring, and a number
## over the group counts the seconds down.
signal plate_pressed(index: int)
signal solved(plates: BloomPlates)
signal reset(plates: BloomPlates)

var plate_points: Array[Vector3] = []   # local positions
var mode: Enums.Mode = Enums.Mode.NORMAL
var opens: Array = []
var save_id: StringName = &""
var save_key := ""
var store: Dictionary = {}
var pressed: Array[bool] = []
var running := false
var time_left := 0.0
var is_solved := false
var restored := false   # solved by a saved run laid back, not by you just now
var resets := 0
var _pads: Array[Node3D] = []
var _marks: Array[Label3D] = []
var _clock: Label3D
var _ask: Label3D   # step 546: what the plates want, while they wait


func time_limit() -> float:
	return Tuning.BLOOM_PLATE_SECONDS[clampi(int(mode), 0, Tuning.BLOOM_PLATE_SECONDS.size() - 1)]


func _ready() -> void:
	add_to_group("bloom_plates")
	pressed.resize(plate_points.size())
	pressed.fill(false)
	for i in plate_points.size():
		var pad := Node3D.new()
		pad.position = plate_points[i]
		add_child(pad)
		var disc := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = Tuning.BLOOM_PLATE_RADIUS * 0.8
		cm.bottom_radius = Tuning.BLOOM_PLATE_RADIUS * 0.8
		cm.height = 0.3
		disc.mesh = cm
		disc.position.y = 0.15
		pad.add_child(disc)
		_pads.append(pad)
		_marks.append(Interactable.label(pad, "o", Color(0.8, 1.0, 0.7), 1.0, 56))
	_clock = Interactable.label(self, "", Color(1.0, 0.9, 0.5), 2.2, 64)
	_clock.visible = false
	_ask = Interactable.label(self, "Step on all %d plates within %d s" % [plate_points.size(), int(time_limit())], Color(0.8, 1.0, 0.7), 1.9, 40)
	_ask.visible = not is_solved
	for i in plate_points.size():
		_show(i)


func _physics_process(delta: float) -> void:
	if is_solved or not is_inside_tree():
		return
	var who: Array = get_tree().get_nodes_in_group("players")
	advance(delta)
	for i in plate_points.size():
		for p in who:
			if p is PlayerController and not p.is_dead() and _flat(p.global_position - to_global(plate_points[i])) <= Tuning.BLOOM_PLATE_RADIUS:
				press(i)


static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


## Plate `i` is stepped on. Returns true if it newly went down.
func press(i: int) -> bool:
	if is_solved or i < 0 or i >= pressed.size() or pressed[i]:
		return false
	if not running:
		running = true
		time_left = time_limit()
		_ask_shows(false)
	pressed[i] = true
	_show(i)
	_sound("plate_step", i)
	plate_pressed.emit(i)
	if not pressed.has(false):
		_solve(false)
	return true


## Moves the clock on; when it runs out the plates reset.
func advance(delta: float) -> void:
	if not running or is_solved:
		return
	time_left -= delta
	if _clock:
		_clock.text = "%.1f" % maxf(time_left, 0.0)
		_clock.visible = true
	if time_left <= 0.0:
		do_reset()


func do_reset() -> void:
	running = false
	time_left = 0.0
	pressed.fill(false)
	resets += 1
	for i in pressed.size():
		_show(i)
	if _clock:
		_clock.visible = false
	_ask_shows(true)
	_sound("plate_reset", 0)
	reset.emit(self)


func apply_solved() -> void:
	if not is_solved and PuzzleSave.is_solved(store, save_key):
		_solve(true)


func _solve(silent: bool) -> void:
	is_solved = true
	restored = silent
	running = false
	_ask_shows(false)
	pressed.fill(true)
	for i in pressed.size():
		_show(i)
	if _clock:
		_clock.visible = false
	for g in opens:
		if silent:
			g.open_now()
		else:
			g.open()
	if not silent:
		PuzzleSave.mark(store, save_key)
		_sound("plate_solved", 0)
	solved.emit(self)


func _ask_shows(on: bool) -> void:
	if _ask:
		_ask.visible = on


func _show(i: int) -> void:
	if i >= _pads.size():
		return
	var down: bool = pressed[i]
	_pads[i].position.y = plate_points[i].y - (0.18 if down else 0.0)
	_marks[i].text = "v" if down else "o"
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.45, 0.85, 0.4) if down else Color(0.55, 0.5, 0.35)
	m.emission_enabled = down
	m.emission = Color(0.4, 1.0, 0.4)
	m.emission_energy_multiplier = 0.6
	((_pads[i].get_child(0)) as MeshInstance3D).material_override = m


func _sound(p_name: String, i: int) -> void:
	if is_inside_tree() and not plate_points.is_empty():
		Sfx.play(p_name, to_global(plate_points[i]), -2.0)


func map_icon() -> String:
	return ""
