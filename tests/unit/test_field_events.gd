extends TestCase
## Step 68: field exploration events (bloom surge, caged scout, cairn lights, wandering trader,
## fallen satchel, aether well), the nine event spots, and the exploration milestones.

var _done_kinds: Array = []
var _rewards: Array = []


func _field(kinds: Array, seed_value: int = 11) -> SaltmereFlats:
	var f := SaltmereFlats.new()
	f.rng.seed = seed_value
	f.forced_events = kinds
	f.forced_hunt = 0
	TestCase.tree.root.add_child(f)
	_done_kinds = []
	_rewards = []
	f.event_completed.connect(func(ev): _done_kinds.append(ev.kind))
	f.event_reward.connect(func(s, g, _a): _rewards.append([s, g]))
	return f


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	TestCase.tree.root.add_child(pc)
	pc.add_to_group("players")
	return pc


func _drop(f: FieldArea, pc: PlayerController = null) -> void:
	if pc:
		pc.remove_from_group("players")
		TestCase.tree.root.remove_child(pc)
		pc.free()
	TestCase.tree.root.remove_child(f)
	f.free()


func _first(kind: StringName) -> Array:
	var kinds: Array = [kind]
	return kinds


func test_nine_spots_and_seven_per_trip() -> void:
	var l := SaltmereFlats.make_layout()
	eq(l.find("e").size(), 9, "five on the track plus four in nooks")
	eq(FieldArea.EVENTS_PER_TRIP, 7, "seven events a trip")
	var rolled := SaltmereFlats.new()
	rolled.rng.seed = 5
	rolled.forced_hunt = 0
	TestCase.tree.root.add_child(rolled)
	eq(rolled.events.size(), FieldArea.EVENTS_PER_TRIP, "an unforced trip rolls seven")
	var seen := {}
	for ev in rolled.events:
		seen[ev.cell] = true
		check(FieldEventKit.KINDS.has(ev.kind) or ev.kind in [&"meteor", &"traveler", &"elite", &"rockslide", &"burrow", &"colour"], "a known kind")
	eq(seen.size(), FieldArea.EVENTS_PER_TRIP, "on seven different spots")
	var all: Array = rolled.event_kinds()
	_drop(rolled)
	for k in FieldEventKit.KINDS:
		check(all.has(k), "%s can be rolled" % k)


func test_route_visits_every_spot() -> void:
	var f := _field([])
	var at: Array = f.route().filter(func(w): return w.get("action", "") == "event").map(func(w): return w.at)
	for c in f.layout.find("e"):
		check(at.has(f.layout.center_v(c)), "route() visits spot %s" % c)
	_drop(f)


func test_bloom_surge() -> void:
	var f := _field([&"surge"])
	var ev: Dictionary = f.events[0]
	var s: BloomSurge = ev.node
	var b: AetherBloom = ev.bloom
	check(not b.enabled, "overgrown: can't be harvested yet")
	f.fire_event(ev)
	check(s.active, "the ring wakes when you come near")
	var before := f.event_enemies.size()
	s.tick(BloomSurge.WAVE_EVERY, true)
	eq(f.event_enemies.size(), before + BloomSurge.WAVE_SIZE, "a small wave boils out")
	s.tick(10.0, false)
	near(s.held, BloomSurge.WAVE_EVERY, 0.01, "the clock only runs inside the ring")
	eq(_done_kinds.size(), 0, "not done yet")
	s.tick(BloomSurge.SECONDS, true)
	eq(_done_kinds, [&"surge"], "done once")
	check(b.enabled and b.shards == BloomSurge.SHARDS and b.shards >= 60, "a big shard bloom")
	s.tick(5.0, true)
	f.finish_event(ev)
	eq(_done_kinds.size(), 1, "never twice")
	for e in f.event_enemies:
		e.free()
	_drop(f)


func test_caged_scout() -> void:
	var f := _field([&"scout"])
	var pc := _player()
	var ev: Dictionary = f.events[0]
	var cage: ScoutCage = ev.cage
	check(not ev.enemies.is_empty(), "a pack guards it")
	for i in 5:
		cage.strike()
	check(not cage.is_broken, "the cage holds while the guards stand")
	var revealed := []
	f.reveal_requested.connect(func(at): revealed.append(at))
	for e in ev.enemies:
		f.event_enemies.erase(e)
		e.free()
	check(ScoutCage.HITS_TO_BREAK >= 2, "needs more than one blow")
	for i in ScoutCage.HITS_TO_BREAK - 1:
		check(not cage.strike(), "not yet")
	check(cage.strike(), "the last blow smashes it")
	eq(_done_kinds, [&"scout"], "done once")
	eq(revealed.size(), 1, "the chest is revealed on the map")
	check(revealed[0].distance_to(ev.chest.global_position) < 0.1, "the chest's place")
	check(not cage.strike(), "a broken cage does nothing more")
	eq(_done_kinds.size(), 1, "paid once")
	f.finish_event(ev, pc)
	eq(_done_kinds.size(), 1, "finish twice is a no-op")
	_drop(f, pc)


