extends TestCase
## Step 68: field exploration events (bloom surge, caged scout, cairn lights, wandering trader,
## aether well), the nine event spots, and the exploration milestones. Step 513: the runaway hoard (in the
## satchel's place), the wisp, the star shower, and the fights' staging (banner, altar, rocks, ore).

var _done_kinds: Array = []
var _rewards: Array = []


func _field(kinds: Array, seed_value: int = 11) -> SaltmereFlats:
	var f := SaltmereFlats.new()
	f.forced_waysides = [""]   # not what these tests are about, and a third of the time a field takes to build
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
	var chests := f.chests.filter(func(x): return x.loot_table == "event_rich")
	eq(chests.size(), 1, "a hidden_chest-table chest")
	c.cairns[0].interact(null)
	c.tick(1.0)
	eq(f.chests.filter(func(x): return x.loot_table == "event_rich").size(), 1, "no second chest")
	eq(_done_kinds.size(), 1, "paid once")
	_drop(f)


func test_wandering_trader() -> void:
	var f := _field([&"trader"])
	var pc := _player()
	var ev: Dictionary = f.events[0]
	eq(ev.offers.size(), FieldEventKit.TRADER_OFFERS, "three bargains")
	check(ev.offers[0].name != ev.offers[1].name and ev.offers[1].name != ev.offers[2].name, "all different")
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


## Steps the hoard until its mounds are up.
func _to_peek(h: HoardRunner) -> void:
	for i in 400:
		if h.phase == HoardRunner.Phase.PEEK or h.is_over():
			return
		h.tick(0.05, [] as Array[Vector3])


func test_runaway_hoard() -> void:
	var f := _field([&"satchel"])
	var ev: Dictionary = f.events[0]
	var h: HoardRunner = ev.node
	h.tick(0.1, [ev.at + Vector3(HoardRunner.WAKE + 1.0, 0, 0)] as Array[Vector3])
	eq(h.phase, HoardRunner.Phase.BAIT, "it lies still until you are close")
	h.tick(0.1, [ev.at + Vector3(1, 0, 0)] as Array[Vector3])
	eq(h.phase, HoardRunner.Phase.RUN, "then it bolts")
	check(not h.true_mound().strike(), "nothing to hit while it is under the ground")
	for i in HoardRunner.HITS:
		_to_peek(h)
		eq(h.mounds.size(), HoardRunner.MOUNDS[i], "one mound, then two, then three")
		for m in h.mounds:
			check(f.open_at(ev.at + m.to), "a mound comes up on open ground")
		check(h.true_mound().strike(), "one blow while it is up")
	eq(h.phase, HoardRunner.Phase.CAUGHT, "three hits and it lets go")
	eq(_rewards.size(), 3, "each hit spills some")
	eq(_rewards[0], [FieldEventKit.HOARD_SHARDS, FieldEventKit.HOARD_GOLD])
	eq(_done_kinds, [&"satchel"], "done once")
	check(ev.reward_chest is Chest, "and the chest is yours")
	eq(f.event_enemies.size(), 1, "the thief comes up with it")
	h.tick(5.0, [] as Array[Vector3])
	eq(_done_kinds.size(), 1, "nothing more")
	_drop(f)


func test_hoard_decoys_and_escape() -> void:
	var f := _field([&"satchel"])
	var ev: Dictionary = f.events[0]
	var h: HoardRunner = ev.node
	h.wake()
	_to_peek(h)
	h.true_mound().strike()
	_to_peek(h)
	var wrong: Array = h.mounds.filter(func(m): return not m.real)
	eq(wrong.size(), 1, "two mounds: one is a burrow")
	wrong[0].node.strike()
	eq(f.event_enemies.size(), FieldEventKit.HOARD_DECOY, "the wrong one lets diggers out")
	check(not ev.done and h.grabs == 1, "and costs you nothing else")
	for i in 3000:
		h.tick(0.05, [] as Array[Vector3])
	eq(h.phase, HoardRunner.Phase.GONE, "left alone it gets away")
	check(h.runs <= HoardRunner.MAX_RUNS, "after its last run")
	eq(_done_kinds, [&"satchel"], "which ends the event")
	check(not ev.has("reward_chest"), "without the chest")
	eq(_rewards.size(), 1, "but what it spilled is yours")
	_drop(f)


