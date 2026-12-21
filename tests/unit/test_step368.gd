extends TestCase
## Step 368: the gear card is sorted into sections, masteries under everything else (GDD 16 "The gear card").


func _blade() -> GearItem:
	return GearItem.of_weapon(SliceContent.weapon("Longblade", Enums.Grade.GAMMA), Enums.Rarity.EPIC, 3, 0.98)


func test_masteries_come_last() -> void:
	var secs := _blade().sections(200.0)
	eq(secs[-1].title, "Masteries", "the last section")
	eq(secs.filter(func(s): return s.get("last", false)).size(), 1, "the only one under the comparison")
	check(secs[0].lines[0].begins_with("ATK "), "the numbers come first")
	eq(secs[-1].lines[0].state, "ACTIVE", "unlocked at 150, active by default")
	check(secs[-1].lines[1].state.begins_with("needs "), "the next one says what it needs")
	check(not _blade().sections().any(func(s): return s.title == "Masteries"), "none without a tech value")


func test_empty_chip_slots_share_a_line() -> void:
	var g := _blade()
	check(g.describe().contains("3 empty slots"), g.describe())
	g.socket(ChipDef.make(ChipDef.Family.POWER), 1)
	var chips: Dictionary = g.sections().filter(func(s): return s.title.begins_with("Chips"))[0]
	eq(chips.title, "Chips 1 / 3")
	eq(chips.lines.size(), 2, "the chip, then the empty slots")


func test_card_text_splits_around_the_comparison() -> void:
	var secs := _blade().sections(0.0)
	var top := MenuScreen.sections_bb(secs, false)
	var bottom := MenuScreen.sections_bb(secs, true)
	check(top.contains("ATK") and not top.contains("MASTERIES"), "numbers above")
	check(bottom.contains("MASTERIES") and not bottom.contains("ATK "), "masteries below")
