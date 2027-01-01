class_name Crucible
extends DungeonBase
## Region 3's dungeon (PLAN-region3 "The Crucible", step 233 = plan row R3-13): the inside of the Aetherworks dome.
## Three wings round the Containment Atrium, whose dead lift shaft is the loop's heart. Text map and checks:
## tools/crucible_map.py (its docstring is the key).
##   entrance (a shock floor alone) -> hall A -> shrine 1 (q) -> the Atrium (the shaft: stages 1, 2, the car >)
##   west  Research Labs: a laser gate taught alone, lab B (scan bar), a low sweeper to jump, lab C (twin bars),
##         generator 1 in D; secret Y (the vent duct, n); shrine 2 (u); the way back loops to the hall.
##         Generator 1 lowers the lift's first stage, opens the north door g (forced backtrack 1) and re-arms the wing.
##   north Specimen Holding (behind g): tank hall H, conveyor and coolant corridor, cryo lab I (cross), the combination
##         room N (R3-14), Patient Nine's pen F (the Override Key; R3-15), generator 2 in G; secrets X (Trial of the
##         Grid, l) and V (Trial of the Swarm, m). Generator 2 lowers stage 2: the lift is a shortcut across the atrium.
##   east  the Reactor (behind the key door K, forced backtrack 2): safe room Q, reactor lobby O (rotor), the Reactor
##         Climb's pool f (R3-14) up to the gantry U (the Custodian, generator 3; R3-15b); secret Z (Hard: Elite room h).
##   generator 3 wakes the lift car (>): it lands by shrine 3 (z) at the boss arena M (R3-16).
## R3-14 (step 244) added the Reactor Climb's jump course, the combination room's breaker puzzle, the six dungeon events,
## the lab dressing themes and the bot's full route to the boss arena's door.

const ID := &"crucible"
const NAME := "The Crucible"
## The base band (AetherworksField.CRUCIBLE_BAND; Tuning.AETHERWORKS_LEVEL_BONUS lifts it on every mode).
const ZONE_MIN := 30
const ZONE_MAX := 44
const ENTRANCE_Z := 13.0

## Glyphs as in tools/crucible_map.py: rooms A q B C D u H I n m N l F G Q O h U z M; 1 2 the lift's stages, > the car,
## < its landing; k shock floor, L laser gate, y low sweeper, T tripwire, c conveyor, ~ coolant vent; g the sealed door
## generator 1 opens; K key door; f the Reactor Climb's pool (rock until R3-14); P patrol; e event spot; E entrance.
const MAP := [
	"###############################################",
	"##################################FFFFFF#######",
	"######NNNNNNNN####################FFFFFF#######",
	"######NNNNNNNN....................FFFFFF#######",
	"######NNNNNNNN#...####X####...####FFFFFF#######",
	"######NNNNNNNN#.e.#lllllll#.e.####FFFFFF#######",
	"##########.####...#lllllll#...######.###UUUUUU#",
	"##########.########lllllll##########.###UUUUUU#",
	"##########.########lllllll##########.###UUUUUU#",
	"##########.######################GGGGG##UUUUUU#",
	"########IIIIII#######HHHHHHHH####GGGGG###.#####",
	"########IIIIII#######HHHHHHHH....GGGGG###.#####",
	"########IIIIII...cc~.HHHHHHHH####GGGGG#fffff###",
	"########IIIIII###V###HHHHHHHH##########fffff###",
	"########IIIIII#mmmmm#HHHHHHHH##########fffff###",
	"###############mmmmm#####.#############fffff###",
	"###############mmmmm#####.#???#########fffff###",
	"###############mmmmm#####.????#########fffff###",
	"###############mmmmm#####g#???#########fffff###",
	"###############mmmmm#####.##############.######",
	"#########################.##############.######",
	"################nnn##.........##########.######",
	"############...#nnn##.........##########T######",
	"#####BBBBBB#.e.#nnn##..11111..#######OOOOOO####",
	"#####BBBBBB#...##Y###..12221..###QQQ#OOOOOO#hhh",
	"#####BBBBBB..T..L......12>21...KTQQQ.OOOOOOZhhh",
	"#####BBBBBB###.######..12221..###QQQ#OOOOOO#hhh",
	"#####BBBBBB###.######..11111..#######OOOOOO####",
	"#######.######.######.........#################",
	"#######y#####uuu#####.........#################",
	"#######.#####uuu#########.#####################",
	"####CCCCCC###uuu#########.#####################",
	"####CCCCCC############.......##############<###",
	"####CCCCCC############.e...e.#############zzz##",
	"####CCCCCC############.......#############zzz##",
	"#######.#################.################zzz##",
	"#######L#################.#################.###",
	"#######.#########???#####.#################.###",
	"####DDDDD########???#####.##############MMMMMMM",
	"####DDDDD########???#####.##############MMMMMMM",
	"####DDDDD#########?######.##############MMMMMMM",
	"####DDDDD......P......AAAAAA############MMMMMMM",
	"############...#######AAAAAA###qqq######MMMMMMM",
	"############.e.#######AAAAAA...qqq######MMMMMMM",
	"############...#######AAAAAA###qqq#############",
	"#########################.#####################",
	"#########################.#####################",
	"#########################k#####################",
	"#########################.#####################",
	"#########################.#####################",
	"#########################E#####################",
]
const ORIGIN_COL := 25
const BOTTOM_Z := 10.0
const ROOM_CHARS := "AqBCDuHInmNlFGQOhUzM"
## Secret passage -> the room it hides: the vent duct (teaches secrets), the Trial of the Grid, the Trial of the
## Swarm and the Elite room (Hard and up; rock below).
const SECRETS := {"Y": "n", "X": "l", "V": "m", "Z": "h"}
const SECRET_MARKS := "YXVZ"
## The lift shaft's pits, outermost first (cells of the map, inclusive rectangles); stage k lowers with generator k+1.
const STAGES := [Rect2i(23, 23, 5, 5), Rect2i(24, 24, 3, 3)]
const KEY_ID := &"override_key"
const KEY_NAME := "Override Key"
const PATROLS := ["Gristlehop", "Bulwark"]
## Corridor cells whose lasers sleep until a generator starts (rearm_<n>), and where its Sentries deploy.
## No post stands in a safe room (step 430: one stood in the middle of `Q`).
const REARM := {
	1: {"wires": [Vector2i(16, 41), Vector2i(20, 41)], "gates": [Vector2i(19, 25), Vector2i(12, 25), Vector2i(18, 41)], "posts": [Vector2i(21, 25), Vector2i(11, 41)]},
	2: {"gates": [Vector2i(19, 3), Vector2i(31, 3), Vector2i(16, 12)], "posts": [Vector2i(25, 3), Vector2i(15, 12)]},
	3: {"gates": [Vector2i(36, 25), Vector2i(40, 21)], "posts": [Vector2i(32, 25)]},
}
## The alarm (step 411, `CrucibleAlarm`; the plan: wings 1 and 3). `gen` re-arms the wing; `zone` its cells (the hall, the
## atrium and the key door are outside); `boxes` [cell, offset]; `posts` [cell, offset] a Sentry on watch from the start, its
## back to the way in. The wing's tripwires are the map's `T` in its zone, and REARM's `wires`, asleep until the generator.
const ALARMS := {
	&"west": {"name": "Research Labs", "gen": 0, "zone": [Rect2i(0, 21, 22, 27)],
		"boxes": [[Vector2i(11, 25), Vector3(1.0, 0, -1.9)], [Vector2i(17, 41), Vector3(0, 0, -1.9)]], "posts": []},
	&"east": {"name": "Reactor", "gen": 2, "zone": [Rect2i(32, 22, 15, 6), Rect2i(39, 6, 8, 16)],
		"boxes": [[Vector2i(40, 22), Vector3(1.9, 0, -1.6)]], "posts": [[Vector2i(40, 20), Vector3(-1.5, 0, 0)]]},
}
## What a saved run calls each trial once it is finished (`_keep_trial`).
const TRIAL_KEYS := {&"grid": "grid_plates", &"swarm": "swarm_trial"}
const URNS := {
	"n": [Vector3(1.8, 0, -5.0), Vector3(-1.6, 0, -5.6), Vector3(1.2, 0, 5.4)],
}
const HARD_EXTRAS := ["Gristlehop", "Splicerling", "Sentry", "Voltoad"]
## The look (step 274): the inside of a research station left to rot. Grimy tiles and steel deck, enamelled panels
## with rust and torn-out cavities, lab furniture along the walls (LabDressing, LabKit), moss creeping back in.
## `furniture` lists the pieces each room theme draws from, in turn.
const DRESSING := {
	"floor": Color(0.25, 0.28, 0.275), "room_floor": Color(0.4, 0.44, 0.42),
	"wall": Color(0.46, 0.52, 0.49), "trim": Color(0.2, 0.23, 0.225),
	"moss": Color(0.18, 0.29, 0.15), "vein": Color(0.62, 0.9, 0.84),
	"floor_style": "lab", "wall_style": 2,
	"water_deep": Color(0.02, 0.035, 0.04), "water_shallow": Color(0.04, 0.065, 0.07),
	"puddle": Color(0.08, 0.12, 0.12), "weed": Color(0.17, 0.3, 0.15),
	"corner_props": ["server", "tank_broken", "debris", "drums", "lockers"],
	"room_light": Color(0.7, 0.92, 0.86), "room_light_energy": 1.5,
	"room_lights": {"q": Color(1.0, 0.8, 0.55), "u": Color(1.0, 0.8, 0.55), "z": Color(1.0, 0.8, 0.55),
		"Q": Color(0.7, 0.9, 1.0), "M": Color(0.45, 0.6, 1.0)},
	"bare_rooms": "M",
	"room_themes": {"A": "hall", "B": "lab", "C": "lab", "I": "cryo", "N": "control", "D": "power", "H": "tanks",
		"G": "power", "F": "tanks", "O": "power", "U": "power", "Q": "quarters", "h": "lab", "l": "control", "m": "tanks",
		"q": "quarters", "u": "quarters", "z": "power"},
	"furniture_share": 0.75,
	"furniture": {
		"hall": ["window", "lockers", "console", "cables", "lamp", "bench_tipped", "vines"],
		"lab": ["bench", "window", "bench", "lamp", "gurney", "server", "bench_tipped", "cables"],
		"cryo": ["tank", "pipes", "bench", "tank_broken", "vent", "gurney", "lamp"],
		"control": ["server", "console", "server", "cables", "console", "lamp", "server_fallen"],
		"tanks": ["tank", "tank", "tank_broken", "pipes", "tank", "console", "vines", "tank_broken"],
		"power": ["pipes", "server", "vent", "cables", "console", "pipes", "drums", "lamp"],
		"quarters": ["lockers", "lamp", "window", "vines", "cables"],
	},
}
## The shaft's low aether glow (glow only on aether).
## Step 715 (owner: "25% harder"): the nine rooms use most of their budget now, and each enemy pays this much of its XP and shards,
## so you don't outlevel the bosses behind them (as the Hollow's, step 710). No poison kinds: a wave with them was mostly poison.
const ROOM_REWARD := 0.7
const PIT_GLOW := Color(0.35, 0.75, 1.0)
const SHAFT := preload("res://scripts/visuals/shaders/lift_shaft.gdshader")
## The combination room's breakers (A, B, C): its east fence burns unless A and C are up and B is down; the decoy fence
## over the cache answers the other way round ("A on = B off").
const BREAKER_RULES := {&"n_fence": {"on": [0, 2], "off": [1]}, &"n_decoy": {"on": [1], "off": []}}
const GEN_SPOTS := {"D": Vector3(0, 0, -6.0), "G": Vector3(0, 0, -5.0), "U": Vector3(0, 0, -4.0)}

