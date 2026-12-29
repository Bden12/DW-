extends TestCase
## Step 439 (PLAN-faults-2 C6): the weekly Fault: its calendar, its seed, what it pays and keeps.

const MON := 1798416000.0   # Monday 28 December 2026, 00:00 UTC


func _player() -> PlayerProgress:
	var p := PlayerProgress.new()
	p.overload_open = true
	return p


func _close(p: PlayerProgress, tier: int, week: int, seconds := 60.0) -> FaultRun:
	var f := FaultRun.new(tier)
	f.week = week
	f.start()
	f.tick(seconds)
	for i in Tuning.FAULT_ROOMS:
		f.clear_room()
	f.finish()
	f.settle(p)
	return f


func test_the_week_turns_on_monday() -> void:
	eq(Time.get_datetime_dict_from_unix_time(int(MON)).weekday, Time.WEEKDAY_MONDAY)
	var w := FaultWeekly.week_at(MON)
	eq([FaultWeekly.week_at(MON - 1.0), FaultWeekly.week_at(MON + FaultWeekly.WEEK - 1.0)], [w - 1, w])
	near(FaultWeekly.seconds_left(MON), FaultWeekly.WEEK)
	eq([FaultWeekly.label(w), FaultWeekly.label(w - 1), FaultWeekly.label(w + 1)], ["2026-W53", "2026-W52", "2027-W01"])
	eq([FaultWeekly.left_text(MON), FaultWeekly.left_text(MON + 5.5 * 86400), FaultWeekly.left_text(MON + 6.5 * 86400), FaultWeekly.left_text(MON + 7 * 86400 - 60)],
		["7 days 0 h", "1 day 12 h", "12 h", "under an hour"])


func test_a_week_is_one_fault_and_the_next_another() -> void:
	var w := FaultWeekly.week_at(MON)
	eq(var_to_str(FaultWeekly.plan(w)), var_to_str(FaultWeekly.plan(w)))
	var wardens := {}
	var seeds := {}
	for i in 60:
		seeds[FaultWeekly.seed_of(w + i)] = true
		var plan := FaultWeekly.plan(w + i)
		wardens[plan.warden] = true
		var from := {}
		for r in plan.rooms:
			from[r.source] = true
		eq(from.size(), FaultRooms.DATA.size(), "rooms from every dungeon")
	eq(seeds.size(), 60)
	eq(wardens.size(), FaultWardens.DATA.size(), "every Warden takes a week")


func test_the_first_timed_close_pays_once() -> void:
	var p := _player()
	_close(p, 4, 3000, Tuning.fault_time() + 1.0)
	eq([p.fault_weeks, p.seed_picks, ChipLevels.total(p)], [{}, 0, 0], "not past the clock")
	var f := _close(p, 4, 3000)
	eq([p.chip_attempts, p.seed_picks], [{4: 1 + Tuning.WEEKLY_TRIES}, 1])
	check(f.chase_text().contains("4 tier 4 chip attempts and a Blightseed of your choice."), f.chase_text())
	f.settle(p)
	var again := _close(p, 5, 3000)
	eq([p.chip_attempts[5], p.seed_picks], [1, 1], "later closes pay as any Fault")
	check(again.week_best and not again.week_paid, "but can be a better one")
	_close(p, 4, 3001)
	eq(p.seed_picks, 2, "the next week pays again")
	var plain := _close(p, 4, FaultWeekly.NONE)
	eq([plain.week_paid, p.fault_weeks.size()], [false, 2], "an ordinary Fault is not the week's")


func test_tier_beats_time_and_ten_weeks_are_kept() -> void:
	var p := _player()
	_close(p, 4, 3000, 300.0)
	_close(p, 4, 3000, 400.0)
	eq([FaultWeekly.best(p, 3000).tier, FaultWeekly.best(p, 3000).time], [4, 300.0])
	_close(p, 4, 3000, 200.0)
	_close(p, 6, 3000, 600.0)
	_close(p, 5, 3000, 60.0)
	eq([FaultWeekly.best(p, 3000).tier, FaultWeekly.best(p, 3000).time], [6, 600.0])
	for w in range(3001, 3012):
		_close(p, 1, w)
	eq(p.fault_weeks.size(), FaultWeekly.KEEP)
	check(not p.fault_weeks.has(3000) and p.fault_weeks.has(3011), "the oldest go")


func test_the_seed_is_your_choice() -> void:
	var p := _player()
	check(not FaultWeekly.pick_seed(p, &"slash"), "none to take")
	p.seed_picks = 1
	check(not FaultWeekly.pick_seed(p, BlightSeeds.PRISM), "never a Prism")
	check(FaultWeekly.pick_seed(p, &"slash") and not FaultWeekly.pick_seed(p, &"slash"), "one")
	eq([BlightSeeds.count(p, &"slash"), p.seed_picks], [1, 0])


func test_saved() -> void:
	var p := _player()
	p.level = 77
	_close(p, 4, 3000, 300.0)
	var q := SaveService.from_dict(JSON.parse_string(JSON.stringify(SaveService.to_dict(p))))
	eq(var_to_str(q.fault_weeks), var_to_str(p.fault_weeks))
	eq([q.fault_weeks[3000].level, q.seed_picks], [77, 1])
