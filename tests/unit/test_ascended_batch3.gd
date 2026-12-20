extends TestCase
## Step 312 (plan row R4-08): Ascended batch 3. Comet Toad (the comet drop and its crater anchor), Voidstalker (a drag
## that stops short of an edge), Prism Sentry (a beam that bounces off mirrors, can be blinded, and can backfire).

const FAR := Vector3(-1450, 0, 1450)
const KINDS := ["Comet Toad", "Voidstalker", "Prism Sentry"]


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _enemy(kind: String, at: Vector3, target: Combatant, mode: Enums.Mode = Enums.Mode.NORMAL) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 40, Enums.Variant.NORMAL, 17, mode)
	_root().add_child(e)
	e.global_position = at
	e.target = target
	e.wall_probe = func(_f, _d, _l): return {}
	return e


func _clean(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.free()
	for n in _root().get_children():
		if n is AttackTelegraph or n is SentryLine or n is StarAnchor or n is SunMirror or (n is MeshInstance3D and n.get_parent() == _root()):
			n.free()


func _telegraphs() -> Array:
	return _root().get_children().filter(func(n): return n is AttackTelegraph)


func _run(e: Enemy, done: Callable, steps: int = 120, dt: float = 0.05) -> void:
	for i in steps:
		if done.call():
			return
		e._physics_process(dt)
		if is_instance_valid(e._track_line):
			e._track_line._process(dt)


# --- Data, profiles, assets -----------------------------------------------------------------------

func test_profiles_and_assets() -> void:
	var parents := {"Comet Toad": "Voltoad", "Voidstalker": "Cablestalker", "Prism Sentry": "Sentry"}
	for k in KINDS:
		eq(EnemyProfiles.DATA[k].base, parents[k], "%s evolves %s" % [k, parents[k]])
		var p: String = parents[k]
		check(SliceContent.ENEMIES[k].stats[0] > SliceContent.ENEMIES[p].stats[0], "%s has more HP than its parent" % k)
		check(Encounter.ROLES.has(k) and k in Encounter.REGION4_KINDS, "%s is a role and a region 4 kind" % k)
		eq(Encounter.role(k), Encounter.role(p), "%s keeps its parent's role" % k)
		check(ModelLibrary.has_recipe(ModelLibrary.id_for(k)), "%s has a rig" % k)
		check(ModelLibrary.art_path(ModelLibrary.id_for(k)) != "", "%s has a Blender model" % k)
		check(CompendiumText.ENEMY_TEXT.has(k), "%s has compendium text" % k)
		var mv: Dictionary = EnemyProfiles.of(k).moves
		for from in mv:
			check(EnemyMoves.KEYS.has(mv[from]), "%s: %s is keyed" % [k, mv[from]])
		for snd in EnemyProfiles.of(k).get("sounds", {}).values():
			check(SfxSynth.SOUNDS.has(snd), "%s: sound %s exists" % [k, snd])
		check(EnemyProfiles.family(k) == &"", "%s is Ascended, not an experiment or a robot" % k)
	for snd in ["comet_whoosh", "comet_impact", "moon_hum", "moon_burst", "prism_charge", "prism_beam"]:
		check(SfxSynth.SOUNDS.has(snd), "sound %s exists" % snd)
	for k in ["cx_swipe", "cx_slam", "vd_rake", "vd_drag", "pm_lock"]:
		check(EnemyMoves.CONTACT.has(k), "%s has a contact frame" % k)
	check("cx_crouch" in EnemyMoves.HOLDS and "vd_ready" in EnemyMoves.HOLDS and "pm_aim" in EnemyMoves.HOLDS, "the tells are held")
	eq(EnemyProfiles.of("Prism Sentry").special, "prism")
	check(EnemyProfiles.of("Prism Sentry").rooted, "the Prism Sentry never moves")


# --- Comet Toad ----------------------------------------------------------------------------------------

func test_comet_follows_then_locks_then_lands() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6))
	var e := _enemy("Comet Toad", FAR, pc)
	var before := _telegraphs()
	e._comet_start(1.0)
	eq(e._state, Enemy.State.SPECIAL)
	_run(e, func(): return e._in_air)
	check(e._in_air, "after the crouch it is out of sight")
	check(e.hit_radius() < 0.0, "and out of reach")
	check(not e._comet.is_empty() and e._comet.ring.visible, "a ring trails you")
	eq(_telegraphs().filter(func(x): return not (x in before)).size(), 0, "no red circle while it only follows")
	# The ring is speed-limited: jump the player far off and see it move at most comet_speed.
	var p0: Vector3 = e._comet.pos
	pc.global_position = FAR + Vector3(12, 0, -6)
	_run(e, func(): return false, 10, 0.05)   # 0.5 s, of which the first comet_up s is the climb
	var moved: float = (e._comet.pos - p0).length()
	check(moved <= float(e.profile.comet_speed) * 0.5 + 0.01, "the ring cannot outrun comet_speed (moved %.2f)" % moved)
	_run(e, func(): return e._comet.get("phase", 0) == 1, 120)
	eq(e._comet.phase, 1, "after comet_follow it locks")
	var t: Array = _telegraphs().filter(func(x): return not (x in before))
	eq(t.size(), 1, "a red circle fills")
	eq(t[0].shape, AttackTelegraph.Shape.CIRCLE)
	near(t[0].duration, float(e.profile.comet_lock), 0.001, "for comet_lock s")
	var spot: Vector3 = e._comet.pos
	pc.global_position = spot + Vector3(30, 0, 0)   # run away from the locked circle: it does not follow
	_run(e, func(): return false, 5)
	near((e._comet.pos - spot).length(), 0.0, 0.001, "the locked ring stays")
	# Stand in it for the landing.
	pc.global_position = spot
	var hp := pc.hp
	var anchors := _tree().get_nodes_in_group(StarAnchor.GROUP).size()
	var lands := Enemy.comet_landings
	t[0].landed.emit(t[0].global_position, t[0].radius)
	check(pc.hp < hp, "the landing hits you in the circle")
	eq(Enemy.comet_landings, lands + 1)
	check(not e._in_air and e.hit_radius() > 0.0, "it is back in reach")
	near((e.global_position - spot).length(), 0.0, 0.05, "it lands where the circle was")
	eq(_tree().get_nodes_in_group(StarAnchor.GROUP).size(), anchors + 1, "its crater is a Starhook anchor")
	eq(e._state, Enemy.State.RECOVER, "and it is open")
	_clean([e, pc])


