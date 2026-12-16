extends TestCase
## Step 134: dungeon events (GDD 09 "Dungeon events"): the roll (4 of 6 spots, never a backtrack
## spot), forced_events, set_up / fire / pay once per event, the hatching clutch's timer and its
## "none hatched" chest, the rot tide's pool switching on and off above the crates, the stump
## circle, the hermit's half prices, Hard's Elite and the per-mode rewards. Nothing here is saved.

var _rewards: Array = []
var _spawned: Array = []


func _cells(n: int) -> Array:
	var a: Array = []
	for i in n:
		a.append(Vector2i(i * 2, 1))
	return a


func _host(mode: Enums.Mode = Enums.Mode.NORMAL) -> DungeonEvents:
	var h := DungeonEvents.new()
	h.rng.seed = 77
	h.mode = mode
	TestCase.tree.root.add_child(h)
	_rewards = []
	_spawned = []
	h.event_reward.connect(func(s, g, _a): _rewards.append([s, g]))
	h.make_enemy = func(kind, variant, _at):
		_spawned.append([kind, variant])
		return null
	return h


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	TestCase.tree.root.add_child(pc)
	pc.add_to_group("players")
	return pc


func _drop(h: DungeonEvents, pc: PlayerController = null) -> void:
	if pc:
		pc.remove_from_group("players")
		TestCase.tree.root.remove_child(pc)
		pc.free()
	TestCase.tree.root.remove_child(h)
	h.free()


func test_roll_gives_four_of_six_and_never_a_backtrack_spot() -> void:
	var spots := _cells(6)
	var back := [spots[1], spots[4]]
	for s in 60:
		var r := DungeonEventKit.roll(spots, back, rng(s))
		eq(r.size(), 4, "4 of 6 spots (seed %d)" % s)
		var kinds := {}
		var last := -1
		for pick in r:
			check(not back.has(pick.cell), "never a backtrack spot")
			kinds[pick.kind] = true
			var idx := spots.find(pick.cell)
			check(idx > last, "reading order")
			last = idx
		eq(kinds.size(), 4, "four different kinds")
	eq(DungeonEventKit.roll(spots, [spots[0], spots[1], spots[2], spots[3]], rng(1)).size(), 2, "only eligible spots count")


func test_roll_is_seeded_and_uses_every_kind_over_many_runs() -> void:
	var spots := _cells(6)
	eq(DungeonEventKit.roll(spots, [], rng(5)), DungeonEventKit.roll(spots, [], rng(5)), "same seed, same roll")
	var seen := {}
	for s in 80:
		for pick in DungeonEventKit.roll(spots, [], rng(s)):
			seen[pick.kind] = true
	eq(seen.size(), DungeonEventKit.KINDS.size(), "every kind comes up")


func test_forced_events_are_taken_literally() -> void:
	var spots := _cells(6)
	var r := DungeonEventKit.roll(spots, [spots[1]], rng(), [&"tide", &"", &"hermit"])
	eq(r.size(), 2, "the empty slot is skipped, the rest unfilled")
	eq(r[0].kind, &"tide", "first")
	eq(r[1].kind, &"hermit", "third spot, even beside a backtrack spot")
	eq(r[1].cell, spots[2], "its cell")


func test_build_finds_the_layout_spots() -> void:
	var h := _host()
	var lay := TileLayout.new(["###########", "#e.e.e.e.e#", "#....e....#", "###########"], 5, 0.0)
	h.forced_events = [&"stumps", &"", &"hermit"]
	h.build(lay)
	eq(lay.find("e").size(), 6, "six spots in the map")
	eq(h.events.size(), 2, "forced: two events")
	eq(h.events[0].kind, &"stumps", "reading order")
	eq(h.events[0].at, lay.center_v(lay.find("e")[0]), "at the cell's middle")
	var h2 := _host()
	h2.backtrack_cells = [lay.find("e")[0]]
	h2.build(lay)
	eq(h2.events.size(), 4, "rolled: four events")
	for ev in h2.events:
		check(ev.cell != lay.find("e")[0], "not the backtrack spot")
	_drop(h)
	_drop(h2)


func test_every_event_sets_up_fires_and_pays_once() -> void:
	for kind in DungeonEventKit.KINDS:
		var h := _host()
		var pc := _player()
		pc.global_position = Vector3(100, 0, 100)
		h.who = [pc]
		var ev := h.add_event(kind, Vector3(0, 0, 0))
		h.fire_event(ev)
		h.fire_event(ev)
		h.finish_event(ev, pc)
		h.finish_event(ev, pc)
		eq(ev.calls, {"set_up": 1, "fire": 1, "pay": 1}, "%s runs each once" % kind)
		check(ev.done and ev.fired, "%s is fired and done" % kind)
		check(ev.text != "", "%s says what it is" % kind)
		_drop(h, pc)


