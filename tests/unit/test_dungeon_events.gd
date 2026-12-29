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
	for kind in DungeonEventKit.KINDS + WanderEvents.KINDS:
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
	check(kinds.count("Rootstalker") == 3 + Tuning.extra_bodies(&"dungeon") and kinds.has("Gristlehop"), "a Rootstalker pack guards it: %s" % str(kinds))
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
	check(pool.covers(Vector3(6.8, 0, 6.8)), "the floor is flooded, corner to corner")
	check(not pool.covers(Vector3(8, 0, 0)), "and not past the alcove's wall")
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


func test_stump_circle_hides_one_of_each() -> void:
	for s in 12:
		var h := _host()
		h.rng.seed = s
		var ev := h.add_event(&"stumps", Vector3.ZERO)
		var roles: Array = ev.roles.duplicate()
		roles.sort()
		eq(roles, ["cache", "empty", "hollow"], "one cache, one Hollowstump, one empty")
		_drop(h)


## Runs the shell game to the end: the gold shows, the stumps trade places, then you pick.
func _shuffle_stumps(h: DungeonEvents, ev: Dictionary) -> void:
	h.fire_event(ev)
	h.advance(0.1)
	check(ev.glint.visible and ev.props.all(func(p): return not p.enabled), "the gold shows and nothing can be picked yet")
	for i in 600:
		if ev.phase == "pick":
			break
		h.advance(0.05)


func test_stumps_trade_places_and_the_gold_goes_with_its_own() -> void:
	for mode in [Enums.Mode.NORMAL, Enums.Mode.HARD]:
		var h := _host(mode)
		var ev := h.add_event(&"stumps", Vector3.ZERO)
		var spots: Array = ev.props.map(func(p): return p.position)
		_shuffle_stumps(h, ev)
		eq(ev.phase, "pick", "the game ends in a pick")
		eq(ev.swaps, DungeonEventKit.STUMP_SWAPS + mode, "one more swap a mode")
		check(not ev.glint.visible and ev.props.all(func(p): return p.enabled), "all three look alike")
		for p in ev.props:
			check(spots.any(func(q): return q.distance_to(p.position) < 0.01), "each stands on one of the three spots")
		near(ev.cache_at.distance_to(ev.props[ev.cache_i].position), 0.0, 0.01, "the cache is under its own stump")
		_drop(h)


func test_stump_cache_pays_and_the_hollow_fights_first() -> void:
	var h := _host()
	var pc := _player()
	var ev := h.add_event(&"stumps", Vector3.ZERO)
	_shuffle_stumps(h, ev)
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


# --- Step 264 (HR-0): sealed rooms and lasting injuries (GDD 09 "Hidden-room events") -------------

## Three `e` spots, then two sealed rooms ("?"), each a 3-cell row behind a one-cell neck.
const SEALED_MAP := [
	"#########",
	"#e.e.e..#",
	"#.......#",
	"##?###?##",
	"#???#???#",
	"#########",
]


func _sealed_host(forced: Array) -> DungeonEvents:
	var h := _host()
	h.forced_events = forced
	h.build(TileLayout.new(SEALED_MAP, 4, 0.0))
	return h


func test_sealed_rooms_parse() -> void:
	var lay := TileLayout.new(SEALED_MAP, 4, 0.0)
	var rooms := lay.sealed_rooms()
	eq(rooms.size(), 2, "two sealed rooms")
	eq(rooms[0].mouth, Vector2i(2, 3), "reading order: the west one first")
	eq(rooms[0].front, Vector2i(2, 2), "its wall faces the corridor")
	eq(rooms[0].dir, Vector2i.UP)
	eq(rooms[1].cells.size(), 4, "neck and three cells")


func test_unrolled_rooms_stay_sealed() -> void:
	var h := _sealed_host(["", "", ""])   # forced, nothing past the e spots: no room rolls
	var pc := _player()
	h.who = [pc]
	eq(h.sealed.size(), 2, "both rooms listed")
	for room in h.sealed:
		check(not room.rolled, "unrolled")
		pc.global_position = h.layout.center_v(room.front)
		h.advance(0.1)
		h.advance(Tuning.SEALED_TELL + 1.0)
		var w: SealedWall = room.wall
		eq(w.state, &"sealed", "standing in front of an unrolled wall does nothing")
		check(not room.open and not h.sealed_open_at(room.mouth), "still shut")
		check(not w.is_in_group("breakables") and not w.is_in_group(ShotBreak.GROUP), "blows can't open it")
	eq(h.chests.size(), 0, "no chest behind a sealed wall")
	check(h.events.all(func(ev): return not ev.has("cells")), "sealed rooms never join the event marks")
	_drop(h, pc)


func test_sealed_roll_opens_one_or_two() -> void:
	var counts := {}
	for s in 40:
		var h := _host()
		h.rng.seed = s
		h.build(TileLayout.new(SEALED_MAP, 4, 0.0))
		var n := h.sealed.filter(func(r): return r.rolled).size()
		check(n >= 1 and n <= 2, "1-2 rooms a run (seed %d: %d)" % [s, n])
		counts[n] = true
		_drop(h)
	check(counts.has(1) and counts.has(2), "both counts happen")


func test_forced_room_opens_after_its_tell() -> void:
	var h := _sealed_host(["", "", "", &"cache", ""])
	var pc := _player()
	h.who = [pc]
	var opened := []
	h.sealed_opened.connect(func(r): opened.append(r))
	var room: Dictionary = h.sealed[0]
	check(room.rolled and not h.sealed[1].rolled, "the forced entry past the e spots picks room 1 only")
	pc.global_position = Vector3(500, 0, 500)
	h.advance(1.0)
	eq(room.wall.state, &"sealed", "nobody near: shut")
	pc.global_position = h.layout.center_v(room.front)
	h.advance(0.1)
	eq(room.wall.state, &"opening", "the tell starts in front of it")
	h.advance(Tuning.SEALED_TELL * 0.5)
	check(not room.open and h.chests.is_empty(), "nothing opens during the tell")
	h.advance(Tuning.SEALED_TELL)
	check(room.open and room.wall.is_open() and h.sealed_open_at(room.mouth), "the wall falls after the tell")
	eq(h.chests.size(), 1, "HR-0's placeholder: one chest")
	check(h.chests[0].position.distance_to(room.at) < 0.01, "in the room's middle")
	h.advance(5.0)
	eq(opened.size(), 1, "opens once")
	eq(h.sealed[1].wall.state, &"sealed", "the other room stays shut")
	_drop(h, pc)


