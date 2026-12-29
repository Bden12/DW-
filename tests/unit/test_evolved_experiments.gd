extends TestCase
## Step 222 (plan row R3-07): the evolved experiments. Voltoad (shock puddle, conducting tongue, charged
## croak), Splicerling (MP drain, conductive, specimen tanks), Cablestalker (conduit travel, cable snare
## and drag that stops at a laser's warn line), and region 3's recipe set (+25% budget).

const FAR := Vector3(-1450, 0, 1450)
const KINDS := ["Voltoad", "Splicerling", "Cablestalker"]


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _enemy(kind: String, at: Vector3, target: Combatant, level: int = 40) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, level, Enums.Variant.NORMAL, 17)
	_root().add_child(e)
	e.global_position = at
	e.target = target
	e.rotation.y = 0.0
	e.wall_probe = func(_f, _d, _l): return {}
	return e


func _clean(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.free()
	for n in _root().get_children():
		if n is FloorHazard or n is AttackTelegraph or n is LaserHazard or n is EggCluster:
			n.free()
	Enemy._grab_free_at.clear()


# --- Data, profiles, assets -------------------------------------------------------------------

func test_profiles_and_assets() -> void:
	var parents := {"Voltoad": "Gloomtoad", "Splicerling": "Leechling", "Cablestalker": "Rootstalker"}
	for k in KINDS:
		eq(EnemyProfiles.DATA[k].base, parents[k], "%s evolves %s" % [k, parents[k]])
		eq(EnemyProfiles.family(k), &"experiment", "%s is an experiment" % k)
		check(EnemyProfiles.is_experiment(k), "%s: the Burn x1.5 family" % k)
		eq(SliceContent.ENEMIES[k].element, Enums.Element.THUNDER, "%s is Thunder" % k)
		var p: String = parents[k]
		check(SliceContent.ENEMIES[k].stats[0] > SliceContent.ENEMIES[p].stats[0], "%s has more HP than its parent" % k)
		check(Encounter.ROLES.has(k) and k in Encounter.REGION3_KINDS, "%s is a role and a region 3 kind" % k)
		check(ModelLibrary.has_recipe(ModelLibrary.id_for(k)), "%s has a rig" % k)
		check(ModelLibrary.art_path(ModelLibrary.id_for(k)) != "", "%s has a Blender model" % k)
		check(CompendiumText.ENEMY_TEXT.has(k), "%s has compendium text" % k)
		var mv: Dictionary = EnemyProfiles.of(k).moves
		for from in mv:
			check(EnemyMoves.KEYS.has(mv[from]), "%s: move %s exists" % [k, mv[from]])
		for snd in EnemyProfiles.of(k).get("sounds", {}).values():
			check(SfxSynth.SOUNDS.has(snd), "%s: sound %s exists" % [k, snd])
	eq(Encounter.role("Voltoad"), "brute")
	eq(Encounter.role("Splicerling"), "swarm")
	eq(Encounter.role("Cablestalker"), "emerger")
	eq(EnemyProfiles.of("Voltoad").special, "leap", "the parent's brain")
	check("vt_croak" in EnemyMoves.HOLDS, "the croak is a held tell")


# --- Voltoad ------------------------------------------------------------------------------------

func test_voltoad_flop_leaves_a_shock_puddle() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6))
	var e := _enemy("Voltoad", FAR, pc)
	e._on_flop(FAR + Vector3(0, 0, -6), 2.0)
	var puddles: Array = (Engine.get_main_loop() as SceneTree).get_nodes_in_group(&"shock_puddles")
	eq(puddles.size(), 1, "one shock puddle")
	check(puddles[0].kind == FloorHazard.Kind.TOXIC and puddles[0].charged, "a charged pool, not a toxic one")
	check(not Enemy.in_puddle(_player(FAR + Vector3(30, 0, 0))), "far from it is not in it")
	_clean([e, pc])


