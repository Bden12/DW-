extends TestCase
## Step 476 (roadmap Phase 3 item 11): the quest log's second chapter, Gloamfen's.


func _p() -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	Goals.settle_first_steps(p)
	return p


func _past_spire() -> PlayerProgress:
	var p := _p()
	p.record_clear(Goals.SPIRE, 700.0, Enums.Mode.NORMAL)
	QuestLog.settle(p)
	return p


func _now(p: PlayerProgress) -> StringName:
	var s := QuestLog.current(p)
	return s[0] if not s.is_empty() else &""


func test_the_chapter_from_wren_to_the_shardkeeper() -> void:
	var p := _past_spire()
	p.deep_open = true
	for want in [QuestLog.WREN, QuestLog.IDOLS, QuestLog.GATE2, QuestLog.SIEGE2]:
		eq(_now(p), want)
		p.quests_done[want] = true
	eq(_now(p), QuestLog.HOLLOW)
	p.record_clear(QuestLog.HOLLOW, 900.0, Enums.Mode.NORMAL)
	eq(_now(p), QuestLog.TOLD2)
	var had := p.shards_banked
	eq(QuestLog.hear(p, QuestLog.beat(p, "keeper").flag), 600)
	eq(QuestLog.hear(p, QuestLog.TOLD2), 0, "paid once")
	eq(p.shards_banked, had + 600)
	check(QuestLog.beat(p, "keeper").is_empty() and QuestLog.is_over(p, 1), "all told")
	eq(_now(p), QuestLog.IMRE, "and the Aetherworks' begins (step 478)")


func test_the_mine_waits_without_holding_gloamfen_up() -> void:
	var p := _past_spire()
	eq(_now(p), QuestLog.WREN, "Gloamfen leads, not the first chapter's errand (step 550)")
	QuestLog.hear(p, QuestLog.beat(p, "wren").flag)
	eq(_now(p), QuestLog.IDOLS)
	p.record_clear(QuestLog.HOLLOW, 900.0, Enums.Mode.NORMAL)
	QuestLog.hear(p, QuestLog.TOLD2)
	eq(_now(p), QuestLog.IMRE, "and so does the next region")
	eq(QuestLog.step_in(p, 0)[0], &"deep", "the mine is still in the log")


func test_gloamfen_is_not_given_away_early() -> void:
	var p := _p()
	eq(QuestLog.chapter(p), 0)
	for r in GameMenus.quest_page(p):
		check(not r.text.contains("Mere"), "no second chapter before the Spire")
	p.quests_done[QuestLog.IDOLS] = true
	check(QuestLog.beat(p, "wren").is_empty(), "Wren doesn't explain idols you have lit")
	p.record_clear(Goals.SPIRE, 700.0, Enums.Mode.NORMAL)
	p.record_clear(QuestLog.HOLLOW, 900.0, Enums.Mode.NORMAL)
	eq(QuestLog.beat(p, "keeper").flag, QuestLog.TOLD, "the oldest news first")
	QuestLog.hear(p, QuestLog.TOLD)
	eq(QuestLog.beat(p, "keeper").flag, QuestLog.TOLD2)


func test_saves_from_before_this_chapter() -> void:
	var p := _past_spire()
	p.quests_done[QuestLog.SIEGE2] = true
	var d := SaveService.to_dict(p)
	d["quests_aware"] = 1
	eq(_now(SaveService.from_dict(d)), QuestLog.HOLLOW, "picks up where it stands")
	p.record_clear(QuestLog.HOLLOW, 900.0, Enums.Mode.NORMAL)
	d = SaveService.to_dict(p)
	eq(_now(SaveService.from_dict(d)), QuestLog.TOLD2, "a new save still has it to tell")
	d["quests_aware"] = 1
	var old := SaveService.from_dict(d)
	check(QuestLog.is_over(old, 1), "an old one heard it long ago")
	eq(old.shards_banked, p.shards_banked, "nothing paid")


func test_the_log_page_with_two_chapters() -> void:
	var p := _past_spire()
	p.quests_done[QuestLog.IDOLS] = true
	var rows := GameMenus.quest_page(p)
	eq(rows[1].tag, "NOW")
	eq(rows[1].text, "Reach the Hollow's gate", "the chapter you are in first")
	eq(rows.filter(func(r): return r.get("tag", "") == "NOW").size(), 1, "one thing to do now")
	eq(rows.filter(func(r): return r.get("tag", "") == "ANY TIME").size(), 3, "the mine is still open too (step 550), and both regions' Ordeals (steps 571, 572)")


func test_every_step_has_its_words() -> void:
	for c in QuestLog.CHAPTERS.size():
		for s in QuestLog.CHAPTERS[c].steps:
			eq(s.size(), 4)
		for id in QuestLog.CHAPTERS[c].road:
			check(QuestLog.index_of(id, c) >= 0, "%s is a step" % id)
	eq(QuestLog.GATES.keys(), [SaltmereFlats.ID, GloamfenField.ID, AetherworksField.ID])
