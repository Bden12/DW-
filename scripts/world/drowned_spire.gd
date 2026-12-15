class_name DrownedSpire
extends Node3D
## The slice dungeon (GDD 09), north of the Frontier Camp across Saltmere Flats: a flooded labyrinth laid out as a
## text map (MAP, 5 m cells, see TileLayout). The route, roughly:
##   entrance (winding, patrols) → Ambush A ─┬─ west: chest room (Hard: cracked wall → hidden Elite room)
##                                           ├─ east: path ambush → Ambush B ─┬─ north: side ambush + chest
##                                           │                                └─ east: lever room (raises the floodgate)
##                                           └─ north: FLOODGATE (barred) → Shrine hub
##   Shrine hub ─┬─ west: Sluiceguard (drops the Spire Key) → north: treasure dead end
##               └─ north: KEY DOOR → long winding path (2 path ambushes) → Ambush C
##   Ambush C ─┬─ west: shortcut lever → back down to the hub (a loop)
##             └─ north: second shrine → Spire Leviathan
## It builds the level, owns the rooms and the DungeonRun, and reports events to the scene.

signal room_sealed(room: AmbushRoom)
signal room_cleared(room: AmbushRoom)
signal enemy_spawned(enemy: Enemy)
signal chest_opened(chest: Chest, player: PlayerController)
signal shrine_used(player: PlayerController)
signal evolve_requested(player: PlayerController)
signal door_opened
signal lever_pulled(lever: Lever)
signal run_started
## The player stepped into the way out (the scene asks whether to leave).
signal exit_requested(player: PlayerController)
signal portal_used(player: PlayerController)
signal wall_broken
## A secret wall fell: which one, and how many of the dungeon's secrets are found now.
signal secret_found(mark: String, found: int, total: int)
signal trial_finished(won: bool)
signal hazard_hit(hazard: FloorHazard, player: PlayerController, amount: float)
## Loot to roll at a spot (the scene rolls `table`): a smashed urn ("urn"), or a Tidepot that died
## in place of a chest ("chest").
signal treasure_dropped(at: Vector3, table: String)

const ID := &"drowned_spire"
const NAME := "Drowned Spire"
const ZONE_MIN := 1
const ZONE_MAX := 15
## Being north of this line (you arrive through the field's gate, just inside) starts the run timer.
const ENTRANCE_Z := 13.0

## The floor plan. Rooms: A B C (ambushes), D (side ambush), S (Sluiceguard), L (Leviathan),
## H (hidden Elite room, Hard only), c (chest room), d (treasure), o (lever room), r (shrine hub),
## q (second shrine). Markers on corridors: E entrance, K key door, G floodgate (lever in o),
## Z shortcut gate (lever on its north side), W cracked wall (Hard only), P patrol,
## 1-3 path ambushes. Floor hazards (step 12, FloorHazard): x shock panel, v geyser vent, m mire;
## h and u are a shock panel and a geyser vent that only exist on Hard and up (plain floor below).
## Secrets (step 14): a secret wall stands in each passage cell Y, X, V (and W on Hard), hiding
## n (a treasure nook), g (the Trial of Sparks: a shock-panel floor with a prize at the end),
## T (the Trial of the Tide: a timed fight) and H. They're roofed over and off the map until found.
const MAP := [
	"###############################",
	"############LLLLLL#############",
	"############LLLLLL#############",
	"############LLLLLL#############",
	"############LLLLLL#############",
	"############LLLLLL#############",
	"############LLLLLL#############",
	"##############.################",
	"#############qqqq##############",
	"######TTTTT##qqqq##..3.h.######",
	"######TTTTT###.####.####.Xgggg#",
	"######TTTTT#CCCCC##.####x#gggg#",
	"#########V##CCCCC##.####x#gggg#",
	"########....CCCCC...####.#gggg#",
	"###ddd##.###CCCCC#######2#gggg#",
	"###ddd##.###CCCCC#######.#gggg#",
	"###ddd##Z###############x######",
	"####m###.###############x######",
	"####m###v######...x..x..h######",
	"####m###u######.###############",
	"##SSSSS#.######K######DDDD#####",
	"##SSSSS...#####.######DDDD#ooo#",
	"##SSSSS##.####rrr#####DDDD#ooo#",
	"##SSSSS##P.v..rrr#####DDDD##.##",
	"##SSSSS#######rrr#######.###.##",
	"###############.########.###.##",
	"###############G########.###.##",
	"#HHH#ccc#######.########.###.##",
	"#HHHWccc..###AAAA######BBBB#.##",
	"#HHH#ccc#.###AAAA######BBBB..##",
	"#########....AAAA.mmm.#BBBB####",
	"#############AAAA####.#BBBB####",
	"##############.######1##.######",
	"##############.######....######",
	"#######nnn####.################",
	"#######nnnY..v.################",
	"#######nnn#P###################",
	"###########..P..###############",
	"###############E###############",
]
const ORIGIN_COL := 15
const BOTTOM_Z := 10.0
const ROOM_CHARS := "ABCDHLScdoqrgnT"
## Secret passage -> the room it hides.
const SECRETS := {"Y": "n", "X": "g", "V": "T", "W": "H"}
const SECRET_MARKS := "WXYV"
## The Trial of the Tide: clear it in this many seconds for the rich chest.
const TRIAL_TIME := 62.0   # step 45 C: 50 → 62 s for its 10 (was 8)
const PATROLS := ["Brinecrab Sentinel", "Gristlehop", "Gristlehop"]   # a sentinel on the first beat (step 39)
## Step 40 (GDD 17 F): clusters of urns, by room, as offsets from its center; a Tidepot (the mimic)
## hides among the urns of the rooms in MIMICS, at that offset. The chest room (a branch off
## Ambush A) and the treasure dead end behind the Sluiceguard each hide one; the secret nook's urns
## are all real (a reward for finding it).
const URNS := {
	"c": [Vector3(5.6, 0, -5.6), Vector3(4.2, 0, -6.0), Vector3(6.0, 0, -4.2)],
	"d": [Vector3(-1.0, 0, -6.0), Vector3(0.4, 0, -6.2), Vector3(1.8, 0, -5.9), Vector3(-0.3, 0, -4.8)],
	"n": [Vector3(2.0, 0, -4.8), Vector3(3.3, 0, -4.2), Vector3(-3.8, 0, 4.6)],
}
const MIMICS := {"c": Vector3(4.6, 0, -4.6), "d": Vector3(1.1, 0, -4.7)}
## Room L and room H's centers (the layout test checks these match MAP).
const BOSS_CENTER := Vector3(-2.5, 0, -162.5)
const BOSS_SIZE := Vector2(30, 30)
const HIDDEN_CENTER := Vector3(-65, 0, -40)
## The look (step 13, DungeonDressing): drowned grey-green stone, blue aether, coral and weed.
const DRESSING := {
	"floor": Color(0.25, 0.3, 0.27), "room_floor": Color(0.3, 0.34, 0.31),
	"wall": Color(0.3, 0.31, 0.35), "trim": Color(0.28, 0.29, 0.32),
	"moss": Color(0.17, 0.27, 0.16), "vein": Color(0.3, 0.65, 1.0),
	"water_deep": Color(0.03, 0.11, 0.15), "water_shallow": Color(0.07, 0.24, 0.26),
	"puddle": Color(0.08, 0.16, 0.17), "weed": Color(0.16, 0.3, 0.14),
	"coral": [Color(0.85, 0.45, 0.45), Color(0.9, 0.62, 0.4), Color(0.35, 0.7, 0.65), Color(0.7, 0.5, 0.75)],
	"corner_props": ["crystals", "coral", "coral", "rubble", "column"],
	"room_light": Color(0.55, 0.75, 0.9), "room_light_energy": 1.1,
	## Shrine rooms glow warm, the boss arena cold.
	"room_lights": {"r": Color(1.0, 0.8, 0.55), "q": Color(1.0, 0.8, 0.55), "L": Color(0.45, 0.6, 1.0)},
	## Rooms kept clear of props (the boss arena's floor is its lightning grid).
	"bare_rooms": "L",
	"weed_share": 0.2, "sconce_share": 0.1, "rubble_share": 0.1, "ruin_share": 0.09,
	## GDD 21 E3: room themes and their signature props (piece, how many), from the wall kit.
	## The flooded halls are the ambush rooms; the chest room and the treasure dead end are vaults.
	"room_themes": {"A": "hall", "B": "hall", "C": "hall", "c": "vault", "d": "vault", "r": "shrine", "q": "shrine"},
	"signatures": {
		"hall": [["pillar", 2], ["kelp", 3], ["wall_broken", 2]],
		"vault": [["wall_trim", 4], ["chain", 2], ["rubble", 2]],
		"shrine": [["arch", 3], ["pillar", 1]],
	},
}

