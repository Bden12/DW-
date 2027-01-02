extends TestCase
## Step 731 (owner): the Arms Dealer and the Armory are a gold gamble. You pick the piece, the rarity rolls when you pay.


func _rich(gold := 1000000) -> PlayerProgress:
	var p := PlayerProgress.new()
	p.gold = gold
	return p


func _entry(shop: Shop, n: String) -> Dictionary:
	return shop.entries.filter(func(e): return e.name == n)[0]


func _dice(n: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = n
	return r


func test_every_rarity_can_come_up_mostly_common() -> void:
	var rng := _dice(731)
	var got := [0, 0, 0, 0, 0]
	var n := 40000
	for i in n:
		got[Shop.roll_rarity(rng)] += 1
	var total := 0.0
	for w in Tuning.GAMBLE_WEIGHTS:
		total += w
	near(total, 100.0, 0.001)
	for r in 5:
		check(got[r] > 0, "%s can come up" % Enums.RARITY_NAMES[r])
		near(got[r] / float(n), Tuning.GAMBLE_WEIGHTS[r] / 100.0, 0.01)
		if r > 0:
			check(Tuning.GAMBLE_WEIGHTS[r] < Tuning.GAMBLE_WEIGHTS[r - 1], "each rarer than the one before")
	check(got[0] > n / 2, "most are Common")


func test_you_get_the_piece_you_picked_rolled_like_a_drop() -> void:
	var p := _rich()
	var rng := _dice(7)
	var seen := {}
	for shop: Shop in [Shop.arms_dealer(true), Shop.armory(true)]:
		for e in shop.entries:
			check(e.gamble, e.name)
			for i in 6:
				var gold := p.gold
				eq(Shop.buy(p, e, 1, rng), "")
				eq(p.gold, gold - int(e.price), "the price on the shelf, whatever comes")
				var g: GearItem = e.got
				check(p.inventory.gear.has(g) and g.bought, "in the bag, marked bought")
				var shelf: GearItem = e.make.call()
				eq([g.grade(), g.is_weapon(), g.weapon.family if g.is_weapon() else g.armor.family],
					[shelf.grade(), shelf.is_weapon(), shelf.weapon.family if shelf.is_weapon() else shelf.armor.family])
				check(not g.prime, "gold never buys a Prime")
				check(g.chip_slots >= 1 and g.chip_slots <= maxi(1, Tuning.CHIP_SLOTS[g.rarity][1]), "slots by rarity, one at least")
				eq(g.affixes.size(), Tuning.AFFIX_COUNT[g.rarity])
				check(g.stat_roll >= Tuning.STAT_ROLL[g.rarity][0] and g.stat_roll <= Tuning.STAT_ROLL[g.rarity][1], "the stat roll of its rarity")
				check(g.perk != &"", "a perk, like a drop")
				seen[g.rarity] = true
				p.inventory.remove_gear(g)
				p.gold = 1000000
	check(seen.size() >= 4, "the real purchase rolls too, not only the odds")


func test_a_mythic_is_a_whole_mythic_and_survives_a_save() -> void:
	var rng := _dice(3)
	var g: GearItem = null
	for i in 20000:
		g = Shop.roll(GearItem.of_weapon(SliceContent.weapon("Longblade", Enums.Grade.GAMMA)), rng)
		if g.rarity == Enums.Rarity.MYTHIC:
			break
	eq(g.rarity, Enums.Rarity.MYTHIC)
	check(g.unique != &"", "with its unique")
	g.bought = true
	var back := SaveService._gear_from(SaveService._gear_to(g))
	eq([back.rarity, back.unique, back.perk, back.bought, back.affixes.size()], [g.rarity, g.unique, g.perk, true, 3])


## Buying to sell must lose, and by a lot: it is a sink.
func test_it_is_a_sink() -> void:
	var back := 0.0
	for r in 5:
		back += Tuning.GAMBLE_WEIGHTS[r] / 100.0 * Tuning.SELL_RARITY_VALUE[r]
	for grade in Shop.top_grade(true, true) + 1:
		var w := GearItem.of_weapon(SliceContent.weapon("Longblade", grade))
		check(back * Tuning.sell_ratio(grade) * w.price() / Shop.gamble_price(w) < 0.4, "%s sells for under 40%% of a try" % Enums.GRADE_NAMES[grade])
	eq(_entry(Shop.arms_dealer(), "Longblade Alpha").price, Tuning.PRICE_WEAPON[0], "the first swap costs what it did")
	eq(_entry(Shop.arms_dealer(true), "Longblade Gamma").price, 1800)


## Steps 737, 739 (owner): Hard opens Delta at 8,000 a try, Very Hard Epsilon at 20,000, weapons and armor alike.
func test_harder_modes_open_dearer_grades() -> void:
	var fams := ArmorPool.ORIGINAL
	for row in [[Enums.Grade.DELTA, 8000, Shop.arms_dealer(true), Shop.arms_dealer(false)], [Enums.Grade.DELTA, 8000, Shop.armory(true), Shop.armory(false)],
			[Enums.Grade.EPSILON, 20000, Shop.arms_dealer(true, true), Shop.arms_dealer(true)], [Enums.Grade.EPSILON, 20000, Shop.armory(true, fams, true), Shop.armory(true)]]:
		var of_grade := func(e): return e.make.call().grade() == row[0]
		var new: Array = row[2].entries.filter(of_grade)
		var what := "%s: %s" % [row[2].display_name, Enums.GRADE_NAMES[row[0]]]
		check(not new.is_empty() and new.all(func(e): return e.price == row[1]), "%s at %d" % [what, row[1]])
		check(not row[3].entries.any(of_grade), what + " waits for its mode")
		var p := _rich(row[1])
		eq(Shop.buy(p, new[0]), "")
		eq([p.gold, new[0].got.grade()], [0, row[0]])


func test_the_unlock_banner_says_what_is_new() -> void:
	check(Shop.unlock_line(Enums.Mode.HARD).contains("Delta"), "Hard names Delta")
	check(Shop.unlock_line(Enums.Mode.VERY_HARD).contains("Epsilon"), "Very Hard names Epsilon")
	eq(Shop.unlock_line(Enums.Mode.NIGHTMARE), "", "Nightmare adds nothing to the shops")


func test_a_refused_try_costs_nothing() -> void:
	var p := _rich(10)
	var e := _entry(Shop.arms_dealer(), "Longblade Alpha")
	check(Shop.buy(p, e).begins_with("Not enough gold"), "too poor")
	p.gold = 5000
	while not p.inventory.is_full():
		p.inventory.add_gear(GearItem.of_weapon(SliceContent.weapon("Rifle")))
	eq(Shop.buy(p, e), "Your bag is full")
	eq(p.gold, 5000)
	check(not e.has("got"), "and nothing was rolled")


func test_the_pages() -> void:
	var p := _rich(1000)
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.form(&"cindrel"))
	own(pc)
	(Engine.get_main_loop() as SceneTree).root.add_child(pc)
	var m := MenuScreen.new()
	own(m)
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	var shop := Shop.armory()
	GameMenus.open_shop(m, pc, shop)
	m.push("buy", func(): return GameMenus._buy_page(m, pc, shop))
	var row: Dictionary = m._entries[0]
	check(row.unrolled and row.pips == 0 and String(row.subtitle).contains("Rarity ?"), "the shelf doesn't promise a rarity")
	check(str(row.sections).contains("Mythic 0.1%") and str(row.sections).contains("Common 72%"), "and says the odds")
	var held := p.inventory.gear.size()   # the starter
	row.action.call()
	eq(p.inventory.gear.size(), held + 1)
	var g: GearItem = p.inventory.gear[-1]
	eq(m._entries.map(func(r): return r.text).slice(1), ["Try again", "Put it on", "Sell it back", "Back to the shelves"])
	eq(m._entries[0].gear, g)
	eq(m._entries[1].gear, g, "the card stays in view while you try again")
	var depth := m._stack.size()
	m._entries[1].action.call()
	eq(p.inventory.gear.size(), held + 2)
	eq(m._stack.size(), depth, "trying again stays on the page")
	var second: GearItem = p.inventory.gear[-1]
	eq(m._entries[0].gear, second)
	second.rarity = Enums.Rarity.COMMON
	m.refresh()
	var gold := p.gold
	m._entries[3].action.call()
	check(not p.inventory.gear.has(second) and p.gold > gold, "sold back")
	eq(m._entries.map(func(r): return r.text), ["Try again", "Back to the shelves"])
	p.gold = 0
	m.refresh()
	check(m._entries[0].disabled, "no gold, no try")
	m.close()


