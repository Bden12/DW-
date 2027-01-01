class_name AetherworksField
extends FieldArea
## Region 3's field, the Aetherworks Grounds (docs/PLAN-region3.md row R3-08, step 226): the outside of the
## derelict research station. The portal pad at the south Cargo Dock; the lab dome (rock, always in view) in the
## middle; a campus ring round it in four districts, each opening the next:
##   Cargo Dock (south, the hub): the Field Office (Scout, stone, shrine, a terminal slot), the crane course.
##   Specimen Gardens (west): the kill zone among coolant vents, relay 1's slot, a trip zone.
##   Test Range (north): the crossfire pack, relay 2's slot, the blast-door console's slot (K), a drop-in ambush.
##   Reactor Yard (east): the Bulwark guard, the tank row, a cooling-pond rail course, relay 3's slot.
## The ring is a line until its end: the Dock's east road is shut, and the doors are reached by the Yard's service
## lane up the east edge, so a first crossing walks every district (about 90 cells to the doors).
## The blast doors (E) and the Crucible's stone (w) face north over the doors' yard (ARENA: the Lockdown Siege's
## ground, R3-10). Three shutter shortcuts (y) lead back to the Dock: two down the dome's west flank (from the
## Gardens and the Range) and the cargo rail on the Dock's east road (from the Yard). Each opens when you walk up
## to it from its far side and stays open.
## The map comes from tools/aetherworks_map.py (its docstring lists every glyph). The south edge is closed.
## Step 227 (R3-09): the three relays (two sit in walled pockets, W walls and D doors in the map), the blast-door console, the
## alarm, twelve lab terminals and the Proving Range live in `puzzles` (GroundsPuzzles, grounds_puzzles.gd).
## The Lockdown Siege (R3-10, step 230) is built into the doors' yard: `_build_siege` (maws M, lanes 1-4, plinths P, sap pods S,
## fence switches X), the waystone w is its Wardheart and winning it opens the blast doors. Dressed by R3-11 (step 229, `_build_dressing`).

