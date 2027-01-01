extends TestCase
## Step 689: the Forge is drawn as a "paper" page: your creature and one panel, without the worn slots,
## and pages opened from it keep that look.


func _menu() -> MenuScreen:
	var m := MenuScreen.new()
	tree.root.add_child(m)
	own(m)
	return m


func test_a_wide_row_takes_its_own_line() -> void:
	var m := _menu()
	m.open("t", func(): return [{"text": "Upgrade", "span": true}, {"text": "a"}, {"text": "b"}])
	m._list.columns = 2
	m._list.get_child(0).set_meta("span", true)
	eq(m._list.lines(), [[0], [1, 2]])
	eq(m._list.step(1, -1), 0, "up from the tiles reaches it")


func test_pages_opened_from_a_dressed_page_keep_its_look() -> void:
	var m := _menu()
	m.open("Forge", func(): return [{"text": "row"}])
	m.dress(GameMenus.PAPER_FORGE)
	m.push("Inside", func(): return [{"text": "row"}])
	m.push("Deeper", func(): return [{"text": "row"}])
	eq(m._stack[-1].get("paper"), 1)
	eq(m._stack[-1].get("slots"), false)
	m.close()
	m.open("Other", func(): return [{"text": "row"}])
	check(not m._stack[-1].has("paper"), "the next menu is its own")
