class_name Valve
extends Interactable
## A valve wheel (GDD 14 Puzzles). Press the interact button and keep still for a short turn
## (Tuning.VALVE_TURN_SECONDS; walking out of reach stops it). Turned, it switches off every
## FloorHazard carrying one of `hazard_tags`, opens its `opens` gates and closes its `closes` gates,
## then stays turned. Link API (the dungeon and the boss arena reuse it):
##   hazard_tags  - FloorHazard.tag values it switches off (a pool, a row of spore traps, one quarter of an arena)
##   opens/closes - PuzzleGates
##   group        - valves counted together: Valve.progress(tree, group) -> Vector2i(turned, total)
##   save_id      - persists ("" = never; the arena's valves reset with the fight)
signal turned(valve: Valve)
signal solved(valve: Valve)

var valve_name := "valve"
var group: StringName = &""
var hazard_tags: Array[StringName] = []
var opens: Array = []
var closes: Array = []
var save_id: StringName = &""
## Set: it won't turn, and its prompt says this instead (step 381: the Custodian guards generator 3).
var lock_text := ""
var save_key := ""
var store: Dictionary = {}
var is_turned := false
var turning := false
var turn_left := 0.0
var _who: Node3D
var _wheel: Node3D


func _ready() -> void:
	add_to_group("valves")
	talk_range = 2.6
	LevelGeometry.box(self, Vector3(0, 0.55, 0), Vector3(0.5, 1.1, 0.5), Color(0.34, 0.36, 0.34))
	_wheel = Node3D.new()
	_wheel.position = Vector3(0, 1.25, 0)
	add_child(_wheel)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.38
	tm.outer_radius = 0.5
	rim.mesh = tm
	rim.rotation.x = PI * 0.5
	rim.material_override = _mat(Color(0.55, 0.62, 0.5))
	_wheel.add_child(rim)
	for a in 3:   # spokes: the wheel's turn reads
		var sp := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.9, 0.06, 0.06)
		sp.mesh = bm
		sp.rotation.y = a * PI / 3.0
		sp.material_override = _mat(Color(0.55, 0.62, 0.5))
		_wheel.add_child(sp)
	Interactable.label(self, valve_name.left(1).to_upper() + valve_name.substr(1), Color(0.7, 0.95, 0.6), 2.4, 40)   # step 546: by name (a generator read "Valve")
	if is_turned:
		_show_turned()


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m


func prompt() -> String:
	if is_turned:
		return ""
	if lock_text != "":
		return lock_text
	return "turning the %s..." % valve_name if turning else "turn the %s" % valve_name


## Locked: the prompt is a reason, not an action.
func needs_button() -> bool:
	return lock_text == ""


func interact(p: PlayerController) -> void:
	if is_turned or turning:
		return
	if lock_text != "":
		p.notify.emit(lock_text)
		return
	turning = true
	turn_left = Tuning.VALVE_TURN_SECONDS
	_who = p
	Sfx.play("valve_turn", _where(), -2.0)
	used.emit(p)


func _physics_process(delta: float) -> void:
	if turning:
		advance(delta, _who)


func _process(delta: float) -> void:
	if turning and _wheel:   # every frame, so it turns smoothly
		_wheel.rotation.y += delta * 6.0


## Moves a turn on. `p` is who is turning it: out of reach (or gone) cancels the turn.
func advance(delta: float, p: Node3D) -> void:
	if not turning:
		return
	if p == null or not is_instance_valid(p) or not in_range(p):
		cancel()
		return
	turn_left -= delta
	if turn_left <= 0.0:
		finish_turn()


func cancel() -> void:
	turning = false
	turn_left = 0.0


## The turn is complete: switch the set off. Saves the solve if it has a save_id.
func finish_turn() -> void:
	if is_turned:
		return
	turning = false
	_apply(false)
	PuzzleSave.mark(store, save_key)
	Sfx.play("plate_solved", _where(), -4.0)
	turned.emit(self)
	solved.emit(self)


## Restores a solved valve silently (after the dungeon is built and its hazards are in the tree).
func apply_solved() -> void:
	if not is_turned and PuzzleSave.is_solved(store, save_key):
		_apply(true)


func _apply(silent: bool) -> void:
	is_turned = true
	enabled = false
	var tree := get_tree() if is_inside_tree() else null
	if tree:
		for t in hazard_tags:
			FloorHazard.set_group_active(tree, t, false)
	for g in opens:
		if not g.is_open:
			if silent:
				g.open_now()
			else:
				g.open()
	for g in closes:
		g.close()
	_show_turned()


func _show_turned() -> void:
	for c in get_children():
		if c is Label3D:
			c.queue_free()
	if _wheel:
		_wheel.rotation.y = PI * 0.5


func _where() -> Vector3:
	return global_position if is_inside_tree() else position


func map_icon() -> String:
	return "" if is_turned else "valve"


## (turned, total) for the valves of `group` in the tree.
static func progress(tree: SceneTree, p_group: StringName) -> Vector2i:
	var turned_n := 0
	var total := 0
	for v in tree.get_nodes_in_group("valves"):
		if v is Valve and v.group == p_group:
			total += 1
			if v.is_turned:
				turned_n += 1
	return Vector2i(turned_n, total)