const ID := &"aetherworks"
const NAME := "Aetherworks Grounds"
const KEY := "aetherworks"
const WAYSTONE_ID := &"waystone_crucible_gate"
const OFFICE_STONE_ID := &"waystone_field_office"
## The dungeon this region leads to (R3-13): its records / mode_unlocked id and its name.
const CRUCIBLE_ID := &"crucible"
const CRUCIBLE_NAME := "The Crucible"
## Base bands; Tuning.AETHERWORKS_LEVEL_BONUS lifts them (Normal: Grounds 38-43, Crucible 38-52).
const FIELD_BAND := Vector2i(30, 35)
const SIEGE_LEVELS := 8   # the siege stands this far above the field on Normal: players reach it near Lv 43 (step 429)
const CRUCIBLE_BAND := Vector2i(30, 44)
const SIEGE_FLAG := &"siege_aetherworks"
## The Lockdown Siege: 7 waves (the plan's table), about +20% walkers a wave over the Blight Siege. Lanes 0-3 are the
## map's 1-4 (north-west long, south long, east, the short rush lane); "pod": true entries drop mid-lane from wave 4.
const SIEGE_START_SAP := 44
const SIEGE_ELITES := {2: "Bulwark", 3: "Voltoad"}
const SIEGE_WAVES := [
	[{"lane": 0, "kind": "Splicerling", "count": 5}],
	[{"lane": 0, "kind": "Splicerling", "count": 4}, {"lane": 1, "kind": "Splicerling", "count": 4},
		{"lane": 3, "kind": "Splicerling", "count": 3}],
	[{"lane": 0, "kind": "Splicerling", "count": 4}, {"lane": 2, "kind": "Splicerling", "count": 5},
		{"lane": 3, "kind": "Voltoad", "count": 1}],
	[{"lane": 1, "kind": "Bulwark", "count": 2}, {"lane": 2, "kind": "Splicerling", "count": 4},
		{"lane": 3, "kind": "Splicerling", "count": 4}, {"lane": 0, "kind": "Splicerling", "count": 3, "pod": true}],
	[{"lane": 0, "kind": "Bulwark", "count": 1}, {"lane": 0, "kind": "Voltoad", "count": 1},
		{"lane": 1, "kind": "Splicerling", "count": 5}, {"lane": 2, "kind": "Voltoad", "count": 1},
		{"lane": 3, "kind": "Voltoad", "count": 1}, {"lane": 1, "kind": "Splicerling", "count": 3, "pod": true}],
	[{"lane": 0, "kind": "Voltoad", "count": 1}, {"lane": 0, "kind": "Splicerling", "count": 4},
		{"lane": 1, "kind": "Bulwark", "count": 1}, {"lane": 2, "kind": "Splicerling", "count": 5},
		{"lane": 3, "kind": "Splicerling", "count": 4}, {"lane": 2, "kind": "Bulwark", "count": 1, "pod": true},
		{"lane": 3, "kind": "Splicerling", "count": 3, "pod": true}],
	[{"lane": 0, "kind": "Overseer", "count": 1}, {"lane": 0, "kind": "Bulwark", "count": 1},
		{"lane": 0, "kind": "Splicerling", "count": 4}, {"lane": 1, "kind": "Splicerling", "count": 4},
		{"lane": 1, "kind": "Voltoad", "count": 1}, {"lane": 2, "kind": "Bulwark", "count": 1},
		{"lane": 2, "kind": "Voltoad", "count": 1}, {"lane": 3, "kind": "Splicerling", "count": 5},
		{"lane": 3, "kind": "Splicerling", "count": 3, "pod": true}, {"lane": 1, "kind": "Splicerling", "count": 4, "pod": true}],
]
const GATE_SHUT := "The Crucible's blast doors are sealed. The Lockdown must be broken first."
const GATE_POWERED := "The blast doors have power, but the Lockdown holds them shut. Break it to open the Crucible."
const MAP := [
	"###################################################",
	"##############M1111111...E...........##############",
	"##############..SX....1...........S..##############",
	"##############.........11.3333333333M##############",
	"##############....eP..P..w..P..P$X...##############",
	"##############...XS.....2.44..p...P.............###",
	"##############M222222222....4......P............###",
	"##############......SP......XM...S..............###",
	"#############################################...###",
	"####.....................r..............#####...###",
	"####...$..............l...........l.$.G.#####...###",
	"####......................e.............#####...###",
	"####.....,,,,,p,,,,,,,,,,,,,,,,,,,,,,,,,,,###...###",
	"####.....,..............................#,###...###",
	"####.....,...........e...............qg.#,###...###",
	"####.....,......l...............a.......#,###...###",
	"####.....,...............K..l...........#,###...###",
	"#########,#######,#######################,###...###",
	"#########,#######,##################.....,......###",
	"#########,#######,##################.....,......###",
	"###......,......#,##################.....,....$.###",
	"###..g..l,......#,##################.....,......###",
	"###WWWW..,......#,##################.g...,..p...###",
	"###W..D..,......#,##################.....,......###",
	"###W.GW..,.z....#,##################.....,......###",
	"###WWWW..,......#,##################.....,......###",
	"###......,......#,##################.....,.ffff.###",
	"###......,....e.#,##################....r,.ffff.###",
	"###.$...q,......#,##################.z...,.ffff.###",
	"###......,......#,##################.....,.ffff.###",
	"###......,......#y##################.....,.ffff.###",
	"###......,...$..#,##...........#####.....,...l..###",
	"###.....l,......#,##...........#####.....,.....$###",
	"###......,......#,##...........#####.....,..e...###",
	"###......,......y,##...........#####.....,......###",
	"###......,......#,##...........#####.p...,.l....###",
	"###..g...,..p...#,#######,##########.....,..WWDW###",
	"###......,......#,#######,##########.....,..WG.W###",
	"###....l.,......#,#######,##########.....,..W..W###",
	"###...r..,......#,#######,##########.....,..WWWW###",
	"###......,......#,#######,##########..l..,q.....###",
	"#########,##.....,.......,..ffff.......##,#########",
	"#########,##.............,..ffff.......##,#########",
	"#########,##.............,..ffff.......##,#########",
	"#########,##....e......p.,..ffff....$..##,#########",
	"#########,##........l....,.............##,#########",
	"########,,,,,............,............,y,,#########",
	"############.......h.N...,.....l.e.....############",
	"############.............,.............############",
	"############..g.......u..,........$....############",
	"############.............,.............############",
	"############.............C.............############",
	"############...........................############",
	"###################################################",
]
const ORIGIN_COL := 25
const TOP_Z := 700.0
## The doors' yard (col0, row0, col1, row1): the Lockdown Siege's arena (R3-10) round E and the Door Core's stone w.
const ARENA := Rect2i(14, 1, 23, 7)
const SCOUT_LINES: Array[String] = [
	"Scout Imre: This was the Aetherworks, where the founders learned to make creatures on purpose. It soured, was sealed, and the wild took it back.",
	"Scout Imre: The ring round the dome has four districts: this dock, the Gardens to the west, the Test Range to the north and the Reactor Yard to the east.",
	"Scout Imre: The robots are the station's own security, still on their last orders. Plates on their armour: strip them first. Shock shorts them out.",
	"Scout Imre: The things in the tanks are experiments, the fen's toads and stalkers grafted and charged. They hit like what they were, and then some.",
	"Scout Imre: Three power relays run the blast doors, one in each district. Waking a relay wakes that district's guards. The doors are the last of it.",
	"Scout Imre: Shutters in the dome's flanks open from the far side. Find them and you save the walk home.",
]
## Recipe by pack cell (col, row): the order a typical route meets them (Encounter.SETS.aetherworks).
const PACK_AT := {
	Vector2i(23, 44): "aw_skirmish",      # the Dock
	Vector2i(12, 36): "aw_kill_zone",     # the Gardens (coolant vents round it)
	Vector2i(14, 12): "aw_crossfire",     # the Range
	Vector2i(44, 22): "aw_guard",         # the Yard (Bulwarks)
	Vector2i(37, 35): "aw_tank_row",      # the Yard's south: the swarm
	Vector2i(30, 5): "aw_warband",        # the blast doors (an Overseer leads)
}
## Each relay's guard pack (R3-09 binds them to the relays), by the guard cell.
const GUARD_AT := {Vector2i(8, 28): "aw_conduit_ambush", Vector2i(37, 14): "aw_skirmish", Vector2i(42, 40): "aw_overflow"}
## Coolant vents round the Gardens' kill zone (cells).
const KILL_ZONE_VENTS := [Vector2i(11, 35), Vector2i(13, 37), Vector2i(10, 37)]
## Cargo containers on the Dock (cells; each a solid 5 x 2.6 x 5 m box).
## The Cold Core (step 572): the open dock beside the arrival pad.
const ORDEAL_CELL := Vector2i(17, 49)
const CONTAINERS := [Vector2i(14, 43), Vector2i(15, 43), Vector2i(14, 44), Vector2i(36, 43), Vector2i(37, 43), Vector2i(36, 48)]
## Aetherworks look (the plan's palette): pale verdigris haze, a greener, dimmer white-cyan than the camp's aether.
const LOOK := {
	"background": Color(0.42, 0.5, 0.5), "fog_color": Color(0.44, 0.53, 0.52), "fog_density": 0.005,
	"fog_sun_scatter": 0.06, "fog_height": 0.2, "fog_height_density": 0.25,
}
## Verdigris alloy, concrete and moss; aether veins in white-cyan; no red or blue flowers (red = danger, blue = safe).
const THEME := {
	"grass": Color(0.2, 0.26, 0.17), "dry": Color(0.27, 0.28, 0.21), "earth": Color(0.21, 0.21, 0.18),
	"sand": Color(0.31, 0.32, 0.28), "shore_grass": Color(0.2, 0.25, 0.16),
	"rock": Color(0.36, 0.385, 0.36), "strata": Color(0.2, 0.23, 0.21), "cliff_grass": Color(0.18, 0.25, 0.15),
	"water_deep": Color(0.05, 0.11, 0.12), "water_shallow": Color(0.14, 0.26, 0.25), "riverbed": Color(0.05, 0.07, 0.07),
	"wood": Color(0.25, 0.26, 0.23), "bark": Color(0.2, 0.22, 0.2),
	"leaves": [Color(0.2, 0.27, 0.16), Color(0.24, 0.29, 0.17), Color(0.17, 0.23, 0.14)],
	"tuft": Color(0.22, 0.28, 0.16), "reeds": Color(0.3, 0.33, 0.21),
	"flowers": [Color(0.7, 0.85, 0.78)],
	"ruin": Color(0.3, 0.36, 0.33), "vein": Color(0.62, 0.9, 0.84),
	"cliff_style": 1, "flower_share": 0.04, "cliff_tree_share": 0.06, "trees": FieldKit.SWAMP_TREES,
}
## The richer look (step 643, PLAN-environments section 14): worn, settled slabs with damp hollows, rubble, and what grows back:
## ivy over the joints and broken edges, ferns at the walls' feet, weeds and rank grass where the paving has gone.
const RICH := {
	"relief": Rect2(-230.0, TOP_Z - 90.0, 460.0, 470.0), "stone_tone": 0.7, "drift_tries": 44,
	"tuft": Color(0.27, 0.35, 0.18), "leaves": [Color(0.24, 0.34, 0.18), Color(0.29, 0.36, 0.2), Color(0.21, 0.3, 0.17)],
	"moor": {&"ivy": [Color(0.17, 0.29, 0.13), Color.WHITE], &"gorse": [Color(0.2, 0.28, 0.13), Color(0.62, 0.57, 0.28)]},
	"tall": {&"fern": [Color(0.18, 0.3, 0.13)], &"drygrass": [Color(0.38, 0.4, 0.23), Color(0.5, 0.47, 0.32)],
		&"reed": [Color(0.3, 0.38, 0.2), Color.WHITE, Color(0.24, 0.17, 0.11)]},
	"fights": "paeqz$MPSXw1234GKluhN",
}
const ALLOY := Color(0.34, 0.42, 0.38)
const PATH_CHARS := ",CE"
## A shutter opens when a player is this close to the cell on its far side.
const SHUTTER_REACH := 6.0

var courses := {}                       # key -> JumpCourse
var hazards: Array[FloorHazard] = []
var shrine: EventProp
var scout: Npc
## Shortcut shutters: cell (Vector2i) -> {body, far: Vector3, open: bool}.
var shutters := {}
var pack_cells := {}                    # cell -> Array[Enemy]
var guard_packs := {}                   # guard cell -> Array[Enemy] (relay slots)
var _run_cells := {}
var runs: GroundsRuns                  # R3-23 (step 300): the three laser runs (grounds_runs.gd)
var puzzles: GroundsPuzzles             # R3-09 (step 227): relays, alarm, terminals, Proving Range (grounds_puzzles.gd)


