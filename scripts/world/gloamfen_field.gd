class_name GloamfenField
extends FieldArea
## Region 2's field, Gloamfen (docs/PLAN-region2.md row 129): a drowned swamp. The portal pad at the
## south edge, a boardwalk north to Stilthome (Scout, stone, cleansing shrine), a boardwalk loop round
## the toxic Gloam Mere, and three spokes off the loop, each a jump course to a Bloom Idol:
##   north, the Lilyreach (Lily Steps), west, the Tanglewood (Root Bridges), east, the Sporefields
##   (Cap Run), plus an optional dead-tree course off the loop's south-west corner.
## Light all three idols and the causeway rises from the loop's north-east corner to the Hollow's
## gate (the dead giant tree). The Blight Siege (row 130) at the gate opens it: the arena is the NE
## corner (M maws, lanes 1-4, P plinths, S sap pods, the Wardheart on w).
## The map comes from tools/gloamfen_map.py (glyphs are listed there). The south edge is closed.

const ID := &"gloamfen"
const NAME := "Gloamfen"
const WAYSTONE_ID := &"waystone_hollow_gate"
const STILTHOME_STONE_ID := &"waystone_stilthome"
## Set on your first trip (step 550): until then the camp's portal glows for the place.
const SEEN := &"seen_gloamfen"
const MAP := [
	"###############################################",
	"##################..i...####..S..########3333M#",
	"##############...y...q..====.$..S....E...3.P..#",
	"##############.~~~~ffffffff~M11111111111w3...S#",
	"##############.~~~~ffffffff~...P.S.P..P..444M.#",
	"##############.~~~~ffffffff~M22222222222..P.S.#",
	"##############.~~~~ffffffff~~~~~~~~~~k~~~######",
	"##############.~~~~ffffffff~~~~~~~~~~k~~~######",
	"##############.~~~~~.......~~~~~~~~~~k~~~######",
	"##############.~~~~~.p..g..~~~~~~~~~~k~~~######",
	"##############.~~~~~.....e.~~~~~~~~~~k~~~######",
	"##############.~~~~~~~~,~~~~~~~~~~~~~k~~~.....#",
	"##############.~~~~~~~~,~~~~~~~~~~~~~k~~~..qi.#",
	"#####.....#,,,,,,,,,,,,,,,,,,,,,,,,,,p..y.....#",
	"#####..iq.y,.xx........e..g....xx..,##ffffffff#",
	"#####.....#,x.~~~~~~~~~~~~~~~~~~~.x,##ffffffff#",
	"#fffffffff#,.~~~~~~~~~~~~~~~~~~~~~.,##ffffffff#",
	"#fffffffff#,.~~~~~~~~~~~~~~~~~~~~~.,##........#",
	"#fffffffff#,.~~~~~~~~~~~~~~~~~~~~~.,##.....g..#",
	"#fffffffff#,.~~~~~~~~~~~~~~~~~~~~~.,##..t.....#",
	"#.......###,.~~~~~~~~~~~~~~~~~~~~~.,##......e.#",
	"#.g#..e.###,.~~~~~~~~~~~~~~~~~~~~~.,##.....t..#",
	"#..#....,,,,x~~~~~~~~~~~~~~~~~~~~~x,,,........#",
	"#..#..#.###,x~~~~~~~~~~~~~~~~~~~~~.,##.t......#",
	"#.o.....###,.~~~~~~~~~~~~~~~~~~~~~.,##...p....#",
	"#....#..###,.~~~~~~~~~~~~~~~~~~~~~.,##....t...#",
	"#...o#..###e.~~~~~~~~~~~~~~~~~~~~~.,##........#",
	"#.#..#..###,.~~~~~~~~~~~~~~~~~~~~~.,##..t.....#",
	"#.#.p...###,.~~~~~~~~~~~~~~~~~~~~~.,##$.....t.#",
	"#.....o.###,..~~~~~~~~~~~~~~~~~~~..,##........#",
	"#$......###,........xxx..........xx,###########",
	"##########,,,,,,,,,,,,,,,,,,,,,,,,,,###########",
	"###ffffffff,#####......,......#......##########",
	"###ffffffff######......,......#.....e##########",
	"###ffffffff######..h...,...u..#...n..##########",
	"###ffffffff######......p......#......##########",
	"###ffffffff######...e..,......#################",
	"###........######......,...g..#################",
	"###.$......############,#######################",
	"#######################,....###################",
	"#######################,..$.###################",
	"#######################,....###################",
	"#######################,#######################",
	"######################N,#######################",
	"#######################,#######################",
	"#######################,#######################",
	"#######################C#######################",
]
const ORIGIN_COL := 23
const TOP_Z := 315.0
const GATE_SHUT := "The Hollow's gate is smothered in blight. Wake the Wardheart at the waystone and hold it."
## The Blight Siege (row 130, GDD 09): 4 lanes (0 and 1 long from the west, 2 round the east wall, 3 the
## short rush lane), 6 waves (Hard adds one) about 20% bigger than Saltmere's, +10% starting sap.
## Wave 1 teaches one lane; no flood before wave 3; Sporewings (air) from 3, the Bogmarshal's burrowing
## column in 4 and 6, Leechling columns from 3 (they latch onto wards).
const SIEGE_START_SAP := 44
const SIEGE_ELITES := {2: "Gloomtoad", 3: "Brinecrab Sentinel"}
const SIEGE_WAVES := [
	[{"lane": 0, "kind": "Gristlehop", "count": 5}],
	[{"lane": 0, "kind": "Gristlehop", "count": 3}, {"lane": 1, "kind": "Gristlehop", "count": 3},
		{"lane": 3, "kind": "Gristlehop", "count": 2}],
	[{"lane": 0, "kind": "Gristlehop", "count": 4}, {"lane": 2, "kind": "Sporewing", "count": 2},
		{"lane": 3, "kind": "Leechling", "count": 4}],
	[{"lane": 1, "kind": "Bogmarshal", "count": 1, "burrow": true},
		{"lane": 1, "kind": "Gristlehop", "count": 3, "burrow": true},
		{"lane": 0, "kind": "Gloomtoad", "count": 1}, {"lane": 3, "kind": "Leechling", "count": 4}],
	[{"lane": 0, "kind": "Gloomtoad", "count": 1}, {"lane": 0, "kind": "Gristlehop", "count": 3},
		{"lane": 1, "kind": "Sporewing", "count": 2}, {"lane": 1, "kind": "Gristlehop", "count": 3},
		{"lane": 2, "kind": "Brinecrab Sentinel", "count": 1}, {"lane": 2, "kind": "Leechling", "count": 4},
		{"lane": 3, "kind": "Gristlehop", "count": 3}],
	[{"lane": 0, "kind": "Bogmarshal", "count": 1, "burrow": true},
		{"lane": 0, "kind": "Gristlehop", "count": 3, "burrow": true},
		{"lane": 1, "kind": "Gloomtoad", "count": 1}, {"lane": 1, "kind": "Sporewing", "count": 2},
		{"lane": 2, "kind": "Gristlehop", "count": 3}, {"lane": 2, "kind": "Leechling", "count": 4},
		{"lane": 3, "kind": "Brinecrab Sentinel", "count": 1}, {"lane": 3, "kind": "Gristlehop", "count": 2}],
]
const SCOUT_LINES: Array[String] = [
	"Scout Wren: Stilthome is what the fen left of a village. The mere is toxic: don't wade it, and mind the bubbling pools along its edge.",
	"Scout Wren: Three spokes leave the boardwalk loop: north to the lilies, west into the Tanglewood, east to the spore flats. Each ends at a Bloom Idol.",
	"Scout Wren: Clear an idol's guards and touch it. Light all three and the moat drains: a causeway rises to the dead tree and the Hollow.",
	"Scout Wren: The courses are jumps over bad water. A fall costs you some health and a sting of poison, and puts you back on the last solid pad.",
	"Scout Wren: Roots grab and Bind. Spore traps hiss before they burst. Poison reads green: the shrine here cleanses it.",
]
## Recipe by pack cell (col, row): the order a typical route meets them (Encounter.SETS.gloamfen).
## Cells are Vector2i(column, row) as TileLayout.find returns them.
const PACK_AT := {
	Vector2i(23, 35): "fen_skirmish",     # Stilthome
	Vector2i(21, 9): "fen_kill_zone",     # the Lilyreach's first island
	Vector2i(41, 24): "fen_crossfire",    # the Sporefields
	Vector2i(4, 28): "fen_guard",         # the Tanglewood
	Vector2i(37, 13): "fen_warband",      # the causeway's foot
}
## Each idol's guard pack, by the guard cell.
const GUARD_AT := {Vector2i(21, 2): "fen_skirmish", Vector2i(8, 14): "fen_burrow_ambush", Vector2i(43, 12): "fen_guard"}
## Toxic pools round the Lilyreach island pack (its kill zone).
const KILL_ZONE_POOLS := [Vector2i(23, 9), Vector2i(22, 10), Vector2i(20, 8), Vector2i(25, 10)]
## Step 142 (docs/PLAN-region2.md "Gloamfen look"): murk from fog, value and saturation, never a
## darker sun. Grey-teal fog with only a hint of green, height mist over the mere and low ground.
const LOOK := {
	"background": Color(0.4, 0.46, 0.44), "fog_color": Color(0.42, 0.5, 0.46), "fog_density": 0.006,
	"fog_sun_scatter": 0.08, "fog_height": 0.2, "fog_height_density": 0.3,
	# Step 191: Blightroot Hollow's murk: olive-grey, not green (its glowcaps already light it green),
	# at the Spire fog's value; only the colour changes, never the dungeon's light or density.
	"dungeon_fog_color": Color(0.09, 0.1, 0.08), "dungeon_background": Color(0.06, 0.065, 0.05),
}
## Olive and peat, low saturation; purple-black water with olive shallows; no white or red flowers.
const THEME := {
	"grass": Color(0.21, 0.25, 0.14), "dry": Color(0.26, 0.24, 0.17), "earth": Color(0.2, 0.16, 0.12),
	"sand": Color(0.3, 0.3, 0.24), "shore_grass": Color(0.2, 0.23, 0.14),
	"rock": Color(0.27, 0.27, 0.25), "strata": Color(0.21, 0.21, 0.2), "cliff_grass": Color(0.18, 0.22, 0.12),
	"water_deep": Color(0.08, 0.05, 0.1), "water_shallow": Color(0.2, 0.21, 0.12), "riverbed": Color(0.06, 0.05, 0.05),
	"wood": Color(0.27, 0.23, 0.17), "bark": Color(0.17, 0.15, 0.12),
	"leaves": [Color(0.2, 0.24, 0.13), Color(0.27, 0.27, 0.15), Color(0.22, 0.22, 0.12), Color(0.36, 0.4, 0.14)],
	"tuft": Color(0.22, 0.25, 0.13), "reeds": Color(0.33, 0.32, 0.19),
	"flowers": [Color(0.75, 0.85, 0.45), Color(0.55, 0.42, 0.7), Color(0.62, 0.5, 0.78)],
	"ruin": Color(0.28, 0.29, 0.28), "vein": Color(0.3, 0.65, 1.0),
	"cliff_tree_share": 0.3, "trees": FieldKit.SWAMP_TREES,
	"wet": 1.0,   # step 180: mud shores, standing puddles and wet ruts (ground.gdshader `wet`)
}
## The richer look (step 640, PLAN-environments section 9), Saltmere's system in the fen's own stuff: relief on peat and rock,
## mossy crags, grass in drifts with moss cushions and sedge, ferns, reed beds, and trees hung with moss.
const RICH := {
	"relief": Rect2(-220.0, TOP_Z - 90.0, 440.0, 430.0), "stone_tone": 0.42, "drift_tries": 34, "cliffs": FieldKit.CRAGS,
	"leaves": [Color(0.31, 0.36, 0.19), Color(0.37, 0.37, 0.21), Color(0.33, 0.33, 0.18), Color(0.42, 0.45, 0.2)],
	"tuft": Color(0.27, 0.31, 0.15),
	"moor": {&"moss": [Color(0.17, 0.23, 0.09), Color(0.4, 0.38, 0.2)], &"sedge": [Color(0.25, 0.27, 0.13), Color(0.38, 0.33, 0.19)]},
	"tall": {&"fern": [Color(0.15, 0.23, 0.09)], &"drygrass": [Color(0.32, 0.31, 0.17), Color(0.4, 0.35, 0.22)],
		&"reed": [Color(0.27, 0.31, 0.15), Color.WHITE, Color(0.2, 0.13, 0.08)]},
	"fights": "paze$MPSw1234qnuhi",     # the shared list, and the fen's guards, nest, shrine, huts and idols
}
## Dressing keep-outs (step 142): nothing within these of a pack/event/nest/siege cell (the arenas),
## a hazard cell, a siege lane or a jump course's pool; nothing at all on track cells.
const ARENA_KEEP := 9.0
const HAZARD_KEEP := 4.5
const PATH_CHARS := ",CE=kN"
## The Lantern Rite (step 572): the meadow west of the track, before the boardwalk.
const ORDEAL_CELL := Vector2i(20, 32)
const WATER_Y := -0.45

