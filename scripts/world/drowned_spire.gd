class_name DrownedSpire
extends DungeonBase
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


const ID := &"drowned_spire"
const NAME := "Drowned Spire"
## Step 209: the band moved up 2 (was 1–15), width unchanged so every mode moves by the same 2.
const ZONE_MIN := 3
const ZONE_MAX := 17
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
	"########....CCCCC......#.#gggg#",
	"###ddd##.###CCCCC###.e.#2#gggg#",
	"###ddd##.###CCCCC###...#.#gggg#",
	"###ddd##Z###############x######",
	"####m###.###############x######",
	"####m###v######...x..x..h######",
	"####m###u######.###?###########",
	"##SSSSS#.######K##???#DDDD#####",
	"##SSSSS...#####.##???#DDDD#ooo#",
	"##SSSSS##.####rrr#???#DDDD#ooo#",
	"##SSSSS##P.v..rrr#####DDDD##.##",
	"##SSSSS###.###rrr#######.###.##",
	"##########...##.####???#.###.##",
	"##########.e.##G####????.###.##",
	"#HHH#ccc##...##.####???#.###.##",
	"#HHHWccc..###AAAA######BBBB#.##",
	"#HHH#ccc#.###AAAA######BBBB..##",
	"#########....AAAA.mmm.#BBBB####",
	"#############AAAA####.#BBBB####",
	"##############.######1##.######",
	"##############.######....######",
	"#######nnn####.########.#######",
	"#######nnnY..v.#######...######",
	"#######nnn#P##########.e.######",
	"###########..P..######...######",
	"###############E###############",
]
const ORIGIN_COL := 15
const BOTTOM_Z := 10.0
const ROOM_CHARS := "ABCDHLScdoqrgnT"
## Secret passage -> the room it hides.
const SECRETS := {"Y": "n", "X": "g", "V": "T", "W": "H"}
const SECRET_MARKS := "WXYV"
## The Trial of the Tide: clear it in this many seconds for the rich chest.
const TRIAL_TIME := 62.0   # step 45 C: 50 → 62 s for its 10 (was 8); step 570 adds 6 s for each extra one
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

## The boss arena's pylon and wells (GDD 18).
var crown_chamber: CrownChamber
var shaft: DeepShaft
## Rooms whose Tidepot springs the Treasure trap recipe (step 41): the dead end behind the Sluiceguard.
const TRAPS := ["d"]
## The Brinecrab Sentinel on the key door (step 41).
var door_guard: Enemy
## The floodgate north of Ambush A and the shortcut gate, and the levers that raise them.
var floodgate: LeverGate
var shortcut_gate: LeverGate
var floodgate_lever: Lever
var shortcut_lever: Lever
## Hard and up: the cracked wall in the chest room and the Elite room behind it (GDD 09).
var hidden_wall: BreakableWall
var hidden_room: AmbushRoom
var gauntlet_chest: Chest


func _init() -> void:
	dungeon_id = ID
	dungeon_name = NAME
	zone_min = ZONE_MIN
	zone_max = ZONE_MAX
	entrance_z = ENTRANCE_Z
	secrets = SECRETS
	secret_marks = SECRET_MARKS
	theme = DRESSING
	affinity = Tuning.AFFINITY_WEIGHTS.saltmere
	hard_extras = HARD_EXTRAS
	urn_spots = URNS
	mimic_spots = MIMICS
	trap_rooms = TRAPS
	key_line = "The Spire Key turns. The way north is open."
	boss_title = "The Spire Leviathan"
	event_set = "saltmere"   # step 514: three alcoves off the route (it had no events at all)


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
	floodgate.hint = "Barred. A lever raises it, past the ambush rooms to the east."   # step 546: it said "somewhere"
	floodgate_lever = _lever(lever_room + Vector3(0, 0, -3.4), "floodgate lever", floodgate)

	# North of the floodgate: the shrine hub.
	shrine = _shrine(layout.room_center("r") + Vector3(4.0, 0, -4.0), &"shrine")
	_plain("r")

	# West of the hub: the Sluiceguard, and a treasure dead end behind it.
	# Its own generator, seeded off the run's: the retinue varies by run without shifting the
	# shared stream every later placement draws from.
	var sluice_rng := RandomNumberGenerator.new()
	sluice_rng.seed = hash([rng.seed, "sluice"])
	var sluice_room := _ambush("S", &"sluice", [sluice_wave(mode, sluice_rng)])
	sluice_room.level_bonus = 2
	var treasure := _plain("d")
	_chest(treasure + Vector3(-4.5, 0, -3.5), "chest")
	_chest(treasure + Vector3(4.5, 0, -3.5), "chest")

	# North of the hub: the key door and the long way round to Ambush C.
	key_door = KeyDoor.new()
	key_door.width = 5.2
	key_door.key_hint = "The Sluiceguard holds it, west of the shrine."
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
	hidden_wall = secret_walls.get("W")
	rooms = [a, b, sluice_room, c3, boss, side]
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
	for cell in layout.find("e"):
		out.append(layout.center_v(cell))
	return out