signal shortcut_opened(cell: Vector2i)


func _init() -> void:
	theme = THEME.duplicate()
	if rich_look:
		theme.merge(RICH, true)
		theme.trees = FieldKit.WIND_TREES
		batch_square = 55.0     # many kinds of pieces: larger squares, fewer draw calls


func map_rows() -> Array:
	return MAP


func origin_col() -> int:
	return ORIGIN_COL


func bottom_z() -> float:
	return TOP_Z + (MAP.size() - 1) * TileLayout.CELL


static func make_layout() -> TileLayout:
	return TileLayout.new(MAP, ORIGIN_COL, TOP_Z + (MAP.size() - 1) * TileLayout.CELL, "")


## Here `r` marks a laser run's start cell. The base field stands a broken column on every `r` (a ruin), so until
## step 647 each corridor had one, collider and all, just inside its way in.
func _build_ruins() -> void:
	pass


func hunt_kinds() -> Array:
	return ["Voltoad", "Bulwark", "Overseer"]


## Cells that stop the player and the nav: rock, the course pools (the jumps cross them) and shut shutters.
func is_blocked_char(ch: String) -> bool:
	return "#~TvfyWD".contains(ch)


## The cells a laser run's corridor fills (walled on both sides, entered only at its shutter), so the nav goes round them.
func _run_cell_set() -> Dictionary:
	if _run_cells.is_empty():
		var starts := layout.find("r")
		starts.sort_custom(func(a, b): return a.x < b.x)
		for i in mini(starts.size(), GroundsRuns.HEADS.size()):
			for k in int(GroundsRuns.LENGTH / TileLayout.CELL) + 1:
				_run_cells[starts[i] + GroundsRuns.HEADS[i] * k] = true
	return _run_cells


func walkable(c: int, r: int) -> bool:
	if _run_cell_set().has(Vector2i(c, r)):
		return false
	if CONTAINERS.has(Vector2i(c, r)):   # step 300: the Dock's shipping containers are solid boxes (the nav went through them)
		return false
	var ch := layout.at(c, r)
	if ch == "y":
		return shutters.has(Vector2i(c, r)) and shutters[Vector2i(c, r)].open
	if ch == "D":   # a relay pocket's barred door: open once its puzzle is solved (step 227)
		return puzzles != null and puzzles.door_open(Vector2i(c, r))
	return not is_blocked_char(ch)


func _populate() -> void:
	for cell in layout.find("p"):
		pack_cells[cell] = _pack_recipe(layout.center_v(cell), PACK_AT[cell])
	for cell in layout.find("q"):
		guard_packs[cell] = _pack_recipe(layout.center_v(cell), GUARD_AT[cell])
	for cell in KILL_ZONE_VENTS:
		_hazard(FloorHazard.Kind.COOLANT, cell)
	for cell in layout.find("$"):
		_chest(layout.center_v(cell), "field_chest").rotation.y = PI
	var shards := [16, 18, 20, 16, 18]
	var gs := layout.find("g")
	for i in gs.size():
		_bloom(layout.center_v(gs[i]), shards[i % shards.size()])
	_trigger(&"drop_in", layout.find("a")[0], Encounter.waves("aw_rockslide", rng, mode, affinity_weights, &"field_event"))
	var zs := layout.find("z")
	for i in zs.size():
		_trip(StringName("trip%d" % i), zs[i], Encounter.waves("aw_conduit_ambush", rng, mode, affinity_weights, &"field_event"))
	scout = _npc(layout.center_v(layout.find("N")[0]) + Vector3(0.5, 0, 0), "Scout Imre", Color(0.45, 0.55, 0.5), SCOUT_LINES, &"scout_imre")
	_build_stones()
	_build_shrine()
	_build_courses()
	_build_shortcuts()
	_build_dock()
	_build_dome()
	_gate()
	_signpost()
	_build_siege()
	place_ordeal(OrdealColdCore.new(), layout.center_v(ORDEAL_CELL), Vector2(14, 11))   # step 572
	puzzles = GroundsPuzzles.build(self)   # step 227 (R3-09): last, so it sees the packs, the gate and the keep-clear list
	runs = GroundsRuns.build(self)         # step 300 (R3-23): needs the relays, so it follows the puzzles


## The lab's own events join the common ones (step 227): no meteors or travellers inside the fence.
func event_kinds() -> Array:
	return [&"elite", &"rockslide", &"burrow", &"colour", &"surge", &"scout", &"cairns", &"satchel", &"well"] + GroundsEvents.KINDS


func _hazard(kind: FloorHazard.Kind, cell: Vector2i) -> void:
	var h := FloorHazard.make(kind, layout.center_v(cell), Vector2(5.0, 5.0), 0.0, mode)
	h.position.y = 0.0
	add_child(h)
	hazards.append(h)
	_map_rect(h.position, h.size, "mire")


func _build_stones() -> void:
	waystone = Waystone.new()
	waystone.stone_id = WAYSTONE_ID
	waystone.display_name = "Waystone: Crucible Gate"
	waystone.position = layout.center_v(layout.find("w")[0])
	add_child(waystone)
	waystone.attuned.connect(func(s, p): waystone_attuned.emit(s, p))
	waystone.travel.connect(func(s, p): waystone_travel.emit(s, p))
	# The Field Office's stone only carries you home (its own saved id; the Realm Portal knows the gate stone).
	var st := Waystone.new()
	st.stone_id = OFFICE_STONE_ID
	st.display_name = "Waystone: Field Office"
	st.position = layout.center_v(layout.find("h")[0])
	add_child(st)
	st.travel.connect(func(s, p): waystone_travel.emit(s, p))
	extra_waystones.append(st)


func _build_shrine() -> void:
	shrine = EventProp.new()
	shrine.style = "well"
	shrine.text = "cleanse at the shrine"
	shrine.position = layout.center_v(layout.find("u")[0])
	shrine.on_use = func(p: PlayerController) -> void:
		p.statuses.clear_debuffs()
		p.popup_text("Cleansed", Color(0.6, 1.0, 0.7))
	add_child(shrine)


# --- Courses ---------------------------------------------------------------------------------
func _course_origin(key: String) -> Vector3:
	var s: Dictionary = AetherworksCourses.SITES[key]
	return layout.center_v(Vector2i(s.cols[0], s.rows[1])) + Vector3(-2.5, 0, 2.5)


## Where the bot stands to walk up a course's start ramp (world).
func course_approach(key: String) -> Vector3:
	return _course_origin(key) + AetherworksCourses.RAMP_BASE[key]


func _build_courses() -> void:
	for key in AetherworksCourses.SITES:
		var c := AetherworksCourses.build(key)
		c.position = _course_origin(key)
		add_child(c)
		courses[key] = c
		var sz := AetherworksCourses.size_of(key)
		_map_rect(c.position + Vector3(sz.x * 0.5, 0, -sz.y * 0.5), sz, "water")


