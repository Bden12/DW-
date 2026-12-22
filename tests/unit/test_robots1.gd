extends TestCase
## Step 221 (plan row R3-05): region 3's first robots. The Sentry (a rooted turret: idle sight sweep and the
## alarm hook, a laser sight line that tracks, locks and fires down a red lane; plated in front, soft
## behind) and the Bulwark (a loader mech: front shield, four plates, bash, ground-pound ring, a charge
## that ends stuck against a wall), with their models and the rack disguise.

const FAR := Vector3(-1150, 0, 1150)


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
	e.axis_lock_linear_y = true   # no floor here: stepping it must not drop it
	e.setup(kind, 5, Enums.Variant.NORMAL, 13)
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
	for n in _root().get_children():
		if n is SentryLine:
			n.free()


func _run(e: Enemy, done: Callable, steps: int = 120, dt: float = 0.05) -> void:
	for i in steps:
		if done.call():
			return
		e._physics_process(dt)
		if is_instance_valid(e._track_line):
			e._track_line._process(dt)


func _hit(e: Enemy, dmg: int, from: Node3D) -> int:
	var before := e.hp
	e.receive({"damage": dmg, "crit": false, "blocked": false, "wtype": Enums.WeaponType.SLASH}, from)
	return roundi(before - e.hp)


func test_data_profiles_and_moves() -> void:
	for k in ["Sentry", "Bulwark"]:
		check(SliceContent.ENEMIES.has(k), "%s is in the roster" % k)
		var id := ModelLibrary.id_for(k)
		check(ModelLibrary.has_recipe(id), "%s has a rig" % k)
		check(ModelLibrary.art_path(id) != "", "%s has its Blender model" % k)
		eq(EnemyProfiles.family(k), &"robot", "%s is a robot" % k)
	eq(EnemyProfiles.of("Sentry").pattern, "post")
	eq(EnemyProfiles.of("Sentry").special, "lock")
	eq(EnemyProfiles.of("Bulwark").pattern, "guard")
	eq(EnemyProfiles.of("Bulwark").special, "pound")
	eq(int(EnemyProfiles.of("Bulwark").plates), 4, "four plates")
	check(float(EnemyProfiles.of("Sentry").lock_time) >= 0.8, "the lock is at least 0.8 s")
	check(float(EnemyProfiles.of("Bulwark").turn) < 2.5, "it turns slowly, so you can get round the shield")
	for a in ["sn_deploy", "sn_aim", "sn_lock", "sn_recoil", "bw_ready", "bw_bash", "bw_block", "bw_pound", "bw_pounded",
			"bw_brace", "bw_charge", "bw_stuck", "bw_stumble", "bw_boot"]:
		check(EnemyMoves.KEYS.has(a), "%s is keyed" % a)
	for a in ["sn_aim", "bw_ready", "bw_brace"]:
		check(a in EnemyMoves.HOLDS, "%s is a held tell" % a)
	for a in ["sn_lock", "bw_bash", "bw_pound"]:
		check(EnemyMoves.CONTACT.has(a), "%s lands on its contact frame" % a)
	for snd in ["sentry_ping", "sentry_lock", "sentry_shot", "bulwark_clank"]:
		check(SfxSynth.SOUNDS.has(snd), "%s is a sound" % snd)


func test_sentry_plates_only_cover_the_front() -> void:
	var front := _player(FAR + Vector3(0, 0, -4))
	var back := _player(FAR + Vector3(0, 0, 4))
	var s := _enemy("Sentry", FAR, front)
	s.rotation.y = 0.0   # facing -z
	eq(RobotRules.plates_left(s), 3)
	eq(_hit(s, 100, front), 60, "from the front the plates take 40%")
	var s2 := _enemy("Sentry", FAR + Vector3(40, 0, 0), front)
	s2.rotation.y = 0.0
	back.global_position = s2.global_position + Vector3(0, 0, 4)
	eq(_hit(s2, 100, back), 100, "from behind it is soft: full damage")
	eq(RobotRules.plates_left(s2), 3, "and the plates are not chipped from behind")
	_free([s, s2, front, back])


