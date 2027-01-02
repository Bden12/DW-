extends TestCase
## Step 721: prizes look their size (a won surge grows instead of shrinking, a better chest has a crown), an event names its
## prize when it starts, and the field's panel counts the crossing.


func _field(kinds: Array) -> SaltmereFlats:
	var f := SaltmereFlats.new()
	f.forced_waysides = [""]
	f.forced_hunt = 0
	f.forced_bounty = 0
	f.forced_chain = 0
	f.forced_events.assign(kinds)
	TestCase.tree.root.add_child(f)
	return f


func _drop(f: FieldArea) -> void:
	TestCase.tree.root.remove_child(f)
	f.free()


func test_a_crystal_stands_for_what_is_in_it() -> void:
	near(AetherBloom.size_for(18), 1.0, 0.01, "a plain bloom")
	check(AetherBloom.size_for(BloomSurge.SHARDS) > 1.8, "a won surge is the biggest it has been")
	check(AetherBloom.size_for(35) > 1.3, "a fallen star is bigger than a plain bloom")
	check(AetherBloom.size_for(18 * 50) <= 2.1, "and none blocks the view")


func test_a_better_chest_is_told_by_its_shape() -> void:
	eq(Chest.prize_rank("field_chest"), 0, "one you only walk up to is plain")
	eq(Chest.prize_rank("event"), 1, "an event's has a crown")
	eq(Chest.prize_rank("event_rich"), 2, "a hard one's three")
	eq(Chest.prize_rank("gate_3"), 2, "the gate's too")
	var c := Chest.new()
	c.loot_table = "event_rich"
	TestCase.tree.root.add_child(c)
	eq(c._gems.get_child_count(), 3, "three gems")
	eq(c.scale, Vector3.ONE, "the chest itself stays at one, for the toss")
	c.interact(null)
	check(not c._gems.visible, "gone once you open it")
	c._gems.visible = true
	c.show_open()
	check(not c._gems.visible, "and on one a saved run lays back open")
	TestCase.tree.root.remove_child(c)
	c.free()


func test_an_event_names_the_prize_it_pays() -> void:
	for kind in FieldEventKit.TITLES:
		var line := FieldEventKit.prize_line(kind)
		if kind in [&"trader", &"well", &"traveler"]:
			eq(line, "", "%s says it itself" % kind)
		else:
			check(line.contains("Rare or better"), "%s names its prize" % kind)
	for kind in [&"surge", &"cairns", &"colour", &"burrow", &"meteor"]:   # the words match the chest that comes
		var f := _field([kind])
		var ev: Dictionary = f.events[0]
		f.fire_event(ev)
		f.finish_event(ev)
		eq(ev.reward_chest.loot_table == "event_rich", kind in FieldEventKit.RICH, "%s: the chest it said" % kind)
		check(FieldEventKit.claim_line(ev).contains("chest"), "%s: and it says to open it" % kind)
		_drop(f)


func test_the_panel_counts_what_you_won() -> void:
	var f := _field([&"colour", &"wisp", &"cairns"])
	eq(f.events_won(), [0, 3] as Array[int], "three on this trip")
	f.fire_event(f.events[0])
	f.finish_event(f.events[0])
	f.lose_event(f.events[1])
	eq(f.events_won(), [1, 3] as Array[int], "one won, and the one that got away is not")
	_drop(f)
