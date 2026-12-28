extends TestCase
## Step 69: pack plays (a commanderless pack picks a play its kinds can run, with a shared tell),
## and the anti-turtle guard-break (GDD 17 H).

const FAR := Vector3(-1250, 0, 1250)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _enemy(kind: String, at: Vector3, target: Combatant) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 5, Enums.Variant.NORMAL, 13)
	_root().add_child(e)
	e.global_position = at
	e.target = target
	return e


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.free()
	for t in _root().get_children().filter(func(n): return n is AttackTelegraph):
		t.free()
	GroupTactics.clear_packs()
	EnemyProfiles.clear_bonus()


func test_selection_only_runs_what_the_pack_can() -> void:
	var r := rng(69)
	eq(GroupTactics.choose_play({"n": 1, "striker": 1, "flanker": 1}, 1.0, r), "", "a lone enemy has no play")
	var pair := {"n": 2, "flanker": 2, "striker": 2}
	eq(GroupTactics.runnable(pair, 1.0), ["flank"], "two melee units: only the flank")
	check("pin_punish" in GroupTactics.runnable({"n": 2, "pinner": 1, "striker": 1}, 1.0), "pinner + striker pins")
	check("herd" in GroupTactics.runnable({"n": 2, "shooter": 1, "brute": 1}, 1.0), "shooter + brute herds")
	check(not ("collapse" in GroupTactics.runnable({"n": 3, "flanker": 3}, 1.0)), "no collapse on a healthy player")
	check("collapse" in GroupTactics.runnable({"n": 3, "flanker": 3}, 0.3), "collapse below 40% HP")
	check(not ("collapse" in GroupTactics.runnable({"n": 2, "flanker": 2}, 0.3)), "collapse needs three")
	for i in 60:
		var p := GroupTactics.choose_play({"n": 2, "shooter": 1, "brute": 1}, 1.0, r)
		eq(p, "herd", "only the runnable play is ever chosen")
	for k in GroupTactics.PLAYS:
		if GroupTactics.PLAYS[k].get("native", false):
			check(not GroupTactics.can_run(k, {"n": 9, "pinner": 9, "striker": 9, "flanker": 9}, 0.1), "%s stays in its own special" % k)


func test_every_play_kind_is_tagged_in_data() -> void:
	for k in ["Gristlehop", "Rustcarapace", "Mirebulb", "Brinecrab Sentinel"]:
		check(EnemyProfiles.of(k).has("pack_roles"), "%s carries pack_roles" % k)
	var a := GroupTactics.assign("flank", [
		{"id": 1, "roles": ["flanker"], "pos": Vector3(4, 0, 0)},
		{"id": 2, "roles": ["flanker"], "pos": Vector3(5, 0, 1)}], Vector3.ZERO, rng(1))
	var s1: Vector3 = a[1].spot
	var s2: Vector3 = a[2].spot
	check(s1.dot(s2) < 0.0 or s1.distance_to(s2) > 4.0, "the two take opposite sides")


func test_shared_tell_and_gated_blows() -> void:
	var pc := _player(FAR)
	var a := _enemy("Rustcarapace", FAR + Vector3(5, 0, 0), pc)
	var b := _enemy("Brinecrab Sentinel", FAR + Vector3(-5, 0, 0), pc)
	GroupTactics.clear_packs()
	GroupTactics.tick(a, 0.0)                 # makes the pack's timer
	GroupTactics.tick(a, 100.0)               # the timer is up: a play is called
	var it := GroupTactics.intent(a, 100.1)
	check(not it.is_empty(), "a play was called for the pack")
	check(it.holding, "the shared tell is running")
	check(GroupTactics.holding(b, 100.1), "everyone in the play holds")
	var st: Dictionary = GroupTactics._packs[pc.get_instance_id()]
	var called_until: float = st.until   # when the call itself said the play ends
	var real := GroupTactics.now()   # enemies read the game's clock since step 562 (a pause no longer runs a play out)
	st.start = real            # the tell starts now
	st.until = real + 20.0
	check(not a._token("melee"), "no blow starts during the shared tell")
	check(EnemyProfiles.holders(pc, "melee") == 0, "and no token is taken")
	st.start = real - Tuning.PLAY_TELL - 0.1
	check(not GroupTactics.holding(a, real), "after the tell, blows are free again")
	check(a._token("melee"), "it can take a token once the tell is over")
	check(EnemyProfiles.holders(pc, "melee") <= EnemyProfiles.limit("melee"), "token cap kept")
	# Back on the play's own clock: the moved `until` above depends on how long the engine has run,
	# so checking the end against it only passed when this test ran early.
	st.until = called_until
	check(is_equal_approx(called_until, 100.0 + Tuning.PLAY_TELL + Tuning.PLAY_LEN), "a play lasts tell + length")
	check(GroupTactics.intent(a, 100.0 + Tuning.PLAY_TELL + Tuning.PLAY_LEN + 0.1).is_empty(), "the play ends")
	_free([a, b, pc])


