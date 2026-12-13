extends TestCase
## Step 35: the commander (GDD 17 C). The Warcaller's data, model, moves and sounds; its squad
## (muster, orders chosen by the situation, what each order makes the squad do); the war banner,
## Torpor sigil and blight flask fields; the Broken state; and where warbands stand.


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


func _enemy(kind: String, at: Vector3 = Vector3.ZERO) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 5, Enums.Variant.NORMAL, 7)
	_root().add_child(e)
	e.global_position = at
	return e


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.free()
	EnemyProfiles.clear_bonus()


func test_warcaller_is_a_complete_kind() -> void:
	var d := SliceContent.enemy_data("Warcaller")
	eq(d.role, "commander")
	eq(d.element, Enums.Element.GROUND, "Ground by default")
	var p := EnemyProfiles.of("Warcaller")
	eq(p.pattern, "command")
	eq(p.special, "command")
	eq((p.string as Array).size(), 3, "a staff string: sweep, sweep, thrust")
	near(float(p.windup), 0.5, 0.001, "one 0.5 s tell before the string")
	check(float(p.behind) >= 5.0 and float(p.behind) <= 8.0, "it keeps 5-8 m behind its squad")
	check(ModelLibrary.has_recipe(&"warcaller") and ModelLibrary.art_path(&"warcaller") != "", "a rig and a Blender model")
	for a in ["wc_ready", "wc_sweep", "wc_sweep2", "wc_thrust", "wc_order", "wc_throw", "wc_horn"]:
		check(EnemyMoves.KEYS.has(a), "%s is keyed" % a)
	for a in ["wc_ready", "wc_order", "wc_horn"]:
		check(a in EnemyMoves.HOLDS, "%s is a held tell" % a)
	for a in p.string:
		check(EnemyMoves.CONTACT.has(a), "%s lands on its contact frame" % a)
	eq(EnemyMoves.basic("Warcaller", "windup", ""), "wc_ready")
	near(Tuning.COMMANDER_CHANCE, 0.40, 0.0001, "a commander leads 40% of groups (step 67)")


func test_commander_sounds() -> void:
	for name in ["war_drum", "war_horn", "banner_plant", "banner_break", "flask_smash"]:
		check(SfxSynth.SOUNDS.has(name), "%s exists" % name)
		var a := SfxSynth.render(name, 0)
		var b := SfxSynth.render(name, 2)
		var diff := 0.0
		for i in a.size():
			diff += absf(a[i] - b[i])
		check(diff / a.size() > 0.005, "%s: variants aren't copies" % name)
	check(Sfx.PRIORITY.get("war", 0) >= 4, "the drum and horn are tells: never crowded out")
	for o in Squad.ORDERS:
		check(UiIcon.KINDS.has("ord_" + o), "%s has an icon" % o)


func test_orders_follow_the_situation() -> void:
	var base := {"brutes": 1, "ranged": 1, "melee": 3, "skirmishers": 2, "player_hp": 1.0}
	var s := base.duplicate()
	s["near_shooters"] = true
	eq(Squad.choose_order(s), "shield_wall", "you near its shooters: Shield wall")
	s = base.duplicate()
	s["player_hp"] = 0.3
	eq(Squad.choose_order(s), "press", "you low on HP: Press")
	s = base.duplicate()
	s["far"] = true
	eq(Squad.choose_order(s), "volley", "you far off: Volley")
	s = base.duplicate()
	s["scattered"] = true
	eq(Squad.choose_order(s), "surround", "squad scattered: Surround")
	s = base.duplicate()
	s["winning"] = true
	eq(Squad.choose_order(s), "hold", "you winning: Hold")
	eq(Squad.choose_order(base), "pincer", "otherwise a Pincer with two skirmishers")
	s = base.duplicate()
	s["last"] = "pincer"
	check(Squad.choose_order(s) != "pincer", "never the same order twice running")
	eq(Squad.choose_order({"brutes": 0, "ranged": 2, "melee": 0, "skirmishers": 0, "near_shooters": true, "far": false}),
		"volley", "no brutes, no wall: shooters volley")