signal causeway_risen
signal idol_lit(idol: BloomIdol, lit: int)

var courses := {}                       # key -> JumpCourse
var idols: Array[BloomIdol] = []
var idol_walls := {}                    # idol -> [FenWall, cell]
var withered := {}                      # cells (Vector2i) of walls that have withered
var causeway_up := false
var leaf_ride: MereRide                 # step 623: the leaf skimmer, always there
var nest_clusters: Array[EggCluster] = []
var nest_guard: Array[Enemy] = []
var hazards: Array[FloorHazard] = []
var shrine: EventProp
var _causeway_walls: Array[Node] = []
var _planks: Array[Node3D] = []
var _causeway_sign: Label3D


func map_rows() -> Array:
	return MAP


func origin_col() -> int:
	return ORIGIN_COL


func bottom_z() -> float:
	return TOP_Z + (MAP.size() - 1) * TileLayout.CELL


func _init() -> void:
	theme = THEME.duplicate()
	if rich_look:
		theme.merge(RICH, true)
		theme.trees = FieldKit.FEN_TREES
		batch_square = 55.0     # its many kinds of dressing cost draw calls: larger squares, fewer of them


static func make_layout() -> TileLayout:
	return TileLayout.new(MAP, ORIGIN_COL, TOP_Z + (MAP.size() - 1) * TileLayout.CELL, "")


