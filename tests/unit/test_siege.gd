extends TestCase
## Step 8: the Gate Siege core (GDD 19): lanes in Saltmere's map, lane walkers, the Wardheart, sap,
## waves, the shut door and the save flag.


func _field(mode: Enums.Mode = Enums.Mode.NORMAL) -> SaltmereFlats:
	var f := SaltmereFlats.new()
	f.forced_waysides = [""]   # not what these tests are about, and a third of the time a field takes to build
	f.mode = mode
	f.rng.seed = 7
	f.build()
	return f


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


func _free(f: FieldArea) -> void:
	for e in f.pack_enemies:
		e.free()
	f.free()


func test_the_map_has_three_lanes_from_maws_to_the_wardheart() -> void:
	var f := _field()
	var s := f.siege
	eq(s.lanes.size(), 3, "three lanes")
	eq(s.maws.size(), 3, "three maws")
	check(s.plinths.size() >= 4, "plinths stand beside the lanes")
	for l in s.lanes:
		check(l.length > 40.0 and l.length < 130.0, "lane %d is a real route (%.0f m)" % [l.id, l.length])
		var end := l.points[l.points.size() - 1]
		check(Vector2(end.x - s.heart.x, end.z - s.heart.z).length() < 0.1, "lane %d ends at the Wardheart" % l.id)
		check(l.points.size() > 8, "lane %d follows its cells (%d points)" % [l.id, l.points.size()])
		for p in l.points:
			check(f.contains(p), "lane point inside the field")
	# The first wave uses one lane only.
	eq(s.wave_entries(1).size(), 1, "wave 1 teaches one lane")
	var wave2 := {}
	for e in s.wave_entries(2):
		wave2[e.lane] = true
	eq(wave2.size(), 2, "wave 2 combines two")
	_free(f)


func test_waves_by_mode() -> void:
	var n := _field()
	eq(n.siege.total_waves(), 5, "five waves on Normal")
	var h := _field(Enums.Mode.HARD)
	eq(h.siege.total_waves(), 6, "six on Hard")
	check(h.siege.wave_entries(6)[0].count > h.siege.wave_entries(5)[0].count, "Hard's extra wave is heavier")
	_free(n)
	_free(h)


func test_the_door_is_shut_until_the_siege_is_won() -> void:
	var f := _field()
	var pc := _player()
	var told := []
	pc.notify.connect(func(t): told.append(t))
	var used := []
	f.gate_door.used.connect(func(_p): used.append(1))
	check(f.gate_door.lock_text != "", "the door starts shut")
	f.gate_door.interact(pc)
	eq(used.size(), 0, "a shut door does not ask")
	eq(told.size(), 1, "it says why")
	f.siege.apply_won()
	eq(f.gate_door.lock_text, "", "winning opens it")
	f.gate_door.interact(pc)
	eq(used.size(), 1, "an open door asks as before")
	pc.free()
	_free(f)


func test_touching_the_waystone_wakes_the_rotbloom_not_attunes() -> void:
	var f := _field()
	var pc := _player()
	var s := f.siege
	eq(s.state, GateSiege.State.DORMANT, "dormant at first")
	f.waystone.interact(pc)
	eq(s.state, GateSiege.State.BREATHER, "touching it starts the build breather")
	check(not pc.progress.quests_done.has(SaltmereFlats.WAYSTONE_ID), "it does not attune yet")
	check(s.timer > 7.0, "the first breather is about 10 s (%.1f)" % s.timer)
	eq(s.sap, GateSiege.START_SAP, "starting sap")
	pc.free()
	_free(f)


