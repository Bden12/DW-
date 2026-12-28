class_name StrikeCircuit
extends Node3D
## The Test Circuit (step 438, docs/PLAN-knellborn.md): fifteen turntables of copper bus-bar between a dynamo and a bell. Turn them until the current
## reaches the bell AND both fuses at once: one line has to fork to feed all three. The current shows at once where it runs, and running where it
## should never hurts; a live end that meets nothing arcs over and over: a red circle, then a burst of it. Any wiring that feeds all three counts.
## It sleeps until the room's fight is won. Local space: the room's middle. Directions 0 north, 1 east, 2 south, 3 west.

signal said(text: String)
signal solved
signal arced(at: Vector3)
signal hurt(player: PlayerController, amount: float)

enum Shape { STRAIGHT, BENT, TEE, CROSS }

const COLS := 5
const ROWS := 3
const STEP := 4.6
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const ARMS := [[0, 2], [0, 1], [0, 1, 3], [0, 1, 2, 3]]
const SOURCE := [Vector2i(0, 2), 3]                                                    # the cell it feeds, by which side
const SINKS := {"bell": [Vector2i(4, 0), 1], "north": [Vector2i(1, 0), 0], "south": [Vector2i(3, 2), 2]}
const NAMES := {"north": "Fuse A", "south": "Fuse B", "bell": "Bell"}
const ARC_EVERY := 2.6
const ARC_WARN := 0.9
const ARC_R := 1.5
const ARC_MAX := 4

var mode: Enums.Mode = Enums.Mode.NORMAL
var board: Dictionary              # compose()
var plates := {}                   # Vector2i -> CircuitPlate
var awake := false
var done := false
var state := {}                    # flood()
var arcs := 0
var turns := 0
var _arc_t := 0.0
var _due: Array = []               # [[at, seconds left]]
var _lines := {}                   # sink -> its bar and lamp
var _bell_mat: ShaderMaterial


## A board: {shape: {cell: Shape}, turn: {cell: 0-3}, answer: {cell: turn}}. Solvable, and at the start the current feeds nothing.
static func compose(rng: RandomNumberGenerator) -> Dictionary:
	# A tree through every plate, then every branch that feeds nothing cut back.
	var links := {}
	for c in COLS:
		for r in ROWS:
			links[Vector2i(c, r)] = []
	var todo: Array[Vector2i] = [SOURCE[0]]
	var seen := {SOURCE[0]: true}
	while not todo.is_empty():
		var at: Vector2i = todo[-1] if rng.randf() < 0.65 else todo[rng.randi() % todo.size()]
		var ways := []
		for d in 4:
			if links.has(at + DIRS[d]) and not seen.has(at + DIRS[d]):
				ways.append(d)
		if ways.is_empty():
			todo.erase(at)
			continue
		var d: int = ways[rng.randi() % ways.size()]
		links[at].append(d)
		links[at + DIRS[d]].append((d + 2) % 4)
		seen[at + DIRS[d]] = true
		todo.append(at + DIRS[d])
	links[SOURCE[0]].append(SOURCE[1])
	for s in SINKS.values():
		links[s[0]].append(s[1])
	var cut := true
	while cut:
		cut = false
		for cell in links:
			if links[cell].size() == 1:
				var d: int = links[cell][0]
				links[cell] = []
				links[cell + DIRS[d]].erase((d + 2) % 4)
				cut = true
	var shape := {}
	var turn := {}
	var answer := {}
	for cell in links:
		if links[cell].is_empty():
			shape[cell] = [Shape.STRAIGHT, Shape.BENT, Shape.TEE][rng.randi() % 3]
		else:
			var want: Array = links[cell]
			for s in ARMS.size():
				for t in 4:
					var a := arms(s, t)
					if not answer.has(cell) and a.size() == want.size() and want.all(func(d): return a.has(d)):
						shape[cell] = s
						answer[cell] = t
		turn[cell] = 0
	var b := {"shape": shape, "turn": turn, "answer": answer}
	while true:
		for cell in turn:
			turn[cell] = rng.randi_range(0, 3)
		if flood(b).fed.is_empty():
			return b
	return b


static func arms(shape: int, turn: int) -> Array:
	return ARMS[shape].map(func(d): return (d + turn) % 4)


