extends TestCase
## Step 550: from the Leviathan to Gloamfen. The goal line leads on, the camp's portal calls until your first trip, and the first look plays.


func _past_spire() -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	Goals.settle_first_steps(p)
	p.record_clear(Goals.SPIRE, 700.0, Enums.Mode.NORMAL)
	return p


func test_the_goal_line_leads_to_gloamfen() -> void:
	var p := _past_spire()
	eq(QuestLog.current(p)[0], QuestLog.TOLD, "the Shardkeeper first")
	var pages: Array = QuestLog.beat(p, "keeper").pages
	check(pages[-1].find("mine") < pages[-1].find("Gloamfen"), "who names Gloamfen last")
	QuestLog.hear(p, QuestLog.TOLD)
	check(QuestLog.current(p)[1].contains("Gloamfen"), "the line says where")
	var rows := GameMenus.quest_page(p)
	eq(rows.filter(func(r): return r.get("tag", "") == "NOW").size(), 1, "one thing to do now")
	eq(rows.filter(func(r): return r.get("tag", "") == "ANY TIME").size(), 2, "and the mine and Saltmere's Ordeal (step 571), any time")


func test_the_mine_leads_once_the_story_is_told() -> void:
	var p := _past_spire()
	for c in QuestLog.CHAPTERS:
		for s in c.steps:
			if s[0] in [Goals.SPIRE, QuestLog.HOLLOW, QuestLog.CRUCIBLE, QuestLog.CITADEL]:
				p.record_clear(s[0], 700.0, Enums.Mode.NORMAL)
			elif s[0] != &"deep":
				p.quests_done[s[0]] = true
	eq(QuestLog.current(p)[0], &"deep")
	p.deep_open = true
	check(QuestLog.current(p).is_empty(), "then nothing is left")


func test_gloamfen_calls_until_the_first_trip() -> void:
	var fen := RegionDef.gloamfen()
	var p := PlayerProgress.new()
	check(not fen.is_new(p), "shut")
	p = _past_spire()
	check(fen.is_new(p), "just opened")
	check(not RegionDef.saltmere().is_new(p) and not fen.is_new(null), "nowhere else")
	p.quests_done[GloamfenField.SEEN] = true
	check(not fen.is_new(SaveService.from_dict(SaveService.to_dict(p))), "been there, and the save knows")
	p = _past_spire()
	p.quests_done[QuestLog.WREN] = true
	check(not fen.is_new(p), "a save from before the flag that has met Wren")


func test_the_portal_says_it_too() -> void:
	var portal := RealmPortal.new()
	portal.tech = true
	(Engine.get_main_loop() as SceneTree).root.add_child(portal)
	eq(portal.prompt(), "choose where to travel")
	portal.call_to(RegionDef.gloamfen())
	check(portal.prompt().contains("Gloamfen"), "never colour alone")
	portal.call_to(null)
	eq(portal.prompt(), "choose where to travel")
	portal.free()


func _glimpse(home: Array) -> GloamfenGlimpse:
	var g := GloamfenGlimpse.play((Engine.get_main_loop() as SceneTree).root, func(): home.append(true))
	g.set_process(false)
	for i in 12:
		g._process(0.1)
	return g


func test_the_first_look_takes_you_home_and_ends_by_itself() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var home := []
	var ended := []
	var g := _glimpse(home)
	g.finished.connect(func(): ended.append(true))
	eq(home.size(), 1, "home once, behind the black")
	check(tree.paused, "the world waits")
	for i in 90:
		if ended.is_empty():
			g._process(0.1)
	eq(ended.size(), 1)
	g.free()
	check(not tree.paused and not tree.root.disable_3d, "and goes on")


func test_two_presses_skip_it() -> void:
	var home := []
	var g := _glimpse(home)
	g._process(0.1)
	for i in 5:
		g._process(0.1)
	var press := InputEventKey.new()
	press.pressed = true
	g._input(press)
	check(g._left < 0.0, "one press only asks")
	g._input(press)
	check(g._left > 0.0, "the second one leaves")
	g.free()