var mode: Enums.Mode = Enums.Mode.NORMAL
var rng := RandomNumberGenerator.new()
var run: DungeonRun
var layout: TileLayout
## The boss arena's pylon and wells (GDD 18).
var crown_chamber: CrownChamber
## The sealing rooms: A, B, mini-boss, C, boss, side room (and the hidden room on Hard).
var rooms: Array[AmbushRoom] = []
## Path ambushes on corridors.
var triggers: Array[AmbushRoom] = []
var chests: Array[Chest] = []
## Step 40: the urns, and the Tidepots waiting among them (SpawnStyle, "unfold" as an urn; each
## frees itself once its Tidepot is out, so check is_instance_valid).
var urns: Array[Urn] = []
var mimics: Array[SpawnStyle] = []
## Rooms whose Tidepot springs the Treasure trap recipe (step 41): the dead end behind the Sluiceguard.
const TRAPS := ["d"]
## Diggers the treasure trap has sent up.
var trap_sprung := 0
## The Brinecrab Sentinel on the key door (step 41).
var door_guard: Enemy
## The hub shrine (first checkpoint); shrine2 waits before the boss.
var shrine: Shrine
var shrine2: Shrine
var key_door: KeyDoor
## The floodgate north of Ambush A and the shortcut gate, and the levers that raise them.
var floodgate: LeverGate
var shortcut_gate: LeverGate
var floodgate_lever: Lever
var shortcut_lever: Lever
## Hard and up: the cracked wall in the chest room and the Elite room behind it (GDD 09).
var hidden_wall: BreakableWall
var hidden_room: AmbushRoom
## Secrets (step 14): passage letter -> its wall; the trial; the rooms behind secret walls that
## seal (the trial), the Sparks prize chest, and how many secrets have been found.
var secret_walls := {}
var secret_rooms: Array[AmbushRoom] = []
var trial: Trial
var gauntlet_chest: Chest
var secrets_found := 0
var _secret_rects := {}
var _roofs := {}
var portal: ReturnPortal
var dressing: DungeonDressing
## Floor hazards (step 12): shock panels, geyser vents and mire, on corridors and in rooms.
var hazards: Array[FloorHazard] = []
## Minimap shapes: {"rect": Rect2 (x, z, width, depth), "kind": String, "seen": bool}
var map_rects: Array = []
## The door in the walled-up mouth: the way back out to the field.
var exit_door: DungeonDoor


func _ready() -> void:
	run = DungeonRun.new(ID, mode)
	_build()


func _process(delta: float) -> void:
	run.tick(delta)
	if run.state == DungeonRun.State.WAITING:
		for p in get_tree().get_nodes_in_group("players"):
			if p.global_position.z < ENTRANCE_Z:
				run.start()
				run_started.emit()
				break


# --- Layout -------------------------------------------------------------------------------

