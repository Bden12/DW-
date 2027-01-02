class_name BlightrootHollow
extends DungeonBase
## Region 2's dungeon (PLAN-region2 "Blightroot Hollow", step 144 = plan row 134): root-wrapped
## galleries round the Vat, a pit of rot that three valves drain a stage at a time; the stair down
## to the Gloam Matriarch lies at its bottom. Text map: tools/blightroot_map.py (source and checks).
##   entrance (spore traps alone) → hall A → shrine 1 (q) → the Ring round the vat
##   Ring ─┬─ west: rot bulb rots the vine wall → valve chamber 1 (W): stage 1 + the north rot pool
##         │        └ shrine 2 (u); a second wall + secret X: the Trial of the Swarm (l)
##         ├─ north (pool drained, backtrack 1): secret V, the Trial of Rot (T) → valve chamber 2 (N)
##         ├─ east: bloom plates open the gate → the Thornwarden's room (B) drops the Rot Key
##         └─ south-east: the key door (backtrack 2) → the Rot Shaft (j) → valve chamber 3 (D)
##   stage 3 drained: the vat floor is the shortcut across the ring; the stair (>) in its middle
##   lands by shrine 3 (z) → the Matriarch's arena (M).
## Row 135 adds the Rot Shaft's jump course, the combination room's crossing, event spots wired,
## dressing and the bench scenario; row 136 (step 149) the Thornwarden in B, whose clearing drops
## the key; rows 137-138 the Matriarch (M is a plain room until then).

const ID := &"blightroot_hollow"
const NAME := "Blightroot Hollow"
const ZONE_MIN := 16
const ZONE_MAX := 30
const ENTRANCE_Z := 13.0

## Glyphs as in tools/blightroot_map.py (its docstring is the key): rooms A W N B D M q u z n l T H;
## 1 2 3 vat stages, > stair down, < its landing, x the north rot pool, o rot bulb, w vine wall,
## b bloom plate, g their gate, K key door, j the Rot Shaft walkway, f the edge pool (rock until row
## 135), t toxic pool, r roots, s spore trap, P patrol, e event spot, E entrance.
const MAP := [
	"#########################################",
	"###############################MMMMMMM###",
	"###############################MMMMMMM###",
	"###############################MMMMMMM###",
	"##############NNNNNNNNNNN######MMMMMMM###",
	"##############NNNNNNNNNNNfff..#MMMMMMM###",
	"##############NNNNNNNNNNNfff..#MMMMMMM###",
	"##############NNNNNNNNNNNfff..#MMMMMMM###",
	"##############NNNNNNNNNNN#########.######",
	"###################.#############zzz#####",
	"###################.######TTTTT##zzz#####",
	"###################......VTTTTT##zzz#####",
	"######lll##########x######TTTTT###<######",
	"######lll##########x#...#########...#???#",
	"######lll##########.#.e.#########.e.????#",
	"#######X###########.#...#########...#???#",
	"#######.########.......##...#############",
	"#######.######............e.#############",
	"#######w######.111111111....#############",
	"#WWWWW#o######.122222221.####BBBBBBB#####",
	"#WWWWW#P######r123333321.####BBBBBBB#####",
	"#WWWWW#.######r123333321.##b#BBBBBBB#####",
	"#WWWWW....wo...1233>3321..b.gBBBBBBB#####",
	"#WWWWW###.#....123333321.##b#BBBBBBB#####",
	"#WWWWW###.#.e..123333321..###BBBBBBB#####",
	"#WWWWW###.#....122222221..###BBBBBBB#####",
	"#########.####.111111111..###############",
	"########uuu###..........#.K.#############",
	"########uuu#####.......####fffffffff#####",
	"########uuu########....####fffffffff#####",
	"###################..e.####fffffffff#####",
	"###################....####fffffffff#####",
	"############???#....#######fffffffff#####",
	"############????.e.P#######fffffffff#####",
	"############???#....#qqq###fffffffff#####",
	"###################..qqq###fffffffff#####",
	"###################.#qqq###fffffffff#####",
	"###################s###########DDDDD#HHH#",
	"###################.###########DDDDDZHHH#",
	"###############AAAAAAAAA#######DDDDD#HHH#",
	"###############AAAAAAAAA#nn##############",
	"###############AAAAAAAAAYnn##############",
	"###############AAAAAAAAA#nn##############",
	"###############AAAAAAAAA#################",
	"###################.#####################",
	"###################s#####################",
	"###################E#####################",
]
const ORIGIN_COL := 19
const BOTTOM_Z := 10.0
const ROOM_CHARS := "AWNBDMquznlTH"
## Secret passage -> the room it hides: the nook by the hall (teaches secrets), the Trial of the
## Swarm, the Trial of Rot, and the Elite room (Hard and up; rock below).
const SECRETS := {"Y": "n", "X": "l", "V": "T", "Z": "H"}
const SECRET_MARKS := "YXVZ"
## The vat's drain stages, outermost first (cells of the map, inclusive rectangles).
const STAGES := [Rect2i(15, 18, 9, 9), Rect2i(16, 19, 7, 7), Rect2i(17, 20, 5, 5)]
const PATROLS := ["Sporewing", "Gloomtoad"]   # in reading order: the west side path, the shrine corridor
const KEY_ID := &"rot_key"
const KEY_NAME := "Rot Key"
## The Trial of the Swarm: smash every egg cluster before they hatch (seconds of pulse, by mode).
const SWARM_PULSE := [14.0, 12.0, 11.0, 10.0]
## Urns: the nook's are all real (its reward); valve chamber 1 hides a Hollowstump among its stumps.
const URNS := {
	"n": [Vector3(1.8, 0, -5.0), Vector3(-1.6, 0, -5.6), Vector3(1.2, 0, 5.4)],
	"W": [Vector3(-1.4, 0, -14.0), Vector3(0.2, 0, -14.6), Vector3(1.6, 0, -14.0)],
}
const MIMICS := {"W": Vector3(0.9, 0, -12.9)}
const TRAPS := ["W"]
## What Hard adds to a wave, in turn (Encounter.fill).
const HARD_EXTRAS := ["Sporewing", "Leechling", "Gloomtoad", "Rootstalker"]
## The look: root-dark wood and peat, sickly green rot light (DungeonDressing keys, DrownedSpire.DRESSING).
## Row 135 builds the dressing itself; the floors and walls read these now.
const DRESSING := {
	"floor": Color(0.2, 0.19, 0.15), "room_floor": Color(0.24, 0.22, 0.17),
	"wall": Color(0.24, 0.21, 0.17), "trim": Color(0.21, 0.19, 0.15),
	"moss": Color(0.2, 0.28, 0.13), "vein": Color(0.55, 0.85, 0.35),
	"water_deep": Color(0.05, 0.08, 0.04), "water_shallow": Color(0.12, 0.17, 0.07),
	"puddle": Color(0.1, 0.13, 0.07), "weed": Color(0.2, 0.3, 0.12),
	"coral": [Color(0.6, 0.55, 0.35), Color(0.5, 0.6, 0.3), Color(0.7, 0.45, 0.5), Color(0.45, 0.4, 0.3)],
	"corner_props": ["fungi", "roots", "fungi", "stump"],   # step 188: grown, not built
	"room_light": Color(0.7, 0.85, 0.55), "room_light_energy": 1.0,
	"room_lights": {"q": Color(1.0, 0.8, 0.55), "u": Color(1.0, 0.8, 0.55), "z": Color(1.0, 0.8, 0.55),
		"M": Color(0.6, 0.85, 0.45)},
	"bare_rooms": "M",
	"weed_share": 0.35, "sconce_share": 0.14, "rubble_share": 0.06, "ruin_share": 0.05,
	"room_themes": {}, "signatures": {},
	# Step 180: peat floors under a net of roots, root-bound peat walls (no flagstones, no ashlar).
	"floor_style": "roots", "wall_style": 1, "root": Color(0.23, 0.17, 0.11),
	# Step 188: hanging roots for weed, shelf fungi with glowcaps for sconces.
	"weed_kind": "roots", "sconce_kind": "fungus", "wall_prop_share": 0.6,
}
## The rot in the vat and the north pool (sickly, never red: red is the warning).
const ROT_COLOR := Color(0.28, 0.36, 0.12)
## Spore trap plates: a whole corridor cell (you can't step round it), a smaller one in a room's corner.
const SPORE_CELL := Vector2(5.0, 5.0)
const SPORE_ROOM := Vector2(4.0, 4.0)

