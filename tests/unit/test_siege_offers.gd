extends TestCase
## Siege offers (GDD 19, PLAN-siege-offers row O1): when they open and close, what is on the table, and what each deal does.


func _field() -> SaltmereFlats:
	var f := SaltmereFlats.new()
	f.forced_waysides = [""]   # not what these tests are about, and a third of the time a field takes to build
	f.mode = Enums.Mode.NORMAL
	f.rng.seed = 7
	f.build()
	f.siege.start()
	return f


func _free(f: FieldArea) -> void:
	for e in f.pack_enemies:
		e.free()
	f.free()


func _hold(s: GateSiege, id: StringName) -> void:
	s.offers.options = [id] as Array[StringName]
	check(s.take_offer(id), "%s taken" % id)


func _total(entries: Array) -> int:
	var n := 0
	for e in entries:
		n += int(e.count)
	return n


func test_offers_open_every_second_wave_with_two_waves_to_go() -> void:
	var opens := func(total: int) -> Array:
		return range(1, total + 1).filter(func(n): return SiegeOffers.opens_on(n, total))
	eq(opens.call(5), [2], "five waves: one offer")
	eq(opens.call(6), [2, 4], "six: two")
	eq(opens.call(7), [2, 4], "seven: two")
	eq(opens.call(8), [2, 4, 6], "eight: three")


func test_an_offer_closes_two_waves_later_and_never_reaches_the_heart() -> void:
	var f := _field()
	var s := f.siege
	s.heart_hp = 60.0
	check(not s.offers.on_wave(1, 6), "none with the first wave")
	check(s.offers.on_wave(2, 6), "one with the second")
	eq(s.offers.options.size(), 3, "three deals")
	check(s.offers.status_text().contains("UNTIL WAVE 4"), s.offers.status_text())
	s.offers.on_wave(3, 6)
	check(s.offers.is_open(), "still there a wave later")
	check(s.offers.on_wave(4, 6), "the next one takes its place")
	s.offers.on_wave(5, 6)
	s.offers.on_wave(6, 6)
	check(not s.offers.is_open(), "gone when the last wave is out")
	_free(f)


func test_only_deals_that_would_do_something() -> void:
	var f := _field()
	var s := f.siege
	check(not s.offers.useful(&"mended"), "no mending a whole Wardheart")
	check(not s.offers.useful(&"overcharge"), "no Overcharge without a ward")
	s.add_sap(1000)
	s.build_ward(0, &"frost")
	check(not s.offers.useful(&"overcharge"), "nor with only a ward that does no damage")
	s.build_ward(1, &"spark")
	check(s.offers.useful(&"overcharge"), "with a ward that strikes")
	s.heart_hp = 70.0
	check(s.offers.useful(&"mended"), "a hurt Wardheart")
	_hold(s, &"rich_sap")
	check(not s.offers.useful(&"rich_sap"), "never one you hold")
	check(not s.take_offer(&"thrifty"), "nor one that isn't on the table")
	_free(f)


func test_the_stone_opens_the_page_only_while_an_offer_stands() -> void:
	var f := _field()
	var s := f.siege
	var pages := []
	var closed := []
	s.menu_open = func(title: String, _i: Callable, _sub: String) -> void: pages.append(title)
	s.menu_close = func() -> void: closed.append(1)
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	s.wave = 2
	s.state = GateSiege.State.WAVE
	s._launched_t = 5.0
	s.offers.on_wave(2, 5)
	eq(f.waystone.prompt(), "hear the Wardheart's offer", "the prompt says so")
	f.waystone.interact(pc)
	eq(pages.size(), 1, "the page opened")
	check(s._queued < 0.0, "and no wave was called")
	var rows := s.offer_items()
	eq(rows.size(), s.offers.options.size() + 2, "the deals, the call and a way out")
	check(rows[0].desc.contains("Boon: ") and rows[0].desc.contains("Drawback: "), rows[0].desc)
	rows[0].action.call()
	eq(s.offers.held.size(), 1, "taken")
	eq(closed.size(), 1, "and the page shut")
	check(f.waystone.prompt().begins_with("call the next wave now"), "the stone calls waves again")
	f.waystone.interact(pc)
	check(s._queued > 0.0, "at one press")
	eq(pages.size(), 1, "with no page")
	pc.free()
	_free(f)


