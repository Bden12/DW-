class_name DrownedSpire
extends Node3D
## The slice dungeon (GDD 09), north of the Frontier Camp:
##   entrance path (patrol) → Ambush A ─┬─ west: chest room
##                                      └─ Ambush B → Shrine → Mini-boss (Sluiceguard, drops the Key)
##   → Key door → long path (2 path ambushes) → Ambush C (3 waves) → Boss arena (Spire Leviathan)
## It builds the level, owns the rooms and the DungeonRun, and reports events to the scene.

signal room_sealed(room: AmbushRoom)
signal room_cleared(room: AmbushRoom)
signal enemy_spawned(enemy: Enemy)
signal chest_opened(chest: Chest, player: PlayerController)
signal shrine_used(player: PlayerController)
signal evolve_requested(player: PlayerController)
signal door_opened
signal run_started
signal portal_used(player: PlayerController)
signal wall_broken

const ID := &"drowned_spire"
const NAME := "Drowned Spire"
const ZONE_MIN := 1
const ZONE_MAX := 15
## Crossing this line (heading north from camp) starts the run timer.
const ENTRANCE_Z := 13.0
const BOSS_CENTER := Vector3(0, 0, -161)
const BOSS_SIZE := Vector2(32, 32)

var mode: Enums.Mode = Enums.Mode.NORMAL
var rng := RandomNumberGenerator.new()
var run: DungeonRun
## The sealing rooms in order: A, B, mini-boss, C, boss.
var rooms: Array[AmbushRoom] = []
## Path ambushes on the long corridor.
var triggers: Array[AmbushRoom] = []
var chests: Array[Chest] = []
var shrine: Shrine
var key_door: KeyDoor
## Hard and up: the cracked wall in the chest room and the Elite room behind it (GDD 09).
var hidden_wall: BreakableWall
var hidden_room: AmbushRoom
const HIDDEN_CENTER := Vector3(-45, 0, -12)
const HIDDEN_SIZE := Vector2(14, 14)
var portal: ReturnPortal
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

