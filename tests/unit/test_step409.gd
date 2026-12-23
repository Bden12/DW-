extends TestCase
## Step 409: Marrow the lampwright (GDD 20): what he sells, what it does, and the quick slots it takes. The trip itself,
## throws and all, is tools/deep_check.gd.


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _p(glass := 0) -> PlayerProgress:
	var p := PlayerProgress.new()
	p.deepglass = glass
	DeepShop.sync(p)
	return p


func test_ranks_cost_more_each_time_and_stop() -> void:
	var p := _p(10000)
	for id in DeepShop.UPGRADES:
		var last := 0
		for r in 5:
			var cost := DeepShop.price(p, id)
			check(cost > last, "%s rank %d costs more than the one before" % [id, r + 1])
			last = cost
			check(DeepShop.next_text(p, id) != DeepShop.effect_text(p, id), "%s rank %d says what it adds" % [id, r + 1])
			var had := p.deepglass
			check(DeepShop.buy_upgrade(p, id), "bought")
			eq(p.deepglass, had - cost, "paid")
		eq(DeepShop.rank(p, id), 5)
		check(not DeepShop.buy_upgrade(p, id), "%s stops at five" % id)
		eq(DeepShop.next_text(p, id), "")
	near(DeepShop.lamp_radius(p), 14.0, 0.001, "five metres wider")
	near(DeepShop.hush_rate(p), 0.5, 0.001, "the Hush at half speed")
	eq(DeepShop.carry(p, DeepShop.SEED), 8)
	near(DeepShop.seed_burn(p), 40.0, 0.001)
	eq(DeepShop.carry(p, DeepShop.CAP), 7)
	check(DeepShop.cap_radius(p) > Tuning.DEEP_CAP.radius and DeepShop.cap_power(p) > Tuning.DEEP_CAP.power, "stronger caps")


## The owner's price: an early rank is about one good trip, which pays 50 to 55 at depth 1.
func test_first_rank_is_one_good_trip() -> void:
	check(Tuning.DEEP_PRICES[0] >= 45 and Tuning.DEEP_PRICES[0] <= 55, "about one good trip")
	var p := _p(Tuning.DEEP_PRICES[0] - 1)
	eq(DeepShop.upgrade_blocker(p, &"lamp"), "needs 1 more")
	check(not DeepShop.buy_upgrade(p, &"lamp") and p.deepglass == Tuning.DEEP_PRICES[0] - 1, "a refusal costs nothing")


func test_things_to_throw_are_capped_by_what_you_carry() -> void:
	var p := _p(200)
	check(DeepShop.meet(p) and not DeepShop.meet(p), "his gift comes once")
	eq(p.inventory.disk_count(DeepShop.SEED), 2)
	eq(p.inventory.disk_count(DeepShop.CAP), 1)
	check(DeepShop.buy_stock(p, DeepShop.SEED), "one more seed")
	eq(p.deepglass, 200 - Tuning.DEEP_STOCK[DeepShop.SEED].price)
	eq(DeepShop.stock_blocker(p, DeepShop.SEED), "can't carry more")
	check(not DeepShop.buy_stock(p, DeepShop.SEED), "a refusal")
	DeepShop.buy_upgrade(p, &"pouch")
	check(DeepShop.buy_stock(p, DeepShop.SEED), "a bigger pouch holds one more")
	eq(p.inventory.disk_count(DeepShop.SEED), 4)
	p.deepglass = 0
	eq(DeepShop.stock_blocker(p, DeepShop.CAP), "needs 6 more")


## Your camp slots are never lost to a trip.
func test_quick_slots_come_back_as_they_were() -> void:
	var p := _p()
	var inv := p.inventory
	inv.add_disk(SliceContent.disk(&"hp_disk_a"), 2)
	DeepShop.meet(p)
	eq(inv.quick_slots, [&"hp_disk_a", &"", &"", &""], "up in camp they take no slot")
	DeepShop.equip(p)
	eq(inv.quick_slots, [&"hp_disk_a", DeepShop.SEED, DeepShop.CAP, &""], "below, the empty ones")
	inv.set_quick_slot(0, DeepShop.CAP)      # you want the cap on key 1 down here
	DeepShop.unequip(p)
	eq(inv.quick_slots[0], &"hp_disk_a", "in camp the heal is back on key 1")
	check(not inv.quick_slots.any(func(id: StringName) -> bool: return id in DeepShop.THROWN), "none of his things in camp")
	DeepShop.equip(p)
	eq(inv.quick_slots[0], DeepShop.CAP, "and next time the cap goes where you put it")
	eq(inv.camp_slots()[0], &"hp_disk_a", "a save made below keeps the camp's slots")
	DeepShop.unequip(p)
	# No room: nothing is pushed out of a slot you never gave up.
	var q := _p()
	for id: StringName in [&"hp_disk_a", &"mp_disk_a", &"purge_disk_a", &"cure_disk"]:
		q.inventory.add_disk(SliceContent.disk(id))
	DeepShop.meet(q)
	DeepShop.equip(q)
	check(DeepShop.unslotted(q), "the shop can say so")
	eq(q.inventory.quick_slots[3], &"cure_disk")