## Where the current runs: {live: {cell: true}, fed: [sinks], loose: [[cell, dir], ...]}.
static func flood(b: Dictionary) -> Dictionary:
	var live := {}
	var fed := []
	var loose := []
	if not arms(b.shape[SOURCE[0]], b.turn[SOURCE[0]]).has(SOURCE[1]):
		return {"live": live, "fed": fed, "loose": [[SOURCE[0], SOURCE[1]]]}
	var todo: Array = [SOURCE[0]]
	live[SOURCE[0]] = true
	while not todo.is_empty():
		var cell: Vector2i = todo.pop_back()
		for d in arms(b.shape[cell], b.turn[cell]):
			if cell == SOURCE[0] and d == SOURCE[1]:
				continue
			var hit := ""
			for s in SINKS:
				if SINKS[s][0] == cell and SINKS[s][1] == d:
					hit = s
			if hit != "":
				fed.append(hit)
				continue
			var n: Vector2i = cell + DIRS[d]
			if b.shape.has(n) and arms(b.shape[n], b.turn[n]).has((d + 2) % 4):
				if not live.has(n):
					live[n] = true
					todo.append(n)
			else:
				loose.append([cell, d])
	return {"live": live, "fed": fed, "loose": loose}


static func point(cell: Vector2i) -> Vector3:
	return Vector3((cell.x - (COLS - 1) * 0.5) * STEP, 0, (cell.y - (ROWS - 1) * 0.5) * STEP)


## Where an end meets the next plate (or nothing).
static func end_point(cell: Vector2i, dir: int) -> Vector3:
	return point(cell) + Vector3(DIRS[dir].x, 0, DIRS[dir].y) * STEP * 0.5


func _ready() -> void:
	for cell in board.shape:
		var p := CircuitPlate.new()
		p.shape = board.shape[cell]
		p.turned = board.turn[cell]
		p.position = point(cell)
		p.enabled = false
		add_child(p)
		p.used.connect(func(_who):
			board.turn[cell] = p.turned
			turns += 1
			_trace())
		plates[cell] = p
	_build_ends()
	state = flood(board)


