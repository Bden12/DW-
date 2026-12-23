extends TestCase
## Step 441 (GDD 20): the Drowned Gate, the dungeon at the bottom of the chart: its map, its doors, its lamps and the flame you carry to them.

const DT := 1.0 / 60.0

var _stage: Node3D


func _root() -> Node:
	if not is_instance_valid(_stage):
		_stage = Node3D.new()
		(Engine.get_main_loop() as SceneTree).root.add_child(_stage)
	return _stage


func _end() -> void:
	_stage.free()


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.set_physics_process(false)
	pc.global_position = at
	pc.max_hp = 1000.0
	pc.hp = 1000.0
	return pc


func _light() -> DeepLight:
	var l := DeepLight.new()
	_root().add_child(l)
	return l


func _seg() -> DeepSegment:
	var seg := DeepSegment.new()
	seg.prepare(DeepMap.gate())
	return seg


## Floor cells you can walk to from the way in. `shut`: map marks you can't cross.
func _walk(seg: DeepSegment, shut: String) -> Dictionary:
	var from := seg.layout.cell_of(seg.place(seg.map.arrive))
	var got := {from: true}
	var ring := [from]
	while not ring.is_empty():
		var c: Vector2i = ring.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := c + d
			if not got.has(n) and seg.layout.is_floor(n.x, n.y) and not shut.contains(seg.layout.at(n.x, n.y)):
				got[n] = true
				ring.append(n)
	return got


func _cell(seg: DeepSegment, v: Vector2) -> Vector2i:
	return seg.layout.cell_of(seg.place(v))


func test_the_map_holds_together() -> void:
	var seg := _seg()
	for r: String in seg.map.rows:
		eq(r.length(), (seg.map.rows[0] as String).length(), "even rows")
	var before := _walk(seg, "Gc")
	for l: Vector2 in seg.map.gate.lamps:
		check(before.has(_cell(seg, l)), "the lamp at %s can be reached with the doors shut" % l)
	check(not before.has(_cell(seg, seg.map.hall)), "the hall can't")
	for c: Vector2 in seg.map.chests:
		check(not before.has(_cell(seg, c)), "the cache at %s is behind rock" % c)
	var seams := _walk(seg, "G")
	for c: Vector2 in seg.map.chests:
		check(seams.has(_cell(seg, c)), "and opens with its seam")
	check(_walk(seg, "c").has(_cell(seg, seg.map.hall)), "the doors are the way to the hall")
	eq(seg.map.chests.size(), 3)
	seg.free()


func test_nothing_stands_on_anything() -> void:
	var seg := _seg()
	eq(seg.hazards.size(), 8)
	var clear := func(what: String, at: Vector3, room: float) -> void:
		check(seg.rock.edge_distance(at.x, at.z) < -room, "%s at %s stands clear of the rock (%.1f)" % [what, at, seg.rock.edge_distance(at.x, at.z)])
	for l: Vector2 in seg.map.gate.lamps:
		clear.call("lamp", seg.place(l), 1.0)
		for h in seg.hazards:
			check(h.at.distance_to(seg.place(l)) > 5.0, "a lamp is a safe place to stand: %s" % h.what)
	for h in seg.hazards:
		clear.call(h.what, h.at, 0.3)
		check(seg.road.get_closest_point(h.at).distance_to(h.at) > 8.0, "the beetle's road is quiet")
	for i in seg.road.get_baked_length():
		var at := seg.road.sample_baked(i)
		clear.call("the beetle", at, 1.0)
	var gate := seg.place(seg.map.gate.at)
	check(seg.road.get_closest_point(gate).distance_to(gate) < 0.6, "the road goes through the middle of the doors")
	check(seg.road.sample_baked(seg.road.get_closest_offset(seg.place(seg.map.stops[1]))).z - gate.z > 5.0, "and the beetle halts short of them")
	seg.free()