# --- Shutter shortcuts -------------------------------------------------------------------------
## Each `y` cell is a shutter in a corridor down the dome's flank. Its far side is the neighbour that is
## further from the portal on foot with every shutter shut: the side you reach by walking the ring.
func _build_shortcuts() -> void:
	var dist := _walk_distance(layout.find("C")[0])
	for cell in layout.find("y"):
		var far := Vector2i(-1, -1)
		var far_d := -1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = cell + d
			if dist.has(n) and dist[n] > far_d:
				far = n
				far_d = dist[n]
		var body := StaticBody3D.new()
		body.position = layout.center_v(cell)
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(5.0, 4.0, 5.0)
		cs.shape = box
		cs.position.y = 2.0
		body.add_child(cs)
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(4.6, 3.6, 0.5)
		m.mesh = bm
		m.material_override = EnvMaterials.flat(ALLOY)
		m.position.y = 1.8
		if layout.at(cell.x + 1, cell.y) != "," and layout.at(cell.x - 1, cell.y) != ",":
			pass   # a north-south corridor: the shutter faces along it
		else:
			m.rotation.y = PI * 0.5
		body.add_child(m)
		add_child(body)
		shutters[cell] = {"body": body, "far": layout.center_v(far), "far_cell": far, "open": false}


func _walk_distance(start: Vector2i) -> Dictionary:
	var dist := {start: 0}
	var q: Array[Vector2i] = [start]
	var i := 0
	while i < q.size():
		var c: Vector2i = q[i]
		i += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if dist.has(n) or n.x < 0 or n.y < 0 or n.x >= layout.width or n.y >= layout.height:
				continue
			if is_blocked_char(layout.at(n.x, n.y)):
				continue
			dist[n] = dist[c] + 1
			q.append(n)
	return dist


func shutter_open(cell: Vector2i) -> bool:
	return shutters.has(cell) and shutters[cell].open


func open_shutter(cell: Vector2i) -> void:
	if not shutters.has(cell) or shutters[cell].open:
		return
	var s: Dictionary = shutters[cell]
	s.open = true
	var body: StaticBody3D = s.body
	body.collision_layer = 0
	body.collision_mask = 0
	for c in body.get_children():
		if c is CollisionShape3D:
			c.set_deferred("disabled", true)
		elif c is Node3D and is_inside_tree():
			create_tween().tween_property(c, "position:y", -4.0, 1.0)
		elif c is Node3D:
			c.position.y = -4.0
	shortcut_opened.emit(cell)
	var p := nearest_player(s.far)
	if p != null:
		p.popup_text("Shortcut open", Color(0.7, 1.0, 0.9))


func _physics_process(_delta: float) -> void:
	if shutters.is_empty() or not is_inside_tree():
		return
	for p in get_tree().get_nodes_in_group("players"):
		for cell in shutters:
			var s: Dictionary = shutters[cell]
			if not s.open and Vector2(s.far.x - p.global_position.x, s.far.z - p.global_position.z).length() < SHUTTER_REACH:
				open_shutter(cell)


# --- The campus (step 274): a station gone to seed, not a meadow ---------------------------------------

static var _pave := {}                  # map hash -> {"img": Image, "tex": ImageTexture}


## Where the paving has held (R 0..1 at 1 px per metre; over PAVED it is slab, under it grass): most of the Dock,
## the Range, the Yard and the doors' yard, less of the Gardens. The shader and the grass tufts read the same map.
const PAVED := 0.46


func _pave_map() -> Dictionary:
	var key := hash(layout.rows)
	if _pave.has(key):
		return _pave[key]
	var noise := FastNoiseLite.new()
	noise.seed = 2740
	noise.frequency = 0.045
	noise.fractal_octaves = 2
	var b := layout.bounds()
	var img := Image.create(int(b.size.x), int(b.size.y), false, Image.FORMAT_R8)
	for y in img.get_height():
		for x in img.get_width():
			var cell := layout.cell_of(Vector3(b.position.x + x + 0.5, 0, b.position.y + y + 0.5))
			var v := 0.62 + 0.42 * noise.get_noise_2d(x, y)
			if ARENA.has_point(cell) or cell.y >= 41:
				v += 0.1
			elif cell.x < 17 and cell.y > 18:   # the Gardens ran wild first
				v -= 0.14
			img.set_pixel(x, y, Color(clampf(v, 0.0, 1.0), 0, 0))
	_pave[key] = {"img": img, "tex": ImageTexture.create_from_image(img)}
	return _pave[key]


func paved_at(p: Vector3) -> bool:
	var img: Image = _pave_map().img
	var b := layout.bounds()
	var x := int(p.x - b.position.x)
	var y := int(p.z - b.position.y)
	return x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height() and img.get_pixel(x, y).r > PAVED


func _ground_mat() -> Material:
	var key := _mask_key()
	var b := layout.bounds()
	if not _masks.has(key):
		_masks[key] = _paint_mask(b)
	var params := {
		"grass_color": theme.grass, "dry_color": theme.dry, "earth_color": theme.earth, "field_mask": _masks[key],
		"pave_mask": _pave_map().tex, "mask_rect": Vector4(b.position.x, b.position.y, b.size.x, b.size.y)}
	EnvMaterials._add_relief(params, theme.get("relief", Rect2()))
	return EnvMaterials.shader_material("res://scripts/visuals/shaders/campus_ground.gdshader", params)


## On the slabs only the odd tuft has pushed through a joint (a hash of the spot, so no random draw moves).
func _grass_ok(at: Vector3) -> bool:
	return not paved_at(at) or posmod(hash(Vector2i(roundi(at.x * 10.0), roundi(at.z * 10.0))), 100) < 14


## What grows back (step 643): all of it where the paving has gone, half along its broken edge and at a wall's foot, the odd
## sprig in a joint. Never over a vent, a laser run or a trap.
func _drift_ok(at: Vector3) -> bool:
	var c := layout.cell_of(at)
	if _run_cell_set().has(c):
		return false
	for h in hazards:
		if is_instance_valid(h) and Vector2(h.position.x - at.x, h.position.z - at.z).length() < maxf(h.size.x, h.size.y) * 0.5 + 1.0:
			return false
	if not paved_at(at):
		return true
	var share := 11
	for d in [Vector3(1.5, 0, 0), Vector3(-1.5, 0, 0), Vector3(0, 0, 1.5), Vector3(0, 0, -1.5)]:
		var n := layout.cell_of(at + d)
		if not paved_at(at + d) or layout.at(n.x, n.y) == "#":
			share = 65
	return posmod(hash(Vector2i(roundi(at.x * 10.0), roundi(at.z * 10.0))), 100) < share


func surface_at(p: Vector3) -> String:
	var s := super.surface_at(p)
	return "stone" if s == "dirt" or (s == "grass" and layout != null and paved_at(p)) else s


## The walls round the campus are its buildings: window bands, vents and ducts, loading shutters.
func _face(id: StringName, _rock: Material, xf: Transform3D) -> void:
	var piece: StringName = LabKit.FACES[FieldKit.CLIFFS.find(id) % LabKit.FACES.size()]
	_add(String(piece), LabKit.mesh(piece), null, xf)
	_count("lab_face")


## Where another region has boulders: broken concrete, drums, a road barrier. Same draws and colliders as the base.
func _boulder(at: Vector3, size: int, _rock: Material) -> void:
	var jitter := rng.randf_range(0.8, 1.25)
	var yaw := rng.randf() * TAU
	var squash := rng.randf_range(0.85, 1.15)
	var across: float = [0.8, 1.7, 3.4][size] * jitter
	_solid_cylinder(at - Vector3(0, 0.2, 0), across * 0.42, across * 0.55 + 0.2)
	var id: StringName = [&"chunk", [&"chunk", &"drums", &"barrier"][posmod(hash(at), 3)], &"chunk"][size]
	var k: float = [0.7, 1.25, 2.4][size] * jitter
	if id == &"drums":
		k = 0.95 * jitter
	elif id == &"barrier":
		k = jitter
	var turned := Basis(Vector3.UP, yaw)
	var off := turned * Vector3(0, 0, -0.9 * k) if id == &"drums" else Vector3.ZERO   # its middle, not its wall side
	_add(String(id), LabKit.mesh(id), null, Transform3D(turned * Basis.from_scale(Vector3(k, k * squash, k)), at + off))
	_count("boulder")


