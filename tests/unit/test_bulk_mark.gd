extends TestCase
## Step 194: marking many bag items and selling or dismantling them in one go.


func _w(family: String, rarity: Enums.Rarity = Enums.Rarity.COMMON) -> GearItem:
	return GearItem.of_weapon(SliceContent.weapon(family, Enums.Grade.ALPHA), rarity)


func _bag(n: int, rarity: Enums.Rarity = Enums.Rarity.COMMON) -> Array:
	var p := PlayerProgress.new()
	var items: Array = []
	for i in n:
		var g := _w("Spear", rarity)
		p.inventory.add_gear(g)
		items.append(g)
	return [p, items]


func test_equipped_and_locked_cannot_be_marked() -> void:
	var p := PlayerProgress.new()
	var a := _w("Spear")
	var b := _w("Mace")
	var c := _w("Rifle")
	for g in [a, b, c]:
		p.inventory.add_gear(g)
	p.equipment.weapon = a
	b.locked = true
	var m := BulkMark.new()
	check(not m.toggle(p, a), "equipped refused")
	check(not m.toggle(p, b), "locked refused")
	check(m.toggle(p, c), "plain item marked")
	check(m.is_marked(c), "marked")
	check(m.toggle(p, c), "toggle again unmarks")
	check(not m.is_marked(c), "unmarked")


func test_mark_by_rarity_skips_blocked() -> void:
	var p := PlayerProgress.new()
	var items: Array = []
	for r in [Enums.Rarity.COMMON, Enums.Rarity.COMMON, Enums.Rarity.COMMON, Enums.Rarity.RARE]:
		var g := _w("Spear", r)
		p.inventory.add_gear(g)
		items.append(g)
	items[0].locked = true
	var m := BulkMark.new()
	eq(m.mark_rarity(p, items, Enums.Rarity.COMMON), 2, "the locked common is skipped")
	eq(m.marked.size(), 2)
	eq(m.mark_rarity(p, items, Enums.Rarity.COMMON), 0, "no double marks")
	eq(m.mark_rarity(p, items), 1, "all rarities adds the rare")


func test_sell_payout_matches_preview_and_skips_stale_marks() -> void:
	var d := _bag(4)
	var p: PlayerProgress = d[0]
	var items: Array = d[1]
	var m := BulkMark.new()
	m.mark_rarity(p, items)
	var preview := m.sell_gold(p)
	eq(preview, items[0].sell_price() * 4)
	# After marking, one is locked and one equipped: they must survive.
	items[1].locked = true
	p.equipment.weapon = items[2]
	eq(m.sell_gold(p), items[0].sell_price() * 2, "preview drops the stale marks")
	var gold0 := p.gold
	var r := m.sell_all(p)
	eq(r.count, 2)
	eq(r.skipped, 2)
	eq(p.gold, gold0 + r.gold)
	eq(r.gold, items[0].sell_price() * 2)
	check(p.inventory.gear.has(items[1]) and p.inventory.gear.has(items[2]), "locked and equipped stay")
	eq(m.marked.size(), 0, "marks cleared")


func test_dismantle_all_pays_and_skips() -> void:
	var d := _bag(3, Enums.Rarity.RARE)
	var p: PlayerProgress = d[0]
	var items: Array = d[1]
	items[2].bought = true
	var m := BulkMark.new()
	m.mark_rarity(p, items)
	eq(m.dismantlable(p).size(), 2, "shop-bought weapons can't be dismantled")
	var prev := m.dismantle_preview(p)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var gold0 := p.gold
	var sh0 := p.shards_carried
	var r := m.dismantle_all(p, rng)
	eq(r.count, 2)
	eq(r.skipped, 1)
	eq(r.parts, prev.parts)
	eq(r.shards, prev.shards)
	eq(p.gold, gold0, "no gold")
	eq(p.shards_carried, sh0 + prev.shards)
	eq(Materials.count(p, Materials.PARTS), r.parts)
	check(p.inventory.gear.has(items[2]), "the bought one stays")