func test_wisp_run() -> void:
	var f := _field([&"wisp"])
	var ev: Dictionary = f.events[0]
	var w: WispRun = ev.node
	check(w.rings.size() >= WispRun.RINGS_MIN, "a run worth the name (%d rings)" % w.rings.size())
	for i in range(1, w.rings.size()):
		check(f.open_at(w.rings[i]), "ring %d on open ground" % i)
		var gap := EventStage.flat(w.rings[i], w.rings[i - 1])
		check(gap / WispRun.PER_RING < 7.5, "ring %d within reach (%.1f m)" % [i, gap])
	w.tick(60.0, [] as Array[Vector3])
	eq(w.state, WispRun.State.WAIT, "the clock waits for you")
	for at in w.rings:
		w.tick(0.5, [at] as Array[Vector3])
	eq(_done_kinds, [&"wisp"], "every ring: done")
	eq(_rewards.size(), w.rings.size() - 1, "each ring after the first pays")
	eq(ev.reward_chest.loot_table, "event_rich", "all of them: a hidden chest")
	_drop(f)
	f = _field([&"wisp"])
	ev = f.events[0]
	w = ev.node
	w.tick(0.1, [w.rings[0]] as Array[Vector3])
	w.tick(WispRun.BANK + 0.1, [] as Array[Vector3])
	check(ev.done and not ev.has("reward_chest"), "too slow: over, no chest")
	_drop(f)


func test_star_shower() -> void:
	var f := _field([&"meteor"])
	var ev: Dictionary = f.events[0]
	f.fire_event(ev)
	var s: StarShower = ev.shower
	check(not ev.node.enabled, "no crystal yet")
	s.tick(StarShower.FIRST + 0.01, [])
	eq(s.falling.size(), 1, "the first small star is on its way, with a red circle under it")
	for i in 200:
		s.tick(0.05, [])
	eq(_rewards.size(), StarShower.SMALL, "each small one leaves a few shards")
	check(s.down, "the heart is down")
	check(not ev.node.enabled, "under its crust")
	for i in StarShower.CRUST_HITS:
		s.crust.strike()
	check(ev.node.enabled and ev.node.visible, "crack it and the bloom is free")
	_drop(f)


func test_star_shower_hurts_only_inside_the_circle() -> void:
	var f := _field([&"meteor"])
	var pc := _player()
	var ev: Dictionary = f.events[0]
	pc.global_position = ev.at
	f.fire_event(ev)
	var s: StarShower = ev.shower
	s._sent = StarShower.SMALL
	s.t = StarShower.heart_time()
	s.tick(0.01, [pc])
	var hp := pc.hp
	pc.global_position = ev.at + Vector3(StarShower.HEART_R + 0.5, 0, 0)
	s.tick(StarShower.HEART_WARN, [pc])
	eq(pc.hp, hp, "out of the circle in time: unhurt")
	_drop(f, pc)


func test_war_banner() -> void:
	var f := _field([&"elite"])
	var ev: Dictionary = f.events[0]
	f.fire_event(ev)
	FieldEventKit.tick(f, ev, 0.1)
	check(ev.enemies[0].statuses.has(Enums.Status.FORTIFIED), "the standing banner covers the pack")
	for i in FieldFights.BANNER_HITS:
		ev.banner.strike()
	check(not ev.banner.live, "it breaks")
	check(ev.banner.break_note() != "", "and says so")
	for e in ev.enemies:
		e.hp = 0.0
	f._process(0.016)
	eq(_done_kinds, [&"elite"], "the pack down: done")
	check(ev.reward_chest is Chest, "their spoils")
	_drop(f)


func test_colour_altar_fills() -> void:
	var f := _field([&"colour"])
	var ev: Dictionary = f.events[0]
	f.fire_event(ev)
	FieldEventKit.tick(f, ev, 0.1)
	eq(ev.fed.size(), 0, "dark while they all stand")
	ev.enemies[0].hp = 0.0
	FieldEventKit.tick(f, ev, 0.1)
	eq(ev.fed.size(), 1, "one down feeds it")
	FieldEventKit.tick(f, ev, 0.1)
	eq(ev.fed.size(), 1, "once")
	for e in ev.enemies:
		e.hp = 0.0
	f._process(0.016)
	eq(_rewards, [[FieldFights.COLOUR_SHARDS, FieldFights.COLOUR_GOLD]], "full, it bursts")
	_drop(f)


