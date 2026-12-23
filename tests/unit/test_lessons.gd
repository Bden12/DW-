extends TestCase
## Step 469: Pell, the lessons and the two taught fights (PLAN-first-ten row T3).


func test_taught_hops_leave_saltmeres_alone() -> void:
	var h := TaughtHop.make()
	var wild: Dictionary = EnemyProfiles.of("Gristlehop")
	check(float(h.profile.windup) >= 0.7 and is_equal_approx(float(wild.windup), 0.35), "slower bites here, not in Saltmere")
	eq((wild.string as Array).size(), 2, "the field's still bite twice")
	eq(h.level, 1, "level 1")
	h.free()


func test_held_until_its_lessons_are_done() -> void:
	var h := TaughtHop.make()
	for i in 40:
		h.receive({"damage": 50, "crit": false, "blocked": false})
	check(not h.is_dead() and h.hp > 0.0, "it can't be beaten while it teaches")
	h.held = false
	for i in 40:
		if not h.is_dead():
			h.receive({"damage": 50, "crit": false, "blocked": false})
	check(h.is_dead(), "and then it can")
	h.free()


func test_no_floor_under_you_by_default() -> void:
	var p := PlayerController.new()
	eq(p.hp_floor(), 0.0, "only the opening's first fight sets one")
	p.free()


func test_cards_name_real_buttons() -> void:
	PlayerInput.short_name("attack", "key")   # loads the bindings
	for id in Lessons.TEXT:
		var words := ""
		for part in LessonCard.split(Lessons.TEXT[id]):
			if part[1]:
				check(part[0] == "move" or part[0] in PlayerInput.ACTIONS, "%s: [%s] is an action" % [id, part[0]])
				for pad in [false, true]:
					var names := LessonCard.caps(part[0], pad)
					check(not names.is_empty() and not "-" in names and not "?" in names, "%s has a name (%s)" % [part[0], names])
			else:
				words += part[0]
		check(words.length() <= 60, "%s is one short line" % id)
	eq(LessonCard.split("Hold [block] to guard."), [["Hold", false], ["block", true], ["to guard.", false]], "words and buttons in order")


func test_pells_lines_fit_the_screen() -> void:
	for id in Lessons.SAY:
		check((Lessons.SAY[id] as String).length() <= 110, "%s fits on one line" % id)


func test_walking_feet_do_not_slide() -> void:
	var m := PersonModel.make(&"pell")
	m.settle()
	m._walk_in = 1.0
	m._walk_vel = Vector3(0, 0, -Pell.SPEED)
	var at := 0.0
	var worst := 0.0
	var last := {}
	for i in 120:
		var dt := 1.0 / 60.0
		at -= Pell.SPEED * dt
		m._walk_feet(dt)
		for f in 2:
			var foot: Array = m._feet[f]
			var z: float = foot[0].z + at   # where it is on the ground
			if foot[2] >= 1.0:
				if last.has(f):
					worst = maxf(worst, absf(z - last[f]))
				last[f] = z
			else:
				last.erase(f)
	check(worst < 0.012, "a planted foot stays put (%.1f mm a frame at worst)" % (worst * 1000.0))
	m.free()