func test_overcharge() -> void:
	var f := _field()
	var s := f.siege
	s.add_sap(200)
	s.build_ward(0, &"spark")
	s.build_ward(1, &"beacon")
	s.ward_at(1).position = s.ward_at(0).position + Vector3(1, 0, 0)
	s.wave = 2
	_hold(s, &"overcharge")
	s._tick_wards(0.0)
	s._tick_wards(0.0)
	near(s.ward_at(0).boost.power, 1.2 * Tuning.OFFER_WARD_POWER, 0.001, "on top of the Beacon, and it doesn't pile up")
	near(s.offers.walker_speed(2), 1.0, 0.001, "the wave already out keeps its pace")
	near(s.offers.walker_speed(3), Tuning.OFFER_WALKER_SPEED, 0.001, "the next is faster")
	(Engine.get_main_loop() as SceneTree).root.add_child(f)   # a walker needs the tree for its place
	var made: Array = []
	for n in [2, 3]:
		var e: Enemy = s._maker("Gristlehop", s.lanes[0], 1, Enums.Variant.NORMAL, Vector3.INF, n).call(s.maws[0])
		made.append(e.move_speed)
	near(made[1] / made[0], Tuning.OFFER_WALKER_SPEED, 0.001, "and so are its walkers")
	s.mode = Enums.Mode.NIGHTMARE
	near(s.offers.walker_speed(3), Tuning.OFFER_WALKER_SPEED_CAP, 0.001, "capped on Nightmare")
	check(s.offers.price_text(&"overcharge").contains("10% faster"), "and the words say what you get: %s" % s.offers.price_text(&"overcharge"))
	_free(f)


func test_thrifty_roots() -> void:
	var f := _field()
	var s := f.siege
	_hold(s, &"thrifty")
	s.sap = 12
	eq(s.build_ward(0, &"spark"), "", "a ward for 12 sap")
	eq(s.sap, 0, "paid")
	check(s.plinth_items(0)[0].text.contains("18 sap"), "the menu shows the lower price")
	s.sell_ward(0)
	eq(s.sap, 0, "nothing back")
	_free(f)


func test_rich_sap() -> void:
	var f := _field()
	var s := f.siege
	s.wave = 2
	var out := _total(s.wave_entries(2))
	var next := _total(s.wave_entries(3))
	_hold(s, &"rich_sap")
	eq(_total(s.wave_entries(2)), out, "the wave already out is as it was")
	eq(_total(s.wave_entries(3)), next + Tuning.OFFER_EXTRA_WALKERS, "the next has more")
	var got := 0
	for i in 10:
		got += s.offers.sap(1)
	eq(got, 15, "ten walkers of 1 sap pay 15, halves and all")
	_free(f)


func test_mended_stone() -> void:
	var f := _field()
	var s := f.siege
	s.heart_hp = 60.0
	s.wave = 2
	_hold(s, &"mended")
	near(s.heart_hp, 85.0, 0.001, "mended at once")
	near(s.offers.extra_elites(2), 0.0, 0.001, "not the wave already out")
	near(s.offers.extra_elites(3), Tuning.OFFER_ELITE, 0.001, "the next")
	_free(f)


func test_a_new_siege_starts_without_deals() -> void:
	var f := _field()
	var s := f.siege
	_hold(s, &"thrifty")
	s._lose()
	check(s.offers.held.is_empty(), "a lost siege clears them")
	s.start()
	_hold(s, &"rich_sap")
	s._win()
	check(s.offers.held.is_empty(), "and so does a won one")
	s.start_replay()
	check(s.offers.held.is_empty() and not s.offers.is_open(), "a replay starts clean")
	_free(f)


# --- Row O2: the other five ---------------------------------------------------------------------------------

func test_every_deal_has_a_name_and_words() -> void:
	var f := _field()
	for id in SiegeOffers.ORDER:
		check(SiegeOffers.deal_name(id) != "", "%s has a name" % id)
		check(f.siege.offers.boon_text(id) != "" and f.siege.offers.price_text(id) != "", "%s says what it gives and costs" % id)
	eq(SiegeOffers.ORDER.size(), 9, "nine deals")
	_free(f)


func test_long_reach() -> void:
	var f := _field()
	var s := f.siege
	check(not s.offers.useful(&"long_reach"), "not without a ward")
	s.add_sap(100)
	s.build_ward(0, &"spark")
	var w := s.ward_at(0)
	var before := w.reach()
	_hold(s, &"long_reach")
	s._tick_wards(0.0)
	near(w.reach(), before * Tuning.OFFER_WARD_RANGE, 0.001, "further")
	s.choke_wards_near(w.position, 1.0, 4.0)
	near(w.choked, 4.0 * Tuning.OFFER_CHOKE, 0.001, "choked for longer")
	_free(f)


