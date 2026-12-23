class_name DeepStop
extends AmbushRoom
## An ambush in the Lantern Deep (step 404, GDD 20): no walls and no gates. A stop sleeps until the beetle halts on it
## (`wake`), then fights as any ambush once you are near; the beetle holds its lamp there until it is won. The cave has
## no straight walls, so every place an enemy arrives at is checked against the rock.

var open_at := Callable()      # (Vector3) -> bool: is this floor, clear of the rock
var asleep := true
var settled := false           # its wave has been in here, asleep, since the trip began (settle, step 451)


func _init() -> void:
	# A room of its own (DeepDungeon: the Lode Warden's hall) sets `seals` and `doors` after this: gate bars then rise in its doorways.
	seals = false
	build_geometry = false


func _ready() -> void:
	super._ready()
	set_physics_process(not asleep)


func _build_gates() -> void:
	super()
	for g in _gates:
		var bars := g.get_child(0) as MeshInstance3D
		bars.mesh = DeepKit.mesh(&"gate_bars")
		bars.material_override = null
		bars.position.y = -LevelGeometry.WALL_HEIGHT * 0.5


func wake() -> void:
	asleep = false
	set_physics_process(true)


## A dark pocket's sleepers are there before you are: its one wave, standing about in the dark until it sees or hears you, or you
## walk in on it. All you make out is their eyes, so they lie facing `toward` (the road), more or less.
func settle(toward: Vector3) -> void:
	if settled or waves.size() != 1 or logic.state != AmbushRoomState.State.IDLE:
		return
	settled = true
	var lv := Difficulty.enemy_level(zone_min, zone_max, _player_level(), mode) + level_bonus
	for k in (waves[0] as Array).size():
		var entry: Dictionary = waves[0][k]
		for i in int(entry.get("count", 1)):
			var e: Enemy = _maker(entry, lv, [0, k, i]).call(_bed())
			var to := toward - e.global_position
			e.rotation.y = atan2(-to.x, -to.z) + rng.randf_range(-0.7, 0.7)
			e.make_sentry()
			e.snap_visual()


## Somewhere to sleep: open floor near the middle of the pocket, not on top of another.
func _bed() -> Vector3:
	var best := global_position
	for i in 40:
		var p := global_position + Vector3(rng.randf_range(-0.35, 0.35) * size.x, 0, rng.randf_range(-0.35, 0.35) * size.y)
		if not _open(p):
			continue
		best = p
		if get_tree().get_nodes_in_group(group_name()).all(func(e: Node3D) -> bool: return e.global_position.distance_to(p) > 1.8):
			break
	return best


func _spawn_wave(wave: Array, index: int = -1) -> void:
	if not settled:
		super(wave, index)
		return
	for e in get_tree().get_nodes_in_group(group_name()):
		if e is Enemy:
			e.wake()


func reset() -> void:
	super()
	settled = false      # they come up out of the floor the next time


func _open(p: Vector3) -> bool:
	return not open_at.is_valid() or open_at.call(p)


func _materialize(kind: String, lv: int, v: int, at: Vector3, aff: int = 0, own_seed: int = 0) -> Enemy:
	var e := super._materialize(kind, lv, v, at, aff, own_seed)
	e.can_leash = false      # the beetle waits for the last of them: none may wander off
	return e


func _spawn_point() -> Vector3:
	var best := global_position
	for i in 40:
		var p := global_position + Vector3(rng.randf_range(-0.5, 0.5) * size.x, 0, rng.randf_range(-0.5, 0.5) * size.y)
		if not _open(p):
			continue
		best = p
		if get_tree().get_nodes_in_group("players").all(func(q: Node3D) -> bool: return q.global_position.distance_to(p) > 5.0):
			break
	return best


func _around_player(dist: float) -> Vector3:
	var at := super._around_player(0.0)
	if dist <= 0.0 and _open(at):
		return at
	for i in 24:
		var a := rng.randf() * TAU
		var p := at + Vector3(cos(a), 0, sin(a)) * rng.randf_range(maxf(dist, 1.5), maxf(dist, 1.5) + 1.0 + i * 0.1)
		if _open(p):
			return p
	return _spawn_point()
