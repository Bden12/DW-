class_name StarfallSanctum
extends DungeonBase
## Region 4's Starfall Sanctum (docs/PLAN-region4.md row R4-19, step 324): the Star set's dungeon, a ~15-20 min
## small dungeon with the Astrarch's arena at its end (the arena is EMPTY until R4-20 adds the fight).
## Text map and checks: tools/starfall_map.py (its docstring is the key); unit test tests/unit/test_starfall_sanctum.gd.
##   entrance (two falling stars alone) -> hall A (a star in the fight) -> shrine 1 (Q); secret Y: nook N
##   A north (two constellation lines alone) -> the hex room B: stars and lines together; secret Z: vault V
##   B west: the event alcove (e); B east: THORNGLASS (the Sunlens burns it: the dungeon's tool, needed to go on)
##   the crater corridor: four islets split by three cloud gaps; the ONLY anchors there are the craters of
##     falling stars (6 s each), so you hook between where stars just fell (the twist)
##   north: stars and lines together -> K, the constellation board room (hook the nodes in the mural's order)
##   the board opens the gate (b) -> shrine 2 (U) -> the arena (M): a star-map floor with six star nodes.

const ID := SkyreachField.STARFALL_ID
const NAME := "Starfall Sanctum"
const ENTRANCE_Z := 13.0
const MAP := [
	"##################################################",
	"##############MMMMMMMMM###########################",
	"##############MMMMMMMMM###########################",
	"##############MMMMMMMMM###########################",
	"##############MMMMMMMMM##############KKKKKKKKK####",
	"##############MMMMMMMMM###UUU########KKKKKKKKK####",
	"##############MMMMMMMMM...UUU......b.KKKKKKKKK####",
	"##############MMMMMMMMM###UUU########KKKKKKKKK####",
	"##############MMMMMMMMM##############KKKKKKKKK####",
	"##########################################.#######",
	"##########################################.#######",
	"#################VVV######################c#######",
	"#################VVV######################.#######",
	"#################VVV######################.#######",
	"##################Z#######################s#######",
	"##############BBBBBBBBB###################.#######",
	"######...#####BBBBBBBBB###...gg...gg...gg...######",
	"######.e......BBBBBBBBB.t....gg...gg...gg...######",
	"######...#####BBBBBBBBB###...gg...gg...gg...######",
	"##############BBBBBBBBB###########################",
	"##############BBBBBBBBB###########################",
	"##################.###############################",
	"##################c###############################",
	"##################.###############################",
	"##################c###############################",
	"##################.###############################",
	"##############AAAAAAAAA###########################",
	"##########NNN#AAAAAAAAA###QQQ#####################",
	"##########NNNYAAAAAAAAA...QQQ#####################",
	"##########NNN#AAAAAAAAA###QQQ#####################",
	"##############AAAAAAAAA###########################",
	"##################.###############################",
	"##################s###############################",
	"##################.###############################",
	"##################s###############################",
	"##################.###############################",
	"##################.###############################",
	"##################E###############################",
]
const ORIGIN_COL := 18
const BOTTOM_Z := 10.0
const ROOM_CHARS := "ABKQUMNV"
## Secret passage -> the room it hides: the nook by the hall (urns and a chest), the vault above the hex room (two
## constellation lines guard its chest).
const SECRETS := {"Y": "N", "Z": "V"}
const SECRET_MARKS := "YZ"
const URNS := {"N": [Vector3(-4.0, 0, -4.0), Vector3(4.0, 0, -4.0), Vector3(0, 0, 5.0)]}
const HARD_EXTRAS := ["Starmote", "Skyrake", "Aurorawing", "Cloudmaw"]
## The crater corridor, as map cells (col, row): the four islets (west to east) and the star on each later islet.
const ISLET_COLS := [Vector2i(26, 28), Vector2i(31, 33), Vector2i(36, 38), Vector2i(41, 43)]
const CRATER_ROW := 17
## Seconds into each crater star's cycle: a different crater is open at any moment (an open crater lasts 6 s of 9.7).
const CRATER_OFFSETS := [0.0, 3.2, 6.4]
## The constellation board: five nodes (K centre offsets, y is the anchor's height) and the order the mural shows
## (indices into them; the board numbers them 1-5). Every node is within a hook of a floor spot.
const BOARD_NODES := [Vector3(-11, 2.6, -4), Vector3(-5.5, 3.0, 4), Vector3(0, 2.8, -5), Vector3(5.5, 3.0, 4), Vector3(11, 2.6, -4)]
const BOARD_ORDER := [2, 0, 3, 1, 4]
## The arena (R4-20 builds the fight on these): six star nodes round the middle, joined as a constellation.
const ARENA_RADIUS := 13.0
const ARENA_PAIRS := [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 0], [0, 3]]
const DRESSING := {
	"floor": Color(0.64, 0.64, 0.62), "room_floor": Color(0.76, 0.75, 0.7),
	"wall": Color(0.58, 0.6, 0.66), "trim": Color(0.8, 0.79, 0.74),
	"moss": Color(0.78, 0.76, 0.66), "vein": Color(1.0, 0.74, 0.28),
	"water_deep": Color(0.45, 0.55, 0.7), "water_shallow": Color(0.7, 0.78, 0.9),
	"puddle": Color(0.55, 0.65, 0.8), "weed": Color(0.78, 0.76, 0.66),
	"coral": [Color(0.93, 0.88, 0.7), Color(0.8, 0.85, 0.95), Color(1.0, 0.9, 0.6), Color(0.75, 0.8, 0.9)],
	"corner_props": ["crystals", "column", "rubble", "crystals"],
	"room_light": Color(0.85, 0.9, 1.0), "room_light_energy": 1.1,
	"room_lights": {"Q": Color(1.0, 0.85, 0.6), "U": Color(1.0, 0.85, 0.6), "M": Color(0.7, 0.8, 1.0)},
	"bare_rooms": "M",
	"weed_share": 0.08, "sconce_share": 0.14, "rubble_share": 0.05, "ruin_share": 0.0,
	"room_themes": {}, "signatures": {},
}