func hunt_kinds() -> Array:
	return ["Gloomtoad", "Bogmarshal", "Brinecrab Sentinel"]


## Cells that stop the player and the nav: the course pools (the jumps cross them), the root walls
## until they wither, and the causeway until it rises.
func is_blocked_char(ch: String) -> bool:
	return "#~Tvfyk".contains(ch)


func walkable(c: int, r: int) -> bool:
	var ch := layout.at(c, r)
	if ch == "y":
		return withered.has(Vector2i(c, r))
	if ch == "k":
		return causeway_up
	return not is_blocked_char(ch)


func surface_at(p: Vector3) -> String:
	if layout != null:
		var c := layout.cell_of(p)
		if layout.at(c.x, c.y) == "k":
			return "wood" if causeway_up else "water"
	return super.surface_at(p)


## No grass growing out of a toxic pool (step 180): its cell and the bank round it stay bare.
var _pool_spots: Array[Vector3] = []


func _grass_ok(at: Vector3) -> bool:
	if _pool_spots.is_empty():
		for c in KILL_ZONE_POOLS + Array(layout.find("x")):
			_pool_spots.append(layout.center_v(c))
	for o in _pool_spots:
		if absf(at.x - o.x) < 4.0 and absf(at.z - o.z) < 4.0:
			return false
	return true


## Nor a drift or a tall plant over a trap: roots, spore traps and pools stay in plain sight (step 640).
func _drift_ok(at: Vector3) -> bool:
	if not _grass_ok(at):
		return false
	for h in hazards:
		if is_instance_valid(h) and Vector2(h.position.x - at.x, h.position.z - at.z).length() < maxf(h.size.x, h.size.y) * 0.5 + 1.0:
			return false
	return true


func _populate() -> void:
	for cell in layout.find("p"):
		_pack_recipe(layout.center_v(cell), PACK_AT[cell])
	for cell in KILL_ZONE_POOLS:
		_hazard(FloorHazard.Kind.TOXIC, cell)
	for cell in layout.find("x"):
		_hazard(FloorHazard.Kind.TOXIC, cell)
	FloorHazard.join_pools(hazards.filter(func(h): return h.kind == FloorHazard.Kind.TOXIC))
	for cell in layout.find("t"):
		_hazard(FloorHazard.Kind.POISON, cell)
	for cell in layout.find("o"):
		if _roots_ok(layout.center_v(cell)):
			_hazard(FloorHazard.Kind.ROOTS, cell)
	for cell in layout.find("$"):
		_chest(layout.center_v(cell), "field_chest").rotation.y = PI
	var shards := [16, 18, 20, 16, 18]
	var gs := layout.find("g")
	for i in gs.size():
		_bloom(layout.center_v(gs[i]), shards[i % shards.size()])
	_npc(layout.center_v(layout.find("N")[0]) + Vector3(0.5, 0, 0), "Scout Wren", Color(0.4, 0.5, 0.4), SCOUT_LINES, &"scout_wren")
	_build_stones()
	_build_shrine()
	_build_nest()
	_build_courses()
	_build_ride()
	_build_idols()
	_build_causeway()
	_stilts()
	_build_mist()
	_gate()
	_signpost()
	_build_siege()
	place_ordeal(OrdealLanternRite.new(), layout.center_v(ORDEAL_CELL) + Vector3(0, 0, -1.4), Vector2(14, 11))   # step 572


