class_name Nadir
extends UnderFloor
## The Nadir, the underside of the Orrery Citadel (step 445, docs/PLAN-knellborn.md; Hard and up): the observatory below the observatory, where the void is
## under your feet and everything hangs. Map and checks: tools/nadir_map.py (its docstring is the key).
##   entrance -> shrine (Q) -> the star hall (H), a hub with four ways:
##     west    THE UNSEEN BRIDGE: the roost (W, a fight), then a void crossed on glass only an echo shows (UnseenBridge); chime C; secret Y -> N
##     east    THE THREE RINGS (O): a fight, then an orrery whose lenses must stand in line (ThreeRings); chime D behind it, secret Z -> V
##     south   THE ECLIPSE WALK (A): seventy metres in the shade of small moons (EclipseWalk); chime S, and a way back round by the rings
##     north   the great door (b, three chimes) -> shrine 2 (U) -> Vesper's hall (M)

const ID := &"nadir"
const NAME := "Nadir"
const KIND := "Vesper"
const MAP := [
	"################################################",
	"#########CCCC###################################",
	"#########CCCC###################################",
	"#########CCCC###################################",
	"#########....###################################",
	"#########ffff#######MMMMMM######################",
	"#########ffff#######MMMMMM######################",
	"#########ffff#######MMMMMM######################",
	"#########....#######MMMMMM######################",
	"#########ffff#######MMMMMM######################",
	"#########ffff#######MMMMMM######################",
	"#########ffff##########.########################",
	"#########....#########UUU#######################",
	"#########ffff#########UUU#########DDD#VVV#######",
	"#########ffff#########UUU#########DDDZVVV#######",
	"#########ffff##########.##########DDD#VVV#######",
	"#########....##########b###########r############",
	"###########.###########.########OOOOOOO#########",
	"########WWWWWWW####HHHHHHHHH####OOOOOOO#########",
	"####NNN#WWWWWWW####HHHHHHHHH####OOOOOOO#########",
	"####NNNYWWWWWWW..w.HHHHHHHHH.1.kOOOOOOO.dc..####",
	"####NNN#WWWWWWW####HHHHHHHHH####OOOOOOO####.####",
	"########WWWWWWW####HHHHHHHHH####OOOOOOO####2####",
	"###################HHHHHHHHH###############.####",
	"#######################c###################.####",
	"#######################.##################SSS###",
	"#######################..v.AAAAAAAAAAAAAA.SSS###",
	"#######################.###AAAAAAAAAAAAAA#SSS###",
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
const ROOM_CHARS := "QHWCODASUMNV"
const GAP_MARKS := "f"
const SECRETS := {"Y": "N", "Z": "V"}
const SECRET_MARKS := "YZ"
const URNS := {"N": [Vector3(-5.0, 0, -4.6), Vector3(-5.2, 0, -3.0), Vector3(1.0, 0, 5.2)], "V": [Vector3(4.6, 0, 4.6), Vector3(3.2, 0, 5.1)],
	"S": [Vector3(5.0, 0, 5.0), Vector3(3.4, 0, 5.4)]}
const HARD_EXTRAS := ["Skyrake", "Starmote", "Aurorawing", "Comet Toad"]
const DRESSING := {
	"floor": Color(0.27, 0.28, 0.37), "room_floor": Color(0.31, 0.32, 0.42),
	"wall": Color(0.27, 0.28, 0.37), "trim": Color(0.6, 0.48, 0.28),
	"moss": Color(0.5, 0.54, 0.62), "vein": Color(0.6, 0.8, 1.0),
	"floor_style": "nadir", "wall_style": 6,
	"water_deep": Color(0.02, 0.03, 0.08), "water_shallow": Color(0.05, 0.07, 0.15),
	"puddle": Color(0.08, 0.1, 0.18), "weed": Color(0.4, 0.44, 0.55),
	"coral": [Color(0.6, 0.65, 0.8)],
	"corner_props": ["nadir"],
	"room_light": Color(0.78, 0.86, 1.0), "room_light_energy": 1.5,
	"room_lights": {"Q": Color(1.0, 0.84, 0.6), "U": Color(1.0, 0.84, 0.6), "M": Color(0.8, 0.84, 1.0), "A": Color(1.0, 0.86, 0.66)},
	"bare_rooms": "MAO",
	"weed_share": 0.0, "weed_kind": "roots", "sconce_share": 0.0, "rubble_share": 0.0, "ruin_share": 0.0,
	"room_themes": {}, "signatures": {},
}

var bridge: UnseenBridge
var rings: ThreeRings
var rings_gate: PuzzleGate
var walk: EclipseWalk
var back_gate: PuzzleGate
var hall: AmbushRoom
var roost: AmbushRoom
var rings_room: AmbushRoom
var _framed := false


func _init() -> void:
	dungeon_id = ID
	dungeon_name = NAME
	zone_min = SkyreachField.CITADEL_BAND.x
	zone_max = SkyreachField.CITADEL_BAND.y
	entrance_z = BOTTOM_Z - 5.0
	secrets = SECRETS
	secret_marks = SECRET_MARKS
	gap_marks = GAP_MARKS
	secret_hint = "The scale on this wall skips a mark..."
	theme = DRESSING
	affinity = Tuning.AFFINITY_WEIGHTS.default
	hard_extras = HARD_EXTRAS
	urn_spots = URNS
	boss_title = "Vesper, the Folded Bell"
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
	hall = _hall("H", &"starhall", [
		[{"kind": "Skyrake", "count": 4}, {"kind": "Aurorawing", "count": 2}, {"kind": "Prism Sentry", "count": 1}, {"kind": "Starmote", "count": 3}],
		[{"kind": "Voidstalker", "count": 2, "style": "burrow"}, {"kind": "Comet Toad", "count": 1}, {"kind": "Skyrake", "count": 2}],
	], "Starshell Sentinel", [{"wave": 1, "down": 0.5, "style": "rise", "at": Vector3(-15, 0, 9), "entries": [{"kind": "Starmote", "count": 3}]}])
	roost = _hall("W", &"roost", [
		[{"kind": "Aurorawing", "count": 3}, {"kind": "Skyrake", "count": 3}],
		[{"kind": "Cloudmaw", "count": 1, "style": "burrow"}, {"kind": "Voidstalker", "count": 1, "style": "burrow"}, {"kind": "Skyrake", "count": 3}],
	], "Aurorawing")
	rings_room = _hall("O", &"rings", [
		[{"kind": "Prism Sentry", "count": 2}, {"kind": "Starmote", "count": 4}],
		[{"kind": "Zenith Marshal", "count": 1, "variant": Enums.Variant.NORMAL}, {"kind": "Starshell Sentinel", "count": 1}, {"kind": "Starmote", "count": 2}],
	], "Comet Toad")
	_path(&"path1", "1", [[{"kind": "Voidstalker", "count": 2, "style": "burrow"}, {"kind": "Starmote", "count": 4}]])
	_path(&"path2", "2", [[{"kind": "Skyrake", "count": 3}, {"kind": "Comet Toad", "count": 1}, {"kind": "Starmote", "count": 2}]])
	shrine = _shrine(layout.room_center("Q") + Vector3(4.5, 0, 0), &"shrine")
	_plain("Q")
	shrine2 = _shrine(layout.room_center("U") + Vector3(4.5, 0, 0), &"shrine2")
	_plain("U")
	_build_bridge()
	_build_rings()
	_build_walk()
	_plain("N")
	_chest(layout.room_center("N") + Vector3(-2.0, 0, 0), "hidden_chest")
	_plain("V")
	_chest(layout.room_center("V") + Vector3(4.0, 0, -2.0), "hidden_chest")
	_chest(layout.room_center("V") + Vector3(4.0, 0, 1.6), "chest")
	_boss_hall("M", KIND)
	for room in URNS:
		_urns(String(room))
	_seal_secrets()
	rooms = [hall, roost, rings_room, boss_room]
	var bb := layout.bounds().grow(90.0)
	var deep := MeshInstance3D.new()               # the starry deep under it all
	var plane := PlaneMesh.new()
	plane.size = bb.size
	deep.mesh = plane
	deep.material_override = SkyKit.material("void")
	deep.position = Vector3(bb.get_center().x, -40.0, bb.get_center().y)
	add_child(deep)
	dressing = DungeonDressing.build(self, layout, DRESSING, _keep_clear(), hash(ID) + int(mode))
	NadirDressing.build(self, layout, _keep_clear(), hash(ID) + 1)


# --- Hazards: the Citadel's Sun, Moon and Star sets, together from the start ------------------------------------------------

func _build_hazards() -> void:
	var i := 0
	for cell in layout.find("k"):
		_star(StarHazard.star(layout.center_v(cell), i * 1.7, mode))
		i += 1
	for cell in layout.find("v"):
		_sun(SunHazard.flare(layout.center_v(cell), i * 0.9, mode))
		i += 1
	for cell in layout.find("w"):
		_moon(MoonHazard.well(layout.center_v(cell), 0.0, mode))
	for cell in layout.find("c"):
		var at := layout.center_v(cell)
		var ns := layout.is_floor(cell.x, cell.y - 1) or layout.is_floor(cell.x, cell.y + 1)
		var off := Vector3(2.3, 0, 0) if ns else Vector3(0, 0, 2.3)
		_star(StarHazard.lines([at - off, at + off], true, false, i * 1.3, mode))
		i += 1
	var hc := layout.room_center("H")
	_moon(MoonHazard.well(hc + Vector3(-13, 0, -8), 1.1, mode))
	_moon(MoonHazard.tide(hc + Vector3(13, 0, 8), 2.6, mode))
	_sun(SunHazard.flare(hc + Vector3(13, 0, -8), 0.7, mode))
	_star(StarHazard.star(hc + Vector3(-11, 0, 7.5), 3.1, mode))


# --- The three puzzles --------------------------------------------------------------------------------------------------

func _puzzle_gate(ch: String, gate_name: String, hint: String) -> PuzzleGate:
	var g := PuzzleGate.new()
	g.width = 5.2
	g.key_name = gate_name
	g.hint = hint
	_place_across(g, layout.find(ch)[0])
	add_child(g)
	return g


func _build_bridge() -> void:
	bridge = UnseenBridge.new()
	bridge.mode = mode
	bridge.paths = UnseenBridge.compose(rng)
	var cells := layout.find("f")
	var south: Vector2i = cells[-1]                # the void's south-east cell; it is four wide
	bridge.position = layout.center_v(south) + Vector3(-1.5 * TileLayout.CELL, 0, TileLayout.CELL * 0.5)
	add_child(bridge)
	bridge.said.connect(func(t): said.emit(t))
	_map_rect(bridge.position + Vector3(0, 0, -UnseenBridge.LEG_LENGTH * 1.5 + UnseenBridge.LEDGE * 0.5),
		Vector2(UnseenBridge.COLS * UnseenBridge.SLAB, UnseenBridge.LEG_LENGTH * 3.0 - UnseenBridge.LEDGE), "cloudgap")
	_plain("C")
	_chime(layout.room_center("C") + Vector3(-3.0, 0, 1.0), "bridge", func(): bridge.open_all())
	_chest(layout.room_center("C") + Vector3(4.5, 0, -3.5), "chest")


func _build_rings() -> void:
	rings_gate = _puzzle_gate("r", "Star gate", "Shut. It wants the star-lamp's light.")
	rings = ThreeRings.new()
	rings.mode = mode
	rings.board = ThreeRings.compose(rng)
	rings.position = layout.room_center("O")
	add_child(rings)
	rings.said.connect(func(t): said.emit(t))
	rings_room.cleared.connect(func(_r): rings.wake())
	rings.solved.connect(func():
		rings_gate.open()
		said.emit("The light runs clean through. The star gate is open."))
	_plain("D")
	_chime(layout.room_center("D") + Vector3(2.5, 0, -4.0), "rings")
	_chest(layout.room_center("D") + Vector3(-4.0, 0, -4.6), "chest")


func _build_walk() -> void:
	back_gate = _puzzle_gate("d", "Service gate", "Barred from the other side.")
	walk = EclipseWalk.new()
	walk.mode = mode
	walk.position = layout.room_center("A")
	add_child(walk)
	_plain("A")
	_plain("S")
	_chime(layout.room_center("S") + Vector3(3.0, 0, 0), "walk", func():
		walk.stop()
		back_gate.open())
	_chest(layout.room_center("S") + Vector3(-4.6, 0, 5.0), "chest")


# --- The camera: a puzzle must be on the screen whole ---------------------------------------------------------------

## What to frame for someone standing at `p`: [centre, size] of the puzzle that is live there ([] none). The walk and the bridge go a stretch at a time.
func puzzle_frame(p: Vector3) -> Array:
	var at := Vector2(p.x, p.z)
	if rings.awake and not rings.done and _area(layout.room_rect("O")).has_point(at):
		return [rings.position, Vector2(layout.room_size("O").x, 30.0)]
	var b := p - bridge.position
	if not bridge.done and absf(b.x) < 10.0 and b.z < UnseenBridge.LEDGE and b.z > -UnseenBridge.LEG_LENGTH * 3.0:
		var leg := clampi(floori((UnseenBridge.LEDGE * 0.5 - b.z) / UnseenBridge.LEG_LENGTH), 0, 2)
		return [bridge.position + Vector3(0, 0, -leg * UnseenBridge.LEG_LENGTH - UnseenBridge.LEG_LENGTH * 0.5 + UnseenBridge.LEDGE), Vector2(22, 24)]
	if not walk.stopped and _area(layout.room_rect("A")).has_point(at):
		var u := EclipseWalk.u_of(p - walk.position)
		var mid := 14.0 if u < 26.5 else (38.0 if u < 49.5 else 59.0)
		return [walk.position + EclipseWalk.at_u(mid), Vector2(24, 10)]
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


# --- Run ----------------------------------------------------------------------------------------------------------------

func is_blocked(cell: Vector2i) -> bool:
	match layout.at(cell.x, cell.y):
		"b": return not boss_gate.is_open
		"f": return true                            # never by the grid: slab by slab
		"r": return not rings_gate.is_open
		"d": return not back_gate.is_open
		"Y", "Z":
			var w: BreakableWall = secret_walls.get(layout.at(cell.x, cell.y))
			return w == null or not w.is_broken
	return false


func _keep_clear() -> Array[Vector3]:
	var out := super._keep_clear()
	for n in [rings_gate, back_gate, rings] + suns + moons + stars:
		out.append(n.position)
	for b in bridge.bells:
		out.append(bridge.position + b.position)
	return out


## The bot's way: a "do" step is a Callable(player) -> bool, true once done (tests/smoke_under.gd).
func route() -> Array:
	var out: Array = [
		{"at": shrine.position + Vector3(-2.5, 0, 0), "action": "shrine", "shrine": 0},
		{"at": layout.room_center("H")},
		{"at": layout.room_center("W"), "do": func(_p): return roost.is_cleared()},
		{"at": secret_front("Y"), "action": "secret", "mark": "Y"},
		{"at": layout.room_center("N") + Vector3(-1.0, 0, 1.5), "action": "chests"},
		{"at": layout.room_center("W") + Vector3(0, 0, -8.0)},
		{"at": bridge.position + UnseenBridge.ledge(0)},
	]
	var over: Array = []
	for leg in UnseenBridge.LEGS:
		out.append({"at": bridge.position + bridge.bells[leg].position + Vector3(-1.4, 0, 0), "straight": true, "do": func(p):
			if p.global_position.distance_to(to_global(bridge.position + bridge.bells[leg].position)) > 1.9:
				return false
			bridge.bells[leg].interact(p)
			return true})
		over.append(bridge.position + Vector3(UnseenBridge.centre(leg, bridge.paths[leg][0]).x, 0, UnseenBridge.ledge(leg).z))
		out.append({"at": over[-1], "straight": true})
		for c in bridge.paths[leg]:
			over.append(bridge.position + UnseenBridge.centre(leg, c))
			out.append({"at": over[-1], "straight": true})
		over.append(bridge.position + Vector3(over[-1].x - bridge.position.x, 0, UnseenBridge.ledge(leg + 1).z))
		out.append({"at": over[-1], "straight": true})
	out.append_array([
		{"at": chimes[0].position + Vector3(2.0, 0, 0), "do": func(p): return _bot_ring(p, 0)},
		{"at": layout.room_center("C") + Vector3(3.0, 0, -2.0), "action": "chests"},
	])
	over.reverse()
	out.append({"at": over[0]})
	for at in over:                                 # back over the glass, lit now
		out.append({"at": at, "straight": true})
	out.append_array([
		{"at": layout.room_center("H")},
		{"at": layout.center_v(layout.find("1")[0])},
		{"at": rings.position + Vector3(-3, 0, 5), "do": func(_p): return rings.awake},
	])
	for i in 3:
		out.append({"at": rings.position + ThreeRings.LEVERS[i] + Vector3(0, 0, 1.2), "do": func(p):
			if not rings.done and rings.board.answer[i] > 0:
				rings.levers[i].interact(p)
			return rings.done or rings.board.answer[i] == 0})
	out.append_array([
		{"at": rings.position + Vector3(2, 0, 6), "do": func(_p): return rings.done},
		{"at": chimes[1].position + Vector3(-2.0, 0, 0), "do": func(p): return _bot_ring(p, 1)},
		{"at": layout.room_center("D") + Vector3(-2.0, 0, -3.0), "action": "chests"},
		{"at": secret_front("Z"), "action": "secret", "mark": "Z"},
		{"at": layout.room_center("V") + Vector3(2.4, 0, 0), "action": "chests"},
		{"at": layout.room_center("H")},
		{"at": layout.center_v(layout.find("v")[0])},
	])
	# From point to point in the shade: wait on each until the next is covered.
	var way := EclipseWalk.stations()
	for i in way.size():
		var here: Vector3 = walk.position + way[i]
		var next: Vector3 = way[mini(i + 1, way.size() - 1)]
		out.append({"at": here, "straight": true, "do": func(p):
			return p.global_position.distance_to(to_global(here)) < 0.5 and (walk.stopped or EclipseWalk.shaded(next, walk.clock + 0.2))})
	out.append_array([
		{"at": chimes[2].position + Vector3(-2.0, 0, 0), "do": func(p): return _bot_ring(p, 2)},
		{"at": layout.room_center("S") + Vector3(-3.0, 0, 3.0), "action": "chests"},
		{"at": layout.center_v(layout.find("2")[0])},
		{"at": layout.room_center("H")},
		{"at": shrine2.position + Vector3(-2.5, 0, 0), "action": "shrine", "shrine": 1},
		{"at": boss_centre() + Vector3(0, 0, 4), "action": "end"},
	])
	return out


func _bot_ring(p: PlayerController, i: int) -> bool:
	chimes[i].interact(p)
	return chimes[i].is_rung
