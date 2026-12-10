extends TestCase
## Step 40: the Tidepot (the mimic: a hermit in a barnacled urn that waits among real urns,
## sprays a water jet down a line and clams up when pressed), the urns themselves, and where they
## are in the Drowned Spire (GDD 17 F).

const FAR := Vector3(-1250, 0, 1250)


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


func _enemy(at: Vector3, target: Combatant) -> Enemy:
	var e := Enemy.new()
	e.setup("Tidepot", 5, Enums.Variant.NORMAL, 17)
	_root().add_child(e)
	e.global_position = at
	e.target = target
	e.rotation.y = 0.0   # facing -z
	return e


func _telegraphs() -> Array:
	return _root().get_children().filter(func(n): return n is AttackTelegraph)


func _new_telegraphs(before: Array) -> Array:
	return _telegraphs().filter(func(x): return not (x in before))


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.free()
	for t in _telegraphs():
		t.free()


func _run(e: Enemy, done: Callable, steps: int = 80, dt: float = 0.05) -> void:
	for i in steps:
		if done.call():
			return
		e._physics_process(dt)


func _hit(e: Enemy, dmg: int = 5) -> void:
	e.receive({"damage": dmg, "crit": false, "blocked": false})


func test_data_profile_and_moves() -> void:
	check(SliceContent.ENEMIES.has("Tidepot"), "the Tidepot is in the roster")
	check(ModelLibrary.has_recipe(&"tidepot"), "it has a rig")
	check(ModelLibrary.art_path(&"tidepot") != "", "and its Blender model")
	var p := EnemyProfiles.of("Tidepot")
	eq(p.pattern, "mimic")
	eq(p.special, "jet")
	check(float(p.tell) >= 0.6, "the jet has a readable tell")
	check(p.get("no_squad", false), "a mimic keeps to itself")
	for a in ["tp_ready", "tp_snap", "tp_aim", "tp_jet", "tp_clam", "tp_burst", "tp_unfold"]:
		check(EnemyMoves.KEYS.has(a), "%s is keyed" % a)
	for a in ["tp_ready", "tp_aim"]:
		check(a in EnemyMoves.HOLDS, "%s is a held tell" % a)
	for a in ["tp_snap", "tp_jet", "tp_burst"]:
		check(EnemyMoves.CONTACT.has(a), "%s lands on its contact frame" % a)
	eq(EnemyMoves.basic("Tidepot", "emerge", ""), "tp_unfold", "it unfolds out of its urn")
	for snd in ["water_jet", "urn_smash", "pot_gurgle"]:
		check(SfxSynth.SOUNDS.has(snd), "%s is synthesised" % snd)
	check(Tuning.DROP_TABLE.has("urn"), "urns have a drop table")


func test_it_keeps_its_distance() -> void:
	var pc := _player(FAR + Vector3(0, 0, -2.5))
	var e := _enemy(FAR, pc)
	var keep: Array = e.profile.keep
	check(2.5 > e._reach() and 2.5 < float(keep[0]), "(out of snapping reach, inside its keep)")
	e._pattern_mimic(pc.global_position - e.global_position, 2.5, 0.05)
	check(e.velocity.dot(pc.global_position - e.global_position) < 0.0, "too close: it backs away")
	pc.global_position = FAR + Vector3(0, 0, -(float(keep[1]) + 3.0))
	e._pattern_mimic(pc.global_position - e.global_position, float(keep[1]) + 3.0, 0.05)
	check(e.velocity.dot(pc.global_position - e.global_position) > 0.0, "too far: it walks in")
	_free([e, pc])


func test_the_jet_sprays_down_a_line() -> void:
	var pc := _player(FAR + Vector3(0, 0, -4.0))
	var bystander := _player(FAR + Vector3(3.0, 0, -4.0))
	var e := _enemy(FAR, pc)
	e.wall_probe = func(_f, _d, _l): return {}
	var before := _telegraphs()
	e._start_special()
	var t := _new_telegraphs(before)
	eq(t.size(), 1, "a red line")
	eq(t[0].shape, AttackTelegraph.Shape.LINE)
	near(t[0].duration, float(e.profile.tell), 0.001, "filling for its tell")
	var hp := pc.hp
	var hp2 := bystander.hp
	var jets := Enemy.jets
	t[0].landed.emit(t[0].global_position, 0.0)
	check(pc.hp < hp, "you stood in the line: the jet hits")
	check(pc._shove.dot(Vector3(0, 0, -1)) > 1.0, "and pushes you down it")
	eq(bystander.hp, hp2, "off the line: nothing")
	eq(Enemy.jets, jets + 1)
	_run(e, func(): return e._state == Enemy.State.RECOVER)
	near(e._timer, float(e.profile.jet_recover), 0.06, "then it sags, spent: the punish")
	_free([e, pc, bystander])


func test_walls_stop_the_jet() -> void:
	var pc := _player(FAR + Vector3(0, 0, -4.0))
	var e := _enemy(FAR, pc)
	e.wall_probe = func(from: Vector3, _d, _l): return {"position": from + Vector3(0, 0, -3.0), "normal": Vector3.BACK}
	var before := _telegraphs()
	e._start_special()
	var t := _new_telegraphs(before)
	near(t[0].length, 3.0, 0.01, "the line ends at the wall")
	_free([e, pc])


