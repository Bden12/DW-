extends TestCase
## Step 454 (PLAN-first-ten T6): the quiet camp. Devices you can't use yet sleep, and the First steps lead the goal line.


func _camp(p: PlayerProgress) -> FrontierCamp:
	var camp := FrontierCamp.new()
	camp.progress = p
	(Engine.get_main_loop() as SceneTree).root.add_child(camp)
	return camp


func _stone(camp: FrontierCamp) -> Vendor:
	return camp.vendors.filter(func(v): return v.vendor_id == &"modes")[0]


func _lights(n: Node) -> int:
	return n.find_children("*", "Light3D", true, false).filter(func(l): return l.visible).size()


## How many of its meshes still glow (its sign and its keeper aside).
func _glowing(n: Node) -> int:
	var out := 0
	for c in n.get_children():
		if c is HoloSign or c is CreatureModel or c.name in CampSleep.FX:
			continue
		if c is MeshInstance3D:
			for i in c.mesh.get_surface_count():
				out += 1 if CampSleep._glows(c.get_active_material(i)) else 0
		out += _glowing(c)
	return out


func test_a_new_camp_is_quiet() -> void:
	var camp := _camp(PlayerProgress.new())
	var used := [0]
	for d in [camp.engine, camp.blightwell, camp.wager, camp.fault_gate, _stone(camp)]:
		d.used.connect(func(_p): used[0] += 1)
		check(d.asleep() and d.prompt().begins_with("Asleep. It wakes when"), "says when it wakes: %s" % d.prompt())
		check(not d.needs_button(), "a note, not a button")
		eq(d.map_icon(), "", "off the map")
		eq(_lights(d), 0, "its lights are out")
		eq(_glowing(d), 0, "nothing on it glows")
		d.interact(null)
	eq(used[0], 0, "and using it does nothing")
	for v in camp.vendors:
		if v.vendor_id != &"modes":
			check(not v.asleep() and v.map_icon() == "shop", "%s is open" % v.vendor_id)
	camp.free()


func test_each_device_wakes_on_its_own_and_says_so_once() -> void:
	var p := PlayerProgress.new()
	var camp := _camp(p)
	var news: Array = []
	camp.woke.connect(func(names): news.append(names))
	p.record_clear(&"drowned_spire", 700.0, Enums.Mode.NORMAL)
	camp.apply_progress(p)
	eq(news, [["Distortion Engine", "Blightwell", "Job board"]], "what a first clear wakes")
	check(camp.engine.map_icon() == "shop" and camp.engine.needs_button(), "ready to use")
	check(_glowing(camp.engine) > 0 and _lights(camp.engine) > 0 and camp.engine.is_processing(), "lit and turning")
	check(camp.wager.asleep() and camp.fault_gate.asleep() and _stone(camp).asleep(), "the rest sleep on")
	p.add_kill(&"zenith_sovereign")
	p.unlock_after_master(Enums.Mode.NORMAL)
	camp.apply_progress(p)
	eq(news[-1], ["Long Wager", "Mode Stone"])
	check(camp.fault_gate.asleep(), "the Faults wait for Nightmare")
	p.overload_open = true
	camp.apply_progress(p)
	eq(news[-1], ["Aether Fault gate"])
	camp.apply_progress(p)
	eq(news.size(), 3, "said once")
	camp.free()


func test_a_camp_that_opens_awake_has_no_news_and_its_own_glow_back() -> void:
	var fresh := _camp(PlayerProgress.new())
	var p := PlayerProgress.new()
	p.modes_unlocked = [1] as Array[int]   # an old save: Hard is open, the Sovereign never fell
	p.record_clear(&"drowned_spire", 700.0, Enums.Mode.NORMAL)
	var camp := _camp(p)
	check(not _stone(camp).asleep(), "an old save keeps its Mode Stone")
	var lit := _glowing(camp.engine)
	fresh.apply_progress(p)
	eq(_glowing(fresh.engine), lit, "waking gives back what sleep took")
	eq(_glowing(_stone(fresh)), _glowing(_stone(camp)), "the stall's prop too")
	camp.free()
	fresh.free()


func test_the_first_steps_lead_the_goal_line() -> void:
	var p := PlayerProgress.new()
	eq(Goals.tracked(p).id, Goals.FIRST_CAMP)
	p.quests_done[Goals.FIRST_CAMP] = true
	eq(Goals.tracked(p, Goals.FIRST_CAMP).id, Goals.FIRST_PORTAL, "a done step hands over at once")
	p.quests_done[Goals.FIRST_PORTAL] = true
	eq(Goals.tracked(p, Goals.FIRST_PORTAL).id, Goals.FIRST_PACK)
	p.quests_done[Goals.FIRST_PACK] = true
	check(Goals.line_text(p, Goals.tracked(p, Goals.FIRST_PACK)).ends_with("claim it at the Shardkeeper"), "the last one teaches claiming")
	for id in Goals.FIRST_STEPS:
		check(Goals.claim(p, id), "%s pays" % id)
	eq(p.shards_banked, 90)


func test_an_old_save_took_its_first_steps_long_ago() -> void:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	var d := SaveService.to_dict(p)
	d.erase("steps_aware")   # as a save from before step 454
	var old := SaveService.from_dict(d)
	for id in Goals.FIRST_STEPS:
		check(Goals.is_claimed(old, Goals.find(id)), "%s is behind it" % id)
	eq(old.shards_banked, p.shards_banked, "nothing paid")
	p.quests_done[Goals.FIRST_CAMP] = true
	var newer := SaveService.from_dict(SaveService.to_dict(p))
	check(not newer.quests_done.has(Goals.FIRST_PORTAL) and newer.goals_claimed.is_empty(), "a new save keeps its place")
