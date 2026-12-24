extends TestCase
## Step 99 (playtest H3): every kind of damage the player deals puts a floating number up, and the
## numbers are the big, outlined, always-visible kind.

func _root() -> Node3D:
	var r := Node3D.new()
	Engine.get_main_loop().root.add_child(r)
	return r


func _labels(root: Node3D) -> int:
	var n := 0
	for c in root.get_children():
		if c is Label3D and (c as Label3D).text.strip_edges() != "":
			n += 1
	return n


func _target(root: Node3D, hp := 500.0) -> Combatant:
	var c := Combatant.new()
	c.team = 1
	c.max_hp = hp
	c.hp = hp
	root.add_child(c)
	return c


func _clear() -> void:
	DamageNumbers._live.clear()


func test_every_source_shows_a_number() -> void:
	GameSettings.ensure_loaded()
	_clear()
	var root := _root()
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	root.add_child(pc)
	# Swings, shots, wind waves, quake rings, split shots, echoes, finisher waves and the Lance all
	# end in weapon_strike (or spell_strike for spells); a status tick and a field effect arrive as dot / hazard results.
	var cases := {
		"weapon strike": func(t): pc.weapon_strike(t, 1.0),
		"strong strike (wave, quake, lance)": func(t): pc.weapon_strike(t, 2.0, false),
		"burn tick": func(t): t.receive({"damage": 3, "crit": false, "blocked": false, "dot": true}),
		"field effect": func(t): t.receive({"damage": 9, "crit": false, "blocked": false, "hazard": true}, pc),
		"crit": func(t): t.receive({"damage": 40, "crit": true, "blocked": false}, pc),
		"blocked": func(t): t.receive({"damage": 4, "crit": false, "blocked": true}, pc),
		"shared (echo)": func(t): t.receive({"damage": 6, "crit": false, "blocked": false, "shared": true}, pc),
	}
	for name in cases:
		var t := _target(root)
		var before := _labels(root)
		cases[name].call(t)
		check(_labels(root) > before, "%s puts up a number" % name)
		_clear()
	root.queue_free()


func test_boss_parts_and_siege_heart_show_numbers() -> void:
	GameSettings.ensure_loaded()
	_clear()
	var root := _root()
	var h := RotHeart.new()
	h.setup(Vector3.ZERO, 3, Enums.Mode.NORMAL, 5)
	root.add_child(h)
	h.stage = RotHeart.Stage.GUARDED
	var before := _labels(root)
	h.receive({"damage": 20, "crit": false, "blocked": false}, null)
	check(_labels(root) > before, "the Rotbloom Heart shows a number")
	var sac := RotSac.new()
	sac.setup(h, 100.0, 3)
	root.add_child(sac)
	before = _labels(root)
	sac.receive({"damage": 5, "crit": false, "blocked": false}, null)
	check(_labels(root) > before, "a sac shows a number")
	_clear()
	root.queue_free()


func test_fast_flame_ticks_merge() -> void:
	GameSettings.ensure_loaded()
	_clear()
	var root := _root()
	var t := _target(root)
	for i in 5:
		t.receive({"damage": 2, "crit": false, "blocked": false, "dot": true})
	eq(_labels(root), 1, "five quick ticks are one rising number")
	_clear()
	root.queue_free()


func test_readable_label() -> void:
	GameSettings.ensure_loaded()
	_clear()
	var root := _root()
	var t := _target(root)
	t.receive({"damage": 12, "crit": true, "blocked": false})
	var l: Label3D = null
	for c in root.get_children():
		if c is Label3D:
			l = c
	check(l != null, "a crit number exists")
	if l:
		check(l.no_depth_test, "no depth test")
		check(l.outline_size >= 16, "strong outline")
		check(l.text.ends_with("!"), "crit carries a bang")
		check(l.font_size >= 90, "crit is big")
		check(l.get_child_count() > 0, "crit has a burst shape behind it")
	_clear()
	root.queue_free()


## Step 518: the rim is drawn under the number. Alpha-cut text with no depth test drew it on top for about half of them,
## so those numbers were solid black.
func test_rim_is_under_the_number() -> void:
	GameSettings.ensure_loaded()
	for kind in DamageNumbers.Kind.values():
		var root := _root()
		var t := _target(root)
		var l := DamageNumbers._spawn(t, kind, null)
		check(l.outline_render_priority >= 0 and l.outline_render_priority < l.render_priority,
			"kind %d: the rim (%d) is drawn before the number (%d)" % [kind, l.outline_render_priority, l.render_priority])
		check(l.no_depth_test and l.alpha_cut == Label3D.ALPHA_CUT_DISABLED, "kind %d: not alpha-cut" % kind)
		root.queue_free()
	_clear()