static func make_layout(p_mode: Enums.Mode) -> TileLayout:
	var l := TileLayout.new(MAP, ORIGIN_COL, BOTTOM_Z, ROOM_CHARS)
	# The Spire is a place of its own: its mouth is walled, and a door in that wall takes you
	# back out to the field (the field's gate brings you in). See DungeonDoor.
	l.open_south = ""
	if p_mode < Enums.Mode.HARD:
		l.fill("HW")
	# Hard-only hazard cells (GDD 14 rule 7): real hazards on Hard and up, plain floor below.
	var hard := p_mode >= Enums.Mode.HARD
	l.swap("h", "x" if hard else ".")
	l.swap("u", "v" if hard else ".")
	return l


func _build() -> void:
	if run == null:
		run = DungeonRun.new(ID, mode)
	layout = make_layout(mode)
	_build_geometry()
	exit_door = DungeonDoor.new()
	exit_door.action_text = "leave the %s" % NAME
	exit_door.title = "Way out"
	exit_door.frame_color = DRESSING.trim
	exit_door.glow_color = Color(1.0, 0.85, 0.6)   # daylight beyond
	exit_door.height = 3.6
	exit_door.depth = 2.4
	exit_door.position = entrance_point() + Vector3(0, 0, 0.4)
	exit_door.rotation.y = PI   # the doorway stands in the south wall, facing in (north)
	add_child(exit_door)
	exit_door.used.connect(func(p): exit_requested.emit(p))
	var patrol_cells := layout.find("P")
	for i in patrol_cells.size():
		_patrol(PATROLS[i % PATROLS.size()], layout.center_v(patrol_cells[i]) + Vector3(0.6 * (i % 2), 0.1, 0))

	# Step 41 (GDD 17 G): the rooms are cast from all eleven kinds, each wave within the budget
	# (Encounter: Normal 11 points since step 45 C, grown for Hard by Encounter.fill).
	# A: a Siltmaw comes up among the first wave; a Brinecrab anchors the second.
	var a := _ambush("A", &"a", [
		[{"kind": "Gristlehop", "count": 3}, {"kind": "Mirebulb", "count": 1}, {"kind": "Siltmaw", "count": 1, "style": "burrow"}],
		[{"kind": "Brinecrab Sentinel", "count": 1}, {"kind": "Gristlehop", "count": 3}, {"kind": "Stormwing", "count": 1}],
	])
	# West: the chest room.
	var chest_room := _plain("c")
	for off in [Vector3(-4.5, 0, -4.5), Vector3(-4.5, 0, 4.5)]:
		_chest(chest_room + off, "chest")
	if mode >= Enums.Mode.HARD:
		_build_hidden_room()

	# East: Ambush B, the side ambush to its north, and the lever room past it.
	# Step 36 (GDD 17 D): when half of B's second wave is down, a vent in its corner rattles
	# and lets out three Gristlehops (mid-fight reinforcements).
	# B: a Gullrake flock warded by a Hexlantern (the Swarm recipe, indoors), then Reedlashes
	# sprout behind a Rustcarapace.
	var b := _ambush("B", &"b", [
		[{"kind": "Gullrake", "count": 6}, {"kind": "Hexlantern", "count": 1}, {"kind": "Stormwing", "count": 1}],
		[{"kind": "Rustcarapace", "count": 1}, {"kind": "Reedlash", "count": 3, "style": "rise"}, {"kind": "Mirebulb", "count": 1}],
	], "room", [{"wave": 1, "down": 0.5, "style": "swarm", "at": Vector3(6, 0, -6),
		"entries": [{"kind": "Gristlehop", "count": 3}]}])
	# The side room is a nest: pods in its corner pulse from the start and hatch its second wave.
	var side := _ambush("D", &"side", [
		[{"kind": "Gristlehop", "count": 2}, {"kind": "Siltmaw", "count": 1, "style": "burrow"},
			{"kind": "Hexlantern", "count": 1}, {"kind": "Mirebulb", "count": 1}],
		[{"kind": "Rustcarapace", "count": 1}, {"kind": "Gristlehop", "count": 4, "style": "hatch", "at": Vector3(5, 0, -5)}],
	])
	_chest(layout.room_center("D") + Vector3(-6, 0, -6), "chest")
	var lever_room := _plain("o")
	floodgate = _gate("G", "Floodgate")
	floodgate_lever = _lever(lever_room + Vector3(0, 0, -3.4), "floodgate lever", floodgate)

	# North of the floodgate: the shrine hub.
	shrine = _shrine(layout.room_center("r") + Vector3(4.0, 0, -4.0), &"shrine")
	_plain("r")

	# West of the hub: the Sluiceguard, and a treasure dead end behind it.
	var mini := _ambush("S", &"sluice", [sluice_wave(mode)])
	mini.level_bonus = 2
	var treasure := _plain("d")
	_chest(treasure + Vector3(-4.5, 0, -3.5), "chest")
	_chest(treasure + Vector3(4.5, 0, -3.5), "chest")

	# North of the hub: the key door and the long way round to Ambush C.
	key_door = KeyDoor.new()
	key_door.width = 5.2
	_place_across(key_door, layout.find("K")[0])
	key_door.has_key = func(): return run.has_key(&"spire_key")
	add_child(key_door)
	key_door.used.connect(func(_p): door_opened.emit())
	# The path ambushes come out of the floor (GDD 17 D): Gristlehops burrow up (the first where
	# you stand), Mirebulbs rise out of the flooded stone; Stormwings still drop in.
	# Step 41: the first is the Burrow ambush recipe (three Siltmaws, then a Gristlehop drops).
	var path_waves := [
		Encounter.waves("burrow_ambush", rng, Enums.Mode.NORMAL),
		[{"kind": "Mirebulb", "count": 1, "style": "rise"}, {"kind": "Gristlehop", "count": 2, "style": "burrow"},
			{"kind": "Stormwing", "count": 1}],
		[{"kind": "Rustcarapace", "count": 1, "style": "burrow"}, {"kind": "Mirebulb", "count": 2, "style": "rise"},
			{"kind": "Gristlehop", "count": 1, "style": "burrow"}],
	]
	for i in path_waves.size():
		var cell: Vector2i = layout.find(str(i + 1))[0]
		var pw: Array = path_waves[i] if i == 0 else [path_waves[i]]
		triggers.append(_trigger(StringName("path%d" % (i + 1)), cell, pw))
	# A Brinecrab Sentinel guards the key door from the hub side, claw up (GDD 17 F: on doors).
	door_guard = _patrol("Brinecrab Sentinel", layout.center_v(layout.find("K")[0]) + Vector3(0, 0.1, 4.0))
	door_guard.rotation.y = PI   # facing the hub, the way you come

	var warband: Array = Encounter.RECIPES.warband.waves[0].duplicate(true)
	Encounter.add_underling(warband, rng)   # step 67: the Warcaller's Warden or Mender
	var c3 := _ambush("C", &"c", [
		# Balance pass (step 9): trimmed from 15 to 12 enemies; it was the run's damage spike.
		# Step 45 (C): 15 with the bigger crowd (its last wave kept at 3 Gullrakes: C is the spike).
		# Step 35: the first wave is a warband (GDD 17 G): a Warcaller leads it from the back.
		# Step 41: the Warband recipe; then a Brinecrab holds the middle while Reedlashes lash from
		# the pillars; last an Elite Rustcarapace with Gullrakes wheeling over it.
		warband,
		[{"kind": "Brinecrab Sentinel", "count": 1}, {"kind": "Hexlantern", "count": 1},
			{"kind": "Reedlash", "count": 2, "style": "rise"}],
		[{"kind": "Rustcarapace", "count": 1, "variant": Enums.Variant.ELITE},
			{"kind": "Gullrake", "count": 3}],
	])
	var cc := layout.room_center("C")
	for off in [Vector3(-6, 1.5, 4), Vector3(6, 1.5, -4)]:
		LevelGeometry.box(self, cc + off, Vector3(1.6, 3, 1.6), Color(0.42, 0.4, 0.45),
			EnvMaterials.stone_wall(DRESSING.trim, DRESSING.moss, DRESSING.vein, 3.0, 0.08))
	# The shortcut: a barred gate on the way back to the hub, its lever on the far (north) side.
	var z_cell: Vector2i = layout.find("Z")[0]
	shortcut_gate = _gate("Z", "Shortcut")
	shortcut_gate.hint = "Barred from the other side."
	shortcut_lever = _lever(layout.center_v(z_cell) + Vector3(1.6, 0, -3.6), "shortcut lever", shortcut_gate)

	# The second shrine and the boss arena: the storm pylon and the Leviathan's wells.
	shrine2 = _shrine(layout.room_center("q") + Vector3(5.5, 0, 0), &"shrine2")
	_plain("q")
	var boss := _ambush("L", &"boss", [
		[{"kind": "Spire Leviathan", "count": 1, "at": Vector3.ZERO, "variant": Enums.Variant.NORMAL}],
	], "boss")
	boss.level_bonus = 3
	_obelisk(layout.room_center("L"))
	_build_secret_content()
	for room in URNS:
		_urns(String(room))
	_build_hazards()
	_seal_secrets()
	rooms = [a, b, mini, c3, boss, side]
	if hidden_room:
		rooms.append(hidden_room)
	var bb := layout.bounds().grow(30.0)
	_water(Vector3(bb.get_center().x, 0, bb.get_center().y), bb.size)
	dressing = DungeonDressing.build(self, layout, DRESSING, _keep_clear(), hash(ID) + int(mode))


