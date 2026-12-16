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
	"background": Color(0.4, 0.46, 0.44), "fog_color": Color(0.42, 0.5, 0.46), "fog_density": 0.005,
	"fog_sun_scatter": 0.08, "fog_height": 0.2, "fog_height_density": 0.3,
}
## Olive and peat, low saturation; purple-black water with olive shallows; no white or red flowers.
const THEME := {
	"grass": Color(0.21, 0.25, 0.14), "dry": Color(0.26, 0.24, 0.17), "earth": Color(0.2, 0.16, 0.12),
	"sand": Color(0.3, 0.3, 0.24), "shore_grass": Color(0.2, 0.23, 0.14),
	"rock": Color(0.27, 0.27, 0.25), "strata": Color(0.21, 0.21, 0.2), "cliff_grass": Color(0.18, 0.22, 0.12),
	"water_deep": Color(0.08, 0.05, 0.1), "water_shallow": Color(0.2, 0.21, 0.12), "riverbed": Color(0.06, 0.05, 0.05),
	"wood": Color(0.27, 0.23, 0.17), "bark": Color(0.17, 0.15, 0.12),
	"leaves": [Color(0.2, 0.24, 0.13), Color(0.27, 0.27, 0.15), Color(0.22, 0.22, 0.12), Color(0.36, 0.4, 0.14)],
	"tuft": Color(0.25, 0.29, 0.15), "reeds": Color(0.33, 0.32, 0.19),
	"flowers": [Color(0.75, 0.85, 0.45), Color(0.55, 0.42, 0.7), Color(0.62, 0.5, 0.78)],
	"ruin": Color(0.28, 0.29, 0.28), "vein": Color(0.3, 0.65, 1.0),
	"cliff_tree_share": 0.3,
}

signal causeway_risen
signal idol_lit(idol: BloomIdol, lit: int)

var courses := {}                       # key -> JumpCourse
var idols: Array[BloomIdol] = []
var idol_walls := {}                    # idol -> [FenWall, cell]
var withered := {}                      # cells (Vector2i) of walls that have withered
var causeway_up := false
var nest_clusters: Array[EggCluster] = []
var nest_guard: Array[Enemy] = []
var hazards: Array[FloorHazard] = []
var shrine: EventProp
var _causeway_walls: Array[Node] = []
var _planks: Array[Node3D] = []


func map_rows() -> Array:
	return MAP


func origin_col() -> int:
	return ORIGIN_COL


func bottom_z() -> float:
	return TOP_Z + (MAP.size() - 1) * TileLayout.CELL


func _init() -> void:
	theme = THEME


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


func _populate() -> void:
	for cell in layout.find("p"):
		_pack_recipe(layout.center_v(cell), PACK_AT[cell])
	for cell in KILL_ZONE_POOLS:
		_hazard(FloorHazard.Kind.TOXIC, cell)
	for cell in layout.find("x"):
		_hazard(FloorHazard.Kind.TOXIC, cell)
	for cell in layout.find("t"):
		_hazard(FloorHazard.Kind.POISON, cell)
	for cell in layout.find("o"):
		if _roots_ok(layout.center_v(cell)):
			_hazard(FloorHazard.Kind.ROOTS, cell)
	for cell in layout.find("$"):
		_chest(layout.center_v(cell), "chest").rotation.y = PI
	var shards := [16, 18, 20, 16, 18]
	var gs := layout.find("g")
	for i in gs.size():
		_bloom(layout.center_v(gs[i]), shards[i % shards.size()])
	_npc(layout.center_v(layout.find("N")[0]) + Vector3(0.5, 0, 0), "Scout Wren", Color(0.4, 0.5, 0.4), SCOUT_LINES, &"scout")
	_build_stones()
	_build_shrine()
	_build_nest()
	_build_courses()
	_build_idols()
	_build_causeway()
	_stilts()
	_gate()
	_signpost()
	_build_siege()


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
	var lvl := Difficulty.enemy_level(zone_min, zone_max, 1, mode)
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


func _nearest(cells: Array, to: Vector2i) -> Vector2i:
	var best: Vector2i = cells[0]
	for c in cells:
		if Vector2(c - to).length() < Vector2(best - to).length():
			best = c
	return best


func _build_idols() -> void:
	var names := ["Lily Idol", "Root Idol", "Spore Idol"]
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
	if lit_count() == idols.size():
		_raise_causeway()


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


## Stilthome's ruined stilt huts: posts and floors round the waystone, for a look of a drowned village.
func _stilts() -> void:
	var c := layout.center_v(layout.find("h")[0])
	for off in [Vector3(-7, 0, -5), Vector3(8, 0, 5), Vector3(-8, 0, 7)]:
		var at: Vector3 = c + off
		for dx in [-1.4, 1.4]:
			for dz in [-1.4, 1.4]:
				_mesh_box("post", EnvMaterials.flat(THEME.bark), at + Vector3(dx, 1.2, dz), Vector3(0.25, 2.4, 0.25))
		_mesh_box("floor", EnvMaterials.flat(THEME.wood), at + Vector3(0, 2.4, 0), Vector3(3.6, 0.2, 3.6))
		_solid_cylinder(at, 2.0, 2.4)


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
	siege.zone_min = zone_min
	siege.zone_max = zone_max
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