func test_where_the_commander_and_ring_stand() -> void:
	var spot := Squad.rear_spot(Vector3(0, 0, 0), Vector3(0, 0, -10), 6.5)
	near(spot.z, 6.5, 0.01, "behind the squad's middle, seen from you")
	var back := Vector3(0, 0, 1)
	var first := Squad.ring_slot(Vector3.ZERO, back, 0, 4, 0.0)
	near(first.length(), Squad.RING_START, 0.01, "the ring starts wide")
	check(first.z > 0.9 * Squad.RING_START, "the first slot is at your back")
	near(Squad.ring_slot(Vector3.ZERO, back, 2, 4, Squad.RING_CLOSE).length(), Squad.RING_END, 0.01, "and closes")


func test_muster_and_squad_logic() -> void:
	var c := _enemy("Warcaller")
	var near_ones: Array = [_enemy("Gristlehop", Vector3(2, 0, 0)), _enemy("Rustcarapace", Vector3(-2, 0, 1)),
		_enemy("Stormwing", Vector3(0, 0, 3))]
	var far := _enemy("Gristlehop", Vector3(40, 0, 0))
	var roomed := _enemy("Gristlehop", Vector3(1, 0, 1))
	roomed.add_to_group(&"room_x")
	c.squad.muster(_tree())
	eq(c.squad.members().size(), 3, "the pack round it musters; not a stranger far off or a room's enemy")
	check(near_ones.all(func(e): return e.squad == c.squad), "each knows its squad")
	var pc := _player()
	_root().add_child(pc)
	pc.global_position = Vector3(0, 0, -6)
	var sit := c.squad.situation(pc)
	eq(sit.brutes, 1)
	eq(sit.skirmishers, 1)
	eq(sit.ranged, 1)
	# Press: one more melee slot and Rallied.
	c.squad.start_order("press", pc)
	check(near_ones[0].statuses.has(Enums.Status.RALLIED), "Press rallies the squad")
	var a := _enemy("Gristlehop")
	var b := _enemy("Gristlehop")
	var d := _enemy("Gristlehop")
	check(EnemyProfiles.take_token(pc, a, "melee") and EnemyProfiles.take_token(pc, b, "melee")
		and EnemyProfiles.take_token(pc, d, "melee"), "three may swing at once under Press")
	c.squad.end_order()
	for n in [a, b, d]:
		EnemyProfiles.drop_token(n)
	check(not EnemyProfiles.take_token(pc, a, "melee") or EnemyProfiles.holders(pc, "melee") <= 2, "back to two")
	EnemyProfiles.drop_token(a)
	# Volley: the drum's count, three beats.
	c.squad.start_order("volley", pc)
	for i in 40:
		c.squad.tick(0.1)
	eq(c.squad.volleys_left, 0, "three volleys on the count")
	c.squad.end_order()
	check(c.squad.gap >= Tuning.ORDER_GAP[0], "a pause between orders")
	# Pincer: the skirmisher and one more take opposite sides.
	c.squad.start_order("pincer", pc)
	var sides := near_ones.map(func(e): return e.pincer_side).filter(func(s): return s != 0.0)
	eq(sides.size(), 2, "two take part")
	check(sides[0] == -sides[1], "on opposite sides")
	check(near_ones[0].pincer_side != 0.0, "the skirmisher first")
	c.squad.gap = 0.0
	c.squad.end_order()
	_free([c, far, roomed, pc, a, b, d] + near_ones)


