extends SceneTree
## Plays the opening (step 455, PLAN-first-ten T2) as a new game does, with the real controls, and checks how it ends.
##   walk   the lines, the fall, up out of the crater, Pell, both fights with every lesson done by hand, the road, camp
##          (headless; exit 1 on any failure)
##   pad    the walk again, with the armor and the Compendium done on a pad
##   skip   the same new game, skipped from the pause menu's row
##   again  a computer that has seen it: a button moves the beats on, the menu button skips from the story lines
##   film   the walk again with a PNG of Pell and each lesson, into the folder given (through render.sh)
##   shots  a PNG of each moment into the folder given: tools/sh/render.sh opening_bot shots <dir>
## Its save and settings are scratch files: the player's own are never touched.

const SAVE := "user://opening_bot.save"
const SETTINGS := "user://opening_bot.cfg"
const LOG := "user://opening_bot.log"
const SHOTS := [["lines", 0, 6.4], ["fall_a", 1, 0.9], ["fall_b", 1, 1.8], ["fall_c", 1, 2.45], ["land", 2, 0.45], ["rise", 2, 1.2], ["settle", 2, 2.2], ["walk", 3, 1.5]]   # name, beat, s into it

var arena: Node
var mode := "walk"
var out := ""
var t := 0.0
var frames := 0
var fails := 0
var way: Array[Vector3] = []
var in_control := -1.0
var fell := false
var shot := 0
var _stuck := 0.0
var _to := Vector3.INF
var _part := -1
var _lesson := ""
var _tap := 0.0
var _jumps := 0
var _jumped := Vector3.INF
var _side := 1.0
var _side_t := 0.0
var lessons_done := {}
var lowest := INF
var fell_in_two := false
var filmed: Array[String] = []
var _last := Vector3.ZERO
var _wait := 0.0
var _dress_step := -1
var _boxes: Array[String] = []
var _was_page := 0
var _left_early := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		mode = args[0]
	if args.size() > 1:
		out = args[1]
	FirstTenLog.path = LOG
	SaveService.erase(SAVE)   # and its backup (step 486), or the arena takes it for a damaged save and won't write
	for f in [SETTINGS, LOG]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	GameSettings.ensure_loaded()
	GameSettings.path = SETTINGS
	GameSettings.values["opening_seen"] = mode == "again"
	IntroSequence.pending = true
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = SAVE
	root.add_child(arena)


func ok(cond: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if cond else "FAIL", what])
	fails += 0 if cond else 1


func _process(delta: float) -> bool:
	frames += 1
	if frames < 3:
		return false
	t += delta
	var p: PlayerController = arena.player
	if frames == 3:
		ok(arena.in_dell() and arena.field is FirstlightDell, "a new game starts in the dell")
		ok(not p.visible and not arena.hud.visible, "nothing shows before the star lands")
		ok(not arena.autosave() and not FileAccess.file_exists(SAVE), "nothing is saved there")
	if mode == "again" and frames == 10:
		ok(arena.opening._skip_hint != null and arena.opening._skip_hint.text.begins_with(Opening.button("menu")), "the lines offer to skip, by the button's name")
		_press("menu")
	if mode == "walk" and frames == 10:
		ok(arena.opening._skip_hint == null, "a first game doesn't offer it there")
	if mode == "shots":
		if shot < SHOTS.size() and arena.opening.beat == SHOTS[shot][1] and arena.opening._t >= SHOTS[shot][2]:
			root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, SHOTS[shot][0]])
			print("shot %s at %.2f s, beat %d" % [SHOTS[shot][0], t, arena.opening.beat])
			shot += 1
		return shot >= SHOTS.size()
	if not arena.in_dell():
		return _arrived(p)
	if t > 260.0:
		ok(false, "the camp is reached (stuck at %s, part %d, lesson %s, done %s)" % [p.global_position, arena.opening.lessons.part, arena.opening.lessons._now, arena.opening.lessons.results])
		quit(1)
		return true
	if arena.opening.beat != Opening.Beat.WALK:
		return false
	if in_control < 0.0:
		in_control = t
		ok(t < 25.0, "you have control after %.1f s without pressing anything" % t)
		ok(p.is_physics_processing() and arena.hud.visible and arena.rig.is_processing(), "controls, HUD and camera are back")
		way = arena.field.nav_path(arena.field.star_at, arena.field.exit_at)
		if mode == "skip":
			arena._on_menu_requested(p)
			var texts: Array = GameMenus._bag_root(arena.menu, p, arena).map(func(e): return e.text)
			ok(arena.menu.is_open() and "Skip the opening" in texts, "the pause menu offers to skip it")
			arena.opening.skip()
			return false
	if not fell and p.is_on_floor():   # a knock-out loses nothing and wakes you at the star
		fell = true
		p.hp = 0.0
		arena._on_player_died(p)
		return false
	if arena._respawning:
		return false
	_play(p, delta)
	return false


