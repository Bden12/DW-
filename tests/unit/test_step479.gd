extends TestCase
## Step 479 (roadmap Phase 3 item 11): the quest log's last chapter, the Skyreach's, and the ending.


func _past_crucible() -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	Goals.settle_first_steps(p)
	for id in [QuestLog.HOLLOW, Goals.SPIRE, QuestLog.CRUCIBLE]:
		p.record_clear(id, 900.0, Enums.Mode.NORMAL)
	p.deep_open = true
	QuestLog.settle(p)
	return p


func _now(p: PlayerProgress) -> StringName:
	var s := QuestLog.current(p)
	return s[0] if not s.is_empty() else &""


func test_the_chapter_from_aurelle_to_the_ending() -> void:
	var p := _past_crucible()
	eq(_now(p), QuestLog.AURELLE)
	eq(QuestLog.hear(p, QuestLog.beat(p, "aurelle").flag), 0)
	for want in [QuestLog.HOOK, QuestLog.SUN, QuestLog.MOON, QuestLog.STAR]:
		eq(_now(p), want)
		p.quests_done[want] = true
	eq(_now(p), QuestLog.CITADEL)
	check(QuestLog.beat(p, "keeper").is_empty(), "nothing to tell yet")
	p.record_clear(QuestLog.CITADEL, 1200.0, Enums.Mode.NORMAL)
	eq(_now(p), QuestLog.TOLD4)
	var beat := QuestLog.beat(p, "keeper")
	check(beat.get("end", false), "the last words")
	var had := p.shards_banked
	eq(QuestLog.hear(p, beat.flag), 2000)
	eq(p.shards_banked, had + 2000)
	check(QuestLog.current(p).is_empty() and QuestLog.beat(p, "keeper").is_empty(), "the story is over")
	eq(QuestLog.line(p, {}), "", "and the line goes back to goals")


func test_the_moon_and_the_star_in_either_order() -> void:
	var p := _past_crucible()
	p.quests_done[QuestLog.SUN] = true
	p.quests_done[QuestLog.STAR] = true
	eq(_now(p), QuestLog.MOON, "the Star first leaves the Moon to do")
	p.quests_done[QuestLog.MOON] = true
	eq(_now(p), QuestLog.CITADEL)


func test_an_old_save_past_the_sovereign_still_hears_the_ending() -> void:
	var p := _past_crucible()
	p.record_clear(QuestLog.CITADEL, 1200.0, Enums.Mode.NORMAL)
	var d := SaveService.to_dict(p)
	d["quests_aware"] = 3
	eq(_now(SaveService.from_dict(d)), QuestLog.TOLD4)
	d["quests_aware"] = 0
	eq(_now(SaveService.from_dict(d)), QuestLog.TOLD4, "and one from before any of it")
	QuestLog.hear(p, QuestLog.TOLD4)
	check(QuestLog.current(SaveService.from_dict(SaveService.to_dict(p))).is_empty(), "once")


func test_aurelle_goes_by_that_name_in_the_field() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/world/skyreach_field.gd")
	check(src.contains("\"%s\"" % QuestLog.SCOUTS.find_key("aurelle")), "the name the talk is looked up by")


func test_the_log_page_at_the_end() -> void:
	var p := _past_crucible()
	p.record_clear(QuestLog.CITADEL, 1200.0, Enums.Mode.NORMAL)
	QuestLog.settle(p)
	QuestLog.hear(p, QuestLog.TOLD4)
	var rows := GameMenus.quest_page(p)
	eq(rows.filter(func(r): return r.get("header", false)).size(), 4, "four chapters")
	eq(rows.filter(func(r): return r.get("tag", "") == "DONE").size(), 26, "every step done")