func test_no_tell_is_shortened_and_beat_holds() -> void:
	var pc := _player(FAR)
	var es: Array = []
	for i in 4:
		es.append(_enemy("Gristlehop", FAR + Vector3(2 + i, 0, 0), pc))
	GroupTactics.clear_bookings()
	# Step 562: blows were 0.3 s apart with a cap on the hold; now they are the mode's gap apart, and one that would have to hold
	# longer than the cap doesn't start at all.
	var lands: Array = []
	for e in es:
		e._begin_windup()
		if e._state != Enemy.State.WINDUP:
			continue
		check(e._timer >= float(e.profile.windup) * e._tell_mult() - 0.001, "the tell is never shorter than its own")
		for h in GroupTactics.booked_by(pc, e)[0].hits:
			lands.append(h)
	check(lands.size() >= 1, "the first starts")
	for i in range(1, lands.size()):
		check(lands[i][0] - lands[i - 1][1] >= GroupTactics.gap(0) - 0.001, "blows keep the gap")
	_free(es + [pc])
	GroupTactics.clear_bookings()


func test_collapse_closes_the_ring_but_not_the_caps() -> void:
	var pc := _player(FAR)
	var e := _enemy("Rustcarapace", FAR + Vector3(6, 0, 0), pc)
	check(is_equal_approx(GroupTactics.ring_mult(e, 5.0), 1.0), "no play: the ring is as it was")
	GroupTactics._packs[pc.get_instance_id()] = {"next": 1e9, "play": "collapse", "start": 0.0, "until": 100.0,
		"who": {e.get_instance_id(): {"role": "collapse", "spot": Vector3.INF}}}
	check(is_equal_approx(GroupTactics.ring_mult(e, 5.0), Tuning.PLAY_COLLAPSE_RING), "collapse shrinks the ring")
	check(is_equal_approx(GroupTactics.ring_mult(e, 0.1), 1.0), "not during the tell (it holds, then closes)")
	eq(EnemyProfiles.opening_bonus(pc, "melee") + EnemyProfiles.bonus(pc, "melee"), 0, "no extra slots from a play")
	_free([e, pc])


func test_anti_turtle() -> void:
	var pc := _player(FAR)
	var e := _enemy("Rustcarapace", FAR + Vector3(1.6, 0, 0), pc)
	pc.guard_held = 1.0
	check(not GroupTactics.wants_guard_break(e, 1.6, e._reach()), "a short guard is left alone")
	pc.guard_held = Tuning.GUARD_HOLD + 0.2
	check(GroupTactics.wants_guard_break(e, 1.6, e._reach()), "holding guard too long invites a guard-break")
	check(not GroupTactics.wants_guard_break(e, 9.0, e._reach()), "only up close")
	e.boss_rank = "boss"
	check(not GroupTactics.wants_guard_break(e, 1.6, e._reach()), "bosses keep their own loop")
	e.boss_rank = ""
	e._start_guard_break()
	check(e._state == Enemy.State.SPECIAL, "it winds up")
	check(e._timer >= Tuning.GUARD_BREAK_TELL - 0.001, "with a clear tell, not shorter than GUARD_BREAK_TELL")
	check(_root().get_children().any(func(n): return n is AttackTelegraph), "and a red circle shows where")
	check(e._break_cd >= Tuning.GUARD_BREAK_CD - 0.001, "then it waits before the next")
	pc.guard_held = 0.0
	pc.guard_down()
	_free([e, pc])
