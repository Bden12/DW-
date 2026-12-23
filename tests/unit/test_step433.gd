extends TestCase
## Step 433 (PLAN-faults-2 C4): Delta chips: a fourth grade everywhere, upgrade only, once Faults are open.


func _rich(open: bool) -> PlayerProgress:
	var p := PlayerProgress.new()
	p.shards_carried = 50000
	p.overload_open = open
	return p


func test_every_chip_grows_at_delta() -> void:
	for f in ChipDef.Family.values():
		var key: String = ChipDef.FAMILY_KEYS[f]
		eq(Tuning.CHIP_VALUES[key].size(), Tuning.CHIP_GRADES, key + ": a value per grade")
		if f != ChipDef.Family.TRIGGER:
			check(ChipDef.make(f, 3).value() > ChipDef.make(f, 2).value(), key + " grows")
	for key in Tuning.GLASS_CHIP_VALUES:
		eq(Tuning.GLASS_CHIP_VALUES[key].size(), Tuning.CHIP_GRADES, key + ": a glass value per grade")
	for table in [Tuning.CHIP_FUSE_SHARDS, Tuning.PRICE_CHIP]:
		eq(table.size(), Tuning.CHIP_GRADES)
	for id in Tuning.TRIGGER_CHIPS:
		var d: Dictionary = Tuning.TRIGGER_CHIPS[id]
		for k in ["a", "v", "every", "long"]:
			if d.has(k):
				eq(d[k].size(), Tuning.CHIP_GRADES, "%s.%s has a value per grade" % [id, k])
		var gamma := ChipDef.make(ChipDef.Family.TRIGGER, 2, Enums.Element.NEUTRAL, id)
		var delta := gamma.at_grade(3)
		check(str(delta.rule()) != str(gamma.rule()), "%s does more at Delta" % id)
		check(delta.describe() != gamma.describe() and not delta.describe().contains("%s"), "and says so: " + delta.describe())


func test_a_certain_trigger_lasts_longer() -> void:
	var rend := ChipDef.make(ChipDef.Family.TRIGGER, 3, Enums.Element.NEUTRAL, &"rend")
	near(rend.rule().effect.secs_mult, 1.25)
	check(rend.describe().contains("25% longer"), rend.describe())
	check(not rend.at_grade(2).rule().effect.has("secs_mult"), "not at Gamma")
	var rush := ChipDef.make(ChipDef.Family.TRIGGER, 3, Enums.Element.NEUTRAL, &"bloodrush")
	near(rush.rule().effect.secs, 5.0)
	check(rush.describe().contains("for 5 s"), rush.describe())
	near(rush.at_grade(2).rule().effect.secs, 4.0)
	check(rush.at_grade(2).describe().contains("for 4 s"), rush.at_grade(2).describe())


func test_delta_needs_faults_three_copies_and_shards() -> void:
	var gamma := ChipDef.make(ChipDef.Family.POWER, 2)
	var shut := _rich(false)
	shut.inventory.add_chip(gamma, 3)
	eq(Shardkeeper.upgrade_chip(shut, gamma.id()), null, "Faults are not open")
	eq(shut.shards_carried, 50000, "nothing is spent")
	eq(shut.inventory.chip_count(gamma.id()), 3)
	var p := _rich(true)
	p.inventory.add_chip(gamma, 3)
	var up := Shardkeeper.upgrade_chip(p, gamma.id())
	check(up != null and up.grade == 3, "Gamma to Delta")
	eq(p.shards_carried, 50000 - 9000)
	eq(p.inventory.chip_count(gamma.id()), 0)
	eq(p.inventory.chip_count(up.id()), 1)
	check(Shardkeeper.chip_upgrade_cost(up).is_empty(), "Delta is the top")


func test_upgrade_and_graft_keep_everything() -> void:
	var p := _rich(true)
	var glass := ChipDef.make(ChipDef.Family.KEEN, 2)
	glass.glass = true
	glass.graft = Sapstones.ORDER[0]
	glass.graft_grade = 1
	p.inventory.add_chip(glass, 3)
	var up := Shardkeeper.upgrade_chip(p, glass.id())
	check(up.glass and up.graft == glass.graft and up.graft_grade == 1, "the upgrade keeps glass and graft")
	var rend := ChipDef.make(ChipDef.Family.TRIGGER, 3, Enums.Element.NEUTRAL, &"rend")
	p.inventory.add_chip(rend)
	p.items_held[Sapstones.item_id(0)] = 1
	var made := Sapstones.graft_chip(p, rend.id(), Sapstones.ORDER[0], 0)
	check(made != null and made.trig == &"rend" and not made.rule().is_empty(), "a grafted trigger chip still triggers")


func test_delta_never_drops_and_saves() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 433
	for i in 400:
		check(LootFactory.random_chip(rng, Enums.Mode.NIGHTMARE).grade <= 2, "no Delta drop")
	var d := ChipDef.make(ChipDef.Family.TRIGGER, 3, Enums.Element.NEUTRAL, &"mark")
	eq(SaveService._chip_from(SaveService._chip_to(d)).id(), d.id())
	eq(SaveService._chip_from({"family": ChipDef.Family.POWER, "grade": 9, "element": 0}).grade, 2, "an unknown grade is Gamma")
