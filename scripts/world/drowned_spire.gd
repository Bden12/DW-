class_name DrownedSpire
extends Node3D
## The slice dungeon (GDD 09), north of the Frontier Camp: a flooded labyrinth laid out as a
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
signal portal_used(player: PlayerController)
signal wall_broken
signal hazard_hit(hazard: FloorHazard, player: PlayerController, amount: float)

const ID := &"drowned_spire"
const NAME := "Drowned Spire"
const ZONE_MIN := 1
const ZONE_MAX := 15
## Crossing this line (heading north from camp) starts the run timer.
const ENTRANCE_Z := 13.0

## The floor plan. Rooms: A B C (ambushes), D (side ambush), S (Sluiceguard), L (Leviathan),
## H (hidden Elite room, Hard only), c (chest room), d (treasure), o (lever room), r (shrine hub),
## q (second shrine). Markers on corridors: E entrance, K key door, G floodgate (lever in o),
## Z shortcut gate (lever on its north side), W cracked wall (Hard only), P patrol,
## 1-3 path ambushes. Floor hazards (step 12, FloorHazard): x shock panel, v geyser vent, m mire.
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
	"#############qqqq##..3...######",
	"##############.####.####.######",
	"############CCCCC##.####x######",
	"############CCCCC##.####x######",
	"########....CCCCC...####.######",
	"###ddd##.###CCCCC#######2######",
	"###ddd##.###CCCCC#######.######",
	"###ddd##Z###############x######",
	"####m###.###############x######",
	"####m###v######...x..x...######",
	"####m###.######.###############",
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
	"##############.################",
	"###########..v.################",
	"###########P###################",
	"###########..P..###############",
	"###############E###############",
]
const ORIGIN_COL := 15
const BOTTOM_Z := 10.0
const ROOM_CHARS := "ABCDHLScdoqr"
const PATROLS := ["Mirebulb", "Gristlehop", "Gristlehop"]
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
}

var mode: Enums.Mode = Enums.Mode.NORMAL
var rng := RandomNumberGenerator.new()
var run: DungeonRun
var layout: TileLayout
## The sealing rooms: A, B, mini-boss, C, boss, side room (and the hidden room on Hard).
var rooms: Array[AmbushRoom] = []
## Path ambushes on corridors.
var triggers: Array[AmbushRoom] = []
var chests: Array[Chest] = []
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
var portal: ReturnPortal
var dressing: DungeonDressing
## Floor hazards (step 12): shock panels, geyser vents and mire, on corridors and in rooms.
var hazards: Array[FloorHazard] = []
## Minimap shapes: {"rect": Rect2 (x, z, width, depth), "kind": String, "seen": bool}
var map_rects: Array = []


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
	if p_mode < Enums.Mode.HARD:
		l.fill("HW")
	return l