func test_the_hollow_reveals_a_sealed_room_only_as_you_walk_in() -> void:
	var d := BlightrootHollow.new()
	d._build()
	d._seal_rooms()
	var e_spots := d.layout.find("e").size()
	var forced: Array = []
	forced.resize(e_spots)
	forced.fill("")
	forced.append(&"cache")
	d.forced_events = forced
	d._build_events()
	var pc := _player()
	d.events.who = [pc]
	eq(d.events.sealed.size(), 2, "the Hollow has two sealed rooms")
	var room: Dictionary = d.events.sealed[0]
	check(room.rolled, "forced open")
	var inner: Array = room.cells.filter(func(c): return c != room.mouth)
	var on_map := func() -> Array: return _shown(d, room)
	eq(on_map.call().size(), 0, "sealed: off the map")
	var mm := Minimap.new()
	mm.rects = d.map_rects
	var front: Vector3 = d.layout.center_v(room.front)
	mm.reveal_around(Vector2(front.x, front.z))
	check(d.is_blocked(room.mouth), "the bot's paths go round it")
	pc.global_position = front
	d.events.advance(0.1)
	mm.reveal_around(Vector2(front.x, front.z))
	eq(on_map.call().size(), 0, "still off the map during the tell")
	d.events.advance(Tuning.SEALED_TELL + 0.1)
	check(room.open and not d.is_blocked(room.mouth), "open")
	check(on_map.call().size() > 0, "back on the map once open")
	mm.reveal_around(Vector2(front.x, front.z))
	for c in inner:
		var p: Vector3 = d.layout.center_v(c)
		if p.distance_to(front) > Minimap.REVEAL_RADIUS + 0.5:
			check(not mm.revealed.has(Minimap.cell_of(Vector2(p.x, p.z))), "the far cells wait until you walk in")
	mm.reveal_around(Vector2(room.at.x, room.at.z))
	var mid := Minimap.cell_of(Vector2(room.at.x, room.at.z))
	check(mm.revealed.has(mid), "walking in uncovers it")
	check(not d.events.sealed[1].open and d.is_blocked(d.events.sealed[1].mouth), "the unrolled one stays rock")
	mm.free()
	pc.remove_from_group("players")
	TestCase.tree.root.remove_child(pc)
	pc.free()
	d.free()


## The map shapes of a sealed room that the minimap draws (not hidden).
func _shown(d: DungeonBase, room: Dictionary) -> Array:
	var out := []
	for r in d.map_rects:
		var c := d.layout.cell_of(Vector3(r.rect.get_center().x, 0, r.rect.get_center().y))
		if not r.get("hidden", false) and room.cells.has(c):
			out.append(r)
	return out


func test_hollow_sealed_rooms_sit_off_the_route() -> void:
	var d := BlightrootHollow.new()
	d._build()
	var rooms := d.layout.sealed_rooms()
	eq(rooms.size(), 2, "two sealed rooms in the Hollow")
	var route_cells := {}
	for step in d.route():
		route_cells[d.layout.cell_of(step.at)] = true
	for room in rooms:
		for c in room.cells:
			check(not route_cells.has(c), "no route stop inside a sealed room")
		check(not route_cells.has(room.front), "no route stop at its wall")
		for b in d.event_backtrack:
			check((room.front - b).length() > 2.0, "not by a backtrack spot")
		eq(d.layout.at(room.front.x, room.front.y), ".", "opens off plain floor")
	d.free()


## Step 534: every dungeon has its sealed rooms: a neck and a 3x3 body, off the route and the backtrack spots, opening
## onto plain floor, touching nothing else, and shut to the bot's paths until they open.
func test_every_dungeon_has_sealed_rooms_off_the_route() -> void:
	for made in [[DrownedSpire, 2], [Crucible, 2], [DawnSanctum, 2], [MoonwellSanctum, 2], [StarfallSanctum, 2], [OrreryCitadel, 3]]:
		var d: DungeonBase = made[0].new()
		TestCase.tree.root.add_child(d)
		var who: String = d.get_script().get_global_name()
		var rooms := d.layout.sealed_rooms()
		eq(rooms.size(), made[1], "%s: its rooms" % who)
		var route_cells := {}
		for step in d.route():
			for key in ["at", "to"]:
				if step.get(key) is Vector3:
					route_cells[d.layout.cell_of(step[key])] = true
		for room in rooms:
			eq(room.cells.size(), 10, "%s: a neck and a 3x3 body" % who)
			eq(d.layout.at(room.front.x, room.front.y), ".", "%s: opens off plain floor" % who)
			check(not route_cells.has(room.front), "%s: no route stop at its wall" % who)
			for b in d.event_backtrack:
				check((room.front - b).length() > 2.0, "%s: not by a backtrack spot" % who)
			for c in room.cells:
				check(not route_cells.has(c), "%s: no route stop inside" % who)
				check(d.is_blocked(c), "%s: shut to walkers" % who)
				for off in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					var n: Vector2i = c + off
					if not room.cells.has(n) and n != room.front:
						check(not d.layout.is_floor(n.x, n.y), "%s: one way in (%s)" % [who, n])
			var course := RiftPocket.build_course(room)
			eq(course.validate(), [], "%s: the rift's jumps can be made" % who)
			course.free()
		d.free()


func test_the_sealed_roll_remembers_what_you_had() -> void:
	EventStage._seen = {}
	EventStage.remember = true
	var seen := {}
	for run in 5:
		var h := _host()
		h.rng.seed = 900 + run
		h.build(TileLayout.new(SEALED_MAP, 4, 0.0))
		for room in h.sealed:
			if room.rolled:
				seen[room.kind] = true
		_drop(h)
	EventStage.remember = false
	EventStage._seen = {}
	eq(seen.size(), DungeonEventKit.SEALED_KINDS.size(), "five runs show every kind of room, quicksand too")


func test_spawns_stay_out_of_shut_rooms_and_in_open_ones() -> void:
	var h := _sealed_host(["", "", "", &"cache", ""])
	var room: Dictionary = h.sealed[0]
	check(not h.open_at(room.at), "a shut room is rock to an event's spawns")
	h.open_sealed(room)
	room.wall.state = &"open"
	check(h.open_at(h.layout.center_v(room.cells[-1])), "an open one is floor")
	var c := h.layout.cell_of(h.settle(h.layout.center_v(room.cells[-1]) + Vector3(2.4, 0, 2.4)))
	check(room.cells.has(c), "what it calls up stays in it")
	_drop(h)


func test_each_dungeon_sets_den_and_sand_of_its_own() -> void:
	for key in ["saltmere", "gloamfen", "aetherworks", "skyreach"]:
		var h := _sealed_host(["", "", "", "", ""])
		h.set_key = key
		check(not SliceContent.enemy_data(BeastsDen.style(h).elite).is_empty(), "%s: its den's Elite exists" % key)
		check(not SliceContent.enemy_data(SinkingSands.look(h).foe).is_empty(), "%s: its burrower exists" % key)
		_drop(h)


func _den_of(key: String) -> Array:
	var h := _sealed_host(["", "", "", &"den", ""])
	h.set_key = key
	h.make_enemy = Callable()
	var pc := _player()
	h.who = [pc]
	var room: Dictionary = h.sealed[0]
	pc.global_position = h.layout.center_v(room.front)
	h.advance(0.1)
	h.advance(Tuning.SEALED_TELL + 0.1)
	return [h, pc, room]


func test_crucible_den_sweeps_a_beam_you_can_jump() -> void:
	var a := _den_of("aetherworks")
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	var b: Dictionary = room.den.beam
	eq(BeastsDen.elite_of(room).kind, "Voltoad")
	check(b != null and room.den.pool_r == 0.0, "a beam, no pool")
	for high in [false, true]:
		for w in room.den.vents:
			w.t = -1000.0
		b.t = Tuning.DEN_BEAM_REST
		pc.global_position = h.layout.center_v(room.front)
		h.advance(0.01)
		check(b.line != null and b.state == &"warn", "a red line first")
		var hp := pc.hp
		pc.global_position = room.den.pool_at + BeastsDen._beam_dir(b, 0.0) * 4.0 + Vector3(0, 1.2 if high else 0.0, 0)
		h.advance(Tuning.DEN_VENT_WARN * 0.9)
		eq(pc.hp, hp, "the line doesn't hurt")
		h.advance(Tuning.DEN_VENT_WARN * 0.2)
		h.advance(0.02)
		eq(pc.hp < hp, not high, "the beam hurts at the feet, and passes under a jump")
		hp = pc.hp
		h.advance(0.02)
		eq(pc.hp, hp, "once a sweep")
		h.advance(Tuning.DEN_BEAM_SWEEP)
		check(b.state == &"rest" and b.arc == null and b.line == null, "then it rests")
		eq(b.way, 1.0 if high else -1.0, "and turns back the other way")
	_den_drop(h, pc, room)