## Plant on the roofs behind the walls: tanks, dishes, masts, air handlers. Never with open ground close to the
## north of it, where it would stand between you and the camera. Its own random stream.
func _dress_roofs() -> void:
	var r2 := RandomNumberGenerator.new()
	r2.seed = 27400 + hash(name)
	var dome := Vector2(25, 24)
	var placed: Array[Vector2i] = []
	for k: Vector2i in cliff_tops:
		var info: Dictionary = cliff_tops[k]
		if info.lip or info.depth < 2 or info.depth > 4 or Vector2(k).distance_to(dome) < 8.5 or r2.randf() > 0.3:
			continue
		var hides := false
		for dr in range(1, 6):
			hides = hides or _open(k.x, k.y - dr)
		if hides or not placed.all(func(q): return Vector2(q - k).length() > 2.2):
			continue
		var p := layout.center_v(k)
		p.y = height_at(p.x, p.z) - 0.2
		if p.y < 1.5 or slope_at(p.x, p.z) > 0.4:
			continue
		var id: StringName = [&"rooftop", &"silo", &"rooftop", &"mast", &"dish", &"silo"][r2.randi() % 6]
		_add(String(id), LabKit.mesh(id), null, Transform3D(Basis(Vector3.UP, r2.randf_range(-0.6, 0.6)), p))
		placed.append(k)
		_count("roof_plant")


# --- The Dock, the dome and the doors ----------------------------------------------------------
func _build_dock() -> void:
	for cell in CONTAINERS:
		var at := layout.center_v(cell)
		_add("container", LabKit.mesh(&"container"), null, Transform3D(Basis(Vector3.UP, PI if (cell.x + cell.y) % 2 else 0.0), at))
		_wall(at + Vector3(0, 1.4, 0), Vector3(4.6, 2.8, 4.6), true)
		_keep.append(at)


## The lab dome: a pale glass hemisphere over the rock that fills the middle, the landmark you always see.
func _build_dome() -> void:
	var cells := layout.find("#").filter(func(c): return c.x >= 19 and c.x <= 31 and c.y >= 18 and c.y <= 30)
	if cells.is_empty():
		return
	var at := layout.center_v(Vector2i(25, 24))
	var m := MeshInstance3D.new()   # step 274: a geodesic frame, many of its panes gone
	m.mesh = LabKit.mesh(&"dome")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = at + Vector3(0, 6.0, 0)
	add_child(m)
	var rim := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 28.4
	cm.bottom_radius = 28.8
	cm.height = 1.2
	rim.mesh = cm
	rim.material_override = EnvMaterials.flat(ALLOY)
	rim.position = at + Vector3(0, 6.0, 0)
	add_child(rim)


## R3-11, the Grounds' look: decayed tech in mythic nature, dressing only (no gameplay, the approved lighting
## untouched). Moss on the track's edges, split concrete with aether veins (white-cyan, a failing flicker), conduits
## lying along the track, dead and live lamp posts, small cracked greenhouse domes with vines, verdigris streaks
## on the containers, and cracks and vines on the great dome. Nothing on the track, the pools, the pack, event and
## slot cells or the doors' yard. Colours are the plan's palette: no red or blue (red = danger, blue = safe).
const VERDIGRIS := Color(0.3, 0.5, 0.42)
const MOSS := Color(0.14, 0.22, 0.11)
const AETHER_LIGHT := Color(0.62, 0.9, 0.84)
const DRESS_KEEP_GLYPHS := ["p", "q", "e", "a", "z", "G", "K", "l", "h", "N", "u", "C", "E", "w", "$", "g", "f", "y", "D", "M", "P", "S", "X", "W", "1", "2", "3", "4", "r"]
const DOMELET_MAX := 6
var _dress_pts: Array[Vector3] = []


func _build_dressing() -> void:
	_dress_pts.clear()
	for ch in DRESS_KEEP_GLYPHS:
		for cell in layout.find(ch):
			_dress_pts.append(layout.center_v(cell))
	# Step 647: nothing inside a laser run's corridor or at its way in (a dome or a lamp post there has a collider).
	for cell in _run_cell_set():
		_dress_pts.append(layout.center_v(cell))
	var runs_at := layout.find("r")
	runs_at.sort_custom(func(x, y): return x.x < y.x)
	for i in mini(runs_at.size(), GroundsRuns.HEADS.size()):
		_dress_pts.append(layout.center_v(runs_at[i] - GroundsRuns.HEADS[i]))
	var vein := EnvMaterials.flat(Color(0.5, 0.75, 0.7), AETHER_LIGHT, 1.6, 0.4)
	var crack := EnvMaterials.flat(Color(0.07, 0.08, 0.07), Color.BLACK, 0.0, 1.0)
	var moss := EnvMaterials.flat(MOSS, Color.BLACK, 0.0, 1.0)
	var pipe := EnvMaterials.flat(VERDIGRIS.darkened(0.25), Color.BLACK, 0.0, 0.5, 0.5)
	var post := EnvMaterials.flat(ALLOY.darkened(0.3), Color.BLACK, 0.0, 0.6, 0.4)
	var lamp_on := EnvMaterials.flat(Color(0.7, 0.9, 0.85), AETHER_LIGHT, 2.2, 0.3)
	var lamp_off := EnvMaterials.flat(Color(0.28, 0.3, 0.29), Color.BLACK, 0.0, 0.5)
	_flicker(vein)
	_flicker(lamp_on)
	var domelets := 0
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for r in layout.height:
		for c in layout.width:
			if layout.at(c, r) != "." or ARENA.has_point(Vector2i(c, r)):
				continue
			var p := layout.center_v(Vector2i(c, r))
			if not _dress_ok(p, 5.0):
				continue
			for d in dirs:
				var n: Vector2i = Vector2i(c, r) + d
				if not PATH_CHARS.contains(layout.at(n.x, n.y)):
					continue
				var out := Vector3(d.x, 0, d.y)
				var side := Vector3(-d.y, 0, d.x)
				var yaw := atan2(side.x, side.z)
				var roll := rng.randf()
				if roll < 0.5:        # moss on the walkway's edge
					var at := _on_ground(p + out * 2.0 + side * rng.randf_range(-1.2, 1.2))
					var lie := Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(
						Vector3(rng.randf_range(1.6, 3.0), 0.04, rng.randf_range(1.0, 1.8))), at + Vector3(0, 0.02, 0))
					if theme.has("relief"):     # ivy where a flat green plate lay
						_add("moor", FieldKit.part(&"ivy", "grass"), EnvMaterials.foliage(Color.WHITE, 0.02, 0.85),
							Transform3D(lie.basis.orthonormalized().scaled(Vector3.ONE * 1.5), at), RICH.moor[&"ivy"][0])
					else:
						_add("moss", _unit_cylinder(), moss, lie)
					_count("moss")
				elif roll < 0.68:     # a conduit lying along the track, a live vein in its top
					var at := _on_ground(p + out * 1.6)
					_add("conduit", _unit_cylinder(), pipe, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(
						Vector3(0.3, 4.4, 0.3)), at + Vector3(0, 0.15, 0)))
					_add("conduit_vein", _unit_cylinder(), vein, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(
						Vector3(0.14, 2.0, 0.14)), at + Vector3(0, 0.3, 0)))
					_count("conduit")
				elif roll < 0.76 and _clear(p + out * 1.9, 3.0):     # a lamp post, lit or dead
					var foot := _on_ground(p + out * 1.9)
					_mesh_box("lamp_post", post, foot + Vector3(0, 1.5, 0), Vector3(0.22, 3.0, 0.22))
					var lit := rng.randf() < 0.4
					_mesh_box("lamp_head", lamp_on if lit else lamp_off, foot + Vector3(0, 3.1, 0), Vector3(0.7, 0.3, 0.7))
					_solid_cylinder(foot, 0.25, 3.0, false)
					_keep.append(foot)
					_count("lamp")
			# split concrete with an aether vein through it, and the crack beside it
			if rng.randf() < 0.14:
				var at := _on_ground(p + Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-1.5, 1.5)))
				var yaw := rng.randf() * TAU
				var length := rng.randf_range(2.5, 4.5)
				_add("crack", _unit_cylinder(), crack, Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(length, 0.03, 0.55)), at + Vector3(0, 0.015, 0)))
				_add("vein", _unit_cylinder(), vein, Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(length * 0.8, 0.04, 0.2)), at + Vector3(0, 0.025, 0)))
				_count("vein")
			# a small cracked greenhouse dome, now a vine-wrapped ruin
			if domelets < DOMELET_MAX and rng.randf() < 0.012 and _dress_ok(p, 9.0) and _clear(p, 3.5) \
					and not _next_to_path(Vector2i(c, r)):
				_domelet(p)
				domelets += 1
	_dress_containers()
	_dress_dome()
	_dress_roofs()
	_dress_rubble()