var puzzle_store := {}
var thorn: Thornglass
var board: ConstellationBoard
var board_gate: PuzzleGate
## The crater corridor's three stars (west to east) and the cloud gaps between the islets.
var crater_stars: Array[StarHazard] = []
var gaps: Array[StarHazard] = []
var arena_nodes: Array[Node3D] = []
var arena_lines: Array[MeshInstance3D] = []   # one per ARENA_PAIRS entry, redrawn when the Astrarch turns the nodes
var astrarch_room: AmbushRoom   # step 331 (R4-20): the Astrarch's arena (M)
var hall_room: AmbushRoom
var hex_room: AmbushRoom
var board_room: AmbushRoom
var path_trigger: AmbushRoom
var vault_chest: Chest
var nook_chest: Chest


func _init() -> void:
	dungeon_id = ID
	dungeon_name = NAME
	zone_min = SkyreachField.STARFALL_BAND.x
	zone_max = SkyreachField.STARFALL_BAND.y
	entrance_z = ENTRANCE_Z
	secrets = SECRETS
	secret_marks = SECRET_MARKS
	gap_marks = "g"
	secret_hint = "The starlit stone here sounds hollow..."
	theme = DRESSING
	affinity = Tuning.AFFINITY_WEIGHTS.default
	hard_extras = HARD_EXTRAS
	urn_spots = URNS
	key_line = ""
	boss_title = "The Astrarch"
	room_frame = Tuning.CAMERA_ROOM_FRAME_HOLLOW
	event_set = "aetherworks"   # stand-in recipes until region 4's own set (as the region's recipes)


static func make_layout(_p_mode: Enums.Mode) -> TileLayout:
	var l := TileLayout.new(MAP, ORIGIN_COL, BOTTOM_Z, ROOM_CHARS)
	l.open_south = ""   # a place of its own: the way out is a door in the walled mouth
	return l


