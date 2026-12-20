extends TestCase
## People (step 301): the skinned NPCs and their animator (PersonModel, PersonMoves).


func _person(id: StringName) -> PersonModel:
	var m := PersonModel.make(id)
	Engine.get_main_loop().root.add_child(m)
	m.set_process(false)
	m._idle_left = 1e9
	return m


func test_everyone_is_one_skinned_mesh_inside_budget() -> void:
	for id in ModelLibrary.NPC_IDS:
		var m := _person(id)
		var meshes := m.find_children("*", "MeshInstance3D", true, false)
		eq(meshes.size(), 1, "%s is one mesh (one draw)" % id)
		var mesh: Mesh = (meshes[0] as MeshInstance3D).mesh
		var tris := 0
		for s in mesh.get_surface_count():
			tris += mesh.surface_get_array_index_len(s) / 3
		check(tris > 6000 and tris < 22000, "%s has %d triangles" % [id, tris])
		check(PersonMoves.PEOPLE.has(id), "%s has its own ways of standing" % id)
		m.free()


func test_every_move_named_exists() -> void:
	for id: StringName in PersonMoves.PEOPLE:
		var who: Dictionary = PersonMoves.PEOPLE[id]
		for mv: String in who.idles + [who.hello, "cheer"]:
			var got := PersonMoves.move(mv)
			check(not got.is_empty(), "%s's move %s exists" % [id, mv])
			if got.is_empty():
				continue
			var last := 0.0
			for k: Array in got[1]:
				check(k[0] > last and k[0] <= 1.0, "%s: keys in order" % mv)
				last = k[0]
				for ch: String in k[1]:
					check(PersonMoves.HANG.has(ch), "%s: channel %s is known" % [mv, ch])
			eq(last, 1.0, "%s comes back to the stand" % mv)


func test_feet_stay_planted_and_hands_arrive() -> void:
	var m := _person(&"scout")
	var foot := m.skel.find_bone("FootR")
	var at := m.skel.get_bone_global_pose(foot).origin
	var moved := 0.0
	var top := -1.0
	m.trigger("greet")
	for i in 600:
		m._pose_body(1.0 / 60.0)
		moved = maxf(moved, m.skel.get_bone_global_pose(foot).origin.distance_to(at))
		top = maxf(top, m.skel.get_bone_global_pose(m.skel.find_bone("HandL")).origin.y)
	check(moved < 0.01, "the standing foot does not slide (%.4f m)" % moved)
	check(top > 1.3, "the greeting raises a hand (%.2f m)" % top)
	m.free()


func test_turns_by_stepping_to_face_a_player_behind() -> void:
	var m := _person(&"traveler")
	var p := Node3D.new()
	Engine.get_main_loop().root.add_child(p)
	p.global_position = Vector3(0.4, 0, 3)
	m._scan = 1e9
	m._seen = p
	var steps := [0]
	m.stepped.connect(func(_at, _v): steps[0] += 1)
	for i in 240:
		m._pose_body(1.0 / 60.0)
	check(absf(wrapf(m._yaw - PI, -PI, PI)) < 0.5, "faces the player (yaw %.2f)" % m._yaw)
	check(steps[0] >= 2, "with steps (%d)" % steps[0])
	var k := _person(&"keeper_forge")
	k.max_turn = 0.9
	k._scan = 1e9
	k._seen = p
	for i in 240:
		k._pose_body(1.0 / 60.0)
	check(absf(k._yaw) > 0.5 and absf(k._yaw) < 1.0, "a keeper only turns so far (yaw %.2f)" % k._yaw)
	k.free()
	p.free()
	m.free()


func test_blinks() -> void:
	var m := _person(&"keeper_modes")
	var lid := m.skel.find_bone("LidR")
	var low := 1.0
	for i in 480:
		m._pose_body(1.0 / 60.0)
		low = minf(low, m.skel.get_bone_pose_rotation(lid).get_euler().x)
	check(low < -0.7, "the lids close now and then (%.2f)" % low)
	m.free()


func test_the_caged_scout_and_the_trader_are_there() -> void:
	var c := ScoutCage.new()
	Engine.get_main_loop().root.add_child(c)
	check(c.prisoner is PersonModel, "someone is in the cage")
	c.free()
	var t := EventProp.new()
	t.style = "trader"
	Engine.get_main_loop().root.add_child(t)
	check(t.trader is PersonModel, "someone stands at the cart")
	t.free()
