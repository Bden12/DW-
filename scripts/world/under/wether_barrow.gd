class_name WetherBarrow
extends UnderFloor
## The Wether Barrow, the floor under Blightroot Hollow (step 434, docs/PLAN-knellborn.md; Hard and up): a long barrow of drystone and turf where
## shepherds were laid with their flocks, until the roots came down through the roof. Map and checks: tools/barrow_map.py (its docstring is the key).
##   entrance -> shrine (Q) -> the nave (H), a hub with four ways:
##     west    THE LOST FLOCK (F): a fight, then six lambs of light to drive into a fold (LostFlock); chime C behind the fold
##     east    THE GRAVE LANTERNS (L): a plot of hollow slabs whose safe way a lit lantern shows for a moment (GraveLanterns); chime D, secret Z -> V, and a
##             way back over the top
##     south   THE ROOTWAYS (R): a fight, then stumps to turn so that live sap reaches the bell (Rootways); chime S
##     north   the great door (b, three chimes) -> shrine 2 (U) -> Bellwether's hall (M)

const ID := &"wether_barrow"
const NAME := "Wether Barrow"
const KIND := "Bellwether"
const MAP := [
	"##############################################",
	"###################MMMMMM#####################",
	"###################MMMMMM#####################",
	"###################MMMMMM#####################",
	"###################MMMMMM#####################",
	"###################MMMMMM#####################",
	"###################MMMMMM#####################",
	"######################.#######################",
	"#####################UUU######################",
	"#####################UUU######################",
	"#####################UUU##...s...2...t..######",
	"######################.###.############.######",
	"######################b###d############.######",
	"######################.###.############.######",
	"###################HHHHHH..############.######",
	"#########FFFFFF####HHHHHH##############.######",
	"#####CCC#FFFFFF####HHHHHH###LLLLLLLLL##.######",
	"#####CCCpFFFFFF.t..HHHHHH###LLLLLLLLL#DDD#VVV#",
	"#####CCC#FFFFFF####HHHHHH.r.LLLLLLLLL.DDDZVVV#",
	"#########FFFFFF####HHHHHH###LLLLLLLLL#DDD#VVV#",
	"###################HHHHHH###LLLLLLLLL#########",
	"###################HHHHHH#####################",
	"###################HHHHHH#####################",
	"##########RRRRRRR#####.#######################",
	"##########RRRRRRR#####r#######################",
	"##########RRRRRRR..1...#NNN###################",
	"##########RRRRRRR#####.YNNN###################",
	"##########RRRRRRR#####s#NNN###################",
	"#############x########.#######################",
	"############SSS######QQQ######################",
	"############SSS######QQQ######################",
	"############SSS######QQQ######################",
	"######################.#######################",
	"######################.#######################",
	"######################.#######################",
	"######################E#######################",
	"##############################################",
]
const ORIGIN_COL := 22
const BOTTOM_Z := 15.0
const ROOM_CHARS := "QHFCLDRSUMNV"
const SECRETS := {"Y": "N", "Z": "V"}
const SECRET_MARKS := "YZ"
const URNS := {"N": [Vector3(4.5, 0, -4.5), Vector3(5.2, 0, -3.0), Vector3(-1.0, 0, 5.2)], "V": [Vector3(4.6, 0, 4.6), Vector3(3.2, 0, 5.1)],
	"S": [Vector3(5.0, 0, 4.6), Vector3(3.6, 0, 5.2)]}
