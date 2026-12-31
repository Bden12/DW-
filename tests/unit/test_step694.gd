extends TestCase
## Step 694: the Evolution Shrine shows the focused form large, its rows as tiles along the bottom, and your
## own form small beside it; a form's page shows that form.


func _shrine() -> Array:
	var m := MenuScreen.new()
	tree.root.add_child(m)
	own(m)
	var pc := PlayerController.new()
	own(pc)
	pc.progress = PlayerProgress.new()
	pc.progress.form_id = &"cindrel"
	pc.form = SliceContent.form(&"cindrel")
	pc.stats = pc.form.stats_at(1)
	pc.progress.equipment.weapon = GearItem.of_weapon(SliceContent.weapon("Longblade"))
	return [m, pc]


func test_the_forms_are_tiles_under_the_stage() -> void:
	var s := _shrine()
	var m: MenuScreen = s[0]
	var all := SliceContent.evolutions()
	GameMenus.open_evolution(m, s[1], all)
	check(m._stage_on, "the shrine is the stage")
	eq(m._scroll.get_parent(), m._hero_col, "the rows sit under the creature")
	eq(m._list.columns, MenuScreen.STAGE_TILES)
	var tiles: Array = m._entries.filter(func(e): return e.has("model"))
	eq(tiles.size(), EvolutionService.options(all, s[1].progress).size())
	eq(m._list.lines()[0].size(), mini(tiles.size(), MenuScreen.STAGE_TILES))
	eq(m._model_key, "form/%s" % tiles[0].model)
	m.close()
	check(not m._stage_on and m._scroll.get_parent() != m._hero_col, "and go back when the shrine shuts")
