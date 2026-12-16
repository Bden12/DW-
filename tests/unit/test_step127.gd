extends TestCase
## Step 127 (PLAN-region2): new kinds 1. The Gloomtoad (a leap onto a marked shadow, a belly-flop
## that leaves a toxic pool, a tongue-pull stopped by walls and a parryable slam) and the
## Leechling (latch, drain, shake-off) with the egg clusters it hatches from.

const FAR := Vector3(-1350, 0, 1350)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _enemy(kind: String, at: Vector3, target: Combatant, level: int = 16) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, level, Enums.Variant.NORMAL, 17)
	_root().add_child(e)
	e.global_position = at
	e.target = target
	e.rotation.y = 0.0   # facing -z
	e.wall_probe = func(_f, _d, _l): return {}
	return e


func _telegraphs() -> Array:
	return _root().get_children().filter(func(n): return n is AttackTelegraph)


func _new_telegraphs(before: Array) -> Array:
	return _telegraphs().filter(func(x): return not (x in before))


func _hazards() -> Array:
	return _root().get_children().filter(func(n): return n is FloorHazard)


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.free()
	for t in _telegraphs():
		t.free()
	for c in _hazards():
		c.free()
	for n in _root().get_children():
		if n is SpawnStyle or n is EggCluster:
			n.free()


func _run(e: Enemy, done: Callable, steps: int = 120, dt: float = 0.05) -> void:
	for i in steps:
		if done.call():
			return
		e._physics_process(dt)


# --- Profiles, data, assets ----------------------------------------------------------------

func test_profiles_and_assets() -> void:
	for k in ["Gloomtoad", "Leechling"]:
		check(EnemyProfiles.DATA.has(k), "%s has its own profile" % k)
		check(not EnemyProfiles.DATA[k].has("base"), "%s is a new kind, not an evolved one" % k)
		check(SliceContent.ENEMIES.has(k), "%s has data" % k)
		eq(SliceContent.ENEMIES[k].element, Enums.Element.DARK, "%s is Dark" % k)
		check(ModelLibrary.has_recipe(ModelLibrary.id_for(k)), "%s has a rig" % k)
		check(ModelLibrary.art_path(ModelLibrary.id_for(k)) != "", "%s has its Blender model" % k)
		check(CompendiumText.ENEMY_TEXT.has(k), "%s has compendium text" % k)
	eq(EnemyProfiles.of("Gloomtoad").pattern, "brute")
	eq(EnemyProfiles.of("Leechling").pattern, "leech")
	eq(Encounter.role("Gloomtoad"), "brute")
	eq(Encounter.role("Leechling"), "swarm")
	for a in ["gt_ready", "gt_crouch", "gt_aim", "lt_coil", "lt_cling"]:
		check(a in EnemyMoves.HOLDS, "%s is a held tell" % a)
	for a in ["gt_swipe", "gt_slam"]:
		check(EnemyMoves.CONTACT.has(a), "%s lands on its contact frame" % a)
	for a in ["gt_flop", "gt_tongue", "lt_drain", "lt_jolt", "lt_fling"]:
		check(EnemyMoves.KEYS.has(a), "%s is keyed" % a)
	eq(EnemyMoves.basic("Gloomtoad", "windup", ""), "gt_ready")
	for snd in ["toad_croak", "toad_flop", "toad_tongue", "leech_chitter", "leech_latch", "leech_drain",
			"leech_shake", "egg_pulse", "egg_smash", "egg_hatch"]:
		check(SfxSynth.SOUNDS.has(snd), "%s is synthesised" % snd)
		eq(SfxSynth.variants_of(snd), 5, "%s has 5 variants" % snd)
	var e := Enemy.new()
	e.setup("Leechling", 16, Enums.Variant.NORMAL, 3)
	var t := Enemy.new()
	t.setup("Gloomtoad", 16, Enums.Variant.NORMAL, 3)
	check(e.max_hp < t.max_hp * 0.4, "a Leechling is small, cheap and weak (%d vs %d)" % [e.max_hp, t.max_hp])
	e.free()
	t.free()


# --- Gloomtoad -----------------------------------------------------------------------------

