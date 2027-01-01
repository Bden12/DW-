extends TestCase
## Step 149 (PLAN-region2 row 136): the Thornwarden, Blightroot Hollow's mini-boss. Rooted, bark
## on its front; thorn lines, a root ring that binds, and the Uproot charge that leaves it stuck.

func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _warden(at: Vector3, target: Combatant, called := true) -> Thornwarden:
	var e := Thornwarden.new()
	e.called = called   # the opening roar has its own test; the rest start with the elites already called
	e.setup("Thornwarden", 20, Enums.Variant.NORMAL, 13)
	_root().add_child(e)
	e.global_position = at
	e.target = target
	return e


func _telegraphs() -> Array:
	return _root().get_children().filter(func(n): return n is AttackTelegraph)


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.free()
	for t in _telegraphs():
		t.free()


func _run(e: Enemy, done: Callable, steps: int = 120, dt: float = 0.05) -> void:
	for i in steps:
		if done.call():
			return
		e._physics_process(dt)
		for t in _telegraphs():
			t._process(dt)


func test_data_profile_moves_and_model() -> void:
	check(SliceContent.BOSSES.has("Thornwarden"), "it is a boss-table kind")
	eq(SliceContent.BOSSES.Thornwarden.boss, "mini_boss")
	check(own(SliceContent.make_enemy("Thornwarden")) is Thornwarden, "it gets its own brain")
	check(ModelLibrary.has_recipe(ModelLibrary.id_for("Thornwarden")), "it has a rig")
	check(ModelLibrary.art_path(ModelLibrary.id_for("Thornwarden")) != "", "it has its Blender model")
	var p := EnemyProfiles.of("Thornwarden")
	eq(p.special, "boss")
	check(float(p.turn) < 2.0, "it turns slowly: its back is a place to stand")
	eq(float(p.guard_mult), Tuning.THORNWARDEN_BARK_MULT)
	for a in ["tw_ready", "tw_smash", "tw_root", "tw_rip", "tw_stamp", "tw_heave", "tw_charge", "tw_stuck", "tw_block"]:
		check(EnemyMoves.KEYS.has(a), "%s is keyed" % a)
	for a in ["tw_ready", "tw_root", "tw_stamp", "tw_heave", "tw_stuck"]:
		check(a in EnemyMoves.HOLDS, "%s is a held tell" % a)
	for a in ["tw_smash", "tw_rip"]:
		check(EnemyMoves.CONTACT.has(a), "%s lands on its contact frame" % a)
	eq(EnemyMoves.basic("Thornwarden", "strike", ""), "tw_smash")
	check(Thornwarden.MOVES.find("roots") < Thornwarden.MOVES.find("uproot") - 1,
		"a move comes between the binding ring and the charge (a bind never feeds it)")


func test_bark_guards_the_front_not_the_back_or_while_stuck() -> void:
	var pc := _player(Vector3(0, 0, 900))
	var e := _warden(Vector3(0, 0, 905), pc)
	e.rotation.y = 0.0
	var front := e.global_position + e.forward() * 3.0
	var back := e.global_position - e.forward() * 3.0
	check(e.claw_guards(front), "a blow from the front hits bark")
	check(not e.claw_guards(back), "a blow from behind does not")
	var r := e.claw_block({"damage": 100, "crit": true, "blocked": false})
	eq(r.damage, roundi(100 * Tuning.THORNWARDEN_BARK_MULT), "the bark takes its share off")
	check(r.blocked and not r.crit, "a bark hit is a guarded hit")
	e.stuck_t = 1.0
	check(not e.claw_guards(front), "stuck: the bark is open from the front too")
	eq(e.modify_incoming(100.0, {}), 100.0 * Tuning.THORNWARDEN_OPEN_MULT, "and it takes the opening's extra")
	eq(e.stuck_hits, 1)
	_free([e, pc])