func test_a_walker_follows_its_lane_and_leaks_into_the_wardheart() -> void:
	var f := _field()
	var s := f.siege
	s.start()
	var lane := s.lanes[0]
	var e := SliceContent.make_enemy("Gristlehop")
	e.setup("Gristlehop", 1, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
	e.can_leash = false
	e.lane = lane
	e.lane_i = lane.points.size() - 1
	e.lane_leak = s._on_leak
	s.add_child(e)
	WorldPos.place(e, Vector3(s.heart.x, 0.1, s.heart.z + 2.0))
	s.state = GateSiege.State.WAVE
	var before := s.heart_hp
	s._on_leak(e)
	check(s.heart_hp < before, "a leak hurts the Wardheart")
	check(before - s.heart_hp >= 5.0 and before - s.heart_hp <= 15.0, "by 5-15%% (%.0f)" % (before - s.heart_hp))
	eq(s.leaks, 1, "counted")
	# A lost Wardheart: the siege is lost and can start again at once.
	var lost := []
	s.lost.connect(func(): lost.append(1))
	s.heart_hp = 1.0
	s._on_leak(e)
	eq(s.state, GateSiege.State.LOST, "the Wardheart shattered")
	eq(lost.size(), 1, "lost signalled")
	var pc := _player()
	s.touch(pc)
	eq(s.state, GateSiege.State.BREATHER, "touching the stone tries again at once")
	eq(s.heart_hp, GateSiege.HEART_MAX, "with a whole Wardheart")
	pc.free()
	e.free()
	_free(f)


func test_lane_walkers_walk_the_lane_and_ignore_a_player_off_it() -> void:
	var lane := SiegeLane.new()
	lane.points = [Vector3(0, 0, 0), Vector3(10, 0, 0), Vector3(20, 0, 0)]
	var e := SliceContent.make_enemy("Gristlehop")
	e.setup("Gristlehop", 1, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
	e.lane = lane
	e.lane_i = 1
	var pc := _player()
	var root := Node3D.new()
	Engine.get_main_loop().root.add_child(root)
	root.add_child(e)
	root.add_child(pc)
	e.global_position = Vector3(0, 0.1, 0)
	pc.global_position = Vector3(0, 0.1, 30)
	var to := pc.global_position - e.global_position
	check(e._lane_step(to, to.length(), 0.1), "it keeps to the lane")
	check(e.velocity.x > 0.5, "and sets off along it (%.1f)" % e.velocity.x)
	check(not e._lane_engaged, "a far player does not draw it off")
	# Hit it with you nearby: it turns on you; walk away and it rejoins.
	pc.global_position = Vector3(0, 0.1, 6)
	to = pc.global_position - e.global_position
	e.receive({"damage": 1, "crit": false, "blocked": false}, pc)
	check(not e._lane_step(to, to.length(), 0.1), "once you hit it it fights")
	check(e._lane_engaged, "engaged")
	pc.global_position = Vector3(0, 0.1, 30)
	to = pc.global_position - e.global_position
	check(e._lane_step(to, to.length(), 0.1), "far away, it goes back to the lane")
	check(not e._lane_engaged, "no longer engaged")
	# Standing in its way, unhit, draws it too.
	pc.global_position = e.global_position + Vector3(1.5, 0, 0)
	to = pc.global_position - e.global_position
	check(not e._lane_step(to, to.length(), 0.1), "standing in its path draws it")
	root.free()


func _lane_rig() -> Array:   # [root, walker (at the maw end, heading +x), player (6 m off)]
	var lane := SiegeLane.new()
	lane.points = [Vector3(0, 0, 0), Vector3(10, 0, 0), Vector3(20, 0, 0)]
	var e := SliceContent.make_enemy("Gristlehop")
	e.setup("Gristlehop", 1, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
	e.lane = lane
	e.lane_i = 1
	var pc := _player()
	var root := Node3D.new()
	Engine.get_main_loop().root.add_child(root)
	root.add_child(e)
	root.add_child(pc)
	e.global_position = Vector3(0, 0.1, 0)
	pc.global_position = Vector3(0, 0.1, 6)
	return [root, e, pc]


func _lane_tick(e: Enemy, pc: PlayerController, seconds: float) -> void:
	for i in roundi(seconds / 0.1):
		var to := pc.global_position - e.global_position
		e._lane_step(to, to.length(), 0.1)


func test_wards_and_statuses_never_pull_a_walker_off_its_lane() -> void:
	var rig := _lane_rig()
	var e: Enemy = rig[1]
	var pc: PlayerController = rig[2]
	for r in [{"ward": true}, {"dot": true}, {"hazard": true}]:
		var hit: Dictionary = {"damage": 1, "crit": false, "blocked": false}
		hit.merge(r)
		e.receive(hit, null)
		_lane_tick(e, pc, 0.1)
		check(not e._lane_engaged, "%s leaves it walking" % r.keys()[0])
	e.receive({"damage": 1, "crit": false, "blocked": false}, pc)
	_lane_tick(e, pc, 0.1)
	check(e._lane_engaged, "your own blow draws it")
	_lane_tick(e, pc, 1.5)
	e.receive({"damage": 1, "crit": false, "blocked": false, "ward": true}, null)   # a ward's hit does not renew the fight
	_lane_tick(e, pc, 0.7)
	check(not e._lane_engaged, "left alone 2 s it goes back to its lane, wards or no")
	rig[0].free()


func test_a_walker_that_gets_no_closer_steps_round_and_takes_up_its_lane() -> void:
	var rig := _lane_rig()
	var e: Enemy = rig[1]
	var pc: PlayerController = rig[2]
	pc.global_position = Vector3(0, 0.1, 40)
	_lane_tick(e, pc, 1.9)   # it stays where it is: something holds it
	check(absf(e.velocity.z) < 0.1 and e.velocity.x > 0.5, "still pushing on")
	_lane_tick(e, pc, 0.4)
	check(absf(e.velocity.z) > 0.5 and absf(e.velocity.x) < 0.1, "after 2 s it steps sideways")
	var first := signf(e.velocity.z)
	_lane_tick(e, pc, LANE_RECOVER)
	eq(e.lane_i, 2, "stuck twice on the way to a point, it goes on to the next")
	check(signf(e.velocity.z) != first, "and tries the other side")
	e.lane_hold = 100.0
	e._lane_still = 1.9
	_lane_tick(e, pc, 3.0)
	eq(e._lane_still, 0.0, "a fence's hold is not being stuck")
	eq(e.lane_i, 2, "and nothing carries it past")
	rig[0].free()


const LANE_RECOVER := 2.8   # the sidestep, then 2 s more without progress


func test_the_save_flag_old_saves_count_as_won() -> void:
	var old := SaveService.from_dict({"form": "cindrel"})
	check(old.quests_done.has(GateSiege.FLAG), "a save from before the siege counts as won")
	var fresh := PlayerProgress.new()
	var d := SaveService.to_dict(fresh)
	eq(d.siege_aware, 1, "new saves say they know the siege")
	var back := SaveService.from_dict(d)
	check(not back.quests_done.has(GateSiege.FLAG), "a new save has not won it")
	fresh.quests_done[GateSiege.FLAG] = true
	check(SaveService.from_dict(SaveService.to_dict(fresh)).quests_done.has(GateSiege.FLAG), "a win is kept")
