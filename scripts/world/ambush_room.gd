class_name AmbushRoom
extends Node3D
## An ambush room (GDD 09): step fully inside → the gates slam shut → enemies drop in over
## 2–3 waves → the gates open when the last wave is down. Rules live in AmbushRoomState.

signal sealed(room: AmbushRoom)
signal wave_started(room: AmbushRoom, index: int, total: int)
signal cleared(room: AmbushRoom)
signal enemy_spawned(enemy: Enemy)

const GATE_COLOR := Color(0.45, 0.25, 0.2)
const SPAWN_DELAY := 0.7
const ENTER_INSET := 1.5

var room_id: StringName = &"room"
var size: Vector2 = Vector2(18, 18)
## {"n": [x offsets], "s": [...], "e": [z offsets], "w": [...]}
var doors: Dictionary = {}
var door_width: float = 4.0
## Array of waves; each wave is an Array of {"kind": String, "count": int, "variant": int (optional)}.
var waves: Array = []
var zone_min: int = 1
var zone_max: int = 15
var mode: Enums.Mode = Enums.Mode.NORMAL
var rng := RandomNumberGenerator.new()

var logic: AmbushRoomState
var _gates: Array[StaticBody3D] = []
var _pending: int = 0


func group_name() -> StringName:
	return StringName("room_%s" % room_id)


func _ready() -> void:
	logic = AmbushRoomState.new(waves.size())
	# Children are positioned relative to the room, so build around the local origin.
	LevelGeometry.floor_rect(self, Vector3.ZERO, size)
	LevelGeometry.room_walls(self, Vector3.ZERO, size, doors, door_width)
	_build_gates()


func is_sealed() -> bool:
	return logic.state == AmbushRoomState.State.SEALED


func contains(p: Vector3, inset: float = 0.0) -> bool:
	var c := global_position
	return absf(p.x - c.x) <= size.x * 0.5 - inset and absf(p.z - c.z) <= size.y * 0.5 - inset


func alive() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group(group_name()):
		if not e.is_queued_for_deletion() and not e.is_dead():
			n += 1
	return n + _pending


func _physics_process(delta: float) -> void:
	if logic.state == AmbushRoomState.State.IDLE:
		for p in get_tree().get_nodes_in_group("players"):
			if contains(p.global_position, ENTER_INSET) and logic.player_entered():
				_set_gates(true)
				sealed.emit(self)
				break
		return
	if logic.state == AmbushRoomState.State.SEALED:
		_leash_enemies()
	for ev in logic.tick(delta, alive()):
		if ev.begins_with("spawn_wave:"):
			var i := int(ev.get_slice(":", 1))
			wave_started.emit(self, i, waves.size())
			_spawn_wave(waves[i])
		elif ev == "cleared":
			_set_gates(false)
			cleared.emit(self)


# --- Spawning --------------------------------------------------------------------------

func _player_level() -> int:
	var lv := 1
	for p in get_tree().get_nodes_in_group("players"):
		lv = maxi(lv, p.level)
	return lv


func _spawn_wave(wave: Array) -> void:
	var lv := Difficulty.enemy_level(zone_min, zone_max, _player_level(), mode)
	for entry in wave:
		for i in entry.get("count", 1):
			var v: int = entry.get("variant", VariantRoller.roll(rng, mode))
			var pos := _spawn_point()
			_pending += 1
			# Enemies "drop in": a short purple marker, then they appear.
			var t := AttackTelegraph.circle(get_parent(), pos, 0.9, SPAWN_DELAY + rng.randf() * 0.3,
				AttackTelegraph.SPAWN)
			t.landed.connect(func(c, _r): _materialize(entry.kind, lv, v, c))


func _materialize(kind: String, lv: int, v: int, at: Vector3) -> void:
	_pending -= 1
	var e := Enemy.new()
	e.setup(kind, lv, v, rng.randi() | 1)
	e.add_to_group(group_name())
	get_parent().add_child(e)
	e.global_position = Vector3(at.x, 0.1, at.z)
	e.summoned.connect(func(add): enemy_spawned.emit(add))
	enemy_spawned.emit(e)


## A random point inside the room, away from every player.
func _spawn_point() -> Vector3:
	var c := global_position
	var best := c
	for attempt in 24:
		var p := c + Vector3(rng.randf_range(-size.x * 0.5 + 2, size.x * 0.5 - 2), 0,
			rng.randf_range(-size.y * 0.5 + 2, size.y * 0.5 - 2))
		best = p
		var ok := true
		for pl in get_tree().get_nodes_in_group("players"):
			if Vector2(p.x - pl.global_position.x, p.z - pl.global_position.z).length() < 5.0:
				ok = false
		if ok:
			break
	return best


## Keeps the room's enemies inside it (dashes and knockback can't carry them out).
func _leash_enemies() -> void:
	var c := global_position
	var hx := size.x * 0.5 - 0.6
	var hz := size.y * 0.5 - 0.6
	for e in get_tree().get_nodes_in_group(group_name()):
		var n := e as Node3D
		n.global_position.x = clampf(n.global_position.x, c.x - hx, c.x + hx)
		n.global_position.z = clampf(n.global_position.z, c.z - hz, c.z + hz)


# --- Gates -----------------------------------------------------------------------------

func _build_gates() -> void:
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	var t := LevelGeometry.WALL_THICK
	var h := LevelGeometry.WALL_HEIGHT
	for side in doors:
		for off in doors[side]:
			var pos: Vector3
			var gsize: Vector3
			match side:
				"n":
					pos = Vector3(off, h * 0.5, -hz - t * 0.5)
					gsize = Vector3(door_width, h, t * 0.8)
				"s":
					pos = Vector3(off, h * 0.5, hz + t * 0.5)
					gsize = Vector3(door_width, h, t * 0.8)
				"e":
					pos = Vector3(hx + t * 0.5, h * 0.5, off)
					gsize = Vector3(t * 0.8, h, door_width)
				"w":
					pos = Vector3(-hx - t * 0.5, h * 0.5, off)
					gsize = Vector3(t * 0.8, h, door_width)
			var g := LevelGeometry.box(self, pos, gsize, GATE_COLOR)
			g.set_meta("up_y", g.position.y)
			_gates.append(g)
	_set_gates(false, true)


func gates_closed() -> bool:
	return not _gates.is_empty() and not _gates[0].get_child(1).disabled


func _set_gates(closed: bool, instant: bool = false) -> void:
	for g in _gates:
		var shape := g.get_child(1) as CollisionShape3D
		shape.set_deferred("disabled", not closed)
		var up: float = g.get_meta("up_y")
		var y := up if closed else up - LevelGeometry.WALL_HEIGHT - 0.1
		if instant:
			g.position.y = y
		else:
			g.create_tween().tween_property(g, "position:y", y, 0.25 if closed else 0.6)