func test_comet_misses_if_you_leave_the_circle() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6))
	var e := _enemy("Comet Toad", FAR, pc)
	e._comet_start(0.2)
	_run(e, func(): return e._comet.get("phase", 0) == 1, 200)
	var t: Array = _telegraphs()
	pc.global_position = e._comet.pos + Vector3(8, 0, 0)
	var hp := pc.hp
	t[0].landed.emit(t[0].global_position, t[0].radius)
	eq(pc.hp, hp, "stepping out of the circle is safe")
	_clean([e, pc])


func test_every_second_special_is_the_comet() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6))
	var e := _enemy("Comet Toad", FAR, pc)
	var d := Enemy.comet_drops
	e._toad_special(1.0)
	eq(Enemy.comet_drops, d, "the first special is the leap or the tongue")
	e._state = Enemy.State.MOVE
	e._toad_special(1.0)
	eq(Enemy.comet_drops, d + 1, "the second is the comet drop")
	_clean([e, pc])


func test_stun_brings_a_drop_back() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6))
	var e := _enemy("Comet Toad", FAR, pc)
	e._comet_start(0.1)
	_run(e, func(): return e._in_air)
	e.stun(1.0)
	check(not e._in_air and e._comet.is_empty() and e.hit_radius() > 0.0, "a stun ends the drop where it is")
	_clean([e, pc])


# --- Voidstalker ---------------------------------------------------------------------------------------

func test_drag_run_stops_short_of_an_edge() -> void:
	near(Enemy.drag_run(-1.0, 4.2, 1.6), 4.2, 0.001, "no edge: the whole drag")
	near(Enemy.drag_run(10.0, 4.2, 1.6), 4.2, 0.001, "a far edge: the whole drag")
	near(Enemy.drag_run(5.0, 4.2, 1.6), 3.4, 0.001, "a near edge: edge_pad short of it")
	near(Enemy.drag_run(1.0, 4.2, 1.6), 0.0, 0.001, "an edge inside the pad: no drag at all")


func test_the_drag_runs_toward_an_edge_and_stops_at_its_warn_line() -> void:
	var pc := _player(FAR)
	var e := _enemy("Voidstalker", FAR + Vector3(-3, 0, 0), pc)
	e.floor_probe = func(x, _z, _y): return x < FAR.x + 6.0   # a drop 6 m east of you
	e._cable_start(pc)
	check(not e._cable.is_empty(), "the snare starts a drag")
	check(e._cable.dir.x > 0.9, "toward the edge")
	var run: float = e._cable.left * float(e.profile.drag_speed)
	near(run, 6.0 - float(e.profile.edge_pad), 0.6, "and it stops edge_pad short of it (%.2f m)" % run)
	check(run <= float(e.profile.drag_dist) + 0.01, "never farther than the drag distance")
	# Simulate the haul: the player must never reach the edge.
	var x := FAR.x
	for i in 200:
		if e._cable.is_empty():
			break
		x += e._cable.dir.x * float(e.profile.drag_speed) * 0.02
		e._cable.left -= 0.02
		if e._cable.left <= 0.0:
			e._cable = {}
	check(x < FAR.x + 6.0 - float(e.profile.edge_pad) + 0.7, "the player ends well short of the drop")
	_clean([e, pc])