## Valves 1-3 (W, N, D) in order; the vat's stages drained so far (one flag per stage).
var valves: Array[Valve] = []
var drained: Array[bool] = [false, false, false]
var pool_drained := false
var bulbs: Array[RotBulb] = []
var vine_walls := {}   # cell -> VineWall
var plates: BloomPlates
var plate_gate: PuzzleGate
var rot_plates: BloomPlates
var rot_chest: Chest
var eggs: Array[EggCluster] = []
var swarm_state := ""   # "", "live", "won", "lost"
var swarm_chest: Chest
var stair_down: DungeonDoor
var stair_up: DungeonDoor
var shrine3: Shrine
var thornwarden_room: AmbushRoom
var briar_bed: BriarBed        # its own hazards (step 680)
var matriarch_room: AmbushRoom   # step 156: the Gloam Matriarch's arena (M)
var hidden_room: AmbushRoom
var hidden_chests: Array[Chest] = []
var _vat_walls: Array[Node3D] = []
var _vat_rot: Array[Node3D] = []
var _pool_wall: Node3D
var _vat_map: Array = []
var _vat_signs: Array[Label3D] = []    # step 546: how many valves are left, on the vat's rim
var _pool_sign: Label3D
## The jump courses (BlightrootCourses): "shaft" (the Rot Shaft) and "crossing" (the combination room).
var courses := {}
var shaft_valve: Valve
## Step 710: what valves 1 and 2 wake on the way back (_build_wakes), and the brood in the drained vat (it holds the stair).
var wakes: Array[AmbushRoom] = []
var vat_brood: AmbushRoom
var shaft_open := false
var crossing_plates: BloomPlates


## What bloom plates (or a valve) open when they bring root pads up out of a pool.
class PadRiser:
	extends RefCounted
	var pads: Array[JumpPlatform] = []

	func open() -> void:
		for p in pads:
			p.rise()

	func open_now() -> void:
		for p in pads:
			p.rise(true)


func _init() -> void:
	dungeon_id = ID
	dungeon_name = NAME
	zone_min = ZONE_MIN
	zone_max = ZONE_MAX
	entrance_z = ENTRANCE_Z
	secrets = SECRETS
	secret_marks = SECRET_MARKS
	secret_hint = "The roots here sound hollow..."
	theme = DRESSING
	affinity = Tuning.AFFINITY_WEIGHTS.swamp
	hard_extras = HARD_EXTRAS
	urn_spots = URNS
	mimic_spots = MIMICS
	trap_rooms = TRAPS
	mimic_kind = "Hollowstump"
	trap_recipe = "fen_treasure_trap"
	key_line = "The Rot Key turns. The way down the shaft is open."
	trial_lost_line = "Too late: the clutches hatch. Beat the brood for a plain chest."
	boss_title = "The Gloam Matriarch"
	room_frame = Tuning.CAMERA_ROOM_FRAME_HOLLOW
	event_set = "gloamfen"
	# The alcoves off the south and east galleries: the way back from the shaft passes them again.
	event_backtrack = [Vector2i(21, 30), Vector2i(26, 17)]