## Points the dressing keeps props away from: anything you need to see or reach.
func _keep_clear() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for h in hazards:
		out.append(h.position)
	for n in chests + [shrine, shrine2, key_door, floodgate, shortcut_gate, floodgate_lever, shortcut_lever, trial]:
		out.append(n.position)
	for w in secret_walls.values():
		out.append(w.position)
	for n in urns + mimics:
		out.append(n.position)
	for t in triggers:
		out.append(t.position)
	for r in rooms:
		out.append_array(r.emergence_spots())
	out.append(layout.room_center("L"))
	out.append(exit_door.position)
	return out


## Floors, merged walls and corner pillars from the text map. (Its mouth is walled: the way in
## and out is a door, see exit_door.)
func _build_geometry() -> void:
	var room_floor := EnvMaterials.flagstone(DRESSING.room_floor, DRESSING.moss, 0.35)
	var path_floor := EnvMaterials.flagstone(DRESSING.floor, DRESSING.moss, 0.6)
	var wall := EnvMaterials.stone_wall(DRESSING.wall, DRESSING.moss, DRESSING.vein, LevelGeometry.WALL_HEIGHT)
	for f in layout.floor_runs(true):
		LevelGeometry.floor_rect(self, f[0], f[1], LevelGeometry.FLOOR_COLOR, room_floor)
	for f in layout.floor_runs(false, SECRET_MARKS):
		LevelGeometry.floor_rect(self, f[0], f[1], LevelGeometry.FLOOR_COLOR, path_floor)
		_map_rect(f[0], f[1], "path")
	for w in layout.wall_runs(LevelGeometry.WALL_HEIGHT, LevelGeometry.WALL_THICK) \
			+ layout.pillars(LevelGeometry.WALL_HEIGHT, LevelGeometry.WALL_THICK):
		LevelGeometry.box(self, w[0], w[1], LevelGeometry.WALL_COLOR, wall)