func _build() -> void:
	if run == null:
		run = DungeonRun.new(ID, mode)
	layout = make_layout(mode)
	_build_geometry()
	var entrance := Interactable.label(self, NAME, Color(0.6, 0.85, 1.0), 3.6, 64)
	entrance.position = Vector3(0, 3.6, 13.5)
	var patrol_cells := layout.find("P")
	for i in patrol_cells.size():
		_patrol(PATROLS[i % PATROLS.size()], layout.center_v(patrol_cells[i]) + Vector3(0.6 * (i % 2), 0.1, 0))

	var a := _ambush("A", &"a", [
		[{"kind": "Gristlehop", "count": 3}, {"kind": "Mirebulb", "count": 1}],
		[{"kind": "Gristlehop", "count": 2}, {"kind": "Rustcarapace", "count": 1}, {"kind": "Stormwing", "count": 1}],
	])
	# West: the chest room.
	var chest_room := _plain("c")
	for off in [Vector3(-4.5, 0, -4.5), Vector3(-4.5, 0, 4.5)]:
		_chest(chest_room + off, "chest")
	if mode >= Enums.Mode.HARD:
		_build_hidden_room(chest_room)

	# East: Ambush B, the side ambush to its north, and the lever room past it.
	var b := _ambush("B", &"b", [
		[{"kind": "Stormwing", "count": 2}, {"kind": "Gristlehop", "count": 2}, {"kind": "Hexlantern", "count": 1}],
		[{"kind": "Rustcarapace", "count": 2}, {"kind": "Mirebulb", "count": 2}],
	])
	var side := _ambush("D", &"side", [
		[{"kind": "Gristlehop", "count": 2}, {"kind": "Hexlantern", "count": 1}, {"kind": "Mirebulb", "count": 1}],
		[{"kind": "Rustcarapace", "count": 1}, {"kind": "Stormwing", "count": 2}],
	])
	_chest(layout.room_center("D") + Vector3(-6, 0, -6), "chest")
	var lever_room := _plain("o")
	floodgate = _gate("G", "Floodgate")
	floodgate_lever = _lever(lever_room + Vector3(0, 0, -3.4), "floodgate lever", floodgate)

	# North of the floodgate: the shrine hub.
	shrine = _shrine(layout.room_center("r") + Vector3(4.0, 0, -4.0), &"shrine")
	_plain("r")

	# West of the hub: the Sluiceguard, and a treasure dead end behind it.
	var mini := _ambush("S", &"sluice", [
		[{"kind": "Sluiceguard", "count": 1, "at": Vector3(0, 0, -5), "variant": Enums.Variant.NORMAL}],
	])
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
	var path_waves := [
		[{"kind": "Gristlehop", "count": 2}, {"kind": "Stormwing", "count": 1}],
		[{"kind": "Gristlehop", "count": 2}, {"kind": "Stormwing", "count": 1}],
		[{"kind": "Rustcarapace", "count": 1}, {"kind": "Mirebulb", "count": 2}],
	]
	for i in path_waves.size():
		var cell: Vector2i = layout.find(str(i + 1))[0]
		triggers.append(_trigger(StringName("path%d" % (i + 1)), cell, [path_waves[i]]))

	var c3 := _ambush("C", &"c", [
		# Balance pass (step 9): trimmed from 15 to 12 enemies; it was the run's damage spike.
		[{"kind": "Gristlehop", "count": 2}, {"kind": "Stormwing", "count": 2}],
		[{"kind": "Rustcarapace", "count": 2}, {"kind": "Hexlantern", "count": 1}, {"kind": "Mirebulb", "count": 1}],
		[{"kind": "Rustcarapace", "count": 1, "variant": Enums.Variant.ELITE},
			{"kind": "Stormwing", "count": 1}, {"kind": "Gristlehop", "count": 2}],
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

	# The second shrine and the boss arena with the obelisk in the middle.
	shrine2 = _shrine(layout.room_center("q") + Vector3(5.5, 0, 0), &"shrine2")
	_plain("q")
	var boss := _ambush("L", &"boss", [
		[{"kind": "Spire Leviathan", "count": 1, "at": Vector3.ZERO, "variant": Enums.Variant.NORMAL}],
	], "boss")
	boss.level_bonus = 3
	_obelisk(layout.room_center("L"))
	_build_hazards()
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
	for n in chests + [shrine, shrine2, key_door, floodgate, shortcut_gate, floodgate_lever, shortcut_lever]:
		out.append(n.position)
	if hidden_wall:
		out.append(hidden_wall.position)
	for t in triggers:
		out.append(t.position)
	out.append(layout.room_center("L"))
	return out


## Floors, merged walls and corner pillars from the text map, plus the step onto the camp.
func _build_geometry() -> void:
	var room_floor := EnvMaterials.flagstone(DRESSING.room_floor, DRESSING.moss, 0.35)
	var path_floor := EnvMaterials.flagstone(DRESSING.floor, DRESSING.moss, 0.6)
	var wall := EnvMaterials.stone_wall(DRESSING.wall, DRESSING.moss, DRESSING.vein, LevelGeometry.WALL_HEIGHT)
	for f in layout.floor_runs(true):
		LevelGeometry.floor_rect(self, f[0], f[1], LevelGeometry.FLOOR_COLOR, room_floor)
	for f in layout.floor_runs(false):
		LevelGeometry.floor_rect(self, f[0], f[1], LevelGeometry.FLOOR_COLOR, path_floor)
		var cell := layout.cell_of(f[0])
		if f[1].x <= TileLayout.CELL and layout.at(cell.x, cell.y) == "W":
			continue   # the cracked wall's passage shows on the map once it breaks
		_map_rect(f[0], f[1], "path")
	for w in layout.wall_runs(LevelGeometry.WALL_HEIGHT, LevelGeometry.WALL_THICK) \
			+ layout.pillars(LevelGeometry.WALL_HEIGHT, LevelGeometry.WALL_THICK):
		LevelGeometry.box(self, w[0], w[1], LevelGeometry.WALL_COLOR, wall)
	var e: Vector3 = layout.center_v(layout.find("E")[0])
	LevelGeometry.corridor(self, Vector3(e.x, 0, e.z + TileLayout.CELL * 0.5), Vector3(e.x, 0, 15.5), TileLayout.CELL)
	for n in get_children().slice(-3):   # the step onto the camp: same stone
		if n is StaticBody3D:
			n.get_child(0).material_override = path_floor if n.position.y < 0.0 else wall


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
	var h := FloorHazard.make(kind, at, sz, offset)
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
func _build_hidden_room(chest_room: Vector3) -> void:
	var w_cell: Vector2i = layout.find("W")[0]
	hidden_wall = BreakableWall.new()
	hidden_wall.size = Vector3(TileLayout.CELL + 0.2, LevelGeometry.WALL_HEIGHT, LevelGeometry.WALL_THICK)
	hidden_wall.position = chest_room + Vector3(-layout.room_size("c").x * 0.5 - 0.5, 0, 0)
	hidden_wall.rotation.y = PI / 2
	add_child(hidden_wall)
	hidden_room = _ambush("H", &"hidden", [
		[{"kind": "Rustcarapace", "count": 1, "variant": Enums.Variant.ELITE},
			{"kind": "Gristlehop", "count": 1, "variant": Enums.Variant.ELITE}, {"kind": "Gristlehop", "count": 2}],
		[{"kind": "Stormwing", "count": 1, "variant": Enums.Variant.ELITE},
			{"kind": "Mirebulb", "count": 1, "variant": Enums.Variant.ELITE}, {"kind": "Hexlantern", "count": 1}],
	], "hidden")
	hidden_room.level_bonus = 2
	# Hidden from the map until the wall falls.
	map_rects.pop_back()
	for off in [Vector3(-3.5, 0, -4), Vector3(-3.5, 0, 4)]:
		_chest(HIDDEN_CENTER + off, "hidden_chest")
	hidden_wall.broken.connect(func(_w):
		_map_rect(layout.center_v(w_cell), Vector2(TileLayout.CELL, TileLayout.CELL), "path")
		_map_rect(HIDDEN_CENTER, layout.room_size("H"), "room")
		wall_broken.emit())


## Hard and up mix one extra enemy into every wave (GDD 10: new enemy mixes).
const HARD_EXTRAS := ["Hexlantern", "Stormwing", "Rustcarapace", "Mirebulb"]


func _hard_mix(waves: Array) -> Array:
	if mode < Enums.Mode.HARD:
		return waves
	var out: Array = []
	for w in waves:
		var copy: Array = w.duplicate()
		if not copy.any(func(e): return e.kind in ["Sluiceguard", "Spire Leviathan"]):
			copy.append({"kind": HARD_EXTRAS[_extra_index % HARD_EXTRAS.size()], "count": 1})
			_extra_index += 1
		out.append(copy)
	return out


var _extra_index := 0


## A sealing ambush room on the map's room letter `ch` (its walls come from the map).
func _ambush(ch: String, id: StringName, waves: Array, map_kind: String = "room") -> AmbushRoom:
	var r := AmbushRoom.new()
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


func _patrol(kind: String, at: Vector3) -> void:
	var e := Enemy.new()
	e.setup(kind, Difficulty.enemy_level(ZONE_MIN, ZONE_MAX, 1, mode), VariantRoller.roll(rng, mode))
	e.aggro_range = 8.0
	add_child(e)
	e.global_position = at
	enemy_spawned.emit.call_deferred(e)


func _obelisk(center: Vector3) -> void:
	var body := LevelGeometry.box(self, center + Vector3(0, 3.5, 0), Vector3(2.0, 7.0, 2.0), Color(0.3, 0.35, 0.5))
	var mat := body.get_child(0).material_override as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = Color(0.3, 0.6, 1.0)
	mat.emission_energy_multiplier = 0.5
	var light := OmniLight3D.new()
	light.light_color = Color(0.5, 0.7, 1.0)
	light.light_energy = 3.0
	light.omni_range = 14.0
	light.position = center + Vector3(0, 7.5, 0)
	add_child(light)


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


## After a knock-out: rooms you were fighting in reset; cleared ones stay cleared.
func reset_unfinished_rooms() -> void:
	for r in rooms + triggers:
		r.reset()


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
		"W": return hidden_wall == null or not hidden_wall.is_broken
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
## key, both shrines, then the boss. Walk between them with nav_path().
func route() -> Array:
	var k := layout.center_v(layout.find("K")[0])
	return [
		{"at": layout.room_center("A")},
		{"at": layout.room_center("c"), "action": "chests"},
		{"at": layout.room_center("B")},
		{"at": layout.room_center("D"), "action": "chests"},
		{"at": floodgate_lever.position + Vector3(0, 0, 1.5), "action": "lever"},
		{"at": shrine.position + Vector3(-2.5, 0, 0), "action": "shrine"},
		{"at": layout.room_center("S")},
		{"at": layout.room_center("d"), "action": "chests"},
		{"at": k + Vector3(0, 0, 3.0), "action": "door"},
		{"at": layout.room_center("C")},
		{"at": shortcut_lever.position + Vector3(-1.6, 0, 0), "action": "shortcut"},
		{"at": shrine2.position + Vector3(-2.5, 0, 0), "action": "shrine2"},
		{"at": layout.room_center("L") + Vector3(0, 0, 11), "action": "boss"},
	]
