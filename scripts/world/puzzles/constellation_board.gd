class_name ConstellationBoard
extends Node3D
## A constellation board (step 324, plan row R4-19; GDD 14 Puzzles, docs/PLAN-region4.md "Puzzles"): a wall mural
## draws a constellation as a numbered path, and the room holds its star nodes (Starhook anchors, each with its
## number floating over it). Hook the nodes in the order the mural shows. A wrong hook is forgiven: the board
## flashes, says so, and the last star lit goes dark (step 532: it cost all of them; no damage). The last one lights the whole constellation and the board is
## solved for good (saved with `save_id`), which opens what it `opens` (a PuzzleGate).
## The number is the cue besides the glow, so colour is never the only signal (GDD 16).
signal node_hooked(index: int, right: bool)
signal solved(board: ConstellationBoard)
signal reset(board: ConstellationBoard)

## Node positions, local to the board (the anchor's own height is already in them).
var node_points: Array[Vector3] = []
## The order the mural shows, as indices into `node_points`.
var order: Array[int] = []
var opens: Array = []
var save_id: StringName = &""
var save_key := ""
var store: Dictionary = {}
var is_solved := false
## Progress through `order` (nodes hooked in the right order so far).
var progress := 0
var wrong := 0
var anchors: Array[StarAnchor] = []

var _marks: Array[Label3D] = []
var _mural: Label3D
var _last: StarAnchor
var _flash := 0.0
const FLASH := 0.8
var _figure: LightBeam      # the solved constellation
var _drawn := 0.0           # how many of its lines are drawn


func _ready() -> void:
	for i in node_points.size():
		var a := StarAnchor.new()
		a.position = node_points[i]
		add_child(a)
		anchors.append(a)
		var l := Interactable.label(self, str(i + 1), Color(0.8, 0.93, 1.0), 0.0, 64)
		l.position = node_points[i] + Vector3(0, 0.9, 0)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_marks.append(l)
	_mural = Interactable.label(self, mural_text(), Color(1.0, 0.92, 0.6), 0.0, 40)
	_mural.position = mural_at
	apply_solved()


## Where the mural hangs, local to the board (the dungeon puts it on the room's far wall).
var mural_at := Vector3(0, 3.4, -9.0)


## The constellation as the wall shows it: the order of the numbered stars.
func mural_text() -> String:
	var parts: Array[String] = []
	for i in order:
		parts.append(str(i + 1))
	return "THE CONSTELLATION\n" + "  >  ".join(parts)


func _physics_process(_delta: float) -> void:
	if is_solved:
		return
	for p in get_tree().get_nodes_in_group("players"):
		if not (p is PlayerController):
			continue
		var a: StarAnchor = p.hook_anchor()
		if a != null and a != _last and p.hook_hanging():
			var i := anchors.find(a)
			_last = a
			if i >= 0:
				hook(i)
		elif a == null and not p.is_hooked():
			_last = null


## A node was reached (called by `_physics_process`; also the unit tests' and the bot's entry).
func hook(i: int) -> void:
	if is_solved or i < 0 or i >= anchors.size():
		return
	if progress > 0 and order[progress - 1] == i:
		return   # still hanging from (or dropping off) the node you just hooked: not a new hook
	var right: bool = order[progress] == i
	node_hooked.emit(i, right)
	if right:
		progress += 1
		_paint()
		_say(i, "moon_chime", 0.8 + 0.12 * progress, "%d of %d" % [progress, order.size()], Color(1.0, 0.92, 0.55))   # a rising scale
		if progress >= order.size():
			_solve()
	else:
		wrong += 1
		var lost := progress > 0
		progress = maxi(progress - 1, 0)
		_flash = FLASH
		_paint()
		_say(i, "plate_reset", 1.0, "Out of order: one star goes dark" if lost else "Out of order: the wall shows which is first", Color(0.75, 0.82, 1.0))
		reset.emit(self)


## A word and a note where the star was hooked (step 386: the board used to change without a sound).
func _say(i: int, sound: String, pitch: float, text: String, col: Color) -> void:
	if not is_inside_tree():
		return
	Sfx.play(sound, anchors[i].global_position, -2.0, pitch)
	for p in get_tree().get_nodes_in_group("players"):
		if p is PlayerController and p.hook_anchor() == anchors[i]:
			p.popup_text(text, col)


## The constellation draws itself: a line of light from star to star in its order, one after the other, and it stays.
func _trace_lines(at_once: bool) -> void:
	if not is_inside_tree() or order.size() < 2:
		return
	if _figure == null:
		_figure = LightBeam.make(Color(1.0, 0.9, 0.55), 0.03, 0.12)
		add_child(_figure)
	_drawn = float(order.size() - 1) if at_once else 0.0
	_place_lines()


func _place_lines() -> void:
	if _figure == null:
		return
	var pts := PackedVector3Array()
	for k in order.size():
		var at := anchors[order[k]].global_position
		if float(k) <= _drawn:
			pts.append(at)
		else:
			var from := anchors[order[k - 1]].global_position
			pts.append(from.lerp(at, clampf(_drawn - float(k - 1), 0.0, 1.0)))
			break
	_figure.set_path(pts)


func _process(delta: float) -> void:
	if is_solved and _figure != null and _drawn < float(order.size() - 1):
		_drawn = minf(_drawn + delta * 4.0, float(order.size() - 1))
		_place_lines()
	if _flash > 0.0:   # a wrong star: the marks blink dark, plainly, before they are ready again
		_flash = maxf(_flash - delta, 0.0)
		var dim := int(_flash * 10.0) % 2 == 0 and _flash > 0.0
		for l in _marks:
			l.modulate = Color(0.35, 0.4, 0.5) if dim else Color(0.8, 0.93, 1.0)


## The sanctum answers `solved` with its solved beat (light, a pillar at the gate, the sound, a line): DungeonBase.solved_beat.
func _solve() -> void:
	is_solved = true
	PuzzleSave.mark(store, save_key)
	_trace_lines(false)
	if is_inside_tree():
		get_tree().call_group("camera_rig", "add_trauma", 0.12)
	for g in opens:
		if is_instance_valid(g):
			g.open()
	solved.emit(self)


## Silent restore of a solved board (a saved run laid back on a rebuilt dungeon).
func apply_solved() -> void:
	if not PuzzleSave.is_solved(store, save_key) or order.is_empty():
		_paint()
		return
	is_solved = true
	progress = order.size()
	for g in opens:
		if is_instance_valid(g):
			g.open_now()
	_trace_lines(true)
	_paint()


## Which nodes are lit: the ones hooked in the right order so far (all of them once solved).
func lit(i: int) -> bool:
	return is_solved or order.find(i) in range(progress)


func _paint() -> void:
	for i in _marks.size():
		var on := lit(i)
		_marks[i].modulate = Color(1.0, 0.92, 0.55) if on else Color(0.8, 0.93, 1.0)
		_marks[i].text = ("%d *" % (i + 1)) if on else str(i + 1)