func test_save_keeps_his_work() -> void:
	const PATH := "user://test_step409.json"
	var p := _p(400)
	DeepShop.meet(p)
	DeepShop.buy_upgrade(p, &"pouch")
	DeepShop.buy_upgrade(p, &"lamp")
	for i in 2:
		DeepShop.buy_stock(p, DeepShop.SEED)
	DeepShop.equip(p)
	check(SaveService.save(p, PATH), "saved")
	var back := SaveService.load_progress(PATH)
	SaveService.erase(PATH)
	eq(back.deep_ranks, {&"pouch": 1, &"lamp": 1})
	check(back.deep_met, "he remembers you")
	eq(back.inventory.disk_count(DeepShop.SEED), 4, "all you may carry, not cut to the first pouch")
	eq(back.deepglass, p.deepglass)
	check(not back.inventory.quick_slots.any(func(id: StringName) -> bool: return id in DeepShop.THROWN), "and it loads into camp with camp's slots")
	eq(back.inventory.disk_defs[DeepShop.CAP].kind, DiskDef.Kind.CAP)


func test_ward_slows_the_hush() -> void:
	var plain := DeepHush.new()
	var ward := DeepHush.new()
	ward.rate = 0.5
	for i in 60:
		plain.tick(0.1, false)
		ward.tick(0.1, false)
	near(ward.stacks, plain.stacks * 0.5, 0.01, "half as fast")
	near(ward.out, plain.out, 0.001, "the grace is the same for everyone")


## He stands on this side of the line, in reach of where you land, off the road, his bench behind him: both ways round.
func test_he_has_room_in_every_arrival() -> void:
	var maps: Array = [DeepMap.first()]
	for i in 40:
		maps.append(DeepMap.make(500 + i))
	for m in maps:
		var s := DeepSegment.new()
		s.prepare(m)
		var at := s.place(m.marrow)
		var who := "seed %d (%s)" % [m.seed, m.sections[0]]
		check(m.marrow.y > m.line, who + ": before the clock starts")
		check(s.road.get_closest_point(at).distance_to(at) > 2.0, who + ": off the beetle's road")
		check(at.distance_to(s.place(m.arrive)) < 7.0, who + ": in sight as you land")
		check(s.rock.edge_distance(at.x, at.z) < -0.8, who + ": clear of rock (%.1f)" % s.rock.edge_distance(at.x, at.z))
		var bench: Array = (m.pieces as Array).filter(func(p: Array) -> bool: return p[0] == "lamp_bench")
		eq(bench.size(), 1, who + ": one bench")
		var to := s.spot(bench[0][1], bench[0][2]).distance_to(at)
		check(to > 1.2 and to < 2.6, who + ": at his bench (%.1f m)" % to)
		s.free()


class Cave extends Node3D:
	func open_at(p: Vector3) -> bool:
		return p.x < 1.0


## A Super Elite calling for help beside a cave wall: its helpers come up on floor, or the stop could never be won.
func test_helpers_never_land_in_the_rock() -> void:
	var cave := Cave.new()
	var e := Enemy.new()
	e.setup("Gristlehop", 20, Enums.Variant.SUPER_ELITE, 7, Enums.Mode.NORMAL)
	_root().add_child(cave)
	cave.add_child(e)
	e.global_position = Vector3(0.5, 0, 0)
	e.can_leash = false
	e.hp = 1.0
	var adds: Array = []
	e.summoned.connect(func(a: Enemy) -> void: adds.append(a))
	e._check_summon()
	eq(adds.size(), EliteTraits.SUPER_SUMMON_COUNT)
	for a: Enemy in adds:
		check(cave.open_at(a.global_position), "a helper at %.1f stands on floor" % a.global_position.x)
		check(not a.can_leash, "and stays in the fight, as its caller must")
	check(adds.any(func(a: Enemy) -> bool: return a.global_position.distance_to(e.global_position) > 1.5), "the others keep their distance")
	# Its back against the wall, where nobody could stand clear: they come up round it, not on top of it.
	e._summoned_once = false
	adds.clear()
	e.global_position = Vector3(1.4, 0, 0)
	e._check_summon()
	for a: Enemy in adds:
		check(cave.open_at(a.global_position) and a.global_position.distance_to(e.global_position) > 1.5, "a helper stands clear, apart from it")
	cave.free()


func test_menu_page() -> void:
	var pc := PlayerController.new()
	var p := _p(60)
	pc.setup(p, SliceContent.form(&"cindrel"))
	DeepShop.meet(p)
	DeepShop.equip(p)
	var rows := GameMenus._marrow_page(null, pc, null)
	eq(rows.size(), DeepShop.UPGRADES.size() + DeepShop.THROWN.size() + 5)
	for i in DeepShop.UPGRADES.size():
		check(not rows[i].disabled and String(rows[i].desc).contains("Next: "), "%s can be bought and says what comes" % rows[i].text)
	p.deepglass = 3
	rows = GameMenus._marrow_page(null, pc, null)
	check(rows[0].disabled and String(rows[0].desc).contains("needs 47 more"), "too dear, and by how much")
	for r in rows:
		check(UiIcon.KINDS.has(r.icon), "%s has a glyph" % r.text)
	pc.free()