## Crumbs of concrete along the paving's broken edges (step 643): ankle-high, no collider, off the road and out of every fight.
func _dress_rubble() -> void:
	if not theme.has("relief"):
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(name) + 643
	for r in layout.height:
		for c in layout.width:
			if layout.at(c, r) != ".":
				continue
			for i in 5:
				var at := layout.center(c, r) + Vector3(dice.randf_range(-2.5, 2.5), 0, dice.randf_range(-2.5, 2.5))
				var k := dice.randf_range(0.1, 0.24)
				var turned := Basis(Vector3.UP, dice.randf() * TAU) * Basis.from_scale(Vector3(k, k * 0.8, k))
				if paved_at(at) == paved_at(at + Vector3(0.9, 0, 0.0)) and paved_at(at) == paved_at(at + Vector3(0, 0, 0.9)):
					continue
				if _from_track(at) < 2.6 or not _dress_ok(at, 5.0) or not _clear(at, 1.0):
					continue
				_add("rubble", LabKit.mesh(&"chunk"), null, Transform3D(turned, at))
				_count("rubble")


## Away from every pack, event and slot cell (`radius` m).
func _dress_ok(p: Vector3, radius: float) -> bool:
	for a in _dress_pts:
		if Vector2(a.x - p.x, a.z - p.z).length() < radius:
			return false
	return true


func _next_to_path(cell: Vector2i) -> bool:
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			if PATH_CHARS.contains(layout.at(cell.x + dx, cell.y + dy)):
				return true
	return false


func _on_ground(p: Vector3) -> Vector3:
	return Vector3(p.x, height_at(p.x, p.z), p.z)


## The station's light is old: a slow, uneven dimming on every live vein and lamp.
func _flicker(mat: StandardMaterial3D) -> void:
	if not is_inside_tree():
		return
	var top := mat.emission_energy_multiplier
	var tw := create_tween().set_loops()
	for k in [0.35, 1.0, 0.6, 1.0, 0.2, 0.9]:
		tw.tween_property(mat, "emission_energy_multiplier", top * k, rng.randf_range(0.12, 0.5))


## A cracked glass half-dome on an alloy ring, vines up one side (solid: a ring wall you walk round).
func _domelet(p: Vector3) -> void:
	var glass := EnvMaterials.flat(Color(0.55, 0.78, 0.74, 0.3), Color.BLACK, 0.0, 0.2)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var foot := _on_ground(p)
	var sm := SphereMesh.new()
	sm.radius = 2.3
	sm.height = 4.6
	sm.is_hemisphere = true
	_add("domelet", sm, glass, Transform3D(Basis.IDENTITY, foot + Vector3(0, 0.2, 0)))
	_add("domelet_ring", _unit_cylinder(), EnvMaterials.flat(ALLOY), Transform3D(Basis.from_scale(Vector3(4.8, 0.4, 4.8)), foot + Vector3(0, 0.2, 0)))
	var crack := EnvMaterials.flat(Color(0.07, 0.08, 0.07), Color.BLACK, 0.0, 1.0)
	var vine := EnvMaterials.flat(Color(0.16, 0.26, 0.12), Color.BLACK, 0.0, 1.0)
	for i in 3:
		var a := rng.randf() * TAU
		var b := Basis(Vector3.UP, a) * Basis(Vector3.FORWARD, rng.randf_range(-0.5, 0.5))
		_add("domelet_crack", _unit_box(), crack, Transform3D(b * Basis.from_scale(Vector3(0.06, 1.3, 0.06)),
			foot + Vector3(cos(a), 0, sin(a)) * 1.8 + Vector3(0, 1.0, 0)))
	var va := rng.randf() * TAU
	for i in 4:
		var a := va + rng.randf_range(-0.5, 0.5)
		_add("domelet_vine", _unit_box(), vine, Transform3D(Basis(Vector3.UP, -a) * Basis.from_scale(Vector3(0.12, rng.randf_range(1.2, 2.2), 0.3)),
			foot + Vector3(cos(a), 0, sin(a)) * 2.35 + Vector3(0, 0.9, 0)))
	_solid_cylinder(foot, 2.4, 1.6, false)
	_keep.append(foot)
	_dress_pts.append(foot)
	_count("domelet")


## Vines over the containers' lids and down two of their sides.
func _dress_containers() -> void:
	for cell in CONTAINERS:
		var at := layout.center_v(cell)
		for yaw: float in [0.0, PI * 0.5 if rng.randf() < 0.5 else -PI * 0.5]:
			_add("container_vine", LabKit.mesh(&"vines"), null, Transform3D(Basis(Vector3.UP, yaw)
				* Basis.from_scale(Vector3(rng.randf_range(0.5, 0.85), rng.randf_range(0.9, 1.05), 1.0)), at + Basis(Vector3.UP, yaw) * Vector3(rng.randf_range(-0.8, 0.8), 0, 2.3)))
			_count("container_vine")


## Vines hanging off the great dome's rim and cracks up its glass.
func _dress_dome() -> void:
	var at := layout.center_v(Vector2i(25, 24)) + Vector3(0, 6.0, 0)
	var vine := EnvMaterials.flat(Color(0.16, 0.26, 0.12), Color.BLACK, 0.0, 1.0)
	var crack := EnvMaterials.flat(Color(0.07, 0.08, 0.07), Color.BLACK, 0.0, 1.0)
	for i in 28:
		var a := TAU * i / 28.0 + rng.randf_range(-0.05, 0.05)
		var h := rng.randf_range(2.5, 6.0)
		var dir := Vector3(cos(a), 0, sin(a))
		_add("dome_vine", _unit_box(), vine, Transform3D(Basis(Vector3.UP, -a) * Basis.from_scale(Vector3(0.25, h, 1.4)), at + dir * 28.7 + Vector3(0, -h * 0.5, 0)))
		_count("dome_vine")
	for i in 9:
		var a := rng.randf() * TAU
		var dir := Vector3(cos(a), 0, sin(a))
		var tilt := rng.randf_range(-0.5, 0.5)
		_add("dome_crack", _unit_box(), crack, Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.FORWARD, tilt) * Basis.from_scale(Vector3(0.12, rng.randf_range(4.0, 8.0), 0.12)),
			at + dir * 27.6 + Vector3(0, 3.5, 0)))
		_count("dome_crack")