## On Normal no Rootstalker shares a room with grasping roots (the Bind rule): roots only where no pack
## or event spot that can hold one is near.
func _roots_ok(at: Vector3) -> bool:
	if mode > Enums.Mode.NORMAL:
		return true
	for ch in ["p", "q", "e"]:
		for c in layout.find(ch):
			var v := layout.center_v(c)
			if Vector2(v.x - at.x, v.z - at.z).length() < 16.0:
				return false
	return true


func _hazard(kind: FloorHazard.Kind, cell: Vector2i) -> void:
	var h := FloorHazard.make(kind, layout.center_v(cell), Vector2(5.0, 5.0), 0.0, mode)
	h.position.y = 0.0
	add_child(h)
	hazards.append(h)
	_map_rect(h.position, h.size, "mire")


func _build_stones() -> void:
	waystone = Waystone.new()
	waystone.stone_id = WAYSTONE_ID
	waystone.display_name = "Waystone: Hollow Gate"
	waystone.position = layout.center_v(layout.find("w")[0])
	add_child(waystone)
	waystone.attuned.connect(func(s, p): waystone_attuned.emit(s, p))
	waystone.travel.connect(func(s, p): waystone_travel.emit(s, p))
	# Stilthome's stone only carries you home (its own saved id; the Realm Portal knows the gate stone).
	var st := Waystone.new()
	st.stone_id = STILTHOME_STONE_ID
	st.display_name = "Waystone: Stilthome"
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


## The Leechling nest on the loop: three egg clusters that pulse when you come near, then hatch.
func _build_nest() -> void:
	var at := layout.center_v(layout.find("n")[0])
	var lvl := Difficulty.enemy_level(zone_min, zone_max, entry_level, mode)
	for i in 3:
		var a := TAU * i / 3.0
		nest_clusters.append(EggCluster.place(self, at + Vector3(cos(a), 0, sin(a)) * 2.2, "Leechling", 3, lvl, mode, &"nest"))
	nest_guard = _pack(at + Vector3(0, 0, 4.0), ["Hexlantern"], "never")


func nest_cleared() -> bool:
	for c in nest_clusters:
		if c.phase == EggCluster.Phase.DORMANT or c.phase == EggCluster.Phase.PULSING:
			return false
		for e in c.hatchlings:
			if is_instance_valid(e) and not e.is_dead():
				return false
	return nest_guard.all(func(e): return not is_instance_valid(e) or e.is_dead())


func _physics_process(_delta: float) -> void:
	if nest_clusters.is_empty():
		return
	for p in get_tree().get_nodes_in_group("players"):
		for c in nest_clusters:
			if c.phase == EggCluster.Phase.DORMANT and Vector2(c.global_position.x - p.global_position.x,
					c.global_position.z - p.global_position.z).length() < 9.0:
				c.arm()


func _course_origin(key: String) -> Vector3:
	var s: Dictionary = GloamfenCourses.SITES[key]
	return layout.center_v(Vector2i(s.cols[0], s.rows[1])) + Vector3(-2.5, 0, 2.5)


## Where the bot stands to walk up a course's start ramp (world).
func course_approach(key: String) -> Vector3:
	return _course_origin(key) + GloamfenCourses.RAMP_BASE[key]


func _build_courses() -> void:
	for key in GloamfenCourses.SITES:
		var c := GloamfenCourses.build(key)
		c.position = _course_origin(key)
		add_child(c)
		courses[key] = c
		var sz := GloamfenCourses.size_of(key)
		_map_rect(c.position + Vector3(sz.x * 0.5, 0, -sz.y * 0.5), sz, "water")


## The signature ride (step 623) down the mere beside the west shore, clear of waysides at its two landings.
func _build_ride() -> void:
	leaf_ride = MereRide.new()
	add_child(leaf_ride)
	leaf_ride.set_up(self)
	rides.append(leaf_ride)
	for end in 2:
		var at: Vector3 = leaf_ride.landing_at(end) + MereRide.LANDINGS[end] * 3.0
		_keep.append(at)
		keep_waysides_out(Rect2(at.x - 6.0, at.z - 6.0, 12.0, 12.0))


func _nearest(cells: Array, to: Vector2i) -> Vector2i:
	var best: Vector2i = cells[0]
	for c in cells:
		if Vector2(c - to).length() < Vector2(best - to).length():
			best = c
	return best


func _build_idols() -> void:
	# In the map's reading order: north, east, west (step 546: the last two had each other's names).
	var names := ["Lily Idol", "Spore Idol", "Root Idol"]
	var cells := layout.find("i")
	for i in cells.size():
		var idol := BloomIdol.new()
		idol.idol_name = names[i % names.size()]
		idol.position = layout.center_v(cells[i])
		add_child(idol)
		idols.append(idol)
		var q := _nearest(layout.find("q"), cells[i])
		idol.guards = _pack_recipe(layout.center_v(q), GUARD_AT[q])
		var wall_cell := _nearest(layout.find("y"), cells[i])
		var wall := FenWall.new()
		wall.position = layout.center_v(wall_cell)
		add_child(wall)
		idol_walls[idol] = [wall, wall_cell]
		idol.lit_up.connect(_on_idol_lit)


func lit_count() -> int:
	return idols.filter(func(i): return i.lit).size()


func _on_idol_lit(idol: BloomIdol) -> void:
	var w: Array = idol_walls[idol]
	w[0].wither()
	withered[w[1]] = true
	idol_lit.emit(idol, lit_count())
	_say_causeway()
	field_event.emit(&"idol", idol_line(idol), idol.position)
	if lit_count() == idols.size():
		_raise_causeway()


## Step 546: what lighting an idol did, and which are left (it said nothing at all).
const IDOL_WAY := {"Lily Idol": "north, past the lilies", "Spore Idol": "east, in the spore flats", "Root Idol": "west, in the Tanglewood"}


func idol_line(idol: BloomIdol) -> String:
	if lit_count() == idols.size():
		return "All three idols are lit. A causeway rises from the boardwalk's north-east corner, to the Hollow's gate."
	var left: Array = idols.filter(func(i): return not i.lit).map(func(i): return IDOL_WAY[i.idol_name])
	return "The %s wakes, and the roots across the way back wither. %d of 3 lit. Still dark: %s. They go dark if you leave Gloamfen." % [
		idol.idol_name, lit_count(), "; ".join(left)]


