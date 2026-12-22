extends TestCase
## Step 38: the Siltmaw (an emerger: a ripple under the ground that surfaces under you, bites and
## sinks again) and the Reedlash (a rooted plant: thorn fans and a lash, all in front of it), with
## their models (GDD 17 F).

const FAR := Vector3(-950, 0, 950)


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
	e.setup(kind, 5, Enums.Variant.NORMAL, 11)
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


## Runs its brain by hand until `done` holds (or `steps` frames pass).
func _run(e: Enemy, done: Callable, steps: int = 80, dt: float = 0.05) -> void:
	for i in steps:
		if done.call():
			return
		e._physics_process(dt)


func test_data_profiles_and_moves() -> void:
	for k in ["Siltmaw", "Reedlash"]:
		check(SliceContent.ENEMIES.has(k), "%s is in the roster" % k)
		check(ModelLibrary.has_recipe(ModelLibrary.id_for(k)), "%s has a rig" % k)
		check(ModelLibrary.art_path(ModelLibrary.id_for(k)) != "", "%s has its Blender model" % k)
		check(EnemyProfiles.of(k).get("no_squad", false), "%s joins no squad (it can't follow orders)" % k)
	var sm := EnemyProfiles.of("Siltmaw")
	eq(sm.pattern, "burrow")
	eq(sm.special, "surface")
	check(float(sm.tell) >= 0.6, "surfacing has a tell of at least 0.6 s (GDD 17 D)")
	var p := float(sm.burst_punish)
	check(p >= 0.5 and p <= 0.8, "and a 0.5-0.8 s punish window as it climbs out")
	var rl := EnemyProfiles.of("Reedlash")
	eq(rl.pattern, "rooted")
	check(rl.rooted and float(rl.leash) == 0.0, "rooted: it never moves, so it has no leash")
	for a in ["sm_gape", "sm_bite", "sm_snap", "sm_burst", "sm_sink", "rl_lash", "rl_throw", "rl_sprout"]:
		check(EnemyMoves.KEYS.has(a), "%s is keyed" % a)
	check("sm_gape" in EnemyMoves.HOLDS, "the Siltmaw's gape is a held tell")
	for a in ["sm_bite", "sm_snap", "rl_lash", "rl_throw"]:
		check(EnemyMoves.CONTACT.has(a), "%s lands on its contact frame" % a)
	eq(EnemyMoves.basic("Siltmaw", "emerge", "emerge"), "sm_burst", "it bursts up its own way")
	eq(EnemyMoves.basic("Reedlash", "emerge", "emerge"), "rl_sprout", "it sprouts")
	eq(EnemyMoves.basic("Gristlehop", "emerge", "emerge"), "emerge", "the rest climb out as before")


func test_buried_is_out_of_reach() -> void:
	var pc := _player(FAR + Vector3(0, 0, 6))
	var s := _enemy("Siltmaw", FAR, pc)
	check(s.hit_radius() > 0.5, "up top it can be hit")
	s._set_buried(true)
	check(s.buried, "buried")
	check(s.hit_radius() < -100.0, "under the ground no blow, shot or blast reaches it")
	eq(s.collision_layer, 0, "it passes under everyone")
	check(not s.body_mesh.is_visible_in_tree(), "only the ripple shows")
	check(s._ripple != null and s._ripple.visible, "the ripple")
	s._set_buried(false)
	check(s.hit_radius() > 0.5 and s.collision_layer != 0 and s.body_mesh.is_visible_in_tree(), "all undone when it comes up")
	check(not s._ripple.visible, "no ripple up top")
	_free([s, pc])


func test_surfaces_under_you_with_a_tell() -> void:
	var pc := _player(FAR + Vector3(0, 0, -2.0))
	var s := _enemy("Siltmaw", FAR, pc)
	s._set_buried(true)
	s._special_cd = 0.0
	var before := _telegraphs()
	s._start_special()
	var circles: Array = _telegraphs().filter(func(t): return not (t in before))
	eq(circles.size(), 1, "a red circle where you stand")
	check(Vector2(circles[0].global_position.x - pc.global_position.x, circles[0].global_position.z - pc.global_position.z).length() < 0.01, "under you")
	near(circles[0].duration, float(s.profile.tell), 0.001, "filling for its tell")
	check(s.buried, "still under the ground while the circle fills")
	var hp := pc.hp
	var t0 := Enemy.surfacings
	_run(s, func(): return not s.buried)
	check(not s.buried, "it bursts up")
	eq(Enemy.surfacings, t0 + 1)
	check(pc.hp < hp, "and hits you: you stayed on the circle")
	eq(s._state, Enemy.State.EMERGE, "then it climbs out (the punish window)")
	check(s.hit_radius() > 0.5, "and can be hit while it does")
	_free([s, pc])


