class_name AmbushRoom
extends Node3D
## An ambush room (GDD 09): step fully inside → the gates slam shut → enemies drop in over
## 2–3 waves → the gates open when the last wave is down. Rules live in AmbushRoomState.
## With `seals = false` and `build_geometry = false` it is a path ambush: an invisible zone on a
## corridor where enemies drop in around you without locking anything.
## Wave entries may pin a spawn with "at" (offset from the room's center), e.g. for bosses, and
## say how they arrive with "style" (SpawnStyle, GDD 17 D): "drop" (the default), "burrow" (the
## first comes up where you stand, the rest around you), "rise" (around you), "swarm" (out of a
## vent at "at") or "hatch" (pods at "at", there from the start, that crack when the wave comes).
## `reinforcements` join a wave mid-fight (see below).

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
## The level Hard and up scale to, locked when the field or dungeon was built; 0 reads the player's live.
var entry_level := 0
var mode: Enums.Mode = Enums.Mode.NORMAL
var rng := Sim.dice()
## Step 439 (the weekly Fault): when set, who comes (variants, affinities, traits) is drawn from this and the enemy's
## place in its wave, not from `rng`, which also picks spawn points and so drifts with where the player stands.
var fight_seed := 0
## Which affinities its enemies roll, by weight (GDD 17 B; a region leans to its theme).
var affinity_weights: Array = Tuning.AFFINITY_WEIGHTS.saltmere
var seals: bool = true
var build_geometry: bool = true
var dormant := false   # step 710: nothing happens until its dungeon wakes it (a way back, once a valve has turned)
var reward := 1.0     # of each enemy's XP and shards: a place that got more enemies shares out what it paid before (step 710)
var holds := false    # no gates, but its enemies neither leave its box nor give up (something waits for the room to be cleared)
## Extra levels for this room's enemies (mini-boss / boss rooms).
var level_bonus: int = 0
## A Distorted run (GDD 22): spawns roll more Elites, gain the pack trait and, with Elite vanguard,
## each wave's first enemy is at least an Elite. Null on a normal run.
var distortion: Distortion
var _lead_pending := false
## Mid-fight reinforcements (GDD 17 D), each once per attempt: {"wave": index it joins, then
## "after": seconds into that wave, or "down": the share of the wave beaten; "style" (usually
## "swarm"), "at" (offset from the center: the vent) and "entries" (like a wave's)}.
var reinforcements: Array = []

var logic: AmbushRoomState
var _gates: Array[StaticBody3D] = []
## Pod clusters waiting for their wave ("w<wave>_<entry>" -> SpawnStyle), and the swarm vents.
var _nests := {}
var _vents: Array[Node3D] = []
var _wave_t := 0.0
var _wave_size := 0
var _reinforced := {}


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
	add_to_group("ambush_rooms")
	for r in reinforcements:
		if r.get("style", "swarm") == "swarm" and r.has("at"):
			_vents.append(SpawnStyle.vent_prop(self, global_position + r.at))
	for w in waves:
		for entry in w:
			if entry.get("style", "") == "swarm" and entry.has("at"):
				_vents.append(SpawnStyle.vent_prop(self, global_position + entry.at))
	_build_nests()


## Where its pods and vents stand, in its parent's space (so dressing keeps clear of them).
func emergence_spots() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for w in waves:
		for entry in w:
			if entry.get("style", "") in ["hatch", "swarm"] and entry.has("at"):
				out.append(position + entry.at)
	for r in reinforcements:
		if r.has("at"):
			out.append(position + r.at)
	return out


## The room whose group is `group` (an enemy's room_group()), or null.
static func find(tree: SceneTree, group: StringName) -> AmbushRoom:
	if group == &"":
		return null
	for r in tree.get_nodes_in_group("ambush_rooms"):
		if r.group_name() == group:
			return r
	return null


## Keeps a point inside the room, `inset` from its walls.
func clamp_inside(p: Vector3, inset: float = 1.5) -> Vector3:
	var c := global_position
	return Vector3(clampf(p.x, c.x - size.x * 0.5 + inset, c.x + size.x * 0.5 - inset), p.y,
		clampf(p.z, c.z - size.y * 0.5 + inset, c.z + size.y * 0.5 - inset))


func is_sealed() -> bool:
	return logic.state == AmbushRoomState.State.SEALED


