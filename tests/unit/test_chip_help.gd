extends TestCase
## Step 96 (M6): chip effects in plain words from CHIP_VALUES, tooltips, remove all chips.


func test_effect_text_matches_chip_values() -> void:
	for f in ChipDef.Family.values():
		for g in 3:
			var c := ChipDef.make(f, g, Enums.Element.FIRE)
			var v: float = Tuning.CHIP_VALUES[ChipDef.FAMILY_KEYS[f]][g]
			eq(c.value(), v)
			var shown := roundi(v * 100) if f in [ChipDef.Family.KEEN, ChipDef.Family.LEECH, ChipDef.Family.ELEMENT] else roundi(v)
			if v > 0.0:
				check(ChipHelp.effect_line(c).contains(str(shown)), "%s shows %d" % [c.display_name(), shown])
			check(ChipHelp.effect_line(c).begins_with(c.display_name()), "named")
			check(ChipHelp.what(c) != "", "has a help line")


func test_tooltip_names_grade_and_next() -> void:
	var a := ChipDef.make(ChipDef.Family.POWER, 0)
	var t := ChipHelp.tooltip(a)
	check(t.contains("Alpha") and t.contains("Beta") and t.contains("+%d STR" % roundi(Tuning.CHIP_VALUES.power[1])), t)
	check(ChipHelp.tooltip(ChipDef.make(ChipDef.Family.POWER, 2)).contains("Top grade"), "top")


func test_remove_all_returns_every_chip() -> void:
	var g := GearItem.of_weapon(SliceContent.weapon("Spear", 0), Enums.Rarity.COMMON)
	g.set_chip_slots(3)
	g.socket(ChipDef.make(ChipDef.Family.POWER, 0), 0)
	g.socket(ChipDef.make(ChipDef.Family.KEEN, 1), 2)
	eq(g.chip_count(), 2)
	check(ChipHelp.remove_all_warning(g).contains("2 chips"), "warning counts")
	var inv := Inventory.new()
	for c in g.unsocket_all():
		inv.add_chip(c)
	eq(g.chip_count(), 0)
	eq(g.chips.size(), 3)
	eq(inv.chip_ids().size(), 2)
	check(g.describe().contains("empty"), "describe lists empty slots")