## Down the road with Pell: talks, fights and learns the way the cards say.
func _play(p: PlayerController, delta: float) -> void:
	var l: Lessons = arena.opening.lessons
	lessons_done = l.results
	if l.part != _part:
		_part = l.part
		print("%.1f s: %s at %s" % [t, Lessons.Part.keys()[_part], p.global_position.snapped(Vector3.ONE * 0.1)])
	if l._now != _lesson:
		print("%.1f s:   lesson '%s' -> '%s'  hp %d" % [t, _lesson, l._now, p.hp])
		_lesson = l._now
	if mode == "film":
		_film(p, l)
	if mode == "walk" and not fell_in_two and l._now == "charge":   # knocked out half-way through the second fight
		fell_in_two = true
		_let_go()
		p.hp = 0.0
		arena._on_player_died(p)
		way.clear()
		ok(l.part == Lessons.Part.LEAD and l._alive().is_empty(), "a fall in the second fight clears it")
		ok(l.results.get("red", false), "and what was learnt stays learnt")
		return
	match l.part:
		Lessons.Part.CLIMB:
			_goto(p, l.pell.global_position, delta)
		Lessons.Part.MEET:
			if l.pell.in_range(p):
				ok(l.pell.prompt() == "talk to Pell", "Pell can be talked to")
				l.pell.interact(p)
				ok(l.part == Lessons.Part.LEAD, "and leads the way")
			else:
				_goto(p, l.pell.global_position, delta)
		Lessons.Part.LEAD:
			_goto(p, l.clearing(), delta)
		Lessons.Part.ONE, Lessons.Part.TWO:
			_brawl(p, l, delta)
		Lessons.Part.ARMOR:
			_dress(p, l.armor, delta)
		Lessons.Part.ROAD:
			_goto(p, arena.field.exit_at, delta)
		_:
			_let_go()


## The first armor, by following what the boxes and the pointer say, with real key or pad presses.
func _dress(p: PlayerController, a: FirstArmor, delta: float) -> void:
	_wait -= delta
	if a.step != _dress_step:
		_dress_step = a.step
		print("%.1f s:   armor %s, boxes %s" % [t, FirstArmor.Step.keys()[a.step], a.shown])
	var left := a.drops.filter(func(d): return is_instance_valid(d) and not d._collected)
	if a.step == FirstArmor.Step.DROPS and not left.is_empty():
		_goto(p, left[0].global_position, delta)
		return
	_let_go()
	if _wait > 0.0 or (a.step == FirstArmor.Step.DROPS and a.box == null):   # Pell is still talking
		return
	_wait = 0.25
	var m: MenuScreen = arena.menu
	if a.box != null:
		var id: String = a.shown[-1]
		if not id in _boxes:
			_boxes.append(id)
			ok(paused, "box '%s' stops the game" % id)
			_was_page = m._stack.size()
			_wait = 0.7
			if mode == "film":
				_snap("t5_box_" + id)
		else:
			_key("ui_accept")
			ok(a.box == null, "and one press closes it")
			ok(m._stack.size() == _was_page, "the menu under it heard nothing")
	elif not m.is_open():
		if a.step == FirstArmor.Step.WEAR and not _left_early and a.shown.has("gear"):
			_left_early = true
			ok(l_card().contains("menu"), "leaving early: the card says how to get back")
		_key("menu")
		ok(m.is_open(), "the menu opens")
	elif not _left_early and a.step == FirstArmor.Step.WEAR and a.shown.has("gear"):
		_key("menu")   # leaves once before it's done
		_wait = 0.6
	else:
		var to: Dictionary = m.pointer.call(m._entries) if m.pointer.is_valid() else {}
		if to.is_empty():
			ok(a.step == FirstArmor.Step.DONE and m._focused_index() == 0, "done, on the first of the New players pages")
			_key("menu")
			ok(not m.is_open() and not paused, "and the game goes on")
			return
		var marked := m._list.get_children().filter(func(c): return c.has_node("Pointed"))
		if to.row < 0:
			ok(marked.is_empty() and m._status.text.contains("back"), "it says to go back")
			_key("ui_cancel")
			return
		ok(marked.size() == 1 and marked[0].get_index() == to.row, "the arrow is on '%s'" % m._entries[to.row].text)
		if mode == "film":
			_snap("t5_row_%d_%d" % [m._stack.size(), to.row])
		for i in 12:
			if m._focused_index() == to.row:
				break
			_key("ui_down" if m._focused_index() < to.row else "ui_up")
		ok(m._focused_index() == to.row, "the cursor gets there")
		_key("ui_accept")


