extends TestCase
## Step 481 (PLAN-first-ten T7): the cards that come after the opening, and the Tips option.


func _cards(p: PlayerProgress) -> LaterCards:
	var c := LaterCards.new()
	c._player = PlayerController.new()
	c._player.progress = p
	c._hud = Hud.new()
	c.card = LessonCard.new()
	return c


func _free(c: LaterCards) -> void:
	c._player.free()
	c._hud.free()
	c.card.free()
	c.free()


func _core(rarity: Enums.Rarity) -> GearItem:
	return GearItem.of_armor(SliceContent.armor("Bark Plate"), rarity, 1)


func test_better_means_nothing_lost() -> void:
	var p := PlayerProgress.new()
	var plain := _core(Enums.Rarity.COMMON)
	p.inventory.add_loot(plain)
	check(LaterCards.better(plain, p), "anything beats an empty slot")
	p.equipment.equip(plain, p)
	check(not LaterCards.better(plain, p), "what you wear isn't better than itself")
	check(not LaterCards.better(_core(Enums.Rarity.COMMON), p), "nor is the same piece again")
	check(not LaterCards.better(GearItem.of_armor(SliceContent.armor("Bark Plate"), Enums.Rarity.COMMON, 90), p), "nor one you can't wear yet")


func test_better_comes_once_and_ends_when_worn() -> void:
	var p := PlayerProgress.new()
	var c := _cards(p)
	check(not c.due("better"), "nothing new, no card")
	var g := _core(Enums.Rarity.COMMON)
	p.inventory.add_loot(g)
	check(c.due("better"), "a better piece in the bag")
	check(not c.done("better"), "not worn yet")
	p.equipment.equip(g, p)
	check(c.done("better"), "worn: done")
	p.level = LaterCards.NEW_UNTIL + 1
	p.equipment.unequip(g)
	check(not c.due("better"), "a grown player isn't taught it")
	_free(c)


func test_swap_waits_for_the_first_pack() -> void:
	var p := PlayerProgress.new()
	var c := _cards(p)
	var a := GearItem.of_weapon(SliceContent.weapon("Longblade"), Enums.Rarity.COMMON, 1)
	var b := GearItem.of_weapon(SliceContent.weapon("Longblade"), Enums.Rarity.COMMON, 1)
	for g in [a, b]:
		p.inventory.add_gear(g)
	p.equipment.equip(a, p)
	check(not c.due("swap"), "not before a pack is beaten")
	p.quests_done[Goals.FIRST_PACK] = true
	check(c.due("swap"), "then it is")
	WeaponFavourites.toggle(p, b)
	check(c.done("swap") and not c.due("swap"), "a second favourite ends it")
	_free(c)


func test_evolve_when_one_need_is_left() -> void:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	var all := SliceContent.evolutions()
	check(not LaterCards.nearly(all, p, StatBlock.new()), "not at the start")
	p.level = 15
	var evo: EvolutionDef = all[0]
	var only := EvolutionDef.new()
	only.from_form = evo.from_form
	only.to_form = evo.to_form
	only.requirements = [evo.requirements[0], evo.requirements[2]]   # the level, met, and the Spire, not
	check(LaterCards.nearly([only], p, StatBlock.new()), "one need left")
	only.requirements = [evo.requirements[0]]
	check(not LaterCards.nearly([only], p, StatBlock.new()), "and quiet once it can evolve: that has its own message")


func test_chips_when_one_fits_and_none_is_worn() -> void:
	var p := PlayerProgress.new()
	var c := _cards(p)
	var blade := GearItem.of_weapon(SliceContent.weapon("Longblade"), Enums.Rarity.COMMON, 1)
	blade.set_chip_slots(1)
	p.inventory.add_gear(blade)
	p.equipment.equip(blade, p)
	check(not c.due("chips"), "no chip, no card")
	var chip := ChipDef.make(ChipDef.Family.POWER, Enums.Grade.ALPHA)
	p.inventory.add_chip(chip)
	check(c.due("chips"), "a chip that fits")
	p.level = 15
	check(c.due("chips"), "taught at any level (step 526)")
	blade.set_chip_slots(0)
	check(not c.due("chips"), "not without a slot for it")
	blade.set_chip_slots(1)
	check(not c.done("chips"), "not in yet")
	blade.socket(p.inventory.take_chip(chip.id()), 0)
	check(c.done("chips"), "in: done")
	p.inventory.add_chip(chip)
	check(not c.due("chips"), "someone who uses chips isn't told about them")
	_free(c)


func test_tree_in_camp_with_the_shards_for_a_node() -> void:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	var c := _cards(p)
	var at := {"camp": true}
	c.in_camp = func(): return at.camp
	var tree := PassiveTrees.for_form(&"cindrel")
	var first: StringName = &""
	p.shards_banked = 100000
	for id in tree.nodes:
		if tree.buy_blocker(p, id) == "" and (first == &"" or tree.cost(p, id) < tree.cost(p, first)):
			first = id
	var price := tree.cost(p, first)
	p.shards_banked = 0
	p.shards_carried = price - 1
	check(not c.due("tree"), "a shard short")
	p.shards_banked = 1
	check(c.due("tree"), "carried and banked shards both count")
	at.camp = false
	check(not c.due("tree"), "it waits for camp")
	at.camp = true
	p.level = 15
	check(c.due("tree"), "taught at any level")
	check(not c.done("tree"), "nothing bought yet")
	check(tree.buy(p, first), "a node is bought")
	p.shards_banked = 100000
	check(c.done("tree") and not c.due("tree"), "and that ends it")
	_free(c)


func test_words_are_short_with_real_buttons() -> void:
	PlayerInput.short_name("attack", "key")
	for id in LaterCards.TEXT:
		check((LaterCards.TEXT[id] as String).length() <= 75, "%s is one line" % id)
		for part in LessonCard.split(LaterCards.TEXT[id]):
			check(not part[1] or part[0] in PlayerInput.ACTIONS, "%s names a real action" % id)


func test_tips_is_an_option_and_on() -> void:
	check(GameSettings.DEFAULTS.tips == true, "on by default")
	check(OptionRows.options().any(func(r): return r.text == "Tips"), "with a row in Options")