func test_banner_and_sigil_fields() -> void:
	var anchor := Node3D.new()
	_root().add_child(anchor)
	var f := FieldEffect.place(anchor, null, Vector3.ZERO, Enums.Status.RALLIED, 5.0, 1.0, 10.0)
	f.also = [Enums.Status.FORTIFIED]
	var ally := _enemy("Gristlehop", Vector3(1, 0, 0))
	f.advance(1.05, [ally])
	f.advance(0.016, [ally])
	check(ally.statuses.has(Enums.Status.RALLIED) and ally.statuses.has(Enums.Status.FORTIFIED),
		"inside the banner's circle: Rallied and Fortified")
	var banner := WarBanner.plant(f)
	check(banner.is_in_group("breakables"), "a melee swing can reach it")
	check(not banner.strike() and not banner.strike(), "it takes a few blows")
	check(banner.strike(), "the third breaks it")
	eq(f.phase, FieldEffect.Phase.FADE, "breaking it ends the field at once")
	var pc := _player()
	pc.position = Vector3(20.5, 0, 0)
	var sigil := FieldEffect.place(anchor, null, Vector3(20, 0, 0), Enums.Status.NUMB, 4.0, 1.0, 6.0)
	sigil.also = [Enums.Status.CHILL]
	sigil.advance(1.05, [pc])
	check(not pc.statuses.has(Enums.Status.NUMB), "nothing before the circle fills")
	sigil.advance(0.016, [pc])
	check(pc.statuses.has(Enums.Status.NUMB), "Torpor: Numb")
	sigil.advance(FieldEffect.STACK_EVERY, [pc])
	check(pc.statuses.stacks(Enums.Status.CHILL) >= 1, "and a Chill stack each second")
	_free([anchor, ally, pc])


func test_broken_squad() -> void:
	var c := _enemy("Warcaller")
	var m1 := _enemy("Gristlehop", Vector3(2, 0, 0))
	var m2 := _enemy("Rustcarapace", Vector3(-2, 0, 0))
	c.squad.muster(_tree())
	var pc := _player()
	_root().add_child(pc)
	c.squad.start_order("surround", pc)
	check(m1._order_mark != null, "the order's icon over each member")
	var f := FieldEffect.place(c.get_parent(), c, Vector3(10, 0, 0), Enums.Status.WEAKEN, 3.0)
	var sq := c.squad
	c.hp = 0.0
	c._on_died.call()
	check(sq.broken, "the squad is Broken")
	eq(f.phase, FieldEffect.Phase.FADE, "its fields end")
	for m in [m1, m2]:
		check(m.squad == null, "no more orders")
		eq(m._state, Enemy.State.DAZED, "each staggers")
		near(m._timer, Tuning.BROKEN_STAGGER, 0.001)
		check(m._order_mark == null, "the icon goes")
	_free([m1, m2, pc])


func test_commander_leash_takes_its_squad() -> void:
	var c := _enemy("Warcaller")
	var m := _enemy("Gristlehop", Vector3(2, 0, 0))
	c.squad.muster(_tree())
	c._give_up()
	check(c._returning and m._returning, "a commander that leashes takes its squad with it")
	_free([c, m])


func test_staff_string_and_a_parry_cuts_it() -> void:
	var c := _enemy("Warcaller")
	var pc := _player()
	_root().add_child(pc)
	pc.global_position = Vector3(0, 0, -1.5)
	c.target = pc
	c._melee()
	eq(c._string.size(), 2, "the first blow plays; two to come")
	c._timer = 0.0
	c._next_blow()
	eq(c._string.size(), 1)
	c.stun(1.0)
	eq(c._string.size(), 0, "stunned: the rest of the string is dropped")
	_free([c, pc])


func test_warbands_in_the_world() -> void:
	var f := SaltmereFlats.new()
	f.rng.seed = 7
	f.build()
	var commanders := f.pack_enemies.filter(func(e): return e.kind == "Warcaller")
	check(commanders.size() >= 1, "the warband by the pass has a Warcaller")
	check(commanders.size() <= SaltmereFlats.PACKS.size(), "never more than one per pack")
	for e in f.pack_enemies:
		e.free()
	f.free()
	var d := DrownedSpire.new()
	d._build()
	var c: Array = d.get_children().filter(func(n): return n is AmbushRoom and n.room_id == &"c")
	eq(c.size(), 1, "Ambush C")
	check((c[0].waves[0] as Array).any(func(w): return w.kind == "Warcaller"), "Ambush C opens with a warband")
	d.free()