func test_the_leap_marks_a_shadow_and_lands_on_it() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6.0))
	var e := _enemy("Gloomtoad", FAR, pc)
	var before := _telegraphs()
	e._start_special()   # a leap first (the tongue is owed after it)
	var t := _new_telegraphs(before)
	eq(t.size(), 1, "a red shadow")
	eq(t[0].shape, AttackTelegraph.Shape.CIRCLE)
	near(t[0].global_position.z, pc.global_position.z, 0.05, "where you stand")
	near(t[0].radius, float(e.profile.flop_radius) * e.scale.x, 0.01)
	_run(e, func(): return e._state == Enemy.State.TRAVEL)
	eq(e._state, Enemy.State.TRAVEL, "it leaps through _begin_travel")
	var reach: float = e._travel.speed * float(e.profile.leap_flight)
	near(reach, 6.0, 0.1, "the leap is as long as the way to the shadow")
	check(e._travel.dir.z < -0.99, "straight at it")
	_run(e, func(): return e._state != Enemy.State.TRAVEL)
	eq(e._state, Enemy.State.RECOVER, "then lies flat: the punish")
	_free([e, pc])


func test_the_leap_stops_short_of_a_wall() -> void:
	var pc := _player(FAR + Vector3(0, 0, -8.0))
	var e := _enemy("Gloomtoad", FAR, pc)
	e.wall_probe = func(from: Vector3, _d, _l): return {"position": from + Vector3(0, 0, -3.0), "normal": Vector3.BACK}
	var before := _telegraphs()
	e._start_special()
	var t := _new_telegraphs(before)
	check(absf(t[0].global_position.z - FAR.z) < 3.0, "the shadow is short of the wall")
	_free([e, pc])


func test_the_flop_hurts_and_leaves_a_toxic_pool() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6.0))
	var e := _enemy("Gloomtoad", FAR, pc)
	var before := _telegraphs()
	e._start_special()
	var t: AttackTelegraph = _new_telegraphs(before)[0]
	var hp := pc.hp
	var flops := Enemy.toad_flops
	t.landed.emit(t.global_position, t.radius)
	eq(Enemy.toad_flops, flops + 1)
	check(pc.hp < hp, "the flop hits whoever is on the shadow")
	var pools := _hazards().filter(func(h): return h.kind == FloorHazard.Kind.TOXIC)
	eq(pools.size(), 1, "and leaves a toxic pool")
	check(pools[0].lifetime > 0.0, "that dries up")
	check(pools[0].covers(pc.global_position), "under the shadow")
	pools[0].advance(0.1, [pc])
	near(pc.terrain_mult, FloorHazard.MIRE_SLOW, 0.001, "it slows you like the swamp's pool")
	# It dries up.
	pools[0].advance(float(pools[0].lifetime), [])
	eq(pools[0].active, false, "after pool_time it is gone")
	_free([e, pc])


func test_a_toad_keeps_at_most_two_pools() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6.0))
	var e := _enemy("Gloomtoad", FAR, pc)
	for i in 4:
		e._make_pool(FAR + Vector3(i * 4.0, 0, -6.0))
	var live := _hazards().filter(func(h): return not h.is_queued_for_deletion())
	eq(live.size(), int(e.profile.pool_max), "the oldest dries first, so a long fight is not a flood")
	_free([e, pc])


func test_the_toxic_pool_default_is_unchanged() -> void:
	var h := FloorHazard.make(FloorHazard.Kind.TOXIC, Vector3.ZERO, Vector2(5, 5))
	eq(h.lifetime, 0.0, "the swamp dungeon's pool lasts for good")
	h.free()


