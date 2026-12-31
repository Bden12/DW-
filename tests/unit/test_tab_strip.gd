extends TestCase
## Step 691: the shared tab strip.


func _pad(button: int) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button as JoyButton
	ev.pressed = true
	return ev


func _tab(shift: bool) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = KEY_TAB
	ev.shift_pressed = shift
	ev.pressed = true
	return ev


func test_picking_and_stepping() -> void:
	var s := TabStrip.new()
	var seen: Array = []
	s.picked.connect(func(i): seen.append(i))
	s.set_tabs(["One", "Two", "Three"], 1)
	eq(s.count(), 3)
	eq(s.current, 1)
	eq(s.names(), ["ONE", "TWO", "THREE"])
	s.step(1)
	s.step(1)
	s.step(-1)
	eq(seen, [2, 0, 2], "round the ends")
	s.pick(2)
	s.pick(7)
	s.select(0)
	eq(seen.size(), 3, "the open one, a missing one and select say nothing")
	s.free()


func test_the_keys() -> void:
	eq(TabStrip.step_of(_pad(JOY_BUTTON_LEFT_SHOULDER)), -1)
	eq(TabStrip.step_of(_pad(JOY_BUTTON_RIGHT_SHOULDER)), 1)
	eq(TabStrip.step_of(_tab(false)), 1)
	eq(TabStrip.step_of(_tab(true)), -1)
	eq(TabStrip.step_of(_pad(JOY_BUTTON_A)), 0)