func test_scout_gift() -> void:
	var f := _field([&"scout"])
	var pc := _player()
	var ev: Dictionary = f.events[0]
	for e in ev.enemies:
		e.free()
	for i in ScoutCage.HITS_TO_BREAK:
		ev.cage.strike()
	var inv := pc.progress.inventory
	eq(inv.disk_counts.get(&"hp_disk_a", 0), FieldEventKit.CAGE_GIFT_HP_DISKS, "a gift of HP disks")
	eq(inv.disk_counts.get(&"mp_disk_a", 0), 1, "and an MP disk")
	f.finish_event(ev, pc)
	eq(inv.disk_counts.get(&"hp_disk_a", 0), FieldEventKit.CAGE_GIFT_HP_DISKS, "once")
	_drop(f, pc)


func test_cairn_lights() -> void:
	var f := _field([&"cairns"])
	var ev: Dictionary = f.events[0]
	var c: CairnLights = ev.node
	eq(c.cairns.size(), 3, "three cairns")
	for p in c.cairns:
		check(Vector2(p.position.x - ev.at.x, p.position.z - ev.at.z).length() <= CairnLights.RANGE + 0.1,
			"within 25 m of the spot")
	c.cairns[0].interact(null)
	c.tick(CairnLights.SECONDS + 1.0)
	eq(c.lit_count(), 0, "too slow: they go dark and you start over")
	for p in c.cairns:
		p.interact(null)
	eq(_done_kinds, [&"cairns"], "done once")
	var chests := f.chests.filter(func(x): return x.loot_table == "hidden_chest")
	eq(chests.size(), 1, "a hidden_chest-table chest")
	c.cairns[0].interact(null)
	c.tick(1.0)
	eq(f.chests.filter(func(x): return x.loot_table == "hidden_chest").size(), 1, "no second chest")
	eq(_done_kinds.size(), 1, "paid once")
	_drop(f)


func test_wandering_trader() -> void:
	var f := _field([&"trader"])
	var pc := _player()
	var ev: Dictionary = f.events[0]
	var o: Dictionary = ev.offer
	eq(o.price, maxi(1, roundi(o.was * FieldEventKit.TRADER_DISCOUNT)), "one discounted item")
	check(o.price < o.was or o.was == 1, "cheaper than the shop")
	var asked := []
	f.trade_requested.connect(func(e, _p): asked.append(e))
	ev.node.interact(pc)
	eq(asked.size(), 1, "talking to it asks the scene to offer the item")
	pc.progress.gold = 0
	check(f.trade_buy(ev, pc) != "", "no gold: refused")
	check(not ev.done, "and it is not done")
	pc.progress.gold = o.price + 7
	eq(f.trade_buy(ev, pc), "", "bought")
	eq(pc.progress.gold, 7, "paid the discounted price")
	eq(_done_kinds, [&"trader"], "done once")
	check(f.trade_buy(ev, pc) != "", "it has packed up")
	eq(pc.progress.gold, 7, "never charged twice")
	_drop(f, pc)


func test_fallen_satchel() -> void:
	var f := _field([&"satchel"])
	var pc := _player()
	var ev: Dictionary = f.events[0]
	var cache: EventProp = ev.cache
	check(not f.on_track(cache.position), "the cache is off the track")
	check(cache.position.distance_to(ev.at) >= FieldEventKit.SATCHEL_FROM - 0.1, "away from the spot")
	eq(ev.trail.get_child_count(), 18, "three glinting trails")
	eq(ev.decoys.size(), 2, "two decoy dig spots")
	cache.interact(pc)
	eq(_rewards, [[FieldEventKit.SATCHEL_SHARDS, FieldEventKit.SATCHEL_GOLD]], "dug up once, paid once")
	eq(_done_kinds, [&"satchel"], "done once")
	cache.interact(pc)
	eq(_rewards.size(), 1, "nothing left to dig")
	for d in ev.decoys:
		check(not d.enabled, "decoys are gone once the cache is found")
	_drop(f, pc)