func test_the_tongue_drags_you_in_then_slams() -> void:
	var pc := _player(FAR + Vector3(0, 0, -7.0))
	var e := _enemy("Gloomtoad", FAR, pc)
	e._tongue_owed = true
	var before := _telegraphs()
	e._start_special()
	var t := _new_telegraphs(before)
	eq(t.size(), 1, "a red lane")
	eq(t[0].shape, AttackTelegraph.Shape.LINE)
	near(t[0].length, float(e.profile.tongue_length) * e.scale.x, 0.01, "the full length with no wall")
	var pulls := Enemy.tongue_pulls
	var hp := pc.hp
	_run(e, func(): return not e._pull.is_empty(), 60)
	eq(Enemy.tongue_pulls, pulls + 1, "the lane filled and caught you")
	check(pc.hp < hp, "a light hit")
	e._physics_process(0.05)
	check(pc._shove.z > 1.0, "and you are dragged toward it (shoved +z, toward the toad)")
	var tell := float(e.profile.slam_tell)
	before = _telegraphs()
	_run(e, func(): return e._pull.is_empty() and e._timer > 0.0 and not _new_telegraphs(before).is_empty(), 80)
	var slam := _new_telegraphs(before).filter(func(x): return x.shape == AttackTelegraph.Shape.CIRCLE)
	eq(slam.size(), 1, "then a red circle at its feet")
	near(slam[0].duration, tell, 0.15, "the slam's own tell")
	# It is blockable: a parried slam stuns it.
	pc._parry_t = 1.0
	pc.guarding = true
	slam[0].landed.emit(slam[0].global_position, slam[0].radius)
	_free([e, pc])


func test_a_wall_stops_the_tongue() -> void:
	var pc := _player(FAR + Vector3(0, 0, -7.0))
	var e := _enemy("Gloomtoad", FAR, pc)
	e.wall_probe = func(from: Vector3, _d, _l): return {"position": from + Vector3(0, 0, -3.0), "normal": Vector3.BACK}
	e._tongue_owed = true
	var before := _telegraphs()
	e._start_special()
	var t := _new_telegraphs(before)
	eq(t[0].shape, AttackTelegraph.Shape.LINE)
	check(t[0].length < 3.0, "the lane stops at the wall (%.1f m)" % t[0].length)
	var pulls := Enemy.tongue_pulls
	var hp := pc.hp
	_run(e, func(): return e._state == Enemy.State.RECOVER, 60)
	eq(Enemy.tongue_pulls, pulls, "behind the wall you are not pulled")
	eq(hp, pc.hp, "or hurt")
	check(e._pull.is_empty(), "no pull left")
	eq(e._state, Enemy.State.RECOVER, "the whiff is the punish")
	_free([e, pc])


func test_stepping_out_of_the_lane_whiffs() -> void:
	var pc := _player(FAR + Vector3(0, 0, -7.0))
	var e := _enemy("Gloomtoad", FAR, pc)
	e._tongue_owed = true
	e._start_special()
	pc.global_position = FAR + Vector3(4.0, 0, -7.0)
	var pulls := Enemy.tongue_pulls
	_run(e, func(): return e._state == Enemy.State.RECOVER, 60)
	eq(Enemy.tongue_pulls, pulls, "a sidestep beats it")
	_free([e, pc])


func test_the_tongue_waits_while_you_are_close() -> void:
	var pc := _player(FAR + Vector3(0, 0, -2.5))
	var e := _enemy("Gloomtoad", FAR, pc)
	e._tongue_owed = true
	var before := _telegraphs()
	e._start_special()
	var t := _new_telegraphs(before)
	eq(t[0].shape, AttackTelegraph.Shape.CIRCLE, "too close for the tongue: a leap instead")
	check(e._tongue_owed, "and the tongue stays owed")
	_free([e, pc])


func test_the_specials_alternate() -> void:
	var pc := _player(FAR + Vector3(0, 0, -7.0))
	var e := _enemy("Gloomtoad", FAR, pc)
	var shapes := []
	for i in 4:
		var before := _telegraphs()
		e._start_special()
		shapes.append(_new_telegraphs(before)[0].shape)
		for t in _telegraphs():
			t.free()
		e._state = Enemy.State.MOVE
		e._queued = Callable()
	eq(shapes, [AttackTelegraph.Shape.CIRCLE, AttackTelegraph.Shape.LINE, AttackTelegraph.Shape.CIRCLE, AttackTelegraph.Shape.LINE],
		"leap, tongue, leap, tongue")
	_free([e, pc])


# --- Leechling and the latch ---------------------------------------------------------------

