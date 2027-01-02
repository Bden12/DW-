extends TestCase
## Step 722: the gate chest (Saltmere). Won events light its lamps; it pays by how many, once a trip, after the siege.

var arena: GDScript = load("res://scripts/world/test_arena.gd")


func _field(kinds: Array = [&"colour", &"wisp", &"cairns", &"meteor", &"burrow", &"well", &"surge"]) -> SaltmereFlats:
	var f := SaltmereFlats.new()
	f.forced_waysides = [""]
	f.forced_hunt = 0
	f.forced_bounty = 0
	f.forced_chain = 0
	f.forced_events.assign(kinds)
	TestCase.tree.root.add_child(f)
	return f


func _win(f: FieldArea, kind: StringName) -> void:
	var ev: Dictionary = f.events.filter(func(e): return e.kind == kind)[0]
	f.fire_event(ev)
	f.finish_event(ev)


func _drop(f: FieldArea) -> void:
	TestCase.tree.root.remove_child(f)
	f.free()


func test_won_events_light_lamps_and_nothing_else_does() -> void:
	var f := _field()
	var c := f.gate_chest
	eq(c.lit(), 0, "dark at the start")
	_win(f, &"colour")
	eq(c.lit(), 1, "one event, one lamp")
	_win(f, &"well")
	eq(c.lit(), 1, "the well asks nothing, so it lights nothing")
	f.lose_event(f.events.filter(func(e): return e.kind == &"wisp")[0])
	eq(c.lit(), 1, "nor one that got away")
	for k in [&"cairns", &"meteor", &"burrow", &"surge"]:
		_win(f, k)
	eq(c.lit(), 5, "five at the most")
	check(not c in f.chests, "not one of the field's own chests")
	c.skipped = true
	eq(c.lit(), 0, "and none at all for a trip that began at the gate")
	_drop(f)


func test_it_waits_for_the_siege_and_opens_once() -> void:
	var f := _field()
	var c := f.gate_chest
	var opened := []
	c.used.connect(func(_p): opened.append(c.loot_table))
	c.interact(null)
	eq(opened, [], "the gate is not won and no lamp is lit")
	_win(f, &"colour")
	check(not c.needs_button() and c.prompt().contains("siege"), "it says what it waits for")
	f.siege.gate_open = true
	_win(f, &"cairns")
	_win(f, &"meteor")
	eq(c.at_stake(), 3, "three to lose")
	c.interact(null)
	c.interact(null)
	eq(opened, ["gate_3"], "a real prize, once")
	eq(c.at_stake(), 0, "nothing left to lose")
	_drop(f)


func test_all_five_ask_what_you_want() -> void:
	var f := _field()
	var c := f.gate_chest
	f.siege.gate_open = true
	for k in [&"colour", &"cairns", &"meteor", &"burrow", &"surge"]:
		_win(f, k)
	var asked := []
	f.choice_requested.connect(func(_t, _s, o): asked.append(o))
	c.interact(null)
	check(not c.opened and asked.size() == 1, "it asks first")
	asked[0].back().action.call()
	check(c.opened and c.loot_table == "gate_5", "then opens")
	eq(arena.chest_kind(c)[0], "armor", "on what you picked")
	_drop(f)


func test_the_prize_is_what_it_says() -> void:
	var roller := LootRoller.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for mode in Enums.Mode.values():
		var epics := {"gate_1": 0, "gate_3": 0, "gate_5": 0}
		for table in epics:
			for i in 2000:
				var d: Array = roller.roll_drops(rng, table, 20, mode)
				eq(d.size(), 1, "one better piece, not more of them")
				epics[table] += 1 if d[0].rarity >= Enums.Rarity.EPIC else 0
		check(epics.gate_3 > 1000, "3 lamps: an Epic more often than not (%d of 2000)" % epics.gate_3)
		eq(epics.gate_5, 2000, "5 lamps: always")
		check(epics.gate_1 < 700, "1 lamp: now and then")


func test_an_events_piece_is_gear_and_never_a_disk() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var c := Chest.new()
	for table in ["event", "event_rich", "gate_3"]:
		c.loot_table = table
		eq(arena.chest_kind(c)[0], "gear", "%s asks for gear" % table)
	c.loot_table = "chest"
	eq(arena.chest_kind(c)[0], "", "a dungeon's chest still holds anything")
	c.free()
	var d := {"rarity": 2, "grade": 1, "prime": false, "chip_slots": 1, "stat_roll": 1.0, "affixes": 2}
	for i in 300:
		eq(LootFactory.make(rng, d, Enums.Mode.NORMAL, Enums.Element.NEUTRAL, false, {}, "gear").type, "gear", "gear")
	var fam: String = SliceContent.FAMILIES[2]
	eq(LootFactory.make(rng, d, Enums.Mode.NORMAL, Enums.Element.NEUTRAL, false, {}, "weapon", fam).item.weapon.family, fam, "the family you hold")


func test_a_chest_in_the_air_is_not_solid() -> void:
	var c := Chest.new()
	c.loot_table = "event_rich"
	TestCase.tree.root.add_child(c)
	check(c.is_solid(), "one that stands there is")
	c.fly()
	check(not c.is_solid(), "thrown up it is not: it pressed players into the ground")
	var who := PlayerController.new()
	who.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	TestCase.tree.root.add_child(who)
	who.global_position = Vector3(0.9, 0, 0)
	c.land()
	c._physics_process(0.016)
	check(not c.is_solid(), "nor while someone stands in it")
	who.global_position = Vector3(3, 0, 0)
	c._physics_process(0.016)
	check(c.is_solid(), "solid once they have stepped out")
	check(not c.is_physics_processing(), "and it stops looking")
	for n in [c, who]:
		TestCase.tree.root.remove_child(n)
		n.free()