func l_card() -> String:
	return arena.opening.lessons.card._text


func _snap(id: String) -> void:
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, id])


## A real press and release of an action's button on the device this run holds.
func _key(act: String) -> void:
	var pads := {"ui_accept": JOY_BUTTON_A, "ui_cancel": JOY_BUTTON_B, "ui_down": JOY_BUTTON_DPAD_DOWN, "ui_up": JOY_BUTTON_DPAD_UP, "menu": JOY_BUTTON_START}
	var keys := {"ui_accept": KEY_ENTER, "ui_cancel": KEY_ESCAPE, "ui_down": KEY_DOWN, "ui_up": KEY_UP, "menu": KEY_I}
	for down in [true, false]:
		var e: InputEvent
		if mode == "pad":
			e = InputEventJoypadButton.new()
			e.button_index = pads[act]
		else:
			e = InputEventKey.new()
			e.keycode = keys[act]
			e.physical_keycode = keys[act]
		e.pressed = down
		if act == "menu" and not arena.menu.is_open() and down:
			arena._on_menu_requested(arena.player)   # the player reads this one by polling
			continue
		root.push_input(e)


## A picture the first time each moment comes up.
func _film(p: PlayerController, l: Lessons) -> void:
	var id := ""
	if l.part == Lessons.Part.MEET and p.global_position.distance_to(l.pell.global_position) < 5.0:
		id = "meet"
	elif l.part == Lessons.Part.LEAD and l._t > 1.3:
		id = "lead"
	elif l._now in ["strike", "guard", "red", "charge"] and l._lesson_t > (0.9 if l._now == "red" else 0.5):
		id = l._now
	elif l.part == Lessons.Part.ROAD and p.global_position.distance_to(arena.field.exit_at) < 9.0:
		id = "road"
	if id != "" and not id in filmed:
		filmed.append(id)
		root.get_viewport().get_texture().get_image().save_png("%s/t3_%s.png" % [out, id])


func _brawl(p: PlayerController, l: Lessons, delta: float) -> void:
	_tap += delta
	var near: TaughtHop = null
	for h in l._alive():
		if near == null or h.global_position.distance_to(p.global_position) < near.global_position.distance_to(p.global_position):
			near = h
	if near == null:
		_let_go()
		return
	lowest = minf(lowest, p.hp)
	var to := near.global_position - p.global_position
	to.y = 0.0
	# Red on the ground: out of it, whatever else is going on.
	for n in arena.field.get_children():
		if n is AttackTelegraph and not n.is_queued_for_deletion():
			var off: Vector3 = p.global_position - n.global_position
			off.y = 0.0
			if off.length() < n.radius + 0.9:
				_hold("block", false)
				_hold("attack", false)
				_steer(off if off.length() > 0.1 else Vector3(1, 0, 0))
				return
	_hold("block", l._now == "guard")
	match l._now:
		"guard", "red", "":
			_hold("attack", false)
			_steer(Vector3.ZERO)
		"heal":
			_steer(Vector3.ZERO)
			_hold("disk", fmod(_tap, 0.5) < 0.2)
		"charge":
			_steer(to if to.length() > 1.6 else Vector3.ZERO)
			if p._hold >= p.charge_needed() and to.length() < 2.0:
				_hold("attack", false)
				_tap = 0.0
			else:
				_hold("attack", _tap > 0.3)
		_:
			_steer(to if to.length() > 1.5 else Vector3.ZERO)
			_hold("attack", to.length() < 2.4 and fmod(_tap, 0.3) < 0.1)


func _steer(v: Vector3) -> void:
	for d in [["left", -v.x], ["right", v.x], ["up", -v.z], ["down", v.z]]:
		_hold(d[0], d[1] > 0.35 * v.length() and v.length() > 0.05)


func _let_go() -> void:
	for a in ["left", "right", "up", "down", "jump", "attack", "block", "disk"]:
		_hold(a, false)


func _goto(p: PlayerController, to: Vector3, delta: float) -> void:
	_hold("attack", false)
	_hold("block", false)
	if way.is_empty() or _to.distance_to(to) > 1.0:
		_to = to
		way = arena.field.nav_path(p.global_position, to)
		way.append(to)
	_walk(p, delta)