func _gate() -> void:
	var e := layout.center_v(layout.find("E")[0])
	var skin := LabKit.worn(ALLOY.darkened(0.1), 0.5)
	for s in [-1.0, 1.0]:
		_mesh_box("pylon", skin, e + Vector3(5.5 * s, 8.0, 1.0), Vector3(4.5, 16.0, 4.5))
		_wall(e + Vector3(5.5 * s, 8.0, 1.0), Vector3(4.5, 16.0, 4.5), true)
		_mesh_box("pylon_foot", skin, e + Vector3(8.5 * s, 1.0, 3.5), Vector3(5.0, 2.0, 2.0))
	_mesh_box("lintel", skin, e + Vector3(0, 12.0, 1.0), Vector3(14.0, 3.0, 4.0))
	gate_door = DungeonDoor.new()
	gate_door.action_text = "enter the Crucible"
	gate_door.title = CRUCIBLE_NAME
	gate_door.frame_color = ALLOY
	gate_door.position = e + Vector3(0, 0, -0.6)
	gate_door.depth = 1.7
	add_child(gate_door)
	gate_door.set_lock(GATE_SHUT)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.7, 0.95, 0.9)
	glow.light_energy = 1.4
	glow.omni_range = 12.0
	glow.position = e + Vector3(0, 5.0, 3.0)
	add_child(glow)
	_keep.append(e)


## The Lockdown Siege (R3-10): built from the yard's map cells; the Crucible's stone is its Wardheart and the blast
## doors stay shut until it is won. R3-09 will make the stone refuse a touch until the three relays are lit.
func _build_siege() -> void:
	siege = GateSiege.new()
	siege.mode = mode
	# No mode bonus on the band, as in the Blight Siege: its knobs scale it by mode.
	var band: Vector2i = def.field_band if def != null else FIELD_BAND
	if mode == Enums.Mode.NORMAL:   # step 442; from Hard up the walkers follow the player's level anyway
		band += Vector2i.ONE * SIEGE_LEVELS
	siege.zone_min = band.x
	siege.zone_max = band.y
	siege.entry_level = entry_level
	siege.waves = SIEGE_WAVES
	siege.phase_elites = SIEGE_ELITES
	siege.heart_kind = &"doorcore"
	siege.expected_lanes = 4
	siege.start_sap = SIEGE_START_SAP
	siege.fences_on = true
	siege.flag = SIEGE_FLAG
	siege.rng.seed = rng.randi()
	siege.build(layout, waystone.position)
	add_child(siege)
	siege.enemy_spawned.connect(func(e): enemy_spawned.emit(e))
	waystone.before_attune = siege.touch
	waystone.prompt_override = siege.prompt_text
	waystone.early_prompt = siege.call_text
	waystone.early_call = siege.use_stone
	gate_door.set_lock(GATE_SHUT)
	siege.state_changed.connect(func(_s):
		gate_door.set_lock("" if siege.gate_open else GATE_SHUT))


## Bot and test shortcut (`--at siege`): R3-09's three relays will be lit here; nothing to light until then.
func skip_to_siege() -> void:
	pass


## Where the player stands to start the siege: beside the Crucible's stone.
func siege_arrival() -> Vector3:
	return layout.center_v(Vector2i(31, 5))


func face_keep_out() -> Rect2:
	var e := layout.center_v(layout.find("E")[0])
	return Rect2(e.x - 17.0, e.z - 8.0, 35.0, 11.0)


func _signpost() -> void:
	var c := layout.center_v(layout.find("C")[0])
	var at := c + Vector3(-2.0, 0, -1.0)
	var wood := EnvMaterials.flat(ALLOY)
	_mesh_box("post", wood, at + Vector3(0, 1.1, 0), Vector3(0.18, 2.2, 0.18))
	_mesh_box("sign", wood, at + Vector3(0.1, 1.85, 0), Vector3(1.5, 0.4, 0.08))
	var l := Interactable.label(self, "%s · the Cargo Dock" % NAME, Color(0.75, 0.95, 0.9), 2.5, 40)
	l.position = at + Vector3(0, 2.5, 0)


func return_point() -> Vector3:
	return layout.center_v(layout.find("E")[0]) + Vector3(0, 0.1, 4.5)


func _nearest(cells: Array, to: Vector2i) -> Vector2i:
	var best: Vector2i = cells[0]
	for c in cells:
		if Vector2(c - to).length() < Vector2(best - to).length():
			best = c
	return best


## The bot's route: the Dock (Scout, stone, skirmish, bloom, chest, the crane course), the Gardens (kill zone,
## trip zone, blooms, chests), the Range (crossfire, events, the drop-in, the west shutter walked up to from
## the north), the Yard (guard, tank row, trip zone, the pond course), then the doors' warband and the gate stone (the bot stops there).
## One laser run on the route (step 300, R3-23): up to the shutter, the plate, down the corridor, the console, back out.
## The bot walks straight lines, and each corridor has side walls: `via` is a cell outside them to go round by, on the
## way in and on the way out.
const RUN_VIA := [
	{"in": Vector2i(8, 40), "out": Vector2i(8, 40)},    # Gardens: the corridor runs north from (6, 39)
	{"in": Vector2i(24, 10), "out": Vector2i(24, 11)},  # Range: east from (25, 9)
	{"in": Vector2i(38, 26), "out": Vector2i(42, 26)},  # Yard: south from (40, 27)
]


func _run_steps(out: Array, i: int) -> void:
	out.append({"at": layout.center_v(RUN_VIA[i]["in"]), "action": "walk"})
	out.append({"at": runs.bot_entry(i), "action": "walk"})
	var pts := runs.bot_points(i)
	out.append({"at": pts[0], "action": "run_plate", "i": i})
	for k in range(1, pts.size() - 1):
		out.append({"at": pts[k], "action": "walk"})
	out.append({"at": pts[pts.size() - 1], "action": "run_end", "i": i})
	out.append({"at": runs.bot_entry(i), "action": "walk"})
	out.append({"at": layout.center_v(RUN_VIA[i]["out"]), "action": "walk"})


