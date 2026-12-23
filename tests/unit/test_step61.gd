extends TestCase
## Step 61 (GDD 21 §7, G1 and G4): the goal ledger and the records plaque.


func _p() -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	return p


func test_twenty_to_thirty_goals_with_unique_ids_some_hidden() -> void:
	var gs := Goals.all()
	# Region 2 adds its own, hidden until met (step 157: the Matriarch and the Hollow's clears); region 3 too (step 258).
	# Step 427: two for each boss of the second floors, so the room grows to 80.
	check(gs.size() >= 20 and gs.size() <= 80, "20-80 goals, got %d" % gs.size())
	var ids := {}
	var hidden := 0
	for g in gs:
		check(not ids.has(g.id), "unique id %s" % g.id)
		ids[g.id] = true
		hidden += 1 if g.hidden else 0
		check(int(g.reward.get("shards", 0)) > 0, "%s pays shards" % g.id)
		if g.reward.has("disk"):
			check(SliceContent.disk(g.reward.disk) != null, "%s disk exists" % g.id)
	check(hidden >= 3, "some are hidden")


func test_every_region_kind_has_a_hunt_goal() -> void:
	for k in Goals.ENEMY_KINDS:
		check(SliceContent.ENEMIES.has(k), "%s is a real kind" % k)
		check(not Goals.find(StringName("kill_" + k.to_snake_case().replace(" ", "_"))).is_empty(), "%s has a goal" % k)


func test_hidden_until_met_then_claim_once() -> void:
	var p := _p()
	var g := Goals.find(&"super_elite")
	check(not Goals.is_visible(p, g), "hidden at first")
	check(not Goals.claim(p, g.id), "can't claim before it's met")
	p.add_kill(&"super_elite")
	check(Goals.is_visible(p, g) and Goals.is_done(p, g), "shows once met")
	var before := p.shards_banked
	check(Goals.claim(p, g.id), "claims")
	check(p.shards_banked == before + 200, "pays its shards")
	check(not Goals.claim(p, g.id), "only once")
	check(not Goals.claimable(p).has(g), "no longer claimable")


func test_progress_reads_existing_counters() -> void:
	var p := _p()
	var hunt := Goals.find(&"kill_gristlehop")
	p.add_kill(Goals.kill_key("Gristlehop"), 9)
	check(Goals.value(p, hunt) == 9 and not Goals.is_done(p, hunt), "9 of 10")
	p.add_kill(Goals.kill_key("Gristlehop"))
	check(Goals.is_done(p, hunt), "10 done")
	p.level = 10
	check(Goals.is_done(p, Goals.find(&"level_10")), "level goal")
	p.kills[Goals.secret_key("Y")] = 1
	p.kills[Goals.secret_key("X")] = 1
	check(Goals.value(p, Goals.find(&"secret_1")) == 2, "secrets count by mark")
	check(not Goals.is_done(p, Goals.find(&"secret_all")), "not all four")
	p.quests_done[&"waystone_spire_gate"] = true
	check(Goals.is_done(p, Goals.find(&"waystone")), "waystone flag")


func test_records_goals() -> void:
	var p := _p()
	check(not Goals.is_done(p, Goals.find(&"spire_clear")), "no clear yet")
	p.record_clear(&"drowned_spire", 700.0, Enums.Mode.NORMAL)
	check(Goals.is_done(p, Goals.find(&"spire_clear")), "cleared")
	check(Goals.is_done(p, Goals.find(&"spire_fast")), "under 12 minutes")
	check(not Goals.is_done(p, Goals.find(&"spire_hard")), "not on Hard")
	p.record_clear(&"drowned_spire", 900.0, Enums.Mode.HARD)
	check(Goals.is_done(p, Goals.find(&"spire_hard")), "Hard cleared")


func test_disk_reward_goes_to_the_bag() -> void:
	var p := _p()
	p.add_kill(&"leviathan_no_disk")
	var n := p.inventory.disk_count(&"hp_disk_a")
	check(Goals.claim(p, &"no_disk"), "claims")
	check(p.inventory.disk_count(&"hp_disk_a") == n + 3, "three disks")


func test_claims_survive_a_save() -> void:
	var p := _p()
	p.add_kill(&"parry", 12)
	Goals.claim(p, &"parry_10")
	var q := SaveService.from_dict(SaveService.to_dict(p))
	check(q.goals_claimed.has(&"parry_10"), "claimed is saved")
	check(int(q.kills.get(&"parry", 0)) == 12, "the counter too")
	check(not Goals.claim(q, &"parry_10"), "still can't claim twice")


func test_rank_by_time_and_mode() -> void:
	var id := &"drowned_spire"
	check(Records.rank(id, 400.0) == "S", "fast is S")
	check(Records.rank(id, 500.0) == "A", "A")
	check(Records.rank(id, 800.0) == "B", "B")
	check(Records.rank(id, 1100.0) == "C", "C")
	check(Records.rank(id, 2000.0) == "D", "slow is D")
	check(Records.rank(id, 500.0, int(Enums.Mode.HARD)) == "S", "Hard gets slack")
	check(Records.rank(id, INF) == "-", "no time, no rank")


func test_plaque_text() -> void:
	var p := _p()
	check(FrontierCamp.plaque_text(p).contains("Not cleared"), "empty before a clear")
	p.record_clear(&"drowned_spire", 512.3, Enums.Mode.NORMAL)
	var t := FrontierCamp.plaque_text(p)
	check(t.contains("08:32.3") and t.contains("Rank A") and t.contains(DrownedSpire.NAME), "time and rank: " + t)


func test_waystone_shows_the_record() -> void:
	var w := Waystone.new()
	var p := _p()
	w.plaque = func() -> String: return Records.line(p, &"drowned_spire")
	tree.root.add_child(w)
	p.record_clear(&"drowned_spire", 300.0, Enums.Mode.NORMAL)
	w.refresh()
	check(w._plate.text.contains("Rank S"), "plate reads the rank")
	w.queue_free()


func test_ledger_page_hides_hidden_and_marks_claimable() -> void:
	var p := _p()
	p.add_kill(&"parry", 10)
	var player := PlayerController.new()
	player.progress = p
	var menu := MenuScreen.new()
	var rows := GameMenus.goals_page(menu, player)
	check(rows[0].tag == "CLAIM", "claimable first")
	check(rows.back().text == "? ? ?" and "hidden" in rows.back().tag, "hidden are counted, not named")
	player.free()
	menu.free()
