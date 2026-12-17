extends TestCase
## Step 10: sapstones (GDD 19): leftover sap becomes stones, three of a grade make one of the next,
## a stone grafts a small passive onto a loose chip, and it all survives a save.


func _progress() -> PlayerProgress:
	var p := PlayerProgress.new()
	p.inventory.add_chip(ChipDef.make(ChipDef.Family.POWER, 1), 2)
	return p


func test_leftover_sap_becomes_stones_biggest_first() -> void:
	eq(Sapstones.from_sap(0), [0, 0, 0], "nothing left, nothing made")
	eq(Sapstones.from_sap(14), [0, 0, 0], "not enough for a Rough")
	eq(Sapstones.from_sap(15), [1, 0, 0], "15 sap: a Rough")
	eq(Sapstones.from_sap(45), [0, 1, 0], "45: a Clear")
	eq(Sapstones.from_sap(135), [0, 0, 1], "135: a Radiant")
	eq(Sapstones.from_sap(135 + 45 + 30), [2, 1, 1], "mixed")
	# Combining never changes a stone's worth: 3 Rough = 1 Clear, 3 Clear = 1 Radiant.
	eq(Sapstones.SAP_VALUE[0] * 3, Sapstones.SAP_VALUE[1], "3 Rough are a Clear")
	eq(Sapstones.SAP_VALUE[1] * 3, Sapstones.SAP_VALUE[2], "3 Clear are a Radiant")


func test_three_combine_into_the_next_grade() -> void:
	var p := _progress()
	Sapstones.add(p, 0, 7)
	check(Sapstones.can_combine(p, 0), "7 Rough can combine")
	check(not Sapstones.can_combine(p, 1), "no Clear yet")
	check(not Sapstones.can_combine(p, 2), "Radiant is the top")
	check(Sapstones.combine(p, 0), "combined")
	eq(Sapstones.count(p, 0), 4, "three Rough used")
	eq(Sapstones.count(p, 1), 1, "one Clear made")
	Sapstones.combine(p, 0)
	eq(Sapstones.count(p, 0), 1, "three more")
	check(not Sapstones.combine(p, 0), "one Rough is not enough")
	eq(Sapstones.total(p), 3, "1 Rough + 2 Clear")


func test_a_graft_goes_on_a_loose_chip_once() -> void:
	var p := _progress()
	var plain := ChipDef.make(ChipDef.Family.POWER, 1)
	check(Sapstones.graft_blocker(p, plain.id(), &"vital", 0) != "", "no stone, no graft")
	Sapstones.add(p, 1, 2)
	eq(Sapstones.graft_blocker(p, plain.id(), &"vital", 1), "", "a Clear stone and a plain chip")
	check(Sapstones.graft_blocker(p, &"power_2", &"vital", 1) != "", "a chip you don't hold")
	check(Sapstones.graft_blocker(p, plain.id(), &"nonsense", 1) != "", "an unknown graft")
	var made := Sapstones.graft_chip(p, plain.id(), &"vital", 1)
	check(made != null, "grafted")
	eq(made.graft, &"vital", "carries Vital")
	check(made.id() != plain.id(), "a grafted chip is its own stack")
	eq(p.inventory.chip_count(plain.id()), 1, "one plain chip left")
	eq(p.inventory.chip_count(made.id()), 1, "one grafted")
	eq(Sapstones.count(p, 1), 1, "a stone used")
	check(Sapstones.graft_blocker(p, made.id(), &"fleet", 1) != "", "one graft per chip")
	check(made.display_name().find("Vital") >= 0, "the name says so: %s" % made.display_name())
	check(made.describe().find("max HP") >= 0, "and the description")


func test_a_graft_adds_its_stat_and_scales_with_the_stone() -> void:
	var base := StatBlock.new()
	var c := ChipDef.make(ChipDef.Family.POWER, 0)
	c.add_to(base)
	var with_graft := StatBlock.new()
	for g in 3:
		var gc := ChipDef.make(ChipDef.Family.POWER, 0)
		gc.graft = &"vital"
		gc.graft_grade = g
		var s := StatBlock.new()
		gc.add_to(s)
		eq(s.strength, base.strength, "the chip's own bonus is unchanged")
		eq(s.hp, Sapstones.graft_value(&"vital", g), "grade %d HP" % g)
		with_graft = s
	check(Sapstones.graft_value(&"vital", 2) > Sapstones.graft_value(&"vital", 0), "a Radiant graft is bigger")
	var w := ChipDef.make(ChipDef.Family.WARD, 0)
	w.graft = &"warding"
	var sw := StatBlock.new()
	w.add_to(sw)
	check(sw.spirit > 0.0, "Warding still adds its SPI (Ward itself is a share now)")
	near(w.value(), 0.05, 0.0001, "the Ward chip is a share")
	var f := ChipDef.make(ChipDef.Family.POWER, 0)
	f.graft = &"fleet"
	var sf := StatBlock.new()
	f.add_to(sf)
	check(sf.speed > 0.0, "Fleet adds SPD")


func test_stones_and_grafts_survive_a_save() -> void:
	var p := _progress()
	Sapstones.add(p, 0, 2)
	Sapstones.add(p, 2, 1)
	var grafted := ChipDef.make(ChipDef.Family.RESIST, 0, Enums.Element.FIRE)
	grafted.graft = &"warding"
	grafted.graft_grade = 2
	p.inventory.add_chip(grafted)
	var back := SaveService.from_dict(SaveService.to_dict(p))
	eq(Sapstones.count(back, 0), 2, "Rough kept")
	eq(Sapstones.count(back, 2), 1, "Radiant kept")
	var got: ChipDef = back.inventory.chip_defs.get(grafted.id())
	check(got != null, "the grafted chip is in the bag")
	if got:
		eq(got.graft, &"warding", "its graft")
		eq(got.graft_grade, 2, "its grade")
	eq(back.inventory.chip_count(&"power_1"), 2, "plain chips are unchanged")
	# A grafted chip socketed in gear keeps its graft too.
	var g := GearItem.of_weapon(SliceContent.weapon(SliceContent.FAMILIES[0], Enums.Grade.ALPHA), Enums.Rarity.COMMON, 2)
	g.socket(grafted, 0)
	p.inventory.gear.append(g)
	var back2 := SaveService.from_dict(SaveService.to_dict(p))
	var sock: ChipDef = back2.inventory.gear[0].chips[0]
	check(sock != null and sock.graft == &"warding", "socketed graft kept")
