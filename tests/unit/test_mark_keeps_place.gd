extends TestCase
## Step 371 (playtest 4 M3): marking an item in the bag keeps your place. The cursor stays on the row you marked
## (the rows above never come and go), and "After marking: move down" steps to the next markable item, never a header.


func _w(family: String, rarity: Enums.Rarity) -> GearItem:
	return GearItem.of_weapon(SliceContent.weapon(family, Enums.Grade.ALPHA), rarity)


## Longblade group: the equipped one and a plain one; Lance group: a locked Epic first, then a plain Common.
func _setup() -> Array:
	var pc := PlayerController.new()
	pc.progress = PlayerProgress.new()
	var inv := pc.progress.inventory
	var worn := _w("Longblade", Enums.Rarity.RARE)
	var a := _w("Longblade", Enums.Rarity.COMMON)
	var locked := _w("Lance", Enums.Rarity.EPIC)
	locked.locked = true
	var d := _w("Lance", Enums.Rarity.COMMON)
	for g in [worn, a, locked, d]:
		inv.add_gear(g)
	pc.progress.equipment.weapon = worn
	var m := MenuScreen.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	GameMenus._marks.clear()
	GameMenus.mark_moves_down = false
	m.open("Mark to sell or dismantle", func(): return GameMenus._mark_page(m, pc))
	return [m, pc, a, locked, d]


func _done(m: MenuScreen, pc: PlayerController, sort: int) -> void:
	GameSettings.set_value("bag_sort", sort)
	GameMenus._marks.clear()
	GameMenus.mark_moves_down = false
	m.close()
	m.get_parent().remove_child(m)
	m.free()
	pc.free()


func _row_of(m: MenuScreen, g: GearItem) -> int:
	for i in m._entries.size():
		if String(m._entries[i].get("text", "")).ends_with(g.full_name()) and not m._entries[i].get("header", false):
			return i
	return -1


func _mark_at(m: MenuScreen, i: int) -> void:
	m._focus_later(m._list.get_child(i))
	m._run(m._entries[i].action)


func test_marking_keeps_the_selected_row() -> void:
	var sort: int = GameSettings.get_value("bag_sort")
	GameSettings.set_value("bag_sort", BagSort.Mode.TYPE)
	var s := _setup()
	var m: MenuScreen = s[0]
	var d: GearItem = s[4]
	var rows := m._entries.size()
	var n := _row_of(m, d)
	check(n > 0, "the plain Lance is on the page")
	_mark_at(m, n)
	eq(m._focused_index(), n, "the cursor stays on the row you marked")
	check(GameMenus._marks.is_marked(d) and String(m._entries[n].text).begins_with("[X]"), "that row is the marked item")
	eq(m._entries.size(), rows, "no row above appeared or vanished")
	_mark_at(m, n)
	eq(m._focused_index(), n, "unmarking keeps it too")
	check(not GameMenus._marks.is_marked(d), "unmarked")
	var unmark := m._entries.map(func(e): return e.text).find("Unmark all")
	check(unmark >= 0 and m._entries[unmark].disabled, "Unmark all is there, greyed out, with nothing marked")
	_done(m, s[1], sort)


func test_mark_and_move_down_skips_headers_and_blocked_rows() -> void:
	var sort: int = GameSettings.get_value("bag_sort")
	GameSettings.set_value("bag_sort", BagSort.Mode.TYPE)
	var s := _setup()
	var m: MenuScreen = s[0]
	var a: GearItem = s[2]
	var locked: GearItem = s[3]
	var d: GearItem = s[4]
	GameMenus.mark_moves_down = true
	var n := _row_of(m, a)
	check(n >= 0 and n + 1 < m._entries.size() and m._entries[n + 1].get("header", false), "a Lance header follows the last Longblade")
	check(_row_of(m, locked) < _row_of(m, d), "the locked Lance comes before the plain one")
	_mark_at(m, n)
	check(GameMenus._marks.is_marked(a), "marked")
	var to := m._focused_index()
	eq(to, _row_of(m, d), "the cursor lands on the next markable item")
	check(not m._entries[to].get("header", false), "never on a header")
	_mark_at(m, to)
	eq(m._focused_index(), to, "nothing markable below: it stays")
	check(GameMenus._marks.summary(s[1].progress).begins_with("2 marked"), "the running count")
	var unmark := m._entries.map(func(e): return e.text).find("Unmark all")
	_mark_at(m, unmark)
	check(GameMenus._marks.marked.is_empty(), "Unmark all clears every mark")
	eq(m._focused_index(), unmark, "and the cursor stays on it")
	_done(m, s[1], sort)
