extends TestCase
## Step 470 (GDD 21 G3, C5): the trophy you choose and a banner per region.


func _camp(p: PlayerProgress) -> FrontierCamp:
	var camp := FrontierCamp.new()
	camp.progress = p
	(Engine.get_main_loop() as SceneTree).root.add_child(camp)
	return camp


func test_only_beaten_bosses_stand_on_the_plinth() -> void:
	var p := PlayerProgress.new()
	var camp := _camp(p)
	check(not camp.trophy.enabled and not camp.trophy.turn.visible, "an empty plinth in a new game")
	p.trophy = &"vesper"
	p.add_kill(&"sluiceguard")
	p.add_kill(&"spire_leviathan")
	camp.apply_progress(p)
	eq(camp.trophy.boss, &"spire_leviathan", "Vesper isn't beaten")
	p.trophy = &"sluiceguard"
	camp.apply_progress(p)
	eq(camp.trophy.boss, &"sluiceguard")
	eq(camp.trophy.turn.get_child_count(), 1, "one likeness at a time")
	camp.free()


func test_every_boss_has_a_likeness_that_fits() -> void:
	var plinth := TrophyPlinth.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(plinth)
	for id in Trophies.BOSSES:
		check(ModelLibrary.has_recipe(id), "%s has a model" % id)
		plinth._stand(id)
		var box := BestiaryView.bounds_of(plinth.turn.get_child(0))
		var k := plinth.turn.scale.x
		check(box.size.y * k < 3.2 and box.size.y * k > 0.7, "%s stands %.2f m" % [id, box.size.y * k])
	plinth.free()


func test_a_banner_for_each_region_cleared() -> void:
	var p := PlayerProgress.new()
	var camp := _camp(p)
	var up := func() -> Array: return camp.region_banners.keys().filter(func(b): return camp.region_banners[b].visible)
	eq(up.call(), [])
	p.record_clear(BlightrootHollow.ID, 900.0, Enums.Mode.NORMAL)
	camp.apply_progress(p)
	eq(up.call(), [&"hollow"])
	p.record_clear(AetherworksField.CRUCIBLE_ID, 900.0, Enums.Mode.NORMAL)
	p.record_clear(SkyreachField.CITADEL_ID, 900.0, Enums.Mode.NORMAL)
	p.add_kill(&"lode_warden")
	camp.apply_progress(p)
	eq(up.call().size(), Trophies.BANNERS.size())
	camp.free()


func test_the_page_and_the_save() -> void:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	p.add_kill(&"spire_leviathan")
	p.add_kill(&"gloam_matriarch", 3)
	var menu := MenuScreen.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	var rows := GameMenus._trophies_page(menu, p, null, func(): pass)
	eq(rows.size(), 3, "two beaten and the rest unnamed")
	check("14" in rows[2].tag, rows[2].tag)
	rows[1].action.call()
	eq(p.trophy, &"gloam_matriarch")
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveService.to_dict(p)))
	eq(Trophies.shown(SaveService.from_dict(d)), &"gloam_matriarch")
	d.erase("trophy")
	eq(Trophies.shown(SaveService.from_dict(d)), Trophies.FIRST, "older saves keep the Leviathan")
	menu.free()
