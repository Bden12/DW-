class_name StrikeFloor
extends UnderFloor
## The Strike Floor, the works under the Crucible (step 438, docs/PLAN-knellborn.md; Hard and up): where bells, coils and specimens' cages were struck,
## wound and proofed, still running on its own current. Map and checks: tools/strike_map.py (its docstring is the key).
##   entrance -> shrine (Q) -> the test hall (H), a hub with four ways:
##     west    THE TEST CIRCUIT (F): a fight, then turntables to turn until one current feeds two fuses and a bell (StrikeCircuit); chime C behind it
##     east    THE PROVING BELTS (P): a fight, then a beam to lead over three prisms that ride on belts (ProvingBelts); chime D, secret Z -> V
##     south   THE HAMMER LINE (A): seventy metres of drop hammers on one beat (HammerLine); chime S, and a way back round by the Circuit
##     north   the great door (b, three chimes) -> shrine 2 (U) -> Klaxon's hall (M)

const ID := &"strike_floor"
const NAME := "Strike Floor"
const KIND := "Klaxon"
const MAP := [
	"################################################",
	"####################MMMMMM######################",
	"####################MMMMMM######################",
	"####################MMMMMM######################",
	"####################MMMMMM######################",
	"####################MMMMMM######################",
	"####################MMMMMM######################",
	"#######################.########################",
	"######################UUU#######################",
	"######################UUU#######################",
	"##########CCC#########UUU#######################",
	"##########CCC##########.########################",
	"##########CCC##########b########################",
	"###########p###########.########################",
	"########FFFFFFF####HHHHHHHHH####PPPPPPP#########",
	"########FFFFFFF####HHHHHHHHH####PPPPPPP#DDD#VVV#",
	"###..gd.FFFFFFF..v.HHHHHHHHH.1.kPPPPPPPxDDDZVVV#",
	"###.####FFFFFFF####HHHHHHHHH####PPPPPPP#DDD#VVV#",
	"###2####FFFFFFF####HHHHHHHHH####PPPPPPP#########",
	"###.###############HHHHHHHHH####################",
	"###.###################g########################",
	"##SSS##################.#NNN####################",
	"##SSS.AAAAAAAAAAAAAA.v..YNNN####################",
	"##SSS#AAAAAAAAAAAAAA###.#NNN####################",
	"#######################.########################",
	"######################QQQ#######################",
	"######################QQQ#######################",
	"######################QQQ#######################",
	"#######################.########################",
	"#######################.########################",
	"#######################k########################",
	"#######################.########################",
	"#######################E########################",
	"################################################",
]
const ORIGIN_COL := 23
const BOTTOM_Z := 15.0
const ROOM_CHARS := "QHFCPDASUMNV"
const SECRETS := {"Y": "N", "Z": "V"}
const SECRET_MARKS := "YZ"
const URNS := {"N": [Vector3(4.5, 0, -4.5), Vector3(5.2, 0, -3.0), Vector3(-1.0, 0, 5.2)], "V": [Vector3(4.6, 0, 4.6), Vector3(3.2, 0, 5.1)],
	"S": [Vector3(-5.0, 0, 5.0), Vector3(-3.4, 0, 5.4)]}
const HARD_EXTRAS := ["Gristlehop", "Splicerling", "Sentry", "Voltoad"]
const DRESSING := {
	"floor": Color(0.2, 0.205, 0.215), "room_floor": Color(0.26, 0.262, 0.268),
	"wall": Color(0.27, 0.26, 0.255), "trim": Color(0.34, 0.24, 0.15),
	"moss": Color(0.21, 0.135, 0.09), "vein": Color(0.9, 0.55, 0.28),
	"floor_style": "strike", "wall_style": 5,
	"water_deep": Color(0.015, 0.018, 0.02), "water_shallow": Color(0.03, 0.035, 0.04),
	"puddle": Color(0.05, 0.055, 0.06), "weed": Color(0.2, 0.13, 0.09),
	"coral": [Color(0.55, 0.4, 0.3)],
	"corner_props": ["strike"],
	"room_light": Color(1.0, 0.85, 0.68), "room_light_energy": 1.1,
	"room_lights": {"Q": Color(1.0, 0.76, 0.5), "U": Color(1.0, 0.76, 0.5), "M": Color(0.7, 0.8, 1.0), "C": Color(0.55, 0.85, 1.0),
		"D": Color(0.55, 0.85, 1.0), "S": Color(0.55, 0.85, 1.0), "F": Color(0.72, 0.84, 1.0), "P": Color(1.0, 0.82, 0.68), "A": Color(1.0, 0.78, 0.55)},
	"bare_rooms": "MA",
	"weed_share": 0.0, "weed_kind": "roots", "sconce_share": 0.0, "rubble_share": 0.03, "ruin_share": 0.0,
	"room_themes": {}, "signatures": {},
}