signal lab_log(entry: Dictionary)
signal alarm_said(text: String)
signal alarm_text(text: String)      # the HUD's bell and pips ("" hides it)

## Generators 1-3 (D, G, U), the stages of the lift lowered so far.
var generators: Array[Valve] = []
var started: Array[bool] = [false, false, false]
var north_door: PuzzleGate
var lift_down: DungeonDoor
var lift_up: DungeonDoor
var chute: DungeonDoor            # the gantry's service chute: the way back to the atrium once generator 3 runs
var shrine3: Shrine
var terminal: LabTerminal
var patient_room: AmbushRoom      # Patient Nine's pen (step 246: the mini-boss, its six tanks and pipes)
var pen_tanks: Array[EggCluster] = []   # its tanks (tag PatientNine.TANK_TAG; never armed, not the trials' eggs)
var pen_lasers: PenLasers         # its wall lasers (step 664)
var custodian_room: AmbushRoom    # the gantry (R3-15b)
var wash_down: WashDown           # its own hazards (step 680)
var boss_room: Rect2i             # the arena M
var zero_room: AmbushRoom         # step 247 (R3-16): Specimen Zero's arena (M)
var hidden_room: AmbushRoom
var hidden_chests: Array[Chest] = []
var sweeps := {}                  # room id -> its security sweep
var alarms := {}                  # wing ("west", "east") -> its CrucibleAlarm
var deployed := 0                 # Sentries a generator has put on its wing's posts
var grid: GridTrial               # secret X (step 678)
var swarm: SwarmTrial             # secret V
var puzzle_store := {}
var courses := {}                 # "climb": the Reactor Climb (CrucibleCourses)
var breakers: BreakerPanel
var n_cache: Chest
var climb_chest: Chest
var _pits: Array[Node3D] = []
var _rims: Array[Node3D] = []
var _map_stage: Array = []
var _lift_signs: Array[Label3D] = []   # step 546: how many generators are left, on the shaft's rim


func _init() -> void:
	dungeon_id = ID
	dungeon_name = NAME
	zone_min = ZONE_MIN
	zone_max = ZONE_MAX
	entrance_z = ENTRANCE_Z
	secrets = SECRETS
	secret_marks = SECRET_MARKS
	secret_hint = "A service panel here sounds hollow..."
	theme = DRESSING
	affinity = Tuning.AFFINITY_WEIGHTS.default
	hard_extras = HARD_EXTRAS
	urn_spots = URNS
	key_line = "The Override Key turns. The Reactor's blast door grinds open."
	boss_title = "Specimen Zero"
	room_frame = Tuning.CAMERA_ROOM_FRAME_HOLLOW
	event_set = "aetherworks"
	# The west corridor's alcove is walked twice (out to generator 1 and back through the atrium).
	event_backtrack = [Vector2i(13, 23)]