## The hazards marked on MAP, plus a few inside rooms: geyser vents in Ambush B and the
## Sluiceguard room's corners, and charged panels in Ambush C's corners, so those fights make you watch your feet as well as the enemies.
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
	var sc := layout.room_center("S")
	for j in SLUICE_VENTS.size():
		_hazard(FloorHazard.Kind.GEYSER, sc + SLUICE_VENTS[j], Vector2.ZERO, j * 1.0)
	var cc := layout.room_center("C")
	var k := 0
	for off in [Vector3(-8.5, 0, -8.5), Vector3(8.5, 0, -8.5), Vector3(8.5, 0, 8.5), Vector3(-8.5, 0, 8.5)]:
		_hazard(FloorHazard.Kind.SHOCK, cc + off, Vector2(5, 5), k * 1.1)
		k += 1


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
	var board := Interactable.label(self, "Trial of Sparks\nFollow the charge, row by row, to the prize", Color(1.0, 0.85, 0.3), 3.0, 48)
	board.position = layout.center(g.position.x, g.position.y) + Vector3(2.5, 1.7, 0)   # under the roof (2.5 m): higher, it named the secret over the walls (step 546)
	# V: the Trial of the Tide. Clear both waves in time for the rich chest.
	var t := _ambush("T", &"trial", [
		[{"kind": "Gristlehop", "count": 4}, {"kind": "Stormwing", "count": 1}],
		[{"kind": "Rustcarapace", "count": 1}, {"kind": "Hexlantern", "count": 1}, {"kind": "Gristlehop", "count": 3}],
	])
	t.level_bonus = 1
	secret_rooms.append(t)
	trial = Trial.new()
	trial.room = t
	trial.time_limit = TRIAL_TIME + Tuning.EXTRA_BODY_SECS * t.waves.reduce(func(a, w): return a + Encounter.extra_in(w), 0)   # step 570
	trial.title = "Trial of the Tide"
	trial.position = t.position
	add_child(trial)
	trial.finished.connect(func(won):
		_chest(t.position + Vector3(0, 0, -3), "hidden_chest" if won else "chest")
		trial_finished.emit(won))


## Hard and up mix one extra enemy into every wave (GDD 10: new enemy mixes).
## What Hard adds to a wave, in turn, while it fits the budget (Encounter.fill, step 41).
const HARD_EXTRAS := ["Hexlantern", "Stormwing", "Gullrake", "Rustcarapace", "Siltmaw", "Mirebulb"]


