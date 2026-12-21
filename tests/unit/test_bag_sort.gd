extends TestCase
## Step 93: the bag and sell page sort by Rarity, Type or Newest, for display only. Step 361: in named groups.


func _w(family: String, grade: Enums.Grade, rarity: Enums.Rarity) -> GearItem:
	return GearItem.of_weapon(SliceContent.weapon(family, grade), rarity)


func _uids(a: Array) -> Array:
	return a.map(func(g): return g.uid)


func test_rank_orders_rarity_then_grade_then_prime_level() -> void:
	var low := _w("Spear", Enums.Grade.OMEGA, Enums.Rarity.COMMON)
	var rare := _w("Spear", Enums.Grade.ALPHA, Enums.Rarity.RARE)
	var rare_hi := _w("Spear", Enums.Grade.GAMMA, Enums.Rarity.RARE)
	var rare_hi_p := _w("Spear", Enums.Grade.GAMMA, Enums.Rarity.RARE)
	rare_hi_p.prime_level = 2
	var out := BagSort.sorted([low, rare, rare_hi, rare_hi_p], BagSort.Mode.RANK)
	eq(_uids(out), _uids([rare_hi_p, rare_hi, rare, low]))


func test_rank_ties_keep_oldest_first() -> void:
	var a := _w("Spear", Enums.Grade.BETA, Enums.Rarity.RARE)
	var b := _w("Spear", Enums.Grade.BETA, Enums.Rarity.RARE)
	eq(_uids(BagSort.sorted([b, a], BagSort.Mode.RANK)), _uids([a, b]))


func test_type_groups_weapons_by_family_then_armor_by_slot() -> void:
	var spear := _w("Spear", Enums.Grade.ALPHA, Enums.Rarity.COMMON)
	var spear_good := _w("Spear", Enums.Grade.ALPHA, Enums.Rarity.EPIC)
	var blade := _w("Longblade", Enums.Grade.ALPHA, Enums.Rarity.COMMON)
	var core: GearItem = null
	var board: GearItem = null
	for fam in SliceContent.ARMOR_FAMILIES:
		var g := GearItem.of_armor(SliceContent.armor(fam, Enums.Grade.ALPHA), Enums.Rarity.COMMON)
		if g.armor.slot == ArmorDef.Slot.CORE and core == null:
			core = g
		elif g.armor.slot == ArmorDef.Slot.BOARD and board == null:
			board = g
	check(core != null and board != null, "found a core and a board")
	var out := BagSort.sorted([board, spear, core, spear_good, blade], BagSort.Mode.TYPE)
	eq(_uids(out), _uids([blade, spear_good, spear, core, board]))


func test_newest_is_last_gained_first() -> void:
	var a := _w("Spear", Enums.Grade.OMEGA, Enums.Rarity.MYTHIC)
	var b := _w("Spear", Enums.Grade.ALPHA, Enums.Rarity.COMMON)
	eq(_uids(BagSort.sorted([a, b], BagSort.Mode.NEWEST)), _uids([b, a]))


func test_sorting_leaves_the_inventory_alone() -> void:
	var inv: Array = [_w("Spear", Enums.Grade.ALPHA, Enums.Rarity.COMMON), _w("Spear", Enums.Grade.OMEGA, Enums.Rarity.MYTHIC)]
	var before := _uids(inv)
	BagSort.sorted(inv, BagSort.Mode.RANK)
	eq(_uids(inv), before)


func test_cycle_wraps_and_is_remembered() -> void:
	var old := GameSettings.path
	GameSettings.path = "user://test_bag_sort.cfg"
	GameSettings.set_value("bag_sort", 0)
	eq(BagSort.cycle(), "Type")
	eq(BagSort.cycle(), "Newest")
	eq(BagSort.cycle(), "Rarity")
	GameSettings.set_value("bag_sort", 0)
	GameSettings.path = old


func test_type_groups_one_armor_family_together_within_a_slot() -> void:
	var boards: Array = []
	for fam in ["Sage Board", "Scout Board", "Sage Board", "Scout Board"]:
		boards.append(GearItem.of_armor(SliceContent.armor(fam, Enums.Grade.ALPHA), Enums.Rarity.COMMON))
	var out := BagSort.sorted(boards, BagSort.Mode.TYPE)
	var fams := out.map(func(g): return g.armor.family)
	check(fams[0] == fams[1] and fams[2] == fams[3] and fams[1] != fams[2], "families are grouped: %s" % str(fams))


func _names(groups: Array) -> Array:
	return groups.map(func(g): return g.name)