static func make_layout(p_mode: Enums.Mode) -> TileLayout:
	var l := TileLayout.new(MAP, ORIGIN_COL, BOTTOM_Z, ROOM_CHARS)
	l.open_south = ""   # a place of its own: the way out is a door in the walled mouth
	if p_mode < Enums.Mode.HARD:
		l.fill("HZ")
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
	exit_door.glow_color = Color(1.0, 0.85, 0.6)
	exit_door.height = 3.6
	exit_door.depth = 2.4
	exit_door.position = entrance_point() + Vector3(0, 0, 0.4)
	exit_door.rotation.y = PI
	add_child(exit_door)
	exit_door.used.connect(func(p): exit_requested.emit(p))
	var patrol_cells := layout.find("P")
	for i in patrol_cells.size():
		_patrol(PATROLS[i % PATROLS.size()], layout.center_v(patrol_cells[i]) + Vector3(0.6, 0.1, 0))

	# Waves within the 11-point Normal budget (Encounter.cost_of, points per kind: Encounter.THREAT); every regular kind of the region is cast.
	# Step 710 (owner: "much harder"): they used half of it; now 7 points in the hall, 9 in W, 10-11 in N and D, each with a second threat mid-fight.
	var a := _ambush("A", &"hall", [
		[{"kind": "Leechling", "count": 4}, {"kind": "Gloomtoad", "count": 2}, {"kind": "Sporewing", "count": 1}, {"kind": "Mirebulb", "count": 1}],
		[{"kind": "Rootstalker", "count": 2, "style": "burrow"}, {"kind": "Gloomtoad", "count": 2}, {"kind": "Sporewing", "count": 1},
			{"kind": "Leechling", "count": 3, "style": "hatch", "at": Vector3(-17, 0, -7)}],
	], "room", [{"wave": 1, "down": 0.5, "style": "drop", "entries": [{"kind": "Gristlehop", "count": 2}]}])
	shrine = _shrine(layout.room_center("q") + Vector3(3.0, 0, 0), &"shrine")
	_plain("q")
	# West: valve chamber 1, a nest whose second wave hatches from pods in its corner.
	var w := _ambush("W", &"valve1", [
		[{"kind": "Gloomtoad", "count": 2}, {"kind": "Sporewing", "count": 2}, {"kind": "Hexlantern", "count": 1}, {"kind": "Leechling", "count": 4}],
		[{"kind": "Rootstalker", "count": 2, "style": "burrow"}, {"kind": "Gloomtoad", "count": 2},
			{"kind": "Sporewing", "count": 1}, {"kind": "Mirebulb", "count": 1}],
	], "room", [{"wave": 1, "down": 0.5, "style": "hatch", "at": Vector3(-7, 0, 12),
		"entries": [{"kind": "Leechling", "count": 5}]}])
	shrine2 = _shrine(layout.room_center("u") + Vector3(4.0, 0, 3.0), &"shrine2")
	_plain("u")
	# North: the combination room (row 135 adds its plates and crossing): a Bogmarshal's warband,
	# then toads and Sporewings with Leechlings hatching.
	var warband: Array = Encounter.RECIPES.fen_warband.waves[0].duplicate(true)
	var n := _ambush("N", &"valve2", [
		warband,
		[{"kind": "Sporewing", "count": 1, "variant": Enums.Variant.ELITE}, {"kind": "Gloomtoad", "count": 3},
			{"kind": "Leechling", "count": 4, "style": "hatch", "at": Vector3(20, 0, -7)}],
	], "room", [{"wave": 0, "down": 0.5, "style": "drop", "entries": [{"kind": "Gloomtoad", "count": 1}, {"kind": "Gristlehop", "count": 1}]}])
	# East: the Thornwarden (step 149): a placed NORMAL entry (Hard adds no extras); it roars and calls
	# Tuning.THORNWARDEN_ELITES[mode] elites itself (BossAdds, step 284), which join this room's group, so
	# the Rot Key falls only when it and they are dead.
	thornwarden_room = _ambush("B", &"thornwarden", [
		[{"kind": "Thornwarden", "count": 1, "at": Vector3(0, 0, -3.0), "variant": Enums.Variant.NORMAL}],
	])
	thornwarden_room.level_bonus = 2
	briar_bed = BriarBed.build(self, layout.room_center("B"), layout.room_size("B") * 0.5, mode)
	thornwarden_room.cleared.connect(func(r: AmbushRoom):
		key_dropped.emit(r.position + Vector3(0, 0.5, 0), KEY_ID, KEY_NAME), CONNECT_ONE_SHOT)
	key_door = KeyDoor.new()
	key_door.width = 5.2
	key_door.key_id = KEY_ID
	key_door.key_name = KEY_NAME
	key_door.door_color = Color(0.3, 0.32, 0.18)
	key_door.key_hint = "The Thornwarden holds it, past the bloom plates to the north."
	_place_across(key_door, layout.find("K")[0])
	key_door.has_key = func(): return run.has_key(KEY_ID)
	add_child(key_door)
	key_door.used.connect(func(_p): door_opened.emit())
	# South-east: valve chamber 3 at the foot of the shaft.
	var d := _ambush("D", &"valve3", [
		[{"kind": "Rootstalker", "count": 3, "style": "burrow"}, {"kind": "Sporewing", "count": 2},
			{"kind": "Gloomtoad", "count": 2}],
		[{"kind": "Bogmarshal", "count": 1, "variant": Enums.Variant.NORMAL},
			{"kind": "Gloomtoad", "count": 1, "variant": Enums.Variant.ELITE}, {"kind": "Sporewing", "count": 1},
			{"kind": "Leechling", "count": 4}],
	], "room", [{"wave": 0, "down": 0.5, "style": "drop", "entries": [{"kind": "Sporewing", "count": 1}, {"kind": "Gristlehop", "count": 1}]}])
	# Path ambushes: a root ambush on the way down to shrine 2, Sporewings at the shaft's door. (Never
	# beside the vat: its cells count as floor, so a trigger's spawn box would reach behind the rim.)
	triggers.append(_trigger(&"path1", Vector2i(9, 24), [
		[{"kind": "Rootstalker", "count": 3, "style": "burrow"}, {"kind": "Gristlehop", "count": 2}],
		[{"kind": "Rootstalker", "count": 1, "style": "burrow"}, {"kind": "Gloomtoad", "count": 2}, {"kind": "Leechling", "count": 3}]]))
	triggers.append(_trigger(&"path2", Vector2i(25, 25), [[{"kind": "Sporewing", "count": 2}, {"kind": "Mirebulb", "count": 1}, {"kind": "Gloomtoad", "count": 1},
		{"kind": "Leechling", "count": 4, "style": "burrow"}]]))
	for r in [a, w, n, d] + triggers:
		r.reward = ROOM_REWARD
		if mode >= Enums.Mode.VERY_HARD:
			r.reinforcements = r.reinforcements.slice(0, 1 if r == w else 0)   # those modes' waves have grown enough already
	_build_wakes()
	# The way down: shrine 3 by the landing, then the Matriarch's arena (rows 137-138).
	shrine3 = _shrine(layout.room_center("z") + Vector3(3.0, 0, 0), &"shrine3")
	_plain("z")
	# The Gloam Matriarch (step 156, rows 137-138; GDD 18): a flooded arena of lily islands round
	# four root pillars; she drives the mere, the pools and the spore blooms herself.
	matriarch_room = _ambush("M", &"boss", [
		[{"kind": "Gloam Matriarch", "count": 1, "at": GloamMatriarch.START, "variant": Enums.Variant.NORMAL}],
	], "boss")
	matriarch_room.level_bonus = 3
	build_mere(self, layout.room_center("M"))
	_build_courses()
	_build_valves()
	_build_vat()
	_build_puzzles()
	_build_secret_content()
	if mode >= Enums.Mode.HARD:
		_build_hidden_room()
	for room in URNS:
		_urns(String(room))
	_build_hazards()
	_build_stairs()
	_seal_secrets()
	rooms = [a, w, n, thornwarden_room, d, matriarch_room]
	if hidden_room:
		rooms.append(hidden_room)
	var bb := layout.bounds().grow(30.0)
	_water(Vector3(bb.get_center().x, 0, bb.get_center().y), bb.size)
	dressing = DungeonDressing.build(self, layout, DRESSING, _keep_clear(), hash(ID) + int(mode))


## The return portal appears in the Matriarch's arena once she falls (south of the middle, clear of
## the pillars).
func open_portal() -> ReturnPortal:
	portal = ReturnPortal.new()
	portal.position = layout.room_center("M") + Vector3(0, 0, 9.0)
	add_child(portal)
	portal.used.connect(func(p): portal_used.emit(p))
	return portal