func test_skyreach_stars_fall_inside_the_room() -> void:
	var a := _den_of("skyreach")
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	for i in 12:
		for v in room.den.vents:
			if v.warn != null:
				v.warn.queue_free()
				v.warn = null
			v.t = Tuning.DEN_VENT_REST
		pc.hp = pc.max_hp
		h.advance(0.01)
		for v in room.den.vents:
			var c := h.layout.cell_of(v.at)
			check(room.cells.has(c) and c != room.mouth, "a star's circle lies in the room")
	_den_drop(h, pc, room)


func test_lasting_injury_holds_until_you_leave() -> void:
	var st := StatusEffects.new()
	st.add_lasting(&"injury")
	st.add_lasting(&"injury")
	near(st.move_mult(), Tuning.LASTING_INJURIES[&"injury"].move, 0.0001, "-15% move speed")
	eq(st.entries().filter(func(e): return e.kind == &"injury").size(), 1, "one entry per effect")
	check(st.entries().any(func(e): return e.kind == &"injury" and e.has("lasting") and e.icon == "st_injury"),
		"a HUD trait")
	st.apply(Enums.Status.CHILL)
	st.clear_debuffs()
	st.cleanse_one()
	check(st.lasting.has(&"injury"), "no cure clears it")
	st.add_lasting(&"sand_choked")
	near(st.attack_speed_mult(), Tuning.LASTING_INJURIES[&"sand_choked"].attack_speed)
	st.add_lasting(&"no_such_thing")
	eq(st.lasting.size(), 2, "only known injuries")
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	pc.in_dungeon = true
	pc.statuses.add_lasting(&"injury")
	pc.in_dungeon = true
	check(pc.statuses.lasting.has(&"injury"), "holds while inside")
	pc.in_dungeon = false
	check(pc.statuses.lasting.is_empty(), "leaving the dungeon clears it")
	near(pc.statuses.move_mult(), 1.0)
	pc.free()


# --- Step 266 (HR-1): the Cave-in vault (GDD 09 "Hidden-room events") --------------------------------

## The first room forced to a vault, its wall opened with a player at the front. Returns [h, pc, room].
func _vault() -> Array:
	var h := _sealed_host(["", "", "", &"vault", ""])
	var pc := _player()
	h.who = [pc]
	var room: Dictionary = h.sealed[0]
	pc.global_position = h.layout.center_v(room.front)
	h.advance(0.1)
	h.advance(Tuning.SEALED_TELL + 0.1)
	return [h, pc, room]


## Steps the events' clock by `seconds` in small ticks, keeping the player alive.
func _run(h: DungeonEvents, pc: PlayerController, seconds: float, step := 0.1) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		h.advance(step)
		pc.hp = pc.max_hp
		t += step


func test_vault_rolls_in_place_of_the_placeholder() -> void:
	check(DungeonEventKit.SEALED_KINDS.has(&"vault"), "the vault is in the sealed roll")
	check(not DungeonEventKit.SEALED_KINDS.has(&"cache"), "the placeholder left the roll")


func test_vault_waits_for_the_first_chest() -> void:
	var a := _vault()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	check(room.open and room.has("vault"), "the wall fell on a vault")
	var n: int = room.vault.chests.size()
	check(n >= Tuning.VAULT_CHESTS[0] and n <= Tuning.VAULT_CHESTS[1], "3-5 chests (%d)" % n)
	for c in room.vault.chests:
		check(room.cells.has(h.layout.cell_of(c.position)) and h.layout.cell_of(c.position) != room.mouth,
			"every chest inside the room, none in the neck")
	pc.global_position = room.at
	_run(h, pc, Tuning.VAULT_COLLAPSE + 5.0, 0.5)
	check(not room.vault.started and not room.vault.sealed, "no collapse before a lid comes up")
	eq(room.vault.rocks.size(), 0, "no rocks")
	eq(room.vault.hits, 0, "nothing hurt")
	check(pc.statuses.lasting.is_empty(), "no injury")
	_drop(h, pc)


func test_vault_rocks_warn_before_they_hurt() -> void:
	var a := _vault()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	pc.global_position = room.at
	room.vault.chests[0].interact(pc)
	check(room.vault.started, "the first lid starts the collapse")
	eq(_rewards.size(), 1, "the chest's share pays")
	h.advance(Tuning.VAULT_ROCK_EVERY)
	eq(room.vault.rocks.size(), 1, "a rock is marked")
	var rock: Dictionary = room.vault.rocks[0]
	check(is_instance_valid(rock.ring), "its red circle is on the ground")
	pc.global_position = rock.at
	var hp := pc.hp
	h.advance(Tuning.VAULT_ROCK_WARN * 0.8)
	eq(room.vault.hits, 0, "nothing lands during the warning")
	eq(pc.hp, hp, "no damage while the circle closes")
	h.advance(Tuning.VAULT_ROCK_WARN * 0.3)
	check(room.vault.hits >= 1, "the rock lands on whoever stayed")
	check(not room.vault.rocks.has(rock), "and its circle is gone")
	_drop(h, pc)


func test_vault_seals_on_time() -> void:
	var a := _vault()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	room.vault.chests[0].interact(pc)
	pc.global_position = h.layout.center_v(room.front) - Vector3(room.dir.x, 0, room.dir.y) * -2.0
	_run(h, pc, Tuning.VAULT_COLLAPSE - Tuning.VAULT_FINAL_WARN - 0.2)
	check(room.vault.final == null, "no final circle yet")
	_run(h, pc, 0.4)
	check(room.vault.final != null, "the final fall is marked %.0f s ahead" % Tuning.VAULT_FINAL_WARN)
	_run(h, pc, Tuning.VAULT_FINAL_WARN - 0.4)
	check(not room.vault.sealed, "still open just before the end")
	_run(h, pc, 0.3)
	check(room.vault.sealed and room.vault.plug != null, "sealed at %.0f s" % Tuning.VAULT_COLLAPSE)
	check(room.vault.rocks.is_empty() and room.vault.final == null, "no warnings left over")
	_drop(h, pc)


func test_vault_traps_you_inside() -> void:
	var a := _vault()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	pc.global_position = room.at
	room.vault.chests[0].interact(pc)
	var shut: int = room.vault.chests.size() - 1
	pc.global_position = h.layout.center_v(room.mouth)   # in the neck: still inside
	_run(h, pc, Tuning.VAULT_COLLAPSE + 0.2)
	check(room.vault.trapped.has(pc), "caught inside")
	check(pc.global_position.distance_to(h.layout.center_v(room.front)) < 0.5, "dug out at the entrance")
	check(pc.statuses.lasting.has(&"injury"), "with a lasting Injury")
	eq(pc.statuses.lasting.size(), 1, "only that one")
	var lost: Array = room.vault.chests.filter(func(c): return c.get_meta("lost", false))
	eq(lost.size(), shut, "every unopened chest is lost")
	check(lost.all(func(c): return not c.enabled and c.map_icon() == ""), "and can't be opened or seen on the map")
	eq(CaveInVault.opened_count(room), 1, "the opened one stays yours")
	_drop(h, pc)