## Sluiceguard spawn points in room S (offsets from its centre; the room is 5 cells = 25 m wide).
const SLUICE_SPOTS := [Vector3(0, 0, -5), Vector3(-6, 0, -5), Vector3(6, 0, -5)]
## Step 240: each Sluiceguard rises with a retinue, offsets from its own spot: its Warden or Mender
## just behind it (it binds to the nearest guard), an Elite on one side and a Rare on the other.
const SLUICE_RETINUE := {"underling": Vector3(0, 0, -3), "elite": Vector3(-2.2, 0, 2.5), "rare": Vector3(2.2, 0, 2.5)}
## Spire regulars the retinue is drawn from: a front-line Elite and a Rare that hangs back.
## Step 704 (owner's yes to the critic): how many of the guards bring their Elite, by Enums.Mode. It left Normal in step 704 and came back in step 715
## (owner's yes: a tougher Sluiceguard), now he hits harder than it does. From Very Hard on the third guard comes without one.
const SLUICE_ELITE_COUNT := [1, 2, 2, 2]
const SLUICE_ELITES := ["Rustcarapace", "Gristlehop", "Siltmaw"]
const SLUICE_RARES := ["Stormwing", "Gullrake", "Hexlantern", "Mirebulb"]
## Geyser vents in room S (offsets from its centre), a beat apart: the far corners and the south
## wall, so they push you in toward the guards' Floodgate and jets. None by the east door: the
## corridor outside stays free for Borrowed floor (B13b keeps its hazards 9 m from these).
const SLUICE_VENTS := [Vector3(-9.5, 0, -9.5), Vector3(-9.5, 0, 9.0), Vector3(3.5, 0, 9.5)]


## E2: the Sluiceguard room's wave: 1 + int(mode) Sluiceguards together (Normal 1, Hard 2, Very Hard 3).
## They take attack slots, so they take turns rather than all swinging at once.
## Step 240: each comes with a Warden or Mender (the Warcaller's underlings), an Elite (SLUICE_ELITE_COUNT of them) and a Rare,
## all rising out of the flood around it. Kinds come from `p_rng` (fixed picks without one).
static func sluice_wave(p_mode: int, p_rng: RandomNumberGenerator = null) -> Array:
	var wave: Array = []
	var offset := p_rng.randi() if p_rng else 0
	for i in clampi(1 + p_mode, 1, SLUICE_SPOTS.size()):
		var at: Vector3 = SLUICE_SPOTS[i]
		wave.append({"kind": "Sluiceguard", "count": 1, "at": at, "variant": Enums.Variant.NORMAL})
		var under: String = Encounter.underling(p_rng, "Sluiceguard") if p_rng \
			else ["Warden", "Mender"][i % 2]
		wave.append({"kind": under, "count": 1, "at": at + SLUICE_RETINUE.underling, "style": "rise",
			"variant": Enums.Variant.NORMAL})
		if i < SLUICE_ELITE_COUNT[p_mode]:
			wave.append({"kind": SLUICE_ELITES[(offset + i) % SLUICE_ELITES.size()], "count": 1,
				"at": at + SLUICE_RETINUE.elite, "style": "rise", "variant": Enums.Variant.ELITE})
		wave.append({"kind": SLUICE_RARES[(offset + i) % SLUICE_RARES.size()], "count": 1,
			"at": at + SLUICE_RETINUE.rare, "style": "rise", "variant": Enums.Variant.RARE})
	return wave


## The boss arena (GDD 18): the storm pylon in the middle and the Leviathan's four wells.
func _obelisk(center: Vector3) -> void:
	crown_chamber = CrownChamber.build(self, center, DRESSING)
	add_child(LeviathanWarmup.new())   # step 645: her effects drawn once, long before she needs them


# --- Run events -----------------------------------------------------------------------------

## The return portal appears in the boss arena once the Leviathan falls.
func open_portal() -> ReturnPortal:
	portal = ReturnPortal.new()
	portal.position = layout.room_center("L") + Vector3(0, 0, 9)
	add_child(portal)
	portal.used.connect(func(p): portal_used.emit(p))
	shaft = DeepShaft.new()      # step 404 (GDD 20): the floor gives way over the old mine
	shaft.position = layout.room_center("L") + Vector3(6.3, 0, 0)   # between the wells, clear of the pylon and the south wall
	add_child(shaft)
	shaft.used.connect(func(p): shaft_used.emit(p))
	return portal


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
		"?": return sealed_blocked(cell)   # TileLayout.SEALED
	if SECRETS.has(layout.at(cell.x, cell.y)):
		var w: BreakableWall = secret_walls.get(layout.at(cell.x, cell.y))
		return w == null or not w.is_broken
	return false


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
