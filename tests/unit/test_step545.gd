extends TestCase
## Step 545 (GDD 24): Challenge Runs. The rules hold at the one place each thing goes through, the clock counts what it says,
## records survive, a run's save never meets the story's, and a creature without a run plays exactly as before.

const S := "user://test_step545.json"
const R := "user://test_step545_records.json"


func _run(rules: Dictionary, finish: StringName = &"spire") -> ChallengeRun:
	return ChallengeRun.make(ChallengeRules.CUSTOM, finish, rules)


func _fox(run: ChallengeRun = null) -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	SliceContent.starter_kit(p)
	if run != null:
		run.outfit(p)
	return p


func _book() -> void:
	SaveService._remove(R)
	ChallengeRecords.file = R
	ChallengeRecords.forget()


func _shut_book() -> void:
	SaveService._remove(R)
	SaveService._remove(R + SaveService.BROKEN)
	ChallengeRecords.file = ChallengeRecords.PATH
	ChallengeRecords.forget()


func _weapon(fam: String, g: Enums.Grade = Enums.Grade.ALPHA) -> GearItem:
	return GearItem.of_weapon(SliceContent.weapon(fam, g), Enums.Rarity.COMMON, 1)


# --- The data ---------------------------------------------------------------------------------------

func test_every_rule_and_challenge_is_whole() -> void:
	for id in ChallengeRules.ALL:
		var r: Dictionary = ChallengeRules.ALL[id]
		eq((r.lines as Array).size(), ChallengeRules.top(id), "%s: a line per rank" % id)
		eq((r.burden as Array).size(), ChallengeRules.top(id), "%s: a burden per rank" % id)
		check(UiIcon.KINDS.has(r.icon), "%s: icon %s" % [id, r.icon])
		check(r.desc != "" and not "—" in r.desc, "%s has plain words" % id)
	var names := {}
	for p in ChallengeRules.PRESETS:
		check(UiIcon.KINDS.has(p.icon), "%s: icon" % p.id)
		eq(ChallengeRules.clean(p.rules).size(), p.rules.size(), "%s: rules it knows" % p.id)
		if p.has("pick"):
			check(p.rules.has(p.pick), "%s: its own rule is on" % p.id)
		names[ChallengeRun.make(p.id).key()] = true
		check(ChallengeRules.name_for(ChallengeRules.clean(p.rules), p.get("strict", false)) == p.name, "%s: known by its rules" % p.id)
	eq(ChallengeRules.pick_word({&"tier": 2}, false), "Beta")
	eq(ChallengeRules.pick_word({&"sworn": 2}, false), "Pierce")
	eq(ChallengeRules.pick_word({&"glass": 1}, false), "")
	eq(names.size(), ChallengeRules.PRESETS.size(), "no two challenges are the same run")


## Every split must be something the game really counts: siege flags against RegionDef, bosses against the unique tables' keys.
func test_splits_read_what_the_game_counts() -> void:
	var flags := RegionDef.all().map(func(d): return d.siege_flag) + [SkyreachField.TRIAL_FLAG]
	for s in ChallengeRules.splits(&"citadel"):
		if s.has("flag"):
			check(flags.has(s.flag), "%s: flag %s" % [s.id, s.flag])
		else:
			for k in s.kills:
				check(FileAccess.get_file_as_string("res://scripts/world/test_arena.gd").contains("add_kill(&\"%s\")" % k), "%s: the arena counts %s" % [s.id, k])
	eq(ChallengeRules.splits(&"spire").size(), 3)
	eq(ChallengeRules.splits(&"citadel").size(), 14)


# --- What a run allows --------------------------------------------------------------------------------

func test_no_run_changes_nothing() -> void:
	var p := _fox()
	eq(p.challenge, null)
	check(not SaveService.to_dict(p).has("challenge"), "a story save says nothing of runs")
	eq(ChallengeRun.damage_mult(), 1.0)
	check(ChallengeRun.mends(), "healing works")
	eq(ChallengeRun.raised(Enums.Variant.NORMAL), Enums.Variant.NORMAL)
	eq(Equipment.blocker(p.inventory.gear[1], p), "")