## The Matriarch's arena: four root pillars (they stop her tongue and shots) and lily islands where
## the Bloom's spores open (GloamMatriarch.pillar_points / spore_points). A Fault's hall is given the same (FaultDungeon).
static func build_mere(host: Node, c: Vector3) -> void:
	host.add_child(GloamWarmup.new())   # step 577: her effects drawn once, long before she needs them
	var wall_mat := EnvMaterials.stone_wall(DRESSING.wall, DRESSING.moss, DRESSING.vein, GloamMatriarch.PILLAR_SIZE.y, 0.06, 1)
	var pts := GloamMatriarch.pillar_points(c)
	for k in pts.size():   # step 391: she can haul one down on herself (RootPillar)
		host.add_child(RootPillar.make(pts[k], GloamMatriarch.PILLAR_SIZE, k, wall_mat, Color(0.3, 0.22, 0.13)))
	# The islands are lily pads (step 188: the jump courses' pad mesh, round, not a flat green disc).
	var i := 0
	for p in GloamMatriarch.spore_points(c):
		var mi := MeshInstance3D.new()
		mi.mesh = JumpPlatform.pad_mesh(Vector2(5.0, 5.0), false, 1000 + i, 2.0)   # round, as the old 2.6 m disc
		mi.material_override = JumpPlatform.pad_material()
		mi.position = p + Vector3(0, 0.04, 0)
		mi.rotation.y = i * 1.3
		host.add_child(mi)
		i += 1


## Points the dressing keeps props away from: anything you need to see, reach or land on.
func _keep_clear() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for h in hazards:
		out.append(h.position)
	for at: Vector3 in BriarBed.BULB_AT:   # not among `bulbs`: those are the vine walls'
		out.append(briar_bed.position + at)
	var nodes: Array = [shrine, shrine2, shrine3, key_door, plate_gate, shaft_valve, stair_down, stair_up, exit_door]
	nodes.append_array(chests + valves + bulbs + vine_walls.values() + eggs + secret_walls.values() + urns + mimics + triggers)
	for n in nodes:
		if is_instance_valid(n):
			out.append(n.position)
	for r in rooms:
		out.append_array(r.emergence_spots())
	for bp in [plates, rot_plates, crossing_plates]:
		for pt in bp.plate_points:
			out.append(bp.position + pt)
	for key in courses:
		var c: JumpCourse = courses[key]
		for i in c.platforms.size():
			out.append(c.mark(i))
		for r in BlightrootCourses.RAMPS[key]:
			out.append(c.position + r[0])
			out.append(c.position + r[1])
	for cell in layout.find("e"):
		out.append(layout.center_v(cell))
	return out


# --- Valves and the vat -----------------------------------------------------------------------------

## Valve k drains vat stage k and switches its hazards off: valve 1 (W) the north rot pool too,
## valve 2 (N) its room's spore traps, valve 3 (D) its room's pool.
func _build_valves() -> void:
	var spots := [[layout.room_center("W") + Vector3(-5.5, 0, 0), [&"pool_north"]],
		[course_origin("crossing") + Vector3(21.5, 0, -11.5), [&"n_spores"]],   # on the crossing's island
		[layout.room_center("D") + Vector3(2.5, 0, 5.0), [&"d_pool"]]]
	for i in spots.size():
		var v := Valve.new()
		v.valve_name = "vat valve %d" % (i + 1)
		v.group = &"vat"
		var tags: Array[StringName] = []
		for t in spots[i][1]:
			tags.append(t)
		v.hazard_tags = tags
		v.position = spots[i][0]
		add_child(v)
		_persist(v, StringName("valve%d" % (i + 1)))
		var k := i
		v.turned.connect(func(_v): _drain(k))
		valves.append(v)


## The two jump courses, their pools on the map, the shaft valve on the halfway ledge and the
## combination room's bloom plates (they raise the crossing's sinking pads).
func _build_courses() -> void:
	for key in BlightrootCourses.SITES:
		var c := BlightrootCourses.build(key)
		c.position = course_origin(key)
		add_child(c)
		courses[key] = c
		var sz := BlightrootCourses.size_of(key)
		_map_rect(c.position + Vector3(sz.x * 0.5, 0, -sz.y * 0.5), sz, "water")
	var shaft: JumpCourse = courses.shaft
	var ledge: int = shaft.get_meta("ledge")
	shaft_valve = Valve.new()
	shaft_valve.valve_name = "shaft valve"
	shaft_valve.group = &"shaft"
	shaft_valve.position = shaft.mark(ledge) + Vector3(1.8, 0, -1.8)
	add_child(shaft_valve)
	_persist(shaft_valve, &"shaft_valve")
	shaft_valve.turned.connect(func(_v): _open_shaft())
	var chest: int = shaft.get_meta("chest")
	_chest(shaft.mark(chest) + Vector3(0, 0, -1.2), "hidden_chest")   # to the back: the landing stays clear
	var riser := PadRiser.new()
	riser.pads = BlightrootCourses.sunk_pads(courses.crossing)
	var nc := layout.room_center("N")
	crossing_plates = BloomPlates.new()
	crossing_plates.mode = mode
	crossing_plates.position = nc + Vector3(2.0, 0, 0)
	var pts: Array[Vector3] = [Vector3(-6.0, 0, -8.0), Vector3(6.0, 0, 8.0)]
	crossing_plates.plate_points = pts
	crossing_plates.opens = [riser]
	add_child(crossing_plates)
	_persist(crossing_plates, &"crossing_plates")
	crossing_plates.solved.connect(func(bp):
		run.add_key(StringName(bp.save_key))
		if not bp.restored:
			tell("Root pads rise out of the pool. The second valve is on the island across it."))


## The south-west corner of course `key`'s pool cells (its local origin).
func course_origin(key: String) -> Vector3:
	var s: Dictionary = BlightrootCourses.SITES[key]
	return layout.center_v(Vector2i(s.cols[0], s.rows[1])) + Vector3(-2.5, 0, 2.5)


## The shaft valve turned: the vents die and the root pads rise (the way down and the way back).
func _open_shaft(silent: bool = false) -> void:
	if shaft_open:
		return
	shaft_open = true
	var shaft: JumpCourse = courses.shaft
	shaft.platforms[shaft.get_meta("vent")].stop_vent()
	for p in BlightrootCourses.sunk_pads(shaft):
		p.rise(silent)
	if not silent:
		run.add_key(StringName(shaft_valve.save_key))
		tell("The vents die and the root pads rise: the way down to the last vat valve is open, and the way back.")


## The bot's waypoints for one leg of course `key` (BlightrootCourses.legs).
func course_leg(key: String, leg: String) -> Array:
	var c: JumpCourse = courses[key]
	var r: Array = BlightrootCourses.legs(c)[leg]
	return c.bot_waypoints().slice(r[0], r[1])


## Each course as a pair of bank cells it joins (both ways: the shaft's return line runs back).
func course_bridges() -> Array:
	var out := []
	for key in BlightrootCourses.SITES:
		out.append([layout.cell_of(ramp_base(key, 0)), layout.cell_of(ramp_base(key, 1))])
	return out


