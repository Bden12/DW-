extends TestCase
## Step 130 (PLAN-region2 row 130): the Blight Siege, region 2's Gate Siege (GDD 09, 19): 4 lanes, the
## flooding lane, the burrowing column, Sporewings that fly over roots, Leechlings that latch onto wards,
## and the Blightheart's Leech Tether. Region 1's siege keeps its own tests.


func _field(mode: Enums.Mode = Enums.Mode.NORMAL) -> GloamfenField:
	var f := GloamfenField.new()
	f.forced_waysides = [""]   # not what these tests are about, and a third of the time a field takes to build
	f.mode = mode
	f.rng.seed = 7
	f.build()
	return f


func _free(f: FieldArea) -> void:
	for e in f.pack_enemies:
		if is_instance_valid(e):
			e.free()
	f.free()


func _root() -> Node3D:
	var r := Node3D.new()
	Engine.get_main_loop().root.add_child(r)
	return r


func _walker(root: Node3D, kind: String, at: Vector3) -> Enemy:
	var e := SliceContent.make_enemy(kind)
	e.setup(kind, 16, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
	e.can_leash = false
	root.add_child(e)
	e.global_position = at
	return e


func _live(mode: Enums.Mode = Enums.Mode.NORMAL) -> Array:
	var f := _field(mode)
	var s := f.siege
	s.start()
	return [f, s]


func test_the_arena_has_four_lanes_one_of_them_short() -> void:
	var f := _field()
	var s := f.siege
	eq(s.lanes.size(), 4, "four lanes")
	eq(s.maws.size(), 4, "four maws")
	check(s.plinths.size() >= 5, "plinths beside the lanes")
	var lens: Array = s.lanes.map(func(l): return l.length)
	var shortest: float = lens.min()
	check(shortest < 30.0, "the rush lane is short (%.0f m)" % shortest)
	eq(lens.find(shortest), 3, "lane 4 is the rush lane")
	for i in 3:
		check(lens[i] > 30.0, "lane %d is a real route (%.0f m)" % [i + 1, lens[i]])
	for l in s.lanes:
		var end: Vector3 = l.points[l.points.size() - 1]
		check(Vector2(end.x - s.heart.x, end.z - s.heart.z).length() < 0.1, "lane %d ends at the Wardheart" % l.id)
		for p in l.points:
			check(f.contains(p), "lane point inside the field")
	_free(f)


func test_waves_sap_and_the_shut_gate() -> void:
	var f := _field()
	var s := f.siege
	eq(s.total_waves(), 6, "six waves on Normal")
	eq(s.wave_entries(1).size(), 1, "wave 1 teaches one lane")
	var h := _field(Enums.Mode.HARD)
	eq(h.siege.total_waves(), 7, "seven on Hard")
	var walkers := 0
	for w in s.waves:
		for e in w:
			walkers += int(e.count)
	check(walkers >= 43, "about 20%% more walkers than Saltmere's 36 (%d)" % walkers)
	s.start()
	eq(s.sap, GloamfenField.SIEGE_START_SAP, "+10% starting sap")
	check(f.gate_door.lock_text != "", "the Hollow's gate starts shut")
	s.apply_won()
	eq(f.gate_door.lock_text, "", "winning opens it")
	eq(s.flag, &"siege_gloamfen", "its own save flag")
	check(s.blight() and s.heart_name() == "THE BLIGHTHEART", "the Blightheart")
	_free(f)
	_free(h)


func test_the_region_slot_matches_the_field() -> void:
	var d := RegionDef.gloamfen()
	eq(d.siege.lanes, 4, "four lanes")
	eq(d.siege.heart, &"blightheart", "its heart")
	check(d.siege.flood, "the flood is on")
	eq(RegionDef.saltmere().siege.lanes, 3, "region 1 is unchanged")
	check(not RegionDef.saltmere().siege.has("flood"), "no flood in region 1")


func test_no_flood_before_wave_3_then_one_lane_floods_each_wave() -> void:
	var ls := _live()
	var f: GloamfenField = ls[0]
	var s: GateSiege = ls[1]
	eq(s.flooded_lane(), -1, "no flood at first")
	s.wave = 1
	s.state = GateSiege.State.WAVE
	s._wave_done()
	eq(s._flood_lane, -1, "wave 2 is not marked")
	s.wave = 2
	s.state = GateSiege.State.WAVE
	s._wave_done()
	check(s._flood_lane >= 0, "wave 3's lane is marked at the breather")
	check(not s._flood_marks.is_empty(), "the marked stretch shows")
	check(s.next_wave_text().contains("FLOODS"), "the HUD says which lane floods")
	var marked := s._flood_lane
	s._launch(3)
	eq(s.flooded_lane(), marked, "it floods when the wave comes")
	check(s._flood_pools.size() >= (3 if marked == 3 else 4), "toxic pools along the lane (%d; lane 4 is the short one)" % s._flood_pools.size())
	for h in s._flood_pools:
		eq(h.kind, FloorHazard.Kind.TOXIC, "a toxic pool")
	check(s._flood_marks.is_empty(), "the marks give way to the pools")
	# The next breather: the flood sinks and another lane is marked.
	s.walkers.clear()
	s._wave_done()
	eq(s.flooded_lane(), -1, "the flood drains")
	check(s._flood_lane != marked, "a different lane is marked next")
	_free(f)


func test_a_venom_walker_leaks_half_again() -> void:
	var ls := _live()
	var f: GloamfenField = ls[0]
	var s: GateSiege = ls[1]
	var root := _root()
	s.state = GateSiege.State.WAVE
	var plain := _walker(root, "Gristlehop", Vector3.ZERO)
	plain.lane = s.lanes[0]
	var before := s.heart_hp
	s._on_leak(plain)
	var base := before - s.heart_hp
	var venom := _walker(root, "Gristlehop", Vector3.ZERO)
	venom.lane = s.lanes[0]
	venom.set_meta(&"venom", true)
	before = s.heart_hp
	s._on_leak(venom)
	near(before - s.heart_hp, base * GateSiege.VENOM_LEAK, 0.01, "venom leaks 50% more")
	root.free()
	_free(f)


func test_walkers_wading_the_flood_turn_venom() -> void:
	var ls := _live()
	var f: GloamfenField = ls[0]
	var s: GateSiege = ls[1]
	var root := _root()
	s.wave = 2
	s.state = GateSiege.State.WAVE
	s._wave_done()
	s._launch(3)
	var i := s._flood_lane
	var wade := _walker(root, "Gristlehop", s.flood_points(i)[1])
	wade.lane = s.lanes[i]
	var dry := _walker(root, "Gristlehop", s.lanes[i].point_at(1.0))
	dry.lane = s.lanes[i]
	var other := _walker(root, "Gristlehop", s.flood_points(i)[1])
	other.lane = s.lanes[(i + 1) % 4]
	s.walkers = [wade, dry, other]
	s._tick_walkers()
	check(wade.has_meta(&"venom"), "the walker in the flood is Venom")
	check(not dry.has_meta(&"venom"), "one before it is not")
	check(not other.has_meta(&"venom"), "nor one on another lane")
	root.free()
	_free(f)


func test_a_burrowing_column_surfaces_halfway_with_ripples_first() -> void:
	var ls := _live()
	var f: GloamfenField = ls[0]
	var s: GateSiege = ls[1]
	s.wave = 3
	s.state = GateSiege.State.BREATHER
	s._launch(4)
	var sunk := s._burrows.size()
	eq(sunk, 2, "the Bogmarshal and its column sank")
	check(s._emerging(), "the wave is not over while a column is under the mud")
	var b: Dictionary = s._burrows[0]
	var l: SiegeLane = s.lanes[b.lane]
	near(l.length * GateSiege.BURROW_AT, Vector2(b.at.x - l.points[0].x, b.at.z - l.points[0].z).length(), l.length * 0.45,
		"it comes up on its lane")
	s._tick_burrows(b.t - GateSiege.RIPPLE_WARN - 0.1)
	check(not s._burrows[0].warned, "no ripples yet")
	s._tick_burrows(0.2)
	check(s._burrows[0].warned and is_instance_valid(s._burrows[0].ring), "ripples show 1.5 s ahead")
	s._tick_burrows(20.0)
	check(s._burrows.is_empty(), "both columns surfaced")
	_free(f)


func test_a_sporewing_flies_over_thorn_snares_and_sentinels() -> void:
	var root := _root()
	var wing := _walker(root, "Sporewing", Vector3(0.5, 0, 0))
	check(wing.flies(), "a Sporewing flies")
	var toad := _walker(root, "Gristlehop", Vector3(0.5, 0, 1.0))
	check(not toad.flies(), "a Gristlehop walks")
	for id in [&"thorn", &"sentinel"]:
		var w := Ward.new()
		w.id = id
		root.add_child(w)
		w.set_level(1)
		w.tick(0.1, [wing])
		check(not wing.statuses.has(Enums.Status.BIND), "%s cannot root a flyer" % id)
		eq(w.pulses, 0, "%s does not even pulse for it" % id)
		w.tick(0.1, [toad])
		check(toad.statuses.has(Enums.Status.BIND), "%s roots the walker" % id)
		w.free()
	var frost := Ward.new()
	frost.id = &"frost"
	root.add_child(frost)
	frost.tick(0.1, [wing])
	check(wing.statuses.has(Enums.Status.CHILL), "a Frost Spire still chills the air")
	root.free()


func test_leechlings_leave_their_lane_for_a_ward_and_choke_it() -> void:
	var root := _root()
	var f := GloamfenField.new()   # in the tree: global positions and latching need it
	f.rng.seed = 7
	root.add_child(f)
	var s := f.siege
	s.start()
	s.sap = 100
	eq(s.build_ward(0, &"frost"), "", "a ward")
	var w := s.ward_at(0)
	var leech := _walker(root, "Leechling", w.global_position + Vector3(2.0, 0, 0))
	leech.lane = s.lanes[0]
	var far := _walker(root, "Leechling", w.global_position + Vector3(40.0, 0, 0))
	far.lane = s.lanes[0]
	s.walkers = [leech, far]
	s._tick_walkers()
	check(leech.lane == null and leech.latch_goal == w, "the leech goes for the ward")
	check(far.lane != null, "one far away keeps walking")
	check(Latch.valid_host(w), "a ward is a latch host")
	check(leech._attach(w), "it clamps on")
	check(Latch.count(w) == 1, "one leech seated")
	w.latch_drain(1.0, leech)
	check(w.is_choked(), "a drain tick chokes the ward")
	root.free()


func test_the_blightheart_has_venom_sacs_and_a_leech_tether() -> void:
	var ls := _live()
	var f: GloamfenField = ls[0]
	var s: GateSiege = ls[1]
	s.sap = 100
	s.build_ward(0, &"frost")
	s.wave = s.total_waves()
	s.state = GateSiege.State.WAVE
	s._wave_done()
	var h := s.rot_heart
	eq(h.kind, RotHeart.BLIGHT_NAME, "the Blightheart")
	check(h.sacs.all(func(c): return c.venom), "venom sacs")
	h.stage = RotHeart.Stage.GUARDED
	h.phase = 1
	check(not h._moves().has("tether"), "no tether in phase 1")
	h.phase = 2
	check(h._moves().has("tether"), "the tether from phase 2")
	check(h._leech_tether(s.plinths[0]), "it tethers the ward")
	check(s.ward_at(0).is_choked(), "the ward stops at once")
	eq(h._tethers.size(), 1, "one line")
	var knot: RotSac = h._tethers[0].knot
	check(knot.is_in_group("enemies"), "the knot can be hit")
	# Cutting it frees the ward and opens the heart.
	knot.receive({"damage": knot.max_hp * 2.0, "crit": false, "blocked": false}, null)
	if is_instance_valid(knot):
		knot.free()   # its queue_free has run by the next frame, as in the game
	h._tick_tethers(0.1)
	eq(h.tethers_cut, 1, "cut")
	check(not s.ward_at(0).is_choked(), "the ward is free again")
	eq(h.stage, RotHeart.Stage.OPEN, "the heart is stunned open")
	near(h._timer, RotHeart.TETHER_STUN, 0.01, "for 3 s")
	# Left alone, the ward is drained for good measure.
	h.stage = RotHeart.Stage.GUARDED
	check(h._leech_tether(s.plinths[0]), "again")
	h._tick_tethers(RotHeart.TETHER_TIME + 0.1)
	eq(h.tethers_drained, 1, "drained")
	check(s.ward_at(0).choked > RotHeart.TETHER_CHOKE - 1.0, "the ward stays choked a long while")
	check(h._tethers.is_empty(), "the line is gone")
	_free(f)


func test_a_tether_with_no_ward_falls_back_to_a_taproot() -> void:
	var ls := _live()
	var f: GloamfenField = ls[0]
	var s: GateSiege = ls[1]
	s.wave = s.total_waves()
	s.state = GateSiege.State.WAVE
	s._wave_done()
	var h := s.rot_heart
	check(not h._leech_tether(s.heart), "nothing to drain")
	_free(f)
