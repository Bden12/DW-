extends TestCase
## Step 741 (docs/PLAN-boss-mythics.md D1, row BM2): beat its boss with a boss Mythic on and it rises to the mode's best grade.

const LEV := &"spire_leviathan"

var dice := rng(741)


func _piece(id: StringName, grade: int) -> GearItem:
	var drop := BossMythics.roll_drop(dice, 60, Enums.Mode.HARD, 0)
	drop.grade = grade
	return BossMythics.make(dice, id, drop)


func _wearing(ids: Array, grade: int, level := 999) -> PlayerProgress:
	var p := PlayerProgress.new()
	p.level = level
	for id in ids:
		var g := _piece(id, grade)
		p.inventory.add_gear(g)
		if g.is_weapon():
			p.equipment.weapon = g
		elif g.armor.slot == ArmorDef.Slot.CORE:
			p.equipment.core = g
		else:
			p.equipment.board = g
	return p


func test_each_mode_raises_to_its_best() -> void:
	eq(BossMythics.home_grade(Enums.Mode.NORMAL), -1, "Normal raises nothing")
	eq(BossMythics.home_grade(Enums.Mode.HARD), Enums.Grade.DELTA, "Hard: Delta")
	eq(BossMythics.home_grade(Enums.Mode.VERY_HARD), Enums.Grade.EPSILON, "Very Hard: Epsilon")
	eq(BossMythics.home_grade(Enums.Mode.NIGHTMARE), Enums.Grade.ZETA, "Nightmare: Zeta")
	eq(BossMythics.home_grade(Enums.Mode.NIGHTMARE, Tuning.BOSS_MYTHIC_OMEGA - 1), Enums.Grade.ZETA, "a low Overload: Zeta")
	eq(BossMythics.home_grade(Enums.Mode.NIGHTMARE, Tuning.BOSS_MYTHIC_OMEGA), Enums.Grade.OMEGA, "Overload 5: Omega")
	check(BossMythics.home_text().contains("Hard Delta") and BossMythics.home_text().contains("Overload 5 and up Omega"), "and the page says so: " + BossMythics.home_text())


func test_only_its_own_boss_and_only_what_you_wear() -> void:
	var p := _wearing([&"bm_ninth_wave", &"bm_breakwater"], Enums.Grade.BETA)
	var bagged := _piece(&"bm_ninth_wave", Enums.Grade.BETA)
	p.inventory.add_gear(bagged)
	BossMythics.owe(p, &"gloam_matriarch", Enums.Mode.NIGHTMARE)
	check(p.mythic_rises.is_empty(), "another boss owes it nothing")
	BossMythics.owe(p, LEV, Enums.Mode.NORMAL)
	check(p.mythic_rises.is_empty(), "nor does Normal")
	BossMythics.owe(p, LEV, Enums.Mode.HARD)
	eq(BossMythics.settle(p).size(), 2, "both pieces you wore rise")
	eq(int(p.equipment.core.grade()), Enums.Grade.DELTA, "to Hard's best")
	eq(int(bagged.grade()), Enums.Grade.BETA, "the one in the bag stays")
	check(p.mythic_rises.is_empty(), "and nothing is owed any more")
	BossMythics.owe(p, LEV, Enums.Mode.HARD)
	check(p.mythic_rises.is_empty(), "a piece already there is owed nothing")
	eq(p.equipment.core.perk, &"bm_ninth_wave", "the power stays")


func test_a_rise_you_cannot_wear_waits_and_saves() -> void:
	var p := _wearing([&"bm_ninth_wave"], Enums.Grade.BETA, 1)
	var delta := SliceContent.armor("Tide Mail", Enums.Grade.DELTA).level_required()
	var gamma := SliceContent.armor("Tide Mail", Enums.Grade.GAMMA).level_required()
	check(gamma < delta and gamma > 1, "the grades ask for more and more levels")
	p.level = gamma
	BossMythics.owe(p, LEV, Enums.Mode.HARD)
	eq(BossMythics.settle(p).size(), 1, "it rises as far as you can wear")
	eq(int(p.equipment.core.grade()), Enums.Grade.GAMMA, "one grade")
	eq(int(p.mythic_rises.get(&"bm_ninth_wave", -1)), Enums.Grade.DELTA, "the rest is still owed")
	check(BossMythics.owed_text(p, &"bm_ninth_wave").contains("Delta"), "and its page says so")
	var back := SaveService.from_dict(JSON.parse_string(JSON.stringify(SaveService.to_dict(p))))
	eq(int(back.mythic_rises.get(&"bm_ninth_wave", -1)), Enums.Grade.DELTA, "a save keeps what is owed")
	back.level = delta
	eq(BossMythics.settle(back).size(), 1, "and it comes once you can wear it")
	eq(int(back.equipment.core.grade()), Enums.Grade.DELTA, "Delta at last")
	check(back.mythic_rises.is_empty(), "paid")


func test_a_raised_piece_is_the_same_piece() -> void:
	for id: StringName in BossMythics.ROWS:
		for pure in [false, true]:
			var g := _piece(id, Enums.Grade.BETA)
			g.masterwork = 3
			g.aetherforged = true
			g.locked = true
			if pure:
				g.pure = true
				for i in g.affixes.size():
					g.affixes[i] = PureCut.topped(g.affixes[i], g.grade())
			var was: Dictionary = SaveService._gear_to(g).duplicate(true)
			BossMythics.raise(g, Enums.Grade.ZETA)
			var now: Dictionary = SaveService._gear_to(g)
			eq(int(now.grade), Enums.Grade.ZETA, "%s: its grade" % id)
			for k: String in was:
				if not k in ["grade", "affixes"]:
					eq(str(now[k]), str(was[k]), "%s keeps its %s" % [id, k])
			eq(now.affixes.size(), was.affixes.size(), "%s: every affix" % id)
			for i in was.affixes.size():
				var a: Dictionary = was.affixes[i]
				var b: Dictionary = now.affixes[i]
				check(a.kind == b.kind and int(a.key) == int(b.key) and float(b.value) > float(a.value), "%s: affix %d is the same one, larger" % [id, i])
				check(float(b.value) <= Ascension.affix_top(b, Enums.Grade.ZETA) + 0.0011, "%s: affix %d is no larger than a Zeta one can roll" % [id, i])
			var back := SaveService._gear_from(JSON.parse_string(JSON.stringify(now)))
			check(back != null and str(SaveService._gear_to(back)) == str(now), "%s: a raised piece saves and loads as it is" % id)


func test_in_play_it_rises_in_hand() -> void:
	var pr := _wearing([&"bm_ninth_wave"], Enums.Grade.BETA)
	var p := PlayerController.new()
	p.setup(pr, SliceContent.form(&"cindrel"))
	tree.root.add_child(p)
	own(p)
	p.set_physics_process(false)
	var spirit := p.stats.spirit   # Tide Mail gives no HP since step 733
	var told := []
	p.notify.connect(func(t): told.append(t))
	BossMythics.owe(pr, LEV, Enums.Mode.NIGHTMARE)
	p.myth.settle()
	eq(int(pr.equipment.core.grade()), Enums.Grade.ZETA, "worn: it rises where it is")
	check(p.stats.spirit > spirit, "and its larger stats count at once (%.0f, was %.0f)" % [p.stats.spirit, spirit])
	check(told.any(func(t): return String(t).contains("rose to Zeta")), "and you are told: %s" % [told])