func _leech(pc: Combatant, at: Vector3 = FAR + Vector3(0, 0, -3.0)) -> Enemy:
	return _enemy("Leechling", at, pc)


func test_the_hop_is_telegraphed_and_clamps_on() -> void:
	var pc := _player(FAR)
	var e := _leech(pc, FAR + Vector3(0, 0, -3.0))
	var before := _telegraphs()
	e._start_special()
	var t := _new_telegraphs(before)
	eq(t.size(), 1, "a small red circle where you stand")
	near(t[0].radius, float(e.profile.latch_radius) * e.scale.x, 0.01)
	var hp := pc.hp
	_run(e, func(): return e._state == Enemy.State.LATCHED, 120)
	eq(e._state, Enemy.State.LATCHED, "the hop landed and it clamped on")
	check(e.is_latched(), "latched")
	check(pc.hp < hp, "after a bite")
	eq(Latch.count(pc), 1)
	eq(EnemyProfiles.holders(pc, "special"), 0, "a latched leech holds no attack slot")
	eq(EnemyProfiles.holders(pc, "melee"), 0)
	_free([e, pc])


func test_a_guard_or_a_dodge_keeps_it_off() -> void:
	var pc := _player(FAR)
	var e := _leech(pc, FAR + Vector3(0, 0, -3.0))
	e._start_special()
	pc.guarding = true
	_run(e, func(): return e._state == Enemy.State.RECOVER and e._timer > 0.0 and e._travel.is_empty() and e._queued.is_valid() == false, 120)
	_run(e, func(): return false, 30)
	eq(Latch.count(pc), 0, "with your guard up it bounces off")
	pc.guarding = false
	e._relatch_cd = 0.0
	e._state = Enemy.State.MOVE
	var land := pc.global_position + Vector3(6, 0, 0)
	e._latch_land(land, 0.9)
	eq(Latch.count(pc), 0, "and a hop at the wrong circle misses")
	_free([e, pc])


func test_the_drain_ticks_and_heals_the_leech() -> void:
	var pc := _player(FAR)
	var e := _leech(pc)
	check(e._attach(pc), "it latches")
	e.hp = e.max_hp * 0.5
	var hp := pc.hp
	var mine := e.hp
	_run(e, func(): return false, int(float(e.profile.drain_tick) / 0.05) + 3)
	check(pc.hp < hp, "it drains you")
	check(e.hp > mine, "and heals itself")
	check(e.drained > 0.0, "it drained something")
	check(pc.terrain_mult < 1.0 or pc._terrain_t > 0.0, "a light drag on your walking")
	_free([e, pc])


func test_a_latched_leech_rides_its_seat() -> void:
	var pc := _player(FAR)
	var e := _leech(pc)
	e._attach(pc)
	pc.global_position = FAR + Vector3(3, 0, 1)
	e._physics_process(0.05)
	check(e.global_position.distance_to(Latch.anchor(pc, 0)) < 0.01, "it follows its host")
	eq(e.collision_layer, 0, "no collision while latched (it never shoves you)")
	e._throw_off()
	check(e.collision_layer != 0, "and collides again once off")
	_free([e, pc])


func test_attacking_shakes_it_off() -> void:
	var pc := _player(FAR)
	var e := _leech(pc)
	e._attach(pc)
	var need := int(e.profile.shake_hits)
	eq(need, 3, "three points to shake")
	eq(Latch.shake(pc, 1), 0, "one swing: still on")
	eq(Latch.shake(pc, 1), 0, "two swings: still on")
	check(e.is_latched(), "still latched")
	eq(Latch.shake(pc, 1), 1, "the third swing throws it off")
	check(not e.is_latched(), "off")
	eq(Latch.count(pc), 0, "the seat is free")
	eq(e._state, Enemy.State.TRAVEL, "flung away")
	_run(e, func(): return e._state == Enemy.State.DAZED, 60)
	eq(e._state, Enemy.State.DAZED, "then stunned: a free hit")
	check(e._relatch_cd > 0.0, "and it cannot latch again at once")
	_free([e, pc])