static func make_layout(p_mode: Enums.Mode) -> TileLayout:
	var l := TileLayout.new(MAP, ORIGIN_COL, BOTTOM_Z, ROOM_CHARS)
	l.open_south = ""   # a place of its own: the way out is a door in the walled mouth
	if p_mode < Enums.Mode.HARD:
		l.fill("hZ")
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
	exit_door.glow_color = Color(0.7, 0.9, 1.0)
	exit_door.height = 3.6
	exit_door.depth = 2.4
	exit_door.position = entrance_point() + Vector3(0, 0, 0.4)
	exit_door.rotation.y = PI
	add_child(exit_door)
	exit_door.used.connect(func(p): exit_requested.emit(p))
	var patrol_cells := layout.find("P")
	for i in patrol_cells.size():
		_patrol(PATROLS[i % PATROLS.size()], layout.center_v(patrol_cells[i]) + Vector3(0.6, 0.1, 0))

	# Waves within the Normal budget (Encounter.cost_of, points per kind: Encounter.THREAT; SETS.aetherworks lifts it 25%). A sweep room has no Voltoad (Shock) and no
	# Cablestalker (its drag) on Normal (Encounter.lasers_allowed); every kind of the region is cast somewhere.
	var a := _ambush("A", &"hall", [
		[{"kind": "Gristlehop", "count": 3}, {"kind": "Splicerling", "count": 4}, {"kind": "Sentry", "count": 1}, {"kind": "Hexlantern", "count": 1}],
		[{"kind": "Bulwark", "count": 2}, {"kind": "Gristlehop", "count": 2},
			{"kind": "Splicerling", "count": 3, "style": "hatch", "at": Vector3(-12, 0, -6)}],
	])
	shrine = _shrine(layout.room_center("q") + Vector3(3.0, 0, 0), &"shrine")
	_plain("q")
	# West wing: the scan bar's lab, the twin bars' lab, generator 1's room.
	var b := _ambush("B", &"lab1", [
		[{"kind": "Gristlehop", "count": 3}, {"kind": "Sentry", "count": 2}, {"kind": "Splicerling", "count": 4}],
		[{"kind": "Bulwark", "count": 2}, {"kind": "Gristlehop", "count": 3}, {"kind": "Sentry", "count": 1}, {"kind": "Hexlantern", "count": 1}],
	], "room", [{"wave": 1, "down": 0.5, "style": "drop", "entries": [{"kind": "Splicerling", "count": 4}]}])
	_sweep(b, "B", LaserHazard.Kind.SCAN)
	var c := _ambush("C", &"lab2", [
		[{"kind": "Splicerling", "count": 6}, {"kind": "Sentry", "count": 2}, {"kind": "Gristlehop", "count": 2}, {"kind": "Hexlantern", "count": 1}],
		[{"kind": "Bulwark", "count": 2}, {"kind": "Splicerling", "count": 4}, {"kind": "Gristlehop", "count": 2}],
	], "room", [{"wave": 1, "down": 0.5, "style": "drop", "entries": [{"kind": "Gristlehop", "count": 2}]}])
	_sweep(c, "C", LaserHazard.Kind.TWIN)
	shrine2 = _shrine(layout.room_center("u") + Vector3(0, 0, 3.0), &"shrine2")
	_plain("u")
	var d := _ambush("D", &"gen1", [
		[{"kind": "Voltoad", "count": 2}, {"kind": "Gristlehop", "count": 3}, {"kind": "Splicerling", "count": 4},
			{"kind": "Sentry", "count": 1}],
		[{"kind": "Voltoad", "count": 1, "variant": Enums.Variant.ELITE}, {"kind": "Bulwark", "count": 1}, {"kind": "Splicerling", "count": 4}],
	], "room", [{"wave": 1, "down": 0.5, "style": "drop", "entries": [{"kind": "Gristlehop", "count": 2}]}])
	# North wing: the tank hall, the cryo lab, the combination room, Patient Nine's pen, generator 2's room.
	var h := _ambush("H", &"tanks", [
		[{"kind": "Splicerling", "count": 8, "style": "hatch", "at": Vector3(-14, 0, -8)}, {"kind": "Voltoad", "count": 2},
			{"kind": "Hexlantern", "count": 1}],
		[{"kind": "Voltoad", "count": 2}, {"kind": "Cablestalker", "count": 2, "style": "burrow"},
			{"kind": "Splicerling", "count": 4}],
	])
	var i_room := _ambush("I", &"cryo", [
		[{"kind": "Gristlehop", "count": 3}, {"kind": "Splicerling", "count": 4}, {"kind": "Sentry", "count": 1}, {"kind": "Hexlantern", "count": 1}],
		[{"kind": "Bulwark", "count": 2}, {"kind": "Sentry", "count": 2}, {"kind": "Gristlehop", "count": 2}],
	], "room", [{"wave": 1, "down": 0.5, "style": "drop", "entries": [{"kind": "Splicerling", "count": 4}]}])
	_sweep(i_room, "I", LaserHazard.Kind.CROSS)
	var n := _ambush("N", &"combination", [
		[{"kind": "Overseer", "count": 1, "variant": Enums.Variant.NORMAL}, {"kind": "Bulwark", "count": 1},
			{"kind": "Sentry", "count": 2}, {"kind": "Gristlehop", "count": 2}],
		[{"kind": "Voltoad", "count": 2}, {"kind": "Splicerling", "count": 6}, {"kind": "Sentry", "count": 1}, {"kind": "Bulwark", "count": 1}]])
	if mode >= Enums.Mode.HARD:   # the fifth sweep room (the plan: 4 on Normal, 5 on Hard)
		_sweep(n, "N", LaserHazard.Kind.RING)
	# Patient Nine (step 246, R3-15), alone (a placed NORMAL entry: no padding adds), in its pen of six tanks.
	_build_patient_pen()
	patient_room = _ambush("F", &"patient9", [
		[{"kind": "Patient Nine", "count": 1, "at": Vector3(0, 0, -3.0), "variant": Enums.Variant.NORMAL}],
	])
	patient_room.level_bonus = 2
	patient_room.sealed.connect(func(_r):   # every try finds its six tanks whole
		for t in pen_tanks:
			t.restock())
	patient_room.cleared.connect(func(r: AmbushRoom):
		key_dropped.emit(r.position + Vector3(0, 0.5, 0), KEY_ID, KEY_NAME), CONNECT_ONE_SHOT)
	var g := _ambush("G", &"gen2", [
		[{"kind": "Gristlehop", "count": 3}, {"kind": "Cablestalker", "count": 2, "style": "burrow"},
			{"kind": "Splicerling", "count": 4}, {"kind": "Gristlehop", "count": 1}],
		[{"kind": "Voltoad", "count": 2}, {"kind": "Sentry", "count": 2}, {"kind": "Bulwark", "count": 2}],
	], "room", [{"wave": 1, "down": 0.5, "style": "hatch", "at": Vector3(8, 0, 6),
		"entries": [{"kind": "Splicerling", "count": 5}]}])
	# East wing: the key door, the safe room (no spawns), the reactor lobby, the gantry (rows R3-14, R3-15b).
	key_door = KeyDoor.new()
	key_door.width = 5.2
	key_door.key_id = KEY_ID
	key_door.key_name = KEY_NAME
	key_door.door_color = Color(0.3, 0.34, 0.4)
	key_door.key_hint = "Patient Nine holds it, at the far end of the north wing."
	_place_across(key_door, layout.find("K")[0])
	key_door.has_key = func(): return run.has_key(KEY_ID)
	add_child(key_door)
	key_door.used.connect(func(_p): door_opened.emit())
	_plain("Q")
	var o := _ambush("O", &"reactor", [
		[{"kind": "Bulwark", "count": 2}, {"kind": "Sentry", "count": 2}, {"kind": "Gristlehop", "count": 2}, {"kind": "Hexlantern", "count": 1}],
		[{"kind": "Bulwark", "count": 1, "variant": Enums.Variant.ELITE}, {"kind": "Sentry", "count": 1}, {"kind": "Splicerling", "count": 6}],
	], "room", [{"wave": 1, "down": 0.5, "style": "drop", "entries": [{"kind": "Gristlehop", "count": 2}]}])
	_sweep(o, "O", LaserHazard.Kind.ROTOR)
	# The Custodian (step 249, R3-15b), alone (a placed NORMAL entry: no padding adds), in the middle of the gantry.
	custodian_room = _ambush("U", &"custodian", [
		[{"kind": "Custodian", "count": 1, "at": Vector3(0, 0, 0), "variant": Enums.Variant.NORMAL}],
	])
	custodian_room.level_bonus = 2
	wash_down = WashDown.build(self, layout.room_center("U"), layout.room_size("U") * 0.5, mode)
	# Path ambushes: conduit stalkers on the way up from the hall, a drop-in on the north wing's top corridor.
	triggers.append(_trigger(&"path1", Vector2i(25, 37), Encounter.waves("aw_conduit_ambush", rng, Enums.Mode.NORMAL)))
	triggers.append(_trigger(&"path2", Vector2i(25, 3), Encounter.waves("aw_skirmish", rng, Enums.Mode.NORMAL)))
	# Below the lift: shrine 3 by the landing, then the boss's arena (R3-16).
	shrine3 = _shrine(layout.room_center("z") + Vector3(3.0, 0, 0), &"shrine3")
	_plain("z")
	# Specimen Zero (step 247, R3-16; GDD 18): alone in arena M (a placed NORMAL entry: no padding adds); it builds the
	# Breach's coolant channels, rails and prisms itself.
	# Built without moving the dungeon's random stream (an ambush draws a seed): every later roll (the events' spots,
	# the dressing) stays as R3-14 tuned it.
	var rng_state := rng.state
	zero_room = _ambush("M", &"boss", [
		[{"kind": "Specimen Zero", "count": 1, "at": SpecimenZero.START, "variant": Enums.Variant.NORMAL}],
	], "boss")
	rng.state = rng_state
	zero_room.level_bonus = 3
	boss_room = layout.room_rect("M")
	_build_generators()
	_build_courses()
	_build_combination()
	_build_lift()
	_build_gates()
	_build_secret_content()
	if mode >= Enums.Mode.HARD:
		_build_hidden_room()
	for room in URNS:
		_urns(String(room))
	_build_hazards()
	_build_alarms()
	_build_terminal()
	_seal_secrets()
	for r in [a, b, c, d, h, i_room, n, g, o]:
		r.reward = ROOM_REWARD
	rooms = [a, b, c, d, h, i_room, n, patient_room, g, o, custodian_room, zero_room]
	if hidden_room:
		rooms.append(hidden_room)
	var bb := layout.bounds().grow(30.0)
	_water(Vector3(bb.get_center().x, 0, bb.get_center().y), bb.size)
	dressing = LabDressing.build_lab(self, layout, DRESSING, _keep_clear(), hash(ID) + int(mode))


