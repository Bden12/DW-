class_name BreakerPanel
extends Node3D
## A breaker panel (step 227, plan row R3-09; PLAN-region3 Puzzles 2). Two to four breakers; each is a switch you flip
## with the interact button. Laser groups answer to the combination: group `tag` is SAFE (off) only when every breaker in
## its `on` list is up and every breaker in its `off` list is down ("A on = B off"). Everything else keeps burning.
## The `gate_tag` laser group guards the relay; its rule is the puzzle's solution, which a lab log on the same floor gives.
## Built on `LaserHazard.set_group_active`. Solved is latched for the trip (and `PuzzleSave` where a key is set).
signal changed(panel: BreakerPanel)
signal solved(panel: BreakerPanel)

var states: Array[bool] = []
## tag -> {"on": [breaker indexes that must be up], "off": [indexes that must be down]}.
var rules: Dictionary = {}
var gate_tag: StringName = &""
var save_key := ""
var store: Dictionary = {}
var is_solved := false
var flips := 0
var _switches: Array = []


## Pure: is the laser group `tag` burning for these breaker states?
static func laser_on(tag_rules: Dictionary, st: Array) -> bool:
	for i in tag_rules.get("on", []):
		if not st[i]:
			return true
	for i in tag_rules.get("off", []):
		if st[i]:
			return true
	return false


func is_group_on(tag: StringName) -> bool:
	return laser_on(rules[tag], states)


func _ready() -> void:
	if save_key != "" and PuzzleSave.is_solved(store, save_key):
		is_solved = true
	for i in states.size():
		var s := Breaker.new()
		s.panel = self
		s.index = i
		s.position = Vector3(i * 1.6 - (states.size() - 1) * 0.8, 0, 0)
		add_child(s)
		_switches.append(s)
	refresh()


func flip(i: int) -> void:
	if is_solved:
		return
	states[i] = not states[i]
	flips += 1
	refresh()
	changed.emit(self)


## Applies the rules to the lasers (and checks the solution).
func refresh() -> void:
	for tag in rules:
		if is_inside_tree():
			LaserHazard.set_group_active(get_tree(), tag, is_group_on(tag) and not is_solved)
	for i in _switches.size():
		(_switches[i] as Breaker).paint(states[i])
	if gate_tag != &"" and not is_solved and not is_group_on(gate_tag):
		is_solved = true
		PuzzleSave.mark(store, save_key)
		for i in _switches.size():
			(_switches[i] as Breaker).paint(states[i])
		if is_inside_tree():
			LaserHazard.set_group_active(get_tree(), gate_tag, false)
		solved.emit(self)


class Breaker extends Interactable:
	var panel: BreakerPanel
	var index := 0
	var _lever: MeshInstance3D
	var _mat: StandardMaterial3D
	var _label: Label3D

	func _ready() -> void:
		talk_range = 1.6
		LevelGeometry.box(self, Vector3(0, 0.6, 0), Vector3(0.9, 1.2, 0.35), Color(0.3, 0.34, 0.33))
		_lever = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.14, 0.6, 0.14)
		_lever.mesh = bm
		_mat = StandardMaterial3D.new()
		_mat.emission_enabled = true
		_lever.material_override = _mat
		_lever.position = Vector3(0, 0.9, 0.25)
		add_child(_lever)
		_label = Interactable.label(self, "", Color(1.0, 0.9, 0.6), 2.0, 34)
		paint(false if panel == null else panel.states[index])

	func prompt() -> String:
		if panel.is_solved:
			return ""
		return "flip breaker %s %s" % [char(65 + index), "down" if panel.states[index] else "up"]

	func interact(p: PlayerController) -> void:
		panel.flip(index)
		Sfx.play("valve_turn", global_position, -6.0)
		used.emit(p)

	func paint(up: bool) -> void:
		if _mat == null:
			return
		var c := Color(0.35, 0.65, 1.0) if up else Color(1.0, 0.7, 0.25)
		_mat.albedo_color = c.darkened(0.4)
		_mat.emission = c
		_lever.rotation.x = -0.5 if up else 0.5
		_label.text = "Breaker %s\n%s" % [char(65 + index), "up" if up else "down"]   # step 546: the logs say up and down