func test_a_run_of_blows_makes_it_clam_up() -> void:
	var pc := _player(FAR + Vector3(0, 0, -1.5))
	var e := _enemy(FAR, pc)
	var n := int(e.profile.clam_hits)
	for i in n - 1:
		_hit(e)
	check(not e.is_clammed(), "a blow or two: it takes them")
	var before := _telegraphs()
	_hit(e)
	check(e.is_clammed(), "a run of %d: it pulls into its urn" % n)
	for from in [Vector3(0, 0, -2), Vector3(2, 0, 0), Vector3(0, 0, 2)]:
		check(e.claw_guards(FAR + from), "blocked from every side (%s)" % from)
	var t := _new_telegraphs(before)
	eq(t.size(), 1, "a red ring fills round it")
	eq(t[0].shape, AttackTelegraph.Shape.CIRCLE)
	var hp := pc.hp
	t[0].landed.emit(t[0].global_position, t[0].radius)
	check(pc.hp < hp and pc._shove.length() > 1.0, "it bursts out: you stayed in the ring")
	_run(e, func(): return e._state != Enemy.State.SPECIAL)
	check(not e.is_clammed() and not e.claw_guards(pc.global_position), "out again, open")
	e._state = Enemy.State.MOVE
	for i in n:
		_hit(e)
	check(not e.is_clammed(), "not again so soon (clam_cd)")
	_free([e, pc])


func test_slow_blows_dont_make_it_clam() -> void:
	var pc := _player(FAR + Vector3(0, 0, -1.5))
	var e := _enemy(FAR, pc)
	for i in int(e.profile.clam_hits) + 1:
		_hit(e)
		e._clam_window = 0.0   # each blow after the window ran out
	check(not e.is_clammed(), "blows spaced out never add up")
	_free([e, pc])


func test_urn_breaks_and_spills() -> void:
	var u := Urn.new()
	_root().add_child(u)
	u.global_position = FAR
	var got: Array = []
	u.smashed.connect(func(x): got.append(x))
	check(u.is_in_group("breakables"), "a melee blow reaches it")
	check(u.strike(), "one blow breaks it")
	eq(got.size(), 1, "and it spills (the scene drops coins)")
	check(not u.is_in_group("breakables") and not u.strike(), "only once")
	u.free()


func test_a_tidepot_waits_among_the_urns() -> void:
	var pc := _player(FAR + Vector3(12, 0, 0))
	var made: Array = []
	var dropped: Array = []
	var m := SpawnStyle.lurk(_root(), "unfold", FAR, func(at: Vector3) -> Enemy:
		var e := Enemy.new()
		e.setup("Tidepot", 3, Enums.Variant.NORMAL, 5)
		_root().add_child(e)
		e.global_position = at
		made.append(e)
		return e, 1, &"", "urn")
	m.loot = func(at: Vector3): dropped.append(at)
	check(m._prop.get_node_or_null("UrnLook/Lip") != null, "it looks just like an urn")
	m._process(0.3)
	var y0: float = m._drip.position.y
	m._process(0.3)
	check(m._drip.position.y < y0, "but brine drips down its side (the tell you can learn)")
	check(m.is_in_group("breakables"), "and you can strike it like an urn")
	check(m.strike(), "strike it first")
	check(not m.is_waiting() and not m.is_in_group("breakables"), "it wakes")
	for i in 30:
		m._process(0.05)
	eq(made.size(), 1, "and unfolds: a Tidepot")
	check(made[0].is_emerging(), "with a punish window")
	near(made[0]._timer, SpawnStyle.STRUCK_PUNISH, 0.06, "a longer one: you saw it first")
	made[0].receive({"damage": 99999, "crit": false, "blocked": false})
	eq(dropped.size(), 1, "it drops what it was hiding")
	_free(made + [pc, m])


func test_the_spire_hides_them_in_its_branches() -> void:
	var d := DrownedSpire.new()
	d._build()
	var total := 0
	for room in DrownedSpire.URNS:
		total += (DrownedSpire.URNS[room] as Array).size()
	eq(d.urns.size(), total, "every urn placed")
	eq(d.mimics.size(), 2, "two Tidepots")
	check(DrownedSpire.MIMICS.has("c") and DrownedSpire.MIMICS.has("d"), "in the chest room and the treasure dead end")
	check(not DrownedSpire.MIMICS.has("n"), "the secret nook's urns are all real")
	for room in DrownedSpire.MIMICS:
		var spots: Array = DrownedSpire.URNS[room].duplicate()
		spots.append(DrownedSpire.MIMICS[room])
		for i in spots.size():
			var o: Vector3 = spots[i]
			check(absf(o.x) <= 6.3 and absf(o.z) <= 6.3, "%s: inside the room (15 m), off the walls" % room)
			for j in range(i + 1, spots.size()):
				check(o.distance_to(spots[j]) >= 1.1, "%s: urns stand apart" % room)
	var clear := d._keep_clear()
	for m in d.mimics:
		check(clear.has(m.position), "dressing keeps clear of the mimic")
	check(d.route().filter(func(w): return w.get("action", "") == "urns").size() == 3, "the bot smashes each cluster")
	for c in d.chests:
		for m in d.mimics:
			check(c.position.distance_to(m.position) > SpawnStyle.WAKE + 0.5, "opening a chest doesn't wake it")
	d.free()