## The return portal: it appears in arena M once Specimen Zero falls (south of the middle, behind its start).
func open_portal() -> ReturnPortal:
	portal = ReturnPortal.new()
	portal.position = layout.room_center("M") + Vector3(0, 0, 9.0)
	add_child(portal)
	portal.used.connect(func(p): portal_used.emit(p))
	return portal


# --- Security sweeps -----------------------------------------------------------------------------------

## A security sweep that wakes when `r`'s doors slam and sleeps when it is cleared (or reset).
func _sweep(r: AmbushRoom, ch: String, k: LaserHazard.Kind) -> LaserHazard:
	var l := LaserHazard.security(k, layout.room_center(ch), layout.room_size(ch), mode)
	l.tag = StringName("sweep_%s" % r.room_id)
	_laser(l)
	r.sealed.connect(func(_r): l.set_active(true))
	r.cleared.connect(func(_r): l.set_active(false))
	sweeps[r.room_id] = l
	return l


func reset_unfinished_rooms() -> void:
	super.reset_unfinished_rooms()
	for l in sweeps.values():
		l.set_active(false)
	for al in alarms.values():
		al.reset()
	for t in [grid, swarm]:
		t.cancel()


# --- Generators and the lift ------------------------------------------------------------------------------

func _persist(piece: Node, id: StringName) -> void:
	if "save_id" in piece:
		piece.save_id = id
	piece.save_key = PuzzleSave.key(ID, id)
	piece.store = puzzle_store


func _build_generators() -> void:
	for k in 3:
		var ch := "DGU"[k]
		var v := Valve.new()
		v.valve_name = "generator %d" % (k + 1)
		v.group = &"generators"
		v.position = layout.room_center(ch) + GEN_SPOTS[ch]
		add_child(v)
		_persist(v, StringName("generator%d" % (k + 1)))
		var kk := k
		v.turned.connect(func(_v): _start_generator(kk))
		generators.append(v)
	# Step 381 (owner): generator 3 wakes the lift and the chute, so it waits for the Custodian; without this it could be
	# started mid-fight and the Custodian skipped.
	generators[2].lock_text = "The Custodian guards this generator. Defeat it first."
	custodian_room.cleared.connect(func(_r): generators[2].lock_text = "")


## Generator k starts: the lift drops a stage, wing k's security wakes (its dormant lasers cycle and Sentries deploy
## at their posts) and generator 1 opens the north door. `silent` is a saved run laid back on a rebuilt dungeon.
func _start_generator(k: int, silent := false) -> void:
	if started[k]:
		return
	started[k] = true
	run.add_key(StringName(generators[k].save_key))
	_say_lift()
	if not silent:
		tell(generator_line(k))
	if k < STAGES.size():
		_lower(k, silent)
	if k == 0:
		if silent:
			north_door.open_now()
		else:
			north_door.open()
	if k == 2:
		lift_down.set_lock("")
		chute.set_lock("")
	if not is_inside_tree():
		return
	LaserHazard.set_group_active(get_tree(), StringName("rearm_%d" % (k + 1)), true)
	for al in alarms.values():
		if al.gen == k:
			al.rearm(silent)
	if not silent:
		for cell in REARM[k + 1].posts:
			_patrol("Sentry", layout.center_v(cell) + Vector3(0, 0.1, 0))
			deployed += 1