## The hazards marked on MAP, plus a few inside rooms: geyser vents in Ambush B and charged
## panels in Ambush C's corners, so those fights make you watch your feet as well as the enemies.
## Touching shock panels form a group that pulses together (you cross the pair in one gap); each
## group runs 1.3 s behind the last, so a corridor's charge comes in waves.
func _build_hazards() -> void:
	var group := 0
	var done := {}
	for cell in layout.find("x"):
		if done.has(cell):
			continue
		# Flood-fill this run of panels; they share a phase.
		var todo: Array[Vector2i] = [cell]
		while not todo.is_empty():
			var v: Vector2i = todo.pop_back()
			if done.has(v) or layout.at(v.x, v.y) != "x":
				continue
			done[v] = true
			_hazard(FloorHazard.Kind.SHOCK, layout.center_v(v), Vector2.ONE * TileLayout.CELL, group * 1.3)
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				todo.append(v + d)
		group += 1
	var i := 0
	for cell in layout.find("v"):
		_hazard(FloorHazard.Kind.GEYSER, layout.center_v(cell), Vector2.ZERO, i * 1.1)
		i += 1
	for cell in layout.find("m"):
		_hazard(FloorHazard.Kind.MIRE, layout.center_v(cell), Vector2.ONE * TileLayout.CELL)
	var bc := layout.room_center("B")
	_hazard(FloorHazard.Kind.GEYSER, bc + Vector3(-5, 0, -5), Vector2.ZERO, 0.0)
	_hazard(FloorHazard.Kind.GEYSER, bc + Vector3(5, 0, 5), Vector2.ZERO, 1.6)
	var cc := layout.room_center("C")
	var k := 0
	for off in [Vector3(-8.5, 0, -8.5), Vector3(8.5, 0, -8.5), Vector3(8.5, 0, 8.5), Vector3(-8.5, 0, 8.5)]:
		_hazard(FloorHazard.Kind.SHOCK, cc + off, Vector2(5, 5), k * 1.1)
		k += 1


func _hazard(kind: FloorHazard.Kind, at: Vector3, sz: Vector2, offset: float = 0.0) -> FloorHazard:
	var h := FloorHazard.make(kind, at, sz, offset, mode)
	add_child(h)
	h.hurt.connect(func(p, amount): hazard_hit.emit(h, p, amount))
	hazards.append(h)
	var foot := sz if kind != FloorHazard.Kind.GEYSER else Vector2.ONE * FloorHazard.GEYSER_RADIUS * 2.0
	_map_rect(at, foot, h.map_kind())
	return h


## A room that doesn't seal (chests, shrine, lever): only its map rectangle. Returns its center.
func _plain(ch: String) -> Vector3:
	var c := layout.room_center(ch)
	_map_rect(c, layout.room_size(ch), "room")
	return c


func _chest(at: Vector3, table: String) -> Chest:
	var c := Chest.new()
	c.loot_table = table
	c.position = at
	c.rotation.y = -PI / 2
	add_child(c)
	c.used.connect(func(p): chest_opened.emit(c, p))
	chests.append(c)
	return c


func _shrine(at: Vector3, id: StringName) -> Shrine:
	var s := Shrine.new()
	s.position = at
	add_child(s)
	s.evolve_requested.connect(func(p): evolve_requested.emit(p))
	s.used.connect(func(p):
		run.set_checkpoint(id)
		shrine_used.emit(p))
	return s


## A door across the corridor at `cell` (turned to fit a north–south or east–west corridor).
func _place_across(n: Node3D, cell: Vector2i) -> void:
	n.position = layout.center_v(cell)
	if not layout.is_floor(cell.x, cell.y - 1) and not layout.is_floor(cell.x, cell.y + 1):
		n.rotation.y = PI / 2


func _gate(ch: String, gate_name: String) -> LeverGate:
	var g := LeverGate.new()
	g.width = 5.2
	g.key_name = gate_name
	_place_across(g, layout.find(ch)[0])
	add_child(g)
	return g


func _lever(at: Vector3, lever_name: String, gate: LeverGate) -> Lever:
	var l := Lever.new()
	l.lever_name = lever_name
	l.position = at
	add_child(l)
	l.pulled.connect(func(x):
		gate.open()
		lever_pulled.emit(x))
	return l


## West of the chest room: a cracked wall in its doorway and a sealed room of Elites with two
## richer chests. Only on Hard and up (on Normal the map has rock there).
## Hard and up: the Elite room behind the chest room's west wall (its wall comes from _seal_secrets).
func _build_hidden_room() -> void:
	hidden_room = _ambush("H", &"hidden", [
		[{"kind": "Rustcarapace", "count": 1, "variant": Enums.Variant.ELITE},
			{"kind": "Gristlehop", "count": 2, "variant": Enums.Variant.ELITE}, {"kind": "Gristlehop", "count": 2}],
		[{"kind": "Stormwing", "count": 1, "variant": Enums.Variant.ELITE},
			{"kind": "Mirebulb", "count": 1, "variant": Enums.Variant.ELITE}, {"kind": "Hexlantern", "count": 1},
			{"kind": "Gristlehop", "count": 1}],
	], "hidden")
	hidden_room.level_bonus = 2
	for off in [Vector3(-3.5, 0, -4), Vector3(-3.5, 0, 4)]:
		_chest(HIDDEN_CENTER + off, "hidden_chest")


# --- Secrets (step 14) -------------------------------------------------------------------------

