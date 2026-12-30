extends TestCase
## Step 10: what a won siege pays (rot caches, sapstones) and replays (GDD 19).


func _field() -> SaltmereFlats:
	var f := SaltmereFlats.new()
	f.forced_waysides = [""]   # not what these tests are about, and a third of the time a field takes to build
	f.mode = Enums.Mode.NORMAL
	f.rng.seed = 7
	f.build()
	return f


func _free(f: FieldArea) -> void:
	for e in f.pack_enemies:
		e.free()
	f.free()


func test_a_win_grows_a_cache_at_each_maw_richer_where_the_lane_held() -> void:
	var f := _field()
	var s := f.siege
	s.start()
	s.lane_leaks[1] = 2   # lane 2 leaked
	s.sap = 100
	var grown := []
	s.cache_spawned.connect(func(c): grown.append(c))
	s._win()
	eq(s.caches.size(), 3, "a cache at each maw")
	eq(grown.size(), 3, "announced")
	check(s.caches[0].clean and not s.caches[1].clean and s.caches[2].clean, "clean where the lane never leaked")
	for i in 3:
		check(s.caches[i].position.distance_to(s.maws[i]) < 5.0, "cache %d stands at its maw" % i)
	eq(s.reward.clean, [true, false, true], "the reward records it")
	check(s.reward.first, "the first win")
	eq(s.reward.stones, Sapstones.from_sap(100), "leftover sap became stones (100 sap)")
	check(s.gate_open, "the gate stays open")
	_free(f)


func test_the_first_win_always_gives_a_stone_and_a_replay_gives_more() -> void:
	var f := _field()
	var s := f.siege
	s.start()
	s.sap = 0
	s._win()
	eq(s.reward.stones, [1, 0, 0], "an empty purse still gives one Rough on the first win")
	s.wins_before = 2
	s.start_replay()
	s.sap = 0
	s._win()
	check(not s.reward.first, "a replay")
	eq(s.reward.stones[0], 2, "a replay pays its number in Rough stones at least")
	s.wins_before = 9
	s.start_replay()
	s.sap = 0
	s._win()
	eq(s.reward.stones[0], GateSiege.MAX_REPLAY_WAVES, "capped")
	_free(f)


func test_replays_are_harder_each_time() -> void:
	var f := _field()
	var s := f.siege
	eq(s.total_waves(), 5, "5 waves the first time")
	eq(s.elite_odds(), 0.0, "no elites")
	s.wins_before = 1
	eq(s.total_waves(), 6, "one more wave on the first replay")
	near(s.elite_odds(), 0.1, 0.001, "10% elites")
	s.wins_before = 3
	eq(s.total_waves(), 8, "three more")
	s.wins_before = 20
	eq(s.total_waves(), 8, "capped at three more")
	near(s.elite_odds(), 0.5, 0.001, "elite odds are capped at 50%")
	check(s.wave_entries(8)[0].count > s.wave_entries(5)[0].count, "later extra waves are heavier")
	check(s.wave_entries(7)[0].count > s.wave_entries(6)[0].count, "and each is heavier than the last")
	var h := _field()
	h.mode = Enums.Mode.HARD
	h.siege.mode = Enums.Mode.HARD
	h.siege.wins_before = 1
	eq(h.siege.total_waves(), 7, "Hard's wave and a replay's add up")
	_free(f)
	_free(h)


func test_a_replay_keeps_the_wards_and_the_open_door() -> void:
	var f := _field()
	var s := f.siege
	check(not s.start_replay(), "can't replay what hasn't been won")
	s.start()
	s.add_sap(200)
	s.build_ward(0, &"frost")
	s._win()
	eq(s.state, GateSiege.State.WON, "won")
	check(s.can_replay(), "and can be replayed")
	check(s.start_replay(), "replay")
	eq(s.state, GateSiege.State.BREATHER, "a build breather first")
	check(s.ward_at(0) != null, "the ward is still standing")
	eq(s.caches.size(), 0, "the old caches are gone")
	check(s.maws[0] != Vector3.ZERO and s._maw_nodes[0].visible, "the maws are back")
	eq(f.gate_door.lock_text, "", "the dungeon door stays open during a replay")
	s._lose()
	eq(f.gate_door.lock_text, "", "and after a lost replay")
	check(s.can_replay(), "a lost replay can be tried again")
	check(s.ward_at(0) == null, "though the wards crumble")
	_free(f)


func test_a_leak_is_counted_against_its_lane() -> void:
	var f := _field()
	var s := f.siege
	s.start()
	s.state = GateSiege.State.WAVE
	var e := SliceContent.make_enemy("Gristlehop")
	e.lane = s.lanes[2]
	s._on_leak(e)
	s._on_leak(e)
	eq(s.lane_leaks, [0, 0, 2], "two leaks on lane 3")
	s.start()
	eq(s.lane_leaks, [0, 0, 0], "a fresh start forgets them")
	e.free()
	_free(f)