## The sign at the causeway's foot: why there is no way over yet.
func _say_causeway() -> void:
	if _causeway_sign == null:
		return
	_causeway_sign.visible = lit_count() < idols.size()
	_causeway_sign.text = "Sunken causeway\nBloom Idols lit: %d of %d" % [lit_count(), idols.size()]


## Walls over the water until the idols are all lit; then planks rise and the walls go.
func _build_causeway() -> void:
	for cell in layout.find("k"):
		var at := layout.center_v(cell)
		_wall(at + Vector3(0, 3.0, 0), Vector3(5.0, 6.0, 5.0))
		_causeway_walls.append(get_child(get_child_count() - 1))
		var plank := StaticBody3D.new()
		plank.position = at + Vector3(0, -1.2, 0)
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(4.2, 0.3, 5.0)
		m.mesh = bm
		m.material_override = EnvMaterials.flat(THEME.wood)
		plank.add_child(m)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(4.2, 0.3, 5.0)
		cs.shape = sh
		cs.disabled = true
		plank.add_child(cs)
		plank.visible = false
		add_child(plank)
		_planks.append(plank)
	var foot := layout.center_v(layout.find("k")[-1])   # the cell you would step onto first, from the loop
	_causeway_sign = Interactable.label(self, "", Color(0.8, 1.0, 0.75), 2.6, 44)
	_causeway_sign.position = foot + Vector3(0, 1.5, 2.2)
	_say_causeway()


func _raise_causeway() -> void:
	if causeway_up:
		return
	causeway_up = true
	for b in _causeway_walls:
		b.queue_free()
	_causeway_walls.clear()
	for p in _planks:
		p.visible = true
		for c in p.get_children():
			if c is CollisionShape3D:
				c.set_deferred("disabled", false)
		if is_inside_tree():
			create_tween().tween_property(p, "position:y", -0.15, 1.5)
		else:
			p.position.y = -0.15
	causeway_risen.emit()


## Stilthome's stilt huts (art/field/stilt_hut*.glb): crooked stilts, plank walls, thatch roofs and
## ladders round the waystone; the one nearest the cleansing shrine carries an aether-blue lantern
## (safe light). A cylinder under each floor stops you walking under it.
func _stilts() -> void:
	var c := layout.center_v(layout.find("h")[0])
	var offs := [Vector3(-7, 0, -5), Vector3(8, 0, 5), Vector3(-8, 0, 7)]
	var yaws := [0.25, -0.4, 0.6]
	for i in offs.size():
		var at: Vector3 = c + offs[i]
		var id := &"stilt_hut_lamp" if i == 1 else &"stilt_hut"
		var mesh := FieldKit.mesh(id, THEME) if FieldKit.has(id) else null
		if mesh:
			var m := MeshInstance3D.new()
			m.mesh = mesh
			m.position = at
			m.rotation.y = yaws[i]
			add_child(m)
		else:
			for dx in [-1.4, 1.4]:
				for dz in [-1.4, 1.4]:
					_mesh_box("post", EnvMaterials.flat(THEME.bark), at + Vector3(dx, 1.2, dz), Vector3(0.25, 2.4, 0.25))
			_mesh_box("floor", EnvMaterials.flat(THEME.wood), at + Vector3(0, 2.4, 0), Vector3(3.6, 0.2, 3.6))
		_solid_cylinder(at, 2.0 if i == 1 else 2.6, 2.4)   # legs and ladder stand ~2.6 m out (step 279); the lamp hut keeps 2.0, the stone is beside it
		_keep.append(at)
	_stilt_walk(c + offs[0], c + offs[2])


## A sagging rope walkway slung between two huts at floor height, and a snapped boardwalk end under
## each of its ends. Scenery only (no collider, above head height; paths stay clear).
func _stilt_walk(a: Vector3, b: Vector3) -> void:
	if not (FieldKit.has(&"rope_walk") and FieldKit.has(&"boardwalk_end")):
		return
	var d := b - a
	d.y = 0.0
	var span := d.length() - 3.7
	if span < 2.0:
		return
	var along := d.normalized()
	var yaw := atan2(-along.z, along.x)   # the model runs along +x
	var turned := Basis(Vector3.UP, yaw).scaled(Vector3(span / 8.0, 1.0, 1.0))
	var mid := (a + b) * 0.5
	mid.y = 2.5
	_add("rope_walk", FieldKit.mesh(&"rope_walk", THEME), null, Transform3D(turned, mid))
	_count("rope_walk")
	for k in 2:
		var hut := a if k == 0 else b
		var face := along if k == 0 else -along
		var pos := hut + face * 3.3
		pos.y = 0.0
		var ty := atan2(-face.z, face.x) + PI
		_add("boardwalk_end", FieldKit.mesh(&"boardwalk_end", THEME), null, Transform3D(Basis(Vector3.UP, ty), pos))
		_count("boardwalk_end")