func _build_ends() -> void:
	var from := end_point(SOURCE[0], SOURCE[1])
	var dyn := from + Vector3(-2.6, 0, 0)      # the dynamo: an iron drum wound with copper
	BellKit.box(self, Vector3(2.6, 0.4, 2.8), StrikeKit.iron(), dyn + Vector3(-0.2, 0.2, 0))
	BellKit.part(self, StrikeKit.drum(0.95, 0.95, 1.9, 20), StrikeKit.iron(1.3), dyn + Vector3(-0.2, 1.35, 0), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	for z in [-0.55, 0.0, 0.55]:
		BellKit.part(self, StrikeKit.drum(1.06, 1.06, 0.32, 20), StrikeKit.copper(), dyn + Vector3(-0.2, 1.35, z), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	StrikeKit.gauge(self, dyn + Vector3(-0.2, 1.35, 1.0), 0.6, 0.0, 0.72)
	BellKit.box(self, Vector3(1.5, 0.16, 0.46), StrikeKit.live(), from + Vector3(-0.75, 0.27, 0))
	StrikeKit.sign_text(self, "Dynamo", 3.0).position = dyn + Vector3(0, 3.0, 0)
	for s in SINKS:
		var at := end_point(SINKS[s][0], SINKS[s][1])
		var out := Vector3(DIRS[SINKS[s][1]].x, 0, DIRS[SINKS[s][1]].y)
		var bar := BellKit.box(self, Vector3(0.46, 0.16, 1.3), StrikeKit.copper(), at + out * 0.65 + Vector3(0, 0.27, 0), Vector3(0, 0.0 if out.x == 0.0 else PI * 0.5, 0))
		var end := at + out * 1.9
		var lamp: MeshInstance3D = null
		if s == "bell":
			end = at + out * 2.4
			for z in [-1.15, 1.15]:
				BellKit.rod(self, end + Vector3(0, 0, z), end + Vector3(0, 3.0, z * 0.85), 0.12, StrikeKit.iron())
			BellKit.rod(self, end + Vector3(0, 3.0, -1.1), end + Vector3(0, 3.0, 1.1), 0.12, StrikeKit.iron())
			_bell_mat = BellKit.own_bronze()
			BellKit.part(self, BellKit.bell(), _bell_mat, end + Vector3(0, 1.45, 0), Vector3.ONE * 0.9)
			BellKit.box(self, Vector3(1.9, 0.3, 2.7), StrikeKit.iron(), end + Vector3(0, 0.15, 0))
		else:
			BellKit.box(self, Vector3(1.7, 0.36, 1.2), StrikeKit.iron(), end + Vector3(0, 0.18, 0))
			for x in [-0.5, 0.5]:
				StrikeKit.insulator(self, end + Vector3(x, 0.34, 0), 0.8, 2)
			lamp = BellKit.part(self, StrikeKit.drum(0.17, 0.17, 1.0, 12), StrikeKit.copper(0.6), end + Vector3(0, 1.1, 0), Vector3.ONE, Vector3(0, 0, PI * 0.5))
		StrikeKit.sign_text(self, NAMES[s], 3.4 if s == "bell" else 1.9).position = end + Vector3(0, 3.7 if s == "bell" else 2.1, 0)
		_lines[s] = [bar, lamp]


func wake() -> void:
	awake = true
	for p in plates.values():
		p.enabled = true
	said.emit("The dynamo turns over. Turn the plates until its current feeds both fuses and the bell at once. A live end that meets nothing arcs.")
	_trace()


## The current finds its way again after a turn.
func _trace() -> void:
	if not awake or done:
		return
	var was: Array = state.get("fed", [])
	state = flood(board)
	for cell in plates:
		plates[cell].paint(state.live.has(cell))
	for s in _lines:
		_feed(s, state.fed.has(s))
		if state.fed.has(s) and not was.has(s) and is_inside_tree():
			Sfx.play("lamp_catch", to_global(end_point(SINKS[s][0], SINKS[s][1])), 0.0, 1.0)
	if state.fed.size() == SINKS.size():
		_finish()


func _feed(s: String, on: bool) -> void:
	_lines[s][0].material_override = StrikeKit.live() if on else StrikeKit.copper()
	if _lines[s][1] != null:
		_lines[s][1].material_override = StrikeKit.live() if on else StrikeKit.copper(0.6)


func _finish() -> void:
	done = true
	_due.clear()
	for p in plates.values():
		p.enabled = false
	_bell_mat.set_shader_parameter(&"glow", 2.0)
	if is_inside_tree():
		var at := to_global(end_point(SINKS.bell[0], SINKS.bell[1]) + Vector3(2.4, 0, 0))
		Sfx.play("bell_toll", at + Vector3(0, 1.5, 0), 1.0, 1.2)
		Sfx.play("plate_solved", global_position, 1.0)
		WaveRing.pulse(self, at, 0.6, 9.0, 1.0, StrikeKit.CURRENT, 0.4)
	solved.emit()


func _physics_process(delta: float) -> void:
	if awake and not done:
		advance(delta, get_tree().get_nodes_in_group("players").filter(func(p): return not p.is_dead()))


func advance(delta: float, who: Array) -> void:
	if not awake or done:
		return
	for d in _due:
		d[1] -= delta
		if d[1] <= 0.0:
			_burst(d[0], who)
	_due = _due.filter(func(d): return d[1] > 0.0)
	_arc_t += delta
	if _arc_t < ARC_EVERY:
		return
	_arc_t = 0.0
	for at in arc_spots(who):
		_due.append([at, ARC_WARN])
		if is_inside_tree():
			AttackTelegraph.circle(self, to_global(at), ARC_R, ARC_WARN).parry_cue = false   # a hazard: no parry answers it
			Sfx.play("shock_hum", to_global(at), -8.0, 1.3)


## The loose ends that arc next: at most ARC_MAX, those nearest a player.
func arc_spots(who: Array) -> Array:
	var spots: Array = state.loose.map(func(l): return end_point(l[0], l[1]))
	var near := func(at: Vector3) -> float:
		var best := INF
		for p in who:
			best = minf(best, _local(p).distance_to(at))
		return best
	spots.sort_custom(func(a, b): return near.call(a) < near.call(b))
	return spots.slice(0, ARC_MAX)


func _local(p: Node3D) -> Vector3:
	return to_local(p.global_position) if is_inside_tree() else p.position


func _burst(at: Vector3, who: Array) -> void:
	arcs += 1
	arced.emit(at)
	if is_inside_tree():
		Sfx.play("shock_zap", to_global(at), -3.0)
		WaveRing.pulse(self, to_global(at), 0.3, ARC_R, 0.25, StrikeKit.CURRENT, 0.6)
		ImpactFx.burst(self, to_global(at) + Vector3(0, 0.3, 0), Vector3.UP, StrikeKit.CURRENT, 12)
	for p in who:
		var off := _local(p) - at
		if Vector2(off.x, off.z).length() > ARC_R or off.y > 1.6:
			continue
		var dmg := StrikeKit.hurt(p, Tuning.KB_LOOSE_END, Enums.Element.THUNDER, mode)
		p.apply_status(Enums.Status.SHOCK, dmg)
		hurt.emit(p, dmg)
