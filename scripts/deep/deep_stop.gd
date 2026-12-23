class_name DeepStop
extends AmbushRoom
## An ambush in the Lantern Deep (step 404, GDD 20): no walls and no gates. A stop sleeps until the beetle halts on it
## (`wake`), then fights as any ambush once you are near; the beetle holds its lamp there until it is won. The cave has
## no straight walls, so every place an enemy arrives at is checked against the rock.

var open_at := Callable()      # (Vector3) -> bool: is this floor, clear of the rock
var asleep := true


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
