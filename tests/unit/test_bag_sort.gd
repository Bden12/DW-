extends TestCase
## Step 93: the bag and sell page sort by Rank, Type or Newest, for display only.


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
	eq(BagSort.cycle(), "Rank")
	GameSettings.set_value("bag_sort", 0)
	GameSettings.path = old


func test_type_groups_one_armor_family_together_within_a_slot() -> void:
	var boards: Array = []
	for fam in ["Sage Board", "Scout Board", "Sage Board", "Scout Board"]:
		boards.append(GearItem.of_armor(SliceContent.armor(fam, Enums.Grade.ALPHA), Enums.Rarity.COMMON))
	var out := BagSort.sorted(boards, BagSort.Mode.TYPE)
	var fams := out.map(func(g): return g.armor.family)
	check(fams[0] == fams[1] and fams[2] == fams[3] and fams[1] != fams[2], "families are grouped: %s" % str(fams))
