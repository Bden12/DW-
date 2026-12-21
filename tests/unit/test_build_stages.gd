extends TestCase
## Step 369 (GDD 22 "Build progression"): every stage and tier of BuildStages is a build the game would allow, the tiers
## are ordered, and the region fixtures wear the expected build of their stage.


func test_every_cell_is_a_legal_build() -> void:
	for s in BuildStages.STAGES:
		for tier in BuildStages.TIERS:
			for line in [&"pyrefang", &"magmaul"]:
				var label := "%s/%s/%s" % [s.key, tier, line]
				var k: Dictionary = BuildStages.KITS[s.key][tier]
				var p := BuildStages.make(s.key, tier, line)
				var eq_ := p.equipment
				check(eq_.weapon != null and eq_.core != null and eq_.board != null, label + ": three pieces worn")
				eq(int(eq_.weapon.grade()), int(k.grade), label + ": weapon grade")
				check(p.tech.can_equip(eq_.weapon.weapon.type, eq_.weapon.grade()), label + ": tech allows the weapon")
				check(int(k.grade) <= int(Tuning.MODE_TOP_GRADE[maxi(int(s.mode) - 1, 0)]), label + ": the grade dropped before this stage")
				check(Tuning.ARMOR_LEVEL_REQ[eq_.core.grade()] <= p.level, label + ": level allows the armor")
				var paid := 0
				for f in [&"cindrel", line]:
					var t := PassiveTrees.for_form(f)
					paid += t.spent(p)
					check(PassiveTrees.for_form(f).owned(p).keys().filter(func(n): return t.nodes[n].kind == PassiveTree.KEY).size() <= 1, label + ": one keystone")
				check(paid <= int(k.shards), label + ": the tree fits the budget")
				check(k.shards == 0 or paid > 0, label + ": the budget buys nodes")
				eq(p.shards_banked, 0, label + ": no shards left over")


func test_tiers_and_stages_climb() -> void:
	var last := 0
	for s in BuildStages.STAGES:
		check(s.level > last, "%s: level climbs" % s.key)
		last = s.level
		check(BuildStages.enemy_level(s.key) >= s.level, "%s: the enemies stand at your level or over" % s.key)
		var before := {}
		for tier in BuildStages.TIERS:
			var k: Dictionary = BuildStages.KITS[s.key][tier]
			for f in ["grade", "rarity", "tech", "chips", "shards", "etree", "asc", "mw", "prime"]:
				check(before.is_empty() or k[f] >= before[f], "%s/%s: %s never falls" % [s.key, tier, f])
			before = k


func test_judge_flags_only_what_is_off() -> void:
	eq(BuildStages.judge(&"expected", 2.0, 20.0, 1.5), "", "on target")
	check(BuildStages.judge(&"expected", 9.0, 20.0, 1.5).contains("slow"), "slow")
	check(BuildStages.judge(&"thin", 2.0, 2.0, 1.0).contains("fragile"), "fragile")
	check(BuildStages.judge(&"strong", 2.0, 20.0, 5.0).contains("thin"), "spread")
	eq(BuildStages.judge(&"save", 99.0, 1.0, 9.0), "", "a save's row has no target")


func test_region_fixtures_wear_the_expected_build() -> void:
	for key in [&"gloamfen", &"aetherworks", &"skyreach"]:
		var p := SaveService.load_progress(RegionDef.by_key(String(key)).entry_fixture())
		var want := BuildStages.make(key, &"expected")
		check(p != null, "%s: loads" % key)
		eq(p.level, want.level, "%s: level" % key)
		eq(p.form_id, want.form_id, "%s: form" % key)
		eq(p.tree_nodes, want.tree_nodes, "%s: trees" % key)
		var a := p.equipment
		var b := want.equipment
		for pair in [[a.weapon, b.weapon], [a.core, b.core], [a.board, b.board]]:
			eq(pair[0].full_name(), pair[1].full_name(), "%s: gear" % key)
			eq(pair[0].chip_count(), pair[1].chip_count(), "%s: chips survive the save" % key)
			near(pair[0].atk(), pair[1].atk(), 0.01, "%s: attack" % key)
		check(a.relic != null and a.relic2 != null, "%s: both relics" % key)
