extends TestCase
## Step 718 (GDD 16 "The gear card"): an armor card leads with what its family is for, compares from your real totals, and every perk says how much.


func _progress(core: GearItem, board: GearItem, weapon := "Longblade") -> PlayerProgress:
	var p := PlayerProgress.new()
	p.level = 40
	p.equipment.weapon = GearItem.of_weapon(SliceContent.weapon(weapon))
	p.equipment.core = core
	p.equipment.board = board
	return p


func _armor(family: String, perk: StringName = &"", grade := Enums.Grade.BETA) -> GearItem:
	var g := GearItem.of_armor(SliceContent.armor(family, grade), Enums.Rarity.RARE, 2)
	g.perk = perk
	return g


func _rows(p: PlayerProgress, g: GearItem) -> Dictionary:
	var out := {}
	for r in ShopCompare.real_changes(p, SliceContent.form(&"cindrel"), g, p.equipment.core if g.armor.slot == ArmorDef.Slot.CORE else p.equipment.board):
		out[r.label] = r
	return out


func test_no_family_leads_with_zero() -> void:
	for fam in SliceContent.ARMOR_FAMILIES:
		for grade in [Enums.Grade.ALPHA, Enums.Grade.OMEGA]:
			var h := _armor(fam, &"", grade).headline()
			check(h.value >= 1.0, "%s leads with %s %s" % [fam, h.text, h.key])
	eq(_armor("Scout Board").headline().text, "+3%")
	eq(_armor("Bark Plate").headline().key, "DEF")


func test_every_perk_text_is_filled_in() -> void:
	var plain := [&"static_skin", &"harvest"]   # always happens: no number to give
	for id in ArmorPerks.INFO:
		var t := ArmorPerks.describe(id)
		check(not t.contains("{") and not t.contains("}"), "%s: %s" % [id, t])
		var has_number := range(10).any(func(n): return t.contains(str(n)))
		check(has_number or plain.has(id), "%s says how much: %s" % [id, t])
	eq(ArmorPerks.describe(&"flashpoint"), "Finishers and charged blows hit burning enemies 30% harder.")
	check(ArmorPerks.describe(&"quickcast").contains("25% shorter"), "the share left is turned round")
	check(ArmorPerks.describe(&"last_stand").contains("−25% damage taken"), "Fortified says its strength")


func test_a_perk_swap_shows() -> void:
	var p := _progress(_armor("Storm Harness", &"live_wire"), _armor("Scout Board"))
	var rows := _rows(p, _armor("Storm Harness", &"overcharge"))
	check(rows.has("Overcharge") and rows["Overcharge"].good, "gained")
	check(rows.has("Live Wire") and not rows["Live Wire"].good and rows["Live Wire"].text.contains("40%"), "lost, and what it was")
	eq(rows.size(), 2, "nothing else changes")


func test_compares_what_the_old_one_left_out() -> void:
	var p := _progress(_armor("Bark Plate"), _armor("Bulwark Board"))
	var board := _rows(p, _armor("Scout Board"))
	near(board["swing and run speed"].delta, 3.0, 0.01)   # step 733: 6 until its link
	check(board["weapon damage, perks aside"].good and not board["toughness against blows"].good, "faster, and frailer")
	var core := _rows(p, _armor("Storm Harness"))
	near(core["crit"].delta, 2.0, 0.01, "built-in crit")   # step 732: 5% until its signature
	check(core["Thunder res"].good and not core["Ground res"].good, "resistances")


func test_a_gain_you_cannot_use_is_no_gain() -> void:
	var p := _progress(_armor("Bark Plate"), _armor("Scout Board"))
	var rows := _rows(p, _armor("Longsight Board", &"steady_hand"))
	check(not rows["Steady Hand"].good and rows["Steady Hand"].text.contains("no use"), "a Longblade can't use it")
	check(not rows.has("speed while aiming"), "nor the aim speed")
	p.equipment.weapon = GearItem.of_weapon(SliceContent.weapon("Rifle"))
	rows = _rows(p, _armor("Longsight Board", &"steady_hand"))
	check(rows["Steady Hand"].good and rows.has("speed while aiming"), "a Rifle can")


func test_compares_real_totals() -> void:
	var p := _progress(_armor("Bark Plate"), _armor("Bulwark Board"))
	var better := _armor("Bark Plate")
	better.affixes = [{"kind": "pct", "key": Enums.Stat.DEF, "value": 0.10}]
	var form := SliceContent.form(&"cindrel")
	var before := p.equipment.total_stats(form.stats_at(40), PassiveTree.stat_pct(p)).defense
	near(_rows(p, better)["DEF"].delta, before * 0.10, 0.6, "a % affix is shown as the DEF it really gives")
	check(p.equipment.core != better, "nothing was put on")
	better.affixes = []
	better.socket(ChipDef.make(ChipDef.Family.POWER, 2), 0)
	var chip := _rows(p, better)
	near(chip["weapon damage, perks aside"].delta, 6.0, 0.01, "a Power chip is in the damage line (half in a Bark Plate, step 723)")
	check(not chip.has("weapon damage (chips)"), "and isn't said twice")


func test_idle_perks_say_so() -> void:
	var rifle := SliceContent.weapon("Rifle")
	var blade := SliceContent.weapon("Longblade")
	var wand := SliceContent.weapon("Wand")
	check(ArmorPerks.idle_with(&"hit_and_run", rifle).contains("Rifle"), "guns have no finisher")
	eq(ArmorPerks.idle_with(&"kindle", rifle), "", "step 732: it feeds charged shots too")
	eq(ArmorPerks.idle_with(&"hit_and_run", blade), "")
	eq(ArmorPerks.idle_with(&"hit_and_run", wand), "", "a wand's third bolt is its finisher")
	check(ArmorPerks.idle_with(&"steady_hand", blade) != "", "needs a gun")
	check(ArmorPerks.idle_with(&"steady_hand", wand) != "", "a wand's bolt is no gun's round")
	eq(ArmorPerks.idle_with(&"steady_hand", rifle), "")
	eq(ArmorPerks.idle_with(&"ebb", rifle), "")


func test_works_with_bare_hands_and_no_form() -> void:
	var p := PlayerProgress.new()
	p.equipment.weapon = null
	var rows := ShopCompare.real_changes(p, null, _armor("Bark Plate", &"ebb"), null)
	check(rows.any(func(r): return r.label == "DEF" and r.good), "armor over nothing is a gain")
