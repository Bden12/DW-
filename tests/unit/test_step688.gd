extends TestCase
## Step 688: the Bag pages ("paper"): two columns of rows with four-way movement past headers, your creature
## and its gear slots beside them, and the whole card one press away.


func _menu() -> MenuScreen:
	var m := MenuScreen.new()
	tree.root.add_child(m)
	own(m)
	return m


## Entries: header, three rows, header, two rows.
func _rows() -> Array:
	return [GameMenus.header_row("Longblade", 3, "slash"), {"text": "a"}, {"text": "b"}, {"text": "c"},
		GameMenus.header_row("Lance", 2, "slash"), {"text": "d"}, {"text": "e"}]


func _paper_list(m: MenuScreen) -> void:
	m.open("Bag", _rows)
	m._list.columns = 2
	m._list.wire()


func test_lines_break_at_headers() -> void:
	var m := _menu()
	_paper_list(m)
	eq(m._list.lines(), [[0], [1, 2], [3], [4], [5, 6]])


func test_up_and_down_go_by_line() -> void:
	var m := _menu()
	_paper_list(m)
	eq(m._list.step(2, 1), 3, "below the right column: the nearest there is")
	eq(m._list.step(3, 1), 5, "over the header")
	eq(m._list.step(6, -9), 2, "the top, same column")
	m._list.get_child(1).grab_focus()
	m._move_focus(2)
	eq(m._focused_index(), 5, "held arrows move by line")


func test_left_and_right_stay_in_the_line() -> void:
	var m := _menu()
	_paper_list(m)
	var a: Control = m._list.get_child(1)
	eq(a.get_node(a.get_focus_neighbor(SIDE_RIGHT)), m._list.get_child(2))
	eq(a.get_node(a.get_focus_neighbor(SIDE_LEFT)), a, "the edge stays put")


func test_one_column_is_the_old_list() -> void:
	var m := _menu()
	m.open("Menu", _rows)
	eq(m._list.columns, 1)
	eq(m._list.lines().size(), 7)
	check(not m._slots.visible and m._card.visible, "other pages keep the card and no slots")
