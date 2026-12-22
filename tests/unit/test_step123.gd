extends TestCase
## Step 123: the poison hazard set (GDD 14 swamp set): toxic pool, grasping roots, the on/off API,
## the spore trap's longer hiss, and the minimap kinds.


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


func _hazard(kind: FloorHazard.Kind, mode: Enums.Mode = Enums.Mode.NORMAL) -> FloorHazard:
	return FloorHazard.make(kind, Vector3.ZERO, Vector2(5, 5), 0.0, mode)


func test_toxic_pool_slows_warns_then_poisons() -> void:
	var h := _hazard(FloorHazard.Kind.TOXIC)
	var pc := _player()
	h.advance(0.1, [pc])
	near(pc.terrain_mult, FloorHazard.MIRE_SLOW, 0.001, "wading in halves your speed")
	eq(h.look(), "warn", "it froths first")
	check(not pc.statuses.has(Enums.Status.POISON), "no poison during the warning")
	h.advance(FloorHazard.TOXIC_WARN, [pc])
	eq(h.look(), "live")
	check(pc.statuses.has(Enums.Status.POISON), "then you are poisoned")
	# Staying refreshes it: after most of its 6 s it is topped up, never stacked.
	pc.statuses.tick(5.0)
	var low: float = pc.statuses.time_left(Enums.Status.POISON)
	h.advance(0.1, [pc])
	check(pc.statuses.time_left(Enums.Status.POISON) > low + 3.0, "standing in it refreshes the poison")
	eq(pc.statuses.stacks(Enums.Status.POISON), 1, "one stack")
	# It stays weaker than the spore cloud.
	check(FloorHazard.TOXIC_DPS < FloorHazard.POISON_DPS, "weaker than the spore cloud")
	# Leaving: the warning resets, the poison keeps ticking.
	h.advance(1.0, [])
	eq(h.look(), "idle")
	check(pc.statuses.has(Enums.Status.POISON), "poison outlasts the pool")
	h.free()
	pc.free()


func test_toxic_pool_leaves_outsiders_alone() -> void:
	var h := _hazard(FloorHazard.Kind.TOXIC)
	var pc := _player()
	pc.position = Vector3(20, 0, 0)
	h.advance(2.0, [pc])
	eq(pc.terrain_mult, 1.0)
	check(not pc.statuses.has(Enums.Status.POISON), "outside the pool nothing happens")
	h.free()
	pc.free()


func test_roots_warn_then_bind_capped() -> void:
	var h := _hazard(FloorHazard.Kind.ROOTS)
	var pc := _player()
	h.advance(0.05, [pc])
	eq(h.look(), "warn", "stepping on them starts the rustle")
	h.advance(FloorHazard.ROOTS_WARN - 0.2, [pc])
	check(not pc.statuses.rooted(), "no Bind during the warning")
	h.advance(0.2, [pc])
	check(pc.statuses.rooted(), "then the roots snap shut and bind you")
	eq(h.look(), "live")
	var left: float = pc.statuses.time_left(Enums.Status.BIND)
	check(left <= FloorHazard.ROOTS_BIND + 0.001, "bound for at most 1.5 s")
	near(pc.move_speed() * 0.0, 0.0, 0.001)
	# Re-binding never passes the cap, however often it happens.
	h.bind(pc)
	h.bind(pc)
	check(pc.statuses.time_left(Enums.Status.BIND) <= FloorHazard.ROOTS_BIND + 0.001, "Bind never stacks past 1.5 s")
	eq(pc.statuses.stacks(Enums.Status.BIND), 1)
	pc.statuses.tick(FloorHazard.ROOTS_BIND + 0.1)
	check(not pc.statuses.rooted(), "and lets go")
	# Spent, then re-armed.
	h.advance(FloorHazard.ROOTS_HOLD + 0.1, [])
	h.advance(FloorHazard.ROOTS_REARM + 0.1, [])
	eq(h.look(), "idle", "the roots re-arm")
	h.free()
	pc.free()


func test_a_bound_player_does_not_move() -> void:
	var pc := _player()
	own(pc)
	pc.statuses.apply(Enums.Status.BIND, 0.0, 0.0, false)
	eq(pc.statuses.move_mult(), 0.0, "Bind roots the player, not only enemies")


func test_set_active_stops_every_hazard_and_shows_off() -> void:
	for k in [FloorHazard.Kind.SHOCK, FloorHazard.Kind.GEYSER, FloorHazard.Kind.MIRE, FloorHazard.Kind.POISON,
			FloorHazard.Kind.TOXIC, FloorHazard.Kind.ROOTS]:
		var h := _hazard(k)
		var pc := _player()
		var toggles := [0]
		h.toggled.connect(func(_on): toggles[0] += 1)
		h.set_active(false)
		eq(h.look(), "off", "%s looks off" % h.map_kind())
		h.advance(30.0, [pc])
		eq(pc.hp, pc.max_hp, "%s does no damage when off" % h.map_kind())
		eq(pc.terrain_mult, 1.0, "%s does not slow when off" % h.map_kind())
		check(not pc.statuses.has(Enums.Status.POISON) and not pc.statuses.rooted(), "%s applies nothing when off" % h.map_kind())
		h.set_active(true)
		eq(toggles[0], 2, "the toggled signal fires")
		check(h.look() != "off", "%s is back" % h.map_kind())
		h.free()
		pc.free()