var circuit: StrikeCircuit
var circuit_gate: PuzzleGate
var belts: ProvingBelts
var belts_gate: PuzzleGate
var hammers: HammerLine
var back_gate: PuzzleGate
var hall: AmbushRoom
var circuit_room: AmbushRoom
var belts_room: AmbushRoom
var _framed := false


func _init() -> void:
	dungeon_id = ID
	dungeon_name = NAME
	zone_min = Crucible.ZONE_MIN
	zone_max = Crucible.ZONE_MAX
	entrance_z = BOTTOM_Z - 5.0
	secrets = SECRETS
	secret_marks = SECRET_MARKS
	secret_hint = "This plate is cold, and the ones beside it are not..."
	theme = DRESSING
	affinity = Tuning.AFFINITY_WEIGHTS.default
	hard_extras = HARD_EXTRAS
	urn_spots = URNS
	boss_title = "Klaxon, the Hammer-Tail"
	room_frame = Tuning.CAMERA_ROOM_FRAME_HOLLOW


static func make_layout(_p_mode: Enums.Mode) -> TileLayout:
	var l := TileLayout.new(MAP, ORIGIN_COL, BOTTOM_Z, ROOM_CHARS)
	l.open_south = ""
	return l


func _build() -> void:
	if run == null:
		run = DungeonRun.new(ID, mode)
	layout = make_layout(mode)
	_build_geometry()
	_way_out("the %s" % NAME)
	_boss_gate("b")
	_build_hazards()
	hall = _hall("H", &"testhall", [
		[{"kind": "Gristlehop", "count": 2}, {"kind": "Sentry", "count": 2}, {"kind": "Splicerling", "count": 5}, {"kind": "Hexlantern", "count": 1}],
		[{"kind": "Cablestalker", "count": 2, "style": "burrow"}, {"kind": "Voltoad", "count": 1}, {"kind": "Gristlehop", "count": 1}],
	], "Bulwark", [{"wave": 1, "down": 0.5, "style": "hatch", "at": Vector3(-15, 0, 9), "entries": [{"kind": "Splicerling", "count": 4}]}])
	circuit_room = _hall("F", &"circuit", [
		[{"kind": "Voltoad", "count": 1}, {"kind": "Splicerling", "count": 4}, {"kind": "Sentry", "count": 1}],
		[{"kind": "Bulwark", "count": 1}, {"kind": "Cablestalker", "count": 2, "style": "burrow"}, {"kind": "Splicerling", "count": 3}],
	], "Voltoad")
	belts_room = _hall("P", &"belts", [
		[{"kind": "Gristlehop", "count": 3}, {"kind": "Sentry", "count": 2}],
		[{"kind": "Overseer", "count": 1, "variant": Enums.Variant.NORMAL}, {"kind": "Bulwark", "count": 1}, {"kind": "Gristlehop", "count": 1}],
	], "Gristlehop")
	_path(&"path1", "1", [[{"kind": "Cablestalker", "count": 2, "style": "burrow"}, {"kind": "Splicerling", "count": 4}]])
	_path(&"path2", "2", [[{"kind": "Gristlehop", "count": 2}, {"kind": "Voltoad", "count": 1}, {"kind": "Splicerling", "count": 3}]])
	shrine = _shrine(layout.room_center("Q") + Vector3(4.5, 0, 0), &"shrine")
	_plain("Q")
	shrine2 = _shrine(layout.room_center("U") + Vector3(4.5, 0, 0), &"shrine2")
	_plain("U")
	_build_circuit()
	_build_belts()
	_build_hammers()
	_plain("N")
	_chest(layout.room_center("N") + Vector3(2.0, 0, 0), "hidden_chest")
	_plain("V")
	_chest(layout.room_center("V") + Vector3(4.0, 0, -2.0), "hidden_chest")
	_chest(layout.room_center("V") + Vector3(4.0, 0, 1.6), "chest")
	_boss_hall("M", KIND)
	for room in URNS:
		_urns(String(room))
	_seal_secrets()
	rooms = [hall, circuit_room, belts_room, boss_room]
	var bb := layout.bounds().grow(40.0)
	_water(Vector3(bb.get_center().x, -0.35, bb.get_center().y), bb.size)
	dressing = DungeonDressing.build(self, layout, DRESSING, _keep_clear(), hash(ID) + int(mode))
	StrikeDressing.build(self, layout, _keep_clear(), hash(ID) + 1)