func test_puddle_adds_shock_after_the_warning() -> void:
	var pc := _player(FAR)
	var h := FloorHazard.shock_puddle(FAR, 1.8, 9.0)
	_root().add_child(h)
	h.global_position = FAR
	check(Enemy.in_puddle(pc), "standing in it")
	for i in 40:
		h.advance(0.05)
	check(pc.statuses.stacks(Enums.Status.SHOCK) >= 1, "Shock after the warning (%d)" % pc.statuses.stacks(Enums.Status.SHOCK))
	check(not pc.statuses.has(Enums.Status.POISON), "no Poison from a shock puddle")
	_clean([pc, h])


func test_tongue_conducts_in_a_puddle() -> void:
	var pc := _player(FAR + Vector3(0, 0, -7))
	var h := FloorHazard.shock_puddle(FAR + Vector3(0, 0, -7), 1.8, 9.0)
	_root().add_child(h)
	h.global_position = FAR + Vector3(0, 0, -7)
	var e := _enemy("Voltoad", FAR, pc)
	e._tongue_owed = true
	e._state = Enemy.State.SPECIAL
	e._tongue(0.1)
	for i in 6:
		e._physics_process(0.05)
	check(pc.statuses.stacks(Enums.Status.SHOCK) >= 2, "two Shock stacks from a tongue landing in a puddle (%d)" % pc.statuses.stacks(Enums.Status.SHOCK))
	_clean([e, pc, h])


func test_tongue_outside_a_puddle_does_not_conduct() -> void:
	var pc := _player(FAR + Vector3(0, 0, -7))
	var e := _enemy("Voltoad", FAR, pc)
	e._state = Enemy.State.SPECIAL
	e._tongue(0.1)
	for i in 6:
		e._physics_process(0.05)
	eq(pc.statuses.stacks(Enums.Status.SHOCK), 0, "no puddle, no Shock")
	_clean([e, pc])


func test_croak_arcs_between_puddles() -> void:
	var pc := _player(FAR + Vector3(0, 0, -5))   # on the line from the toad to the puddle
	pc.progress.level = 40   # the toad's level: a Lv 1 player dies of its croak since step 570's harder regulars, and the dead take no Shock
	pc.recompute_stats(true)
	var h := FloorHazard.shock_puddle(FAR + Vector3(0, 0, -10), 1.8, 9.0)
	_root().add_child(h)
	h.global_position = FAR + Vector3(0, 0, -10)
	var e := _enemy("Voltoad", FAR, pc)
	e._croak_turn = int(EnemyProfiles.of("Voltoad").croak_every) - 1
	var lines_before := _root().get_children().filter(func(n): return n is AttackTelegraph).size()
	e._toad_special(1.0)
	var lines_after := _root().get_children().filter(func(n): return n is AttackTelegraph).size()
	check(lines_after > lines_before, "red lines drawn first")
	var hp0 := pc.hp
	for i in 60:
		e._physics_process(0.05)
	check(pc.hp < hp0, "standing on the line hurts")
	check(pc.statuses.stacks(Enums.Status.SHOCK) >= 1, "and shocks")
	check(Enemy.volt_croaks >= 1, "counted")
	_clean([e, pc, h])


func test_croak_waits_for_a_puddle() -> void:
	var pc := _player(FAR + Vector3(0, 0, -8))
	var e := _enemy("Voltoad", FAR, pc)
	e._croak_turn = int(EnemyProfiles.of("Voltoad").croak_every) - 1
	var before := Enemy.volt_croaks
	e._toad_special(1.0)
	eq(Enemy.volt_croaks, before, "no puddle, no croak (it leaps instead)")
	_clean([e, pc])


# --- Splicerling ------------------------------------------------------------------------------