func _build() -> void:
	var entrance := Interactable.label(self, NAME, Color(0.6, 0.85, 1.0), 3.6, 64)
	entrance.position = Vector3(0, 3.6, 13.5)
	_path(Vector3(0, 0, 14), Vector3(0, 0, -2), 5.0)
	for p in [Vector3(-0.8, 0.1, 6), Vector3(1.2, 0.1, 3)]:
		_patrol("Gristlehop", p)

	var a := _room(&"a", Vector3(0, 0, -12), Vector2(18, 18), {"s": [0.0], "n": [0.0], "w": [0.0]}, [
		[{"kind": "Gristlehop", "count": 3}, {"kind": "Mirebulb", "count": 1}],
		[{"kind": "Gristlehop", "count": 2}, {"kind": "Rustcarapace", "count": 1}, {"kind": "Stormwing", "count": 1}],
	])
	# West branch: the chest room.
	_path(Vector3(-10, 0, -12), Vector3(-20, 0, -12), 4.0)
	var chest_room := Vector3(-27, 0, -12)
	LevelGeometry.floor_rect(self, chest_room, Vector2(12, 12))
	var hard := mode >= Enums.Mode.HARD
	LevelGeometry.room_walls(self, chest_room, Vector2(12, 12), {"e": [0.0], "w": [0.0]} if hard else {"e": [0.0]})
	_map_rect(chest_room, Vector2(12, 12), "room")
	for off in [Vector3(-3, 0, -3), Vector3(-3, 0, 3)]:
		var c := Chest.new()
		c.position = chest_room + off
		c.rotation.y = -PI / 2
		add_child(c)
		c.used.connect(func(p): chest_opened.emit(c, p))
		chests.append(c)

	if hard:
		_build_hidden_room(chest_room)

	_path(Vector3(0, 0, -22), Vector3(0, 0, -29), 5.0)
	var b := _room(&"b", Vector3(0, 0, -39), Vector2(18, 18), {"s": [0.0], "n": [0.0]}, [
		[{"kind": "Stormwing", "count": 2}, {"kind": "Gristlehop", "count": 2}, {"kind": "Hexlantern", "count": 1}],
		[{"kind": "Rustcarapace", "count": 2}, {"kind": "Mirebulb", "count": 2}],
	])

	# Shrine room (checkpoint).
	_path(Vector3(0, 0, -49), Vector3(0, 0, -52), 5.0)
	var shrine_room := Vector3(0, 0, -58)
	LevelGeometry.floor_rect(self, shrine_room, Vector2(10, 10))
	LevelGeometry.room_walls(self, shrine_room, Vector2(10, 10), {"s": [0.0], "n": [0.0]})
	_map_rect(shrine_room, Vector2(10, 10), "room")
	shrine = Shrine.new()
	shrine.position = shrine_room + Vector3(3.2, 0, 0)
	add_child(shrine)
	shrine.evolve_requested.connect(func(p): evolve_requested.emit(p))
	shrine.used.connect(func(p):
		run.set_checkpoint(&"shrine")
		shrine_used.emit(p))

	# Mini-boss and the key door behind it.
	_path(Vector3(0, 0, -64), Vector3(0, 0, -67), 5.0)
	var mini := _room(&"sluice", Vector3(0, 0, -79), Vector2(22, 22), {"s": [0.0], "n": [0.0]}, [
		[{"kind": "Sluiceguard", "count": 1, "at": Vector3(0, 0, -5), "variant": Enums.Variant.NORMAL}],
	])
	mini.level_bonus = 2
	key_door = KeyDoor.new()
	key_door.width = 5.2
	key_door.position = Vector3(0, 0, -91.6)
	key_door.has_key = func(): return run.has_key(&"spire_key")
	add_child(key_door)
	key_door.used.connect(func(_p): door_opened.emit())

	# Long path with two drop-in ambushes.
	_path(Vector3(0, 0, -91), Vector3(0, 0, -116), 5.0)
	triggers.append(_trigger(&"path1", Vector3(0, 0, -98.5), [[{"kind": "Gristlehop", "count": 2}, {"kind": "Stormwing", "count": 1}]]))
	triggers.append(_trigger(&"path2", Vector3(0, 0, -110), [[{"kind": "Rustcarapace", "count": 1}, {"kind": "Mirebulb", "count": 2}]]))

	var c3 := _room(&"c", Vector3(0, 0, -128), Vector2(22, 22), {"s": [0.0], "n": [0.0]}, [
		# Balance pass (step 9): trimmed from 15 to 12 enemies; it was the run's damage spike.
		[{"kind": "Gristlehop", "count": 2}, {"kind": "Stormwing", "count": 2}],
		[{"kind": "Rustcarapace", "count": 2}, {"kind": "Hexlantern", "count": 1}, {"kind": "Mirebulb", "count": 1}],
		[{"kind": "Rustcarapace", "count": 1, "variant": Enums.Variant.ELITE},
			{"kind": "Stormwing", "count": 1}, {"kind": "Gristlehop", "count": 2}],
	])
	for p in [Vector3(-6, 1.5, -125), Vector3(6, 1.5, -132)]:
		LevelGeometry.box(self, p, Vector3(1.6, 3, 1.6), Color(0.42, 0.4, 0.45))

	# Boss arena with the obelisk in the middle.
	_path(Vector3(0, 0, -140), Vector3(0, 0, -145), 5.0)
	var boss := _room(&"boss", BOSS_CENTER, BOSS_SIZE, {"s": [0.0]}, [
		[{"kind": "Spire Leviathan", "count": 1, "at": Vector3.ZERO, "variant": Enums.Variant.NORMAL}],
	], "boss")
	boss.level_bonus = 3
	_obelisk(BOSS_CENTER)
	rooms = [a, b, mini, c3, boss]
	if hidden_room:
		rooms.append(hidden_room)
	_water(Vector3(0, 0, -100), Vector2(120, 260))