func test_hatching_clutch_hatches_after_twenty_seconds() -> void:
	var h := _host()
	var ev := h.add_event(&"clutch", Vector3.ZERO)
	h.fire_event(ev)
	for c in ev.clusters:
		c.advance(Tuning.DEVENT_CLUTCH_SECONDS - 0.5)
		check(c.is_live(), "still pulsing at 19.5 s")
	check(not DungeonEventKit.is_done(h, ev), "not done while pulsing")
	for c in ev.clusters:
		c.advance(1.0)
	eq(ev.hatched, ev.clusters.size(), "all hatched at 20 s")
	h.finish_event(ev)
	eq(h.chests.size(), 0, "a hatched clutch leaves no chest")
	_drop(h)


func test_smashed_clutch_pays_a_chest() -> void:
	var h := _host()
	var ev := h.add_event(&"clutch", Vector3.ZERO)
	h.fire_event(ev)
	for c in ev.clusters:
		check(c.smash(), "smashed")
	check(DungeonEventKit.is_done(h, ev), "all smashed: done")
	h.finish_event(ev)
	eq(h.chests.size(), 1, "none hatched: a chest")
	eq(_rewards.size(), 1, "shards paid once")
	eq(_rewards[0][0], h.scaled(DungeonEventKit.CLUTCH_SHARDS), "the shards")
	_drop(h)


func test_one_hatched_means_no_chest() -> void:
	var h := _host()
	var ev := h.add_event(&"clutch", Vector3.ZERO)
	h.fire_event(ev)
	ev.clusters[0].hatch_now()
	ev.clusters[1].smash()
	ev.clusters[2].smash()
	h.finish_event(ev)
	eq(h.chests.size(), 0, "one hatched: no chest")
	_drop(h)


func test_rot_bloom_holds_through_waves_and_pulses() -> void:
	var h := _host()
	var pc := _player()
	var ev := h.add_event(&"bloom", Vector3.ZERO)
	pc.global_position = Vector3(2, 0, 0)
	h.who = [pc]
	h.advance(0.1)   # near: it starts
	check(ev.fired, "started when a player came near")
	for i in 55:
		h.advance(0.5)
	check(ev.done, "done after the hold")
	eq(ev.waves, 2, "two waves")
	check(ev.clouds.size() >= 2, "spore pulses went off (%d)" % ev.clouds.size())
	eq(pc.progress.inventory.materials.get(DungeonEventKit.BLOOM_MATERIAL, 0), 1, "a material")
	eq(ev.calls.pay, 1, "paid once")
	# Standing outside the ring holds nothing.
	var ev2 := h.add_event(&"bloom", Vector3(60, 0, 0))
	pc.global_position = Vector3(60 + Tuning.DEVENT_BLOOM_RADIUS + 3.0, 0, 0)
	h.fire_event(ev2)
	for i in 10:
		h.advance(1.0)
	near(ev2.held, 0.0, 0.0001, "the clock only runs inside the ring")
	_drop(h, pc)


func test_cocoon_needs_the_guard_down_then_pays() -> void:
	var h := _host()
	var pc := _player()
	var ev := h.add_event(&"cocoon", Vector3.ZERO)
	var kinds: Array = []
	for s in _spawned:
		kinds.append(s[0])
	check(kinds.count("Rootstalker") == 3 and kinds.has("Gristlehop"), "a Rootstalker pack guards it: %s" % str(kinds))
	pc.global_position = Vector3(100, 0, 0)
	h.who = [pc]
	var g := GDScript.new()
	g.source_code = "extends Node3D\nfunc is_dead() -> bool:\n\treturn false\n"
	g.reload()
	var guard: Node3D = g.new()   # a live guard (is_dead() false) until it is freed
	ev.enemies.append(guard)
	DungeonEventKit.tick(h, ev, 0.1)
	check(not ev.prop.enabled, "the guard stands: the cocoon is shut")
	guard.free()
	DungeonEventKit.tick(h, ev, 0.1)
	check(ev.prop.enabled, "the guard is down: the cocoon can be cut")
	ev.prop.interact(pc)
	check(ev.done, "cut free")
	eq(pc.progress.inventory.disk_count(&"cure_disk"), DungeonEventKit.COCOON_DISKS, "Cure disks")
	check(String(ev.lore) != "", "a line of lore")
	eq(_rewards[0][1], h.scaled(DungeonEventKit.COCOON_GOLD), "gold")
	_drop(h, pc)


func test_rot_tide_floods_for_thirty_seconds_and_the_crates_are_safe() -> void:
	var h := _host()
	var ev := h.add_event(&"tide", Vector3.ZERO)
	var pool: FloorHazard = ev.pool
	check(not pool.active, "dry before the surge")
	h.fire_event(ev)
	eq(ev.phase, "warn", "warning first")
	check(ev.flood.visible, "the red flood plane shows")
	h.advance(Tuning.DEVENT_TIDE_WARN - 0.1)
	check(not pool.active, "still dry during the warning")
	h.advance(0.2)
	check(pool.active, "the pool is on after the warning")
	eq(ev.phase, "live", "live")
	check(not ev.flood.visible, "the warning plane is gone")
	check(pool.covers(Vector3(8, 0, 0)), "the floor is flooded")
	var top: Vector3 = ev.top
	check(not pool.covers(top), "the top crate is above the flood")
	check(not pool.covers(ev.course.position + ev.course.platforms[1].position), "so is the middle crate")
	check(pool.covers(ev.course.position + ev.course.platforms[0].position), "the first crate is not high enough")
	h.advance(Tuning.DEVENT_TIDE_SECONDS - 1.0)
	check(pool.active and not ev.done, "still flooded at 29 s")
	h.advance(2.0)
	check(not pool.active, "the pool is off after 30 s")
	check(ev.done, "done once the pool is off and the fight over")
	eq(h.chests.size(), 1, "a chest")
	near(h.chests[0].position.y, top.y + 0.08, 0.01, "on the crates")
	eq(ev.course.validate(), [] as Array[String], "the crates follow the jump sizing rules")
	_drop(h)