## What's behind the Normal-mode secret walls.
func _build_secret_content() -> void:
	# Y: a treasure nook just off the entrance path (the first secret teaches you to look).
	_plain("n")
	_chest(layout.room_center("n") + Vector3(-2.5, 0, 0), "hidden_chest")
	# X: the Trial of Sparks. Shock panels fill the room row after row, each row a beat behind
	# the last; the prize waits at the far end.
	var g := layout.room_rect("g")
	_plain("g")
	for r in range(g.position.y + 1, g.end.y - 1):
		for c in range(g.position.x, g.end.x):
			_hazard(FloorHazard.Kind.SHOCK, layout.center(c, r), Vector2.ONE * TileLayout.CELL, (r - g.position.y) * 1.1)
	gauntlet_chest = _chest(layout.center(g.end.x - 2, g.end.y - 1) + Vector3(2.5, 0, 0.5), "hidden_chest")
	var sign := Interactable.label(self, "Trial of Sparks", Color(1.0, 0.85, 0.3), 3.0, 56)
	sign.position = layout.center(g.position.x, g.position.y) + Vector3(2.5, 3.0, 0)
	# V: the Trial of the Tide. Clear both waves in time for the rich chest.
	var t := _ambush("T", &"trial", [
		[{"kind": "Gristlehop", "count": 4}, {"kind": "Stormwing", "count": 1}],
		[{"kind": "Rustcarapace", "count": 1}, {"kind": "Hexlantern", "count": 1}, {"kind": "Gristlehop", "count": 3}],
	])
	t.level_bonus = 1
	secret_rooms.append(t)
	trial = Trial.new()
	trial.room = t
	trial.time_limit = TRIAL_TIME
	trial.title = "Trial of the Tide"
	trial.position = t.position
	add_child(trial)
	trial.finished.connect(func(won):
		_chest(t.position + Vector3(0, 0, -3), "hidden_chest" if won else "chest")
		trial_finished.emit(won))


## A secret wall in every passage on the map, a roof over each secret room (so you can't spot
## it from the camera), and the room kept off the map until its wall falls.
func _seal_secrets() -> void:
	for mark in SECRETS:
		var found := layout.find(mark)
		if found.is_empty():
			continue
		var cell: Vector2i = found[0]
		var room_ch: String = SECRETS[mark]
		var d := _secret_dir(mark)
		var w := BreakableWall.new()
		w.size = Vector3(TileLayout.CELL + 0.2, LevelGeometry.WALL_HEIGHT, LevelGeometry.WALL_THICK)
		w.wall_material = EnvMaterials.stone_wall(DRESSING.wall, DRESSING.moss, DRESSING.vein, LevelGeometry.WALL_HEIGHT)
		w.hint = "The stone here sounds hollow..."
		w.crack_color = DRESSING.vein
		w.crack_glow = 0.5
		w.position = layout.center_v(cell) + Vector3(d.x, 0, d.y) * (TileLayout.CELL - LevelGeometry.WALL_THICK) * 0.5
		w.rotation.y = PI / 2 if d.x != 0 else 0.0
		add_child(w)
		secret_walls[mark] = w
		var room_area := _area(layout.room_rect(room_ch))
		var pass_area := _area(Rect2i(cell, Vector2i.ONE))
		var hidden := []
		for r in map_rects:
			if room_area.grow(0.1).encloses(r.rect) or pass_area.grow(0.1).encloses(r.rect):
				r.hidden = true
				hidden.append(r)
		_secret_rects[mark] = hidden
		var roof := Node3D.new()
		var t := LevelGeometry.WALL_THICK
		var mat := EnvMaterials.stone_wall(DRESSING.trim, DRESSING.moss, DRESSING.vein, LevelGeometry.WALL_HEIGHT + 0.4, 0.0)
		_slab(roof, room_area.grow(t), mat)
		_slab(roof, pass_area.grow_individual(t * absf(d.y), t * absf(d.x), t * absf(d.y), t * absf(d.x)), mat)
		add_child(roof)
		_roofs[mark] = roof
		w.broken.connect(func(_w): _reveal_secret(mark))
	hidden_wall = secret_walls.get("W")


## The direction from a secret passage to the corridor (or room) it opens off.
func _secret_dir(mark: String) -> Vector2i:
	var cell: Vector2i = layout.find(mark)[0]
	for d in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		var n: Vector2i = cell + d
		if layout.is_floor(n.x, n.y) and layout.at(n.x, n.y) != SECRETS[mark]:
			return d
	return Vector2i.DOWN


## What the floor is at a point, for footsteps (step 19): stone, peat in the mire, iron on a
## shock grating.
func surface_at(p: Vector3) -> String:
	for h in hazards:
		if is_instance_valid(h) and h.kind in [FloorHazard.Kind.MIRE, FloorHazard.Kind.SHOCK] and h.covers(p):
			return "mire" if h.kind == FloorHazard.Kind.MIRE else "metal"
	return "stone"


## Where you stand to strike a secret wall (the corridor side, 1.3 m off its face).
func secret_front(mark: String) -> Vector3:
	var d := _secret_dir(mark)
	return layout.center_v(layout.find(mark)[0]) + Vector3(d.x, 0, d.y) * (TileLayout.CELL * 0.5 + 1.3)


func secrets_total() -> int:
	return secret_walls.size()


## Cells → a world rectangle (x, z).
func _area(cells: Rect2i) -> Rect2:
	var a := layout.center(cells.position.x, cells.position.y) - Vector3(TileLayout.CELL, 0, TileLayout.CELL) * 0.5
	return Rect2(a.x, a.z, cells.size.x * TileLayout.CELL, cells.size.y * TileLayout.CELL)


