extends TestCase
## Step 10 polish: wards reach the Rotbloom heart and its sacs (GDD 19), at a fraction of the damage,
## and never root, chill or shock a boss.


func _root() -> Node3D:
	var r := Node3D.new()
	Engine.get_main_loop().root.add_child(r)
	return r


func _heart(root: Node3D) -> RotHeart:
	var h := RotHeart.new()
	h.setup(Vector3.ZERO, 3, Enums.Mode.NORMAL, 5)
	root.add_child(h)
	h.stage = RotHeart.Stage.GUARDED
	return h


func _ward(root: Node3D, id: StringName, at: Vector3) -> Ward:
	var w := Ward.new()
	w.id = id
	w.tier = 1
	w.position = at
	root.add_child(w)
	return w


func test_a_ward_reaches_the_edge_of_the_heart_not_its_middle() -> void:
	var root := _root()
	var h := _heart(root)
	var w := _ward(root, &"sentinel", Vector3(w_dist_just_out(w_reach(root)), 0, 0))
	var near := w.in_reach([h])
	check(near.size() == 1, "the heart's edge is within reach")
	root.free()


func w_reach(root: Node3D) -> float:
	var probe := _ward(root, &"sentinel", Vector3(500, 0, 500))
	var r := probe.reach()
	probe.free()
	return r


func w_dist_just_out(r: float) -> float:
	return r + 1.0   # centre is out of reach, the 1.9-radius body's edge is not


func test_a_rising_heart_cannot_be_hit() -> void:
	var root := _root()
	var h := _heart(root)
	h.stage = RotHeart.Stage.RISING
	var w := _ward(root, &"sentinel", Vector3(1, 0, 0))
	eq(w.in_reach([h]).size(), 0, "not while it is still coming up")
	root.free()


func test_ward_hits_are_a_fraction_of_the_hearts_health() -> void:
	var root := _root()
	var h := _heart(root)
	var w := _ward(root, &"sentinel", Vector3(2, 0, 0))
	var before := h.hp
	w._hit(h, 0.05)
	var lost := before - h.hp
	check(lost > 0.0, "it hurts")
	check(lost < h.max_hp * 0.01, "but not by 5%% of the whole pool (%.0f of %.0f)" % [lost, h.max_hp])
	root.free()


func test_crowd_control_skips_bosses() -> void:
	var root := _root()
	var h := _heart(root)
	var w := _ward(root, &"frost", Vector3(2, 0, 0))
	w._status(h, Enums.Status.CHILL)
	w._status(h, Enums.Status.BIND, false)
	check(not h.statuses.has(Enums.Status.CHILL) and not h.statuses.rooted(), "no chill or root on the heart")
	root.free()


func test_the_siege_hands_the_heart_and_sacs_to_the_wards() -> void:
	var f := SaltmereFlats.new()
	f.mode = Enums.Mode.NORMAL
	f.rng.seed = 7
	f.build()
	var s := f.siege
	s.start()
	s.add_sap(200)
	s.build_ward(0, &"sentinel")
	s.wave = s.total_waves()
	s.state = GateSiege.State.WAVE
	s._wave_done()
	check(s.rot_heart != null, "the heart is up")
	s.rot_heart.stage = RotHeart.Stage.GUARDED
	var seen := []
	var ward := s.ward_at(0)
	ward.global_position = s.rot_heart.global_position + Vector3(3, 0, 0)
	seen = ward.in_reach([s.rot_heart] + s.rot_heart.sacs)
	check(seen.size() >= 1, "wards can reach the heart's side")
	for e in f.pack_enemies:
		e.free()
	f.free()

