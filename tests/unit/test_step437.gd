extends TestCase
## Step 437: a ward's hit no longer turns a siege walker back down its lane. It used to rejoin at the nearest lane
## point even when that lay behind it, met the next walker head on, and the lane stood still.

const DT := 0.05
const BODY := 1.2   # two walkers can't stand closer than this


func _lane() -> SiegeLane:
	var lane := SiegeLane.new()
	lane.points = [Vector3(0, 0, 0), Vector3(10, 0, 0), Vector3(20, 0, 0), Vector3(20, 0, 10), Vector3(20, 0, 20)]
	return lane


func _walker(root: Node3D, lane: SiegeLane, at: Vector3, lane_i: int) -> Enemy:
	var e := SliceContent.make_enemy("Gristlehop")
	e.setup("Gristlehop", 1, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
	e.lane = lane
	e.lane_i = lane_i
	root.add_child(e)
	e.global_position = at
	return e


func _root() -> Node3D:
	var root := Node3D.new()
	Engine.get_main_loop().root.add_child(root)
	return root


func _step(e: Enemy) -> void:
	e._lane_step(Vector3(0, 0, 60), 60.0, DT)   # the player is far off


func test_a_walker_hit_by_a_ward_keeps_going_with_another_close_behind() -> void:
	var root := _root()
	var lane := _lane()
	var front := _walker(root, lane, Vector3(3.5, 0, 0), 1)
	var back := _walker(root, lane, Vector3(1.6, 0, 0), 1)
	var ward := 0.0
	var backward := 0
	for i in 60:   # 3 s, both under a ward's fire
		ward += DT
		if ward >= 0.3:
			ward = 0.0
			for e: Enemy in [front, back]:
				e.receive({"damage": 1, "crit": false, "blocked": false, "ward": true}, null)
		for pair in [[front, back], [back, front]]:
			var e: Enemy = pair[0]
			_step(e)
			backward += 1 if e.velocity.x < -0.1 else 0
			var to: Vector3 = e.global_position + Vector3(e.velocity.x, 0, e.velocity.z) * DT
			var gap: float = to.distance_to(pair[1].global_position)
			if gap >= BODY or gap > e.global_position.distance_to(pair[1].global_position):
				e.global_position = to
	eq(backward, 0, "neither ever turns back toward the maw")
	check(front.global_position.x > 5.5, "the front one gets up the lane (x %.1f from 3.5)" % front.global_position.x)
	check(back.global_position.x > 3.0, "and the one behind follows (x %.1f from 1.6)" % back.global_position.x)
	root.free()


func test_the_rejoin_point_is_never_behind_the_walker() -> void:
	var lane := _lane()
	eq(lane.rejoin_index(Vector3(3, 0, 0)), 1, "just past the maw: on to the next point")
	eq(lane.rejoin_index(Vector3(7, 0, 0)), 1, "short of a point: that point")
	eq(lane.rejoin_index(Vector3(12, 0, 1)), 2, "just past a point, off to the side: the next one")
	eq(lane.rejoin_index(Vector3(20, 0, 3)), 3, "past the bend: the point after it")
	eq(lane.rejoin_index(Vector3(17, 0, 0)), 2, "before the bend: the bend, no cut across")
	eq(lane.rejoin_index(Vector3(20, 0, 21)), 4, "at the end: the Wardheart")


func test_a_walker_drawn_back_round_a_bend_takes_the_lane_again() -> void:
	# It chased you back from beyond the bend: it must not walk straight at its old point through whatever stands between.
	var root := _root()
	var e := _walker(root, _lane(), Vector3(12, 0, 0), 4)
	e._lane_engaged = true
	_step(e)
	eq(e.lane_i, 2, "it goes by the bend")
	check(e.velocity.x > 0.1, "and forward")
	root.free()