# --- Hazards: the Crucible's gratings, vents and laser gates, together from the start -------------------------------------

func _build_hazards() -> void:
	var i := 0
	for cell in layout.find("k"):
		_lab_floor(layout.center_v(cell), Vector2(5, 5), i * 1.3)
		i += 1
	for cell in layout.find("v"):
		_hazard(FloorHazard.Kind.COOLANT, layout.center_v(cell), Vector2(5, 5), i * 0.7)
		i += 1
	for cell in layout.find("g"):
		var at := layout.center_v(cell)
		var ns := layout.is_floor(cell.x, cell.y - 1) or layout.is_floor(cell.x, cell.y + 1)
		_laser(LaserHazard.gate(at - (Vector3(2.5, 0, 0) if ns else Vector3(0, 0, 2.5)), 0.0 if ns else PI * 0.5, TileLayout.CELL, 0.0, mode))
	var hc := layout.room_center("H")
	for off in [Vector3(-12, 0, -8), Vector3(12, 0, 8)]:
		_lab_floor(hc + off, Vector2(5, 5), i * 1.1)
		i += 1
	for off in [Vector3(13, 0, -8), Vector3(-11, 0, 7.5)]:
		_hazard(FloorHazard.Kind.COOLANT, hc + off, Vector2(5, 5), i * 0.9)
		i += 1


func _lab_floor(at: Vector3, sz: Vector2, offset: float) -> void:
	var hz := FloorHazard.make(FloorHazard.Kind.SHOCK, at, sz, offset, mode)
	hz.lab = true
	_floor_hazard(hz)


# --- The three puzzles --------------------------------------------------------------------------------------------------

func _puzzle_gate(ch: String, gate_name: String, hint: String) -> PuzzleGate:
	var g := PuzzleGate.new()
	g.width = 5.2
	g.key_name = gate_name
	g.hint = hint
	_place_across(g, layout.find(ch)[0])
	add_child(g)
	return g


func _build_circuit() -> void:
	circuit_gate = _puzzle_gate("p", "Fuse gate", "Shut. It wants current, and so does the bell.")
	circuit = StrikeCircuit.new()
	circuit.mode = mode
	circuit.board = StrikeCircuit.compose(rng)
	circuit.position = layout.room_center("F")
	add_child(circuit)
	circuit.said.connect(func(t): said.emit(t))
	circuit_room.cleared.connect(func(_r): circuit.wake())
	circuit.solved.connect(func():
		circuit_gate.open()
		said.emit("The bell sounds. The fuse gate is open."))
	_plain("C")
	_chime(layout.room_center("C") + Vector3(-2.5, 0, 0), "circuit")
	_chest(layout.room_center("C") + Vector3(3.5, 0, -4.5), "chest")