func test_weapon_rules() -> void:
	var p := _fox(_run({&"tier": 2}))
	p.tech.values[Enums.WeaponType.SLASH] = 3000.0
	eq(Equipment.blocker(_weapon("Longblade", Enums.Grade.BETA), p), "", "Beta is allowed")
	check(Equipment.blocker(_weapon("Longblade", Enums.Grade.GAMMA), p) != "", "Gamma isn't")
	for t in Enums.WEAPON_TYPE_NAMES.size():
		p = _fox(_run({&"sworn": t + 1}))
		eq(int(p.equipment.weapon.weapon.type), t, "you start with your sworn arm")
		check(p.inventory.weapons().all(func(g): return int(g.weapon.type) == t), "and nothing else")
	check(Equipment.blocker(_weapon("Longblade"), p) != "", "another type doesn't fit")


func test_armor_shops_trees_and_forms() -> void:
	var p := _fox(_run({&"bare": 1, &"found": 1, &"untaught": 1, &"small": 1}))
	eq(p.equipment.core, null, "no armor to start")
	var core := GearItem.of_armor(SliceContent.armor(Opening.CORE), Enums.Rarity.COMMON, 1)
	check(not p.equipment.equip(core, p), "none can be put on")
	p.gold = 99999
	check(Shop.buy(p, Shop.disk_shop().entries[0]) != "", "the shop sells nothing")
	eq(p.gold, 99999)
	p.shards_banked = 99999
	var tree := PassiveTrees.for_form(&"cindrel")
	check(not tree.nodes.keys().any(func(id): return tree.buy(p, id)), "no node can be bought")
	p.level = 60
	for t in p.tech.values:
		p.tech.values[t] = 3000.0
	var evos := SliceContent.evolutions()
	check(not evos.any(func(e): return EvolutionService.can_evolve(e, p, StatBlock.new())), "no evolution")
	p = _fox(_run({&"tier": 1}))
	check(p.equipment.core != null and p.equipment.board != null, "other runs start in the first armor")


func test_no_mending() -> void:
	var run := _run({&"dry": 1})
	var p := _fox(run)
	eq(p.inventory.disk_count(&"hp_disk_a"), 0, "no repair disks to start")
	check(not p.inventory.quick_slots.has(&"hp_disk_a"), "nor on a quick slot")
	ChallengeRun.current = run
	check(not ChallengeRun.mends(), "no healing")
	ChallengeRun.current = null


func test_glass_and_ranks() -> void:
	ChallengeRun.current = _run({&"glass": 1, &"ranks": 1})
	var c: Combatant = own(Combatant.new())
	c.stats = StatBlock.new()
	c.max_hp = 100.0
	c.hp = 100.0
	c.receive({"damage": 10, "crit": false, "blocked": false, "dot": true})
	eq(c.hp, 80.0, "twice the damage")
	eq(ChallengeRun.raised(Enums.Variant.SUPER_ELITE), Enums.Variant.SUPER_ELITE, "never past the top")
	var r := rng()
	for i in 50:
		check(VariantRoller.roll(r, Enums.Mode.NORMAL) >= Enums.Variant.RARE, "nothing Normal comes")
	ChallengeRun.current = null


func test_fickle_weapon() -> void:
	var run := _run({&"fickle": 1, &"tier": 2})
	var p := _fox(run)
	eq(p.inventory.weapons().size(), 1, "one weapon to start")
	p.tech.values[Enums.WeaponType.SLASH] = 1500.0
	eq(p.tech.get_tech(Enums.WeaponType.CAST), 1500.0, "every type shares the best tech")
	var before: float = p.tech.values[Enums.WeaponType.SLASH]
	p.tech.add_hit(Enums.WeaponType.BLUNT, false, 20, 20)
	check(p.tech.values[Enums.WeaponType.SLASH] > before and p.tech.values[Enums.WeaponType.BLUNT] == 0.0, "and every hit raises it")
	var r := rng()
	for i in 40:
		var g := run.next_weapon(p, r)
		check(g.weapon.family != p.equipment.weapon.weapon.family, "always another family")
		eq(int(g.weapon.grade), int(Enums.Grade.BETA), "at the best grade the run and your tech allow")
	var found := _weapon("Mace")
	check(Equipment.blocker(found, p) != "", "found weapons don't stay in hand")
	run.turning = found
	eq(Equipment.blocker(found, p), "", "the run itself may put one there")
	run = _run({&"fickle": 1, &"sworn": 2})
	p = _fox(run)
	for i in 20:
		eq(int(run.next_weapon(p, r).weapon.type), Enums.WeaponType.PIERCE, "sworn and fickle: among your own")