const MIMICS := {"S": Vector3(4.2, 0, 3.6)}   # a Hollowstump among the urns behind the Rootways
const HARD_EXTRAS := ["Sporewing", "Leechling", "Gloomtoad", "Rootstalker"]
const LEECHES := 3          # what comes out of spilled sap; none while SPILL_MAX of them live
const SPILL_MAX := 6
const DRESSING := {
	"floor": Color(0.33, 0.33, 0.28), "room_floor": Color(0.36, 0.36, 0.32),
	"wall": Color(0.47, 0.45, 0.39), "trim": Color(0.4, 0.39, 0.34),
	"moss": Color(0.2, 0.27, 0.12), "vein": Color(0.62, 0.86, 1.0),
	"floor_style": "barrow", "wall_style": 4,
	"water_deep": Color(0.02, 0.025, 0.02), "water_shallow": Color(0.04, 0.05, 0.035),
	"puddle": Color(0.1, 0.11, 0.08), "weed": Color(0.24, 0.2, 0.12),
	"coral": [Color(0.6, 0.72, 0.7)],
	"corner_props": ["barrow"],
	"room_light": Color(0.78, 0.82, 0.74), "room_light_energy": 1.0,
	"room_lights": {"Q": Color(1.0, 0.8, 0.55), "U": Color(1.0, 0.8, 0.55), "M": Color(0.68, 0.72, 0.95), "C": Color(0.62, 0.86, 1.0),
		"D": Color(0.62, 0.86, 1.0), "S": Color(0.62, 0.86, 1.0), "L": Color(0.5, 0.62, 0.8), "R": Color(0.75, 0.88, 0.55)},
	"bare_rooms": "ML",
	"weed_share": 0.2, "weed_kind": "roots", "sconce_share": 0.0, "rubble_share": 0.08, "ruin_share": 0.0,
	"room_themes": {}, "signatures": {},
}

var flock: LostFlock
var flock_gate: PuzzleGate
var graves: GraveLanterns
var back_gate: PuzzleGate
var ways: Rootways
var ways_gate: PuzzleGate
var hall: AmbushRoom
var fold_room: AmbushRoom
var ways_room: AmbushRoom
var _framed := false
var spilled_leeches: Array[Enemy] = []


func _init() -> void:
	dungeon_id = ID
	dungeon_name = NAME
	zone_min = BlightrootHollow.ZONE_MIN
	zone_max = BlightrootHollow.ZONE_MAX
	entrance_z = BOTTOM_Z - 5.0
	secrets = SECRETS
	secret_marks = SECRET_MARKS
	secret_hint = "Wind sighs between the stones here..."
	theme = DRESSING
	affinity = Tuning.AFFINITY_WEIGHTS.swamp
	hard_extras = HARD_EXTRAS
	urn_spots = URNS
	mimic_spots = MIMICS
	mimic_kind = "Hollowstump"
	boss_title = "Bellwether, the Rot Shepherd"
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
	hall = _hall("H", &"nave", [
		[{"kind": "Gloomtoad", "count": 1}, {"kind": "Sporewing", "count": 2}, {"kind": "Leechling", "count": 5}, {"kind": "Hexlantern", "count": 1}],
		[{"kind": "Rootstalker", "count": 2, "style": "burrow"}, {"kind": "Sporewing", "count": 2}, {"kind": "Reedlash", "count": 1, "style": "rise"}],
	], "Gloomtoad", [{"wave": 1, "down": 0.5, "style": "hatch", "at": Vector3(-12, 0, 18), "entries": [{"kind": "Leechling", "count": 4}]}])
	fold_room = _hall("F", &"fold", [
		[{"kind": "Rootstalker", "count": 2, "style": "burrow"}, {"kind": "Leechling", "count": 4}],
		[{"kind": "Bogmarshal", "count": 1, "variant": Enums.Variant.NORMAL}, {"kind": "Leechling", "count": 3}, {"kind": "Sporewing", "count": 1}],
	], "Rootstalker")
	ways_room = _hall("R", &"rootways", [
		[{"kind": "Reedlash", "count": 2, "style": "rise"}, {"kind": "Gloomtoad", "count": 1}, {"kind": "Hexlantern", "count": 1}],
		[{"kind": "Sporewing", "count": 2}, {"kind": "Rootstalker", "count": 2, "style": "burrow"}],
	], "Gloomtoad")
	_path(&"path1", "1", [[{"kind": "Rootstalker", "count": 2, "style": "burrow"}, {"kind": "Leechling", "count": 4}]])
	_path(&"path2", "2", [[{"kind": "Sporewing", "count": 2}, {"kind": "Gloomtoad", "count": 1}, {"kind": "Rootstalker", "count": 1, "style": "burrow"}]])
	shrine = _shrine(layout.room_center("Q") + Vector3(4.5, 0, 0), &"shrine")
	_plain("Q")
	shrine2 = _shrine(layout.room_center("U") + Vector3(4.5, 0, 0), &"shrine2")
	_plain("U")
	_build_flock()
	_build_graves()
	_build_ways()
	_plain("N")
	_chest(layout.room_center("N") + Vector3(2.0, 0, 0), "hidden_chest")
	_plain("V")
	_chest(layout.room_center("V") + Vector3(4.0, 0, -2.0), "hidden_chest")
	_chest(layout.room_center("V") + Vector3(4.0, 0, 1.6), "chest")
	_boss_hall("M", KIND)
	for room in URNS:
		_urns(String(room))
	_seal_secrets()
	rooms = [hall, fold_room, ways_room, boss_room]
	var bb := layout.bounds().grow(40.0)
	_water(Vector3(bb.get_center().x, -0.35, bb.get_center().y), bb.size)
	dressing = DungeonDressing.build(self, layout, DRESSING, _keep_clear(), hash(ID) + int(mode))
	BarrowDressing.build(self, layout, _keep_clear(), hash(ID) + 1)


