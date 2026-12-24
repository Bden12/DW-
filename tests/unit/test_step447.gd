extends TestCase
## Step 447 (PLAN-faults-2 C7): run codes, the records plaque and the save's rules version.

const RUN := {"rules": 1, "tier": 8, "time": 551.4, "level": 87, "form": "pyrefang", "family": "Double-Head Axe"}


func test_there_and_back() -> void:
	var week := FaultCode.week_of(2026, 52)
	eq(FaultWeekly.label(week), "2026-W52")
	var code := FaultCode.of(week, RUN)
	check(code.begins_with("SF1-2026W52-T8-0912-PYR-DOUB-L87-"), code)
	var r := FaultCode.read("  %s\n" % code.to_lower())
	eq(r, {"rules": 1, "week": week, "tier": 8, "time": 552, "form": "Pyrefang", "family": "Double-Head Axe", "level": 87})
	var top := RUN.duplicate()
	top.level = Tuning.LEVEL_CAP
	top.family = ""
	check(not FaultCode.of(week, top).contains("-L"), "the level only under the cap")
	eq([FaultCode.read(FaultCode.of(week, top)).level, FaultCode.read(FaultCode.of(week, top)).family], [Tuning.LEVEL_CAP, "No weapon"])


func test_every_typo_is_caught() -> void:
	var code := FaultCode.of(2972, RUN)
	var missed: Array[String] = []
	for i in code.length():
		for c in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-":
			var typo := code.left(i) + c + code.substr(i + 1)
			if typo != code and not FaultCode.read(typo).has("error"):
				missed.append(typo)
		if i + 1 < code.length() and code[i] != code[i + 1]:
			var swapped := code.left(i) + code[i + 1] + code[i] + code.substr(i + 2)
			if not FaultCode.read(swapped).has("error"):
				missed.append(swapped)
	eq(missed, [] as Array[String])
	for junk in ["", "SF", "SF1", "hello", "SF1-2026W52", "SF-".repeat(40)]:
		check(FaultCode.read(junk).has("error"), "junk: %s" % junk)
	var no_week := "SF1-2025W53-T8-0912-PYR-LONG"
	check(FaultCode.read("%s-%s" % [no_week, FaultCode.check(no_week)]).error.contains("week"), "2025 has 52 weeks")


func test_names_stay_apart() -> void:
	var seen := {}
	for f in SliceContent.known_families():
		seen[FaultCode.tag(f, 4)] = true
	eq(seen.size(), SliceContent.known_families().size(), "a new family needs its own first four letters")


func test_the_verdict() -> void:
	var theirs := FaultCode.read(FaultCode.of(2972, RUN))
	check(FaultCode.verdict(theirs, {}).contains("no timed close"), "none of mine")
	eq(FaultCode.verdict(theirs, RUN), "A dead heat.")
	var mine := RUN.duplicate()
	mine.time = 540.0
	eq(FaultCode.verdict(theirs, mine), "The same tier, and yours is faster by 12 s.")
	mine.tier = 6
	eq(FaultCode.verdict(theirs, mine), "Theirs is ahead by 2 tiers.")
	mine.level = 99
	check(FaultCode.verdict(theirs, mine).contains("level 87 and a level 99"), "levels differ")
	mine.rules = 2
	check(FaultCode.verdict(theirs, mine).contains("different versions"), "rules differ")


func test_records_keep_their_rules_version() -> void:
	var p := PlayerProgress.new()
	FaultWeekly.record(p, 2972, 5, 300.0)
	eq(p.fault_weeks[2972].rules, FaultWeekly.RULES)
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveService.to_dict(p)))
	eq(SaveService.from_dict(d).fault_weeks[2972].rules, FaultWeekly.RULES)
	d.fault.weeks["2972"].erase("rules")
	eq(SaveService.from_dict(d).fault_weeks[2972].rules, 1, "a week saved before step 447")


func test_the_plaque() -> void:
	var p := PlayerProgress.new()
	eq(RecordsPlaque.text(p).split("\n").size(), 2, "only the Spire at first")
	p.fault_best = 9
	p.fault_time = 601.0
	p.deep_best = 6
	FaultWeekly.forced_week = 2972
	FaultWeekly.record(p, 2972, 5, 300.0)
	var t := RecordsPlaque.text(p)
	FaultWeekly.forced_week = FaultWeekly.NONE
	for part in ["Tier 9 in 10:01", "Tier 5 in 05:00", "Depth 6"]:
		check(t.contains(part), "%s in %s" % [part, t])