## Where a walker lines up for ramp `i` of course `key` (world).
func ramp_base(key: String, i: int) -> Vector3:
	return course_origin(key) + BlightrootCourses.ramp_base(key, i)


## The vat: rot over each stage, and an invisible rim round it (shots pass) until its valve turns.
func _build_vat() -> void:
	# Step 180: the toxic pools' sludge (hazard_surface, never warning), darker a stage deeper, each
	# stage ringed by a low lip of roots so the vat reads as terraces; the lip drains with its stage.
	var lip_mat := EnvMaterials.bark(Color(0.15, 0.12, 0.09))
	for k in STAGES.size():
		var area := _area(STAGES[k])
		var surface := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = area.size
		surface.mesh = plane
		var rot := ShaderMaterial.new()
		rot.shader = FloorHazard.SURFACE
		rot.set_shader_parameter("kind", 3)
		rot.set_shader_parameter("size", area.size * 0.5)
		rot.set_shader_parameter("join", Vector4.ONE)
		rot.set_shader_parameter("deep", 0.35 * k)
		surface.material_override = rot
		surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		surface.position = Vector3(area.get_center().x, 0.06 + 0.03 * k, area.get_center().y)
		add_child(surface)
		_vat_lip(surface, area.size, lip_mat)
		_vat_rot.append(surface)
		_vat_walls.append(_rim(area))
		_map_rect(Vector3(area.get_center().x, 0, area.get_center().y), area.size, "toxic")
		_vat_map.append(map_rects[-1])
	_vat_signs = rim_signs(_area(STAGES[0]), Color(0.7, 0.95, 0.6))
	_say_vat()
	# The north rot pool: too deep to wade until valve 1 drains it (backtrack 1).
	var cells := layout.find("x")
	var pool := Rect2i(cells[0], Vector2i(1, cells.size()))
	_pool_wall = _rim(_area(pool))
	for c in cells:
		var h := _hazard(FloorHazard.Kind.TOXIC, layout.center_v(c), Vector2.ONE * TileLayout.CELL)
		h.tag = &"pool_north"
	FloorHazard.join_pools(hazards.filter(func(h): return h.tag == &"pool_north"))
	_pool_sign = Interactable.label(self, "Rot pool, too deep to wade\nThe valve in the west drains it", Color(0.7, 0.95, 0.6), 2.6, 40)
	_pool_sign.position = layout.center_v(cells[-1]) + Vector3(0, 2.6, 2.0)


## A low ring of roots just inside a stage's edge (looks only: no collision), under `surface`.
func _vat_lip(surface: Node3D, sz: Vector2, mat: Material) -> void:
	var w := 0.45
	for side in 4:
		var along_x := side < 2
		var m := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = w * 0.5
		cap.height = (sz.x if along_x else sz.y) + w
		cap.radial_segments = 8
		cap.rings = 2
		m.mesh = cap
		m.material_override = mat
		m.rotation = Vector3(0, 0, PI / 2) if along_x else Vector3(PI / 2, 0, 0)
		m.scale = Vector3(0.55, 1, 1) if along_x else Vector3(1, 1, 0.55)   # squashed in height
		var sgn := 1.0 if side % 2 == 0 else -1.0
		m.position = Vector3(0, 0.02, sgn * (sz.y - w) * 0.5) if along_x else Vector3(sgn * (sz.x - w) * 0.5, 0.02, 0)
		surface.add_child(m)


## Four invisible walls round `area` (x, z): a rim nobody walks through and shots fly over.
func _rim(area: Rect2) -> Node3D:
	var rim := Node3D.new()
	add_child(rim)
	var h := LevelGeometry.WALL_HEIGHT
	var t := 0.4
	var c := Vector3(area.get_center().x, h * 0.5, area.get_center().y)
	for side in [[Vector3(0, 0, -area.size.y * 0.5), Vector3(area.size.x, h, t)],
			[Vector3(0, 0, area.size.y * 0.5), Vector3(area.size.x, h, t)],
			[Vector3(-area.size.x * 0.5, 0, 0), Vector3(t, h, area.size.y)],
			[Vector3(area.size.x * 0.5, 0, 0), Vector3(t, h, area.size.y)]]:
		var body := StaticBody3D.new()
		body.set_meta(Projectile.SHOTS_PASS, true)
		body.position = c + side[0]
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = side[1]
		shape.shape = box
		body.add_child(shape)
		rim.add_child(body)
	return rim


func _drain(k: int, silent := false) -> void:
	if drained[k]:
		return
	drained[k] = true
	_say_vat()
	run.add_key(StringName(valves[k].save_key))
	if silent:
		_vat_rot[k].queue_free()
	else:
		_fade_out(_vat_rot[k])
	_vat_walls[k].queue_free()
	if k == 0 and not pool_drained:
		pool_drained = true
		_pool_wall.queue_free()
		_pool_sign.queue_free()
	if k < 2:
		wakes[k].dormant = false
	if stages_drained() == valves.size():   # whatever order they were turned in: a stage still full shuts the stair off
		_wake_brood()
	_vat_map[k].kind = "path"
	if not silent:
		tell(drain_line())
		beacon(_next_way())


## Step 546: what a valve did, and where the ones left are (turning one said nothing).
const VALVE_WAY := ["west, behind the vines", "north, past the rot pool", "down the Rot Shaft, through the south-east door"]


func drain_line() -> String:
	var n := stages_drained()
	if n == valves.size():
		return "The vat is dry, and its brood wakes in the mud. It holds the stair down."
	var left: Array = []
	for i in valves.size():
		if not drained[i]:
			left.append(VALVE_WAY[i])
	return "The vat drains: %d of 3 valves turned. Something stirs on the way back.%s Still shut: %s." % [n,
		" The rot pool to the north is dry too." if drained[0] and not drained[1] else "", "; ".join(left)]


## Where the light goes up after a valve: the way to the first one still shut, or the stair. They can be turned in more than one order.
func _next_way() -> Vector3:
	if not drained[0]:
		return bulbs[1].position   # the ring's bulb, by its vines
	if not drained[1]:
		return layout.center_v(layout.find("x")[-1])
	return stair_down.position if drained[2] else key_door.position


## Step 710 (owner: "the second dungeon as a whole ... much harder"): the ways back were empty. Valve 1 wakes the north path, valve 2
## the east one, and the dry vat its brood: two waves round the stair, which opens once they are beaten (BROOD_KEY: it stays open in a saved run).
const BROOD_KEY := "blightroot_hollow/brood"
## What an enemy pays (XP, shards) here now there are more of them: without this you met the Matriarch 4-5 levels higher, and she got easier.
const ROOM_REWARD := 0.7
const WAKE_REWARD := 0.3