func test_splicerling_drains_mp_and_conducts() -> void:
	var pc := _player(FAR)
	pc.caster.max_mp = 100.0
	pc.caster.mp = 100.0
	var e := _enemy("Splicerling", FAR + Vector3(0, 0, -2), pc)
	check(Latch.attach(e, pc) >= 0, "latched")
	e._latch_host = pc
	e._drain_t = 0.0
	e._latch_step(0.05)
	check(pc.caster.mp < 100.0, "MP drained (%.1f)" % pc.caster.mp)
	check(pc.has_meta(&"conductive_until"), "and you are conductive")
	Enemy.shock_player(pc, 1)
	check(pc.statuses.stacks(Enums.Status.SHOCK) >= 1, "a Shock stack lands")
	var plain := _player(FAR + Vector3(40, 0, 0))
	Enemy.shock_player(plain, 1)
	check(pc.statuses.stacks(Enums.Status.SHOCK) >= plain.statuses.stacks(Enums.Status.SHOCK), "conductive counts at least as many")
	Latch.detach(e, pc)
	e._latch_host = null
	_clean([e, pc, plain])


func test_leechling_does_not_drain_mp() -> void:
	check(not EnemyProfiles.of("Leechling").has("drain_mp"), "region 2's leech takes HP only")


func test_specimen_tank_drains_then_hatches() -> void:
	var tank := EggCluster.place_tank(_root(), FAR, 4, 40)
	eq(tank.style, "tank")
	eq(tank.kind, "Splicerling", "it hatches Splicerlings")
	tank.arm()
	check(absf(tank.pulse_left() - EggCluster.TANK_DRAIN) < 0.01, "a cracked tank drains over %.0f s" % EggCluster.TANK_DRAIN)
	tank.advance(5.0)
	check(tank.phase == EggCluster.Phase.PULSING, "still draining at 5 s")
	check(tank.smash(), "smashed before it drains")
	eq(tank.phase, EggCluster.Phase.SMASHED, "nothing hatches")
	var t2 := EggCluster.place_tank(_root(), FAR + Vector3(5, 0, 0), 3, 40)
	t2.arm()
	var hatched := {"n": 0}
	t2.hatched.connect(func(_c, _e): hatched.n += 1)
	t2.advance(16.0)
	eq(hatched.n, 1, "it hatches when the drain runs out")
	var eggs := EggCluster.place(_root(), FAR + Vector3(10, 0, 0), "Leechling", 3, 1)
	eggs.arm()
	check(absf(eggs.pulse_left() - EggCluster.PULSE_TIME) < 0.01, "swamp eggs keep their 2 s pulse")
	for n in _root().get_children():
		if n is Enemy or n is SpawnStyle:
			n.free()
	_clean([])


# --- Cablestalker -------------------------------------------------------------------------------

func test_cablestalker_profile() -> void:
	var p := EnemyProfiles.of("Cablestalker")
	eq(p.pattern, "stalk")
	eq(p.under_style, "conduit")
	eq(p.snare_style, "cable")
	check(p.drag_dist >= 3.0 and p.drag_dist <= 6.0, "a few metres")


func test_cable_snare_binds_then_drags_toward_the_pack() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6))
	var e := _enemy("Cablestalker", FAR, pc)
	var mate := _enemy("Gristlehop", FAR + Vector3(0, 0, -14), pc)   # the pack, farther on from the player
	e._set_buried(true)
	e._cable_start(pc)
	check(not e._cable.is_empty(), "a drag begins")
	e._cable_step(0.05)
	check(pc._shove.z < 0.0, "shoved toward the pack (-z)")
	for i in 80:
		if e._cable.is_empty():
			break
		e._cable_step(0.05)
	check(e._cable.is_empty(), "the drag ends")
	_clean([e, mate, pc])


