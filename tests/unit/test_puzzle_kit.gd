extends TestCase
## Step 132: the puzzle kit (GDD 14 Puzzles): valves, bloom plates, rot bulbs and vine walls,
## and that a solved piece stays solved through a save round-trip.

var _roots: Array[Node] = []


func _tree_root() -> Node:
	var n := Node3D.new()
	TestCase.tree.root.add_child(n)
	_roots.append(n)
	return n


## No after-each hook: every test ends with this so nothing leaks into later tests (players group).
func _done() -> void:
	for n in _roots:
		n.free()
	_roots.clear()


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


func _gate(root: Node, open := false) -> PuzzleGate:
	var g := PuzzleGate.new()
	root.add_child(g)
	if open:
		g.open_now()
	return g


func test_valve_turn_switches_its_hazards_and_gates() -> void:
	var root := _tree_root()
	var pool := FloorHazard.make(FloorHazard.Kind.TOXIC, Vector3(5, 0, 0))
	pool.tag = &"pool_a"
	var other := FloorHazard.make(FloorHazard.Kind.TOXIC, Vector3(9, 0, 0))
	other.tag = &"pool_b"
	root.add_child(pool)
	root.add_child(other)
	var opens := _gate(root)
	var closes := _gate(root, true)
	var v := Valve.new()
	v.hazard_tags = [&"pool_a"]
	v.opens = [opens]
	v.closes = [closes]
	root.add_child(v)
	var pc := _player()
	root.add_child(pc)
	pc.global_position = v.global_position
	v.interact(pc)
	check(v.turning and not v.is_turned, "a turn takes time")
	v.advance(Tuning.VALVE_TURN_SECONDS * 0.5, pc)
	check(pool.active, "half a turn drains nothing")
	v.advance(Tuning.VALVE_TURN_SECONDS, pc)
	check(v.is_turned, "turned")
	check(not pool.active, "its pool is drained")
	check(other.active, "other tags are untouched")
	check(opens.is_open, "its gate opens")
	check(not closes.is_open, "its other gate closes")
	eq(v.prompt(), "", "nothing more to do")
	_done()


func test_valve_turn_stops_when_you_walk_away() -> void:
	var root := _tree_root()
	var v := Valve.new()
	root.add_child(v)
	var pc := _player()
	root.add_child(pc)
	v.interact(pc)
	pc.global_position = Vector3(40, 0, 0)
	v.advance(0.1, pc)
	check(not v.turning and not v.is_turned, "leaving cancels the turn")
	_done()


func test_valve_group_progress() -> void:
	var root := _tree_root()
	var vs: Array = []
	for i in 4:
		var v := Valve.new()
		v.group = &"arena"
		root.add_child(v)
		vs.append(v)
	var other := Valve.new()
	other.group = &"elsewhere"
	root.add_child(other)
	var tree := root.get_tree()
	eq(Valve.progress(tree, &"arena"), Vector2i(0, 4))
	vs[0].finish_turn()
	vs[2].finish_turn()
	eq(Valve.progress(tree, &"arena"), Vector2i(2, 4), "counts only its group")
	_done()


func test_plates_open_the_gate_when_all_are_stepped_in_time() -> void:
	var root := _tree_root()
	var g := _gate(root)
	var bp := BloomPlates.new()
	bp.plate_points = [Vector3(0, 0, 0), Vector3(4, 0, 0), Vector3(8, 0, 0)]
	bp.opens = [g]
	root.add_child(bp)
	near(bp.time_limit(), 10.0, 0.001, "10 s on Normal")
	bp.press(0)
	bp.advance(4.0)
	bp.press(1)
	check(not g.is_open, "two of three is not enough")
	bp.advance(3.0)
	bp.press(2)
	check(bp.is_solved and g.is_open, "all three in time opens the gate")
	_done()


func test_plates_time_out_and_reset() -> void:
	var root := _tree_root()
	var g := _gate(root)
	var bp := BloomPlates.new()
	bp.plate_points = [Vector3(0, 0, 0), Vector3(4, 0, 0)]
	bp.opens = [g]
	root.add_child(bp)
	bp.press(0)
	bp.advance(bp.time_limit() + 0.1)
	check(not bp.running and not bp.pressed[0], "time ran out: the plates pop back up")
	eq(bp.resets, 1)
	bp.press(1)
	check(not g.is_open, "an old press does not count after a reset")
	bp.press(0)
	check(g.is_open, "a fresh run still solves it")
	_done()


func test_harder_modes_give_less_time() -> void:
	var bp := BloomPlates.new()
	eq(Tuning.BLOOM_PLATE_SECONDS.size(), Enums.Mode.size(), "one time per mode")
	bp.mode = Enums.Mode.NIGHTMARE
	check(bp.time_limit() < 10.0, "tighter on Nightmare")
	bp.free()
	_done()


