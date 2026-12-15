extends TestCase
## Playtest 1, B1: shards and gold fly in fast, give their value once, and the model is gone.


class StubPlayer extends Node3D:
	func is_dead() -> bool:
		return false


func _setup(at: Vector3) -> Array:
	var holder := Node3D.new()
	tree.root.add_child(holder)
	var pl := StubPlayer.new()
	pl.add_to_group("players")
	holder.add_child(pl)
	pl.global_position = Vector3.ZERO
	var count := [0]
	var pk := Pickup.new()
	pk.kind = Pickup.Kind.SHARDS
	pk.amount = 5
	pk.on_collect = func(_p) -> bool:
		count[0] += 1
		return true
	holder.add_child(pk)
	pk.global_position = at
	pk._age = 1.0
	return [holder, pk, count]


func test_shard_in_magnet_range_is_collected_fast_and_removed() -> void:
	var s := _setup(Vector3(Tuning.PICKUP_MAGNET - 0.1, 0.25, 0.0))
	var pk: Pickup = s[1]
	var frames := 0
	while frames < 60 and not pk.is_queued_for_deletion():
		pk._physics_process(1.0 / 60.0)
		frames += 1
	check(pk.is_queued_for_deletion(), "taken")
	check(frames <= 21, "from the edge of the range in about a third of a second (%d frames)" % frames)
	check(not pk.visible, "the model is hidden the moment it is taken")
	eq(s[2][0], 1, "value given once")
	# Further physics frames or a sweep this same frame must not give it again.
	pk._physics_process(1.0 / 60.0)
	pk._physics_process(1.0 / 60.0)
	check(not pk.try_collect(s[0].get_child(0)), "no second collect")
	eq(s[2][0], 1, "still once")
	s[0].free()


func test_shard_outside_range_stays() -> void:
	var s := _setup(Vector3(Tuning.PICKUP_MAGNET + 1.0, 0.25, 0.0))
	var pk: Pickup = s[1]
	for i in 30:
		pk._physics_process(1.0 / 60.0)
	check(not pk.is_queued_for_deletion(), "out of range, not pulled")
	s[0].free()