func test_slow_tide() -> void:
	var f := _field()
	var s := f.siege
	s.state = GateSiege.State.WAVE
	s.wave = 2
	_hold(s, &"slow_tide")
	s._launched_t = Tuning.SIEGE_WAVE_OVERLAP + 0.05
	var e := SliceContent.make_enemy("Gristlehop")
	e.setup("Gristlehop", 1, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
	s.add_child(e)
	s.walkers = [e]
	s._process(0.01)
	check(s._queued < 0.0, "the next wave waits past the usual time")
	s._launched_t = Tuning.SIEGE_WAVE_OVERLAP + Tuning.OFFER_WAVE_DELAY
	s._process(0.01)
	check(s._queued > 0.0, "and comes 8 s later")
	check(s.call_early_sap() <= Tuning.SIEGE_CALL_SAP_MAX, "calling early pays no more than before")
	var plain := RotHeart.new()
	plain.setup(Vector3.ZERO, 5, Enums.Mode.NORMAL, 3)
	var big := RotHeart.new()
	big.hp_deal = s.offers.heart_hp()
	big.setup(Vector3.ZERO, 5, Enums.Mode.NORMAL, 3)
	near(big.max_hp / plain.max_hp, Tuning.OFFER_HEART_HP, 0.01, "the heart has more health")
	plain.free()
	big.free()
	_free(f)


func test_second_prize() -> void:
	var f := _field()
	var s := f.siege
	s.wave = 2
	_hold(s, &"second_prize")
	check(not s.offers.prize_wave(2) and s.offers.prize_wave(3) and not s.offers.prize_wave(4), "one walker, with the next wave")
	near(s.offers.prize_leak(2), 1.0, 0.001, "one already out leaks as before")
	near(s.offers.prize_leak(3), 2.0, 0.001, "later ones cost double")
	(Engine.get_main_loop() as SceneTree).root.add_child(f)
	var first := s._send_bounty(3, 1)
	var second := s._send_bounty(3, 1, first)
	check(first >= 0 and second >= 0 and first != second, "on a lane of its own (%d, %d)" % [first, second])
	s.state = GateSiege.State.WAVE
	var e: Enemy = s._maker("Gristlehop", s.lanes[0], 1).call(s.maws[0])
	s._on_leak(e)
	var one := GateSiege.HEART_MAX - s.heart_hp
	e.set_meta(&"bounty_leak", s.offers.prize_leak(3))
	s._on_leak(e)
	near(GateSiege.HEART_MAX - s.heart_hp, one * 3.0, 0.001, "and it does")
	_free(f)


func test_golden_lanes() -> void:
	var f := _field()
	var s := f.siege
	s.wave = 2
	_hold(s, &"golden_lanes")
	(Engine.get_main_loop() as SceneTree).root.add_child(f)
	var out: Enemy = s._maker("Gristlehop", s.lanes[0], 1, Enums.Variant.NORMAL, Vector3.INF, 2).call(s.maws[0])
	var next: Enemy = s._maker("Gristlehop", s.lanes[0], 1, Enums.Variant.NORMAL, Vector3.INF, 3).call(s.maws[0])
	near(out.shield, 0.0, 0.001, "no shield on the wave already out")
	near(next.shield, next.max_hp * EliteTraits.SHIELD_HP_SHARE, 0.001, "one on the next")
	s.lane_leaks[0] = 3
	s._win()
	eq(s.reward.clean, [true, true, true], "every cache is the richer kind")
	_free(f)


func test_lone_hunter() -> void:
	var f := _field()
	var s := f.siege
	check(not s.offers.useful(&"lone_hunter"), "no free win without a ward to weaken")
	s.add_sap(100)
	s.build_ward(0, &"spark")
	(Engine.get_main_loop() as SceneTree).root.add_child(f)
	var e: Enemy = s._maker("Gristlehop", s.lanes[0], 1, Enums.Variant.NORMAL).call(s.maws[0])
	var hit := {"damage": 100}
	var before := e.modify_incoming(100.0, hit)
	_hold(s, &"lone_hunter")
	near(e.modify_incoming(100.0, hit), before * Tuning.OFFER_HUNTER, 0.01, "you hit walkers harder, those already out too")
	near(e.modify_incoming(100.0, {"damage": 100, "ward": true}), before, 0.01, "a ward doesn't")
	s._tick_wards(0.0)
	near(s.ward_at(0).boost.power, Tuning.OFFER_HUNTER_WARDS, 0.001, "and hits weaker")
	_free(f)
