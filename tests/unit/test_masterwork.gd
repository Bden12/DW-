extends TestCase
## Step 205 (grind pass): Forge masterwork and the Forge's stock.


func _p(gold := 1000000) -> PlayerProgress:
	var p := PlayerProgress.new()
	p.gold = gold
	return p


func _gamma_rifle() -> GearItem:
	return GearItem.of_weapon(SliceContent.weapon("Rifle", Enums.Grade.GAMMA), Enums.Rarity.RARE)


func test_costs_climb_and_gold_is_all_it_takes() -> void:
	var g := _gamma_rifle()
	var first := Masterwork.gold_cost(g)
	eq(first, roundi(Tuning.PRICE_WEAPON[2] * Tuning.MASTERWORK_GOLD_SHARE / 10.0) * 10)
	var total := Masterwork.cost_to_max(g)
	check(total > 60000 and total < 110000, "a Gamma piece to the top costs 2-3 Hard clears (%d)" % total)
	var p := _p()
	for i in 4:
		check(Masterwork.upgrade(p, g), "Mk %d" % (i + 1))
	var before := p.gold
	var cost := Masterwork.gold_cost(g)
	check(Masterwork.upgrade(p, g), "Mk 5")
	eq(p.gold, before - cost)
	check(Masterwork.gold_cost(g) > cost, "the price climbs")
	var poor := _p(10)
	eq(Masterwork.blocker(poor, g), "needs %d gold" % Masterwork.gold_cost(g))
	check(not Masterwork.upgrade(poor, g), "nothing happens without the gold")
	eq(g.masterwork, 5)
	g.masterwork = Tuning.MASTERWORK_MAX
	eq(Masterwork.blocker(p, g), "fully masterworked")


func test_bonus_and_no_gold_loop() -> void:
	var g := _gamma_rifle()
	var atk0 := g.atk()
	var price0 := g.price()
	var sell0 := g.sell_price()
	var dis0 := Dismantle.gains(g)
	g.masterwork = Tuning.MASTERWORK_MAX
	near(g.atk(), atk0 * (1.0 + Tuning.MASTERWORK_PER_LEVEL * Tuning.MASTERWORK_MAX), 0.001, "+20% ATK at the top")
	check(Tuning.MASTERWORK_PER_LEVEL * Tuning.MASTERWORK_MAX <= 0.25, "a full masterwork stays under a grade step")
	eq(g.price(), price0, "buy price unchanged")
	eq(g.sell_price(), sell0, "sell price unchanged")
	eq(Dismantle.gains(g), dis0, "a dismantle gives no more")
	check(Dismantle.needs_warning(g), "dismantling a masterworked piece asks twice")
	var a := GearItem.of_armor(SliceContent.armor(SliceContent.ARMOR_FAMILIES[0], Enums.Grade.BETA))
	var hp0 := a.stat_bonus().hp
	a.masterwork = 5
	near(a.stat_bonus().hp, hp0 * 1.10, 0.01, "armor stats too")


func test_name_is_not_a_prime_level() -> void:
	var g := SliceContent.prime_longblade()
	g.prime_level = 3
	g.masterwork = 2
	check(g.display_name().contains("+3"), g.display_name())
	check(g.display_name().contains("Mk2"), g.display_name())
	check(not g.display_name().contains("+2"), "masterwork never reads as a Prime level")


func test_save_round_trip() -> void:
	var g := _gamma_rifle()
	g.masterwork = 7
	var back := SaveService._gear_from(SaveService._gear_to(g))
	eq(back.masterwork, 7)
	var d := SaveService._gear_to(g)
	d.erase("masterwork")
	eq(SaveService._gear_from(d).masterwork, 0, "older saves read 0")


func test_cost_between_adds_up() -> void:
	var g := _gamma_rifle()
	eq(Masterwork.cost_between(g, 0, 4) + Masterwork.cost_between(g, 4, Tuning.MASTERWORK_MAX), Masterwork.cost_to_max(g))
	eq(Masterwork.cost_between(g, 3, 3), 0)
	eq(g.masterwork, 0, "asking changes nothing")


func test_forge_stock_sells_sapstones_alone() -> void:
	var p := _p(20000)
	var s := Shop.forge_stock()
	eq(s.entries.map(func(e): return e.name), ["Sapstone"], "never Weapon Parts: gold would buy Prime levels")
	var stone: Dictionary = s.entries[0]
	eq(Shop.buy(p, stone, 2), "")
	eq(Sapstones.count(p), 2)
	eq(p.gold, 20000 - 2 * Tuning.FORGE_SAPSTONE_PRICE)
	eq(Shop.owned(p, stone), 2)
	var gold := p.gold
	var bogus := {"name": "?", "price": 10, "type": "mystery", "make": func(): return null}
	gold = p.gold
	check(Shop.buy(p, bogus) != "", "an unknown type is refused")
	eq(p.gold, gold, "and takes no gold")