func test_drag_stops_at_a_lasers_warn_line() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6))
	var gate := LaserHazard.gate(FAR + Vector3(-6, 0, -9), 0.0, 12.0)   # a live beam across z = -9
	_root().add_child(gate)
	gate.global_position = FAR + Vector3(-6, 0, -9)
	gate._t = gate.gate_dead() + LaserHazard.GATE_WARN + 0.1   # in its live window
	gate.advance(0.0)
	check(gate.danger_near(Vector2(FAR.x, FAR.z - 9.0), 0.5), "the line is dangerous")
	check(not gate.danger_near(Vector2(FAR.x, FAR.z - 3.0), 0.5), "six metres off is not")
	var e := _enemy("Cablestalker", FAR, pc)
	e._cable_start(pc)
	check(not e._cable.is_empty() and e._cable.goal.distance_to(Vector2(FAR.x, FAR.z - 9.0)) < 1.0, "it drags toward the laser")
	var frames := 0
	while not e._cable.is_empty() and frames < 200:
		e._cable_step(0.05)
		pc.global_position += pc._shove * 0.05   # unit tests move no bodies: apply the shove by hand
		pc._shove = Vector3.ZERO
		frames += 1
	var d: float = absf(pc.global_position.z - (FAR.z - 9.0))
	check(d > 0.8, "it stops short of the beam, %.2f m from it" % d)
	check(not gate.danger_near(Vector2(pc.global_position.x, pc.global_position.z), 0.3), "never ends inside a live laser")
	_clean([e, pc, gate])


# --- Rules: bind and laser rooms, region 3's set ---------------------------------------------

func test_cablestalker_stays_out_of_bind_and_laser_rooms_on_normal() -> void:
	var waves := [[{"kind": "Cablestalker", "count": 1}, {"kind": "Gristlehop", "count": 1}]]
	check(not Encounter.roots_allowed(waves, Enums.Mode.NORMAL), "no Cablestalker with a Bind hazard on Normal")
	check(not Encounter.lasers_allowed(waves, Enums.Mode.NORMAL), "nor in a laser room on Normal")
	check(Encounter.roots_allowed(waves, Enums.Mode.HARD) and Encounter.lasers_allowed(waves, Enums.Mode.HARD), "Hard allows both")
	check(Encounter.lasers_allowed([[{"kind": "Voltoad", "count": 1}]], Enums.Mode.NORMAL), "a Voltoad may fight under lasers")


func test_region3_recipe_set() -> void:
	var set := Encounter.recipe_set("aetherworks")
	check(set.packs.size() >= 5, "packs in reading order")
	check(absf(Encounter.set_budget("aetherworks", Enums.Mode.NORMAL) - Encounter.budget(Enums.Mode.NORMAL) * 1.25) < 0.001, "+25% budget")
	check(absf(Encounter.set_budget("gloamfen", Enums.Mode.NORMAL) - Encounter.budget(Enums.Mode.NORMAL)) < 0.001, "region 2 unchanged")
	var met := {}
	var swarm_counts: Array = []
	for id in Encounter.set_ids("aetherworks"):
		check(id.begins_with("aw_"), "%s is region 3's" % id)
		for k in Encounter.kinds_of(id):
			met[k] = true
			check(Encounter.ROLES.has(k), "%s: %s is a known kind" % [id, k])
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for w in Encounter.waves(id, rng, Enums.Mode.NORMAL, set.affinity):
			check(Encounter.wave_cost(w) <= Encounter.set_budget("aetherworks", Enums.Mode.NORMAL) + 0.5,
				"%s fits the +25%% budget (%.1f)" % [id, Encounter.wave_cost(w)])
			for e in w:
				if e.kind == "Splicerling":
					swarm_counts.append(int(e.count))
	for k in KINDS:
		check(met.has(k), "%s is cast somewhere in the set" % k)
	check(swarm_counts.max() >= 8 and swarm_counts.max() <= 12, "Splicerling packs of 8-12 (%s)" % str(swarm_counts.max()))
	# Attack slots are unchanged: the tokens in EnemyProfiles are not touched by the set.
	check(EnemyProfiles.of("Splicerling").no_squad, "the swarm keeps the parent's slot rules")
