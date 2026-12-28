extends TestCase
## The Compendium's search (step 554): typing finds pages by title, row and line; Enter lands on the page; nothing you
## haven't met is found; the menu's own letters are typed, not obeyed, while the search is open.


func _book(p: PlayerProgress = null) -> MenuScreen:
	PlayerInput.ensure(0)
	var m := MenuScreen.new()
	TestCase.tree.root.add_child(m)
	m.pauses_tree = false
	Compendium.open_alone(m, p if p != null else Compendium.sample_progress())
	return m


func _key(m: MenuScreen, code: Key, unicode: int = 0) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.unicode = unicode
	ev.pressed = true
	m._input(ev)


func _type(m: MenuScreen, text: String) -> void:
	for ch in text:
		_key(m, OS.find_keycode_from_string(ch.to_upper()), ch.unicode_at(0))


func _titles(m: MenuScreen) -> Array:
	return m._entries.map(func(e): return String(e.text))


func test_typing_finds_a_page_and_enter_opens_it() -> void:
	var m := _book()
	_key(m, KEY_F, "f".unicode_at(0))
	eq(m._stack[-1].title, "Search", "F opens the search from the front page")
	eq(_titles(m).slice(1), CompendiumGuide.WORDS.map(func(w): return w[0]), "which lists the glossary first")
	_type(m, "poison")
	eq(m._entries[0].text, "poison_", "what you typed is on the top row")
	eq(m._entries[1].text, "Poison", "the page of that name is the first result")
	eq(m._focused_index(), 1, "with the cursor on it")
	m._entries[1].action.call()
	eq(m._stack[-1].title, CompendiumText.section("status").title, "it opens the section")
	eq(m._entries[m._focused_index()].text, "Poison", "on that page")
	_key(m, KEY_F, "f".unicode_at(0))
	eq(m._stack[-1].title, "Search", "F works inside a section too")
	m.close()
	m.free()


func test_the_menus_letters_are_typed() -> void:
	var m := _book()
	_key(m, KEY_F, "f".unicode_at(0))
	var letters := "iqefxpco"   # close, read, favourite, lock, perks, chips, sort
	_type(m, letters)
	check(m.is_open(), "the menu key does not close it")
	eq(m._entries[0].text, letters + "_", "every one of them was typed")
	_key(m, KEY_BACKSPACE)
	eq(m._entries[0].text, letters.left(-1) + "_", "Backspace takes one back")
	check(m._entries.size() == 1 and String(m._entries[0].desc).contains("No page"), "nothing found says so")
	_key(m, KEY_DELETE)
	eq(m._entries[0].text, "Type to search", "Delete clears it")
	m.close()
	m.free()


## The pause menu's own first page must not get the search key: F there is another page's business.
func test_the_search_key_belongs_to_the_book() -> void:
	var m := MenuScreen.new()
	TestCase.tree.root.add_child(m)
	m.pauses_tree = false
	m.open("Menu", func(): return [{"text": "Row", "desc": "A row."}])
	Compendium.push(m, Compendium.sample_progress())
	check(m._stack[-1].has("find") and not m._stack[0].has("find"), "only the Compendium's page has it")
	m.back()
	_key(m, KEY_F, "f".unicode_at(0))
	eq(m._stack.size(), 1, "F does nothing on the menu under it")
	m.close()
	m.free()


func test_results_name_rows_lines_and_several_words() -> void:
	var c := Compendium.context(Compendium.sample_progress())
	var perk := WeaponPerks.display_name(WeaponPerks.mastery("Greatblade")[0])
	var found := CompendiumSearch.results(c, perk)
	check("Slash perks" in found.map(func(e): return e.text), "a perk is found on its type's page")
	var page: Dictionary = found.filter(func(e): return e.text == "Slash perks")[0]
	check(String(page.desc).begins_with(CompendiumBB.h("Found here")), "with the row it is on quoted first")
	check(CompendiumSearch.results(c, "respec stone").size() > 0, "two words on one line")
	check(CompendiumSearch.results(c, "[b]").is_empty(), "markup is not text")
	check(CompendiumSearch.results(c, "a").size() <= CompendiumSearch.MAX_ROWS, "the list stays short")


func test_the_search_keeps_secrets() -> void:
	var p := Compendium.sample_progress()
	var titles := func() -> Array: return CompendiumSearch.results(Compendium.context(p), "Gristlehop").map(func(e): return e.text)
	check(not "Gristlehop" in titles.call(), "an unmet enemy has no page to find")
	Records.mark_met(p, "Gristlehop")
	check("Gristlehop" in titles.call(), "a met one does")


func test_letters_on_a_pad() -> void:
	var m := _book()
	CompendiumSearch.open(_ctx_of(m))
	m._entries[0].on_step.call(1)
	m.refresh()
	eq(m._entries[0].text, "Letter A", "right goes to A")
	for e in m._entries.slice(1):
		check(String(e.text).to_upper().begins_with("A"), "%s is under A" % e.text)
	m._entries[0].on_step.call(-1)
	m.refresh()
	eq(m._entries[0].text, "Type to search", "left goes back to the glossary")
	m._entries[0].on_step.call(-1)
	m.refresh()
	eq(m._entries[0].text, "Letter Z", "and round to Z")
	m.close()
	m.free()


func _ctx_of(m: MenuScreen) -> Dictionary:
	var c := Compendium.context(Compendium.sample_progress())
	c["menu"] = m
	return c


func test_a_table_row_is_one_line() -> void:
	var lines := CompendiumSearch.plain_lines("Before.\n\n" + CompendiumBB.table(["A", "B"], [["one", "two\nthree"], ["four", "five"]]) + "After.")
	eq(lines, ["Before.", "one  ·  two, three", "four  ·  five", "After."], "headers left out, a cell's lines joined")


func test_a_closed_book_is_let_go() -> void:
	var p := Compendium.sample_progress()
	for k in CompendiumPages.all_kinds():
		Records.mark_met(p, k)   # enemy pages hold the menu's context in their action
	var gone: WeakRef = weakref(p)
	var m := _book(p)
	_key(m, KEY_F, "f".unicode_at(0))
	_type(m, "poison")
	m.close()
	m.free()
	p = null
	check(gone.get_ref() == null, "nothing holds the save after the book closes")