func _build_wakes() -> void:
	wakes = [
		_trigger(&"wake1", Vector2i(19, 14), [
			[{"kind": "Gloomtoad", "count": 2}, {"kind": "Sporewing", "count": 1}, {"kind": "Hexlantern", "count": 1}, {"kind": "Leechling", "count": 4, "style": "burrow"}]], false),
		_trigger(&"wake2", Vector2i(26, 22), [
			[{"kind": "Rootstalker", "count": 2, "style": "burrow"}, {"kind": "Sporewing", "count": 1}, {"kind": "Brinecrab Sentinel", "count": 1}, {"kind": "Gristlehop", "count": 2}]], false),
	]
	vat_brood = _trigger(&"brood", layout.find(">")[0], [
		[{"kind": "Gloomtoad", "count": 3, "style": "rise"}, {"kind": "Sporewing", "count": 1}, {"kind": "Mirebulb", "count": 1}, {"kind": "Leechling", "count": 6, "style": "burrow"}],
		[{"kind": "Rootstalker", "count": 1, "style": "burrow", "variant": Enums.Variant.ELITE}, {"kind": "Gloomtoad", "count": 2, "style": "rise"},
			{"kind": "Hexlantern", "count": 1}]], false)
	vat_brood.size = Vector2.ONE * (STAGES[0].size.x * TileLayout.CELL - 1.0)
	vat_brood.holds = true
	vat_brood.cleared.connect(func(_r):
		run.add_key(StringName(BROOD_KEY))
		stair_down.set_lock("")
		tell("The brood is beaten. The stair down is open."))
	for w in wakes + [vat_brood]:
		w.dormant = true
		w.reward = WAKE_REWARD
		triggers.append(w)


func _wake_brood() -> void:
	vat_brood.dormant = run.has_key(StringName(BROOD_KEY)) or run.checkpoint == &"shrine3"   # a run saved below, before there was a brood
	if vat_brood.dormant:
		stair_down.set_lock("")
	else:
		stair_down.set_lock("The vat's brood holds the stair. Beat it first.")


func _say_vat() -> void:
	var rim := drained.find(false)   # the outermost stage still full
	if rim >= 0 and not _vat_signs.is_empty():
		place_rim_signs(_vat_signs, _area(STAGES[rim]))
	for l in _vat_signs:
		l.text = "The vat of rot\nValves turned: %d of 3" % stages_drained()
		l.visible = stages_drained() < valves.size()


func _fade_out(n: Node3D) -> void:
	if n.is_inside_tree():
		var tw := n.create_tween()
		tw.tween_property(n, "position:y", -0.8, 1.6).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(n.queue_free)
	else:
		n.free()


## Puzzle state lasts the run, not the save: each piece marks `puzzle_store` (PuzzleSave keys) and
## the run's keys carry the same names, so a Gate Disk's saved run lays them back on a rebuilt Hollow
## (restore_run). A new run starts with every valve shut, like the Spire's levers.
var puzzle_store := {}


func _persist(piece: Node, id: StringName) -> void:
	piece.save_id = id
	piece.save_key = PuzzleSave.key(ID, id)
	piece.store = puzzle_store


## After GateReturn.apply_run: what the saved run had solved comes back, silently.
func restore_run() -> void:
	for k in run.keys:
		if String(k).begins_with(String(ID) + "/"):
			puzzle_store[String(k)] = true
	for v in valves:
		v.apply_solved()
	for w in vine_walls.values():
		w.apply_solved()
	plates.apply_solved()
	crossing_plates.apply_solved()
	shaft_valve.apply_solved()
	if shaft_valve.is_turned:
		_open_shaft(true)
	for i in valves.size():
		if valves[i].is_turned:
			_drain(i, true)


func stages_drained() -> int:
	return drained.count(true)


## The stair down in the drained vat's middle, and the way back up at the landing.
func _build_stairs() -> void:
	stair_down = _stair(layout.center_v(layout.find(">")[0]), "go down the stair", "Stair down", 0.0)
	stair_down.set_lock("The stair lies under the rot. Drain the vat.")
	stair_down.used.connect(func(p): travel_requested.emit(p, landing_point(), "Go down the stair?"))
	stair_up = _stair(layout.center_v(layout.find("<")[0]) + Vector3(0, 0, 1.0), "climb back up", "Stair up", PI)
	stair_up.used.connect(func(p): travel_requested.emit(p, stair_top_point(), "Climb back up to the vat?"))


func _stair(at: Vector3, action: String, title: String, turn: float) -> DungeonDoor:
	var s := DungeonDoor.new()
	s.action_text = action
	s.title = title
	s.frame_color = DRESSING.trim
	s.glow_color = Color(0.7, 0.95, 0.5)
	s.height = 3.2
	s.depth = 1.6
	s.position = at
	s.rotation.y = turn
	add_child(s)
	return s


## Where the stair down puts you: the landing, a step north of the way back up.
func landing_point() -> Vector3:
	return layout.center_v(layout.find("<")[0]) + Vector3(0, 0.1, -3.0)


## Where the stair up puts you: on the drained vat floor beside the stair.
func stair_top_point() -> Vector3:
	return layout.center_v(layout.find(">")[0]) + Vector3(0, 0.1, 5.0)


# --- Puzzles ----------------------------------------------------------------------------------------

func _build_puzzles() -> void:
	# Rot bulbs beside their vine walls (o next to w): strike one and its burst rots the wall.
	for cell in layout.find("w"):
		var vw := VineWall.new()
		vw.size = Vector3(TileLayout.CELL + 0.2, LevelGeometry.WALL_HEIGHT, 0.8)
		_place_across(vw, cell)
		_persist(vw, StringName("vines_%d_%d" % [cell.x, cell.y]))
		add_child(vw)
		vw.rotted.connect(func(w): run.add_key(StringName(w.save_key)))
		vine_walls[cell] = vw
	for cell in layout.find("o"):
		var to_wall := Vector2i.ZERO
		for dv in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if layout.at(cell.x + dv.x, cell.y + dv.y) == "w":
				to_wall = dv
		var side := Vector3(-to_wall.y, 0, to_wall.x)   # off the walking line, toward a wall of the corridor
		var b := RotBulb.new()
		b.mode = mode
		b.position = layout.center_v(cell) + Vector3(to_wall.x, 0, to_wall.y) * 2.0 + side * 1.4
		add_child(b)
		bulbs.append(b)
	# The bloom plates before the Thornwarden: step on all three in time and the gate opens.
	plate_gate = PuzzleGate.new()
	plate_gate.width = 5.2
	plate_gate.key_name = "Plate gate"
	plate_gate.hint = "Barred. Step on all three bloom plates in time and it opens."
	_place_across(plate_gate, layout.find("g")[0])
	add_child(plate_gate)
	plates = _plates(layout.find("b"), [plate_gate])
	_persist(plates, &"plates")
	plates.solved.connect(func(bp): run.add_key(StringName(bp.save_key)))


