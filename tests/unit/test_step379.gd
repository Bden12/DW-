extends TestCase
## Step 379: the Skyreach Isles' four field gates can't be jumped round or over; their wards go when they open.

const GATES := {&"moon": SkyreachField.VEIL_CELLS[&"moon"], &"star": SkyreachField.VEIL_CELLS[&"star"],
	&"trial": SkyreachField.GATE_CELLS, &"glass": SkyreachField.GLASS_CELLS}


func _field() -> SkyreachField:
	var f := SkyreachField.new()
	TestCase.tree.root.add_child(f)
	return f


func _mid(f: SkyreachField, cells: Array) -> Vector3:
	return (f.layout.center_v(cells[0]) + f.layout.center_v(cells[-1])) * 0.5


## Whether the ward's own collider holds this world point.
func _held(w: Node3D, at: Vector3) -> bool:
	var cs := w.find_children("*", "CollisionShape3D", true, false)[0] as CollisionShape3D
	var p := cs.global_transform.affine_inverse() * at
	var h: Vector3 = (cs.shape as BoxShape3D).size * 0.5
	return absf(p.x) <= h.x and absf(p.y) <= h.y and absf(p.z) <= h.z


func test_every_shut_gate_is_walled_past_a_jump_to_each_side_and_over_the_top() -> void:
	var f := _field()
	var arc := MoveFeel.jump_arc(PlayerController.BASE_MOVE_SPEED * 1.6)
	check(SkyreachField.WARD_HALF * 2.0 > arc.reach * 1.5, "out and back is longer than a fast build's jump (%.1f m)" % arc.reach)
	check(SkyreachField.GATE_H > 1.2 + arc.apex + 0.5, "the gate itself stands over a jump from the rail")
	for key in GATES:
		var mid := _mid(f, GATES[key])
		check(f._wards.has(key), "%s has a ward" % key)
		for z in range(-14, 15, 2):
			for y in [-2.0, 0.5, 3.0, 6.0, StarHazard.UPDRAFT_RISE + 5.0]:
				check(_held(f._wards[key], mid + Vector3(0, y, z)), "%s is shut at %s m aside, %s m up" % [key, z, y])
	f.free()


func test_wards_stand_only_over_open_sky() -> void:
	var f := _field()
	for key in GATES:
		var mid := _mid(f, GATES[key])
		for z in range(-15, 16):
			if absf(z) < 2.6:
				continue
			for x in [-0.3, 0.3]:
				var c := f.layout.cell_of(mid + Vector3(x, 0, z))
				eq(f.layout.at(c.x, c.y), "v", "%s ward at %s m aside" % [key, z])
	f.free()


func test_wards_go_when_the_gates_open_and_stay_gone_in_a_save() -> void:
	var f := _field()
	var p := PlayerProgress.new()
	f.bind_progress(p)
	eq(f._wards.size(), 4, "a new save has all four")
	for k in f.veils:
		f.veils[k].sun_hit(ShadowVeil.FADE_TIME + 0.1)
	f.glass.sun_hit(Tuning.LENS_BURN_TIME + 0.1)
	f._open_trial_gate()
	eq(f._wards.size(), 0, "all opened")
	eq(f._shut.size(), 0, "every bridge walks")
	f.free()
	p.quests_done[SkyreachField.TRIAL_FLAG] = true
	var g := _field()
	g.bind_progress(p)
	eq(g._wards.size(), 0, "a loaded save keeps them open")
	eq(g._shut.size(), 0, "every bridge walks after loading")
	g.free()


func test_no_tree_stands_in_a_hook_line_on_any_trip() -> void:
	for i in ([0, 1, 6, 8] if not sweeping() else range(12)):   # an ordinary run: the four that failed once
		var f := SkyreachField.new()
		f.rng.seed = 5000 + i * 77   # 5000, 5077, 5462 and 5616 blocked the trial's third anchor before
		TestCase.tree.root.add_child(f)
		for cs in f.find_children("*", "CollisionShape3D", true, false):
			if cs.shape is CylinderShape3D and cs.shape.height == 3.0 and is_equal_approx(cs.shape.radius, 0.3):
				check(f._hook_line_dist(cs.global_position) >= SkyreachField.HOOK_CLEAR, "seed %d: a tree at %s" % [5000 + i * 77, cs.global_position])
		f.free()
