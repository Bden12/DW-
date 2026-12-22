extends TestCase
## The Lantern Deep, look slice (step 402, GDD 20).


func test_light_circles() -> void:
	var l := DeepLight.new()
	check(l.light_at(Vector3.ZERO) < 0.0, "no lamp: all Hush")
	var a := l.add_lamp(null, 9.0, 1.0, Vector3.ZERO)
	near(l.light_at(Vector3(4, 50, 0)), 5.0, 0.001, "measured in plan, height ignored")
	near(l.light_at(Vector3(0, 0, 12)), -3.0, 0.001, "outside is negative")
	var b := l.add_lamp(null, 4.0, 0.0, Vector3(20, 0, 0))
	check(l.light_at(Vector3(20, 0, 0)) < 0.0, "an unlit lamp keeps nobody safe")
	b.power = 1.0
	near(l.light_at(Vector3(20, 0, 0)), 4.0, 0.001, "the nearest circle counts")
	l.remove_lamp(a)
	eq(l.lamps.size(), 1, "the right lamp was removed")
	check(l.light_at(Vector3.ZERO) < 0.0, "and its circle went with it")
	l.free()


func test_kit_pieces_exist_within_budget() -> void:
	for id in DeepKit.PIECES:
		check(DeepKit.has(id), "piece %s is built" % id)
		check(DeepKit.triangles(id) < 9000, "%s: %d triangles" % [id, DeepKit.triangles(id)])
	for p in DeepSegment.PIECES:
		check(StringName(p[0]) in DeepKit.PIECES, "the segment uses a known piece: %s" % p[0])


func test_segment_road_is_clear() -> void:
	var s := DeepSegment.new()
	s.layout = TileLayout.new(DeepSegment.MAP, DeepSegment.ORIGIN, 0.0)
	s.rock = DeepRock.new(s.layout)
	s._build_road()
	var m := 2.0        # it starts with its back to the way in
	while m < s.road.get_baked_length():
		var p := s.road.sample_baked(m)
		check(s.rock.edge_distance(p.x, p.z) < -1.8, "the beetle fits %d m along" % int(m))
		m += 1.0
	s.free()


func test_beetle_halts_then_arrives() -> void:
	var g := Glimmerwick.new()
	var road := Curve3D.new()
	road.add_point(Vector3.ZERO)
	road.add_point(Vector3(0, 0, -6))
	g.road = road
	g.halts = [3.0]
	var seen := []
	g.halted.connect(func(i: int) -> void: seen.append(i))
	g.arrived.connect(func() -> void: seen.append("end"))
	(Engine.get_main_loop() as SceneTree).root.add_child(g)
	g.go()
	for i in 600:
		g._physics_process(1.0 / 60.0)
	eq(g.state, Glimmerwick.State.HALT, "it waits at the stop")
	near(g.along, 3.0, 0.01, "right at the mark")
	g.go()
	for i in 600:
		g._physics_process(1.0 / 60.0)
	eq(seen, [0, "end"], "one halt, then the end of the road")
	g.free()