# --- The clock -------------------------------------------------------------------------------------------

func test_clock() -> void:
	var run := _run({})
	run.tick(5.0, false, false)
	eq(run.time, 0.0, "it waits for your first move")
	run.started = true
	run.tick(1.0, false, false)
	run.tick(2.0, false, true)
	run.tick(4.0, true, false)
	near(run.time, 1.0, 0.001, "menus and loading don't count")
	near(run.real, 7.0, 0.001, "the real time has it all")
	run.strict = true
	run.tick(2.0, false, true)
	run.tick(4.0, true, true)
	near(run.time, 3.0, 0.001, "strict: menus count, loading never")
	run.state = ChallengeRun.State.DONE
	run.tick(9.0, false, false)
	near(run.time, 3.0, 0.001, "it stops at the end")
	eq(ChallengeRun.clock(0.0), "0:00.0")
	eq(ChallengeRun.clock(247.38), "4:07.3")
	eq(ChallengeRun.clock(3727.3), "1:02:07.3")
	eq(ChallengeRun.clock(59.96), "0:59.9", "never rounded up to 60")
	eq(ChallengeRun.clock(INF), "--:--.-")
	eq(ChallengeRun.delta(-8.2), "−0:08.2")
	eq(ChallengeRun.delta(3.0), "+0:03.0")


func test_splits_in_order() -> void:
	var run := _run({}, &"spire")
	var p := _fox(run)
	run.started = true
	run.time = 60.0
	p.kills[&"sluiceguard"] = 1
	eq(run.mark(p), [], "it waits for the gate")
	p.quests_done[GateSiege.FLAG] = true
	eq(run.mark(p).size(), 2)
	eq(run.next_split().id, &"spire_leviathan")
	check(not run.at_finish(), "the boss still stands")
	run.time = 90.0
	p.kills[&"spire_leviathan"] = 1
	run.mark(p)
	check(run.at_finish(), "the boss is down")
	eq(run.splits[-1], {"id": &"spire_leviathan", "time": 90.0})
	var royals: Dictionary = ChallengeRules.splits(&"citadel")[-3]
	p.kills[&"astrarch"] = 1
	check(not ChallengeRules.passed(royals, p), "one Royal isn't two")
	p.kills[&"solarch"] = 1
	check(ChallengeRules.passed(royals, p), "any two are, in any order")


# --- Saving and records -------------------------------------------------------------------------------------

func test_run_is_saved_with_its_creature() -> void:
	SaveService.erase(S)
	var run := ChallengeRun.make(&"humble", &"hollow")
	var p := _fox(run)
	run.started = true
	run.time = 321.5
	run.real = 400.0
	run.knockouts = 2
	p.quests_done[GateSiege.FLAG] = true
	run.mark(p)
	check(SaveService.save(p, S), "it saves")
	var back := SaveService.load_progress(S)
	check(back.challenge != null, "it comes back")
	eq(back.challenge.key(), run.key())
	eq(back.challenge.title(), "Humble Arms")
	eq(back.challenge.splits, run.splits)
	near(back.challenge.time, 321.5, 0.001)
	eq(back.challenge.knockouts, 2)
	eq(back.equipment.weapon.weapon.family, p.equipment.weapon.weapon.family, "with its weapon in hand")
	eq(int(SaveService.summary(S).challenge.knockouts), 2, "and the title can read it")
	for bad in [null, [], {}, "x"]:
		eq(ChallengeRun.from_dict(bad), null)
	var odd := ChallengeRun.from_dict({"preset": "gone", "finish": "nowhere", "rules": {"tier": 9, "gone": 1}, "splits": [3, {}], "time": -4})
	eq(odd.key(), "spire/tier3", "a strange one becomes something playable")
	eq(odd.splits, [])
	for rules in [{&"fickle": 1}, {&"sworn": 8}, {&"bare": 1}]:
		p = _fox(_run(rules))
		SaveService.save(p, S)
		back = SaveService.load_progress(S)
		check(back.equipment.weapon != null, "%s: weapon in hand after loading" % rules)
		eq(back.equipment.core == null, rules.has(&"bare"))
	SaveService.erase(S)