# --- Mist cards (step 248) --------------------------------------------------------------------------
## Flat, static, soft-edged cards low over the open water of the Gloam Mere and the Lilyreach. Not
## volumetric fog: no motion, no ghosting. Each fades out where it meets geometry (depth) and near the
## camera, stays under 1 m (the boardwalk and every path stay clear) and sits only on cells whose
## neighbours are all water.
const MIST_SHADER := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 tint = vec3(0.62, 0.7, 0.66);
uniform float strength = 0.17;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
varying float view_z;
void vertex() { view_z = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z; }
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float edge = clamp(1.0 - dot(q, q), 0.0, 1.0);
	float rings = 0.8 + 0.2 * sin(q.x * 5.0 + q.y * 3.0);
	float d = texture(depth_tex, SCREEN_UV).x;
	vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float scene_z = -p.z / p.w;
	float soft = clamp((scene_z - view_z) / 0.8, 0.0, 1.0);
	float near = clamp((view_z - 4.0) / 10.0, 0.0, 1.0);
	ALBEDO = tint;
	ALPHA = strength * edge * edge * rings * soft * near;
}
"""


func _build_mist() -> void:
	var sh := Shader.new()
	sh.code = MIST_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.render_priority = -1
	var plane := PlaneMesh.new()
	plane.size = Vector2(1, 1)
	var dice := RandomNumberGenerator.new()
	dice.seed = 248
	for cell in layout.find("~"):
		var inside := true
		for dc in range(-1, 2):
			for dr in range(-1, 2):
				if layout.at(cell.x + dc, cell.y + dr) not in ["~", "f"]:
					inside = false
		if not inside:
			continue
		var at := layout.center_v(cell)
		for k in 2:   # two layers, offset, so the cover is uneven
			var o := Vector3(dice.randf_range(-1.6, 1.6), 0.0, dice.randf_range(-1.6, 1.6))
			var s := dice.randf_range(6.5, 9.0)
			var turn := dice.randf() * TAU
			var up := dice.randf_range(0, 0.15)
			if leaf_ride != null and leaf_ride.covers(at + o, s * 0.3):
				continue   # the ride's lane stays easy to read
			var xf := Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(s, 1.0, s)),
				at + o + Vector3(0, 0.35 + k * 0.3 + up, 0))
			_add("mist", plane, mat, xf)
			_count("mist")


# --- Swamp dressing (step 142, docs/PLAN-region2.md "Gloamfen look") ------------------------------

var _arena_pts: Array[Vector3] = []
var _hazard_pts: Array[Vector3] = []


## Reeds and cattails with mud along every shore, lily pads, scum and sunk logs on the still water
## by the banks, dead moss-hung trees against the rock, stumps, and glowcaps lining the track, the
## course ramps and the idol approaches. Nothing on the track, the pools or within the pack arenas.
func _build_dressing() -> void:
	_arena_pts.clear()
	_hazard_pts.clear()
	for ch in ["p", "q", "e", "n", "M", "P", "S", "w"]:   # packs, events, the nest, the Blight Siege arena
		for cell in layout.find(ch):
			_arena_pts.append(layout.center_v(cell))
	for ch in ["x", "t", "o", "f", "y", "1", "2", "3", "4"]:   # hazards, pools, root walls, siege lanes
		for cell in layout.find(ch):
			_hazard_pts.append(layout.center_v(cell))
	var foliage := EnvMaterials.foliage(Color.WHITE, 0.1, 0.6)
	var pad_mat := EnvMaterials.foliage(Color.WHITE, 0.02, 0.9)
	var head_mat := EnvMaterials.flat(Color(0.24, 0.15, 0.09))
	var bud_mat := EnvMaterials.flat(Color(0.62, 0.5, 0.78))
	var mud := EnvMaterials.flat(Color(0.2, 0.16, 0.11), Color.BLACK, 0.0, 0.6)
	var scum := EnvMaterials.flat(Color(0.45, 0.5, 0.2), Color.BLACK, 0.0, 0.95)
	var cap_stem := FieldKit.part(&"glowcap", "grass")
	var cap_top := FieldKit.part(&"glowcap", "cap")
	var cap_mat := FieldKit.material("cap", THEME)
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for r in layout.height:
		for c in layout.width:
			if layout.at(c, r) != ".":
				continue
			var p := layout.center(c, r)
			var in_arena := not _dress_ok(p, ARENA_KEEP, 0.0)
			var near_hazard := not _dress_ok(p, 0.0, HAZARD_KEEP)
			for d in dirs:
				var n: Vector2i = Vector2i(c, r) + d
				var nch := layout.at(n.x, n.y)
				var edge := p + Vector3(d.x, 0, d.y) * 2.1
				var side := Vector3(-d.y, 0, d.x)
				if nch == "~" and not in_arena and not near_hazard:
					_shore(edge, side, Vector3(d.x, 0, d.y), foliage, head_mat, pad_mat, bud_mat, mud, scum)
				elif PATH_CHARS.contains(nch) and nch != "k" and cap_top and not in_arena and not near_hazard \
						and rng.randf() < 0.45:
					_glowcaps(p + Vector3(d.x, 0, d.y) * 1.7 + side * rng.randf_range(-1.6, 1.6), cap_stem, cap_top, foliage, cap_mat)
				elif nch == "#" and not in_arena and not near_hazard and rng.randf() < 0.3:
					var at := p + Vector3(d.x, 0, d.y) * 1.6 + side * rng.randf_range(-1.5, 1.5)
					if _clear(at, 2.0):
						_tree(at, rng.randf_range(0.85, 1.15), true)
						_keep.append(at)
			if not in_arena and not near_hazard and rng.randf() < 0.07 and FieldKit.has(&"stump"):
				var at := p + Vector3(rng.randf_range(-1.8, 1.8), 0, rng.randf_range(-1.8, 1.8))
				if _clear(at, 1.2) and not (leaf_ride != null and leaf_ride.lands_near(at, 1.4)):
					var k := rng.randf_range(0.8, 1.2)
					_add("stump", FieldKit.mesh(&"stump", THEME), null, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(k, k, k)), at))
					_solid_cylinder(at, 0.42 * k, 0.6 * k, false)   # knee-high: shots pass over it
					_keep.append(at)
					_count("stump")
	# The jump courses' ramps and the idols' approaches: glowcaps guide the eye in.
	if cap_top:
		for key in GloamfenCourses.SITES:
			var a := course_approach(key)
			for sgn in [-1.0, 1.0]:
				_glowcaps(a + Vector3(2.2 * sgn, 0, 0.6), cap_stem, cap_top, foliage, cap_mat)
		for cell in layout.find("i"):
			var idol := layout.center_v(cell)
			var placed := 0
			for k in 8:
				var a := TAU * k / 8.0
				var at := idol + Vector3(cos(a), 0, sin(a)) * 4.0
				var cl := layout.cell_of(at)
				if placed < 3 and layout.at(cl.x, cl.y) == "." and _dress_ok(at, 6.0, 3.0) and _clear(at, 0.6):
					_glowcaps(at, cap_stem, cap_top, foliage, cap_mat)
					placed += 1


## Outside every pack arena (`arena` m) and hazard/pool cell (`hazard` m).
func _dress_ok(p: Vector3, arena: float, hazard: float) -> bool:
	for a in _arena_pts:
		if Vector2(a.x - p.x, a.z - p.z).length() < arena:
			return false
	for h in _hazard_pts:
		if Vector2(h.x - p.x, h.z - p.z).length() < hazard:
			return false
	return true


## One stretch of bank: a mud strip, cattails along it, and on the water beyond lily pads, scum or
## a half-sunk log.
func _shore(edge: Vector3, side: Vector3, out: Vector3, foliage: Material, head_mat: Material, pad_mat: Material,
		bud_mat: Material, mud: Material, scum: Material) -> void:
	var yaw := atan2(side.x, side.z)
	if not theme.has("relief"):     # the relief's own mud reads better than these flat plates
		_add("mud", _unit_cylinder(), mud, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(4.4, 0.03, 1.3)),
		edge - out * 0.5 + Vector3(0, 0.01, 0)))
	var reeds := FieldKit.part(&"cattail", "grass")
	var heads := FieldKit.part(&"cattail", "bark")
	if reeds:
		for i in rng.randi_range(2, 3):
			var at := edge + side * rng.randf_range(-2.2, 2.2) + out * rng.randf_range(-0.2, 0.4)
			if not _clear(at, 0.8):
				continue
			var k := rng.randf_range(0.8, 1.25)
			var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(k, k, k)), at)
			_add("cattail", reeds, foliage, xf, (THEME.reeds as Color).lightened(rng.randf_range(-0.12, 0.1)))
			_add("cattail_head", heads, head_mat, xf)
			_count("cattail")
	var w := edge + out * rng.randf_range(2.4, 3.6) + side * rng.randf_range(-1.6, 1.6)
	w.y = WATER_Y + 0.02
	if leaf_ride != null and leaf_ride.covers(w, 1.0):
		return   # nothing on the ride's lane that is not part of it
	var roll := rng.randf()
	if roll < 0.4 and FieldKit.has(&"lily_pad"):
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.9, 1.4)), w)
		_add("lily", FieldKit.part(&"lily_pad", "pad"), pad_mat, xf, Color(0.24, 0.3, 0.14).lightened(rng.randf_range(-0.1, 0.1)))
		if rng.randf() < 0.4:
			_add("lily_bud", FieldKit.part(&"lily_pad", "cap"), bud_mat, xf)
		_count("lily")
	elif roll < 0.72:
		_add("scum", _unit_cylinder(), scum, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(
			Vector3(rng.randf_range(1.6, 3.0), 0.01, rng.randf_range(1.0, 2.0))), w))
		_count("scum")
	elif roll < 0.82 and FieldKit.has(&"sunk_log"):
		_add("sunk_log", FieldKit.mesh(&"sunk_log", THEME), null, Transform3D(Basis(Vector3.UP, yaw + rng.randf_range(-0.5, 0.5)), w))
		_count("sunk_log")


## A glowcap cluster (no collision), turned and sized at random.
func _glowcaps(at: Vector3, stem: Mesh, top: Mesh, foliage: Material, cap_mat: Material) -> void:
	if not _clear(at, 0.6):
		return
	var k := rng.randf_range(0.8, 1.3)
	var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(k, k, k)), _on_ground(at) - Vector3(0, 0.05, 0))
	if stem:
		_add("glowcap_stem", stem, foliage, xf, Color(0.62, 0.6, 0.48))
	_add("glowcap", top, cap_mat, xf)
	_count("glowcap")


## The Hollow's gate: a dead giant tree. Its door is shut until the Blight Siege (row 130) is won.
func _gate() -> void:
	var e := layout.center_v(layout.find("E")[0])
	var bark := EnvMaterials.flat(THEME.bark)
	for s in [-1.0, 1.0]:
		_mesh_box("trunk", bark, e + Vector3(5.5 * s, 8.0, 1.0), Vector3(4.5, 16.0, 4.5))
		_wall(e + Vector3(5.5 * s, 8.0, 1.0), Vector3(4.5, 16.0, 4.5), true)
		_mesh_box("root", bark, e + Vector3(8.5 * s, 1.0, 3.5), Vector3(5.0, 2.0, 2.0))
	_mesh_box("lintel", bark, e + Vector3(0, 12.0, 1.0), Vector3(14.0, 3.0, 4.0))
	gate_door = DungeonDoor.new()
	gate_door.action_text = "enter Blightroot Hollow"
	gate_door.title = "Blightroot Hollow"
	gate_door.frame_color = THEME.bark
	gate_door.position = e + Vector3(0, 0, -0.6)
	gate_door.depth = 1.7
	add_child(gate_door)
	gate_door.set_lock(GATE_SHUT)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.6, 0.9, 0.4)
	glow.light_energy = 1.6
	glow.omni_range = 12.0
	glow.position = e + Vector3(0, 5.0, 3.0)
	add_child(glow)
	_keep.append(e)


## The Blight Siege (row 130): built from the arena's cells, the waystone is its Wardheart.
func _build_siege() -> void:
	siege = GateSiege.new()
	siege.mode = mode
	# Steps 201/209: the siege keeps the plain band (no level bonus); its own knobs scale it by mode.
	var band: Vector2i = def.field_band if def != null else Vector2i(zone_min, zone_max)
	siege.zone_min = band.x
	siege.zone_max = band.y
	siege.entry_level = entry_level
	var slot: Dictionary = (def if def != null else RegionDef.gloamfen()).siege
	siege.waves = slot.waves
	siege.phase_elites = slot.phase_elites
	siege.heart_kind = slot.heart
	siege.expected_lanes = slot.lanes
	siege.start_sap = slot.get("start_sap", GateSiege.START_SAP)
	siege.flood_lanes = slot.get("flood", false)
	siege.flag = (def if def != null else RegionDef.gloamfen()).siege_flag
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


## Bot and test shortcut (`--at siege`): the three idols lit and the causeway up, the player at its end.
func skip_to_siege() -> void:
	for idol in idols:
		if not idol.lit:
			idol.lit = true
			_on_idol_lit(idol)


func siege_arrival() -> Vector3:
	return layout.center_v(Vector2i(37, 5))


func face_keep_out() -> Rect2:
	var e := layout.center_v(layout.find("E")[0])
	return Rect2(e.x - 17.0, e.z - 8.0, 35.0, 11.0)


func _signpost() -> void:
	var c := layout.center_v(layout.find("C")[0])
	var at := c + Vector3(-2.0, 0, -1.0)
	var wood := EnvMaterials.flat(THEME.wood)
	_mesh_box("post", wood, at + Vector3(0, 1.1, 0), Vector3(0.18, 2.2, 0.18))
	_mesh_box("sign", wood, at + Vector3(0.1, 1.85, 0), Vector3(1.5, 0.4, 0.08))
	var l := Interactable.label(self, "%s · north to Stilthome" % NAME, Color(0.85, 0.95, 0.7), 2.5, 40)
	l.position = at + Vector3(0, 2.5, 0)


func return_point() -> Vector3:
	return layout.center_v(layout.find("E")[0]) + Vector3(0, 0.1, 4.5)


## The bot's route: Stilthome, the nest, then each spoke (pack, event, chest, bloom, the course, the
## idol's guards, the idol, home through its withered wall), the optional course, the causeway and gate.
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
	out.append({"at": l.center_v(l.find("N")[0]) + Vector3(-1.2, 0, 0.6), "action": "talk"})
	out.append({"at": l.center_v(_nearest(l.find("p"), Vector2i(23, 35))), "action": "pack"})
	out.append({"at": l.center_v(l.find("h")[0]) + Vector3(0, 0, 2.2), "action": "stone"})
	out.append({"at": l.center_v(_nearest(l.find("g"), Vector2i(27, 37))) + west, "action": "bloom"})
	ev_near.call(Vector2i(20, 36), 8.0)
	out.append({"at": l.center_v(_nearest(l.find("$"), Vector2i(26, 40))) + front, "action": "chests"})
	out.append({"at": l.center_v(l.find("n")[0]) + Vector3(0, 0, 6.0), "action": "nest"})
	# West: the Tanglewood
	out.append({"at": l.center_v(_nearest(l.find("p"), Vector2i(4, 28))), "action": "pack"})
	ev_near.call(Vector2i(6, 21), 8.0)
	ev_near.call(Vector2i(11, 26), 3.0)
	out.append({"at": l.center_v(_nearest(l.find("g"), Vector2i(2, 21))) + west, "action": "bloom"})
	out.append({"at": l.center_v(_nearest(l.find("$"), Vector2i(1, 30))) + front, "action": "chests"})
	out.append({"at": course_approach("roots"), "action": "walk"})
	out.append_array(courses["roots"].bot_waypoints())
	out.append({"at": l.center_v(_nearest(l.find("i"), Vector2i(7, 14))) + Vector3(2.0, 0, 0), "action": "idol"})
	out.append({"at": l.center_v(Vector2i(11, 14)), "action": "walk"})
	# North: the Lilyreach
	out.append({"at": l.center_v(Vector2i(23, 13)), "action": "walk"})
	out.append({"at": l.center_v(_nearest(l.find("p"), Vector2i(21, 9))), "action": "pack"})
	out.append({"at": l.center_v(_nearest(l.find("g"), Vector2i(24, 9))) + west, "action": "bloom"})
	ev_near.call(Vector2i(25, 10), 6.0)
	ev_near.call(Vector2i(23, 14), 3.0)
	out.append({"at": course_approach("lily"), "action": "walk"})
	out.append_array(courses["lily"].bot_waypoints())
	out.append({"at": l.center_v(_nearest(l.find("i"), Vector2i(20, 1))) + Vector3(2.0, 0, 1.5), "action": "idol"})
	out.append({"at": l.center_v(Vector2i(29, 2)) + Vector3(0, 0, 1.6), "action": "chests"})
	out.append({"at": l.center_v(Vector2i(14, 2)), "action": "walk"})
	out.append({"at": leaf_ride.boarding(0), "action": "ride"})   # step 623; the walk it runs beside is still walked after
	out.append({"at": l.center_v(Vector2i(14, 13)), "action": "walk"})
	out.append({"at": l.center_v(_nearest(l.find("g"), Vector2i(26, 14))) + west, "action": "bloom"})
	# East: the Sporefields
	out.append({"at": l.center_v(Vector2i(37, 22)), "action": "walk"})
	out.append({"at": l.center_v(_nearest(l.find("p"), Vector2i(41, 24))), "action": "pack"})
	out.append({"at": l.center_v(_nearest(l.find("g"), Vector2i(43, 18))) + west, "action": "bloom"})
	ev_near.call(Vector2i(42, 22), 9.0)
	out.append({"at": l.center_v(_nearest(l.find("$"), Vector2i(38, 28))) + front, "action": "chests"})
	out.append({"at": course_approach("caps"), "action": "walk"})
	out.append_array(courses["caps"].bot_waypoints())
	out.append({"at": l.center_v(_nearest(l.find("i"), Vector2i(44, 12))) + Vector3(-2.0, 0, 0), "action": "idol"})
	out.append({"at": l.center_v(Vector2i(38, 13)), "action": "walk"})
	# The optional dead-tree course, off the loop's south-west corner
	out.append({"at": course_approach("dead"), "action": "walk"})
	out.append_array(courses["dead"].bot_waypoints())
	out.append({"at": l.center_v(_nearest(l.find("$"), Vector2i(4, 38))) + front, "action": "chests"})
	# The causeway and the gate
	out.append({"at": l.center_v(Vector2i(36, 13)), "action": "walk"})
	out.append({"at": l.center_v(_nearest(l.find("p"), Vector2i(37, 13))), "action": "pack"})
	out.append({"at": l.center_v(Vector2i(37, 12)), "action": "causeway"})
	out.append({"at": l.center_v(Vector2i(37, 5)), "action": "walk"})
	out.append({"at": waystone.position + Vector3(0, 0, 2.2), "action": "waystone"})
	out.append({"at": l.center_v(l.find("E")[0]), "action": "gate"})
	return out