func _build() -> void:
	if run == null:
		run = DungeonRun.new(ID, mode)
	layout = make_layout(mode)
	_build_geometry()
	exit_door = DungeonDoor.new()
	exit_door.action_text = "leave %s" % NAME
	exit_door.title = "Way out"
	exit_door.frame_color = DRESSING.trim
	exit_door.glow_color = Color(0.7, 0.88, 1.0)
	exit_door.height = 3.6
	exit_door.depth = 2.4
	exit_door.position = entrance_point() + Vector3(0, 0, 0.4)
	exit_door.rotation.y = PI
	add_child(exit_door)
	exit_door.used.connect(func(p): exit_requested.emit(p))
	_build_hazards()
	SkyMurals.place_in(self, SkyMurals.for_dungeon(ID))   # step 346: the star murals
	# Waves within the 11-point Normal budget (Encounter.cost_of: Starmote and Skyrake 0.5, Cloudmaw 1, Aurorawing and
	# Prism Sentry 1.5, Comet Toad and Starshell Sentinel 2, Zenith Marshal 3); every kind of the region the sanctum
	# knows is cast somewhere.
	hall_room = _ambush("A", &"hall", [
		[{"kind": "Starmote", "count": 4}, {"kind": "Comet Toad", "count": 1}, {"kind": "Aurorawing", "count": 1}],
		[{"kind": "Skyrake", "count": 5}, {"kind": "Cloudmaw", "count": 2, "style": "rise"}, {"kind": "Starstag", "count": 1}],
	], "room", [{"wave": 1, "down": 0.5, "style": "swarm", "at": Vector3(-14, 0, 6),
		"entries": [{"kind": "Starmote", "count": 3}]}])
	shrine = _shrine(layout.room_center("Q"), &"shrine")
	_plain("Q")
	hex_room = _ambush("B", &"hex", [
		[{"kind": "Starshell Sentinel", "count": 1}, {"kind": "Aurorawing", "count": 2}, {"kind": "Starmote", "count": 4}],
		[{"kind": "Comet Toad", "count": 1}, {"kind": "Voidstalker", "count": 2, "style": "burrow"}, {"kind": "Skyrake", "count": 4}],
	])
	board_room = _ambush("K", &"board", [
		[{"kind": "Prism Sentry", "count": 2}, {"kind": "Zenith Marshal", "count": 1, "variant": Enums.Variant.NORMAL},
			{"kind": "Starmote", "count": 3}],
	])
	path_trigger = _trigger(&"path1", Vector2i(24, 28), [[{"kind": "Skyrake", "count": 4}, {"kind": "Aurorawing", "count": 1},
		{"kind": "Cloudmaw", "count": 1, "style": "rise"}]])
	triggers.append(path_trigger)
	shrine2 = _shrine(layout.room_center("U"), &"shrine2")
	_plain("U")
	_build_puzzles()
	_build_secret_content()
	_build_arena()
	_urns("N")
	_seal_secrets()
	rooms = [hall_room, hex_room, board_room, astrarch_room]
	_cloud_sea()
	dressing = DungeonDressing.build(self, layout, DRESSING, _keep_clear(), hash(ID) + int(mode))
	_sky_props()


# --- Hazards (GDD 14, Star set): each taught alone, then combined -----------------------------------------------

## A star on every `s`, lines across every `c`, a cloud gap on every `g` block; the hex room's and the hall's own.
func _build_hazards() -> void:
	var i := 0
	for cell in layout.find("s"):
		_star(StarHazard.star(layout.center_v(cell), i * 4.85, mode))
		i += 1
	for cell in layout.find("c"):
		var at := layout.center_v(cell)
		var half := TileLayout.CELL * 0.5 - 0.3
		_star(StarHazard.lines([at + Vector3(-half, 0, 0), at + Vector3(half, 0, 0)], true, false, i * 1.7, mode))
		i += 1
	# The hall: one star in the fight (taught alone first, now with enemies about).
	var ac := layout.room_center("A")
	_star(StarHazard.star(ac + Vector3(10, 0, 4), 1.5, mode))
	# The hex room: stars and a constellation together (combined). Lines stay low, so the room can always be crossed.
	var bc := layout.room_center("B")
	for off in [Vector3(-12, 0, -7), Vector3(12, 0, 7), Vector3(0, 0, 0)]:
		_star(StarHazard.star(bc + off, i * 2.1, mode))
		i += 1
	_star(StarHazard.lines([bc + Vector3(-15, 0, 8), bc + Vector3(-4, 0, 6), bc + Vector3(7, 0, 9), bc + Vector3(16, 0, 6)],
		true, false, 0.8, mode))
	# The crater corridor: three stars, one on each later islet's near cell, the only anchors there.
	for k in 3:
		var isl: Vector2i = ISLET_COLS[k + 1]
		var st := _star(StarHazard.star(layout.center(isl.x, CRATER_ROW), CRATER_OFFSETS[k], mode))
		st.tag = StringName("crater%d" % (k + 1))
		crater_stars.append(st)
	# Cloud gaps: no floor, a fall returns you to the last safe ground (8% max HP, plan D10).
	for k in 3:
		var a: Vector2i = ISLET_COLS[k]
		var b: Vector2i = ISLET_COLS[k + 1]
		var mid_x := (layout.center(a.y, CRATER_ROW).x + layout.center(b.x, CRATER_ROW).x) * 0.5
		var gap_w := (layout.center(b.x, CRATER_ROW).x - layout.center(a.y, CRATER_ROW).x) - TileLayout.CELL
		var gp := _star(StarHazard.gap(Vector3(mid_x, 0, layout.center(a.y, CRATER_ROW).z), Vector2(gap_w, TileLayout.CELL * 3.0)))
		gaps.append(gp)
	# The board room: the stars and lines of the corridor that leads in (the `s` and `c` above) and one star by the gate.
	var kc := layout.room_center("K")
	_star(StarHazard.star(kc + Vector3(-16, 0, 6), 2.4, mode))