func is_cleared() -> bool:
	return logic.state == AmbushRoomState.State.CLEARED


func contains(p: Vector3, inset: float = 0.0) -> bool:
	var c := WorldPos.of(self)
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
	return n + pending()


## Enemies still on their way in (a tell running: dropping, burrowing, a vent still spewing).
func pending() -> int:
	var n := 0
	if not is_inside_tree():
		return 0
	for s in get_tree().get_nodes_in_group("emerging"):
		if s.room == group_name():
			n += s.owed()
	return n


func _physics_process(delta: float) -> void:
	if logic.state == AmbushRoomState.State.IDLE:
		if dormant:
			return
		for p in get_tree().get_nodes_in_group("players"):
			if not p.is_dead() and contains(p.global_position, ENTER_INSET) and logic.player_entered():
				if seals:
					_set_gates(true)
				sealed.emit(self)
				break
		return
	if logic.state == AmbushRoomState.State.SEALED and holds:
		_leash_enemies()
	if logic.state == AmbushRoomState.State.SEALED and seals:
		_leash_enemies()
		if logic.occupancy(delta, not _nobody_inside()):
			reset()   # knocked out through a gate as it shut: don't lock the player out
			return
	if logic.state == AmbushRoomState.State.SEALED and logic.wave_index >= 0:
		_wave_t += delta
		_check_reinforcements()
	for ev in logic.tick(delta, alive()):
		if ev.begins_with("spawn_wave:"):
			var i := int(ev.get_slice(":", 1))
			wave_started.emit(self, i, waves.size())
			_wave_t = 0.0
			_spawn_wave(waves[i], i)
		elif ev == "cleared":
			_set_gates(false)
			cleared.emit(self)


# --- Spawning --------------------------------------------------------------------------

func _player_level() -> int:
	if mode != Enums.Mode.NORMAL and entry_level > 0:
		return entry_level
	var lv := 1
	for p in get_tree().get_nodes_in_group("players"):
		lv = maxi(lv, p.level)
	return lv


func _spawn_wave(wave: Array, index: int = -1) -> void:
	var lv := Difficulty.enemy_level(zone_min, zone_max, _player_level(), mode) + level_bonus
	var burrowed := 0
	_wave_size = 0
	_lead_pending = distortion != null and distortion.has(&"elite_leads")
	for k in wave.size():
		var entry: Dictionary = wave[k]
		var style: String = entry.get("style", "drop")
		var n: int = entry.get("count", 1)
		_wave_size += n
		var nest: SpawnStyle = _nests.get("w%d_%d" % [index, k])
		if nest and is_instance_valid(nest) and nest.is_waiting():
			nest.release(_maker(entry, lv, [index, k, 0]), n, group_name())
			continue
		if style == "swarm":
			var vent: Vector3 = global_position + entry.at if entry.has("at") else _spawn_point()
			SpawnStyle.start(get_parent(), "swarm", vent, _maker(entry, lv, [index, k, 0]), n, group_name())
			continue
		for i in n:
			var pos: Vector3
			if entry.has("at"):
				pos = global_position + entry.at
			elif style == "burrow":
				pos = _around_player(0.0 if burrowed == 0 else 3.0)
				burrowed += 1
			elif style == "rise":
				pos = _around_player(3.4)
			else:
				pos = _spawn_point()
			var sp := SpawnStyle.start(get_parent(), style, pos, _maker(entry, lv, [index, k, i]), 1, group_name())
			sp.extra_tell = rng.randf() * 0.3   # they don't all arrive on the same beat


## Builds one of a wave entry's enemies where its emergence says.
## `key`: its wave, entry and number there; one maker may be called for several enemies in turn.
func _maker(entry: Dictionary, lv: int, key: Array = []) -> Callable:
	var made := [0]
	return func(at: Vector3) -> Enemy:
		var dice := rng
		if fight_seed != 0 and not key.is_empty():
			dice = RandomNumberGenerator.new()
			dice.seed = hash([fight_seed, key[0], key[1], key[2] + made[0]])
			made[0] += 1
		var boost := distortion.variant_boost() if distortion else 1.0
		var v: int = entry.get("variant", VariantRoller.roll(dice, mode, OverloadLadder.of(self), boost))
		if _lead_pending and not entry.has("variant"):
			v = maxi(v, Enums.Variant.ELITE)
			_lead_pending = false
		var aff: int = entry.get("affinity", Affinity.roll(dice, v, mode, affinity_weights))
		return _materialize(entry.kind, lv, v, at, aff, dice.randi() | 1)


