extends TestCase
## Step 10: sapstones (GDD 19): leftover sap becomes stones. Step 706: one kind, no new grafts; a chip grafted before keeps
## its graft, and it all survives a save.


func _progress() -> PlayerProgress:
	var p := PlayerProgress.new()
	p.inventory.add_chip(ChipDef.make(ChipDef.Family.POWER, 1), 2)
	return p


func test_leftover_sap_becomes_stones() -> void:
	eq([0, 14, 15, 44, 210].map(func(v): return Sapstones.from_sap(v)), [0, 0, 1, 2, 14], "one for every 15 sap")
	eq([Sapstones.words(1), Sapstones.words(3)], ["a Sapstone", "3 Sapstones"])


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
	Sapstones.add(p, 3)
	var grafted := ChipDef.make(ChipDef.Family.RESIST, 0, Enums.Element.FIRE)
	grafted.graft = &"warding"
	grafted.graft_grade = 2
	p.inventory.add_chip(grafted)
	var back := SaveService.from_dict(SaveService.to_dict(p))
	eq(Sapstones.count(back), 3, "kept")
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
