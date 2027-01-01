extends TestCase
## E2: the Sluiceguard room spawns 1 + int(mode) Sluiceguards together. Step 240: each rises with a
## retinue (a Warden or Mender bound to it, an Elite and a Rare), and the room has geyser vents.

const FAR := Vector3(-900, 0, -900)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _guards(wave: Array) -> Array:
	return wave.filter(func(e): return e.kind == "Sluiceguard")


func test_count_per_mode() -> void:
	for m in [Enums.Mode.NORMAL, Enums.Mode.HARD, Enums.Mode.VERY_HARD]:
		var wave := DrownedSpire.sluice_wave(m)
		eq(_guards(wave).size(), 1 + int(m), "Sluiceguards for mode %d" % m)
		eq(wave.size(), 3 * (1 + int(m)) + DrownedSpire.SLUICE_ELITE_COUNT[m], "each guard brings two, and some an Elite (step 704)")
	eq(DrownedSpire.SLUICE_ELITE_COUNT, [1, 2, 2, 2], "an Elite on Normal too (step 715, owner)")


func test_each_guard_brings_an_underling_and_a_rare_and_two_an_elite() -> void:
	var rng := RandomNumberGenerator.new()
	for s in [1, 7, 42]:
		rng.seed = s
		var wave := DrownedSpire.sluice_wave(Enums.Mode.VERY_HARD, rng)
		var under := wave.filter(func(e): return Encounter.role(e.kind) == "underling")
		var elites := wave.filter(func(e): return e.kind != "Sluiceguard" and e.variant == Enums.Variant.ELITE)
		var rares := wave.filter(func(e): return e.variant == Enums.Variant.RARE)
		eq(under.size(), 3, "one Warden or Mender per guard")
		eq(elites.size(), 2, "the first two guards bring an Elite")
		eq(rares.size(), 3, "one Rare per guard")
		for e in elites + rares:
			check(e.kind in DrownedSpire.SLUICE_ELITES + DrownedSpire.SLUICE_RARES, "a Spire regular: %s" % e.kind)
		for e in under + elites + rares:
			eq(e.get("style", ""), "rise", "the retinue rises out of the flood")


func test_spots_inside_room_and_guards_apart() -> void:
	var wave := DrownedSpire.sluice_wave(Enums.Mode.VERY_HARD)
	for e in wave:
		check(absf(e.at.x) <= 10.0 and absf(e.at.z) <= 10.0, "inside the 25 m room")
	var g := _guards(wave)
	for i in g.size():
		for j in range(i + 1, g.size()):
			check(g[i].at.distance_to(g[j].at) >= 5.0, "guards apart")
	for v in DrownedSpire.SLUICE_VENTS:
		for e in wave:
			check(v.distance_to(e.at) > FloorHazard.GEYSER_RADIUS + 1.0, "nothing rises on a vent")


func test_a_sluiceguard_takes_an_underling_without_commanding() -> void:
	check(EnemyProfiles.leads_underling("Sluiceguard"), "the profile says it leads one")
	check(not EnemyProfiles.is_commander("Sluiceguard"), "but it is no commander")
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = FAR + Vector3(0, 0, 30)
	var g := SliceContent.make_enemy("Sluiceguard")
	g.setup("Sluiceguard", 5, Enums.Variant.NORMAL, 9, Enums.Mode.NORMAL)
	_root().add_child(g)
	g.global_position = FAR
	var w := SliceContent.make_enemy("Warden")
	w.setup("Warden", 5, Enums.Variant.NORMAL, 9, Enums.Mode.NORMAL)
	_root().add_child(w)
	w.global_position = FAR + Vector3(0, 0, -3)
	for e in [g, w]:
		e.target = pc
	check(g.squad == null, "no squad, no orders")
	w._bind_tick(1.0)
	check(w.leader_enemy() == g and g.shielded(), "the Warden binds and shields it")
	var hp0 := g.hp
	g.receive({"damage": 50, "crit": false, "blocked": false})
	eq(g.hp, hp0, "nothing gets through while the Warden lives")
	w.receive({"damage": 99999, "crit": false, "blocked": false})
	check(not g.shielded(), "the Warden falls: the shield lifts")
	# A Mender heals the mini-boss it serves (at half rate), no other boss.
	var m := SliceContent.make_enemy("Mender")
	m.setup("Mender", 5, Enums.Variant.NORMAL, 9, Enums.Mode.NORMAL)
	_root().add_child(m)
	m.global_position = FAR + Vector3(0, 0, -3)
	g.hp = g.max_hp * 0.5
	m.mender_pulse()
	near(g.hp, g.max_hp * 0.5, 0.01, "an unbound Mender leaves a mini-boss alone")
	g.underling = null
	Enemy.bind_underling(g, m)
	m.mender_pulse()
	near(g.hp - g.max_hp * 0.5, g.max_hp * Tuning.MENDER_HEAL * Tuning.MENDER_BOSS_MULT, 1.0, "its own Mender heals it")
	for n in [g, w, m, pc]:
		if is_instance_valid(n):
			n.free()
	for n in _root().get_children():
		if n is Tether or n is AttackTelegraph or (n is MeshInstance3D and n.mesh is TorusMesh):
			n.free()
