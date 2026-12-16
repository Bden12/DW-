extends TestCase
## Step 128: armor archetypes lean hard (GDD 06 Armor archetypes).


func test_cores_trade_off() -> void:
	var bark := SliceContent.armor("Bark Plate").stats()
	var tide := SliceContent.armor("Tide Mail").stats()
	var cinder := SliceContent.armor("Cinder Coat").stats()
	check(bark.defense >= tide.defense * 3.0, "Bark is the wall")
	check(tide.spirit >= bark.spirit * 3.0, "Tide is the ward")
	check(cinder.strength > bark.strength and cinder.strength > tide.strength, "Cinder is the striker")


func test_own_resistance_scales_gently_with_grade() -> void:
	var a := SliceContent.armor("Tide Mail").stats()
	var d := SliceContent.armor("Tide Mail", Enums.Grade.DELTA).stats()
	near(d.resistances[Enums.Element.WATER], a.resistances[Enums.Element.WATER] * Tuning.ARMOR_RES_MULT[3])
	check(Tuning.ARMOR_RES_MULT[3] < Tuning.ARMOR_GRADE_MULT[3], "gentler than stats")
	var g := GearItem.of_armor(SliceContent.armor("Tide Mail", Enums.Grade.DELTA), Enums.Rarity.COMMON, 0, 1.1)
	near(g.stat_bonus().resistances[Enums.Element.WATER], d.resistances[Enums.Element.WATER])


func test_scout_board_haste_by_grade() -> void:
	near(SliceContent.armor("Scout Board").haste_bonus(), Tuning.ARMOR_HASTE[0])
	near(SliceContent.armor("Scout Board", Enums.Grade.GAMMA).haste_bonus(), Tuning.ARMOR_HASTE[2])
	near(SliceContent.armor("Sage Board").haste_bonus(), 0.0)
	check(GearItem.of_armor(SliceContent.armor("Scout Board")).describe().contains("Haste"), "shown on the item")


func test_affixes_lean_to_family() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 128
	var lean := 0
	var stats := 0
	var own_res := 0
	var res := 0
	for i in 2000:
		var a := LootFactory.roll_affix(rng, 0, SliceContent.ARMOR_LEAN["Bark Plate"], Enums.Element.GROUND)
		if a.kind == "stat":
			stats += 1
			if a.key == Enums.Stat.HP or a.key == Enums.Stat.DEF:
				lean += 1
		elif a.kind == "res":
			res += 1
			if a.key == Enums.Element.GROUND:
				own_res += 1
	# 50% lean + 2/7 of the rest = about 64%; 50% + 1/5 of the rest = 60%.
	check(float(lean) / stats > 0.55, "stat affixes lean to HP/DEF")
	check(float(own_res) / res > 0.5, "res affixes lean to the family's element")
	var plain := LootFactory.roll_affix(rng, 2)
	check(plain.kind in ["stat", "res", "crit"], "weapons still roll freely")