func test_an_edge_inside_the_pad_means_no_drag() -> void:
	var pc := _player(FAR)
	var e := _enemy("Voidstalker", FAR + Vector3(-3, 0, 0), pc)
	e.floor_probe = func(x, _z, _y): return x < FAR.x + 1.0
	e._cable_start(pc)
	check(e._cable.is_empty() or e._cable.left <= 0.0, "standing at an edge, there is nothing to drag you toward")
	_clean([e, pc])


func test_voidstalker_obeys_the_bind_rule() -> void:
	var waves: Array = [[{"kind": "Voidstalker", "count": 1}]]
	check(not Encounter.roots_allowed(waves, Enums.Mode.NORMAL), "no Voidstalker in a Bind room on Normal")
	check(Encounter.roots_allowed(waves, Enums.Mode.HARD), "Hard may")
	var p := EnemyProfiles.of("Voidstalker")
	check(float(p.get("bind_time", 1.5)) <= 1.5, "Bind never stacks past 1.5 s")


# --- Prism Sentry --------------------------------------------------------------------------------------

func _mirror(at: Vector3, yaw: float) -> SunMirror:
	var m := SunMirror.new()
	_root().add_child(m)
	m.global_position = at
	m.rotation.y = yaw
	return m


func test_beam_without_mirrors_is_one_leg() -> void:
	var pc := _player(FAR + Vector3(0, 0, -8))
	var s := _enemy("Prism Sentry", FAR, pc)
	var segs := s._prism_segments(s._prism_path(FAR + Vector3(0, 1.3, 0), Vector3(0, 0, -1)))
	eq(segs.size(), 1, "one leg")
	_clean([s, pc])


func test_beam_bounces_off_a_mirror_and_hits_where_the_lane_is() -> void:
	var pc := _player(FAR + Vector3(0, 0, -4))   # on the sight line while it tracks, so the lane locks straight ahead
	var s := _enemy("Prism Sentry", FAR, pc)
	s.rotation.y = 0.0
	var m := _mirror(FAR + Vector3(0, 0, -8), deg_to_rad(-135.0))   # faces back toward +X/+Z: the beam turns east
	var segs := s._prism_segments(s._prism_path(FAR + Vector3(0, 1.3, 0), Vector3(0, 0, -1)))
	eq(segs.size(), 2, "the mirror makes a second leg")
	check(segs[1].d.x > 0.9, "heading east")
	# Fire it: the player stands on the second leg, not the first.
	var before := _telegraphs()
	s._start_special()
	_run(s, func(): return s._track_line != null and s._track_line.locked)
	pc.global_position = FAR + Vector3(10, 0, -8)   # now on the second leg
	_run(s, func(): return s._state == Enemy.State.SPECIAL and not _telegraphs().filter(func(x): return not (x in before)).is_empty(), 100)
	var t: Array = _telegraphs().filter(func(x): return not (x in before))
	check(t.size() >= 1, "red lanes fill (%d)" % t.size())
	var hp := pc.hp
	var beams := Enemy.prism_beams
	if not t.is_empty():
		t[0].landed.emit(t[0].global_position, t[0].length)
	check(pc.hp < hp, "the bounced beam hits you where the lane was drawn")
	eq(Enemy.prism_beams, beams + 1)
	_clean([s, pc, m])


func test_blind_fizzles_the_shot() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6))
	var s := _enemy("Prism Sentry", FAR, pc)
	var before := _telegraphs()
	s._start_special()
	_run(s, func(): return s._track_line != null and s._track_line.locked)
	_run(s, func(): return not _telegraphs().filter(func(x): return not (x in before)).is_empty(), 60)
	var t: Array = _telegraphs().filter(func(x): return not (x in before))
	s.apply_status(Enums.Status.BLIND, 0.0, false, 1.5)
	var hp := pc.hp
	var beams := Enemy.prism_beams
	t[0].landed.emit(t[0].global_position, t[0].length)
	eq(pc.hp, hp, "a blinded Prism Sentry's shot does nothing")
	eq(Enemy.prism_beams, beams)
	_clean([s, pc])


func test_a_mirror_turned_back_sends_the_beam_through_it() -> void:
	var pc := _player(FAR + Vector3(0, 0, -4))
	var s := _enemy("Prism Sentry", FAR, pc)
	var m := _mirror(FAR + Vector3(0, 0, -8), PI)   # face-on: it faces +Z, straight back at the Sentry
	var before := _telegraphs()
	s._start_special()
	_run(s, func(): return s._track_line != null and s._track_line.locked)
	_run(s, func(): return not _telegraphs().filter(func(x): return not (x in before)).is_empty(), 60)
	var t: Array = _telegraphs().filter(func(x): return not (x in before))
	check(not t.is_empty(), "a lane fills")
	var hp := s.hp
	var backs := Enemy.prism_backfires
	t[0].landed.emit(t[0].global_position, t[0].length)
	eq(Enemy.prism_backfires, backs + 1, "the beam came back through it")
	check(s.hp < hp, "it hurts itself")
	eq(s._state, Enemy.State.DAZED, "and is stunned: the opening")
	_clean([s, pc, m])
