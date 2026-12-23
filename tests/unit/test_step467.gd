extends TestCase
## Step 467 (roadmap Phase 6): the camp's job board: what it asks, what it pays, swaps, saves and the board itself.


func _p() -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	for k in ["Mirebulb", "Gristlehop", "Warcaller", "Gullrake"]:
		p.add_kill(Goals.kill_key(k), 3)
	p.add_kill(&"chest", 4)
	p.add_kill(&"spire_leviathan")
	p.record_clear(Goals.SPIRE, 700.0, Enums.Mode.NORMAL)
	return p


func _rng(s := 1) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


func _finish(p: PlayerProgress, i: int) -> void:
	var r := Jobs.read(p.jobs[i].id)
	p.add_kill(r.key, r.need)


func test_every_job_reads_well_and_can_be_paid() -> void:
	var ids: Array[String] = []
	for k in Encounter.ROLES:
		ids.append("hunt:" + k)
	for k in Jobs.COUNTS:
		ids.append("count:" + k)
	for k in Jobs.BOSSES:
		ids.append("boss:" + k)
	for k in Jobs.SIEGES:
		ids.append("siege:" + k)
	for id in ids:
		var r := Jobs.read(id)
		check(not r.is_empty() and r.need > 0 and Jobs.PAY.has(r.type) and not "%" in r.desc, "%s: %s" % [id, r])
	for bad in ["", "hunt:Nobody", "boss:", "nonsense", "count:hunt"]:
		check(Jobs.read(bad).is_empty(), "'%s' is no job" % bad)


func test_only_what_you_have_met_and_never_twice() -> void:
	check(Jobs.pool(PlayerProgress.new()).is_empty(), "a new player is asked nothing")
	for s in 40:
		var p := _p()
		Jobs.fill(p, _rng(s))
		eq(p.jobs.size(), Jobs.SLOTS)
		var ids := p.jobs.map(func(j): return j.id)
		for id in ids:
			check(id in Jobs.pool(p), "%s was met" % id)
			eq(ids.count(id), 1)
		check(ids.filter(func(id): return id.begins_with("hunt:")).size() <= 2, "not all hunts: %s" % [ids])


func test_a_job_counts_from_when_it_went_up_and_pays_once() -> void:
	var p := _p()
	Jobs.fill(p, _rng())
	var job: Dictionary = p.jobs[1]
	eq(Jobs.done_so_far(p, job), 0, "old kills don't count")
	eq(Jobs.collect(p, 1, _rng()), "", "not yet")
	_finish(p, 1)
	eq(Jobs.ready(p), 1)
	var had := p.shards_banked
	check(Jobs.collect(p, 1, _rng()) != "", "pays")
	eq(p.shards_banked, had + int(job.pay))
	eq(p.jobs.size(), Jobs.SLOTS, "the next goes up")
	check(p.jobs[1].id != job.id and Jobs.ready(p) == 0, "a different one, in its place, from nothing")


func test_every_fifth_adds_a_chest_and_harder_modes_pay_more() -> void:
	var p := _p()
	for n in 10:
		Jobs.fill(p, _rng(n))
		_finish(p, 0)
		Jobs.collect(p, 0, _rng(n))
		@warning_ignore("integer_division")
		eq(BuildTargets.chests(p), (n + 1) / 5)
	eq(Jobs.tier(p), 1)
	p.modes_unlocked = [1, 2] as Array[int]
	eq(Jobs.tier(p), 3)


func test_a_swap_is_earned_by_a_clear_and_never_loses_a_job() -> void:
	var p := _p()
	Jobs.fill(p, _rng())
	var was: String = p.jobs[0].id
	check(Jobs.swap(p, 0, _rng()), "the clear earned one")
	check(p.jobs[0].id != was and p.jobs.size() == Jobs.SLOTS, "swapped in place")
	check(not Jobs.swap(p, 0, _rng()), "only one")
	p.record_clear(Goals.SPIRE, 700.0, Enums.Mode.NORMAL)
	_finish(p, 0)
	check(not Jobs.swap(p, 0, _rng()), "a finished job is collected, not swapped")
	var few := PlayerProgress.new()
	few.add_kill(&"chest")
	few.job_swaps = 1
	Jobs.fill(few, _rng())
	check(not Jobs.swap(few, 0, _rng()), "nothing to swap it for")
	eq([few.jobs.size(), few.job_swaps], [1, 1], "job and swap both kept")


func test_saves_keep_the_board_and_old_ones_fill_it() -> void:
	var p := _p()
	Jobs.fill(p, _rng())
	p.job_swaps = 0
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveService.to_dict(p)))
	var back := SaveService.from_dict(d)
	eq(back.jobs, p.jobs)
	eq(back.job_swaps, 0)
	d.jobs[0].id = "hunt:Somebody Else"
	eq(SaveService.from_dict(d).jobs.size(), 2, "an unknown job is dropped")
	d.erase("jobs")
	eq(SaveService.from_dict(d).jobs, [])


func test_the_board_in_camp() -> void:
	var camp := FrontierCamp.new()
	camp.progress = PlayerProgress.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(camp)
	check(camp.jobs.asleep() and camp.progress.jobs.is_empty(), "asleep until a dungeon is cleared")
	var p := _p()
	camp.apply_progress(p)
	eq(p.jobs.size(), Jobs.SLOTS, "awake and filled")
	check(not camp.jobs._ticks.any(func(t): return t.visible), "nothing to collect")
	_finish(p, 2)
	camp.apply_progress(p)
	eq(camp.jobs._ticks.map(func(t): return t.visible).count(true), Jobs.ready(p), "a tick for each done")
	var menu := MenuScreen.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	var saves := [0]
	var rows := GameMenus._jobs_page(menu, p, camp.jobs, func(): saves[0] += 1, _rng())
	eq(rows[2].tag, "COLLECT")
	rows[2].action.call()
	eq(saves[0], 1, "saved")
	eq(GameMenus.quest_page(p).filter(func(r): return r.get("header", false) and r.text == "Jobs").size(), 1, "the quest log lists them too")
	menu.free()
	camp.free()