## An Epic or better asks before it is sold.
func test_a_good_one_asks_before_it_is_sold() -> void:
	var p := _rich()
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.form(&"cindrel"))
	own(pc)
	(Engine.get_main_loop() as SceneTree).root.add_child(pc)
	var m := MenuScreen.new()
	own(m)
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	var e := _entry(Shop.arms_dealer(), "Longblade Alpha")
	GameMenus.open_shop(m, pc, Shop.arms_dealer())
	GameMenus._gamble(m, pc, e)
	var g: GearItem = e.got
	g.rarity = Enums.Rarity.EPIC
	m.refresh()
	var rows: Array = m._entries.filter(func(r): return r.text == "Sell it back")
	rows[0].action.call()
	check(p.inventory.gear.has(g), "still yours until you say so")
	m._entries.filter(func(r): return r.text == "Yes, sell")[0].action.call()
	check(not p.inventory.gear.has(g), "then it is sold")
	eq(m._entries.map(func(r): return r.text), ["Try again", "Back to the shelves"], "back on the page it was asked from")
	m.close()


func test_each_win_has_its_own_burst() -> void:
	var rays := {}
	for r in range(1, 5):
		var k: String = Enums.RARITY_NAMES[r].to_lower()
		eq(own(ForgeFlourish.new(k)).kind, k)
		rays[ForgeFlourish.WINS[k]] = true
		eq(ForgeFlourish.WINS[k] / 6, r, "rays say the rarity, not only the colour")
	eq(rays.size(), 4)