func _build_belts() -> void:
	belts_gate = _puzzle_gate("x", "Proof gate", "Shut. The glass eye in the hall works it.")
	belts = ProvingBelts.new()
	belts.mode = mode
	belts.board = ProvingBelts.compose(rng)
	belts.position = layout.room_center("P")
	add_child(belts)
	belts.said.connect(func(t): said.emit(t))
	belts_room.cleared.connect(func(_r): belts.wake())
	belts.solved.connect(func():
		belts_gate.open()
		said.emit("The eye takes the light. The proof gate is open."))
	_plain("D")
	_chime(layout.room_center("D") + Vector3(2.5, 0, -4.0), "belts")
	_chest(layout.room_center("D") + Vector3(-3.0, 0, 5.0), "chest")


func _build_hammers() -> void:
	back_gate = _puzzle_gate("d", "Service gate", "Barred from the other side.")
	hammers = HammerLine.new()
	hammers.mode = mode
	hammers.position = layout.room_center("A")
	add_child(hammers)
	_plain("A")
	_plain("S")
	_chime(layout.room_center("S") + Vector3(-3.0, 0, 0), "hammers", func():
		hammers.stop()
		back_gate.open())
	_chest(layout.room_center("S") + Vector3(4.6, 0, 5.0), "chest")


# --- The camera: a puzzle must be on the screen whole ---------------------------------------------------------------

## What to frame for someone standing at `p`: [centre, size] of the puzzle that is live there ([] none). The line is framed a stretch at a time.
func puzzle_frame(p: Vector3) -> Array:
	var at := Vector2(p.x, p.z)
	if circuit.awake and not circuit.done and _area(layout.room_rect("F")).has_point(at):
		return [circuit.position, layout.room_size("F")]
	if belts.awake and not belts.done and _area(layout.room_rect("P")).has_point(at):
		return [belts.position, layout.room_size("P")]
	if not hammers.stopped and _area(layout.room_rect("A")).has_point(at):
		var u := HammerLine.u_of(p - hammers.position)
		var mid := 14.0 if u < 25.5 else (37.0 if u < 48.5 else 60.0)
		return [hammers.position + Vector3(HammerLine.LENGTH * 0.5 - mid, 0, 0), Vector2(22, 10)]
	return []


func _process(delta: float) -> void:
	super._process(delta)
	var p := get_tree().get_first_node_in_group("players") as Node3D
	var f := puzzle_frame(p.global_position) if p != null else []
	if not f.is_empty():   # every frame: the room's own "cleared" lets go of the picture just as the puzzle wakes
		get_tree().call_group("camera_rig", "frame_room", to_global(f[0]), f[1], room_frame)
	elif _framed:
		get_tree().call_group("camera_rig", "clear_frame")
	_framed = not f.is_empty()


func surface_at(p: Vector3) -> String:
	var s := super.surface_at(p)
	return "metal" if s == "stone" else s


# --- Run ----------------------------------------------------------------------------------------------------------------

func is_blocked(cell: Vector2i) -> bool:
	match layout.at(cell.x, cell.y):
		"b": return not boss_gate.is_open
		"p": return not circuit_gate.is_open
		"x": return not belts_gate.is_open
		"d": return not back_gate.is_open
		"Y", "Z":
			var w: BreakableWall = secret_walls.get(layout.at(cell.x, cell.y))
			return w == null or not w.is_broken
	return false


func _keep_clear() -> Array[Vector3]:
	var out := super._keep_clear()
	for n in [circuit_gate, belts_gate, back_gate] + lasers:
		out.append(n.position)
	for s in StrikeCircuit.SINKS.values() + [StrikeCircuit.SOURCE]:
		var d: Vector2i = StrikeCircuit.DIRS[s[1]]
		out.append(circuit.position + StrikeCircuit.end_point(s[0], s[1]) + Vector3(d.x, 0, d.y) * 2.4)
	for v in [belts.board.emitter, belts.board.target]:
		out.append(belts.position + v)
	for i in 3:
		out.append(belts.position + belts.brake_at(i))
		for k in belts.board.belts[i].stations:
			out.append(belts.position + belts.board.belts[i].from + belts.board.belts[i].dir * k * ProvingBelts.STEP)
	return out


