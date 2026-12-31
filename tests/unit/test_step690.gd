extends TestCase
## Step 690: the pause menu, Mode Stone and quest log are paper pages; the pause menu's look stays its own,
## and a page can stand a person where your creature would.


func _menu() -> MenuScreen:
	var m := MenuScreen.new()
	tree.root.add_child(m)
	own(m)
	return m


func test_a_look_that_is_not_inherited_stays_on_its_page() -> void:
	var m := _menu()
	m.open("Menu", func(): return [{"text": "row"}])
	m.dress(GameMenus.PAPER_PAUSE, false)
	eq(m._stack[-1].get("paper"), 1)
	m.push("Options", func(): return [{"text": "row"}])
	check(not m._stack[-1].has("paper"), "the pages behind it keep their own look")
	m.back()
	eq(m._stack[-1].get("paper"), 1)


func test_the_quest_log_names_who_stands_there() -> void:
	eq(GameMenus.PAPER_QUESTS.who, &"keeper_shard")
	check(ModelLibrary.NPC_IDS.has(GameMenus.PAPER_QUESTS.who), "a person with a model")