func test_stump_circle_has_one_of_each_tell() -> void:
	for s in 12:
		var h := _host()
		h.rng.seed = s
		var ev := h.add_event(&"stumps", Vector3.ZERO)
		var roles: Array = ev.roles.duplicate()
		roles.sort()
		eq(roles, ["cache", "empty", "hollow"], "one cache, one Hollowstump, one empty")
		_drop(h)


func test_stump_cache_pays_and_the_hollow_fights_first() -> void:
	var h := _host()
	var pc := _player()
	var ev := h.add_event(&"stumps", Vector3.ZERO)
	var hollow: int = ev.roles.find("hollow")
	var empty: int = ev.roles.find("empty")
	ev.props[empty].interact(pc)
	check(not ev.props[empty].enabled and not ev.done, "the empty stump holds nothing")
	ev.props[hollow].interact(pc)
	check(ev.fighting and not ev.props[hollow].enabled, "the Hollowstump wakes")
	DungeonEventKit.tick(h, ev, 0.1)
	check(not ev.props[ev.cache_i].enabled, "no digging while the guardian stirs")
	var dead := Node3D.new()
	ev.hollow_enemy = dead
	ev.hollow_made = true
	dead.free()
	DungeonEventKit.tick(h, ev, 0.1)
	check(ev.props[ev.cache_i].enabled, "after the fight the cache opens")
	ev.props[ev.cache_i].interact(pc)
	check(ev.done, "cache found")
	eq(_rewards.size(), 1, "paid once")
	_drop(h, pc)


func test_hermit_sells_at_half_price_and_pays_once() -> void:
	var h := _host()
	var pc := _player()
	pc.progress.gold = 5000
	var ev := h.add_event(&"hermit", Vector3.ZERO)
	var shop: Shop = ev.shop
	check(shop.entries.size() >= 3, "a few wares")
	for e in shop.entries:
		eq(e.price, maxi(1, roundi(e.was * Tuning.DEVENT_HERMIT_DISCOUNT)), "%s at half" % e.name)
	eq(shop.entries[0].name, "Cure Disk", "antidotes first")
	var asked: Array = []
	h.shop_requested.connect(func(e, _p): asked.append(e))
	ev.prop.interact(pc)
	eq(asked.size(), 1, "using him opens the shop")
	eq(h.trade_buy(ev, pc, shop.entries[0]), "", "bought")
	check(ev.done, "the first purchase completes it")
	eq(h.trade_buy(ev, pc, shop.entries[0]), "", "and he keeps selling")
	eq(ev.calls.pay, 1, "paid once")
	check(pc.progress.gold < 5000, "gold spent")
	_drop(h, pc)


func test_hard_adds_an_elite_to_the_fight_events() -> void:
	for mode in [Enums.Mode.NORMAL, Enums.Mode.HARD]:
		var h := _host(mode)
		var pc := _player()
		pc.global_position = Vector3(2, 0, 0)
		h.who = [pc]
		var ev := h.add_event(&"bloom", Vector3.ZERO)
		var co := h.add_event(&"cocoon", Vector3(60, 0, 0))
		h.fire_event(ev)
		for i in 40:
			h.advance(1.0)
		var elites := 0
		for s in _spawned:
			if s[1] == Enums.Variant.ELITE:
				elites += 1
		eq(elites, 3 if mode == Enums.Mode.HARD else 0, "elites in %d" % mode)
		eq(co.get("elites", 0), 1 if mode == Enums.Mode.HARD else 0, "the cocoon's pack")
		_drop(h, pc)


func test_rewards_scale_per_mode() -> void:
	eq(Tuning.DEVENT_REWARD_MULT.size(), Enums.Mode.size(), "one multiplier per mode")
	var last := 0
	for m in Enums.Mode.size():
		var h := _host(m)
		var n := h.scaled(100)
		check(n >= last, "rewards never shrink with the mode")
		last = n
		_drop(h)


func test_fight_waves_come_from_the_gloamfen_set() -> void:
	var set: Dictionary = Encounter.SETS.gloamfen
	var allowed: Array = set.packs + set.more
	var ids: Array = []
	for k in DungeonEventKit.RECIPES:
		var v = DungeonEventKit.RECIPES[k]
		ids.append_array(v if v is Array else [v])
	for id in ids:
		check(allowed.has(id), "%s is a gloamfen recipe" % id)
		check(Encounter.RECIPES.has(id), "%s exists" % id)