# --- Hazards: the Hollow's pools, roots and spores, together from the start ----------------------------------------------

func _build_hazards() -> void:
	var i := 0
	for cell in layout.find("s"):
		_hazard(FloorHazard.Kind.POISON, layout.center_v(cell), BlightrootHollow.SPORE_CELL, i * 1.3)
		i += 1
	for cell in layout.find("t"):
		_hazard(FloorHazard.Kind.TOXIC, layout.center_v(cell), Vector2.ONE * TileLayout.CELL)
	for cell in layout.find("r"):
		_hazard(FloorHazard.Kind.ROOTS, layout.center_v(cell), Vector2.ONE * TileLayout.CELL, i * 0.7)
		i += 1
	var hc := layout.room_center("H")
	for off in [Vector3(-10.5, 0, -14), Vector3(10.5, 0, 13)]:
		_hazard(FloorHazard.Kind.POISON, hc + off, BlightrootHollow.SPORE_ROOM, i * 1.1)
		i += 1
	for off in [Vector3(10, 0, -13), Vector3(-10, 0, 9)]:
		_hazard(FloorHazard.Kind.TOXIC, hc + off, Vector2(5, 5))
	for off in [Vector3(-7, 0, -4), Vector3(7, 0, 4)]:
		_hazard(FloorHazard.Kind.ROOTS, hc + off, Vector2(5, 5), i * 0.8)
		i += 1


# --- The three puzzles --------------------------------------------------------------------------------------------------

func _puzzle_gate(ch: String, gate_name: String, hint: String) -> PuzzleGate:
	var g := PuzzleGate.new()
	g.width = 5.2
	g.key_name = gate_name
	g.hint = hint
	_place_across(g, layout.find(ch)[0])
	add_child(g)
	return g


func _build_flock() -> void:
	flock_gate = _puzzle_gate("p", "Fold gate", "Barred. It opens for the whole flock.")
	flock = LostFlock.new()
	flock.position = layout.room_center("F")
	flock.half = layout.room_size("F") * 0.5
	add_child(flock)
	flock.said.connect(func(t): said.emit(t))
	fold_room.cleared.connect(func(_r): flock.wake())
	flock.solved.connect(func():
		flock_gate.open()
		said.emit("The flock is found. The gate behind the fold is open."))
	_plain("C")
	_chime(layout.room_center("C") + Vector3(-2.5, 0, 0), "flock")
	_chest(layout.room_center("C") + Vector3(-1.0, 0, 5.0), "chest")


func _build_graves() -> void:
	back_gate = _puzzle_gate("d", "Barrow gate", "Barred from the other side.")
	var r := _area(layout.room_rect("L"))
	graves = GraveLanterns.new()
	graves.mode = mode
	graves.paths = GraveLanterns.compose(rng)
	graves.position = Vector3(r.position.x, 0, r.get_center().y)
	add_child(graves)
	_plain("L")
	graves.said.connect(func(t): said.emit(t))
	_plain("D")
	_chime(layout.room_center("D") + Vector3(3.0, 0, 3.5), "graves", func():
		graves.open_all()
		back_gate.open())
	_chest(layout.room_center("D") + Vector3(-4.0, 0, 5.2), "chest")