## Step 546: what each generator did and where to go next (only the wing's alarm spoke up).
func generator_line(k: int) -> String:
	match k:
		0: return "Generator 1 runs, and the lift drops a stage. The sealed door north of the atrium is open."
		1: return "Generator 2 runs, and the lift drops again: you can walk across the shaft.%s" % (
			"" if started[2] else " The last generator is in the Reactor, east of the atrium.")
	return "Generator 3 runs, and the lift is live. The service chute on this gantry takes you straight to it."


func _say_lift() -> void:
	var rim := started.find(false)   # the outermost stage still open; past the last, the car itself stands there
	if rim >= 0 and not _lift_signs.is_empty():
		place_rim_signs(_lift_signs, _area(STAGES[mini(rim, STAGES.size() - 1)]))
	for l in _lift_signs:
		l.text = "Dead lift\nGenerators running: %d of 3" % started.count(true)
		l.visible = not started[2]


func _lower(k: int, silent: bool) -> void:
	if k + 1 < _pits.size() and is_instance_valid(_pits[k + 1]):
		_pits[k + 1].visible = true
	if silent or not _pits[k].is_inside_tree():
		_pits[k].queue_free()
	else:
		var tw := _pits[k].create_tween()
		tw.tween_property(_pits[k], "position:y", -0.8, 1.6).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(_pits[k].queue_free)
	_rims[k].queue_free()
	_map_stage[k].kind = "path"


func stages_lowered() -> int:
	return started.slice(0, STAGES.size()).count(true)


## The shaft: a pit under each stage and an invisible rim round it (shots pass) until its generator starts, then the
## lift car's door in the middle and the landing's way back up.
func _build_lift() -> void:
	for k in STAGES.size():
		var area := _area(STAGES[k])
		var pit := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = area.size
		pit.mesh = plane
		var m := ShaderMaterial.new()   # step 546: it looks down a shaft (it was a flat blue square)
		m.shader = SHAFT
		m.set_shader_parameter("half_size", area.size * 0.5)
		m.set_shader_parameter("glow", PIT_GLOW)
		pit.material_override = m
		pit.visible = k == 0   # the second stage's hole shows once the first has filled round it
		pit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pit.position = Vector3(area.get_center().x, 0.06 + 0.03 * k, area.get_center().y)
		add_child(pit)
		_pits.append(pit)
		_rims.append(_rim(area))
		_map_rect(Vector3(area.get_center().x, 0, area.get_center().y), area.size, "toxic")
		_map_stage.append(map_rects[-1])
	_lift_signs = rim_signs(_area(STAGES[0]), Color(0.7, 0.92, 1.0))
	_say_lift()
	lift_down = _lift_door(layout.center_v(layout.find(">")[0]), "ride the lift down", "Lift down", 0.0)
	lift_down.set_lock("The lift is dead. Start the third generator.")
	lift_down.used.connect(func(p): travel_requested.emit(p, landing_point(), "Ride the lift down?"))
	chute = _lift_door(layout.room_center("U") + Vector3(8.0, 0, 5.0), "ride the service chute to the atrium", "Service chute", 0.0)
	chute.set_lock("The chute is dead. Start the generator.")
	chute.used.connect(func(p): travel_requested.emit(p, lift_top_point(), "Ride the service chute back to the atrium?"))
	lift_up = _lift_door(layout.center_v(layout.find("<")[0]) + Vector3(0, 0, -1.0), "ride the lift up", "Lift up", PI)
	lift_up.used.connect(func(p): travel_requested.emit(p, lift_top_point(), "Ride the lift back up?"))


func _lift_door(at: Vector3, action: String, title: String, turn: float) -> DungeonDoor:
	var s := DungeonDoor.new()
	s.action_text = action
	s.title = title
	s.frame_color = DRESSING.trim
	s.glow_color = PIT_GLOW
	s.height = 3.2
	s.depth = 1.6
	s.position = at
	s.rotation.y = turn
	add_child(s)
	return s


func landing_point() -> Vector3:
	return layout.center_v(layout.find("<")[0]) + Vector3(0, 0.1, 3.0)


func lift_top_point() -> Vector3:
	return layout.center_v(layout.find(">")[0]) + Vector3(0, 0.1, 3.0)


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


func _build_gates() -> void:
	north_door = PuzzleGate.new()
	north_door.width = 5.2
	north_door.key_name = "Security door"
	north_door.hint = "Sealed. The generator in the west wing opens it."
	_place_across(north_door, layout.find("g")[0])
	add_child(north_door)


## After GateReturn.apply_run: what the saved run had solved comes back, silently.
func restore_run() -> void:
	for k in run.keys:
		if String(k).begins_with(String(ID) + "/"):
			puzzle_store[String(k)] = true
	for v in generators:
		v.apply_solved()
	for k in generators.size():
		if generators[k].is_turned:
			_start_generator(k, true)
	for t in TRIAL_KEYS:
		_restore_trial(t)
	if breakers.is_solved:
		_n_fence_off()
	for al in alarms.values():
		al.restore()


# --- Hazards -----------------------------------------------------------------------------------------------

## A hazard of the lab set (a shock floor's grating reskin, a conveyor's heading) added like `_hazard`.
func _lab_hazard(kind: FloorHazard.Kind, at: Vector3, sz: Vector2, offset := 0.0, heading := 0.0) -> FloorHazard:
	var hz := FloorHazard.make(kind, at, sz, offset, mode)
	hz.lab = kind == FloorHazard.Kind.SHOCK
	hz.heading = heading
	add_child(hz)
	hz.hurt.connect(func(p, amount): hazard_hit.emit(hz, p, amount))
	hazards.append(hz)
	var foot := sz if kind != FloorHazard.Kind.COOLANT else Vector2.ONE * FloorHazard.GEYSER_RADIUS * 2.0
	_map_rect(at, foot, hz.map_kind())
	return hz


