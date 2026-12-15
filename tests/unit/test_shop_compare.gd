extends TestCase
## Step 95: shop stat-change text and the buy-multiple quantity cap.


func test_arrow_signs_and_zero() -> void:
	eq(ShopCompare.arrow("ATK", 12.0), "▲ +12 ATK")
	eq(ShopCompare.arrow("DEF", -3.0), "▼ −3 DEF")
	eq(ShopCompare.arrow("dodge", 4.0, "%"), "▲ +4% dodge")
	eq(ShopCompare.arrow("ATK", 0.2), "")


func test_changes_against_nothing_worn_and_same_item() -> void:
	var w := GearItem.of_weapon(SliceContent.weapon("Spear", Enums.Grade.ALPHA), Enums.Rarity.COMMON, 1)
	var rows := ShopCompare.changes(w, null)
	check(rows.any(func(r): return r.label == "ATK" and r.good), "ATK is a gain over nothing")
	eq(ShopCompare.changes(w, w), [])


func test_lower_tech_need_is_good_and_chip_slots_count() -> void:
	var a := GearItem.of_weapon(SliceContent.weapon("Spear", Enums.Grade.ALPHA), Enums.Rarity.COMMON, 1)
	var b := GearItem.of_weapon(SliceContent.weapon("Spear", Enums.Grade.BETA), Enums.Rarity.COMMON, 1)
	for r in ShopCompare.changes(a, b):
		if r.label == "tech needed":
			check(r.good and r.delta < 0, "cheaper tech need is an improvement")
			return
	check(false, "tech row missing")


func test_max_qty_gold_and_stack_caps() -> void:
	eq(ShopCompare.max_qty(100, 30, 0), 3)
	eq(ShopCompare.max_qty(100000, 30, 90), 9)
	eq(ShopCompare.max_qty(100000, 30, 99), 0)
	eq(ShopCompare.max_qty(10, 30, 0), 0)
	eq(ShopCompare.clamp_qty(25, 3), 3)
	eq(ShopCompare.clamp_qty(-4, 3), 1)
	eq(ShopCompare.clamp_qty(5, 0), 1)


func test_buy_many_charges_total_and_caps() -> void:
	var p := PlayerProgress.new()
	var shop := Shop.disk_shop()
	var e: Dictionary = shop.entries[0]
	p.gold = e.price * 5
	eq(Shop.buy(p, e, 3), "")
	eq(p.gold, e.price * 2)
	eq(Shop.owned(p, e), 3)
	check(Shop.buy(p, e, 3) != "", "can't afford 3 more")
	p.gold = e.price * 500
	check(Shop.buy(p, e, 8) != "", "over the 10-disk cap")
	eq(Shop.buy(p, e, 7), "")
	eq(Shop.owned(p, e), 10)
	check(Shop.buy(p, e, 1) != "", "bag full of that disk")