func _build_ways() -> void:
	ways_gate = _puzzle_gate("x", "Root gate", "Roots hold it shut. A bell would loosen them.")
	ways = Rootways.new()
	ways.board = Rootways.compose(rng)
	ways.position = layout.room_center("R")
	add_child(ways)
	ways_room.cleared.connect(func(_r): ways.wake())
	ways.said.connect(func(t): said.emit(t))
	ways.spilled.connect(func(at): _spill(ways.position + at))
	ways.solved.connect(func():
		ways_gate.open()
		said.emit("The sap reaches the bell, and the roots let go of the gate."))
	_plain("S")
	_chime(layout.room_center("S") + Vector3(0, 0, 2.5), "roots")
	_chest(layout.room_center("S") + Vector3(-4.5, 0, 3.5), "chest")


## Sap on the floor: a rot pool for a while, and leeches out of it. They pay nothing, so nobody spills for the shards.
func _spill(at: Vector3) -> void:
	add_child(FloorHazard.toxic_pool(at, 2.6, 9.0, mode))
	spilled_leeches = spilled_leeches.filter(func(e): return is_instance_valid(e) and not e.is_dead())
	if spilled_leeches.size() + LEECHES > SPILL_MAX:
		return
	for i in LEECHES:
		var e := Enemy.new()
		e.overload = overload
		e.setup("Leechling", Difficulty.enemy_level(zone_min, zone_max, entry_level, mode) + Tuning.KB_FLOOR_LEVELS, Enums.Variant.NORMAL, 0, mode)
		e.reward_mult = 0.0
		if distortion:
			distortion.empower(e)
		add_child(e)
		WorldPos.place(e, at + Vector3(cos(i * 2.1), 0.1, sin(i * 2.1)) * 1.4)
		spilled_leeches.append(e)
		enemy_spawned.emit(e)


# --- The camera: a puzzle must be on the screen whole ---------------------------------------------------------------

## What to frame for someone standing at `p`: [centre, size] of the puzzle that is live there ([] none). The plot is framed a stretch at a time.
func puzzle_frame(p: Vector3) -> Array:
	var room := ""
	for ch in ["F", "R", "L"]:
		if _area(layout.room_rect(ch)).has_point(Vector2(p.x, p.z)):
			room = ch
	match room:
		"F":
			if flock.awake and not flock.done:
				return [flock.position, flock.half * 2.0]
		"R":
			if ways.awake and not ways.done:
				return [ways.position, layout.room_size("R")]
		"L":
			if not graves.done:
				var col := GraveLanterns.cell_at(p - graves.position).x
				var leg := 2 if col >= GraveLanterns.LAMP_COL[2] else (1 if col >= GraveLanterns.LAMP_COL[1] else 0)
				var a: float = GraveLanterns.LAMP_COL[leg] * GraveLanterns.SLAB
				var b: float = (GraveLanterns.LEGS[leg][1] + 1) * GraveLanterns.SLAB
				return [graves.position + Vector3((a + b) * 0.5, 0, 0), Vector2(b - a, GraveLanterns.ROWS * GraveLanterns.SLAB)]
	return []


func _process(delta: float) -> void:
	super._process(delta)
	var p := get_tree().get_first_node_in_group("players") as Node3D
	var f := puzzle_frame(p.global_position) if p != null else []
	if not f.is_empty():   # every frame: the yard's own "cleared" lets go of the picture just as the flock wakes
		get_tree().call_group("camera_rig", "frame_room", to_global(f[0]), f[1], room_frame)
	elif _framed:
		get_tree().call_group("camera_rig", "clear_frame")
	_framed = not f.is_empty()


func surface_at(p: Vector3) -> String:
	var s := super.surface_at(p)
	if s != "stone":
		return s
	var c := layout.cell_of(p)
	return "stone" if layout.is_room(c.x, c.y) else "dirt"


# --- Run ----------------------------------------------------------------------------------------------------------------

func is_blocked(cell: Vector2i) -> bool:
	match layout.at(cell.x, cell.y):
		"b": return not boss_gate.is_open
		"p": return not flock_gate.is_open
		"x": return not ways_gate.is_open
		"d": return not back_gate.is_open
		"Y", "Z":
			var w: BreakableWall = secret_walls.get(layout.at(cell.x, cell.y))
			return w == null or not w.is_broken
	return false