func test_vault_leaving_in_time_costs_nothing() -> void:
	var a := _vault()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	pc.global_position = room.at
	for c in room.vault.chests:
		c.interact(pc)
	eq(_rewards.size(), room.vault.chests.size(), "each chest pays its share")
	var out: Vector3 = h.layout.center_v(room.front)
	pc.global_position = out
	_run(h, pc, Tuning.VAULT_COLLAPSE + 1.0)
	check(room.vault.sealed, "sealed behind you")
	check(room.vault.trapped.is_empty() and pc.statuses.lasting.is_empty(), "no injury")
	check(pc.global_position.distance_to(out) < 0.01, "not moved")
	eq(CaveInVault.opened_count(room), room.vault.chests.size(), "every chest kept")
	_drop(h, pc)


func test_vault_rewards_scale_per_mode() -> void:
	var h := _host(Enums.Mode.HARD)
	eq(h.scaled(Tuning.VAULT_CHEST_SHARDS), roundi(Tuning.VAULT_CHEST_SHARDS * Tuning.DEVENT_REWARD_MULT[Enums.Mode.HARD]),
		"shards per chest scale by DEVENT_REWARD_MULT")
	_drop(h)


# --- Step 270 (HR-3): Sinking sands (GDD 09 Hidden-room events, GDD 14 Quicksand) -------------------

func _sands() -> Array:
	var h := _sealed_host(["", "", "", &"sands", ""])
	var pc := _player()
	h.who = [pc]
	var room: Dictionary = h.sealed[0]
	pc.global_position = h.layout.center_v(room.front)
	h.advance(0.1)
	h.advance(Tuning.SEALED_TELL + 0.1)
	return [h, pc, room]


## A cell of the room that is neither the neck nor the plinth's, with its centre clear of every slab.
func _bare_sand(h: DungeonEvents, room: Dictionary) -> Vector3:
	var best := Vector3.ZERO
	var far := -1.0
	for c in room.cells:
		if c == room.mouth:
			continue
		var at := h.layout.center_v(c) + Vector3(2.0, 0, 2.0)
		var d := 99.0
		for s in room.sands.slabs:
			d = minf(d, at.distance_to(s.at))
		d = minf(d, at.distance_to(room.plinth_at))
		if d > far:
			far = d
			best = at
	return best


func test_sands_roll_and_the_wall_opens_on_a_sandfall() -> void:
	check(DungeonEventKit.SEALED_KINDS.has(&"sands"), "sinking sands is in the sealed roll")
	var a := _sands()
	var h: DungeonEvents = a[0]
	var room: Dictionary = a[2]
	check(room.open and room.has("sands"), "the wall fell on the sands")
	check(room.sands.fall != null, "with a sandfall")
	eq(room.sands.hazards.size(), room.cells.size() - 1, "quicksand over every cell but the neck")
	check(room.sands.hazards.all(func(hz): return hz.kind == FloorHazard.Kind.SAND), "all of it quicksand")
	check(room.sands.slabs.size() >= 1 and room.sands.plinth != null, "slabs and a plinth")
	check(room.sands.chest != null and not room.sands.chest.opened, "the plinth chest waits")
	_run(h, a[1], SinkingSands.SANDFALL_TIME + 0.5)
	check(room.sands.fall == null, "the sandfall thins away")
	_drop(h, a[1])


func test_sink_meter_fills_standing_and_bleeds_moving() -> void:
	var a := _sands()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	pc.global_position = _bare_sand(h, room)
	_run(h, pc, Tuning.SAND_SINK_TIME * 0.5)
	var m := SinkingSands.sink_meter(room, pc)
	check(absf(m - 0.5) < 0.1, "half full after half the time (%.2f)" % m)
	pc.velocity = Vector3(Tuning.SAND_MOVE_SPEED * 2.0, 0, 0)
	_run(h, pc, 0.5)
	check(SinkingSands.sink_meter(room, pc) < m, "moving bleeds it off")
	pc.velocity = Vector3.ZERO
	pc.global_position = _bare_sand(h, room) + Vector3(0, 1.0, 0)   # in the air: off the sand
	_run(h, pc, 1.0)
	check(SinkingSands.sink_meter(room, pc) < m - 0.2, "a jump bleeds it too")
	_drop(h, pc)


func test_sink_slows_you_in_the_sand() -> void:
	var a := _sands()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	pc.global_position = _bare_sand(h, room)
	_run(h, pc, 0.2)
	check(pc.terrain_mult <= Tuning.SAND_SLOW + 0.001, "wading is slower (%.2f)" % pc.terrain_mult)
	_drop(h, pc)


func test_full_meter_drags_you_under() -> void:
	var a := _sands()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	pc.global_position = _bare_sand(h, room)
	_run(h, pc, Tuning.SAND_SINK_TIME + 0.4)
	check(room.sands.sunk.has(pc), "dragged under")
	check(pc.global_position.distance_to(h.layout.center_v(room.front)) < 0.5, "spat out at the entrance")
	check(pc.statuses.lasting.has(&"sand_choked"), "Sand-choked")
	eq(pc.statuses.lasting.size(), 1, "only that one")
	check(not room.sands.chest.opened, "the plinth is unclaimed")
	eq(_rewards.size(), 0, "nothing paid")
	_drop(h, pc)


func test_slab_is_safe_ground() -> void:
	var a := _sands()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	var slab: Dictionary = room.sands.slabs[0]
	pc.global_position = slab.at + Vector3(0, Tuning.SAND_SLAB_H + 0.05, 0)
	_run(h, pc, Tuning.SAND_SINK_TIME * 1.5)
	check(room.sands.sunk.is_empty() and SinkingSands.sink_meter(room, pc) == 0.0, "standing on a slab never sinks you")
	_drop(h, pc)


func test_cracked_slab_shakes_then_drops_then_returns() -> void:
	var a := _sands()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	var cracked: Array = room.sands.slabs.filter(func(s): return s.cracked)
	if cracked.is_empty():
		room.sands.slabs[room.sands.slabs.size() - 1].cracked = true
		cracked = room.sands.slabs.filter(func(s): return s.cracked)
	var s: Dictionary = cracked[0]
	pc.global_position = s.at + Vector3(0, Tuning.SAND_SLAB_H + 0.05, 0)
	h.advance(0.1)
	eq(s.state, &"shaking", "it shakes first")
	_run(h, pc, Tuning.SAND_SLAB_SHAKE - 0.3)
	eq(s.state, &"shaking", "still shaking, not yet dropped")
	_run(h, pc, 0.5)
	eq(s.state, &"down", "then it drops")
	check((s.body.get_child(0) as CollisionShape3D).disabled, "and has no floor")
	pc.global_position = _bare_sand(h, room)
	_run(h, pc, Tuning.SAND_SLAB_BACK + 0.2)
	eq(s.state, &"up", "and rises again")
	_drop(h, pc)