func test_records() -> void:
	_book()
	var p := _fox()
	var run := ChallengeRun.make(&"speedrun")
	var go := func(times: Array) -> Dictionary:
		run = run.again()
		ChallengeRecords.begin(run)
		var golds: Array = []
		for i in times.size():
			run.time = times[i]
			run.splits.append({"id": ChallengeRules.splits(&"spire")[i].id, "time": times[i]})
			golds.append(ChallengeRecords.gold(run))
		return {"golds": golds, "end": ChallengeRecords.finish(run, p) if times.size() == 3 else {}}
	var a: Dictionary = go.call([100.0, 200.0, 300.0])
	eq(a.golds, [false, false, false], "a first time is no record")
	check(a.end.new_best and a.end.previous.is_empty(), "the first finish")
	var b: Dictionary = go.call([90.0, 210.0, 320.0])
	eq(b.golds, [true, false, false], "a faster stretch is gold, even on a slower run")
	check(not b.end.new_best, "slower")
	near(ChallengeRecords.best_time(run.key()), 300.0)
	near(ChallengeRecords.sum_of_best(run), 290.0, 0.001, "every best stretch in a row")
	go.call([80.0])
	ChallengeRecords.fall(run)
	ChallengeRecords.forget()
	var r := ChallengeRecords.row(run.key())
	eq([r.tries, r.done, r.furthest], [3, 2, 3], "read back from the file")
	near(float(r.gold["start>spire_gate"]), 80.0, 0.001, "a lost run's gold is kept")
	eq(ChallengeRecords.finished(), 2)
	eq(ChallengeRecords.finished(1), 0, "a speedrun carries no burden")
	eq(ChallengeRules.name_for(r.rules, r.strict), "Speedrun")
	eq(ChallengePages.record_keys(), [run.key()])
	var f := FileAccess.open(R, FileAccess.WRITE)
	f.store_string("{ cut off")
	f.close()
	ChallengeRecords.forget()
	eq(ChallengeRecords.book(), {}, "a damaged book starts empty")
	check(FileAccess.file_exists(R + SaveService.BROKEN), "and is kept beside it")
	_shut_book()


func test_keys_share_a_time_only_when_the_run_is_the_same() -> void:
	eq(_run({&"one_life": 1}).key(), ChallengeRun.make(&"one_life").key(), "a custom run with the same rules is the same race")
	check(_run({&"tier": 1}).key() != _run({&"tier": 2}).key(), "another tier is another race")
	check(_run({}).key() != ChallengeRun.make(&"speedrun").key(), "the strict clock is a race of its own")
	eq(_run({&"glass": 1, &"tier": 1}).key(), _run({&"tier": 1, &"glass": 1}).key(), "whatever order they were picked in")


# --- The pages -----------------------------------------------------------------------------------------------

func test_pages_and_result() -> void:
	_book()
	var run := ChallengeRun.make(&"nothing")
	var p := _fox(run)
	run.splits = [{"id": &"spire_gate", "time": 50.0}]
	run.time = 80.0
	run.state = ChallengeRun.State.OVER
	var rows := ChallengeResult.rows(run, {"splits": {"spire_gate": 60.0}})
	eq(rows, [["Spire's gate", "0:50.0", "−0:10.0"], ["Sluiceguard", "", ""], ["Spire Leviathan", "", ""]])
	eq(ChallengeResult.verdict(run, {}), "You fell. Next was Sluiceguard.")
	run.state = ChallengeRun.State.DONE
	eq(ChallengeResult.verdict(run, {"new_best": true, "previous": {"time": 90.0}}), "NEW BEST  −0:10.0")
	eq(ChallengeResult.verdict(run, {"new_best": false, "previous": {"time": 70.0}}), "Your best is 1:10.0 (+0:10.0)")
	var page := ChallengePages.run_page(null, p, null)
	check(page.any(func(e): return e.text == "One knock-out ends the run"), "the pause page lists the rules")
	check(page.any(func(e): return e.get("tag", "") == "NEXT" and e.text == "Sluiceguard"), "and the next split")
	_shut_book()


func test_ember_numbers() -> void:
	var run := _run({&"ember": 1})
	run.feed(500.0)
	eq(run.ember, ChallengeRun.EMBER_FULL, "never over full")
	run.feed(-500.0)
	eq(run.ember, 0.0)
	eq(ChallengeRun.EMBER_KILL.size(), Enums.VARIANT_NAMES.size(), "every rank feeds it")
