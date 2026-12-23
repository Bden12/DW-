extends TestCase
## Step 125 (PLAN-region2): evolved kinds 1. `base` inheritance in EnemyProfiles, the Sporewing
## (evolved Stormwing: spore bombs along its dive, a spore rain) and the Hollowstump (evolved
## Tidepot: a poison spit, a root lane, roots bursting round it when pressed).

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


func _clouds() -> Array:
	return _root().get_children().filter(func(n): return n is FloorHazard)


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.free()
	for t in _telegraphs():
		t.free()
	for c in _clouds():
		c.free()


func _run(e: Enemy, done: Callable, steps: int = 120, dt: float = 0.05) -> void:
	for i in steps:
		if done.call():
			return
		e._physics_process(dt)
		if e.global_position.y < FAR.y:   # no floor in this world: held at the ground's height, or step 443 puts a faller back mid-dive
			e.global_position.y = FAR.y
			e.velocity.y = 0.0


func test_base_inheritance() -> void:
	eq(EnemyProfiles.base_of("Sporewing"), "Stormwing")
	eq(EnemyProfiles.base_of("Hollowstump"), "Tidepot")
	eq(EnemyProfiles.base_of("Stormwing"), "", "a kind of its own has no base")
	eq(EnemyProfiles.lineage("Sporewing"), ["Stormwing", "Sporewing"])
	var sp := EnemyProfiles.of("Sporewing")
	eq(sp.pattern, "orbit", "it runs its parent's pattern")
	eq(sp.special, "dive", "and its parent's special")
	eq(sp.cross_range, EnemyProfiles.of("Stormwing").cross_range, "keys it doesn't set come from the parent")
	check(float(sp.tell) != float(EnemyProfiles.of("Stormwing").tell) or sp.dive_speed != EnemyProfiles.of("Stormwing").dive_speed,
		"its own numbers win")
	check(sp.get("dive_spores", false), "and its own keys are there")
	check(not EnemyProfiles.of("Stormwing").has("dive_spores"), "the parent is untouched")
	check(not EnemyProfiles.DATA["Stormwing"].has("base"), "and has no base")
	eq(EnemyProfiles.lookup("Hollowstump").pattern, "mimic", "lookup resolves too")
	check(not EnemyProfiles.is_commander("Sporewing"), "flags resolve through the base")
	eq(EnemyProfiles.of("Gristlehop"), EnemyProfiles.DATA["Gristlehop"], "a plain kind's profile is its DATA entry")
	for k in ["Sporewing", "Hollowstump"]:
		var p := EnemyProfiles.of(k)
		for from in p.moves:
			check(EnemyMoves.KEYS.has(p.moves[from]), "%s: %s is keyed" % [k, p.moves[from]])
			check(EnemyMoves.KEYS[p.moves[from]] != EnemyMoves.KEYS.get(from), "%s: its own move, not %s" % [k, from])
		for snd in p.get("sounds", {}).values():
			check(SfxSynth.SOUNDS.has(snd), "%s: %s is synthesised" % [k, snd])


func test_data_sits_above_the_parent() -> void:
	for pair in [["Sporewing", "Stormwing"], ["Hollowstump", "Tidepot"]]:
		var d: Dictionary = SliceContent.ENEMIES[pair[0]]
		var b: Dictionary = SliceContent.ENEMIES[pair[1]]
		eq(d.role, b.role, "%s keeps its parent's role" % pair[0])
		eq(d.element, Enums.Element.DARK, "%s is Dark (poison)" % pair[0])
		for i in d.stats.size():
			check(float(d.stats[i]) >= float(b.stats[i]) and float(d.growth[i]) >= float(b.growth[i]),
				"%s stat %d at least its parent's" % [pair[0], i])
		eq(Encounter.role(pair[0]), Encounter.role(pair[1]), "and its parent's pack role")
		var e := Enemy.new()
		e.setup(pair[0], 16, Enums.Variant.NORMAL, 3)
		var p := Enemy.new()
		p.setup(pair[1], 16, Enums.Variant.NORMAL, 3)
		check(e.max_hp > p.max_hp, "%s has more HP than its parent at the same level (%d vs %d)" % [pair[0], e.max_hp, p.max_hp])
		check(ModelLibrary.has_recipe(ModelLibrary.id_for(pair[0])), "%s has a rig" % pair[0])
		check(ModelLibrary.art_path(ModelLibrary.id_for(pair[0])) != "", "%s has its Blender model" % pair[0])
		check(CompendiumText.ENEMY_TEXT.has(pair[0]), "%s has compendium text" % pair[0])
		e.free()
		p.free()
	for a in ["sp_rear", "hs_ready", "hs_aim", "hs_dig"]:
		check(a in EnemyMoves.HOLDS, "%s is a held tell" % a)
	for a in ["sp_spit", "hs_snap", "hs_spit", "hs_burst"]:
		check(EnemyMoves.CONTACT.has(a), "%s lands on its contact frame" % a)
	eq(EnemyMoves.basic("Sporewing", "shot", ""), "sp_spit")
	eq(EnemyMoves.basic("Hollowstump", "emerge", ""), "hs_unfold")
	for snd in ["spore_drop", "stump_creak", "poison_spit", "root_burst"]:
		check(SfxSynth.SOUNDS.has(snd), "%s is synthesised" % snd)