func test_burrower_has_a_tell_then_surfaces() -> void:
	var a := _sands()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	pc.global_position = _bare_sand(h, room)
	pc.velocity = Vector3(Tuning.SAND_MOVE_SPEED * 2.0, 0, 0)   # keep moving: no sinking
	_run(h, pc, Tuning.SAND_BURROW_EVERY + 0.2)
	eq(room.sands.mounds.size(), 1, "a mound is rising (ripple and red circle)")
	eq(_spawned.size(), 0, "nothing surfaced during the warning")
	_run(h, pc, Tuning.SAND_BURROW_WARN + 0.2)
	eq(_spawned.size(), 1, "it surfaces after the warning")
	eq(_spawned[0][0], "Siltmaw", "a burrower")
	_drop(h, pc)


func test_vortex_pulls_after_a_while_with_a_red_ring() -> void:
	var a := _sands()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	pc.global_position = _bare_sand(h, room)
	pc.velocity = Vector3(Tuning.SAND_MOVE_SPEED * 2.0, 0, 0)
	_run(h, pc, Tuning.SAND_VORTEX_AFTER - 1.0)
	check(not room.sands.vortex, "still sand")
	_run(h, pc, 1.5)
	check(room.sands.vortex and room.sands.lip != null, "the sand swirls, a ring marks the lip")
	check(room.sands.hazards.all(func(hz): return hz.pull == Tuning.SAND_PULL), "and pulls")
	_drop(h, pc)


func test_plinth_chest_pays_once_and_scales() -> void:
	var a := _sands()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	room.sands.chest.interact(pc)
	room.sands.chest.interact(pc)
	eq(_rewards.size(), 1, "paid once")
	eq(_rewards[0][0], h.scaled(Tuning.SAND_PLINTH_SHARDS), "shards scaled by mode")
	_drop(h, pc)


func test_leaving_the_sands_costs_nothing() -> void:
	var a := _sands()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	pc.global_position = h.layout.center_v(room.front)
	_run(h, pc, 40.0)
	check(pc.statuses.lasting.is_empty() and room.sands.sunk.is_empty(), "nothing lost outside")
	_drop(h, pc)


# --- Step 272 (HR-5): the Beast's den (GDD 09 "Hidden-room events") ---------------------------------

## The first room forced to a den, a real Elite (the host's own spawner), its wall opened. [h, pc, room].
func _den() -> Array:
	var h := _sealed_host(["", "", "", &"den", ""])
	h.make_enemy = Callable()
	var pc := _player()
	h.who = [pc]
	var room: Dictionary = h.sealed[0]
	pc.global_position = h.layout.center_v(room.front)
	h.advance(0.1)
	h.advance(Tuning.SEALED_TELL + 0.1)
	return [h, pc, room]


func _den_drop(h: DungeonEvents, pc: PlayerController, room: Dictionary) -> void:
	var e := BeastsDen.elite_of(room)
	if e:
		e.free()
	_drop(h, pc)


func test_den_is_in_the_sealed_roll() -> void:
	check(DungeonEventKit.SEALED_KINDS.has(&"den"), "the den rolls")


func test_den_holds_one_named_elite_with_a_part() -> void:
	var a := _den()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	check(room.open and room.has("den"), "the wall fell on a den")
	var e := BeastsDen.elite_of(room)
	check(e != null, "an Elite stands in it")
	eq(e.variant, Enums.Variant.ELITE, "an Elite")
	eq(e.kind, "Gloomtoad", "of a regular kind")
	check(e.title != "", "named")
	check(e.module == null and room.den.part is BeastPart and not room.den.part.broken, "its sac stands")
	eq(h.event_enemies.size(), 1, "no adds")
	eq(room.den.vents.size(), Tuning.DEN_VENTS, "vents over the room")
	_den_drop(h, pc, room)


func test_den_sac_breaks_in_three_and_numbs_it() -> void:
	var a := _den()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	var e := BeastsDen.elite_of(room)
	var part: BeastPart = room.den.part
	for i in Tuning.DEN_PART_HITS - 1:
		check(not part.strike(), "not yet")
	check(part.strike() and part.broken, "the last blow breaks it")
	check(e.module_broken, "flagged for the trophy")
	check(e.statuses.has(Enums.Status.NUMB), "it goes Numb")
	_den_drop(h, pc, room)


func test_den_vents_warn_then_hurt_both() -> void:
	var a := _den()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	var e := BeastsDen.elite_of(room)
	var v: Dictionary = room.den.vents[0]
	pc.global_position = v.at
	e.global_position = v.at
	for w in room.den.vents:
		w.t = 0.0
	v.t = Tuning.DEN_VENT_REST
	var hp := pc.hp
	var ehp := e.hp
	h.advance(0.05)
	check(v.warn != null and is_instance_valid(v.warn), "a red circle first")
	h.advance(Tuning.DEN_VENT_WARN * 0.8)
	eq(pc.hp, hp, "nothing hurts during the warning")
	h.advance(Tuning.DEN_VENT_WARN * 0.4)
	check(pc.hp < hp, "the burst hurts the player")
	check(e.hp < ehp, "and the Elite")
	_den_drop(h, pc, room)


func test_den_special_sets_the_vents_off_until_the_sac_breaks() -> void:
	var a := _den()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	var e := BeastsDen.elite_of(room)
	for w in room.den.vents:
		w.t = 0.0
	pc.global_position = h.layout.center_v(room.mouth)
	e._state = Enemy.State.SPECIAL
	h.advance(0.05)
	check(room.den.vents.all(func(w): return w.warn != null), "every vent is marked at once")
	e._state = Enemy.State.MOVE
	h.advance(0.05)
	for w in room.den.vents:
		if w.warn:
			w.warn.queue_free()
		w.warn = null
		w.t = 0.0
	room.den.part.break_off()
	e._state = Enemy.State.SPECIAL
	h.advance(0.05)
	check(room.den.vents.all(func(w): return w.warn == null), "broken sac: no burst from the special")
	_den_drop(h, pc, room)


func test_den_pool_rises_in_warned_steps_and_speeds_up_at_half_health() -> void:
	var a := _den()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	var e := BeastsDen.elite_of(room)
	var r0: float = room.den.pool_r
	pc.global_position = h.layout.center_v(room.mouth)
	_run(h, pc, Tuning.DEN_POOL_STEP + 0.2)
	check(room.den.pool_warn != null and room.den.pool_r == r0, "a red ring marks the next step first")
	_run(h, pc, Tuning.DEN_VENT_WARN + 0.2)
	check(room.den.pool_r > r0, "then the pool rises")
	check(not room.den.fast, "normal pace")
	e.hp = e.max_hp * 0.4
	h.advance(0.1)
	check(room.den.fast, "faster at half health")
	_den_drop(h, pc, room)


func test_den_ends_when_the_elite_falls() -> void:
	var a := _den()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	var e := BeastsDen.elite_of(room)
	room.den.vents[0].t = Tuning.DEN_VENT_REST
	h.advance(0.05)
	e.hp = 0.0
	h.advance(0.05)
	check(BeastsDen.is_over(room), "over once it is down")
	check(room.den.vents.all(func(w): return w.warn == null), "no circles left")
	_den_drop(h, pc, room)


# --- Step 271 (HR-4): the Rift pocket (GDD 09 "Hidden-room events") -----------------------------------

## A corridor, three `e` spots and one sealed room: a neck below the corridor and a 3 x 3 body (the
## shape of both Blightroot Hollow rooms).
const RIFT_MAP := [
	"#############",
	"#e...e....e.#",
	"#...........#",
	"####?########",
	"###???#######",
	"###???#######",
	"###???#######",
	"#############",
]


