extends TestCase
## Step 199 (playtest: "siege too slow, not interesting enough"): waves overlap on a timer, the
## Wardheart calls the next wave early for sap, and a sap-swollen Elite walks halfway (GDD 19).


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


func _walker(s: GateSiege) -> Enemy:
	var e := SliceContent.make_enemy("Gristlehop")
	e.setup("Gristlehop", 1, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
	s.add_child(e)
	return e


func test_a_wave_left_on_the_lanes_does_not_hold_the_next_one_back() -> void:
	var f := _field()
	var s := f.siege
	s.start()
	s.state = GateSiege.State.WAVE
	s.wave = 1
	var e := _walker(s)
	s.walkers = [e]
	s._launched_t = Tuning.SIEGE_WAVE_OVERLAP - 0.05
	s._process(0.1)
	check(s._queued > 0.0, "a walker still out, yet the next wave is queued after the overlap time")
	check(absf(s._queued - GateSiege.PULSE) < 0.01, "its lanes pulse PULSE s first (%.2f)" % s._queued)
	check(s.status_text().contains("NEXT IN"), "the HUD counts it down: %s" % s.status_text())
	eq(s.state, GateSiege.State.WAVE, "still a wave, so leaks keep counting")
	# The last wave never queues another: the heart waits for the lanes to clear.
	s._queued = -1.0
	s.wave = s.total_waves()
	s._launched_t = 99.0
	s._process(0.1)
	check(s._queued < 0.0, "nothing queued past the last wave")
	eq(s.state, GateSiege.State.WAVE, "the heart waits for the last walker")
	e.free()
	_free(f)


func test_the_wardheart_calls_the_next_wave_early_for_sap_but_never_skips_the_warning() -> void:
	var f := _field()
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	var s := f.siege
	eq(f.waystone.prompt(), "wake the Wardheart", "dormant: the stone wakes it")
	f.waystone.interact(pc)
	eq(s.state, GateSiege.State.BREATHER, "woken")
	check(f.waystone.prompt().begins_with("call the next wave now"), "then it offers the call: %s" % f.waystone.prompt())
	var before := s.sap
	var paid := s.call_early_sap()
	check(paid > 0 and paid <= Tuning.SIEGE_CALL_SAP_MAX, "a call pays for the skipped seconds (%d)" % paid)
	f.waystone.interact(pc)
	eq(s.sap, before + paid, "paid")
	check(absf(s.timer - GateSiege.PULSE) < 0.01, "the lanes still pulse PULSE s before it comes")
	check(not s.can_call_early(), "no second call inside the warning")
	check(not f.waystone.prompt().begins_with("call"), "the prompt drops the call")
	check(not pc.progress.quests_done.has(SaltmereFlats.WAYSTONE_ID), "calling never attunes the stone")
	# Mid-wave: a call queues the next one now.
	s.state = GateSiege.State.WAVE
	s.wave = 1
	s._launched_t = 5.0
	check(s.can_call_early(), "mid-wave the next wave can be called")
	check(s.call_early(), "called")
	check(absf(s._queued - GateSiege.PULSE) < 0.01, "queued behind its warning")
	pc.free()
	_free(f)


func test_the_sap_swollen_walker_pays_and_enriches_its_lanes_cache() -> void:
	var f := _field()
	var s := f.siege
	s.start()
	eq(s.bounty_wave(), 3, "halfway: wave 3 of 5")
	var e := _walker(s)
	var shown := []
	s.bounty_spawned.connect(func(_e, l): shown.append(l))
	s._mark_bounty(e, 1)
	eq(shown, [1], "announced on its lane")
	check(e.get_node_or_null("SapOrb") != null, "it carries a glowing orb (a cue besides the elite tint)")
	s.lane_leaks[1] = 3   # lane 2 leaked...
	s._on_walker_died(e)
	eq(s.bounty_lanes, [1], "...but its sap-swollen walker was slain")
	s.sap = 0
	s._win()
	check(s.caches[1].clean, "so lane 2's cache gets the better table")
	e.free()
	_free(f)