func test_satchel_decoys() -> void:
	var f := _field([&"satchel"])
	var pc := _player()
	var ev: Dictionary = f.events[0]
	var before: int = f.event_enemies.size()
	ev.decoys[0].interact(pc)
	eq(_rewards, [[FieldEventKit.DECOY_STASH_SHARDS, FieldEventKit.DECOY_STASH_GOLD]], "decoy one: a small stash")
	eq(f.event_enemies.size(), before, "no ambush from the stash")
	check(not ev.done, "a decoy does not finish the event")
	ev.decoys[1].interact(pc)
	eq(f.event_enemies.size(), before + FieldEventKit.DECOY_AMBUSH_SIZE, "decoy two: an ambush")
	ev.decoys[1].interact(pc)
	eq(f.event_enemies.size(), before + FieldEventKit.DECOY_AMBUSH_SIZE, "springs once")
	ev.cache.interact(pc)
	eq(_done_kinds, [&"satchel"], "the real cache still finishes it")
	_drop(f, pc)


func test_aether_well() -> void:
	var f := _field([&"well"])
	var pc := _player()
	var ev: Dictionary = f.events[0]
	var got := []
	f.choice_requested.connect(func(t, _s, opts): got.append([t, opts]))
	ev.node.interact(pc)
	eq(got.size(), 1, "asks")
	eq(got[0][1].size(), 3, "three gifts")
	for o in got[0][1]:
		check(String(o.desc).contains("3 minutes"), "each says what it does and for how long")
	f.take_well(ev, pc, "ward")
	eq(f.well_left, FieldEventKit.WELL_SECONDS, "three minutes")
	eq(FieldEventKit.WELL_SECONDS, 180.0)
	f.tick_well(0.1)
	check(pc.statuses.has(Enums.Status.FORTIFIED), "its effect is on you")
	f.take_well(ev, pc, "swift")
	check(f.well_status == Enums.Status.FORTIFIED, "one gift per trip")
	eq(_done_kinds, [&"well"], "done once")
	f.tick_well(FieldEventKit.WELL_SECONDS)
	eq(f.well_left, 0.0, "it runs out")
	_drop(f, pc)


func test_existing_events_report_done_once() -> void:
	var f := _field([&"meteor"])
	var ev: Dictionary = f.events[0]
	f.fire_event(ev)
	check(not f.event_done(ev), "not until harvested")
	ev.node.harvested_already = true
	f._process(0.016)
	eq(_done_kinds, [&"meteor"], "a check mark for the meteor")
	f._process(0.016)
	eq(_done_kinds.size(), 1, "once")
	_drop(f)


func test_milestones() -> void:
	var m := ExploreMilestones.new()
	eq(m.update(0.1), [] as Array[int], "nothing early")
	eq(m.update(0.26), [0] as Array[int], "25%")
	eq(m.update(0.3), [] as Array[int], "once")
	eq(m.update(0.8), [1, 2] as Array[int], "a jump pays each line crossed")
	eq(m.update(1.0), [3] as Array[int], "100%")
	m.reset()
	eq(m.update(1.0).size(), 4, "a new trip starts again")
	for i in 4:
		check(ExploreMilestones.SHARDS[i] > 0 and ExploreMilestones.GOLD[i] > 0, "a shard and gold each")
	check(ExploreMilestones.toast(3).contains("chest"), "100% says where the chest is")


func test_milestones_follow_the_map_and_the_chest() -> void:
	var f := _field([])
	var mm := Minimap.new()
	mm.rects = f.map_rects
	mm.start_trip(f.layout.bounds())
	eq(mm.trip_share(), 0.0, "nothing is revealed up front")
	var fired := []
	mm.milestone_reached.connect(func(i): fired.append(i))
	var cells: Array = []
	for r in f.layout.height:
		for c in f.layout.width:
			if f.walkable(c, r) and f.layout.at(c, r) != "~":
				cells.append(f.layout.center_v(Vector2i(c, r)))
	var n := 0
	for at in cells:
		mm.reveal_around(Vector2(at.x, at.z))
		n += 1
		if n % 20 == 0:
			mm.check_milestones()
	mm.check_milestones()
	eq(fired, [0, 1, 2, 3], "25, 50, 75 and 100%% in order, once each (share %.3f)" % mm.trip_share())
	check(mm.trip_share() >= 0.999, "every walkable cell can be uncovered")
	mm.check_milestones()
	eq(fired.size(), 4, "never again")
	mm.start_trip(f.layout.bounds())
	eq(mm.trip_share(), 0.0, "a new trip forgets the field")
	var c1 := f.place_home_chest()
	check(c1 != null and f.place_home_chest() == c1, "one chest at the portal home")
	check(c1.position.distance_to(f.home_portal.position) < 6.0, "close to the portal")
	mm.free()
	_drop(f)


func test_minimap_marks_read_event_state() -> void:
	var f := _field([&"well"])
	var mm := Minimap.new()
	mm.event_marks = f.events
	check(mm.event_marks[0] == f.events[0], "the marks follow the live events")
	check(not mm.event_marks[0].done, "a '!' while pending")
	f.finish_event(f.events[0])
	check(mm.event_marks[0].done, "a check mark once done")
	mm.free()
	_drop(f)