## Forced to a rift, the wall opened with a player at the front. Returns [h, pc, room].
func _rift() -> Array:
	var h := _host()
	h.forced_events = ["", "", "", &"rift"]
	h.build(TileLayout.new(RIFT_MAP, 4, 0.0))
	var pc := _player()
	h.who = [pc]
	var room: Dictionary = h.sealed[0]
	pc.global_position = h.layout.center_v(room.front)
	h.advance(0.1)
	h.advance(Tuning.SEALED_TELL + 0.1)
	return [h, pc, room]


func test_rift_is_in_the_sealed_roll() -> void:
	check(DungeonEventKit.SEALED_KINDS.has(&"rift"), "rift pockets can roll")


func test_rift_course_passes_the_jump_rules_facing_every_way() -> void:
	for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var c := RiftPocket.build_course({"dir": d})
		eq(c.validate(), [] as Array[String], "validate() clean facing %s" % d)
		eq(c.shape_issues(), [] as Array[String], "shape_issues() clean facing %s" % d)
		for p in c.platforms:
			check(c.pool.encloses(p.footprint()), "every pad sits over the pool facing %s" % d)
		c.free()


func test_rift_waits_for_you_to_step_in() -> void:
	var a := _rift()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	check(room.open and room.has("rift"), "the wall fell on a rift")
	var chest: Chest = room.rift.chest
	eq(chest.loot_table, "hidden_chest", "a rare chest on the far ledge")
	_run(h, pc, Tuning.RIFT_TIME + 5.0, 0.5)
	check(not room.rift.started and not room.rift.closed, "the clock waits at the mouth")
	_drop(h, pc)


func test_rift_edges_close_blue_to_red() -> void:
	check(RiftPocket.half_gap(0.0) > RiftPocket.half_gap(Tuning.RIFT_TIME * 0.5), "the opening narrows")
	eq(RiftPocket.redness(Tuning.RIFT_TIME - Tuning.RIFT_RED - 1.0), 0.0, "still blue before the last stretch")
	check(RiftPocket.redness(Tuning.RIFT_TIME - 1.0) > 0.85, "nearly red a second from the end")
	eq(RiftPocket.redness(Tuning.RIFT_TIME), 1.0, "red at the close")


func test_rift_closing_pushes_you_out_empty_handed() -> void:
	var a := _rift()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	var inside: Vector3 = h.layout.center_v(room.cells[room.cells.size() - 1])
	pc.global_position = inside
	_run(h, pc, Tuning.RIFT_TIME - 1.0)
	check(room.rift.started and not room.rift.closed, "open just before the end")
	_run(h, pc, 1.5)
	check(room.rift.closed and room.rift.plug != null, "shut at %.0f s" % Tuning.RIFT_TIME)
	eq(h.layout.cell_of(pc.global_position), room.front, "set down in front of the wall")
	check(room.rift.chest.get_meta("lost", false), "the chest is lost")
	eq(_rewards.size(), 0, "nothing paid")
	_drop(h, pc)


func test_rift_chest_pays_and_pulls_you_home() -> void:
	var a := _rift()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	pc.global_position = h.layout.center_v(room.cells[room.cells.size() - 1])
	_run(h, pc, 5.0)
	room.rift.chest.interact(pc)
	eq(_rewards.size(), 1, "the chest pays once")
	eq(_rewards[0][0], h.scaled(Tuning.RIFT_SHARDS), "shards scaled for the mode")
	_run(h, pc, Tuning.RIFT_EXIT + 0.5)
	check(room.rift.closed and RiftPocket.opened(room), "pulled out with the chest kept")
	eq(h.layout.cell_of(pc.global_position), room.front, "back at the wall")
	_drop(h, pc)


func test_rift_pads_drop_behind_you_and_come_back_after_a_fall() -> void:
	var a := _rift()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	var course: JumpCourse = room.rift.course
	pc.global_position = h.layout.center_v(room.cells[room.cells.size() - 1])
	h.advance(0.1)
	var o: Vector3 = room.rift.origin
	pc.global_position = o + course.platforms[2].position + Vector3(0, 0.05, 0)
	_run(h, pc, Tuning.RIFT_PAD_WARN + 1.5, 0.1)
	check(course.platforms[1].sinking or not course.platforms[1].raised, "the pad you left is shaking, then gone")
	check(course.platforms[0].raised, "the start pad never goes")
	course.platforms[1].sinking = false   # (a tween needs frames the unit run does not have)
	course.platforms[1].raised = false
	course.fell.emit(pc)
	pc.global_position = o + course.platforms[0].position + Vector3(0, 0.05, 0)
	_run(h, pc, 2.5, 0.1)
	check(course.platforms[1].raised, "a fall brings the pads back up")
	eq(course.safe_fixed, 0, "falls return to the start pad")
	_drop(h, pc)


# --- Step 267 (HR-2): the Mimic hoard (GDD 09 "Hidden-room events") ---------------------------------

## The first room forced to a hoard (events rng `seed`), its wall opened. Returns [h, pc, room].
func _hoard(seed := 77, real_enemies := false) -> Array:
	var h := _host()
	h.rng.seed = seed
	h.forced_events = ["", "", "", &"hoard", ""]
	if real_enemies:
		h.make_enemy = Callable()
	h.build(TileLayout.new(SEALED_MAP, 4, 0.0))
	var pc := _player()
	h.who = [pc]
	var room: Dictionary = h.sealed[0]
	pc.global_position = h.layout.center_v(room.front)
	h.advance(0.1)
	h.advance(Tuning.SEALED_TELL + 0.1)
	return [h, pc, room]


func _has_glint(n: Node) -> bool:
	return n.get_children().any(func(c): return c.name == "LockGlint")


func test_hoard_is_in_the_sealed_roll() -> void:
	check(DungeonEventKit.SEALED_KINDS.has(&"hoard"), "the hoard is in the sealed roll")


func test_hoard_chest_and_mimic_counts_per_seed() -> void:
	for seed in [1, 2, 3, 5, 8, 13, 21, 34, 55, 89]:
		var a := _hoard(seed)
		var h: DungeonEvents = a[0]
		var room: Dictionary = a[2]
		check(room.open and room.has("hoard"), "the wall fell on a hoard (seed %d)" % seed)
		var v: Dictionary = room.hoard
		var total: int = v.chests.size() + v.mimics.size()
		check(total >= Tuning.HOARD_CHESTS[0] and total <= Tuning.HOARD_CHESTS[1], "6-8 chests (seed %d: %d)" % [seed, total])
		check(v.mimics.size() >= Tuning.HOARD_MIMICS[0] and v.mimics.size() <= Tuning.HOARD_MIMICS[1],
			"2-3 mimics (seed %d: %d)" % [seed, v.mimics.size()])
		for i in v.spots.size():
			check(room.cells.has(h.layout.cell_of(v.spots[i])) and h.layout.cell_of(v.spots[i]) != room.mouth,
				"inside the room, never the neck")
			for j in range(i + 1, v.spots.size()):
				check(v.spots[i].distance_to(v.spots[j]) >= 1.4, "chests apart")
		_drop(h, a[1])