func test_a_finisher_counts_double() -> void:
	var pc := _player(FAR)
	var e := _leech(pc)
	e._attach(pc)
	eq(Latch.shake(pc, 1), 0)
	eq(Latch.shake(pc, 2), 1, "a swing then a finisher or charged blow: off in two attacks")
	_free([e, pc])


func test_one_swing_shakes_every_leech() -> void:
	var pc := _player(FAR)
	var leeches := []
	for i in 3:
		var l := _leech(pc, FAR + Vector3(i, 0, -3))
		check(l._attach(pc), "leech %d latches" % i)
		leeches.append(l)
	eq(Latch.count(pc), 3)
	Latch.shake(pc, 1)
	Latch.shake(pc, 1)
	eq(Latch.shake(pc, 1), 3, "three latched cost the same three swings as one")
	eq(Latch.count(pc), 0)
	_free(leeches + [pc])


func test_a_full_host_refuses_more() -> void:
	var pc := _player(FAR)
	var leeches := []
	for i in Latch.MAX + 1:
		var l := _leech(pc, FAR + Vector3(i, 0, -3))
		leeches.append(l)
		eq(l._attach(pc), i < Latch.MAX, "seat %d" % i)
	check(not Latch.has_room(pc), "the host is full")
	eq(leeches[Latch.MAX]._state != Enemy.State.LATCHED, true)
	eq(leeches[Latch.MAX]._special_ready(Vector3.ZERO), false, "the rest wait")
	_free(leeches + [pc])


func test_the_drain_falls_off_per_seat() -> void:
	near(Latch.drain_share(0), 1.0, 0.001)
	near(Latch.drain_share(1), 0.5, 0.001)
	near(Latch.drain_share(2), 0.25, 0.001)
	var total := 0.0
	for i in Latch.MAX:
		total += Latch.drain_share(i)
	check(total <= 1.75 + 0.001, "three leeches cost at most 1.75 x one")
	near(Latch.slow(3), 0.76, 0.001)
	near(Latch.slow(10), Latch.SLOW_FLOOR, 0.001, "never rooted")


func test_a_blow_on_a_latched_leech_throws_it_off() -> void:
	var pc := _player(FAR)
	var e := _leech(pc)
	e.hp = e.max_hp
	e._attach(pc)
	e.receive({"damage": 1, "crit": false, "blocked": false})
	check(not e.is_latched(), "hit, it lets go (the way a ward gets rid of one)")
	eq(Latch.count(pc), 0)
	_free([e, pc])


func test_a_dead_host_frees_its_leeches() -> void:
	var pc := _player(FAR)
	var e := _leech(pc)
	e._attach(pc)
	pc.hp = 0.0
	e._physics_process(0.05)
	check(not e.is_latched(), "it drops off a fallen host")
	_free([e, pc])


func test_killed_latched_leech_gives_the_seat_back() -> void:
	var pc := _player(FAR)
	var e := _leech(pc)
	e._attach(pc)
	e.hp = 0.0
	e._on_died()
	eq(Latch.count(pc), 0)
	_free([pc])


func test_the_latch_takes_any_host() -> void:
	var ward := LatchFakeWard.new()
	_root().add_child(ward)
	ward.global_position = FAR
	var pc := _player(FAR + Vector3(0, 0, 8))
	var e := _leech(pc, FAR + Vector3(0, 0, -0.8))
	e.latch_onto(ward)
	_run(e, func(): return e.is_latched(), 80)
	check(e.is_latched(), "pointed at a ward it walks over and latches on")
	_run(e, func(): return ward.drained > 0.0, 60)
	check(ward.drained > 0.0, "and drains it through latch_drain")
	check(Latch.shake(ward, 3) == 1, "attacks on the ward's side shake it too")
	_free([e, pc, ward])


# --- Egg clusters --------------------------------------------------------------------------