func test_bulb_burst_rots_only_its_adjacent_wall() -> void:
	var root := _tree_root()
	var bulb := RotBulb.new()
	root.add_child(bulb)
	var near_wall := VineWall.new()
	near_wall.position = Vector3(Tuning.ROT_BULB_REACH - 0.5, 0, 0)
	var far_wall := VineWall.new()
	far_wall.position = Vector3(Tuning.ROT_BULB_REACH + 3.0, 0, 0)
	root.add_child(near_wall)
	root.add_child(far_wall)
	bulb.strike()
	eq(bulb.state, RotBulb.State.FUSE, "a blow lights the fuse")
	check(not near_wall.rotting, "the wall waits for the burst")
	bulb.advance(Tuning.ROT_BULB_FUSE + 0.01, [])
	check(near_wall.rotting, "the adjacent wall rots")
	check(not far_wall.rotting, "a wall out of reach does not")
	near_wall.advance(Tuning.VINE_DECAY_SECONDS + 0.1)
	check(near_wall.is_rotted, "and decays away")
	_done()


func test_bulb_burst_warns_then_hurts_only_those_in_the_ring() -> void:
	var root := _tree_root()
	var bulb := RotBulb.new()
	root.add_child(bulb)
	var inside := _player()
	var outside := _player()
	root.add_child(inside)
	root.add_child(outside)
	outside.global_position = Vector3(Tuning.ROT_BULB_BURST_RADIUS + 3.0, 0, 0)
	var hp0: float = inside.hp
	bulb.strike()
	bulb.advance(Tuning.ROT_BULB_FUSE * 0.5, [inside, outside])
	eq(inside.hp, hp0, "no damage during the fuse")
	bulb.advance(Tuning.ROT_BULB_FUSE, [inside, outside])
	check(inside.hp < hp0, "standing in the burst hurts")
	eq(outside.hp, outside.max_hp, "standing outside does not")
	bulb.advance(Tuning.ROT_BULB_REGROW + 0.1)
	eq(bulb.state, RotBulb.State.READY, "the bulb regrows")
	_done()


func test_solved_pieces_survive_save_and_load() -> void:
	var root := _tree_root()
	var p := PlayerProgress.new()
	var kv := PuzzleSave.key(&"blightroot", &"valve1")
	var kw := PuzzleSave.key(&"blightroot", &"wall1")
	var kp := PuzzleSave.key(&"blightroot", &"plates1")
	var v := Valve.new()
	v.save_key = kv
	v.store = p.puzzles_solved
	root.add_child(v)
	v.finish_turn()
	var w := VineWall.new()
	w.save_key = kw
	w.store = p.puzzles_solved
	root.add_child(w)
	w.rot()
	w.advance(Tuning.VINE_DECAY_SECONDS + 0.1)
	var unsaved := Valve.new()   # an empty save_id never persists
	unsaved.store = p.puzzles_solved
	root.add_child(unsaved)
	unsaved.finish_turn()
	eq(p.puzzles_solved.size(), 2, "only keyed pieces are stored")
	var p2 := SaveService.from_dict(JSON.parse_string(JSON.stringify(SaveService.to_dict(p))))
	check(p2.puzzles_solved.has(kv) and p2.puzzles_solved.has(kw), "the save keeps them")
	# A rebuilt dungeon: pieces restore silently to their end state.
	var root2 := _tree_root()
	var pool := FloorHazard.make(FloorHazard.Kind.TOXIC, Vector3(5, 0, 0))
	pool.tag = &"pool"
	root2.add_child(pool)
	var gate := _gate(root2)
	var v2 := Valve.new()
	v2.save_key = kv
	v2.store = p2.puzzles_solved
	v2.hazard_tags = [&"pool"]
	v2.opens = [gate]
	root2.add_child(v2)
	var w2 := VineWall.new()
	w2.save_key = kw
	w2.store = p2.puzzles_solved
	root2.add_child(w2)
	var bp := BloomPlates.new()
	bp.plate_points = [Vector3.ZERO]
	bp.save_key = kp
	bp.store = p2.puzzles_solved
	bp.opens = [gate]
	root2.add_child(bp)
	v2.apply_solved()
	w2.apply_solved()
	bp.apply_solved()
	check(v2.is_turned and not pool.active and gate.is_open, "the valve is still turned")
	check(w2.is_rotted, "the wall is still gone")
	check(not bp.is_solved, "an unsolved group stays unsolved")
	p2.puzzles_solved[kp] = true
	bp.apply_solved()
	check(bp.is_solved, "a solved plate group stays solved")
	_done()


func test_old_saves_load_without_the_field() -> void:
	var d := SaveService.to_dict(PlayerProgress.new())
	d.erase("puzzles_solved")
	eq(SaveService.from_dict(d).puzzles_solved.size(), 0, "read with a default")
	_done()