func test_hoard_mimics_have_exactly_one_tell() -> void:
	var seen := {}
	for seed in [1, 2, 3, 5, 8, 13]:
		var a := _hoard(seed)
		var h: DungeonEvents = a[0]
		var room: Dictionary = a[2]
		var v: Dictionary = room.hoard
		for c in v.chests:
			check(_has_glint(c), "a real chest's lock glints")
			check(not c.get_children().any(func(n): return n is Node3D and n.position == MimicHoard.SEAM_AT),
				"a real chest never drools")
		var lift := {}
		for i in 50:   # a whole breath (the lid's slow rise and fall)
			h.advance(0.1)
			for k in v.mimics.size():
				lift[k] = maxf(lift.get(k, 0.0), absf(v.mimics[k].s._lid.rotation.x))
		for c in v.chests:
			eq(c._lid.rotation.x, 0.0, "a real chest's lid never stirs")
		for k in v.mimics.size():
			var rec: Dictionary = v.mimics[k]
			var s: SpawnStyle = rec.s
			check(MimicHoard.TELLS.has(rec.tell), "a known tell")
			seen[rec.tell] = true
			check(not s.is_processing(), "its own clock is stopped (no breathing, no waking as you pass)")
			var tells := 0
			if not _has_glint(s):
				tells += 1
			if rec.drip != null:
				tells += 1
			if lift[k] > 0.001:
				tells += 1
			eq(tells, 1, "exactly one tell (%s)" % rec.tell)
			match rec.tell:
				&"dull": check(not _has_glint(s), "dull: no glint")
				&"drool": check(rec.drip != null, "drool: a strand at the seam")
				&"breath": check(lift[k] > 0.001, "breath: the lid lifts")
		_drop(h, a[1])
	eq(seen.size(), 3, "all three tells turn up")


func test_hoard_opening_a_mimic_wakes_it_with_a_tell_before_damage() -> void:
	var a := _hoard()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	var rec: Dictionary = room.hoard.mimics[0]
	pc.global_position = rec.at + Vector3(0.6, 0, 0)
	_run(h, pc, 3.0)
	eq(rec.state, &"asleep", "standing beside it doesn't wake it")
	eq(_spawned.size(), 0, "nothing came out")
	check(rec.lid.in_range(pc) and rec.lid.prompt() == "open the chest", "it offers to be opened like a chest")
	rec.lid.interact(pc)
	eq(rec.state, &"waking", "opened: it wakes")
	check(not rec.struck, "opened, not struck")
	check(rec.ring != null, "a red circle under it")
	check(rec.ring_len >= rec.s.tell_time() + float(SpawnStyle.PUNISH.unfold) - 0.001,
		"held until it can act (the unfold and its punish window)")
	_run(h, pc, rec.s.tell_time() * 0.8)
	eq(_spawned.size(), 0, "still unfolding: no blow yet")
	check(rec.ring != null, "the circle still closing")
	_run(h, pc, rec.s.tell_time() * 0.4)
	eq(_spawned.size(), 1, "then it comes out")
	eq(_spawned[0][0], h.mimic_kind, "the dungeon's own mimic kind")
	_drop(h, pc)


func test_hoard_prewake_kill_pays_double() -> void:
	var a := _hoard(77, true)
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	var rec: Dictionary = room.hoard.mimics[0]
	check(rec.s.is_in_group("breakables"), "a melee blow reaches it")
	check(rec.s.strike(), "struck while it waits")
	h.advance(0.05)
	eq(rec.state, &"waking", "struck: it wakes at once")
	check(rec.struck and rec.ring != null, "reeling, over a red circle")
	_run(h, pc, rec.s.tell_time() + 0.2)
	eq(rec.state, &"out", "it came out")
	var e: Enemy = rec.enemy
	check(e != null and e.is_emerging(), "still emerging: not awake yet")
	_rewards.clear()
	e.receive({"damage": 999999, "crit": false, "blocked": false})
	eq(rec.state, &"dead", "slain")
	check(rec.asleep_kill, "killed before it woke")
	eq(_rewards.size(), 1, "one payout")
	eq(_rewards[0][0], h.scaled(roundi(Tuning.HOARD_MIMIC_SHARDS * Tuning.HOARD_ASLEEP_MULT)), "double shards")
	eq(_rewards[0][1], h.scaled(roundi(Tuning.HOARD_MIMIC_GOLD * Tuning.HOARD_ASLEEP_MULT)), "double gold")
	# The next one opened and fought awake pays the plain share.
	var r2: Dictionary = room.hoard.mimics[1]
	r2.lid.interact(pc)
	_run(h, pc, r2.s.tell_time() + 0.2)
	var e2: Enemy = r2.enemy
	e2._physics_process(float(SpawnStyle.PUNISH.unfold) + 0.1)   # its punish window runs out
	h.advance(0.05)
	check(r2.awake, "awake once it can act")
	_rewards.clear()
	e2.receive({"damage": 999999, "crit": false, "blocked": false})
	check(not r2.asleep_kill, "an awake kill")
	eq(_rewards[0][0], h.scaled(Tuning.HOARD_MIMIC_SHARDS), "plain shards")
	_drop(h, pc)


func test_hoard_a_shot_or_blast_wakes_a_mimic() -> void:
	var a := _hoard()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	var rec: Dictionary = room.hoard.mimics[0]
	check(rec.lid.is_in_group(ShotBreak.GROUP), "rounds and blasts reach it")
	check(rec.lid.hit_by_segment(rec.at + Vector3(-4, 0.4, 0), rec.at + Vector3(4, 0.4, 0), 0.1), "a round across it meets it")
	check(not rec.lid.hit_by_segment(rec.at + Vector3(-4, 0.4, 3), rec.at + Vector3(4, 0.4, 3), 0.1), "one wide of it doesn't")
	check(ShotBreak.in_radius(h.get_tree(), rec.at, 1.0) >= 1, "a blast over it strikes it")
	h.advance(0.05)
	eq(rec.state, &"waking", "it wakes")
	check(rec.struck, "struck, not opened")
	check(not rec.lid.is_in_group(ShotBreak.GROUP) and not rec.lid.enabled, "no prompt or strikes once awake")
	_drop(h, pc)


func test_hoard_done_only_when_every_chest_is_resolved() -> void:
	var a := _hoard()
	var h: DungeonEvents = a[0]
	var pc: PlayerController = a[1]
	var room: Dictionary = a[2]
	var v: Dictionary = room.hoard
	var total: int = v.chests.size() + v.mimics.size()
	eq(MimicHoard.unresolved(room), total, "nothing resolved yet")
	for c in v.chests:
		c.interact(pc)
	eq(MimicHoard.unresolved(room), v.mimics.size(), "the real chests opened")
	check(not v.done and not room.get("done", false), "not done with mimics standing")
	for i in v.mimics.size():
		var rec: Dictionary = v.mimics[i]
		rec.lid.interact(pc)
		_run(h, pc, rec.s.tell_time() + 0.2)   # the test host's maker brings no body: resolved
		if i < v.mimics.size() - 1:
			check(not v.done, "not done until the last mimic falls")
	check(v.done and room.done, "done once every chest is opened or killed")
	eq(MimicHoard.unresolved(room), 0, "nothing left")
	_drop(h, pc)


func test_hoard_rewards_scale_per_mode() -> void:
	var h := _host(Enums.Mode.NIGHTMARE)
	eq(h.scaled(Tuning.HOARD_CHEST_SHARDS), roundi(Tuning.HOARD_CHEST_SHARDS * Tuning.DEVENT_REWARD_MULT[Enums.Mode.NIGHTMARE]),
		"a real chest's shards scale by DEVENT_REWARD_MULT")
	_drop(h)


# --- Step 514: the six that turn up in every dungeon, and what each set rolls --------------------------------