func test_the_dive_sows_spore_bombs() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6.0))
	var e := _enemy("Sporewing", FAR, pc)
	var before := _telegraphs()
	e._dive(1.0, false)
	var line := _new_telegraphs(before)
	eq(line.size(), 1, "a red line first")
	_run(e, func(): return e._state == Enemy.State.TRAVEL)
	_run(e, func(): return e._state != Enemy.State.TRAVEL)
	var circles := _new_telegraphs(before).filter(func(t): return t.shape == AttackTelegraph.Shape.CIRCLE)
	eq(circles.size(), int(e.profile.spore_count), "a bomb at each step of the dive")
	near(circles[0].duration, float(e.profile.spore_bloom), 0.001, "each a red circle that fills before it blooms")
	var bombs := Enemy.spore_bombs
	var clouds := _clouds().size()
	for c in circles:
		c.landed.emit(c.global_position, c.radius)
	eq(Enemy.spore_bombs, bombs + circles.size(), "every bomb blooms")
	eq(_clouds().size(), clouds + circles.size(), "into a poison cloud")
	_free([e, pc])


func test_a_stagger_stops_the_bombs() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6.0))
	var e := _enemy("Sporewing", FAR, pc)
	var before := _telegraphs()
	e._dive(1.0, false)
	_run(e, func(): return e._state == Enemy.State.TRAVEL)
	e.stun(1.0)
	_run(e, func(): return false, 20)
	var circles := _new_telegraphs(before).filter(func(t): return t.shape == AttackTelegraph.Shape.CIRCLE)
	check(circles.size() < int(e.profile.spore_count), "knocked out of its dive, it drops no more (%d)" % circles.size())
	_free([e, pc])


func test_sporewings_cross_with_their_own_kind() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6.0))
	var e := _enemy("Sporewing", FAR, pc)
	var storm := _enemy("Stormwing", FAR + Vector3(2, 0, 0), pc)
	var spore := _enemy("Sporewing", FAR + Vector3(4, 0, 0), pc)
	for x in [storm, spore]:
		x._state = Enemy.State.MOVE
	var partners := e._free_allies(e.kind, 14.0, 1)
	eq(partners.size(), 1)
	check(partners[0] == spore, "its partner is the other Sporewing, never a Stormwing")
	_free([e, storm, spore, pc])


func test_every_third_special_is_a_spore_rain() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6.0))
	var e := _enemy("Sporewing", FAR, pc)
	e._rain_turn = int(e.profile.rain_every) - 1
	var before := _telegraphs()
	e._start_special()
	var t := _new_telegraphs(before)
	eq(t.size(), int(e.profile.rain_count), "a red circle per bomb")
	check(t.all(func(x): return x.shape == AttackTelegraph.Shape.CIRCLE), "all circles, no dive line")
	check(t.any(func(x): return Vector2(x.global_position.x - pc.global_position.x, x.global_position.z - pc.global_position.z).length() < 0.1),
		"one on you")
	_free([e, pc])


func test_the_spit_poisons() -> void:
	var pc := _player(FAR + Vector3(0, 0, -4.0))
	var e := _enemy("Hollowstump", FAR, pc)
	var before := _telegraphs()
	e._start_special()
	var t := _new_telegraphs(before)
	eq(t.size(), 1, "a red line")
	var hp := pc.hp
	t[0].landed.emit(t[0].global_position, 0.0)
	check(pc.hp < hp, "the spit hits")
	check(pc.statuses.has(Enums.Status.POISON), "and poisons")
	var share: float = Tuning.STATUSES[Enums.Status.POISON].share
	near(float(pc.statuses.active[Enums.Status.POISON].dps[0]), (hp - pc.hp) * share, 0.01,
		"the poison follows the damage dealt, not raw strength")
	_free([e, pc])


func test_every_third_special_is_a_root_lane() -> void:
	var pc := _player(FAR + Vector3(0, 0, -4.0))
	var e := _enemy("Hollowstump", FAR, pc)
	e.wall_probe = func(from: Vector3, _d, _l): return {"position": from + Vector3(0, 0, -6.0), "normal": Vector3.BACK}
	e._roots_turn = int(e.profile.roots_every) - 1
	var before := _telegraphs()
	e._start_special()
	var t := _new_telegraphs(before)
	eq(t.size(), 1, "a red lane")
	eq(t[0].shape, AttackTelegraph.Shape.LINE)
	check(t[0].length < float(e.profile.roots_length), "stopped short of the wall")
	near(t[0].duration, float(e.profile.roots_tell), 0.001, "filling for its own tell")
	var bursts := Enemy.root_bursts
	t[0].landed.emit(t[0].global_position, 0.0)
	eq(Enemy.root_bursts, bursts + 1)
	check(pc.statuses.has(Enums.Status.BIND), "the roots bind you")
	var want := float(e.profile.bind_time) * StatusEffects.duration_mult(pc.stats.get_res(Enums.Element.GROUND))
	near(float(pc.statuses.active[Enums.Status.BIND].timers[0]), want, 0.01, "for bind_time, not Tuning's 1.5 s")
	_free([e, pc])


func test_pressed_it_bursts_roots_instead_of_clamming() -> void:
	var pc := _player(FAR + Vector3(0, 0, -1.5))
	var e := _enemy("Hollowstump", FAR, pc)
	var before := _telegraphs()
	var clams := Enemy.clams
	for i in int(e.profile.clam_hits):
		e.receive({"damage": 5, "crit": false, "blocked": false})
	eq(Enemy.clams, clams, "no clam-up")
	check(not e.is_clammed() and not e.claw_guards(FAR + Vector3(0, 0, -2)), "and no guard: blows still land")
	var t := _new_telegraphs(before)
	eq(t.size(), 1, "a red ring fills round it")
	eq(t[0].shape, AttackTelegraph.Shape.CIRCLE)
	t[0].landed.emit(t[0].global_position, t[0].radius)
	check(pc.statuses.has(Enums.Status.BIND), "inside the ring: bound")
	_free([e, pc])