func test_bites_then_sinks() -> void:
	var pc := _player(FAR + Vector3(0, 0, -1.5))
	var s := _enemy("Siltmaw", FAR, pc)
	s.rotation.y = 0.0   # facing -z, at you
	s._pattern(pc.global_position - s.global_position, 1.5, 0.05)
	eq(s._state, Enemy.State.WINDUP, "in reach: it rears back to bite")
	s._timer = 0.0
	s._physics_process(0.01)   # the bite
	s._timer = 0.0
	s._physics_process(0.01)   # the snap
	check(s._sink_after, "the string over, it goes back under")
	_run(s, func(): return s._state == Enemy.State.MOVE)
	s._pattern(pc.global_position - s.global_position, 1.5, 0.05)
	eq(s._state, Enemy.State.SPECIAL, "it sinks")
	check(not s.buried and s.hit_radius() > 0.5, "it can be hit while it sinks")
	_run(s, func(): return s.buried)
	check(s.buried, "and is under the ground again")
	check(s._special_cd > 0.0, "a beat before it can surface again")
	_free([s, pc])


func test_nobody_to_bite_it_sinks() -> void:
	var pc := _player(FAR + Vector3(0, 0, -8.0))
	var s := _enemy("Siltmaw", FAR, pc)
	for i in int(float(s.profile.surface_time) / 0.1) + 2:
		if s._state != Enemy.State.MOVE:
			break
		s._pattern(pc.global_position - s.global_position, 8.0, 0.1)
	eq(s._state, Enemy.State.SPECIAL, "after surface_time up top with nobody in reach, it sinks")
	# A parry or jolt mid-sink keeps it up (the sink is dropped).
	s.stun(0.5)
	_run(s, func(): return s._state == Enemy.State.MOVE)
	check(not s.buried, "stunned while sinking: it stays up")
	_free([s, pc])


func test_reedlash_is_rooted_and_slow_to_turn() -> void:
	var pc := _player(FAR + Vector3(0, 0, 6))   # behind it (it faces -z)
	var r := _enemy("Reedlash", FAR, pc)
	var sw := _enemy("Stormwing", FAR + Vector3(20, 0, 0), pc)
	check(r.body_mesh.position.y < sw.body_mesh.position.y - 0.5, "a ranged plant doesn't hover like a flyer")
	r._move_dir(Vector3(1, 0, 0), 1.0)
	eq(Vector2(r.velocity.x, r.velocity.z), Vector2.ZERO, "it never moves")
	var before := r.rotation.y
	r._pattern(pc.global_position - r.global_position, 6.0, 0.1)
	# A tenth of the way round in 0.1 s (a Gristlehop would face you at once).
	check(absf(angle_difference(before, r.rotation.y)) < 0.4, "and turns slowly (go round it)")
	check(not r._special_ready(pc.global_position - r.global_position), "no lash at whoever is behind it")
	_free([r, sw, pc])


func test_lash_cone_in_front() -> void:
	var pc := _player(FAR + Vector3(0, 0, -2.5))
	var r := _enemy("Reedlash", FAR, pc)
	r.rotation.y = 0.0
	check(r._special_ready(pc.global_position - r.global_position), "you're in front: it can lash")
	var before := _telegraphs()
	r._start_special()
	var t: Array = _telegraphs().filter(func(x): return not (x in before))
	eq(t.size(), 1, "one cone")
	eq(t[0].shape, AttackTelegraph.Shape.CONE)
	near(t[0].radius, float(r.profile.lash_radius), 0.01)
	near(t[0].duration, float(r.profile.tell), 0.001, "filling for its tell")
	_free([r, pc])


func test_thorn_fan_has_gaps() -> void:
	var pc := _player(FAR + Vector3(0, 0, -8))
	var r := _enemy("Reedlash", FAR, pc)
	var dirs: Array = r.thorn_dirs(Vector3(0, 0, -1))
	eq(dirs.size(), int(r.profile.thorns), "a fan of thorns")
	var spread := deg_to_rad(float(r.profile.thorn_spread))
	for i in dirs.size() - 1:
		near(dirs[i].angle_to(dirs[i + 1]), spread, 0.001, "evenly apart")
	# At 8 m, 16 degrees apart leaves more than a body's width between two thorns.
	check(8.0 * tan(spread) - 0.28 > 2.0 * pc.hit_radius(), "a gap to stand in")
	# Only at whoever is in its front arc.
	r.rotation.y = PI   # facing away
	r._bolt_cd = 0.0
	r._thorns(8.0)
	check(r._bolt_cd <= 0.0, "nothing thrown behind it")
	r.rotation.y = 0.0
	r._thorns(8.0)
	check(r._bolt_cd > 0.0, "in front: a volley")
	_free([r, pc])