func _walk(p: PlayerController, delta: float) -> void:
	while way.size() > 1 and Vector2(way[0].x - p.global_position.x, way[0].z - p.global_position.z).length() < 1.2:
		way.remove_at(0)
	var to := way[0] - p.global_position
	if _side_t > 0.0:   # a jump didn't help: round the corner, then a fresh route
		_side_t -= delta
		_steer(Vector3(-to.z, 0, to.x) * _side)
		if _side_t <= 0.0:
			way.clear()
		return
	for d in [["left", -to.x], ["right", to.x], ["up", -to.z], ["down", to.z]]:
		_hold(d[0], d[1] > 0.4)
	# No headway for 0.6 s: a ledge. Jump it, as the hint says.
	_stuck += delta
	if p.global_position.distance_to(_last) > 1.0:
		_last = p.global_position
		_stuck = 0.0
	_hold("jump", _stuck > 0.6)
	if _stuck > 1.1:
		_stuck = 0.0
		_jumps = _jumps + 1 if p.global_position.distance_to(_jumped) < 1.0 else 1
		_jumped = p.global_position
		if _jumps >= 2:
			_jumps = 0
			_side = -_side
			_side_t = 0.9
		print("jumped at %s, next %s" % [p.global_position.snapped(Vector3.ONE * 0.1), way[0].snapped(Vector3.ONE * 0.1)])


func _press(act: String) -> void:
	for e in InputMap.action_get_events(PlayerInput.action(0, act)):
		if e is InputEventKey:
			var k: InputEventKey = e.duplicate()
			k.pressed = true
			root.push_input(k)
			return
	ok(false, "%s has a key" % act)


func _hold(act: String, on: bool) -> void:
	var a := PlayerInput.action(0, act)
	if on and not Input.is_action_pressed(a):
		Input.action_press(a)
	elif not on and Input.is_action_pressed(a):
		Input.action_release(a)


## The watch test's notes (step 488), read back from the file: the camp is on it, then a trip out and a look at the pages.
func _notes() -> void:
	var n: FirstTenLog = arena.get_children().filter(func(c): return c is FirstTenLog)[0]
	n.look()
	arena.menu.open("New players", func(): return CompendiumPages.start_entries({}))
	n.look()
	n.look()
	arena.menu.close()
	n.look()
	ok(n.book == 1, "the pages opened alone are noted once (%d)" % n.book)
	var was: StringName = arena.region
	arena.region = &"saltmere_flats"
	n.look()
	arena.region = was
	var text := FileAccess.get_file_as_string(LOG)
	ok("In camp" in text and "Through the portal" in text and text.count("=== New game") == 1, "the notes are in the file")
	if mode in ["walk", "pad"]:
		ok(n.checks().slice(1).all(func(c): return c[1]), "every check a file can answer passes (%s)" % [n.checks()])
	elif mode in ["skip", "again"]:
		ok("OPENING SKIPPED" in text and not n.checks()[1][1], "a skipped opening says so")
	print(text)


func _arrived(p: PlayerController) -> bool:
	_let_go()
	if mode in ["walk", "pad"]:
		ok(_boxes == ["armor", "gear", "reading", "book"], "four boxes, in order (%s)" % [_boxes])
		ok(arena.progress.inventory.gear.filter(func(g): return not g.is_weapon()).size() == 2, "one core and one board, not two of each")
		ok(not arena.menu.pointer.is_valid() and not paused, "nothing left pointing or paused")
		for id in ["move", "jump", "strike", "guard", "red", "charge"]:
			ok(lessons_done.get(id, false), "learnt by doing: %s" % id)
		print("lowest health %d, parry %s" % [lowest, lessons_done.get("parry", "-")])
		ok(p.floor_hp == 0.0, "no floor under your health any more")
	ok(arena.region == &"" and arena.zone == "camp" and arena.camp.is_inside_tree(), "you are in camp (%.1f s in)" % t)
	ok(arena.field == null and p.global_position.distance_to(arena.CAMP_SPAWN) < 1.5, "at the camp's usual spot, the dell gone")
	var eq: Equipment = arena.progress.equipment
	ok(eq.core != null and eq.board != null, "wearing a core and a board")
	ok(p.max_hp >= p.form.stats_at(1).hp + 20.0 and is_equal_approx(p.hp, p.max_hp), "their stats count, at full health (%.0f)" % p.max_hp)
	ok(arena.progress.quests_done.has(&"first_camp"), "reaching the camp is remembered")
	ok(arena._sun.rotation_degrees.is_equal_approx(WorldLook.SUN_ANGLE), "the approved daylight is back")
	ok(GameSettings.get_value("opening_seen"), "the next new game may skip it")
	ok(FileAccess.file_exists(SAVE), "the first save is written")
	var back := SaveService.load_progress(SAVE)
	ok(back != null and back.equipment.core != null and back.equipment.board != null, "the save keeps the armor")
	ok(p.is_physics_processing() and p.visible and arena.hud.visible, "you can play on")
	_notes()
	print("opening %s: %d failed" % [mode, fails])
	quit(1 if fails > 0 else 0)
	return true
