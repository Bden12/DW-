class_name AmbushRoom
extends Node3D
## An ambush room (GDD 09): step fully inside → the gates slam shut → enemies drop in over
## 2–3 waves → the gates open when the last wave is down. Rules live in AmbushRoomState.
## With `seals = false` and `build_geometry = false` it is a path ambush: an invisible zone on a
## corridor where enemies drop in around you without locking anything.
## Wave entries may pin a spawn with "at" (offset from the room's center), e.g. for bosses.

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
## Which affinities its enemies roll, by weight (GDD 17 B; a region leans to its theme).
var affinity_weights: Array = Tuning.AFFINITY_WEIGHTS.saltmere
var seals: bool = true
var build_geometry: bool = true
## Extra levels for this room's enemies (mini-boss / boss rooms).
var level_bonus: int = 0

var logic: AmbushRoomState
var _gates: Array[StaticBody3D] = []
var _pending: int = 0
## Bumped by reset() so spawns already in flight are dropped.
var _generation: int = 0


func group_name() -> StringName:
	return StringName("room_%s" % room_id)


func _ready() -> void:
	logic = AmbushRoomState.new(waves.size())
	# Children are positioned relative to the room, so build around the local origin.
	if build_geometry:
		LevelGeometry.floor_rect(self, Vector3.ZERO, size)
		LevelGeometry.room_walls(self, Vector3.ZERO, size, doors, door_width)
	if seals:
		_build_gates()


func is_sealed() -> bool:
	return logic.state == AmbushRoomState.State.SEALED


func is_cleared() -> bool:
	return logic.state == AmbushRoomState.State.CLEARED


func contains(p: Vector3, inset: float = 0.0) -> bool:
	var c := global_position
	return absf(p.x - c.x) <= size.x * 0.5 - inset and absf(p.z - c.z) <= size.y * 0.5 - inset


## True when a player is up and none of the living ones is in the room (a knock-out resets the
## room by itself).
func _nobody_inside() -> bool:
	var anyone := false
	for p in get_tree().get_nodes_in_group("players"):
		if not p.is_dead():
			anyone = true
			if contains(p.global_position):
				return false
	return anyone


func alive() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group(group_name()):
		if not e.is_queued_for_deletion() and not e.is_dead():
			n += 1
	return n + _pending


func _physics_process(delta: float) -> void:
	if logic.state == AmbushRoomState.State.IDLE:
		for p in get_tree().get_nodes_in_group("players"):
			if not p.is_dead() and contains(p.global_position, ENTER_INSET) and logic.player_entered():
				if seals:
					_set_gates(true)
				sealed.emit(self)
				break
		return
	if logic.state == AmbushRoomState.State.SEALED and seals:
		_leash_enemies()
		if logic.occupancy(delta, not _nobody_inside()):
			reset()   # knocked out through a gate as it shut: don't lock the player out
			return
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
	var lv := Difficulty.enemy_level(zone_min, zone_max, _player_level(), mode) + level_bonus
	var gen := _generation
	for entry in wave:
		for i in entry.get("count", 1):
			var v: int = entry.get("variant", VariantRoller.roll(rng, mode))
			var aff: int = entry.get("affinity", Affinity.roll(rng, v, mode, affinity_weights))
			var pos: Vector3 = global_position + entry.at if entry.has("at") else _spawn_point()
			_pending += 1
			# Enemies "drop in": a short purple marker, then they appear.
			var t := AttackTelegraph.circle(get_parent(), pos, 0.9 if not entry.has("at") else 2.0,
				SPAWN_DELAY + rng.randf() * 0.3, AttackTelegraph.SPAWN)
			t.landed.connect(func(c, _r): if gen == _generation: _materialize(entry.kind, lv, v, c, aff))


func _materialize(kind: String, lv: int, v: int, at: Vector3, aff: int = 0) -> void:
	_pending -= 1
	var e := SliceContent.make_enemy(kind)
	e.setup(kind, lv, v, rng.randi() | 1, mode, aff)
	e.add_to_group(group_name())
	e.can_leash = not seals   # shut in with you: no giving up (path ambushes still leash)
	get_parent().add_child(e)
	e.global_position = Vector3(at.x, 0.1, at.z)
	e.summoned.connect(func(add): enemy_spawned.emit(add))
	enemy_spawned.emit(e)


## Puts the room back the way it was (after a knock-out): its enemies vanish, the gates open,
## and stepping in starts the ambush again. Cleared rooms stay cleared.
func reset() -> void:
	if logic.state == AmbushRoomState.State.CLEARED:
		return
	_generation += 1
	_pending = 0
	for e in get_tree().get_nodes_in_group(group_name()):
		e.remove_from_group("enemies")
		e.remove_from_group(group_name())
		e.queue_free()
	logic = AmbushRoomState.new(waves.size())
	if seals:
		_set_gates(false)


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