func _plates(cells: Array, opens: Array) -> BloomPlates:
	var bp := BloomPlates.new()
	bp.mode = mode
	var mid := Vector3.ZERO
	for c in cells:
		mid += layout.center_v(c)
	mid /= cells.size()
	bp.position = mid
	var pts: Array[Vector3] = []
	for c in cells:
		pts.append(layout.center_v(c) - mid)
	bp.plate_points = pts
	bp.opens = opens
	add_child(bp)
	return bp


# --- Hazards ----------------------------------------------------------------------------------------

## The set (GDD 14, swamp): spore traps alone on the entrance corridor, then in the hall; toxic
## pools with the first valve; roots in the west gallery; all three in the combination room (row 135
## adds its crossing). Roots stay out of any room a Rootstalker fights in on Normal (the Bind rule).
func _build_hazards() -> void:
	var i := 0
	for cell in layout.find("s"):
		_hazard(FloorHazard.Kind.POISON, layout.center_v(cell), SPORE_CELL, i * 1.3)
		i += 1
	for cell in layout.find("t"):
		_hazard(FloorHazard.Kind.TOXIC, layout.center_v(cell), Vector2.ONE * TileLayout.CELL)
	for cell in layout.find("r"):
		_hazard(FloorHazard.Kind.ROOTS, layout.center_v(cell), Vector2.ONE * TileLayout.CELL, i * 0.7)
		i += 1
	var ac := layout.room_center("A")
	for off in [Vector3(-16, 0, -6.5), Vector3(16, 0, 6.5)]:
		_hazard(FloorHazard.Kind.POISON, ac + off, SPORE_ROOM, i * 1.1)
		i += 1
	var nc := layout.room_center("N")
	for off in [Vector3(-21, 0, -6.5), Vector3(21, 0, -6.5), Vector3(-21, 0, 6.5), Vector3(21, 0, 6.5)]:
		var sp := _hazard(FloorHazard.Kind.POISON, nc + off, SPORE_ROOM, i * 0.9)
		sp.tag = &"n_spores"
		i += 1
	for off in [Vector3(-12.5, 0, 0), Vector3(12.5, 0, 0)]:
		_hazard(FloorHazard.Kind.TOXIC, nc + off, Vector2(5, 5))
	var dc := layout.room_center("D")
	var dp := _hazard(FloorHazard.Kind.TOXIC, dc + Vector3(-7.5, 0, 2.5), Vector2(5, 5))
	dp.tag = &"d_pool"


# --- Secrets ----------------------------------------------------------------------------------------

func _build_secret_content() -> void:
	# Y: the nook by the hall (its urns are all real).
	_plain("n")
	_chest(layout.room_center("n") + Vector3(0, 0, 0.5), "hidden_chest")
	# X: the Trial of the Swarm. Step in and the clutches pulse: smash them all before they hatch
	# for the rich chest; if any hatch, beat the brood for a plain one.
	_plain("l")
	var lc := layout.room_center("l")
	for off in [Vector3(-4.5, 0, -4.5), Vector3(4.5, 0, -4.5), Vector3(4.5, 0, 4.5), Vector3(-4.5, 0, 4.5)]:
		var e := EggCluster.new()
		e.mode = mode
		e.level = Difficulty.enemy_level(zone_min, zone_max, entry_level, mode) + 1
		e.tag = &"swarm_trial"
		e.rng.seed = rng.randi()
		e.look_seed = eggs.size() * 17
		e.position = lc + off
		e.make = _kind_maker("Leechling")
		add_child(e)
		e.smashed.connect(func(_c): _swarm_check())
		e.hatched.connect(func(_c, _en): _swarm_lost())
		eggs.append(e)
	var board := Interactable.label(self, "Trial of the Swarm", Color(1.0, 0.85, 0.3), 3.0, 56)   # under the 2.5 m roof: at 3 m it named the secret over the walls (step 546)
	board.position = lc + Vector3(0, 1.8, 5.0)
	# V: the Trial of Rot. Bloom plates under spore traps: all four in time and a chest rises.
	var t := layout.room_rect("T")
	_plain("T")
	var cells: Array[Vector2i] = [Vector2i(t.position.x, t.position.y), Vector2i(t.end.x - 1, t.position.y),
		Vector2i(t.end.x - 1, t.end.y - 1), Vector2i(t.position.x + 2, t.end.y - 1)]
	rot_plates = _plates(cells, [])
	rot_plates.solved.connect(func(_p):
		rot_chest = _chest(layout.room_center("T") + Vector3(0, 0, 0.5), "hidden_chest")
		trial_finished.emit(true))
	var k := 0
	for c in [Vector2i(t.position.x + 1, t.position.y), Vector2i(t.position.x + 3, t.position.y + 1),
			Vector2i(t.position.x + 1, t.end.y - 1), Vector2i(t.end.x - 2, t.end.y - 1)]:
		_hazard(FloorHazard.Kind.POISON, layout.center_v(c), SPORE_CELL, k * 0.6)
		k += 1
	var sign2 := Interactable.label(self, "Trial of Rot", Color(1.0, 0.85, 0.3), 3.0, 56)   # under the 2.5 m roof: at 3 m it named the secret over the walls (step 546)
	sign2.position = layout.room_center("T") + Vector3(0, 1.8, -5.0)


## The Trial of the Swarm starts when a player steps into the nook (called from _physics_process).
func _swarm_start() -> void:
	swarm_state = "live"
	tell("Trial of the Swarm: smash every clutch before it hatches!")
	var pulse: float = SWARM_PULSE[clampi(int(mode), 0, SWARM_PULSE.size() - 1)]
	for e in eggs:
		e.arm(pulse)


func _swarm_check() -> void:
	if swarm_state != "live":
		return
	for e in eggs:
		if e.phase != EggCluster.Phase.SMASHED:
			return
	swarm_state = "won"
	swarm_chest = _chest(layout.room_center("l"), "hidden_chest")
	trial_finished.emit(true)


func _swarm_lost() -> void:
	if swarm_state != "live":
		return
	swarm_state = "lost"
	trial_finished.emit(false)


## The brood beaten after a lost trial: a plain chest.
func _swarm_consolation() -> void:
	if swarm_state != "lost" or swarm_chest != null:
		return
	for e in eggs:
		for h in e.hatchlings:
			if is_instance_valid(h) and not h.is_dead():
				return
		if e.phase not in [EggCluster.Phase.SMASHED, EggCluster.Phase.HATCHED]:
			return
	swarm_chest = _chest(layout.room_center("l"), "chest")