func route() -> Array:
	var l := layout
	var out: Array = []
	var front := Vector3(0, 0, 1.6)
	var west := Vector3(-1.4, 0, 0)
	var ev_spots := l.find("e")
	var used_ev := {}
	var ev_near := func(center: Vector2i, radius: float) -> void:
		for i in ev_spots.size():
			if not used_ev.has(i) and Vector2(ev_spots[i] - center).length() <= radius:
				used_ev[i] = true
				out.append({"at": l.center_v(ev_spots[i]), "action": "event"})
	# The Dock
	out.append({"at": l.center_v(l.find("N")[0]) + Vector3(-1.2, 0, 0.6), "action": "talk"})
	out.append({"at": l.center_v(_nearest(l.find("p"), Vector2i(23, 44))), "action": "pack"})
	out.append({"at": l.center_v(l.find("h")[0]) + Vector3(0, 0, 2.2), "action": "stone"})
	out.append({"at": l.center_v(Vector2i(20, 45)) + Vector3(0, 0, 1.6), "action": "terminal"})   # the Office's log studies the Sentry
	out.append({"at": l.center_v(_nearest(l.find("g"), Vector2i(14, 49))) + west, "action": "bloom"})
	ev_near.call(Vector2i(16, 44), 4.0)
	out.append({"at": course_approach("crane"), "action": "walk"})
	out.append_array(courses["crane"].bot_waypoints())
	out.append({"at": l.center_v(Vector2i(31, 46)), "action": "walk"})
	out.append({"at": l.center_v(_nearest(l.find("$"), Vector2i(34, 49))) + front, "action": "chests"})
	# The Gardens
	out.append({"at": l.center_v(Vector2i(9, 40)), "action": "walk"})
	out.append({"at": l.center_v(_nearest(l.find("p"), Vector2i(12, 36))), "action": "pack"})
	out.append({"at": l.center_v(_nearest(l.find("g"), Vector2i(5, 36))) + west, "action": "bloom"})
	out.append({"at": l.center_v(_nearest(l.find("$"), Vector2i(13, 31))) + front, "action": "chests"})
	ev_near.call(Vector2i(14, 27), 3.0)
	out.append({"at": l.center_v(_nearest(l.find("z"), Vector2i(11, 24))), "action": "trip"})
	out.append({"at": l.center_v(_nearest(l.find("g"), Vector2i(5, 21))) + west, "action": "bloom"})
	out.append({"at": l.center_v(_nearest(l.find("$"), Vector2i(4, 28))) + front, "action": "chests"})
	_run_steps(out, 0)   # step 300: the Gardens' laser run, before its relay lights
	# Relay 1 (step 227): its guards, the prism puzzle (two blows), the pocket's door, the relay, a terminal
	out.append({"at": l.center_v(Vector2i(8, 27)), "action": "pack"})
	out.append({"at": l.center_v(Vector2i(9, 23)), "action": "solve", "i": 0})
	out.append({"at": l.center_v(Vector2i(7, 23)), "action": "walk"})
	out.append({"at": l.center_v(Vector2i(5, 24)) + Vector3(0, 0, -1.8), "action": "relay", "i": 0})
	out.append({"at": l.center_v(Vector2i(9, 23)), "action": "walk"})
	out.append({"at": l.center_v(Vector2i(8, 21)) + Vector3(0, 0, 1.6), "action": "terminal"})
	# The Range
	out.append({"at": l.center_v(Vector2i(9, 13)), "action": "walk"})
	out.append({"at": l.center_v(_nearest(l.find("$"), Vector2i(7, 10))) + front, "action": "chests"})
	out.append({"at": l.center_v(_nearest(l.find("p"), Vector2i(14, 12))), "action": "pack"})
	ev_near.call(Vector2i(21, 14), 3.0)
	out.append({"at": l.center_v(Vector2i(17, 20)), "action": "walk"})   # up the west shutter's corridor: it opens
	out.append({"at": l.center_v(Vector2i(17, 14)), "action": "walk"})
	ev_near.call(Vector2i(26, 11), 3.0)
	out.append({"at": l.center_v(_nearest(l.find("a"), Vector2i(32, 15))), "action": "walk"})
	out.append({"at": l.center_v(_nearest(l.find("g"), Vector2i(38, 14))) + west, "action": "bloom"})
	out.append({"at": l.center_v(_nearest(l.find("$"), Vector2i(36, 10))) + front, "action": "chests"})
	_run_steps(out, 1)   # the Test Range's laser run
	# Relay 2 (step 227): its guards, then the relay; the alarm box and a terminal on the way
	out.append({"at": l.center_v(Vector2i(37, 12)), "action": "pack"})
	out.append({"at": l.center_v(Vector2i(38, 10)) + Vector3(-1.8, 0, 0), "action": "relay", "i": 1})
	out.append({"at": l.center_v(Vector2i(34, 10)) + Vector3(0, 0, 1.6), "action": "terminal"})
	# The Yard
	out.append({"at": l.center_v(Vector2i(41, 14)), "action": "walk"})
	out.append({"at": l.center_v(Vector2i(41, 18)), "action": "walk"})
	out.append({"at": l.center_v(_nearest(l.find("g"), Vector2i(37, 22))) + west, "action": "bloom"})
	out.append({"at": l.center_v(_nearest(l.find("p"), Vector2i(44, 22))), "action": "pack"})
	out.append({"at": l.center_v(_nearest(l.find("$"), Vector2i(46, 20))) + front, "action": "chests"})
	out.append({"at": course_approach("yard"), "action": "walk"})
	out.append_array(courses["yard"].bot_waypoints())
	out.append({"at": l.center_v(_nearest(l.find("$"), Vector2i(47, 32))) + Vector3(-1.4, 0, 0), "action": "chests"})
	out.append({"at": l.center_v(Vector2i(41, 32)), "action": "walk"})
	ev_near.call(Vector2i(44, 33), 3.0)
	out.append({"at": l.center_v(_nearest(l.find("z"), Vector2i(37, 28))), "action": "trip"})
	out.append({"at": l.center_v(_nearest(l.find("p"), Vector2i(37, 35))), "action": "pack"})
	_run_steps(out, 2)   # the Reactor Yard's laser run
	# Relay 3 (step 227): its guards, the breakers (A up, B up, C down), the pocket's door, the relay
	out.append({"at": l.center_v(Vector2i(42, 38)), "action": "pack"})
	out.append({"at": l.center_v(Vector2i(43, 35)) + Vector3(0, 0, -1.6), "action": "terminal"})
	out.append({"at": l.center_v(Vector2i(45, 34)), "action": "solve", "i": 2})
	out.append({"at": l.center_v(Vector2i(46, 35)), "action": "walk"})
	out.append({"at": l.center_v(Vector2i(45, 37)) + Vector3(0, 0, -1.8), "action": "relay", "i": 2})
	out.append({"at": l.center_v(Vector2i(46, 35)), "action": "walk"})
	# The console north of the dome (all three relays are lit), then back to the Yard's lane
	out.append({"at": l.center_v(Vector2i(41, 30)), "action": "walk"})
	out.append({"at": l.center_v(Vector2i(41, 12)), "action": "walk"})
	out.append({"at": l.center_v(Vector2i(27, 14)), "action": "walk"})
	out.append({"at": l.center_v(Vector2i(25, 16)) + Vector3(0, 0, -1.8), "action": "console"})
	out.append({"at": l.center_v(Vector2i(41, 12)), "action": "walk"})
	out.append({"at": l.center_v(Vector2i(41, 25)), "action": "walk"})
	# North along the Yard's service lane to the doors
	out.append({"at": l.center_v(Vector2i(41, 25)), "action": "walk"})   # round the pond's west bank, never across it
	out.append({"at": l.center_v(Vector2i(45, 22)), "action": "walk"})
	out.append({"at": l.center_v(Vector2i(46, 14)), "action": "walk"})
	out.append({"at": l.center_v(Vector2i(38, 6)), "action": "walk"})
	out.append({"at": l.center_v(_nearest(l.find("p"), Vector2i(30, 5))), "action": "pack"})
	out.append({"at": waystone.position + Vector3(0, 0, 2.2), "action": "waystone"})
	# No "gate" step yet: the Crucible (R3-13) does not exist, so the opened door leads nowhere.
	return out
