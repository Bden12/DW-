extends TestCase
## Step 451 (GDD 20): the dark hides enemies until only their eyes show, a pocket's sleepers are there from the start, and fire is light.


func _enemy(kind := "Gristlehop") -> Enemy:
	var e := SliceContent.make_enemy(kind)
	e.setup(kind, 10, Enums.Variant.NORMAL, 3)
	tree.root.add_child(e)
	return e


func _light() -> DeepLight:
	var l := DeepLight.new()
	tree.root.add_child(l)
	l.add_lamp(null, 9.0)
	return l


func test_the_dark_hides_and_light_shows() -> void:
	var e := _enemy()
	e._plate_tick()
	e._plate_hurt_ms = -100000
	check(DeepVeil.hides(e, -3.0), "out in the dark it is hidden")
	check(not DeepVeil.hides(e, 0.5), "in the light it is not")
	check(not DeepVeil.hides(e, -0.2), "nor on the edge, which still counts as lit")
	for s in [Enemy.State.WINDUP, Enemy.State.SPECIAL, Enemy.State.TRAVEL, Enemy.State.EMERGE, Enemy.State.DAZED]:
		e._state = s
		check(not DeepVeil.hides(e, -3.0), "state %d gives it away" % s)
	e._state = Enemy.State.MOVE
	e.hp -= 1.0
	e._plate_tick()
	check(not DeepVeil.hides(e, -3.0), "so does a blow")
	e._plate_hurt_ms = Time.get_ticks_msec() - int(Tuning.DEEP_VEIL.hurt * 1000.0) - 10
	check(DeepVeil.hides(e, -3.0), "for two seconds")
	e.free()


func test_bosses_are_never_hidden() -> void:
	for kind in ["Lode Warden", "Sluiceguard"]:
		var e := _enemy(kind)
		e._plate_hurt_ms = -100000
		check(not DeepVeil.hides(e, -9.0), "%s" % kind)
		e.free()


func test_a_hidden_enemy_keeps_only_its_eyes() -> void:
	var l := _light()
	var e := _enemy()
	e.global_position = Vector3(14, 0, 0)
	e._plate_tick()
	e._plate_hurt_ms = -100000
	var veil := DeepVeil.new()
	var out := veil.tick(0.016, [e], l)
	eq(out.size(), 1, "one to hide")
	near(out[0].w, 1.0, 0.001, "hidden from the first look: it does not fade as you watch")
	check(e.veiled, "no nameplate, no dot")
	eq(e.model._glints.size(), 2, "two eyes")
	check(e.model._glints[0].visible, "and they show")
	e.model._process(0.1)
	check(e.model.glows.all(func(m): return m.emission_energy_multiplier < 0.01), "nothing else on it glows, as it moves either")
	e.global_position = Vector3(3, 0, 0)
	for i in 20:
		out = veil.tick(0.016, [e], l)
	check(out.is_empty() and not e.veiled, "the light brings it out within a third of a second")
	near(e.model.veil, 0.0, 0.001)
	check(not e.model._glints[0].visible, "its glints go")
	e.global_position = Vector3(14, 0, 0)
	e._plate_hurt_ms = -100000
	veil.tick(0.016, [e], l)
	check(not e.veiled, "going back it fades")
	for i in 60:
		veil.tick(0.016, [e], l)
	check(e.veiled, "until it is gone again")
	check(veil.tick(1.0, [e], l, true).is_empty() and not e.veiled, "a held cave hides nothing")
	e.free()
	l.free()


func test_every_kind_down_there_has_eyes_to_show() -> void:
	for waves in DeepFights.OPENERS + DeepFights.MIDS + DeepFights.STANDS + DeepFights.LURKS:
		for w in waves:
			for q in w:
				var d := SliceContent.enemy_data(q.kind)
				var m := ModelLibrary.build(ModelLibrary.id_for(q.kind), d.color, d.element)
				check(not DarkEyes.build(m, Color.WHITE).is_empty(), "%s" % q.kind)
				m.free()


func test_fire_is_light_while_it_burns() -> void:
	DeepLight.fire(tree, Vector3.ZERO, 1.0, 2.0)      # nowhere near the Deep: nothing happens
	var l := _light()
	var at := Vector3(30, 0, 0)
	check(l.light_at(at) < 0.0, "dark there")
	DeepLight.fire(tree, at, 1.0, 2.0)
	near(l.light_at(at), 1.0 + Tuning.DEEP_FIRE_REACH, 0.01, "a little wider than the flames")
	l.burn(1.8)
	check(l.light_at(at) < 1.0, "it draws in as it dies")
	l.burn(0.3)
	check(l.light_at(at) < 0.0 and l.lamps.size() == 1, "and is gone")
	var on := Node3D.new()
	tree.root.add_child(on)
	on.global_position = at
	DeepLight.fire(tree, at, 1.0, 9.0, on)
	check(l.light_at(at) > 0.0, "lit while it burns")
	on.free()
	l.burn(0.01)
	eq(l.lamps.size(), 1, "put out early, its light goes with it")
	l.free()


func test_a_burning_field_lights() -> void:
	var l := _light()
	for kind in [Enums.Status.BURN, Enums.Status.CHILL]:
		var f := FieldEffect.place(tree.root, null, Vector3(40, 0, 0), kind, 2.0, 0.8, 5.0)
		f.advance(0.5, [])
		eq(l.lamps.size(), 1, "a warning is no fire")
		f.advance(0.5, [])
		eq(l.lamps.size(), 2 if kind == Enums.Status.BURN else 1, "status %d" % kind)
		f.free()
		l.burn(0.01)
	l.free()


func test_the_shader_holds_what_the_rules_do() -> void:
	var code := (load(DeepLight.SHADER) as Shader).code
	check(code.contains("lights[%d]" % DeepLight.MAX), "lights")
	check(code.contains("veils[%d]" % DeepLight.MAX_VEILS), "veils")


func test_sleepers_are_there_before_you() -> void:
	var s := DeepStop.new()
	s.size = Vector2.ONE * 12.0
	s.waves = DeepFights.lurk(0)
	s.open_at = func(p: Vector3) -> bool: return p.x > -2.0
	tree.root.add_child(s)
	s.settle(Vector3(0, 0, 30))
	var there := tree.get_nodes_in_group(s.group_name())
	eq(there.size(), 2, "both of them")
	for e: Enemy in there:
		check(e._dormant() and e.global_position.x > -2.0, "asleep, clear of the rock")
		check((-e.global_basis.z).dot((Vector3(0, 0, 30) - e.global_position).normalized()) > 0.6, "facing the road")
	s._spawn_wave(s.waves[0], 0)
	eq(tree.get_nodes_in_group(s.group_name()).size(), 2, "walking in brings no more")
	check(there.all(func(e): return not e._dormant()), "it wakes them")
	for e in there:
		e.free()
	s.free()