func test_a_flame_burns_down_feeds_and_goes_out() -> void:
	var light := _light()
	var pc := _player(Vector3.ZERO)
	var f := DeepFlame.new()
	f.who = pc
	f.light = light
	_root().add_child(f)
	f.set_physics_process(false)
	f.set_process(false)
	var heard := []
	f.low.connect(func(): heard.append("low"))
	f.went_out.connect(func(): heard.append("out"))
	near(f.circle.radius, Tuning.DEEP_GATE.most, 0.01)
	check(light.light_at(pc.global_position) > 2.0, "it holds the dark off you")
	for i in 60 * 3:
		f._physics_process(DT)
	near(f.left, Tuning.DEEP_GATE.flame - 3.0, 0.05)
	check(f.circle.radius < Tuning.DEEP_GATE.most and f.circle.radius > Tuning.DEEP_GATE.least, "and draws in")
	pc.hp -= 100.0
	f._physics_process(DT)
	near(f.left, Tuning.DEEP_GATE.flame - 3.0 - Tuning.DEEP_GATE.blow, 0.1)
	var lamp := light.add_lamp(null, 6.0, 1.0, Vector3(3, 0, 0))
	for i in 90:
		f._physics_process(DT)
	near(f.left, Tuning.DEEP_GATE.flame, 0.01)
	light.remove_lamp(lamp)
	eq(heard, [])
	for i in 60 * (int(Tuning.DEEP_GATE.flame) + 1):
		if not f.is_queued_for_deletion():
			f._physics_process(DT)
	eq(heard, ["low", "out"])
	_end()


func test_a_gate_lamp_wants_a_flame() -> void:
	var light := _light()
	var pc := _player(Vector3(2, 0, 0))
	var l := GateLamp.new()
	l.light = light
	var have := [false]
	l.has_flame = func() -> bool: return have[0]
	_root().add_child(l)
	l.interact(pc)
	check(not l.lit and not l.needs_button(), "nothing to light it with")
	have[0] = true
	check(l.needs_button() and l.prompt() == "light the gate lamp", "now it asks")
	l.interact(pc)
	check(l.lit and not l.enabled, "it burns for good")
	l.circle.power = 1.0
	near(light.light_at(l.global_position), Tuning.DEEP_GATE.lamp, 0.01)
	_end()


func test_the_doors_open_like_wings() -> void:
	var g := DrownedGate.new()
	g.deep_light = _light()
	_root().add_child(g)
	for i in 3:
		g.light(true)
	eq(g.lit, 3)
	near(g.deep_light.light_at(g.global_position), Tuning.DEEP_GATE.doors, 0.01)
	g.light(true)
	eq(g.lit, 3, "no fourth lamp")
	var heard := [0]
	g.opened.connect(func(): heard[0] += 1)
	check(not g.is_open, "shut until told")
	g.open(true)
	g.open(true)
	eq([g.is_open, heard[0]], [true, 1])
	check(g.leaves[0].rotation.y > 1.0 and g.leaves[1].rotation.y < -1.0, "both leaves swing away from you")
	var lock: Vector3 = g.lock.position
	check(lock.z < -3.0 and lock.x < -2.0, "and the lock rides on the left one, out of the road (%s)" % lock)
	_end()


## The run to the flooded lamp is longer than a flame lasts, unless you light the waylamps on the way.
func test_the_flame_is_a_choice() -> void:
	var seg := _seg()
	var m := seg.map
	for l: Vector2 in [m.gate.lamps[1], m.gate.lamps[2]]:
		var lamps: Array = m.pieces.filter(func(p: Array) -> bool: return p[0] == "crook_lamp").map(func(p: Array) -> Vector2: return Vector2(p[1], p[2]))
		check(lamps.any(func(w: Vector2) -> bool: return seg.place(w).distance_to(seg.place(l)) < 18.0), "a waylamp stands on the way to %s" % l)
	var steps := {_cell(seg, m.stops[1]): 0}
	var ring: Array = steps.keys()
	while not ring.is_empty():
		var c: Vector2i = ring.pop_front()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not steps.has(c + d) and seg.layout.is_floor(c.x + d.x, c.y + d.y) and not "Gc".contains(seg.layout.at(c.x + d.x, c.y + d.y)):
				steps[c + d] = steps[c] + 1
				ring.append(c + d)
	var run: float = (steps[_cell(seg, m.gate.lamps[1])] * TileLayout.CELL - Tuning.DEEP_GATE.lamp) / PlayerController.BASE_MOVE_SPEED
	check(run > Tuning.DEEP_GATE.flame, "%.1f s in the dark, straight there" % run)
	seg.free()
