extends TestCase
## B5 (playtest 1): every Rotbloom Heart attack, driven end to end the way a live siege drives it:
## `_attack()` picks the move, a red tell goes down, the tell fills (its own _process), lands, and the
## blow hurts what stands in it. Each move is forced by its place in the heart's move list.


func _root() -> Node3D:
	var r := Node3D.new()
	Engine.get_main_loop().root.add_child(r)
	return r


func _player(root: Node3D, at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	root.add_child(pc)
	pc.global_position = at
	return pc


func _heart(root: Node3D, mode: Enums.Mode = Enums.Mode.NORMAL, phase := 1) -> RotHeart:
	var h := RotHeart.new()
	h.setup(Vector3.ZERO, 3, mode, 5)
	root.add_child(h)
	h.stage = RotHeart.Stage.GUARDED
	h.phase = phase
	return h


## Fills every red tell under `root` until it lands. Returns how many there were.
func _land_tells(root: Node3D) -> int:
	var n := 0
	for c in root.get_children():
		if c is AttackTelegraph:
			n += 1
			c._process(c.duration + 0.1)
	return n


## Forces the move called `name` and returns the tells it put down.
func _force(h: RotHeart, name: String) -> void:
	var moves := h._moves()
	h._move = moves.find(name)
	check(h._move >= 0, "%s is in the move list" % name)
	h._gap = 0.0
	h._attack()


func test_spore_burst_has_a_red_tell_then_hurts_a_player_standing_in_it() -> void:
	var root := _root()
	var h := _heart(root)
	var pc := _player(root, Vector3(8, 0, 0))
	var before := pc.hp
	_force(h, "burst")
	var t0 := 0
	for c in root.get_children():
		if c is AttackTelegraph:
			t0 += 1
	check(t0 >= 1, "a red circle first")
	eq(pc.hp, before, "no damage during the tell")
	_land_tells(root)
	check(pc.hp < before, "the burst hurts (%.1f -> %.1f)" % [before, pc.hp])
	root.free()


func test_spore_burst_misses_a_player_who_stepped_out() -> void:
	var root := _root()
	var h := _heart(root)
	var pc := _player(root, Vector3(8, 0, 0))
	_force(h, "burst")
	pc.global_position = Vector3(8, 0, 20)   # out of reach of the circle, still inside REACH
	var before := pc.hp
	_land_tells(root)
	eq(pc.hp, before, "stepping out of the circle is safe")
	root.free()


func test_hard_ring_has_a_tell_and_hurts_what_stands_near_the_heart() -> void:
	var root := _root()
	var h := _heart(root, Enums.Mode.HARD)
	var pc := _player(root, Vector3(4, 0, 0))
	var before := pc.hp
	_force(h, "ring")
	check(_land_tells(root) >= 1, "a red ring first")
	check(pc.hp < before, "the ring hurts what is close (%.1f -> %.1f)" % [before, pc.hp])
	root.free()


func test_taproot_line_hurts_a_player_standing_on_it_and_roots_the_heart() -> void:
	var root := _root()
	var h := _heart(root)
	var pc := _player(root, Vector3(6, 0, 0))
	var before := pc.hp
	_force(h, "taproot")
	check(_land_tells(root) >= 1, "a red line first")
	check(pc.hp < before, "the root hurts what stands on it (%.1f -> %.1f)" % [before, pc.hp])
	eq(h.stage, RotHeart.Stage.OPEN, "and it is rooted: the opening")
	root.free()


func test_a_nearby_player_is_never_ignored_by_a_standing_heart() -> void:
	# Over a full cycle of its moves in phase 1, a player at 8 m is hit at least once.
	var root := _root()
	var h := _heart(root)
	var pc := _player(root, Vector3(8, 0, 0))
	var before := pc.hp
	for i in 6:
		h.stage = RotHeart.Stage.GUARDED
		h._gap = 0.0
		h._attack()
		_land_tells(root)
	check(pc.hp < before, "it does damage within a cycle")
	root.free()


func test_a_burst_is_lobbed_at_a_player_far_from_the_heart() -> void:
	var root := _root()
	var h := _heart(root)
	var pc := _player(root, Vector3(60, 0, 0))   # holding the Wardheart, well out of REACH
	var before := pc.hp
	_force(h, "burst")
	eq(int(h.moves_thrown.get("burst", 0)), 1, "it threw a burst, not a root at the lanes")
	_land_tells(root)
	check(pc.hp < before, "it hurts a player standing where the circle was drawn")
	root.free()
