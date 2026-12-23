extends TestCase
## Step 478 (roadmap Phase 3 item 11): the quest log's third chapter, the Aetherworks'.


func _past_hollow() -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	Goals.settle_first_steps(p)
	p.record_clear(Goals.SPIRE, 700.0, Enums.Mode.NORMAL)
	p.record_clear(QuestLog.HOLLOW, 900.0, Enums.Mode.NORMAL)
	p.deep_open = true
	QuestLog.settle(p)
	return p


func _now(p: PlayerProgress) -> StringName:
	var s := QuestLog.current(p)
	return s[0] if not s.is_empty() else &""


func test_the_chapter_from_imre_to_the_shardkeeper() -> void:
	var p := _past_hollow()
	eq(_now(p), QuestLog.IMRE)
	eq(QuestLog.hear(p, QuestLog.beat(p, "imre").flag), 0)
	for want in [QuestLog.RELAYS, QuestLog.GATE3, QuestLog.SIEGE3]:
		eq(_now(p), want)
		p.quests_done[want] = true
	eq(_now(p), QuestLog.CRUCIBLE)
	p.record_clear(QuestLog.CRUCIBLE, 1000.0, Enums.Mode.NORMAL)
	eq(_now(p), QuestLog.TOLD3)
	var had := p.shards_banked
	eq(QuestLog.hear(p, QuestLog.beat(p, "keeper").flag), 1000)
	eq(QuestLog.hear(p, QuestLog.TOLD3), 0, "paid once")
	eq(p.shards_banked, had + 1000)
	check(QuestLog.beat(p, "keeper").is_empty() and QuestLog.is_over(p, 2), "all told")
	eq(_now(p), QuestLog.AURELLE, "and the Skyreach's begins (step 479)")


func test_imre_says_nothing_of_relays_you_have_lit() -> void:
	var p := _past_hollow()
	p.quests_done[QuestLog.RELAYS] = true
	check(QuestLog.beat(p, "imre").is_empty(), "overtaken")
	eq(_now(p), QuestLog.GATE3)


func test_saves_from_before_this_chapter() -> void:
	var p := _past_hollow()
	p.record_clear(QuestLog.CRUCIBLE, 1000.0, Enums.Mode.NORMAL)
	var d := SaveService.to_dict(p)
	eq(_now(SaveService.from_dict(d)), QuestLog.TOLD3, "a new save still has it to tell")
	d["quests_aware"] = 2
	var old := SaveService.from_dict(d)
	check(QuestLog.is_over(old, 2), "an old one heard it long ago")
	eq(old.shards_banked, p.shards_banked, "nothing paid")


func test_every_scout_has_something_to_say() -> void:
	var fields := {"Scout Tamsin": SaltmereFlats.SCOUT_LINES, "Scout Wren": GloamfenField.SCOUT_LINES, "Scout Imre": AetherworksField.SCOUT_LINES}   # Aurelle's lines carry no name (test_step479)
	for who: String in fields:
		check(fields[who][0].begins_with(who + ":"), "%s goes by that name in the field" % who)
	var p := PlayerProgress.new()
	for who: String in QuestLog.SCOUTS.values():
		eq(QuestLog.beat(p, who).pages.size(), 3, who)