func test_every_special_is_telegraphed_before_it_hurts() -> void:
	for move in Thornwarden.MOVES:
		var pc := _player(Vector3(0, 0, 900))
		var e := _warden(Vector3(0, 0, 906), pc)
		e._move_index = Thornwarden.MOVES.find(move)
		var hp := pc.hp
		e._start_special()
		check(not _telegraphs().is_empty(), "%s shows red on the floor" % move)
		eq(pc.hp, hp, "%s has not hurt yet" % move)
		_free([e, pc])


func test_uproot_charges_by_travel_and_always_ends_stuck() -> void:
	var pc := _player(Vector3(0, 0, 900))
	pc.max_hp = 100000.0   # a Lv 1 player no longer lives through a Lv 20 charge (step 703), and with nobody left it breaks off
	pc.hp = pc.max_hp
	var e := _warden(Vector3(0, 0, 910), pc)
	e._move_index = Thornwarden.MOVES.find("uproot")
	e._start_special()
	var seen := {"travel": false, "far": 0.0}   # a dictionary: lambdas copy plain locals
	_run(e, func():
		if e._state == Enemy.State.TRAVEL:
			seen.travel = true
			seen.far = maxf(seen.far, Vector2(e.velocity.x, e.velocity.z).length())
		return e.stuck_count > 0)
	check(seen.travel, "it runs the line (a travel, never a teleport)")
	eq(e.stuck_count, 1, "the charge ends stuck")
	check(is_equal_approx(e.stuck_t, Tuning.THORNWARDEN_STUCK) or e.stuck_t > Tuning.THORNWARDEN_STUCK - 0.2,
		"for THORNWARDEN_STUCK seconds (%.2f)" % e.stuck_t)
	eq(e._state, Enemy.State.DAZED, "and can't act while stuck")
	eq(seen.far, float(e.profile.charge_speed), "at its charge speed (a run, the bot run sees it land)")
	_free([e, pc])


func test_the_hollow_room_holds_the_warden_and_drops_one_key() -> void:
	for m in [Enums.Mode.NORMAL, Enums.Mode.HARD]:
		var d := BlightrootHollow.new()
		d.mode = m
		d._build()
		var waves: Array = d.thornwarden_room.waves
		eq(waves.size(), 1, "one wave (%s)" % Enums.MODE_NAMES[m])
		eq(waves[0].size(), 1, "the Thornwarden is the only placed entry; it calls its elites itself (%s)" % Enums.MODE_NAMES[m])
		eq(waves[0][0].kind, "Thornwarden")
		var keys := []
		d.key_dropped.connect(func(_at, item, _n): keys.append(item))
		d.thornwarden_room.cleared.emit(d.thornwarden_room)
		d.thornwarden_room.cleared.emit(d.thornwarden_room)
		eq(keys, [BlightrootHollow.KEY_ID], "exactly one Rot Key")
		d.free()


func test_elites_scale_with_mode_and_match_enums() -> void:
	eq(Tuning.THORNWARDEN_ELITES.size(), Enums.Mode.size(), "one per mode")
	eq(Tuning.THORNWARDEN_ELITES, [2, 3, 4, 5])


func test_it_roars_then_calls_elites_once() -> void:
	var root := _root()
	var pc := _player(Vector3(0, 0, 8))
	var e := _warden(Vector3.ZERO, pc, false)
	e.mode = Enums.Mode.HARD
	_run(e, func(): return e.called, 10)
	check(e.called, "it roars when the fight starts")
	eq(e._state, Enemy.State.SPECIAL, "held in the roar's tell")
	check(e.adds == null, "no elites yet: the roar is a tell first")
	_run(e, func(): return e.adds != null, 60)
	check(e.adds != null, "then the elites are called (BossAdds)")
	eq(e.adds.alive(), Tuning.THORNWARDEN_ELITES[Enums.Mode.HARD], "Hard calls 3 (owed or out)")
	var first: BossAdds = e.adds
	_run(e, func(): return false, 40)
	check(e.adds == first, "only once per fight")
	for n in root.get_children():
		if n is SpawnStyle or n is BossAdds:
			n.free()
	_free([e, pc])