## Patient Nine's pen (step 246, R3-15; PatientNine): six specimen tanks on a ring, pipes from each tank's top up
## to PatientNine.PIPE_Y and in to a hub over the centre (its pipe run follows them), two coolant vents that
## sleep until it drops to half health (tag PatientNine.VENT_TAG), and the wall lasers (step 664, PenLasers; dark until it
## comes). The tanks hold nothing (count 0, never armed): any blow smashes one, and a smashed tank is one it can't drink from.
func _build_patient_pen() -> void:
	var pc := layout.room_center("F")
	var ring := 8.5
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.26, 0.3, 0.32)
	steel.metallic = 0.6
	steel.roughness = 0.5
	var hub := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.7
	hm.bottom_radius = 0.7
	hm.height = 0.9
	hub.mesh = hm
	hub.material_override = steel
	hub.position = pc + Vector3(0, PatientNine.PIPE_Y, 0)
	add_child(hub)
	for i in 6:
		var a := TAU * i / 6.0
		var at := pc + Vector3(cos(a), 0, sin(a)) * ring
		var t := EggCluster.new()   # built before the dungeon is in the tree: placed by position
		t.style = "tank"
		t.kind = "Splicerling"
		t.count = 0
		t.mode = mode
		t.tag = PatientNine.TANK_TAG
		t.look_seed = 90 + i * 17
		t.position = at
		add_child(t)
		pen_tanks.append(t)
		_pen_pipe(at + Vector3(0, 1.95, 0), at + Vector3(0, PatientNine.PIPE_Y, 0), steel)
		_pen_pipe(at + Vector3(0, PatientNine.PIPE_Y, 0), pc + Vector3(0, PatientNine.PIPE_Y, 0), steel)
	for off in PatientNine.VENT_AT:
		var v := _lab_hazard(FloorHazard.Kind.COOLANT, pc + off, Vector2(5, 5))
		v.tag = PatientNine.VENT_TAG
		v.set_active(false)
	pen_lasers = PenLasers.build(self, pc, layout.room_size("F") * 0.5, mode)
	pen_lasers.hurt.connect(func(l, p, amount): laser_hit.emit(l, p, amount))