# --- Puzzles: the thornglass (the Sunlens), the constellation board ---------------------------------------------

func _persist(piece: Node, id: StringName) -> void:
	piece.save_id = id
	piece.save_key = PuzzleSave.key(ID, id)
	piece.store = puzzle_store


func _build_puzzles() -> void:
	# The thornglass across the corridor east of the hex room: only the Sunlens burns it (the tool this sanctum needs).
	thorn = Thornglass.new()
	thorn.size = Vector3(TileLayout.CELL + 0.2, LevelGeometry.WALL_HEIGHT, 0.8)
	_place_across(thorn, layout.find("t")[0])
	_persist(thorn, &"thornglass")
	add_child(thorn)
	thorn.burned.connect(func(w): run.add_key(StringName(w.save_key)))
	# The board's gate, then the board in K: hook the nodes in the order its mural shows.
	board_gate = PuzzleGate.new()
	board_gate.width = 5.2
	board_gate.key_name = "Starlit gate"
	board_gate.hint = "Barred. The constellation on the wall opens it."
	_place_across(board_gate, layout.find("b")[0])
	add_child(board_gate)
	board = ConstellationBoard.new()
	board.position = layout.room_center("K")
	var pts: Array[Vector3] = []
	for p in BOARD_NODES:
		pts.append(p)
	board.node_points = pts
	var ord: Array[int] = []
	for o in BOARD_ORDER:
		ord.append(o)
	board.order = ord
	board.opens = [board_gate]
	board.mural_at = Vector3(0, 3.4, -layout.room_size("K").y * 0.5 + 1.0)
	_persist(board, &"board")
	add_child(board)
	board.solved.connect(func(b): run.add_key(StringName(b.save_key)))


## After GateReturn.apply_run: what the saved run had solved comes back, silently.
func restore_run() -> void:
	for k in run.keys:
		if String(k).begins_with(String(ID) + "/"):
			puzzle_store[String(k)] = true
	thorn.apply_solved()
	board.apply_solved()


# --- Secrets ----------------------------------------------------------------------------------------

func _build_secret_content() -> void:
	# Y: the nook by the hall (its urns are all real).
	_plain("N")
	nook_chest = _chest(layout.room_center("N") + Vector3(0, 0, 0.5), "hidden_chest")
	# Z: the vault: two low constellation lines out of step guard its chest (a hazard run, jumpable).
	_plain("V")
	var vc := layout.room_center("V")
	_star(StarHazard.lines([vc + Vector3(-6.5, 0, 3.0), vc + Vector3(6.5, 0, 3.0)], true, false, 0.0, mode))
	_star(StarHazard.lines([vc + Vector3(-6.5, 0, -1.0), vc + Vector3(6.5, 0, -1.0)], true, false, 2.9, mode))
	vault_chest = _chest(vc + Vector3(0, 0, -5.4), "hidden_chest")


# --- The arena (R4-20 builds the Astrarch's fight on it) ------------------------------------------------------

## Where the six star nodes sit, round `centre` (arena centre): the first points north, then clockwise.
static func arena_node_points(centre: Vector3, turn: float = 0.0) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k in 6:
		var a := -PI * 0.5 + TAU * k / 6.0 + turn
		out.append(centre + Vector3(cos(a), 0, sin(a)) * ARENA_RADIUS)
	return out


