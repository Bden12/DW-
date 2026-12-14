extends TestCase
## Step 30: the in-game UI (GDD 16). Colour is never the only signal, gear always says how it
## compares with what you wear, and a long blocker never squeezes a name off its row.


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


func test_hp_colour_steps() -> void:
	eq(UiStyle.hp_color(1.0), UiStyle.HP_OK, "healthy is green")
	eq(UiStyle.hp_color(0.5), UiStyle.HP_LOW, "half is amber")
	eq(UiStyle.hp_color(0.25), UiStyle.DANGER, "a quarter is danger red")
	eq(UiStyle.hp_color(0.0), UiStyle.DANGER, "and so is empty")


func test_signed_deltas() -> void:
	var up := UiStyle.delta_bb(12)
	check(up.contains("+12") and up.contains(UiStyle.hex(UiStyle.GAIN)), "a gain is +N in green")
	var down := UiStyle.delta_bb(-3.4)
	check(down.contains("-3") and down.contains(UiStyle.hex(UiStyle.LOSS)), "a loss is -N in coral")
	check(UiStyle.delta_bb(0.2).contains("±0"), "no change says ±0")
	var cheaper := UiStyle.delta_bb(-5, true, "%")
	check(cheaper.contains("-5%") and cheaper.contains(UiStyle.hex(UiStyle.GAIN)), "lower can be better")


func test_rarity_colour_matches_loot() -> void:
	for r in LootFactory.RARITY_COLORS.size():
		eq(UiStyle.rarity_color(r), LootFactory.RARITY_COLORS[r], "rarity %d uses the loot colour" % r)


func test_gear_entry_compares_with_worn() -> void:
	var pc := _player()
	var worn: GearItem = pc.progress.equipment.weapon
	var other := GearItem.of_weapon(SliceContent.weapon("Longblade"), Enums.Rarity.RARE, 0, 1.0)
	var e := GameMenus.gear_entry(pc, other)
	check(e.has("compare"), "gear you don't wear compares with what you do")
	near(e.compare.ATK, other.shown_atk() - worn.shown_atk(), 0.001, "the ATK change")
	eq(e.pips, Enums.Rarity.RARE + 1, "rarity pips, so colour isn't the only signal")
	eq(e.color, UiStyle.rarity_color(Enums.Rarity.RARE), "rarity colour")
	var mine := GameMenus.gear_entry(pc, worn)
	check(mine.equipped and not mine.has("compare"), "what you wear is marked, not compared")
	pc.free()


func test_blocker_moves_to_card() -> void:
	var pc := _player()
	var g := GearItem.of_weapon(SliceContent.weapon("Longblade", Enums.Grade.BETA))
	var why := Equipment.blocker(g, pc.progress)
	check(why.begins_with("needs "), "a Beta blade is blocked at the start")
	var e := GameMenus.gear_entry(pc, g, {"tag": why, "disabled": true})
	eq(e.tag, "LOCKED", "the row stays short")
	check(e.desc.contains(why), "the card says why")
	pc.free()


func test_footer_and_controls() -> void:
	var pc := _player()
	var f: Array = GameMenus.footer_for(pc).call()
	eq(f.map(func(x): return x[0]), ["gold", "shard", "bag"], "money and bag chips with icons")
	var c := GameMenus.controls_text()
	for word in ["Attack", "Block", "Bag", "Controls"]:
		check(c.contains(word), "controls list %s" % word)
	pc.free()