## West of the chest room: a cracked wall in its doorway, a short passage, and a sealed
## room of Elites with two richer chests.
func _build_hidden_room(chest_room: Vector3) -> void:
	hidden_wall = BreakableWall.new()
	hidden_wall.position = chest_room + Vector3(-6.5, 0, 0)
	hidden_wall.rotation.y = PI / 2
	add_child(hidden_wall)
	LevelGeometry.corridor(self, chest_room + Vector3(-7, 0, 0), HIDDEN_CENTER + Vector3(HIDDEN_SIZE.x * 0.5, 0, 0), 4.0)
	hidden_room = _room(&"hidden", HIDDEN_CENTER, HIDDEN_SIZE, {"e": [0.0]}, [
		[{"kind": "Rustcarapace", "count": 1, "variant": Enums.Variant.ELITE},
			{"kind": "Gristlehop", "count": 1, "variant": Enums.Variant.ELITE}, {"kind": "Gristlehop", "count": 2}],
		[{"kind": "Stormwing", "count": 1, "variant": Enums.Variant.ELITE},
			{"kind": "Mirebulb", "count": 1, "variant": Enums.Variant.ELITE}, {"kind": "Hexlantern", "count": 1}],
	], "hidden")
	hidden_room.level_bonus = 2
	# Hidden from the map until the wall falls.
	map_rects.pop_back()
	for off in [Vector3(-4.5, 0, -4), Vector3(-4.5, 0, 4)]:
		var c := Chest.new()
		c.loot_table = "hidden_chest"
		c.position = HIDDEN_CENTER + off
		c.rotation.y = -PI / 2
		add_child(c)
		c.used.connect(func(p): chest_opened.emit(c, p))
		chests.append(c)
	hidden_wall.broken.connect(func(_w):
		_map_rect(chest_room + Vector3(-9.5, 0, 0), Vector2(5, 4), "path")
		_map_rect(HIDDEN_CENTER, HIDDEN_SIZE, "room")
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


func _path(from: Vector3, to: Vector3, width: float) -> void:
	LevelGeometry.corridor(self, from, to, width)
	var along_x := absf(to.x - from.x) > absf(to.z - from.z)
	var mid := (from + to) * 0.5
	var length := absf(to.x - from.x) if along_x else absf(to.z - from.z)
	_map_rect(mid, Vector2(length, width) if along_x else Vector2(width, length), "path")


func _room(id: StringName, center: Vector3, size: Vector2, doors: Dictionary, waves: Array,
		map_kind: String = "room") -> AmbushRoom:
	var r := AmbushRoom.new()
	r.room_id = id
	r.size = size
	r.doors = doors
	r.door_width = 5.0
	r.waves = waves if id == &"hidden" else _hard_mix(waves)
	r.zone_min = ZONE_MIN
	r.zone_max = ZONE_MAX
	r.mode = mode
	r.rng.seed = rng.randi()
	r.position = center
	add_child(r)
	_wire(r)
	_map_rect(center, size, map_kind)
	return r


## An invisible drop-in ambush on a corridor: no walls, no gates.
func _trigger(id: StringName, center: Vector3, waves: Array) -> AmbushRoom:
	var r := AmbushRoom.new()
	r.room_id = id
	r.size = Vector2(5, 11)
	r.waves = _hard_mix(waves)
	r.seals = false
	r.build_geometry = false
	r.zone_min = ZONE_MIN
	r.zone_max = ZONE_MAX
	r.mode = mode
	r.rng.seed = rng.randi()
	r.position = center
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
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.05, 0.16, 0.22)
	mat.roughness = 0.15
	m.material_override = mat
	m.position = center + Vector3(0, -0.6, 0)
	add_child(m)


func _map_rect(center: Vector3, size: Vector2, kind: String) -> void:
	map_rects.append({"rect": Rect2(center.x - size.x * 0.5, center.z - size.y * 0.5, size.x, size.y),
		"kind": kind, "seen": false})


# --- Run events -----------------------------------------------------------------------------

## The return portal appears in the boss arena once the Leviathan falls.
func open_portal() -> ReturnPortal:
	portal = ReturnPortal.new()
	portal.position = BOSS_CENTER + Vector3(0, 0, 9)
	add_child(portal)
	portal.used.connect(func(p): portal_used.emit(p))
	return portal


## After a knock-out: rooms you were fighting in reset; cleared ones stay cleared.
func reset_unfinished_rooms() -> void:
	for r in rooms + triggers:
		r.reset()


func checkpoint_position() -> Vector3:
	return shrine.global_position + Vector3(-2.5, 0.1, 0)


## Where the bot (and a curious player) should walk, in order.
func route() -> Array:
	return [
		{"at": Vector3(0, 0, 10)}, {"at": Vector3(0, 0, -12)},
		{"at": Vector3(-15, 0, -12)}, {"at": Vector3(-26.5, 0, -12), "action": "chests"},
		{"at": Vector3(-15, 0, -12)}, {"at": Vector3(0, 0, -12)},
		{"at": Vector3(0, 0, -39)}, {"at": Vector3(1.2, 0, -58), "action": "shrine"},
		{"at": Vector3(0, 0, -79)}, {"at": Vector3(0, 0, -89.5), "action": "door"},
		{"at": Vector3(0, 0, -98.5)}, {"at": Vector3(0, 0, -110)},
		{"at": Vector3(0, 0, -128)}, {"at": Vector3(0, 0, -150), "action": "boss"},
	]
