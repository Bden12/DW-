extends TestCase
## Step 719: three plain faults found by the field review. An event that got away is never called complete,
## the dungeon door shows your best time, and the portal says how a gate waystone is really won.


func _field(kind: StringName) -> SaltmereFlats:
	var f := SaltmereFlats.new()
	f.forced_waysides = [""]
	f.rng.seed = 11
	f.forced_events = [kind]
	f.forced_hunt = 0
	f.forced_chain = 1
	TestCase.tree.root.add_child(f)
	return f


func _drop(f: Node) -> void:
	TestCase.tree.root.remove_child(f)
	f.free()


func test_a_wisp_that_goes_out_is_lost_not_complete() -> void:
	var f := _field(&"wisp")
	var ev: Dictionary = f.events[0]
	var w: WispRun = ev.node
	w.tick(0.1, [w.rings[0]] as Array[Vector3])
	w.tick(WispRun.BANK + 0.1, [] as Array[Vector3])
	check(ev.done and ev.get("failed", false), "over, and marked as lost")
	check(not ev.has("reward_chest"), "with no chest")
	f.finish_event(ev)
	check(ev.failed and not ev.has("reward_chest"), "and it can't be finished afterwards")
	_drop(f)


func test_a_wisp_run_to_the_end_is_not_lost() -> void:
	var f := _field(&"wisp")
	var ev: Dictionary = f.events[0]
	for at in ev.node.rings:
		ev.node.tick(0.5, [at] as Array[Vector3])
	check(ev.done and not ev.get("failed", false) and ev.reward_chest is Chest, "won, with its chest")
	_drop(f)


func test_the_hoard_that_gets_away_is_lost() -> void:
	var f := _field(&"satchel")
	var ev: Dictionary = f.events[0]
	ev.node.wake()
	for i in 3000:
		ev.node.tick(0.05, [] as Array[Vector3])
	check(ev.done and ev.get("failed", false), "lost")
	_drop(f)


func test_the_door_shows_your_best_time() -> void:
	var p := PlayerProgress.new()
	var arena: GDScript = load("res://scripts/world/test_arena.gd")
	eq(arena.best_time_line(p.dungeon_records.get(DrownedSpire.ID, {})), "", "nothing before the first clear")
	p.record_clear(DrownedSpire.ID, 725.0, Enums.Mode.NORMAL)
	check(arena.best_time_line(p.dungeon_records[DrownedSpire.ID]).contains(DungeonRun.format_time(725.0)), "then the saved time")


func test_the_portal_says_how_a_gate_is_won() -> void:
	for id in [&"saltmere_flats", &"gloamfen", &"aetherworks"]:
		check(GameMenus.attune_line(id, "the gate").begins_with("Win the siege"), "%s: a siege stands in the way" % id)
	check(GameMenus.attune_line(&"skyreach", "the gate").begins_with("Touch"), "the Skyreach has none")