func _slab(parent: Node3D, area: Rect2, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(area.size.x, 0.4, area.size.y)
	m.mesh = b
	m.material_override = mat
	m.position = Vector3(area.get_center().x, LevelGeometry.WALL_HEIGHT + 0.2, area.get_center().y)
	parent.add_child(m)


func _reveal_secret(mark: String) -> void:
	for r in _secret_rects.get(mark, []):
		r.hidden = false
	var roof: Node3D = _roofs.get(mark)
	if roof:
		_roofs.erase(mark)
		if roof.is_inside_tree():
			var tw := roof.create_tween()
			tw.tween_property(roof, "position:y", 6.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(roof.queue_free)
		else:
			roof.free()
	secrets_found += 1
	secret_found.emit(mark, secrets_found, secrets_total())
	wall_broken.emit()


## Hard and up mix one extra enemy into every wave (GDD 10: new enemy mixes).
## What Hard adds to a wave, in turn, while it fits the budget (Encounter.fill, step 41).
const HARD_EXTRAS := ["Hexlantern", "Stormwing", "Gullrake", "Rustcarapace", "Siltmaw", "Mirebulb"]


func _hard_mix(waves: Array) -> Array:
	if mode < Enums.Mode.HARD:
		return waves
	var extras: Array = []
	for i in HARD_EXTRAS.size():   # each room starts further round the list
		extras.append(HARD_EXTRAS[(i + _extra_index) % HARD_EXTRAS.size()])
	_extra_index += 1
	return Encounter.fill(waves, mode, extras)


var _extra_index := 0

## Sluiceguard spawn points in room S (offsets from its centre; the room is 5 cells = 25 m wide).
const SLUICE_SPOTS := [Vector3(0, 0, -5), Vector3(-6, 0, -5), Vector3(6, 0, -5)]


## E2: the Sluiceguard room's wave: 1 + int(mode) Sluiceguards together (Normal 1, Hard 2, Very Hard 3).
## They take attack slots, so they take turns rather than all swinging at once.
static func sluice_wave(p_mode: int) -> Array:
	var wave: Array = []
	for i in clampi(1 + p_mode, 1, SLUICE_SPOTS.size()):
		wave.append({"kind": "Sluiceguard", "count": 1, "at": SLUICE_SPOTS[i], "variant": Enums.Variant.NORMAL})
	return wave


## A sealing ambush room on the map's room letter `ch` (its walls come from the map).
func _ambush(ch: String, id: StringName, waves: Array, map_kind: String = "room",
		reinforcements: Array = []) -> AmbushRoom:
	var r := AmbushRoom.new()
	r.reinforcements = reinforcements
	r.room_id = id
	r.size = layout.room_size(ch)
	r.doors = layout.room_doors(ch)
	r.door_width = TileLayout.CELL
	r.build_geometry = false
	r.waves = waves if id == &"hidden" else _hard_mix(waves)
	r.zone_min = ZONE_MIN
	r.zone_max = ZONE_MAX
	r.mode = mode
	r.rng.seed = rng.randi()
	r.position = layout.room_center(ch)
	add_child(r)
	_wire(r)
	_map_rect(r.position, r.size, map_kind)
	return r


## An invisible drop-in ambush on a corridor: no walls, no gates. Covers the corridor's full
## width and a cell either way along it.
func _trigger(id: StringName, cell: Vector2i, waves: Array) -> AmbushRoom:
	var r := AmbushRoom.new()
	r.room_id = id
	var along_z := layout.is_floor(cell.x, cell.y - 1) or layout.is_floor(cell.x, cell.y + 1)
	r.size = Vector2(8, 13) if along_z else Vector2(13, 8)
	r.waves = _hard_mix(waves)
	r.seals = false
	r.build_geometry = false
	r.zone_min = ZONE_MIN
	r.zone_max = ZONE_MAX
	r.mode = mode
	r.rng.seed = rng.randi()
	r.position = layout.center_v(cell)
	add_child(r)
	_wire(r)
	return r


func _wire(r: AmbushRoom) -> void:
	r.sealed.connect(func(x): room_sealed.emit(x))
	r.cleared.connect(func(x): room_cleared.emit(x))
	r.enemy_spawned.connect(func(e): enemy_spawned.emit(e))


## A room's urns (URNS) and the Tidepot among them (MIMICS). A smashed urn spills a little;
## the Tidepot drops what a chest would.
func _urns(room: String) -> void:
	var center := layout.room_center(room)
	var offs: Array = URNS[room]
	for i in offs.size():
		var u := Urn.new()
		u.look_seed = hash(room) + i * 31
		u.position = center + offs[i]
		add_child(u)
		u.smashed.connect(func(x: Urn): treasure_dropped.emit(x.global_position, "urn"))
		urns.append(u)
	if MIMICS.has(room):
		var m := SpawnStyle.lurk(self, "unfold", center + MIMICS[room], _kind_maker("Tidepot"), 1, &"", "urn")
		m.position = center + MIMICS[room]   # (the Spire may not be in the tree yet)
		m.loot = func(at: Vector3): treasure_dropped.emit(at, "chest")
		mimics.append(m)
		if room in TRAPS:
			# The Treasure trap recipe (GDD 17 G): when the Tidepot unfolds, what the recipe adds
			# (a Siltmaw) comes up under whoever woke it.
			m.emerged.connect(func(_e): _spring_trap(room), CONNECT_ONE_SHOT)


## The treasure trap's diggers: the recipe's waves, burrowing up round the nearest player.
func _spring_trap(room: String) -> void:
	var at := layout.room_center(room)
	var best := INF
	for p in get_tree().get_nodes_in_group("players"):
		if not p.is_dead() and p.global_position.distance_to(at) < best:
			best = p.global_position.distance_to(at)
			at = p.global_position
	for entry in Encounter.waves("treasure_trap", rng, mode)[0]:
		for i in int(entry.get("count", 1)):
			var off := Vector3.ZERO if i == 0 else Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 3.0
			SpawnStyle.start(self, entry.get("style", "burrow"), Vector3(at.x, 0, at.z) + off,
				_kind_maker(entry.kind), 1, &"")
			trap_sprung += 1


func _kind_maker(kind: String) -> Callable:
	return func(at: Vector3) -> Enemy:
		var e := Enemy.new()
		var v := VariantRoller.roll(rng, mode)
		e.setup(kind, Difficulty.enemy_level(ZONE_MIN, ZONE_MAX, 1, mode), v, 0, mode,
			Affinity.roll(rng, v, mode, Tuning.AFFINITY_WEIGHTS.saltmere))
		add_child(e)
		e.global_position = at
		enemy_spawned.emit(e)
		return e


func _patrol(kind: String, at: Vector3) -> Enemy:
	var e := Enemy.new()
	var v := VariantRoller.roll(rng, mode)
	e.setup(kind, Difficulty.enemy_level(ZONE_MIN, ZONE_MAX, 1, mode), v, 0, mode,
		Affinity.roll(rng, v, mode, Tuning.AFFINITY_WEIGHTS.saltmere))
	e.make_sentry(0.0, 0.9)
	add_child(e)
	e.global_position = at
	enemy_spawned.emit.call_deferred(e)
	return e


## The boss arena (GDD 18): the storm pylon in the middle and the Leviathan's four wells.
func _obelisk(center: Vector3) -> void:
	crown_chamber = CrownChamber.build(self, center, DRESSING)


## Dark water under the whole spire, so the level reads as standing in a flooded ruin.
func _water(center: Vector3, size: Vector2) -> void:
	var m := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	m.mesh = plane
	m.material_override = EnvMaterials.water(DRESSING.water_deep, DRESSING.water_shallow)
	m.position = center + Vector3(0, -0.6, 0)
	add_child(m)


func _map_rect(center: Vector3, size: Vector2, kind: String) -> void:
	map_rects.append({"rect": Rect2(center.x - size.x * 0.5, center.z - size.y * 0.5, size.x, size.y),
		"kind": kind, "seen": false})


# --- Run events -----------------------------------------------------------------------------

## The return portal appears in the boss arena once the Leviathan falls.
func open_portal() -> ReturnPortal:
	portal = ReturnPortal.new()
	portal.position = layout.room_center("L") + Vector3(0, 0, 9)
	add_child(portal)
	portal.used.connect(func(p): portal_used.emit(p))
	return portal


## Whether a point is inside the boss arena (the Leviathan's room).
func in_boss_arena(p: Vector3) -> bool:
	for r in rooms:
		if r.room_id == &"boss":
			return r.contains(p)
	return false


## After a knock-out: rooms you were fighting in reset; cleared ones stay cleared.
func reset_unfinished_rooms() -> void:
	for r in rooms + triggers + secret_rooms:
		r.reset()


## The middle of the entrance cell (the mouth of the Spire, against its south wall).
func entrance_point() -> Vector3:
	return layout.center_v(layout.find("E")[0])


## Where you stand on arriving through the field's gate: a step inside, clear of the way out.
func arrival_point() -> Vector3:
	return entrance_point() + Vector3(0, 0.1, -4.5)


## Where a knock-out sends you: the last shrine you rested at.
func checkpoint_position() -> Vector3:
	var s := shrine2 if run and run.checkpoint == &"shrine2" else shrine
	var at := s.global_position if s.is_inside_tree() else position + s.position
	return at + Vector3(-2.5, 0.1, 0)


## Cells a walker can't pass right now: shut doors and gates, an unbroken cracked wall.
func is_blocked(cell: Vector2i) -> bool:
	match layout.at(cell.x, cell.y):
		"K": return not key_door.is_open
		"G": return not floodgate.is_open
		"Z": return not shortcut_gate.is_open
	if SECRETS.has(layout.at(cell.x, cell.y)):
		var w: BreakableWall = secret_walls.get(layout.at(cell.x, cell.y))
		return w == null or not w.is_broken
	return false


## Waypoints for walking from `from` to `to` along corridors (cell centers, then `to`).
## Empty if the way is shut.
func nav_path(from: Vector3, to: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var a := layout.nearest_floor(from)
	var b := layout.nearest_floor(to)
	if a == b:
		out.append(to)
		return out
	var cells := layout.path(a, b, is_blocked)
	if cells.is_empty():
		return out
	for i in cells.size() - 1:
		out.append(layout.center_v(cells[i]))
	out.append(to)
	return out


## Where the bot (and a curious player) should go, in order: every room, both levers, the
## key, every secret (break its wall, take its prize), both shrines, then the boss. Walk between
## them with nav_path().
func route() -> Array:
	var k := layout.center_v(layout.find("K")[0])
	return [
		{"at": secret_front("Y"), "action": "secret", "mark": "Y"},
		{"at": layout.room_center("n"), "action": "chests"},
		{"at": layout.room_center("n") + Vector3(1.6, 0, -2.6), "action": "urns"},
		{"at": layout.room_center("A")},
		{"at": layout.room_center("c"), "action": "chests"},
		{"at": layout.room_center("c") + Vector3(2.8, 0, -2.8), "action": "urns"},
		{"at": layout.room_center("B")},
		{"at": layout.room_center("D"), "action": "chests"},
		{"at": floodgate_lever.position + Vector3(0, 0, 1.5), "action": "lever"},
		{"at": shrine.position + Vector3(-2.5, 0, 0), "action": "shrine"},
		{"at": layout.room_center("S")},
		{"at": layout.room_center("d"), "action": "chests"},
		{"at": layout.room_center("d") + Vector3(0.4, 0, -2.6), "action": "urns"},
		{"at": k + Vector3(0, 0, 3.0), "action": "door"},
		{"at": secret_front("X"), "action": "secret", "mark": "X"},
		{"at": gauntlet_chest.position + Vector3(-1.6, 0, 0), "action": "chests"},
		{"at": layout.room_center("C")},
		{"at": secret_front("V"), "action": "secret", "mark": "V"},
		{"at": trial.position + Vector3(0, 0, 2), "action": "trial"},
		{"at": shortcut_lever.position + Vector3(-1.6, 0, 0), "action": "shortcut"},
		{"at": shrine2.position + Vector3(-2.5, 0, 0), "action": "shrine2"},
		{"at": layout.room_center("L") + Vector3(0, 0, 11), "action": "boss"},
	]
