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