## The bot's way: a "do" step is a Callable(player) -> bool, true once done (tests/smoke_under.gd).
func route() -> Array:
	var out: Array = [
		{"at": shrine.position + Vector3(-2.5, 0, 0), "action": "shrine", "shrine": 0},
		{"at": secret_front("Y"), "action": "secret", "mark": "Y"},
		{"at": layout.room_center("N") + Vector3(-1.0, 0, 1.5), "action": "chests"},
		{"at": layout.room_center("H")},
		{"at": circuit.position + Vector3(4, 0, 2.3), "do": func(_p): return circuit.awake},
	]
	for cell in circuit.board.answer:
		var plate: CircuitPlate = circuit.plates[cell]
		out.append({"at": circuit.position + plate.position + Vector3(0, 0, 1.0), "do": func(p):
			if not circuit.done and plate.turned != circuit.board.answer[cell]:
				plate.interact(p)
			return circuit.done or plate.turned == circuit.board.answer[cell]})
	out.append_array([
		{"at": chimes[0].position + Vector3(2.0, 0, 0), "do": func(p): return _bot_ring(p, 0)},
		{"at": layout.room_center("C") + Vector3(1.5, 0, -2.5), "action": "chests"},
		{"at": layout.room_center("H")},
		{"at": layout.center_v(layout.find("1")[0])},
		{"at": belts.position + Vector3(-1, 0, 0), "do": func(_p): return belts.awake},
	])
	for i in 3:
		var stop: int = belts.board.stop[i]
		out.append({"at": belts.position + belts.brake_at(i), "do": func(p):
			if belts.done or belts.held(i) and belts.station(i) == stop:
				return true
			if belts.held(i) or not belts.braking[i] and belts.next_station(i) == stop:
				belts.brakes[i].interact(p)
			return false})
	for i in 3:
		var b: Dictionary = belts.board.belts[i]
		out.append({"at": belts.position + b.from + b.dir * belts.board.stop[i] * ProvingBelts.STEP + Vector3(1.2, 0, 1.2), "do": func(p):
			if not belts.done and belts.facing[i] != belts.board.face[i]:
				belts.prisms[i].interact(p)
			return belts.done or belts.facing[i] == belts.board.face[i]})
	out.append_array([
		{"at": belts.position + Vector3(14, 0, 2), "do": func(_p): return belts.done},
		{"at": chimes[1].position + Vector3(-2.0, 0, 0), "do": func(p): return _bot_ring(p, 1)},
		{"at": layout.room_center("D") + Vector3(-1.5, 0, 3.5), "action": "chests"},
		{"at": secret_front("Z"), "action": "secret", "mark": "Z"},
		{"at": layout.room_center("V") + Vector3(2.4, 0, 0), "action": "chests"},
		{"at": layout.room_center("H")},
		{"at": layout.center_v(layout.find("v")[1])},
	])
	# Hammer by hammer down the north lane: stand on the plate before it, go when it leaves time enough, turn back if it threw you.
	for s in HammerLine.STRETCHES:
		for u in s.cols:
			var here: Vector3 = hammers.position + HammerLine.at_u(HammerLine.back_of(u), 0)
			var past: Vector3 = hammers.position + HammerLine.at_u(u + HammerLine.PITCH * 0.5, 0)
			out.append({"at": here, "leg": true, "straight": true, "do": func(p):
				return p.global_position.distance_to(to_global(here)) < 0.5 and hammers.clear_for(u, 0, hammers.clock, 1.1)})
			out.append({"at": past, "straight": true})
	out.append_array([
		{"at": chimes[2].position + Vector3(2.0, 0, 0), "do": func(p): return _bot_ring(p, 2)},
		{"at": layout.room_center("S") + Vector3(3.0, 0, 3.0), "action": "chests"},
		{"at": layout.center_v(layout.find("2")[0])},
		{"at": layout.room_center("H")},
		{"at": shrine2.position + Vector3(-2.5, 0, 0), "action": "shrine", "shrine": 1},
		{"at": boss_centre() + Vector3(0, 0, 4), "action": "end"},
	])
	return out


func _bot_ring(p: PlayerController, i: int) -> bool:
	chimes[i].interact(p)
	return chimes[i].is_rung
