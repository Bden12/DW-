extends TestCase
## Step 693: a shop shows its keeper in your creature's place, keeps the card, and shows gear as the gear card.


func test_every_shop_has_a_keeper_and_keeps_the_card() -> void:
	for id in GameMenus.SHOP_KEEPERS:
		check(ModelLibrary.NPC_IDS.has(GameMenus.SHOP_KEEPERS[id]), "%s has a person" % id)
	var m := MenuScreen.new()
	tree.root.add_child(m)
	own(m)
	var pc := PlayerController.new()
	own(pc)
	pc.progress = PlayerProgress.new()
	pc.form = SliceContent.form(&"cindrel")
	pc.stats = pc.form.stats_at(1)
	pc.progress.equipment.weapon = GearItem.of_weapon(SliceContent.weapon("Longblade"))
	GameMenus.open_shop(m, pc, Shop.armory(false, ArmorPool.open(pc.progress)))
	eq(m._stack[-1].get("who"), &"keeper_armory")
	eq(m._paper, 0)
	check(m._card.visible, "the card stays beside the list")
	m.push("Armory: buy", func(): return GameMenus._buy_page(m, pc, Shop.armory(false, ArmorPool.open(pc.progress))))
	eq(m._stack[-1].get("who"), &"keeper_armory")
	m._show_detail(0)
	check(m._gear_card.visible, "a piece for sale shows as its card")
	m.close()