func test_sentry_lock_tracks_then_locks_then_fires() -> void:
	var pc := _player(FAR + Vector3(0, 0, -8))
	var s := _enemy("Sentry", FAR, pc)
	s.rotation.y = 0.0
	check(s._special_ready(pc.global_position - s.global_position), "a clear line and you in front: it can lock")
	var before := _telegraphs()
	s._start_special()
	eq(s._state, Enemy.State.SPECIAL)
	check(is_instance_valid(s._track_line), "a sight line follows you")
	eq(_telegraphs().filter(func(x): return not (x in before)).size(), 0, "no red lane while it is only tracking")
	# Tracking is rate-limited: jump the player 90 degrees round; after 0.1 s the line has turned <= 15 degrees.
	pc.global_position = FAR + Vector3(8, 0, 0)
	s._track_line._process(0.1)
	var ang := rad_to_deg(Vector3(0, 0, -1).angle_to(s._track_line.dir))
	check(ang > 1.0 and ang <= 15.5, "the line turns at track_turn, not instantly (%.1f deg)" % ang)
	pc.global_position = FAR + Vector3(0, 0, -8)
	for i in 4:
		s._track_line._process(0.25)   # it comes back round onto you
	_run(s, func(): return s._track_line != null and s._track_line.locked)
	check(s._track_line.locked, "after the tell it locks")
	var t: Array = _telegraphs().filter(func(x): return not (x in before))
	eq(t.size(), 1, "a red lane fills")
	eq(t[0].shape, AttackTelegraph.Shape.LINE)
	near(t[0].duration, float(s.profile.lock_time), 0.001, "for the lock time")
	var lines := Enemy.locks_fired
	var hp := pc.hp
	t[0].landed.emit(t[0].global_position, t[0].length)
	check(pc.hp < hp, "the shot hits you in the lane")
	eq(Enemy.locks_fired, lines + 1)
	_run(s, func(): return s._state == Enemy.State.RECOVER)
	eq(s._state, Enemy.State.RECOVER, "then the long recovery")
	_free([s, pc])


func test_sentry_lock_misses_you_if_you_step_out() -> void:
	var pc := _player(FAR + Vector3(0, 0, -8))
	var s := _enemy("Sentry", FAR, pc)
	s.rotation.y = 0.0
	var before := _telegraphs()
	s._start_special()
	for i in 6:
		s._track_line._process(0.25)
	_run(s, func(): return s._track_line != null and s._track_line.locked)
	var t: Array = _telegraphs().filter(func(x): return not (x in before))
	pc.global_position = FAR + Vector3(4, 0, -8)   # stepped sideways during the lock
	var hp := pc.hp
	t[0].landed.emit(t[0].global_position, t[0].length)
	eq(pc.hp, hp, "out of the lane: nothing")
	_free([s, pc])


func test_sentry_line_stops_at_a_wall_and_a_stun_cuts_it() -> void:
	var pc := _player(FAR + Vector3(0, 0, -8))
	var s := _enemy("Sentry", FAR, pc)
	s.rotation.y = 0.0
	s.wall_probe = func(from: Vector3, dir: Vector3, _len: float): return {"position": from + dir * 4.0}
	s._start_special()
	s._track_line._process(0.05)
	near(s._track_line.length, 4.0, 0.6, "a wall stops the line")
	var line: SentryLine = s._track_line
	s.stun(1.0)
	check(s._track_line == null, "a stun cuts the sight line")
	await_frame_free(line)
	_free([s, pc])


func await_frame_free(l: Node) -> void:
	if is_instance_valid(l):
		l.free()


func test_sentry_alarm_hook_and_idle_sweep() -> void:
	var pc := _player(FAR + Vector3(0, 0, -8))
	var s := _enemy("Sentry", FAR, pc)
	s.rotation.y = 0.0
	s.aggro_range = float(s.profile.sight)
	s.can_leash = false
	var got := {"n": 0}
	s.alarm_seen.connect(func(_by): got.n += 1)
	var listener := Node.new()
	var ls := GDScript.new()
	ls.source_code = "extends Node\nvar seen := 0\nfunc sentry_spotted(_by):\n\tseen += 1\n"
	ls.reload()
	listener.set_script(ls)
	_root().add_child(listener)
	listener.add_to_group("alarm_listeners")
	var a0 := Enemy.alarms_raised
	s._sentry(0.05)
	eq(got.n, 1, "it saw you first: the alarm signal")
	eq(Enemy.alarms_raised, a0 + 1)
	check(listener.get("seen") == 1, "and the alarm_listeners group hears it")
	listener.free()
	# The idle sweep turns it round its resting facing, within `sweep` degrees.
	var far_pc := _player(FAR + Vector3(0, 0, -60))
	var s2 := _enemy("Sentry", FAR + Vector3(40, 0, 0), far_pc)
	s2.rotation.y = 0.0
	var widest := 0.0
	for i in 200:
		s2._post_sweep(0.1)
		widest = maxf(widest, rad_to_deg(absf(wrapf(s2.rotation.y, -PI, PI))))
	check(widest <= float(s2.profile.sweep) + 5.0, "the sweep stays within its arc (%.0f deg)" % widest)
	_free([s, s2, pc, far_pc])


func test_bulwark_shield_and_plates() -> void:
	var pc := _player(FAR + Vector3(0, 0, -2.0))
	var b := _enemy("Bulwark", FAR, pc)
	b.rotation.y = 0.0
	eq(RobotRules.plates_left(b), 4)
	check(b.claw_guards(pc.global_position), "from the front: the shield takes it")
	check(not b.claw_guards(FAR + Vector3(2.5, 0, 0)), "from the side: it lands")
	check(not b.claw_guards(FAR + Vector3(0, 0, 2.0)), "from behind: it lands")
	var back := _player(FAR + Vector3(0, 0, 2.0))
	eq(_hit(b, 100, back), 60, "plates still cut a blow from behind (a Bulwark's plates cover all round)")
	b.hp = b.max_hp
	b._open_t = 1.0
	eq(_hit(b, 100, back), 100, "open (pound or stuck): the plates are down")
	check(not b.claw_guards(pc.global_position), "and so is the shield")
	_free([b, pc, back])