func test_type_groups_are_family_then_rarity_then_grade() -> void:
	var lance := _w("Lance", Enums.Grade.OMEGA, Enums.Rarity.MYTHIC)
	var blade_c := _w("Longblade", Enums.Grade.OMEGA, Enums.Rarity.COMMON)
	var blade_r := _w("Longblade", Enums.Grade.ALPHA, Enums.Rarity.RARE)
	var blade_r_hi := _w("Longblade", Enums.Grade.GAMMA, Enums.Rarity.RARE)
	var core := GearItem.of_armor(SliceContent.armor("Bark Plate"), Enums.Rarity.MYTHIC)
	var gs := BagSort.groups([core, lance, blade_c, blade_r, blade_r_hi], BagSort.Mode.TYPE)
	eq(_names(gs), ["Longblade", "Lance", "Armor Core: Bark Plate"])
	eq(_uids(gs[0].items), _uids([blade_r_hi, blade_r, blade_c]))


func test_rarity_groups_are_rarity_then_type() -> void:
	var lance := _w("Lance", Enums.Grade.OMEGA, Enums.Rarity.RARE)
	var blade := _w("Longblade", Enums.Grade.ALPHA, Enums.Rarity.RARE)
	var core := GearItem.of_armor(SliceContent.armor("Bark Plate"), Enums.Rarity.EPIC)
	var gs := BagSort.groups([lance, core, blade], BagSort.Mode.RANK)
	eq(_names(gs), ["Epic", "Rare"])
	eq(gs[1].rarity, int(Enums.Rarity.RARE))
	eq(_uids(gs[1].items), _uids([blade, lance]))


func test_newest_groups_and_empty() -> void:
	var items: Array = []
	for i in BagSort.NEWEST_COUNT + 2:
		items.append(_w("Spear", Enums.Grade.ALPHA, Enums.Rarity.COMMON))
	var gs := BagSort.groups(items, BagSort.Mode.NEWEST)
	eq(_names(gs), ["Newest", "Older"])
	eq(gs[0].items.size(), BagSort.NEWEST_COUNT)
	eq(gs[0].items[0].uid, items[-1].uid)
	for m in BagSort.Mode.values():
		check(BagSort.groups([], m).is_empty(), "no items, no headers")
		var n := 0
		for g in BagSort.groups(items, m):
			n += g.items.size()
		eq(n, items.size(), "every item is in one group")


func test_chip_groups_by_type_and_by_grade() -> void:
	var p0 := ChipDef.make(ChipDef.Family.POWER, 0)
	var p2 := ChipDef.make(ChipDef.Family.POWER, 2)
	var w1 := ChipDef.make(ChipDef.Family.WARD, 1)
	var by_type := BagSort.chip_groups([w1, p0, p2], false)
	eq(_names(by_type), ["Power chips", "Ward chips"])
	eq(by_type[0].items, [p2, p0])
	eq(_names(BagSort.chip_groups([w1, p0, p2], true)), ["Gamma chips", "Beta chips", "Alpha chips"])


func test_the_cursor_steps_over_headers() -> void:
	var m := MenuScreen.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	var h := GameMenus.header_row("Longblade", 2, "slash")
	var h2 := GameMenus.header_row("Lance", 1, "slash")
	m.open("Bag", func(): return [h, {"text": "a"}, {"text": "b"}, h2, {"text": "c"}])
	eq(m._card_title.text, "a", "opens on the first item, not the header")
	eq(m._list.get_child(0).focus_mode, Control.FOCUS_NONE)
	m._list.get_child(1).grab_focus()
	m._move_focus(2)
	eq(m._focused_index(), 4, "held arrows pass it too")
	m._move_focus(-1)
	eq(m._focused_index(), 2)
	m._move_focus(-9)
	eq(m._focused_index(), 1, "the top stops at the first item")
	var home := InputEventKey.new()
	home.pressed = true
	home.keycode = KEY_HOME
	m._list.get_child(4).grab_focus()
	m._nav_event(home)
	eq(m._focused_index(), 1, "Home lands on the first item")
	m.close()
	m.get_parent().remove_child(m)
	m.free()


func test_weapon_page_rows_sit_under_headers() -> void:
	var old: int = GameSettings.get_value("bag_sort")
	var pc := PlayerController.new()
	pc.progress = PlayerProgress.new()
	pc.progress.equipment.weapon = _w("Longblade", Enums.Grade.ALPHA, Enums.Rarity.COMMON)
	pc.progress.inventory.add_gear(pc.progress.equipment.weapon)
	pc.progress.inventory.add_gear(_w("Lance", Enums.Grade.ALPHA, Enums.Rarity.COMMON))
	pc.progress.inventory.add_gear(_w("Longblade", Enums.Grade.ALPHA, Enums.Rarity.EPIC))
	GameSettings.set_value("bag_sort", BagSort.Mode.TYPE)
	var rows := GameMenus._weapon_page(pc)
	GameSettings.set_value("bag_sort", old)
	eq(rows.map(func(r): return r.text if r.has("header") else ""), ["Longblade", "", "", "Lance", ""])
	eq(rows[0].tag, "2")
	check(rows.all(func(r): return not (r.has("header") and (r.has("action") or r.has("on_lock")))), "headers do nothing")
	pc.free()
