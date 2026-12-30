extends TestCase
## Step 9: the Gate Siege's wards (GDD 19): costs, building, upgrading, forks, selling, and what each
## ward does to walkers.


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


func _root() -> Node3D:
	var r := Node3D.new()
	Engine.get_main_loop().root.add_child(r)
	return r


func _walker(root: Node3D, at: Vector3, lane_i := 1) -> Enemy:
	var e := SliceContent.make_enemy("Gristlehop")
	e.setup("Gristlehop", 1, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
	e.can_leash = false
	e.lane_i = lane_i
	root.add_child(e)
	e.global_position = at
	return e


func _ward(root: Node3D, id: StringName, tier := 1, fork: StringName = &"") -> Ward:
	var w := Ward.new()
	w.id = id
	root.add_child(w)
	w.set_level(tier, fork)
	return w


func test_costs_and_selling() -> void:
	eq(WardDef.ORDER.size(), 6, "six wards")
	check(GateSiege.START_SAP >= WardDef.cost_to(1) * 2, "the starting sap builds two tier-1 wards")
	eq(WardDef.invested(3), 100, "a full ward costs 100")
	eq(WardDef.sell_value(3), 50, "sells for half")
	eq(WardDef.sell_value(1), 10, "tier 1 sells for 10")
	for id in WardDef.ORDER:
		eq(WardDef.forks(id).size(), 2, "%s forks two ways" % id)
		for t in 3:
			check(WardDef.stats(id, t + 1).has("range"), "%s tier %d has a range" % [id, t + 1])
		for fk in WardDef.forks(id):
			check(WardDef.stats(id, 3, fk) != WardDef.stats(id, 3), "%s/%s differs from the base" % [id, fk])
			eq(WardDef.stats(id, 2, fk), WardDef.stats(id, 2), "a fork only counts at tier 3")


func test_build_upgrade_fork_sell() -> void:
	var f := _field()
	var s := f.siege
	check(s.build_ward(0, &"frost") != "", "no wards while the Rotbloom sleeps")
	s.start()
	eq(s.sap, GateSiege.START_SAP, "starting sap")
	eq(s.build_ward(0, &"frost"), "", "build a Frost Spire")
	eq(s.sap, 20, "it cost 20")
	check(s.build_ward(0, &"spark") != "", "a plinth holds one ward")
	check(s.build_ward(99, &"spark") != "", "no such plinth")
	check(s.upgrade_ward(0) != "", "tier 2 costs 30: not enough sap")
	s.add_sap(100)
	eq(s.upgrade_ward(0), "", "tier 2")
	eq(s.ward_at(0).tier, 2, "now tier 2")
	check(s.upgrade_ward(0) != "", "tier 3 needs a fork")
	check(s.upgrade_ward(0, &"nonsense") != "", "and a real one")
	eq(s.upgrade_ward(0, &"rime"), "", "fork to Rime")
	eq(s.ward_at(0).fork, &"rime", "Rime")
	check(s.upgrade_ward(0, &"hail") != "", "fully grown")
	var before := s.sap
	eq(s.sell_ward(0), "", "sell it")
	eq(s.sap - before, 50, "for half of the 100 spent")
	check(s.ward_at(0) == null, "the plinth is empty")
	# A lost siege: the wards crumble.
	s.build_ward(1, &"thorn")
	s.build_ward(2, &"ember")
	eq(s.ward_count(), 2, "two stand")
	s._lose()
	eq(s.ward_count(), 0, "a lost siege crumbles them")
	_free(f)


func test_the_plinth_menu_lists_what_you_can_do() -> void:
	var f := _field()
	var s := f.siege
	s.start()
	var empty := s.plinth_items(0)
	eq(empty.size(), 7, "six wards and leave")
	empty[0].action.call()   # the first ward: the Frost Spire
	eq(s.ward_at(0).id, &"frost", "the menu built it")
	eq(s.plinth_items(0).size(), 3, "tier 1: upgrade, sell, leave")
	s.add_sap(200)
	s.upgrade_ward(0)
	eq(s.plinth_items(0).size(), 4, "tier 2: two forks, sell, leave")
	s.upgrade_ward(0, &"hail")
	eq(s.plinth_items(0).size(), 2, "tier 3: sell and leave")
	check(s.plinth_prompt(0) != "", "a prompt")
	_free(f)


func test_frost_chills_what_is_in_range_only() -> void:
	var root := _root()
	var w := _ward(root, &"frost")
	var near := _walker(root, Vector3(3, 0.1, 0))
	var far := _walker(root, Vector3(30, 0.1, 0))
	w.tick(0.1, [near, far])
	check(near.statuses.has(Enums.Status.CHILL), "in range: chilled")
	check(not far.statuses.has(Enums.Status.CHILL), "out of range: not")
	# Rime stacks faster than the base ward.
	var rime := _ward(root, &"frost", 3, &"rime")
	var e2 := _walker(root, Vector3(0, 0.1, 3))
	rime.tick(0.1, [e2])
	check(e2.statuses.stacks(Enums.Status.CHILL) >= 2 or e2.statuses.has(Enums.Status.NUMB), "Rime lays two stacks a pulse")
	root.free()


func test_spark_hits_the_nearest_and_jumps() -> void:
	var root := _root()
	var w := _ward(root, &"spark", 3, &"chain")
	var a := _walker(root, Vector3(2, 0.1, 0))
	var b := _walker(root, Vector3(4, 0.1, 0))
	var c := _walker(root, Vector3(6, 0.1, 0))
	var lone := _walker(root, Vector3(0, 0.1, -40))
	w.tick(0.1, [a, b, c, lone])
	check(a.hp < a.max_hp and b.hp < b.max_hp and c.hp < c.max_hp, "the bolt jumped along the three")
	check(lone.hp == lone.max_hp, "the far one is untouched")
	root.free()


func test_ember_bursts_on_a_crowd_and_burns() -> void:
	var root := _root()
	var w := _ward(root, &"ember")
	var a := _walker(root, Vector3(4, 0.1, 0))
	var b := _walker(root, Vector3(5, 0.1, 0.5))
	var away := _walker(root, Vector3(-6, 0.1, 0))
	w.tick(0.1, [a, b, away])
	check(a.statuses.has(Enums.Status.BURN) and b.statuses.has(Enums.Status.BURN), "the crowd burns")
	check(a.hp < a.max_hp, "and is hurt")
	check(not away.statuses.has(Enums.Status.BURN), "the burst has a radius")
	root.free()


func test_thorn_roots_the_front_runner_and_bramble_roots_more() -> void:
	var root := _root()
	var w := _ward(root, &"thorn")
	var back := _walker(root, Vector3(2, 0.1, 0), 3)
	var front := _walker(root, Vector3(3, 0.1, 0), 9)
	w.tick(0.1, [back, front])
	check(front.statuses.has(Enums.Status.BIND), "the one furthest along is rooted")
	check(not back.statuses.has(Enums.Status.BIND), "only one")
	var bramble := _ward(root, &"thorn", 3, &"bramble")
	bramble.position = Vector3(0, 0, 20)
	var xs: Array = []
	for i in 5:
		xs.append(_walker(root, Vector3(i - 2, 0.1, 22), i))
	bramble.tick(0.1, xs)
	var rooted := 0
	for e in xs:
		if e.statuses.has(Enums.Status.BIND):
			rooted += 1
	eq(rooted, 4, "Bramble roots four")
	root.free()


func test_a_beacon_lifts_its_neighbours() -> void:
	var f := _field()
	var s := f.siege
	s.start()
	s.add_sap(300)
	var near_i := 0
	s.build_ward(near_i, &"beacon")
	s.build_ward(1, &"frost")
	# Put the frost ward beside the beacon, and a third far away.
	s.ward_at(1).position = s.ward_at(0).position + Vector3(3, 0, 0)
	s.build_ward(2, &"spark")
	s.ward_at(2).position = s.ward_at(0).position + Vector3(80, 0, 0)
	s._tick_wards(0.0)
	near(s.ward_at(1).boost.power, 1.2, 0.001, "20% more power beside a Beacon")
	near(s.ward_at(2).boost.power, 1.0, 0.001, "none far away")
	s.upgrade_ward(0)
	s.upgrade_ward(0, &"lens")
	s._tick_wards(0.0)
	near(s.ward_at(1).boost.range, 1.25, 0.001, "Lens: +25% range")
	check(s.ward_at(1).reach() > WardDef.stats(&"frost", 1).range, "so it reaches further")
	s.sell_ward(0)
	s.build_ward(0, &"beacon")
	s.upgrade_ward(0)
	s.upgrade_ward(0, &"rally")
	s.ward_at(0).position = s.ward_at(1).position + Vector3(2, 0, 0)
	s._tick_wards(0.0)
	near(s.ward_at(1).boost.rate, 0.8, 0.001, "Rally: pulses 20% faster")
	_free(f)


func test_a_sentinel_post_holds_and_strikes() -> void:
	var root := _root()
	var w := _ward(root, &"sentinel", 3, &"garrison")
	var xs: Array = []
	for i in 4:
		xs.append(_walker(root, Vector3(2 + i * 0.3, 0.1, 0)))
	w.tick(0.1, xs)
	var held := 0
	for e in xs:
		if e.statuses.has(Enums.Status.BIND) and e.hp < e.max_hp:
			held += 1
	eq(held, 3, "Garrison holds and hits three")
	root.free()


func test_sentinel_range_is_fifteen_percent_wider() -> void:
	near(float(WardDef.stats(&"sentinel", 1).range), 5.2, 0.001, "sentinel tier 1 range 5.2")
	check(float(WardDef.stats(&"sentinel", 2).range) > 5.2, "tiers keep growing")