func _keep_clear() -> Array[Vector3]:
	var out := super._keep_clear()
	for n in [flock_gate, back_gate, ways_gate]:
		out.append(n.position)
	out.append(ways.position + Rootways.TAP)
	out.append(ways.position + Rootways.BELL)
	for x in 3:   # nothing in the fold
		out.append(flock.position + Vector3(-13.0 + 3.0 * x, 0, -4.0))
		out.append(flock.position + Vector3(-13.0 + 3.0 * x, 0, 4.0))
	return out


## The bot's way: a "do" step is a Callable(player) -> bool, true once done (tests/smoke_under.gd).
func route() -> Array:
	var herd := {"at": layout.room_center("F") + Vector3(4, 0, 0), "straight": true, "do": func(_p): return flock.done}
	flock.bot_wp = herd
	var out: Array = [
		{"at": shrine.position + Vector3(-2.5, 0, 0), "action": "shrine", "shrine": 0},
		{"at": secret_front("Y"), "action": "secret", "mark": "Y"},
		{"at": layout.room_center("N") + Vector3(-1.0, 0, 1.5), "action": "chests"},
		{"at": layout.room_center("H")},
		{"at": layout.room_center("F") + Vector3(4, 0, 0), "do": func(_p): return fold_room.is_cleared()},
		herd,
		{"at": chimes[0].position + Vector3(2.0, 0, 0), "do": func(p): return _bot_ring(p, 0)},
		{"at": layout.room_center("C") + Vector3(0.5, 0, 3.5), "action": "chests"},
		{"at": layout.room_center("H") + Vector3(12, 0, 2.5)},
	]
	for leg in GraveLanterns.LEGS.size():
		var lamp: Vector3 = graves.position + GraveLanterns.lamp_point(leg)
		out.append({"at": lamp + Vector3(0, 0, 1.6), "leg": true, "do": func(_p):
			if graves._run.is_empty() and graves.lamps[leg].burn < 0.05:
				graves.light(leg)
			return not graves._run.is_empty()})
		var way: Array = graves.paths[leg]
		var strip: float = graves.position.x + (GraveLanterns.LAMP_COL[leg] + 0.5) * GraveLanterns.SLAB
		out.append({"at": Vector3(strip, 0, graves.position.z + GraveLanterns.centre(way[0]).z), "straight": true})
		for c in way:
			out.append({"at": graves.position + GraveLanterns.centre(c), "straight": true})
		var last := GraveLanterns.centre(way[-1])
		out.append({"at": graves.position + last + Vector3(GraveLanterns.SLAB, 0, 0), "straight": true})
	out.append_array([
		{"at": chimes[1].position + Vector3(-2.0, 0, 0), "do": func(p): return _bot_ring(p, 1)},
		{"at": layout.room_center("D") + Vector3(-2.0, 0, 4.0), "action": "chests"},
		{"at": secret_front("Z"), "action": "secret", "mark": "Z"},
		{"at": layout.room_center("V") + Vector3(2.4, 0, 0), "action": "chests"},
		{"at": layout.center_v(layout.find("2")[0])},
		{"at": layout.room_center("H") + Vector3(2.5, 0, 14)},
		{"at": layout.center_v(layout.find("1")[0])},
		{"at": layout.room_center("R") + Vector3(6, 0, 4)},
		{"at": layout.room_center("R") + Vector3(6, 0, 4), "do": func(_p): return ways.awake},
	])
	for a in ways.answer:
		var s: RootStump = ways.stumps[a[0]]
		out.append({"at": ways.position + s.position + Vector3(0, 0, 1.5), "do": func(p):
			if s.turned != a[1]:
				s.interact(p)
			return s.turned == a[1]})
	out.append_array([
		{"at": ways.position + Rootways.TAP + Vector3(1.0, 0, 1.4), "do": func(p):
			if ways.sap.is_empty() and not ways.done:
				ways.tap.interact(p)
			return ways.done},
		{"at": chimes[2].position + Vector3(0, 0, -2.0), "do": func(p): return _bot_ring(p, 2)},
		{"at": layout.room_center("S") + Vector3(-2.0, 0, 2.0), "action": "chests"},
		{"at": layout.room_center("H")},
		{"at": shrine2.position + Vector3(-2.5, 0, 0), "action": "shrine", "shrine": 1},
		{"at": boss_centre() + Vector3(0, 0, 4), "action": "end"},
	])
	return out


func _bot_ring(p: PlayerController, i: int) -> bool:
	chimes[i].interact(p)
	return chimes[i].is_rung
