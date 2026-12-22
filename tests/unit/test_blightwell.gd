extends TestCase
## Step 398: corruption is its own thing: a device in camp with its own page, and no longer a row at the Forge.


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player() -> PlayerController:
	var p := PlayerController.new()
	p.progress = PlayerProgress.new()
	return p


func _gear() -> GearItem:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	return LootFactory.finish_gear(rng, GearItem.of_weapon(SliceContent.weapon("Longblade", Enums.Grade.ALPHA)),
		{"rarity": Enums.Rarity.EPIC, "grade": Enums.Grade.ALPHA, "prime": false, "chip_slots": 1, "stat_roll": 1.0, "affixes": 2})


func test_the_well_stands_in_camp_clear_of_the_stalls() -> void:
	var camp := FrontierCamp.new()
	_root().add_child(camp)
	var w := camp.blightwell
	check(w.is_inside_tree() and w.is_in_group("interactables"), "in camp, and you can use it")
	eq(w.sign.text, "Blightwell")
	check(FrontierCamp.RECT.grow(-1.8).has_point(Vector2(w.position.x, w.position.z)), "inside the walls")
	for v in camp.vendors:
		check(v.position.distance_to(w.position) > v.talk_range + w.talk_range, "never in reach together with %s" % v.vendor_id)
	check(camp.engine.position.distance_to(w.position) > 10.0, "away from the Distortion Engine")
	check(w.in_range(w) and w.talk_range > 1.6 + 0.6, "reachable from outside its rim")
	camp.free()


func test_the_forge_no_longer_corrupts() -> void:
	var player := _player()
	var menu := MenuScreen.new()
	for e in GameMenus._forge_root(menu, player):
		check(not (String(e.text) + String(e.desc)).to_lower().contains("corrupt"), "no corruption in: " + e.text)
	menu.free()
	player.free()


func test_the_wells_page_lists_gear_and_corrupts_it() -> void:
	var player := _player()
	var p := player.progress
	var g := _gear()
	p.inventory.add_gear(g)
	var menu := MenuScreen.new()
	var rows := GameMenus._corrupt_items(menu, player)
	check(rows[0].disabled and rows[0].tag != "", "no gold: closed, and it says why")
	eq(rows[-1].text, "Back", "a page of the well")
	eq(GameMenus._well_root(menu, player)[-1].text, "Leave", "the root page leaves, it doesn't go back to the Forge")
	p.gold = 5000
	Sapstones.add(p, 0, 1)
	check(not GameMenus._corrupt_items(menu, player)[0].disabled, "open once you can pay")
	check(String(GameMenus._corrupt_confirm(menu, player, g)[0].desc).contains("never destroys"), "the odds are shown first")
	menu.free()
	player.free()
