extends TestCase
## Step 74 (batch C): the Siltmaw's tunnelling heave (every 2nd special: a red lane through you,
## the ground along it heaves at the end, it surfaces at the far end).

const FAR := Vector3(-950, 0, 950)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _enemy(kind: String, at: Vector3, target: Combatant) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 5, Enums.Variant.NORMAL, 11)
	_root().add_child(e)
	e.global_position = at
	e.target = target
	return e


func _telegraphs() -> Array:
	return _root().get_children().filter(func(n): return n is AttackTelegraph)


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.free()
	for t in _telegraphs():
		t.free()


func _run(e: Enemy, done: Callable, steps: int = 120, dt: float = 0.05) -> void:
	for i in steps:
		if done.call():
			return
		e._physics_process(dt)


func _begin(s: Enemy) -> void:
	s._set_buried(true)
	s._special_cd = 0.0
	s._start_special()


func test_second_special_is_the_heave() -> void:
	var pc := _player(FAR)
	var s := _enemy("Siltmaw", FAR + Vector3(-3, 0, 0), pc)
	var before := _telegraphs()
	_begin(s)
	var first: Array = _telegraphs().filter(func(t): return not (t in before))
	eq(first.size(), 1)
	eq(first[0].shape, AttackTelegraph.Shape.CIRCLE, "the first special is the surfacing circle")
	_run(s, func(): return not s.buried)
	var before2 := _telegraphs()
	s._set_buried(true)
	s._state = Enemy.State.MOVE
	s._special_cd = 0.0
	s._start_special()
	var lanes: Array = _telegraphs().filter(func(t): return not (t in before2))
	eq(lanes.size(), 1, "then a red lane")
	eq(lanes[0].shape, AttackTelegraph.Shape.LINE)
	check(lanes[0].duration >= float(s.profile.tell), "its tell is at least the surfacing's")
	check(s.buried, "still under the ground while the lane fills")
	_free([s, pc])


func test_heave_hits_the_lane_and_opens_it_up() -> void:
	var pc := _player(FAR)
	var s := _enemy("Siltmaw", FAR + Vector3(-3, 0, 0), pc)
	s._surface_turn = 1   # the next special is the heave
	var hp := pc.hp
	var h0 := Enemy.heaves
	_begin(s)
	_run(s, func(): return not s.buried)
	eq(Enemy.heaves, h0 + 1, "the ground heaves")
	check(pc.hp < hp, "you stayed in the lane: hurt")
	eq(s._state, Enemy.State.EMERGE, "it climbs out: the punish window")
	check(s.global_position.distance_to(FAR) > 1.0, "surfacing past you, at the far end of the lane")
	_free([s, pc])


func test_heave_misses_a_sidestep() -> void:
	var pc := _player(FAR + Vector3(0, 0, 0))
	var s := _enemy("Siltmaw", FAR + Vector3(-3, 0, 0), pc)
	s._surface_turn = 1
	var hp := pc.hp
	_begin(s)
	pc.global_position = FAR + Vector3(0, 0, 4.0)   # stepped out of the lane
	_run(s, func(): return not s.buried)
	check(pc.hp >= hp, "out of the lane: untouched")
	_free([s, pc])
