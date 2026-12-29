extends TestCase
## Step 458 (roadmap Phase 3 item 11): region 1's quest log, the talks that move it on, and the goal line.


func _p() -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	Goals.settle_first_steps(p)
	return p


func _now(p: PlayerProgress) -> StringName:
	var s := QuestLog.current(p)
	return s[0] if not s.is_empty() else &""


func test_the_chapter_from_first_word_to_the_mine() -> void:
	var p := _p()
	eq(_now(p), QuestLog.KEEPER)
	eq(QuestLog.beat(p, "keeper").flag, QuestLog.KEEPER)
	eq(QuestLog.hear(p, QuestLog.KEEPER), 0)
	check(QuestLog.beat(p, "keeper").is_empty(), "said once")
	eq(_now(p), QuestLog.TAMSIN)
	QuestLog.hear(p, QuestLog.beat(p, "tamsin").flag)
	eq(_now(p), QuestLog.GATE)
	p.quests_done[QuestLog.GATE] = true
	eq(_now(p), GateSiege.FLAG)
	p.quests_done[GateSiege.FLAG] = true
	eq(_now(p), Goals.SPIRE)
	p.record_clear(Goals.SPIRE, 700.0, Enums.Mode.NORMAL)
	eq(_now(p), QuestLog.TOLD)
	var had := p.shards_banked
	eq(QuestLog.hear(p, QuestLog.beat(p, "keeper").flag), QuestLog.TOLD_SHARDS)
	eq(QuestLog.hear(p, QuestLog.TOLD), 0, "paid once")
	eq(p.shards_banked, had + QuestLog.TOLD_SHARDS)
	eq(_now(p), QuestLog.WREN, "Gloamfen leads at once: the mine is an errand (step 550)")
	check(not QuestLog.is_over(p, 0), "which stays in the log")
	p.deep_open = true
	check(QuestLog.is_over(p, 0), "the chapter is over")
	eq(_now(p), QuestLog.WREN)


func test_walking_past_people_never_holds_the_story_up() -> void:
	var p := _p()
	p.quests_done[QuestLog.GATE] = true
	eq(_now(p), GateSiege.FLAG, "at the gate without a word to anyone")
	check(not QuestLog.beat(p, "keeper").is_empty(), "but the Shardkeeper still has it to tell")
	p.quests_done[GateSiege.FLAG] = true
	check(QuestLog.beat(p, "tamsin").is_empty(), "Tamsin doesn't explain a dead Rotbloom")
	p.deep_open = true
	eq(_now(p), Goals.SPIRE, "finding the mine early skips nothing")
	p.record_clear(Goals.SPIRE, 700.0, Enums.Mode.NORMAL)
	eq(QuestLog.beat(p, "keeper").flag, QuestLog.TOLD, "one talk, the later one")
	QuestLog.hear(p, QuestLog.TOLD)
	check(QuestLog.beat(p, "keeper").is_empty() and QuestLog.is_over(p, 0), "all told")


func test_the_goal_line_puts_the_story_after_first_steps_and_pins() -> void:
	var p := PlayerProgress.new()
	eq(QuestLog.line(p, Goals.tracked(p)), "", "First steps lead")
	p = _p()
	eq(QuestLog.line(p, Goals.tracked(p)), "Talk to the Shardkeeper")
	p.goal_pinned = &"parry_10"
	eq(QuestLog.line(p, Goals.tracked(p)), "", "a pin wins")
	p.goal_pinned = &""
	p.add_kill(Goals.kill_key(Goals.ENEMY_KINDS[0]), 12)
	var done: Dictionary = Goals.all()[Goals.FIRST_STEPS.size()]
	eq(QuestLog.line(p, done), "", "so does a goal waiting to be claimed")


func test_saves_old_and_new() -> void:
	var p := _p()
	p.quests_done[QuestLog.KEEPER] = true
	eq(_now(SaveService.from_dict(SaveService.to_dict(p))), QuestLog.TAMSIN, "a new save keeps its place")
	p.record_clear(Goals.SPIRE, 700.0, Enums.Mode.NORMAL)
	eq(_now(SaveService.from_dict(SaveService.to_dict(p))), QuestLog.TOLD)
	var d := SaveService.to_dict(p)
	d.erase("quests_aware")
	var old := SaveService.from_dict(d)
	eq(_now(old), QuestLog.WREN, "an old save past the Spire is sent on to Gloamfen")
	eq(old.shards_banked, p.shards_banked, "nothing paid")


func test_the_talk_page_and_the_log() -> void:
	var p := _p()
	var menu := MenuScreen.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	var heard := [0]
	var beat := QuestLog.beat(p, "keeper")
	GameMenus.talk(menu, "Shardkeeper", &"keeper_shard", beat, func(): heard[0] += 1)
	check(menu._hero_col.visible and not menu._stat_grid.visible, "their portrait, no stats")
	for i in beat.pages.size():
		eq(heard[0], 0, "not before the end")
		eq(menu._entries[0].desc, beat.pages[i])
		menu._entries[0].action.call()
	eq(heard[0], 1)
	check(not menu.is_open() and menu.speaker == &"", "closed, and nobody left in the portrait")
	menu.free()
	var rows := GameMenus.quest_page(p)
	eq([rows[0].tag, rows[-1].tag, rows.size()], ["NOW", "6 ahead", 2], "nothing given away")
	p.quests_done[QuestLog.GATE] = true
	eq(GameMenus.quest_page(p).size(), 6, "the Ordeal's line too, once you are out on the track (step 571)")
