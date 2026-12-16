extends TestCase
## Step 94: menu hold-to-repeat that speeds up, page jumps, tick rate limit.


func test_no_repeat_before_first_delay() -> void:
	var m := MenuScroll.new()
	eq(m.update(0.0, 1), 0)
	eq(m.update(0.30, 1), 0)
	eq(m.update(0.04, 1), 0, "0.34 s is still before 0.35")


func test_repeats_then_speeds_up() -> void:
	var m := MenuScroll.new()
	m.update(0.0, 1)
	var steps := 0
	var t := 0.0
	while t < 1.0 - 0.0005:
		steps += m.update(0.005, 1)
		t += 0.005
	# first at 0.35, then every 0.08: 0.35, 0.43 ... 0.99 -> 9 steps
	eq(steps, 9, "steps by 1 s")
	var fast := 0
	t = 0.0
	while t < 0.4 - 0.0005:
		fast += m.update(0.005, 1)
		t += 0.005
	eq(fast, 9, "0.04 s gap after 1 s (1.07 ... 1.39)")


func test_release_and_direction_change_reset() -> void:
	var m := MenuScroll.new()
	m.update(0.0, 1)
	m.update(0.5, 1)
	eq(m.update(0.01, 0), 0)
	eq(m.update(0.0, -1), 0)
	eq(m.update(0.2, -1), 0, "restarted, still before the delay")
	eq(m.update(0.2, -1), -1, "up repeat is negative")


func test_page_target_clamps() -> void:
	eq(MenuScroll.page_target(2, 30, 8, 1), 10)
	eq(MenuScroll.page_target(2, 30, 8, -1), 0)
	eq(MenuScroll.page_target(28, 30, 8, 1), 29)
	eq(MenuScroll.page_target(0, 0, 8, 1), -1)
	eq(MenuScroll.page_rows(400.0, 50.0), 7)
	eq(MenuScroll.page_rows(10.0, 50.0), 1)


func test_tick_rate_limit() -> void:
	var m := MenuScroll.new()
	check(m.tick_ok(1000), "first plays")
	check(not m.tick_ok(1020), "too soon")
	check(m.tick_ok(1050), "after the gap")