## Hard and up: the Elite room off the Rot Shaft, behind secret wall Z.
func _build_hidden_room() -> void:
	hidden_room = _ambush("H", &"hidden", [
		[{"kind": "Gloomtoad", "count": 1, "variant": Enums.Variant.ELITE},
			{"kind": "Leechling", "count": 2, "variant": Enums.Variant.ELITE}, {"kind": "Leechling", "count": 2}],
		[{"kind": "Sporewing", "count": 1, "variant": Enums.Variant.ELITE},
			{"kind": "Rootstalker", "count": 1, "variant": Enums.Variant.ELITE}, {"kind": "Leechling", "count": 2}],
	], "hidden")
	hidden_room.level_bonus = 2
	var hc := layout.room_center("H")
	for off in [Vector3(4, 0, -4), Vector3(4, 0, 4)]:
		hidden_chests.append(_chest(hc + off, "hidden_chest"))


func _physics_process(_delta: float) -> void:
	if swarm_state == "" and secret_walls.has("X") and secret_walls["X"].is_broken:
		var lr := _area(layout.room_rect("l")).grow(-1.0)
		for p in get_tree().get_nodes_in_group("players"):
			if lr.has_point(Vector2(p.global_position.x, p.global_position.z)):
				_swarm_start()
	elif swarm_state == "lost":
		_swarm_consolation()


# --- Run --------------------------------------------------------------------------------------------

func is_blocked(cell: Vector2i) -> bool:
	var ch := layout.at(cell.x, cell.y)
	match ch:
		"K": return not key_door.is_open
		"f": return true   # a jump course's pool: the pads cross it
		"g": return not plate_gate.is_open
		"x": return not pool_drained
		"w":
			var vw: VineWall = vine_walls.get(cell)
			return vw != null and is_instance_valid(vw) and not vw.is_rotted
		"1": return not drained[0]
		"2": return not drained[1]
		"3", ">": return not drained[2]
		"?": return sealed_blocked(cell)   # TileLayout.SEALED
	if secrets.has(ch):
		var w: BreakableWall = secret_walls.get(ch)
		return w == null or not w.is_broken
	return false


## Where a knock-out sends you: the last shrine you rested at.
func checkpoint_position() -> Vector3:
	var s := shrine
	if run and run.checkpoint == &"shrine2":
		s = shrine2
	elif run and run.checkpoint == &"shrine3":
		s = shrine3
	var at := s.global_position if s.is_inside_tree() else position + s.position
	return at + Vector3(-2.5, 0.1, 0)


## Whether a point is past the stair (the landing, shrine 3, the arena): nav_path can't cross it.
func below(p: Vector3) -> bool:
	var c := layout.cell_of(p)
	return c.y <= 12 and c.x >= 31


## Where the bot (and a curious player) should go, in order: the nook, the hall, shrine 1, the west
## (bulb, valve 1, shrine 2, the swarm trial), the north (the rot trial, valve 2), the east (plates,
## the key), the shaft (the Hard room, valve 3), the stair, shrine 3, the arena.
func route() -> Array:
	var out: Array = [
		{"at": secret_front("Y"), "action": "secret", "mark": "Y"},
		{"at": layout.room_center("n"), "action": "chests"},
		{"at": layout.room_center("n") + Vector3(0, 0, -3.5), "action": "urns"},
		{"at": layout.room_center("A")},
		{"at": shrine.position + Vector3(-2.5, 0, 0), "action": "shrine", "shrine": 0},
		{"at": _bulb_front(1), "action": "bulb", "bulb": 1},   # bulbs in reading order: 1 is the ring's
		{"at": layout.room_center("W")},
		{"at": layout.room_center("W") + Vector3(0, 0, -11.5), "action": "urns"},
		{"at": valves[0].position + Vector3(1.6, 0, 0), "action": "valve", "valve": 0},
		{"at": shrine2.position + Vector3(-2.5, 0, 0), "action": "shrine", "shrine": 1},
		{"at": _bulb_front(0), "action": "bulb", "bulb": 0},   # the side path's
		{"at": secret_front("X"), "action": "secret", "mark": "X"},
		{"at": layout.room_center("l"), "action": "eggs"},
		{"at": secret_front("V"), "action": "secret", "mark": "V"},
		{"at": layout.room_center("T"), "action": "plates", "plates": "rot"},
		{"at": layout.room_center("N")},
		{"at": crossing_plates.position, "action": "plates", "plates": "cross"},
		{"at": ramp_base("crossing", 0)},
	]
	out.append_array(course_leg("crossing", "over"))
	out.append({"at": valves[1].position + Vector3(0, 0, 1.6), "action": "valve", "valve": 1})
	out.append({"at": ramp_base("crossing", 1)})
	out.append_array(course_leg("crossing", "back"))
	out.append_array([
		{"at": ramp_base("crossing", 0)},
		{"at": layout.center_v(layout.find("b")[0]) + Vector3(-1.5, 0, 0), "action": "plates", "plates": "gate"},
		{"at": layout.room_center("B"), "action": "key"},
		{"at": layout.center_v(layout.find("K")[0]) + Vector3(-3.0, 0, 0), "action": "door"},
		{"at": ramp_base("shaft", 0)},
	])
	# The shaft: the hard course to its chest ledge and back, up the vent, the valve, down to D.
	var shaft: JumpCourse = courses.shaft
	out.append_array(course_leg("shaft", "hard"))
	out.append({"at": shaft.mark(shaft.get_meta("chest")), "action": "chests"})
	out.append_array(course_leg("shaft", "hard_back"))
	out.append_array(course_leg("shaft", "up"))
	out.append({"at": shaft_valve.position + Vector3(-1.4, 0, 1.4), "action": "valve", "valve": "shaft"})
	out.append_array(course_leg("shaft", "down"))
	out.append_array([
		{"at": layout.room_center("D")},
		{"at": valves[2].position + Vector3(-1.6, 0, 0), "action": "valve", "valve": 2},
	])
	if mode >= Enums.Mode.HARD:
		out.append({"at": secret_front("Z"), "action": "secret", "mark": "Z"})
		out.append({"at": layout.room_center("H"), "action": "chests"})
	out.append({"at": ramp_base("shaft", 1)})
	out.append_array(course_leg("shaft", "back"))
	out.append_array([
		{"at": ramp_base("shaft", 0)},
		{"at": stair_down.position, "action": "stair"},
		{"at": shrine3.position + Vector3(-2.5, 0, 0), "action": "shrine", "shrine": 2},
		{"at": layout.room_center("M"), "action": "end"},
	])
	return out


## Where to stand to strike bulb `i` (on the corridor beside it, away from the wall).
func _bulb_front(i: int) -> Vector3:
	var b := bulbs[i]
	var cell := layout.cell_of(b.position)
	return layout.center_v(cell) + (layout.center_v(cell) - b.position).normalized() * 0.5


func surface_at(p: Vector3) -> String:
	var c := layout.cell_of(p) if layout else Vector2i.ZERO
	if layout and layout.at(c.x, c.y) in ["1", "2", "3"]:
		return "mire"
	return super.surface_at(p)