func _materialize(kind: String, lv: int, v: int, at: Vector3, aff: int = 0, own_seed: int = 0) -> Enemy:
	var e := SliceContent.make_enemy(kind)
	e.overload = OverloadLadder.of(self)
	e.setup(kind, lv, v, own_seed if own_seed != 0 else rng.randi() | 1, mode, aff)
	e.reward_mult *= reward
	e.add_to_group(group_name())
	e.can_leash = not (seals or holds)   # shut in with you: no giving up (path ambushes still leash)
	get_parent().add_child(e)
	e.global_position = Vector3(at.x, maxf(at.y, 0.1), at.z)
	if distortion:
		distortion.empower(e)
	e.summoned.connect(func(add): enemy_spawned.emit(add))
	enemy_spawned.emit(e)
	return e


## A point `dist` from the nearest player in the room (where they stand for 0), kept inside it.
func _around_player(dist: float) -> Vector3:
	var at := global_position
	var best := INF
	for p in get_tree().get_nodes_in_group("players"):
		if not p.is_dead() and contains(p.global_position) \
				and p.global_position.distance_to(global_position) < best:
			best = p.global_position.distance_to(global_position)
			at = p.global_position
	if dist <= 0.0:
		return Vector3(at.x, 0, at.z)
	var a := rng.randf() * TAU
	return clamp_inside(Vector3(at.x, 0, at.z) + Vector3(cos(a), 0, sin(a)) * rng.randf_range(dist, dist + 1.0), 1.2)


## Pods for the waves that hatch, standing (and pulsing) from the start.
func _build_nests() -> void:
	for n in _nests.values():
		if is_instance_valid(n):
			n.queue_free()
	_nests.clear()
	for w in waves.size():
		for k in waves[w].size():
			var entry: Dictionary = waves[w][k]
			if entry.get("style", "") == "hatch" and entry.has("at"):
				var at: Vector3 = entry.at
				_nests["w%d_%d" % [w, k]] = SpawnStyle.lurk(self, "hatch", global_position + at)


## Mid-fight reinforcements: each joins its wave once, on a timer or when enough of it is down.
func _check_reinforcements() -> void:
	for i in reinforcements.size():
		var r: Dictionary = reinforcements[i]
		if _reinforced.has(i) or int(r.get("wave", 0)) != logic.wave_index:
			continue
		var left := alive()
		if left <= 0:
			continue   # the wave is already over
		var due := false
		if r.has("after"):
			due = _wave_t >= float(r.after)
		elif r.has("down"):
			due = _wave_size > 0 and float(_wave_size - left) / _wave_size >= float(r.down)
		if not due:
			continue
		_reinforced[i] = true
		reinforce(r)


## Brings in a reinforcement now ({"style", "at", "entries"}).
func reinforce(r: Dictionary) -> void:
	var lv := Difficulty.enemy_level(zone_min, zone_max, _player_level(), mode) + level_bonus
	var style: String = r.get("style", "swarm")
	var queue: Array = []
	for entry in r.entries:
		for i in entry.get("count", 1):
			queue.append(entry)
	if style == "swarm":
		var vent: Vector3 = global_position + r.at if r.has("at") else _spawn_point()
		var next := func(at: Vector3) -> Enemy:
			if queue.is_empty():
				return null
			return _maker(queue.pop_front(), lv).call(at)
		SpawnStyle.start(get_parent(), "swarm", vent, next, queue.size(), group_name())
	else:
		for entry in queue:
			var pos: Vector3 = _around_player(3.0) if style in ["burrow", "rise"] else _spawn_point()
			SpawnStyle.start(get_parent(), style, pos, _maker(entry, lv), 1, group_name())


## Puts the room back the way it was (after a knock-out): its enemies vanish, the gates open,
## and stepping in starts the ambush again. Cleared rooms stay cleared.
func reset() -> void:
	if logic.state == AmbushRoomState.State.CLEARED:
		return
	for sp in get_tree().get_nodes_in_group("emerging"):
		if sp.room == group_name():
			sp.remove_from_group("emerging")
			sp.queue_free()
	_reinforced.clear()
	_build_nests()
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