func _build_arena() -> void:
	var c := layout.room_center("M")
	# The Astrarch (step 331, R4-20; GDD 18), alone in the arena (a placed NORMAL entry: no padding adds). Built without moving the
	# dungeon's random stream (an ambush draws a seed), as the Crucible's boss room.
	var rng_state := rng.state
	astrarch_room = _ambush("M", &"boss", [
		[{"kind": "Astrarch", "count": 1, "at": Astrarch.START, "variant": Enums.Variant.NORMAL}],
	], "boss")
	rng.state = rng_state
	astrarch_room.level_bonus = 3
	var pts := arena_node_points(c)
	var glyph := SkyKit.material("glyph")
	for pr in ARENA_PAIRS:
		var a: Vector3 = pts[pr[0]]
		var b: Vector3 = pts[pr[1]]
		var line := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.35, 0.04, a.distance_to(b))
		line.mesh = bm
		line.material_override = glyph
		line.position = (a + b) * 0.5 + Vector3(0, 0.03, 0)
		add_child(line)
		line.look_at_from_position(line.position, b + Vector3(0, 0.03, 0), Vector3.UP)
		arena_lines.append(line)
	for p in pts:
		var n := Node3D.new()
		n.position = p
		var disc := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.5
		cm.bottom_radius = 1.5
		cm.height = 0.06
		disc.mesh = cm
		disc.material_override = glyph
		disc.position.y = 0.04
		n.add_child(disc)
		add_child(n)
		arena_nodes.append(n)


## The Astrarch turns the nodes round the rim (phase 2): the discs and the glyph lines follow.
func set_arena_angle(turn: float) -> void:
	var c := layout.room_center("M")
	var pts := arena_node_points(c, turn)
	for i in mini(pts.size(), arena_nodes.size()):
		arena_nodes[i].position = pts[i]
	for k in mini(ARENA_PAIRS.size(), arena_lines.size()):
		var a: Vector3 = pts[ARENA_PAIRS[k][0]]
		var b: Vector3 = pts[ARENA_PAIRS[k][1]]
		var line := arena_lines[k]
		(line.mesh as BoxMesh).size = Vector3(0.35, 0.04, a.distance_to(b))
		line.look_at_from_position((a + b) * 0.5 + Vector3(0, 0.03, 0), b + Vector3(0, 0.03, 0), Vector3.UP)


## The return portal waits in the arena for the Astrarch's fall (R4-20 calls it).
func open_portal() -> ReturnPortal:
	portal = ReturnPortal.new()
	portal.position = layout.room_center("M") + Vector3(0, 0, 15.0)
	add_child(portal)
	portal.used.connect(func(p): portal_used.emit(p))
	return portal


func in_boss_arena(p: Vector3) -> bool:
	return layout.room_rect("M").has_point(layout.cell_of(p))


# --- Look ----------------------------------------------------------------------------------------------

## The cloud sea under the whole sanctum (the gaps show it) in place of the Spire's water.
func _cloud_sea() -> void:
	var bb := layout.bounds().grow(120.0)
	var m := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = bb.size
	m.mesh = plane
	m.material_override = SkyKit.material("void")   # the starry deep (step 349)
	m.position = Vector3(bb.get_center().x, -40.0, bb.get_center().y)
	add_child(m)


## Sky-kit pieces (R4-05): gold-seamed crystal clusters in the rooms' corners, cloud banks under the gaps.
func _sky_props() -> void:
	if not SkyKit.has(&"vein_crystal"):
		return
	var keep := _keep_clear()
	for ch in ["A", "B", "K", "M"]:
		var c := layout.room_center(ch)
		var half := Vector2(layout.room_size(ch)) * 0.5 - Vector2(2.2, 2.2)
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				var at := c + Vector3(half.x * sx, 0, half.y * sz)
				if _near_any(at, keep, 3.0):
					continue
				var mi := MeshInstance3D.new()
				mi.mesh = SkyKit.mesh(&"vein_crystal")
				mi.position = at
				mi.rotation.y = float(sx * 2 + sz) * 0.9
				add_child(mi)
	if SkyKit.has(&"cloud_bank"):
		for gp in gaps:
			var mi := MeshInstance3D.new()
			mi.mesh = SkyKit.mesh(&"cloud_bank")
			mi.position = gp.position + Vector3(0, -3.5, 0)
			mi.scale = Vector3(gp.size.x * 0.12, 1.0, gp.size.y * 0.12)
			add_child(mi)