func test_every_set_rolls_its_own_and_the_shared_six() -> void:
	for key in WanderEvents.FOES:
		var kinds := DungeonEventKit.kinds_for(key)
		var once := {}
		for k in kinds:
			once[k] = true
			check(DungeonEventKit.title_of(k) != String(k), "%s has a title" % k)
		eq(once.size(), kinds.size(), "%s: no kind twice" % key)
		check(kinds.size() >= 7, "%s: at least seven kinds" % key)
		for k in WanderEvents.KINDS:
			check(kinds.has(k), "%s rolls %s" % [key, k])
		var f: Dictionary = WanderEvents.FOES[key]
		for r in f.waves:
			check(Encounter.RECIPES.has(r), "%s: the recipe %s exists" % [key, r])
		check(not SliceContent.enemy_data(f.small).is_empty() and not SliceContent.enemy_data(f.elite).is_empty(), "%s: its foes exist" % key)


func test_the_last_runs_kinds_come_up_last() -> void:
	EventStage._seen = {}
	EventStage.remember = true
	EventStage.met([&"a", &"b"], "here", 3)
	eq(EventStage.fresh_first([&"a", &"c", &"b", &"d"], "here"), [&"c", &"d", &"a", &"b"], "unmet ones first")
	eq(EventStage.fresh_first([&"a", &"c"], "there"), [&"a", &"c"], "each place remembers its own")
	EventStage.met([&"c", &"d"], "here", 3)
	eq(EventStage._seen.here, [&"c", &"d", &"a"], "only so far back")
	EventStage.remember = false
	eq(EventStage.fresh_first([&"a", &"z"], "here"), [&"a", &"z"], "off: a plain roll")
	EventStage._seen = {}


func test_falling_lights_are_caught_in_blue_rings() -> void:
	for stay in [true, false]:
		var h := _host()
		var pc := _player()
		h.who = [pc]
		var ev := h.add_event(&"motes", Vector3.ZERO)
		pc.global_position = Vector3(0, 0, 2)
		h.fire_event(ev)
		for i in 1200:
			if ev.done:
				break
			var good: Array = ev.falling.filter(func(f): return not f.ember)
			pc.global_position = good[0].at if stay and not good.is_empty() else Vector3(0, 0, 60)
			if not ev.begun:
				pc.global_position = Vector3(0, 0, 2)
			h.advance(0.05)
		check(ev.done, "it ends by itself")
		eq(ev.caught >= WanderEvents.MOTES_NEED, stay, "caught %d" % ev.caught)
		eq(h.chests.size(), 1 if stay else 0, "a chest for enough of them")
		_drop(h, pc)


func test_wager_grows_the_pot_a_wave_at_a_time() -> void:
	var h := _host()
	var pc := _player()
	var ev := h.add_event(&"wager", Vector3.ZERO)
	var asked: Array = []
	h.choice_requested.connect(func(_t, _s, o): asked.append(o))
	h.fire_event(ev)
	ev.prop.interact(pc)
	eq(asked[0].size(), 1, "nothing to take yet")
	asked[0][0].action.call()
	h.advance(0.1)
	eq(ev.beaten, 1, "the wave (nobody, here) is beaten")
	check(ev.pot.visible and not ev.done, "the pot shows")
	ev.prop.interact(pc)
	eq(asked[1].size(), 2, "take it or raise it")
	asked[1][1].action.call()
	h.advance(0.1)
	eq(ev.beaten, 2, "raised")
	ev.prop.interact(pc)
	asked[2][0].action.call()
	check(ev.done, "taking the pot ends it")
	eq(_rewards, [[h.scaled(WanderEvents.POT_SHARDS[1]), h.scaled(WanderEvents.POT_GOLD[1])]], "the second pot, once")
	_drop(h, pc)
	h = _host()
	ev = h.add_event(&"wager", Vector3.ZERO)
	h.fire_event(ev)
	for i in 3:
		WanderEvents.wager_raise(h, ev)
		h.advance(0.1)
	check(ev.done and h.chests.size() == 1, "all three waves: the pot and a chest")
	check(_spawned.any(func(s): return s[1] == Enums.Variant.ELITE), "the last wave brings an Elite, on Normal too")
	_drop(h)


func test_bargain_stone_takes_its_price_and_always_pays() -> void:
	for what in ["blood", "stride", "gold"]:
		var h := _host()
		var pc := _player()
		var ev := h.add_event(&"altar", Vector3.ZERO)
		h.fire_event(ev)
		pc.progress.gold = 0
		if what == "gold":
			check(not WanderEvents.bargain(h, ev, pc, what) and not ev.done, "no gold, no bargain")
			pc.progress.gold = 500
		var hp := pc.hp
		check(WanderEvents.bargain(h, ev, pc, what), "%s: taken" % what)
		check(ev.done, "%s: done" % what)
		check(not WanderEvents.bargain(h, ev, pc, what), "%s: only one" % what)
		match what:
			"blood":
				near(pc.hp, hp - pc.max_hp * WanderEvents.BLOOD_SHARE, 0.5, "the blood")
				eq(h.chests.size(), 1, "a chest")
			"stride":
				check(pc.statuses.move_mult() < 1.0, "a limp")
				eq(h.chests.size(), 1, "a hidden chest")
			"gold":
				eq(pc.progress.gold, 500 - WanderEvents.OFFER_GOLD, "the gold")
				eq(_rewards.size(), 1, "shards")
		_drop(h, pc)


func test_hungry_skull_bites_whoever_stays() -> void:
	for greedy in [true, false]:
		var h := _host()
		var pc := _player()
		h.who = [pc]
		var ev := h.add_event(&"jaws", Vector3.ZERO)
		h.fire_event(ev)
		var hp := pc.hp
		var bitten := false
		for i in 800:
			if ev.done:
				break
			var stay: bool = greedy or ev.phase == "open"
			pc.global_position = ev.reach_at if stay else ev.reach_at + Vector3(0, 0, 6)
			h.advance(0.05)
			bitten = bitten or pc.hp < hp
			pc.hp = pc.max_hp
		check(ev.done and ev.taken == WanderEvents.JEWELS, "all three jewels")
		eq(bitten, greedy, "bitten only if you stay through the red")
		eq(h.chests.size(), 1, "and what it swallowed")
		_drop(h, pc)


func test_bound_champion_pays_for_each_chain() -> void:
	var h := _host()
	var ev := h.add_event(&"bound", Vector3.ZERO)
	h.fire_event(ev)
	ev.chains[0].broken.emit()
	check(ev.broken == 1 and not ev.loose, "one chain: it still hangs")
	eq(_rewards.size(), 1, "each chain pays")
	h.advance(WanderEvents.CHAIN_PATIENCE + 0.1)
	check(ev.loose, "left alone it tears free")
	h.advance(0.1)
	check(ev.done, "beaten (nobody, here)")
	eq(h.chests.size(), 1, "a chest")
	_drop(h)


func test_waves_keep_to_the_floor_of_a_small_alcove() -> void:
	var h := _host()
	h.layout = TileLayout.new(["#######", "##...##", "##.e.##", "##...##", "###.###", "#######"], 3, 0.0)
	var ev := h.add_event(&"wager", h.layout.center_v(h.layout.find("e")[0]))
	for a in 16:
		var p: Vector3 = ev.at + Vector3(cos(TAU * a / 16.0), 0, sin(TAU * a / 16.0)) * 11.0
		check(h.open_at(h.settle(p)), "%s is brought in" % p)
	_drop(h)