func test_bash_shoves() -> void:
	var pc := _player(FAR + Vector3(0, 0, -1.8))
	var b := _enemy("Bulwark", FAR, pc)
	b.rotation.y = 0.0
	b._melee()
	check(pc._shove.length() > 1.0 or b._state == Enemy.State.DAZED, "the shield bash shoves you back")
	_free([b, pc])


func test_pound_then_charge_alternate() -> void:
	var pc := _player(FAR + Vector3(0, 0, -2.0))
	var b := _enemy("Bulwark", FAR, pc)
	b.rotation.y = 0.0
	var to := pc.global_position - b.global_position
	check(b._special_ready(to), "you are close: the first special is the pound")
	var before := _telegraphs()
	b._start_special()
	var t: Array = _telegraphs().filter(func(x): return not (x in before))
	eq(t.size(), 1)
	eq(t[0].shape, AttackTelegraph.Shape.CIRCLE)
	near(t[0].radius, float(b.profile.pound_radius), 0.01, "the red ring is round it")
	check(not b.claw_guards(pc.global_position), "its front is open through the tell")
	var hp := pc.hp
	t[0].landed.emit(t[0].global_position, t[0].radius)
	check(pc.hp < hp, "the pound hits what stands in the ring")
	_run(b, func(): return b._state == Enemy.State.RECOVER)
	check(b.is_open() and not b.claw_guards(pc.global_position), "and leaves it open: the punish")
	# The next special is the charge: it needs a run-up, not a close target.
	_run(b, func(): return not b.is_open())
	check(not b._special_ready(to), "next is the charge: you are too close for it")
	pc.global_position = FAR + Vector3(0, 0, -7.0)
	check(b._special_ready(pc.global_position - b.global_position), "from range, with a clear run: it charges")
	_free([b, pc])


func test_charge_ends_stuck_against_a_wall() -> void:
	var pc := _player(FAR + Vector3(0, 0, -7.0))
	var b := _enemy("Bulwark", FAR, pc)
	b.rotation.y = 0.0
	b._pound_turn = 1   # the next special is the charge
	b.wall_probe = func(from: Vector3, dir: Vector3, _len: float): return {"position": from + dir * 6.0}
	var before := _telegraphs()
	b._start_special()
	var t: Array = _telegraphs().filter(func(x): return not (x in before))
	eq(t.size(), 1, "a red lane")
	eq(t[0].shape, AttackTelegraph.Shape.LINE)
	check(t[0].length < 6.0, "shortened by the wall (%.1f)" % t[0].length)
	var stuck := Enemy.charges_stuck
	_run(b, func(): return b._state == Enemy.State.TRAVEL)
	eq(b._state, Enemy.State.TRAVEL, "it runs down the lane")
	_run(b, func(): return b._state == Enemy.State.RECOVER)
	eq(Enemy.charges_stuck, stuck + 1, "into the wall: stuck")
	check(b._open_t >= float(b.profile.stuck_time) * 0.9, "for stuck_time")
	check(b.is_open() and not b.claw_guards(pc.global_position), "shield and plates down: the opening")
	_free([b, pc])


func test_charge_into_open_ground_only_stumbles() -> void:
	var pc := _player(FAR + Vector3(0, 0, -7.0))
	var b := _enemy("Bulwark", FAR, pc)
	b.rotation.y = 0.0
	b._pound_turn = 1
	b._start_special()
	var stuck := Enemy.charges_stuck
	_run(b, func(): return b._state == Enemy.State.TRAVEL)
	_run(b, func(): return b._state == Enemy.State.RECOVER)
	eq(Enemy.charges_stuck, stuck, "no wall: not stuck")
	near(b._open_t, float(b.profile.miss_open), 0.15, "only a short stumble")
	_free([b, pc])


func test_rack_disguise_and_boot() -> void:
	var holder := Node3D.new()
	_root().add_child(holder)
	var awake := SpawnStyle.rack_look(holder, true)
	var dormant := SpawnStyle.rack_look(holder, false)
	var ao := awake.get_node("Optic") as MeshInstance3D
	var dorm := dormant.get_node("Optic") as MeshInstance3D
	check((ao.material_override as StandardMaterial3D).emission_enabled, "the awake rack's optic glows amber")
	check(not (dorm.material_override as StandardMaterial3D).emission_enabled, "the dormant ones stay dark")
	holder.free()
	var pc := _player(FAR)
	var b := _enemy("Bulwark", FAR + Vector3(30, 0, 0), pc)
	b.emerge("rack", 0.7)
	eq(b._state, Enemy.State.EMERGE, "a booting Bulwark can be hit but cannot act")
	_free([b, pc])