func _pen_pipe(a: Vector3, b: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.22
	cm.bottom_radius = 0.22
	cm.height = a.distance_to(b)
	cm.radial_segments = 10
	m.mesh = cm
	m.material_override = mat
	var y := (b - a).normalized()   # the cylinder's axis is its local Y
	var x := y.cross(Vector3.FORWARD if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	m.transform = Transform3D(Basis(x, y, x.cross(y)).orthonormalized(), (a + b) * 0.5)
	add_child(m)


func _corridor_ns(cell: Vector2i) -> bool:
	return layout.is_floor(cell.x, cell.y - 1) or layout.is_floor(cell.x, cell.y + 1)


## The set (GDD 14, lab): a shock floor alone on the entrance, then the first laser gate and a low sweeper alone in
## wing 1; conveyors and a coolant vent in wing 2's corridor; the same in the tank hall; all of it sleeping or awake
## by generator (rearm_n lasers wake with generator n).
func _build_hazards() -> void:
	var i := 0
	for cell in layout.find("k"):
		_lab_hazard(FloorHazard.Kind.SHOCK, layout.center_v(cell), Vector2(5, 5), i * 1.3)
		i += 1
	var ac := layout.room_center("A")
	for off in [Vector3(-12, 0, -6.5), Vector3(12, 0, 6.5)]:
		_lab_hazard(FloorHazard.Kind.SHOCK, ac + off, Vector2(4, 4), i * 1.1)
		i += 1
	var hc := layout.room_center("H")
	for off in [Vector3(-13, 0, -7.5), Vector3(13, 0, 7.5)]:
		_lab_hazard(FloorHazard.Kind.COOLANT, hc + off, Vector2(5, 5), i * 0.9)
		i += 1
	for cell in layout.find("~"):
		_lab_hazard(FloorHazard.Kind.COOLANT, layout.center_v(cell), Vector2(5, 5))
	var belts := layout.find("c")
	if not belts.is_empty():   # one lane over the run of cells, carrying east (against you, on the way west)
		var mid := Vector3.ZERO
		for cell in belts:
			mid += layout.center_v(cell)
		mid /= belts.size()
		_lab_hazard(FloorHazard.Kind.CONVEYOR, mid, Vector2(TileLayout.CELL * belts.size(), 5), 0.0, 0.0)
	for cell in layout.find("L"):
		_gate_at(cell, 0.0, &"")
	for cell in layout.find("y"):
		var west := not layout.is_floor(cell.x - 1, cell.y)
		var l := LaserHazard.sweeper(layout.center_v(cell) + Vector3(-2.3 if west else 2.3, 0, 0), true, true,
			-PI * 0.5 if west else PI * 0.5, 4.6, mode)
		_laser(l)
	for cell in layout.find("T"):
		_wire_at(cell, &"tripwire")
	for gen in REARM:   # dormant until the wing's generator starts
		var phase := 0.0
		for cell in REARM[gen].gates:
			_gate_at(cell, phase, StringName("rearm_%d" % gen), false)
			phase += 0.9
		for cell in REARM[gen].get("wires", []):
			_wire_at(cell, StringName("rearm_%d" % gen), false)


## A tripwire across the corridor cell (turned to its run).
func _wire_at(cell: Vector2i, tag: StringName, awake := true) -> LaserHazard:
	var at := layout.center_v(cell)
	var tw := LaserHazard.tripwire(at - Vector3(2.5, 0, 0), 0.0, TileLayout.CELL) if _corridor_ns(cell) \
		else LaserHazard.tripwire(at - Vector3(0, 0, 2.5), PI * 0.5, TileLayout.CELL)
	tw.tag = tag
	tw.active = awake
	return _laser(tw)


## A laser gate across the corridor cell (turned to its run).
func _gate_at(cell: Vector2i, offset: float, tag: StringName, awake := true) -> LaserHazard:
	var at := layout.center_v(cell)
	var ns := _corridor_ns(cell)
	var l: LaserHazard
	if ns:   # a north-south corridor: the beam runs east-west
		l = LaserHazard.gate(at - Vector3(2.5, 0, 0), 0.0, TileLayout.CELL, offset, mode)
	else:
		l = LaserHazard.gate(at - Vector3(0, 0, 2.5), PI * 0.5, TileLayout.CELL, offset, mode)
	l.tag = tag
	l.active = awake
	return _laser(l)


# --- The alarm (step 411) -----------------------------------------------------------------------------------

func _build_alarms() -> void:
	var rng_state := rng.state   # the Sentry's roll mustn't move the events' and the dressing's (as for arena M)
	for id in ALARMS:
		var spec: Dictionary = ALARMS[id]
		var al := CrucibleAlarm.new()
		al.name = "Alarm_%s" % id
		al.setup(self, id, spec)
		add_child(al)
		alarms[id] = al
		var tag := StringName("rearm_%d" % (int(spec.gen) + 1))
		for l in lasers:
			if l.kind == LaserHazard.Kind.TRIPWIRE and (l.tag == tag or al.has_point(l.position)):
				al.add_wire(l, l.tag == tag)
			elif l.kind == LaserHazard.Kind.GATE and l.tag == tag:
				al.gates.append(l)
		for b in spec.boxes:
			var box := AlarmBox.new()
			box.position = layout.center_v(b[0]) + b[1]
			add_child(box)
			al.add_box(box)
		for post in spec.posts:
			_patrol("Sentry", layout.center_v(post[0]) + post[1] + Vector3(0, 0.1, 0))
		al.said.connect(func(t): alarm_said.emit(t))
		al.text_changed.connect(func(t): alarm_text.emit(t))
	rng.state = rng_state


# --- The safe room ----------------------------------------------------------------------------------------

func _build_terminal() -> void:
	terminal = LabTerminal.new()
	terminal.entry = {"kind": "study", "target": "Splicerling",
		"text": "Office log: the tanks in Holding drain when cracked. A cracked tank grows nothing. Rest here; the reactor will not."}
	terminal.position = layout.room_center("Q") + Vector3(-4.0, 0, 0)
	terminal.rotation.y = PI * 0.5
	add_child(terminal)
	terminal.read_log.connect(func(t, _p): lab_log.emit(t.entry))


# --- The Reactor Climb ------------------------------------------------------------------------------------

## The south-west corner of course `key`'s pool cells (its local origin).
func course_origin(key: String) -> Vector3:
	var site: Dictionary = CrucibleCourses.SITES[key]
	return layout.center_v(Vector2i(site.cols[0], site.rows[1])) + Vector3(-2.5, 0, 2.5)


func _build_courses() -> void:
	for key in CrucibleCourses.SITES:
		var c := CrucibleCourses.build(key)
		c.position = course_origin(key)
		add_child(c)
		courses[key] = c
		var sz := CrucibleCourses.size_of(key)
		_map_rect(c.position + Vector3(sz.x * 0.5, 0, -sz.y * 0.5), sz, "water")
		# The lasers over it (all tall: a low beam never reaches a platform's height).
		var ga := LaserHazard.gate(c.position + CrucibleCourses.GATE_A, 0.0, 5.0, 0.0, mode)
		_laser(ga)
		var sw := LaserHazard.sweeper(c.position + CrucibleCourses.SWEEPER_AT, false, true, -PI, 4.5, mode)
		_laser(sw)
		if mode >= Enums.Mode.HARD:   # the Hard-only second gate across the rail's last hop
			_laser(LaserHazard.gate(c.position + CrucibleCourses.GATE_B, PI * 0.5, 5.0, 0.9, mode))


## The Climb's banks as a pair of floor cells it joins (both ways).
func course_bridges() -> Array:
	var out := []
	for key in CrucibleCourses.SITES:
		out.append([layout.cell_of(ramp_base(key, 0)), layout.cell_of(ramp_base(key, 1))])
	return out


## Where a walker lines up for ramp `i` of course `key` (world).
func ramp_base(key: String, i: int) -> Vector3:
	return course_origin(key) + CrucibleCourses.ramp_base(key, i)


## The bot's waypoints over course `key` (every link, in order).
func course_waypoints(key: String) -> Array:
	return (courses[key] as JumpCourse).bot_waypoints()


# --- The combination room ---------------------------------------------------------------------------------

## Breakers A, B, C in the room's south-west corner, a fence of laser gates across the east door (it burns until A and
## C are up and B is down), a decoy fence over the room's cache (it answers the other way), two low sweepers and a
## conveyor lane through the middle. A hint terminal in the room gives the combination.
func _build_combination() -> void:
	var nc := layout.room_center("N")
	var nsz := layout.room_size("N")
	_plain("N")
	breakers = BreakerPanel.new()
	breakers.states = [false, false, false]
	breakers.rules = BREAKER_RULES
	breakers.gate_tag = &"n_fence"
	breakers.position = nc + Vector3(-nsz.x * 0.5 + 4.0, 0, nsz.y * 0.5 - 2.0)
	add_child(breakers)
	_persist(breakers, &"breakers")
	breakers.solved.connect(func(bp):
		run.add_key(StringName(bp.save_key))
		_n_fence_off()
		tell("The fence across the east door goes dark. Patient Nine's pen is at the far end of that corridor."))
	# The fence: two gates across the corridor just east of the room (one cell, phase-offset so the gap moves).
	for cell in [Vector2i(14, 3), Vector2i(15, 3)]:
		_gate_at(cell, 0.0 if cell.x == 14 else 1.2, &"n_fence")
	# The decoy: a fence across the cache alcove's mouth in the room's north-east, safe only with B up.
	var decoy_at := nc + Vector3(nsz.x * 0.5 - 6.0, 0, -nsz.y * 0.5 + 3.0)
	var dg := LaserHazard.gate(decoy_at - Vector3(0, 0, 2.5), PI * 0.5, 5.0, 0.0, mode)
	dg.tag = &"n_decoy"
	_laser(dg)
	n_cache = _chest(decoy_at + Vector3(2.4, 0, 0), "chest")
	for sgn in [-1.0, 1.0]:
		_laser(LaserHazard.sweeper(nc + Vector3(sgn * 9.0, 0, -nsz.y * 0.5 + 0.4), true, true, 0.0, 8.0, mode))
	_lab_hazard(FloorHazard.Kind.CONVEYOR, nc + Vector3(-2.0, 0, 1.0), Vector2(16, 5), 0.0, 0.0)
	var hint := LabTerminal.new()
	hint.entry = {"kind": "hint", "text": "Electrician's note: the east door runs on breakers A and C. B feeds the cache fence: leave it down, or it burns the door."}
	hint.position = nc + Vector3(-nsz.x * 0.5 + 4.0, 0, -nsz.y * 0.5 + 2.0)
	add_child(hint)
	hint.read_log.connect(func(t, _p): lab_log.emit(t.entry))
	breakers.refresh()


func _n_fence_off() -> void:
	if is_inside_tree():
		LaserHazard.set_group_active(get_tree(), &"n_fence", false)


# --- Secrets -------------------------------------------------------------------------------------------------

func _build_secret_content() -> void:
	# Y: the vent duct (its urns are all real).
	_plain("n")
	_chest(layout.room_center("n") + Vector3(0, 0, 0.5), "hidden_chest")
	# X: the Trial of the Grid, V: the Trial of the Swarm (step 678, `CrucibleTrial`). Four rolls are still drawn from the
	# dungeon's stream, as the old tanks did, so every later one (the events' spots) stays as it was tuned.
	for i in 4:
		rng.randi()
	grid = GridTrial.new()
	swarm = SwarmTrial.new()
	for t in [["l", grid, &"grid"], ["m", swarm, &"swarm"]]:
		_plain(t[0])
		var tr: CrucibleTrial = t[1]
		tr.mode = mode
		tr.overload = overload
		tr.position = layout.room_center(t[0])
		add_child(tr)
		tr.prepare()
		chests.append(tr.chest)
		tr.chest.used.connect(func(p): chest_opened.emit(tr.chest, p))
		var id: StringName = t[2]
		tr.finished.connect(func(grade, _s): _keep_trial(id, "_grade%d" % grade))
		tr.chest_taken.connect(func(): _keep_trial(id, "_taken"))
	grid.bar.hurt.connect(func(p, amount): laser_hit.emit(grid.bar, p, amount))
	swarm.make = func(kind: String, at: Vector3) -> Enemy: return _kind_maker(kind).call(at)
	swarm.make_mother = _make_mother


func _make_mother(at: Vector3) -> Enemy:
	var e := Enemy.new()
	e.overload = overload
	e.setup(SwarmTrial.MOTHER_KIND, Difficulty.enemy_level(zone_min, zone_max, entry_level, mode) + 1, Enums.Variant.ELITE, 0, mode)
	add_child(e)
	WorldPos.place(e, at)
	enemy_spawned.emit(e)
	return e


## What a run keeps of a trial: `TRIAL_KEYS` when it is finished (the Grid's is the old plates' key, so an old save still counts),
## its grades, and that the chest was taken.
func _keep_trial(id: StringName, what: String) -> void:
	for k in [TRIAL_KEYS[id], String(id) + what]:
		run.add_key(StringName(PuzzleSave.key(ID, StringName(k))))


func _restore_trial(id: StringName) -> void:
	var has := func(k: String) -> bool: return run.has_key(StringName(PuzzleSave.key(ID, StringName(k))))
	if not has.call(TRIAL_KEYS[id]):
		return
	var grade := 0
	for g in [1, 2, 3]:
		if has.call("%s_grade%d" % [id, g]):
			grade = g
	(grid if id == &"grid" else swarm).restore(grade, has.call("%s_taken" % id))


## Hard and up: the Elite room off the reactor lobby, behind secret wall Z.
func _build_hidden_room() -> void:
	hidden_room = _ambush("h", &"hidden", [
		[{"kind": "Bulwark", "count": 1, "variant": Enums.Variant.ELITE},
			{"kind": "Sentry", "count": 1, "variant": Enums.Variant.ELITE}, {"kind": "Splicerling", "count": 4}],
		[{"kind": "Voltoad", "count": 1, "variant": Enums.Variant.ELITE},
			{"kind": "Gristlehop", "count": 2, "variant": Enums.Variant.ELITE}, {"kind": "Splicerling", "count": 4}],
	], "hidden")
	hidden_room.level_bonus = 2
	var hc := layout.room_center("h")
	for off in [Vector3(4, 0, -4), Vector3(4, 0, 4)]:
		hidden_chests.append(_chest(hc + off, "hidden_chest"))


## Points the dressing keeps props away from: anything you need to see, reach or land on.
func _keep_clear() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for hz in hazards:
		out.append(hz.position)
	for l in lasers:
		out.append(l.position)
	for at: Vector3 in WashDown.PLATE_AT:
		out.append(wash_down.position + at)
	var nodes: Array = [shrine, shrine2, shrine3, key_door, north_door, lift_down, lift_up, chute, exit_door, terminal]
	nodes.append_array(chests + generators + pen_tanks + secret_walls.values() + urns + triggers)
	for nd in nodes:
		if is_instance_valid(nd):
			out.append(nd.position)
	for r in rooms:
		out.append_array(r.emergence_spots())
	out.append_array(_trial_ground())
	for key in courses:
		var c: JumpCourse = courses[key]
		for i in c.platforms.size():
			out.append(c.mark(i))
		for r in CrucibleCourses.RAMPS[key]:
			out.append(c.position + r[0])
			out.append(c.position + r[1])
	if breakers:
		out.append(breakers.position)
	for cell in layout.find("e"):
		out.append(layout.center_v(cell))
	for al in alarms.values():
		for b in al.boxes:
			out.append(b.position)
	return out


## The trials' own ground: a grid of points over each hall, so nothing but their own pieces stands in the way.
func _trial_ground() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for t: CrucibleTrial in [grid, swarm]:
		var x := -t.hall.x * 0.5 + 2.0
		while x < t.hall.x * 0.5:
			var z := -t.hall.y * 0.5 + 2.0
			while z < t.hall.y * 0.5:
				out.append(t.position + Vector3(x, 0, z))
				z += 4.0
			x += 4.0
	return out


# --- Run --------------------------------------------------------------------------------------------------

func is_blocked(cell: Vector2i) -> bool:
	var ch := layout.at(cell.x, cell.y)
	match ch:
		"K": return not key_door.is_open
		"g": return not north_door.is_open
		"f": return true   # the Reactor Climb's pool (R3-14): the course crosses it
		"1": return not started[0]
		"2": return not started[1]
		">": return not started[2]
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


## Whether a point is below the lift (the landing, shrine 3, the arena): nav_path can't cross it.
func below(p: Vector3) -> bool:
	var cell := layout.cell_of(p)
	return cell.y >= 32 and cell.x >= 38


## Where the bot (and a curious player) should go, in order: the hall, shrine 1, the nook, wing 1 (both labs, shrine 2,
## generator 1), the north wing (tank hall, cryo lab, both secrets, the combination room's breakers, Patient Nine's pen
## and its key, generator 2), the key door, the safe room, the reactor lobby, the Reactor Climb, the gantry's generator 3,
## the lift down, shrine 3 and the boss arena's door.
func route() -> Array:
	var out: Array = [
		{"at": layout.room_center("A")},
		{"at": shrine.position + Vector3(-2.5, 0, 0), "action": "shrine", "shrine": 0},
		{"at": secret_front("Y"), "action": "secret", "mark": "Y"},
		{"at": layout.room_center("n"), "action": "chests"},
		{"at": layout.room_center("n") + Vector3(0, 0, -3.5), "action": "urns"},
		{"at": layout.room_center("B")},
		{"at": layout.room_center("C")},
		{"at": shrine2.position + Vector3(0, 0, -2.5), "action": "shrine", "shrine": 1},
		{"at": layout.room_center("D")},
		{"at": generators[0].position + Vector3(1.6, 0, 0), "action": "valve", "valve": 0},
		{"at": layout.center_v(layout.find("g")[0]) + Vector3(0, 0, 3.0)},
		{"at": layout.room_center("H")},
		{"at": secret_front("V"), "action": "secret", "mark": "V"},
		{"at": swarm.position + swarm.plate_at, "action": "swarm"},
		{"at": swarm.position + swarm.chest_at + Vector3(1.6, 0, 0), "action": "chests"},
		{"at": layout.room_center("I")},
		{"at": layout.room_center("N")},
		{"at": breakers.position + Vector3(0, 0, -1.6), "action": "breakers"},
		{"at": secret_front("X"), "action": "secret", "mark": "X"},
		{"at": grid.position + grid.plate_at, "action": "grid"},
		{"at": grid.position + grid.chest_at + Vector3(-1.6, 0, 0), "action": "chests"},
		{"at": layout.room_center("F"), "action": "key"},
		{"at": layout.room_center("G")},
		{"at": generators[1].position + Vector3(1.6, 0, 0), "action": "valve", "valve": 1},
		{"at": layout.center_v(layout.find("K")[0]) + Vector3(-3.0, 0, 0), "action": "door"},
		{"at": layout.room_center("Q")},
		{"at": layout.room_center("O")},
		{"at": ramp_base("climb", 0)},
	]
	out.append_array(course_waypoints("climb"))
	out.append_array([
		{"at": ramp_base("climb", 1)},
		{"at": layout.room_center("U")},
		{"at": generators[2].position + Vector3(1.6, 0, 0), "action": "valve", "valve": 2},
		{"at": chute.position + Vector3(0, 0, 3.0), "action": "chute"},
		{"at": lift_down.position + Vector3(0, 0, 3.0), "action": "lift"},
		{"at": shrine3.position + Vector3(-2.5, 0, 0), "action": "shrine", "shrine": 2},
		{"at": layout.room_center("M"), "action": "end"},
	])
	return out


func surface_at(p: Vector3) -> String:
	var cell := layout.cell_of(p) if layout else Vector2i.ZERO
	if layout and layout.at(cell.x, cell.y) in ["1", "2", ">"]:
		return "metal"
	return super.surface_at(p)