func _near_any(p: Vector3, pts: Array[Vector3], r: float) -> bool:
	for q in pts:
		if Vector2(p.x - q.x, p.z - q.z).length() < r:
			return true
	return false


func _keep_clear() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for h in stars:
		out.append(h.position)
	var nodes: Array = [shrine, shrine2, thorn, board_gate, board, exit_door]
	nodes.append_array(chests + secret_walls.values() + urns + triggers)
	for n in nodes:
		if is_instance_valid(n):
			out.append(n.position)
	for r in rooms:
		out.append_array(r.emergence_spots())
	for cell in layout.find("e"):
		out.append(layout.center_v(cell))
	for p in arena_nodes:
		out.append(p.position)
	return out


# --- Run --------------------------------------------------------------------------------------------

func is_blocked(cell: Vector2i) -> bool:
	var ch := layout.at(cell.x, cell.y)
	match ch:
		"g": return true   # a cloud gap: the hook crosses it
		"t": return thorn != null and not thorn.is_burned
		"b": return board_gate != null and not board_gate.is_open
		"?": return sealed_blocked(cell)
	if secrets.has(ch):
		var w: BreakableWall = secret_walls.get(ch)
		return w == null or not w.is_broken
	return false


## Where a knock-out sends you: the last shrine you rested at (the entrance's door before the first).
func checkpoint_position() -> Vector3:
	var s := shrine
	if run and run.checkpoint == &"shrine2":
		s = shrine2
	return s.position + Vector3(-2.5, 0.1, 0)


## The floor spot at the far (east) edge of islet `k`, where you stand to hook the next crater.
func islet_edge(k: int) -> Vector3:
	var isl: Vector2i = ISLET_COLS[k]
	return layout.center(isl.y, CRATER_ROW) + Vector3(2.0, 0, 0)


## Where the bot stands to burn the thornglass: the corridor cell west of it, facing east.
func lens_front() -> Vector3:
	return layout.center_v(layout.find("t")[0]) + Vector3(-TileLayout.CELL, 0, 0)


## Where the bot (and a curious player) should go, in order: the nook, the hall, shrine 1, the lines, the hex room, its
## vault, the thornglass (Sunlens), the crater corridor (three hooks), the board room, the board (five hooks), the gate,
## shrine 2, the arena.
func route() -> Array:
	var out: Array = [
		{"at": layout.room_center("A")},
		{"at": secret_front("Y"), "action": "secret", "mark": "Y"},
		{"at": layout.room_center("N"), "action": "chests"},
		{"at": layout.room_center("N") + Vector3(0, 0, -3.5), "action": "urns"},
		{"at": shrine.position + Vector3(-2.5, 0, 0), "action": "shrine", "shrine": 0},
		{"at": layout.room_center("B")},
		{"at": secret_front("Z"), "action": "secret", "mark": "Z"},
		{"at": layout.room_center("V") + Vector3(0, 0, 2.0)},
		{"at": layout.room_center("V") + Vector3(0, 0, -3.0), "action": "chests"},
		{"at": layout.room_center("B") + Vector3(8, 0, 0)},
		{"at": lens_front(), "action": "lens"},
		{"at": layout.center(ISLET_COLS[0].y, CRATER_ROW) + Vector3(2.0, 0, 0)},
	]
	for k in 3:
		var st: StarHazard = crater_stars[k]
		out.append({"at": islet_edge(k), "action": "hook", "anchor": st.anchor, "to": st.position})
		out.append({"at": islet_edge(k + 1)})
	out.append({"at": layout.center(42, 13)})
	out.append({"at": layout.room_center("K") + Vector3(0, 0, 8.0)})
	# The board: each hook from a spot within reach, dropping beneath its node.
	var kc := layout.room_center("K")
	for i in BOARD_ORDER:
		var n: Vector3 = BOARD_NODES[i]
		out.append({"at": kc + Vector3(n.x * 0.5, 0, 5.0), "action": "hook", "anchor": board.anchors[i],
			"to": kc + Vector3(n.x, 0, n.z), "board": true})
	out.append_array([
		{"at": layout.center_v(layout.find("b")[0]) + Vector3(5.0, 0, 0), "action": "gate"},
		{"at": shrine2.position + Vector3(2.5, 0, 0), "action": "shrine", "shrine": 1},
		{"at": layout.room_center("M"), "action": "end"},
	])
	return out
