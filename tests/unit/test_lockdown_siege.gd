extends TestCase
## Step 230 (PLAN-region3 row R3-10): the Lockdown Siege, region 3's Gate Siege: 7 waves (8 on Hard) over 4 lanes
## in the doors' yard, drop pods that land walkers mid-lane from wave 4, a security fence per lane that holds
## walkers without hurting them, and the Door Core (sweeper beams, Reboot pulse, relay coil).


func _field(mode: Enums.Mode = Enums.Mode.NORMAL) -> AetherworksField:
	var f := AetherworksField.new()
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
	e.setup(kind, 30, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
	e.can_leash = false
	root.add_child(e)
	e.global_position = at
	return e


func test_the_yard_has_four_lanes_the_stone_and_a_locked_door() -> void:
	var f := _field()
	var s := f.siege
	eq(s.lanes.size(), 4, "four lanes")
	eq(s.maws.size(), 4, "four maws")
	check(s.plinths.size() >= 5, "plinths beside the lanes (%d)" % s.plinths.size())
	var lens: Array = s.lanes.map(func(l): return l.length)
	var shortest: float = lens.min()
	eq(lens.find(shortest), 3, "lane 4 is the rush lane")
	for l in s.lanes:
		var end: Vector3 = l.points[l.points.size() - 1]
		check(Vector2(end.x - s.heart.x, end.z - s.heart.z).length() < 0.1, "lane %d ends at the stone" % l.id)
		for p in l.points:
			check(f.contains(p), "lane point inside the field")
			check(AetherworksField.ARENA.has_point(f.layout.cell_of(p)) or f.layout.at(f.layout.cell_of(p).x, f.layout.cell_of(p).y) != "#",
				"lane point on open ground")
	eq(s.heart, f.waystone.position, "the Crucible's stone is the Wardheart")
	check(f.gate_door.lock_text != "", "the blast doors start shut")
	s.apply_won()
	eq(f.gate_door.lock_text, "", "winning opens them")
	eq(s.flag, &"siege_aetherworks", "its own save flag")
	_free(f)


func test_seven_waves_eight_on_hard_with_pods_from_wave_four() -> void:
	var f := _field()
	var s := f.siege
	eq(s.total_waves(), 7, "seven on Normal")
	eq(s.wave_entries(1).size(), 1, "wave 1 teaches one lane")
	var h := _field(Enums.Mode.HARD)
	eq(h.siege.total_waves(), 8, "eight on Hard")
	var total := 0
	for i in s.waves.size():
		for e in s.waves[i]:
			total += int(e.count)
			if e.get("pod", false):
				check(i >= 3, "pods start on wave 4 (wave %d)" % (i + 1))
	check(total >= 79, "about 20%% a wave more than the Blight Siege's 66 (%d)" % total)
	eq(s.sap, 0, "no sap before it wakes")
	s.start()
	eq(s.sap, AetherworksField.SIEGE_START_SAP, "its starting sap")
	var d := RegionDef.aetherworks()
	eq(d.siege.lanes, 4, "the slot says four lanes")
	eq(d.siege.heart, &"doorcore", "the Door Core")
	check(d.siege.fences, "fences are on")
	check(s.core() and s.heart_name() == "THE DOOR CORE", "the heart is the Door Core")
	_free(f)
	_free(h)


func test_a_pod_is_marked_then_lands_walkers_on_its_lane() -> void:
	var f := _field()
	var s := f.siege
	s.start()
	s.wave = 3
	s.state = GateSiege.State.BREATHER
	s._launch(4)
	eq(s._drops.size(), 1, "wave 4 has one pod")
	check(s._emerging(), "the wave is not over while a pod is still to land")
	var d: Dictionary = s._drops[0]
	var l: SiegeLane = s.lanes[d.lane]
	near(Vector2(d.at.x - l.points[0].x, d.at.z - l.points[0].z).length(), l.length * GateSiege.POD_AT, l.length * 0.4, "mid-lane")
	s._tick_drops(d.t - GateSiege.POD_WARN - 0.1)
	check(not s._drops[0].warned, "no warning yet")
	s._tick_drops(0.2)
	check(s._drops[0].warned and is_instance_valid(s._drops[0].ring), "the landing is marked 1.5 s ahead")
	s._tick_drops(5.0)
	check(s._drops.is_empty(), "it landed")
	eq(s.pods_landed, 1, "counted")
	_free(f)


func test_a_fence_holds_walkers_for_five_seconds_and_recharges() -> void:
	var f := _field()
	var s := f.siege
	s.start()
	eq(s.fences.size(), 4, "a fence per lane")
	eq(s.switches.size(), 4, "and a switch")
	var fence: LaneFence = s.fences[0]
	var root := _root()
	s.state = GateSiege.State.WAVE
	var before := s.lanes[0].point_at(s.lanes[0].length * GateSiege.FENCE_AT - 2.5)
	var w := _walker(root, "Splicerling", before)
	w.lane = s.lanes[0]
	s.walkers = [w]
	s._tick_walkers()
	eq(w.lane_hold, 0.0, "a ready fence holds nobody")
	check(fence.raise(), "the switch raises it")
	check(not fence.raise(), "not while it is up")
	s._tick_walkers()
	check(w.lane_hold > 0.0, "the walker in front of it is held")
	eq(s.fence_holds, 1, "counted")
	var behind := _walker(root, "Splicerling", s.lanes[0].point_at(s.lanes[0].length * GateSiege.FENCE_AT + 4.0))
	behind.lane = s.lanes[0]
	s.walkers = [behind]
	s._tick_walkers()
	eq(behind.lane_hold, 0.0, "one past it is not")
	var other := _walker(root, "Splicerling", s.lanes[1].point_at(s.lanes[1].length * GateSiege.FENCE_AT - 2.0))
	other.lane = s.lanes[1]
	s.walkers = [other]
	s._tick_walkers()
	eq(other.lane_hold, 0.0, "another lane's walker is not")
	fence._process(LaneFence.HOLD_TIME + 0.1)
	eq(fence.state, LaneFence.State.RECHARGE, "it drops after 5 s")
	check(not fence.raise(), "and cannot be raised while it recharges")
	fence._process(LaneFence.RECHARGE_TIME + 0.1)
	check(fence.ready_to_raise(), "ready again after 12 s")
	check(fence.raise(), "raised again")
	s._clear_walkers()
	check(fence.ready_to_raise(), "a new siege resets it")
	root.free()
	_free(f)


func test_a_raised_fence_blocks_the_player_but_not_when_down() -> void:
	var f := _field()
	var s := f.siege
	var fence: LaneFence = s.fences[0]
	eq(fence._body.collision_layer, 0, "down: nothing to hit")
	fence.raise()
	eq(fence._body.collision_layer, 1, "up: a wall for the player")
	fence.reset()
	eq(fence._body.collision_layer, 0, "reset: down")
	_free(f)


func _core(root: Node3D) -> RotHeart:
	var h := RotHeart.new()
	h.core = true
	h.setup(Vector3.ZERO, 30, Enums.Mode.NORMAL, 5)
	root.add_child(h)
	return h


func test_the_door_core_sweeps_and_a_broken_coil_stops_the_reboot() -> void:
	var f := _field()
	var s := f.siege
	s.start()
	s._start_heart()
	check(s.rot_heart.core and s.rot_heart.kind == RotHeart.CORE_NAME, "the siege raises the Door Core")
	_free(f)
	var root := _root()
	var h := _core(root)
	check(h._moves().has("sweep"), "phase 1 sweeps")
	check(not h._moves().has("reboot"), "no reboot in phase 1")
	h.phase = 2
	check(h._moves().has("reboot"), "reboot from phase 2")
	# A wreck in range stands up when the pulse lands, one outside the pulse does not.
	var wreck := RobotWreck.new()
	wreck.kind = "Sentry"
	wreck.level = 30
	root.add_child(wreck)
	wreck.global_position = h.global_position + Vector3(4, 0, 0)
	var far := RobotWreck.new()
	far.kind = "Sentry"
	far.level = 30
	root.add_child(far)
	far.global_position = h.global_position + Vector3(RotHeart.REBOOT_RADIUS + 5.0, 0, 0)
	h._reboot()
	check(h._coil != null and h._coil_t > 0.0, "a relay coil grows")
	h._reboot_lands()
	eq(h.reboots_landed, 1, "it landed")
	eq(h.wrecks_rebooted, 1, "the near wreck stood up")
	check(wreck.rebooted and not far.rebooted, "the far one did not")
	# Breaking the coil first opens the core for 3 s and cancels the pulse.
	h.stage = RotHeart.Stage.GUARDED
	h._reboot()
	var coil := h._coil
	coil.receive({"damage": coil.max_hp * 5.0, "crit": false, "blocked": false}, null)
	h._tick_reboot(0.1)
	eq(h.coils_broken, 1, "the coil broke")
	eq(h.stage, RotHeart.Stage.OPEN, "the core is stunned open")
	near(h._timer, RotHeart.COIL_STUN, 0.01, "for 3 s")
	eq(h.reboots_landed, 1, "no second pulse")
	root.free()


func test_wards_can_be_built_again_after_a_lost_try() -> void:
	var f := _field()
	var s := f.siege
	s.start()
	eq(s.build_ward(0, &"spark"), "", "built before")
	check(s.ward_at(0) != null, "a ward stands")
	s._lose()
	eq(s.state, GateSiege.State.LOST, "lost")
	eq(s.ward_count(), 0, "the wards crumbled")
	s.start()
	eq(s.sap, AetherworksField.SIEGE_START_SAP, "sap back")
	eq(s.build_ward(0, &"spark"), "", "built again after the retry")
	check(s.ward_at(0) != null, "a ward stands again")
	_free(f)


func test_siege_waves_have_only_walkers() -> void:
	for w in AetherworksField.SIEGE_WAVES:
		for entry in w:
			check(EnemyProfiles.of(entry.kind).pattern != "post", "%s walks down a lane" % entry.kind)


func test_every_lane_spawn_point_is_on_open_floor() -> void:
	var f := _field()
	var s := f.siege
	for i in s.lanes.size():
		var l: SiegeLane = s.lanes[i]
		for at in [s.maws[i], l.point_at(l.length * s.POD_AT)]:
			var p: Vector3 = s.floor_point(at)
			var c: Vector2i = s.layout.cell_of(p)
			check(s.layout.is_floor(c.x, c.y), "lane %d point is on a floor cell" % i)
			var ctr: Vector3 = s.layout.center_v(c)
			check(absf(p.x - ctr.x) <= 2.0 + 0.001 and absf(p.z - ctr.z) <= 2.0 + 0.001, "lane %d point is off the cell edge" % i)
	_free(f)


## Step 424: a strong build took all three phases in one opening and never met the Reboot.
func test_the_door_core_cannot_be_burst_past_a_phase() -> void:
	var f := _field()
	var root := _root()
	var h := _core(root)
	h.siege = f.siege
	var big := {"damage": h.max_hp * 5.0, "crit": false, "blocked": false}
	h.stage = RotHeart.Stage.OPEN
	h.receive(big, null)
	eq(h.phase, 1, "held in phase 1 until it has swept")
	near(h.hp, h.max_hp * 0.66 + 1.0, 1.0, "just above the next phase")
	eq(h.stage, RotHeart.Stage.GUARDED, "it slams shut")
	for sac in h.sacs.duplicate():
		sac.receive({"damage": sac.max_hp * 5.0, "crit": false, "blocked": false}, null)
	eq(h.stage, RotHeart.Stage.GUARDED, "and stays shut while it owes its move")
	h._attack()
	eq(int(h.moves_thrown.get("sweep", 0)), 1, "the sweep comes at once")
	h._tick_lock()
	eq(h.stage, RotHeart.Stage.OPEN, "with no sac left, that lays it bare")
	h.receive({"damage": h.max_hp * 0.05, "crit": false, "blocked": false}, null)
	eq(h.phase, 2, "then phase 2")
	h.receive(big, null)
	eq(h.phase, 2, "held in phase 2 until its Reboot is met")
	h._attack()
	check(h._coil != null, "the Reboot comes at once")
	h.receive(big, null)
	check(not h.is_dead() and h.phase == 2, "still held while the pulse fills")
	h._coil.receive({"damage": h._coil.max_hp * 5.0, "crit": false, "blocked": false}, null)
	h._tick_reboot(0.1)
	h._tick_lock()
	eq(h.stage, RotHeart.Stage.OPEN, "breaking the coil opens it")
	h.receive(big, null)
	# Step 574: each of the three phases owes its own move now, so its last stand waits for the Rot Tide.
	check(not h.is_dead() and h.phase == 3, "held in phase 3 for its Tide")
	h._attack()
	h.receive(big, null)
	check(h.is_dead(), "and it can be finished")
	root.free()
	_free(f)


## Step 574 gave the other two hearts the phase hold too (test_step574): it belongs to a siege, so one on its own has none.
func test_a_heart_without_a_siege_has_no_phase_hold() -> void:
	var h := RotHeart.new()
	h.setup(Vector3.ZERO, 5, Enums.Mode.NORMAL, 5)
	eq(h.hp_floor(), 0.0, "nothing to hold for")
	h.free()