func test_rockslide_rocks_and_ore() -> void:
	var f := _field([&"rockslide"])
	var ev: Dictionary = f.events[0]
	FieldFights.slide_tick(f, ev, 5.0, [])
	check(not ev.has("slide"), "nothing falls before the ambush springs")
	FieldFights.slide(ev)
	for i in 200:
		FieldFights.slide_tick(f, ev, 0.05, [])
	eq(ev.slide.sent, FieldFights.SLIDE_ROCKS, "a set number of rocks")
	check(ev.slide.rocks.is_empty(), "all down")
	f.finish_event(ev)
	for i in FieldFights.ORE_HITS:
		ev.ore.strike()
	eq(_rewards, [[FieldFights.ORE_SHARDS, 0]], "the ore pays when it is broken")
	_drop(f)


func test_traveler_thanks() -> void:
	var f := _field([&"traveler"])
	var pc := _player()
	var ev: Dictionary = f.events[0]
	check(not ev.node.enabled and not ev.enemies.is_empty(), "cornered: nobody to talk to yet")
	for e in ev.enemies:
		e.hp = 0.0
	FieldEventKit.tick(f, ev, 0.1)
	check(ev.safe and ev.node.enabled, "safe: now they can thank you")
	var got := []
	f.choice_requested.connect(func(_t, _s, opts): got.append(opts))
	f._gift(ev, pc)
	eq(got[0].size(), FieldEventKit.THANKS.size(), "a choice of thanks")
	got[0][1].action.call()
	check(ev.reward_chest is Chest and _rewards.is_empty(), "the keepsake: a piece, not coins")
	got[0][0].action.call()
	eq(pc.progress.inventory.disk_counts.get(&"hp_disk_a", 0), 0, "one of them, not all")
	_drop(f, pc)


func test_surge_pods() -> void:
	var f := _field([&"surge"])
	var ev: Dictionary = f.events[0]
	var s: BloomSurge = ev.node
	f.fire_event(ev)
	s.tick(BloomSurge.WAVE_EVERY, true)
	eq(s.live_pods(), 1, "the wave leaves a root pod")
	var before := f.event_enemies.size()
	s.tick(BloomSurge.WAVE_EVERY, true)
	eq(f.event_enemies.size(), before + BloomSurge.WAVE_SIZE + 1, "which feeds the next wave")
	var held := s.held
	for i in 2:
		s.pods[0].strike()
	near(s.held, held + BloomSurge.POD_CALM, 0.01, "smashed, it calms the bloom")
	_drop(f)


func test_well_wish() -> void:
	var f := _field([&"well"])
	var pc := _player()
	var ev: Dictionary = f.events[0]
	pc.progress.gold = FieldEventKit.WISH_GOLD - 1
	f.take_well(ev, pc, "wish")
	check(not ev.done, "too little gold: nothing happens, nothing spent")
	eq(pc.progress.gold, FieldEventKit.WISH_GOLD - 1)
	pc.progress.gold = FieldEventKit.WISH_GOLD + 5
	f.take_well(ev, pc, "wish")
	eq(pc.progress.gold, 5, "paid")
	check(ev.done and (ev.has("reward_chest") or ev.has("keeper")), "a chest, or its keeper")
	if ev.has("keeper"):
		ev.keeper.died.emit(ev.keeper)
	check(ev.reward_chest is Chest, "the chest either way")
	_drop(f, pc)


func test_aether_well() -> void:
	var f := _field([&"well"])
	var pc := _player()
	var ev: Dictionary = f.events[0]
	var got := []
	f.choice_requested.connect(func(t, _s, opts): got.append([t, opts]))
	ev.node.interact(pc)
	eq(got.size(), 1, "asks")
	eq(got[0][1].size(), 4, "three gifts and a wish")
	for o in got[0][1].slice(0, 3):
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