func test_a_cluster_pulses_then_hatches() -> void:
	var c := EggCluster.place(_root(), FAR, "Leechling", 3, 16)
	eq(c.phase, EggCluster.Phase.DORMANT)
	check(c.is_in_group("breakables"), "a smashable world object")
	var got := []
	c.pulsing.connect(func(_c): got.append("pulse"))
	c.hatched.connect(func(_c, list): got.append("hatch"))
	c.advance(5.0)
	eq(c.phase, EggCluster.Phase.DORMANT, "dormant clusters wait")
	c.arm(2.0)
	eq(c.phase, EggCluster.Phase.PULSING)
	near(c.pulse_left(), 2.0, 0.001, "the warning is its pulse")
	c.advance(1.9)
	eq(c.phase, EggCluster.Phase.PULSING, "not yet")
	c.advance(0.2)
	eq(c.phase, EggCluster.Phase.HATCHED)
	eq(got, ["pulse", "hatch"])
	check(not c.is_in_group("breakables"), "no longer smashable once hatched")
	check(_root().get_children().any(func(n): return n is SpawnStyle), "the brood climbs out")
	_free([c])


func test_a_smashed_cluster_does_not_hatch() -> void:
	var c := EggCluster.place(_root(), FAR, "Leechling", 3, 16)
	var got := []
	c.hatched.connect(func(_c, _l): got.append("hatch"))
	c.smashed.connect(func(_c): got.append("smash"))
	c.arm(2.0)
	check(c.strike(), "one blow smashes it")
	eq(c.phase, EggCluster.Phase.SMASHED)
	c.advance(10.0)
	eq(got, ["smash"], "nothing hatches")
	check(not _root().get_children().any(func(n): return n is SpawnStyle), "no brood")
	eq(c.strike(), false, "and it cannot be smashed twice")
	c.arm()
	eq(c.phase, EggCluster.Phase.SMASHED, "and arming it does nothing")
	_free([c])


func test_a_dormant_cluster_can_be_smashed() -> void:
	var c := EggCluster.place(_root(), FAR, "Leechling", 3, 16)
	check(c.smash(), "it smashes")
	eq(c.hatch_now().size(), 0, "a smashed cluster cannot be hatched")
	_free([c])


func test_a_blow_reaches_the_cluster() -> void:
	var c := EggCluster.place(_root(), FAR, "Leechling", 3, 16)
	check(c.surface_distance(FAR + Vector3(0, 0, -1.5)) <= 1.0, "within a sword's reach")
	check(c.has_method("strike") and c.has_method("break_note"), "the player's blows treat it as a breakable")
	_free([c])


func test_clusters_answer_to_a_tag() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var list := []
	for i in 3:
		list.append(EggCluster.place(_root(), FAR + Vector3(i * 3.0, 0, 0), "Leechling", 2, 16, Enums.Mode.NORMAL, &"clutch"))
	var other := EggCluster.place(_root(), FAR + Vector3(0, 0, 9), "Leechling", 2, 16, Enums.Mode.NORMAL, &"other")
	eq(EggCluster.in_tag(tree, &"clutch").size(), 3)
	eq(EggCluster.arm_all(tree, &"clutch", 1.0), 3, "an event arms its clutches together")
	check(not EggCluster.all_smashed(tree, &"clutch"), "not all smashed yet")
	list[0].smash()
	list[1].smash()
	check(not EggCluster.all_smashed(tree, &"clutch"), "two of three")
	list[2].smash()
	check(EggCluster.all_smashed(tree, &"clutch"), "all three: the event is won")
	check(not EggCluster.all_smashed(tree, &"other"), "another tag is untouched")
	eq(EggCluster.smash_all(tree, &"other"), 1)
	_free(list + [other])


func test_hatchlings_can_be_sent_after_a_ward() -> void:
	var ward := LatchFakeWard.new()
	_root().add_child(ward)
	var c := EggCluster.place(_root(), FAR, "Leechling", 2, 16)
	c.latch_target = ward
	var made := []
	c.make = func(at: Vector3) -> Enemy:
		var e := _enemy("Leechling", at, null)
		made.append(e)
		return e
	c.hatch_now()
	var sp: SpawnStyle = _root().get_children().filter(func(n): return n is SpawnStyle)[0]
	for i in 200:
		sp._process(0.05)
		if made.size() >= 2:
			break
	check(made.size() >= 1, "the brood came out")
	check(made.all(func(e): return e.latch_goal == ward), "and went for the ward")
	_free(made + [c, ward])