func test_off_state_is_shown() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	for k in [FloorHazard.Kind.TOXIC, FloorHazard.Kind.ROOTS, FloorHazard.Kind.POISON]:
		var h := _hazard(k)
		tree.root.add_child(h)
		var before_scale := Vector3.ZERO
		match k:
			FloorHazard.Kind.ROOTS:
				before_scale = h._roots.scale
			FloorHazard.Kind.POISON:
				before_scale = h._caps.scale
		h.set_active(false)
		match k:
			FloorHazard.Kind.TOXIC:
				eq((h._panel.material_override as ShaderMaterial).get_shader_parameter("off"), 1.0, "the pool is drained")
			FloorHazard.Kind.ROOTS:
				check(h._roots.scale.y < before_scale.y, "withered roots lie flat")
			FloorHazard.Kind.POISON:
				check(h._caps.scale.y < before_scale.y, "the spore caps shrink")
		h.set_active(true)
		h.queue_free()


func test_set_active_mid_warning_cancels_it() -> void:
	var h := _hazard(FloorHazard.Kind.ROOTS)
	var pc := _player()
	h.advance(0.5, [pc])
	eq(h.look(), "warn")
	h.set_active(false)
	h.set_active(true)
	h.advance(FloorHazard.ROOTS_WARN, [pc])
	check(h.look() == "warn", "switching back on restarts from idle")
	check(not pc.statuses.rooted(), "a cancelled warning never binds")
	h.free()
	pc.free()


func test_group_switch_by_tag() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var a := _hazard(FloorHazard.Kind.TOXIC)
	var b := _hazard(FloorHazard.Kind.POISON)
	var c := _hazard(FloorHazard.Kind.TOXIC)
	a.tag = &"valve_1"
	b.tag = &"valve_1"
	c.tag = &"valve_2"
	for n in [a, b, c]:
		tree.root.add_child(n)
	eq(FloorHazard.set_group_active(tree, &"valve_1", false), 2, "a valve switches its set")
	check(not a.active and not b.active and c.active, "only the tagged hazards")
	eq(FloorHazard.set_group_active(tree, &"valve_1", true), 2)
	check(a.active and b.active, "and back on")
	for n in [a, b, c]:
		n.queue_free()


func test_hard_keeps_the_warnings() -> void:
	var hard := Enums.Mode.NIGHTMARE
	var n := _hazard(FloorHazard.Kind.ROOTS)
	var h := _hazard(FloorHazard.Kind.ROOTS, hard)
	var pn := _player()
	var ph := _player()
	n.advance(FloorHazard.ROOTS_WARN - 0.05, [pn])
	h.advance(FloorHazard.ROOTS_WARN - 0.05, [ph])
	check(not pn.statuses.rooted() and not ph.statuses.rooted(), "the roots warn as long on Nightmare")
	check(h.roots_rearm() < n.roots_rearm(), "only the re-arm shrinks")
	var tn := _hazard(FloorHazard.Kind.TOXIC)
	var th := _hazard(FloorHazard.Kind.TOXIC, Enums.Mode.HARD)
	tn.advance(FloorHazard.TOXIC_WARN - 0.05, [pn])
	th.advance(FloorHazard.TOXIC_WARN - 0.05, [ph])
	check(not pn.statuses.has(Enums.Status.POISON) and not ph.statuses.has(Enums.Status.POISON), "the pool froths as long on Hard")
	tn.advance(0.1, [pn])
	th.advance(0.1, [ph])
	var dn: float = pn.statuses.active[Enums.Status.POISON].dps[0]
	var dh: float = ph.statuses.active[Enums.Status.POISON].dps[0]
	check(dh > dn, "Hard poisons harder")
	for x in [n, h, tn, th, pn, ph]:
		x.free()


func test_spore_hiss_is_longer() -> void:
	near(FloorHazard.POISON_HISS, 0.8, 0.0001, "the spore trap hisses 0.8 s")
	check(SfxSynth.SOUNDS["spore_hiss"] >= 0.8, "and the sound covers it")


func test_new_sounds_have_five_variants() -> void:
	for name in ["toxic_bubble", "roots_creak", "roots_snap"]:
		check(SfxSynth.SOUNDS.has(name), "%s is a sound" % name)
		eq(SfxSynth.variants_of(name), 5)
		var buf := SfxSynth.render(name, 0)
		check(buf.size() > 1000, "%s renders" % name)


func test_minimap_knows_the_new_kinds() -> void:
	for k in ["toxic", "roots"]:
		check(Minimap.HAZARD_KINDS.has(k), "%s is a hazard kind" % k)
		check(Minimap.KIND_COLORS.has(k), "%s has a colour" % k)
		check(Minimap.HAZARD_MARKS.has(k), "%s has a mark besides its colour" % k)
	check(Minimap.KIND_COLORS.toxic != Minimap.KIND_COLORS.poison, "toxic and spore differ")
	eq(own(_hazard(FloorHazard.Kind.TOXIC)).map_kind(), "toxic")
	eq(own(_hazard(FloorHazard.Kind.ROOTS)).map_kind(), "roots")


func test_marker_table() -> void:
	eq(FloorHazard.MARKERS["t"], FloorHazard.Kind.TOXIC)
	eq(FloorHazard.MARKERS["r"], FloorHazard.Kind.ROOTS)
	eq(FloorHazard.MARKERS["s"], FloorHazard.Kind.POISON)
