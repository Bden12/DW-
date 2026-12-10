extends TestCase
## Step 46 (combat overhaul D): on-death effects (GDD 08). A Rustcarapace falls, blinks red while
## a red ring fills, then bursts; a Mirebulb pops into the spore trap's poison cloud. Players only,
## a share of max HP cut by resistance, the warning first; spread out when several die together.

const FAR := Vector3(-1450, 0, 1450)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _enemy(kind: String, at: Vector3, variant: Enums.Variant = Enums.Variant.NORMAL) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 5, variant, 13)
	_root().add_child(e)
	e.global_position = at
	return e


func _kill(e: Enemy) -> void:
	e.receive({"damage": 999999.0, "crit": false, "blocked": false}, null)


func _effects() -> Array:
	# Only this test's (other tests' kills leave theirs in the root too).
	return _root().get_children().filter(func(n): return n is DeathEffect and not n.is_queued_for_deletion() \
		and n.position.distance_to(FAR) < 200.0)


func _telegraphs() -> Array:
	return _root().get_children().filter(func(n): return n is AttackTelegraph)


func _clouds() -> Array:
	return _root().get_children().filter(func(n): return n is FloorHazard and n.one_shot)


func _cleanup(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.free()
	for group in [_effects(), _telegraphs(), _clouds(),
			_root().get_children().filter(func(n): return n.name.begins_with("Corpse"))]:
		for n in group:
			if is_instance_valid(n):
				n.free()


func test_data_moves_and_sounds() -> void:
	for k in ["Rustcarapace", "Mirebulb"]:
		var d: Dictionary = EnemyProfiles.of(k).get("death", {})
		check(not d.is_empty(), "%s has an on-death effect" % k)
		check(float(d.tell) >= 0.6, "%s's death has a readable tell" % k)
		check(d.fuse in EnemyMoves.HOLDS, "its fuse is a held tell")
		check(EnemyMoves.CONTACT.has(d.pop), "its pop has a contact frame")
		check(d.fuse in EnemyMoves.DEATH and d.pop in EnemyMoves.DEATH, "a corpse may play them")
		check(SfxSynth.SOUNDS.has(d.sound), "its sound is synthesised")
	eq(EnemyProfiles.of("Rustcarapace").death.effect, "burst")
	eq(EnemyProfiles.of("Mirebulb").death.effect, "spores")
	# Only these two: every enemy bursting would be noise (the user's call).
	for k in SliceContent.ENEMIES.keys():
		if not k in ["Rustcarapace", "Mirebulb"]:
			check(not EnemyProfiles.of(k).has("death"), "%s has no death effect" % k)


func test_rustcarapace_falls_then_warns_then_bursts() -> void:
	var pc := _player(FAR + Vector3(1.0, 0, 0))
	var far_pc := _player(FAR + Vector3(9.0, 0, 0))
	var e := _enemy("Rustcarapace", FAR)
	_kill(e)
	check(e.is_queued_for_deletion(), "the enemy itself goes at once")
	var fx := _effects()
	eq(fx.size(), 1, "a death effect where it died")
	var d: DeathEffect = fx[0]
	check(is_instance_valid(d.model), "it works from the corpse's model")
	eq(d.model.current_action(), "die", "first it falls")
	var corpse := d.model.get_parent()
	check(corpse.find_children("*", "CollisionObject3D", true, false).is_empty(), "the corpse blocks nobody")
	check(_telegraphs().is_empty(), "no ring while it falls")
	d.advance(float(d.spec.settle) + 0.01)
	eq(_telegraphs().size(), 1, "then the red ring")
	eq(d.model.current_action(), d.spec.fuse, "while it holds its fuse")
	near(_telegraphs()[0].radius, float(d.spec.radius), 0.01)
	near(_telegraphs()[0].duration, d.tell, 0.01, "the ring fills for the whole tell")
	d.advance(d.tell - d.pop_contact())
	eq(d.model.current_action(), d.spec.pop, "the pop starts so its contact lands as the ring fills")
	var hp := pc.hp
	var far_hp := far_pc.hp
	d.blast([pc, far_pc])
	near(hp - pc.hp, FloorHazard.damage_for(pc, float(d.spec.share), Enums.Element.GROUND), 1.0,
		"a share of max HP, cut by Ground resistance")
	eq(far_pc.hp, far_hp, "out of the ring: untouched")
	check(hp - pc.hp < pc.max_hp * 0.25, "it hurts, it doesn't one-shot")
	_cleanup([pc, far_pc])


func test_blasts_spread_out_and_hit_once() -> void:
	var pc := _player(FAR + Vector3(30, 0, 0))
	DeathEffect.tick_clock(5.0)
	var a := _enemy("Rustcarapace", FAR + Vector3(30, 0, 1))
	var b := _enemy("Rustcarapace", FAR + Vector3(30, 0, -1))
	_kill(a)
	_kill(b)
	var fx := _effects()
	eq(fx.size(), 2)
	var t0: float = fx[0].blast_time()
	var t1: float = fx[1].blast_time()
	check(absf(t1 - t0) >= DeathEffect.BLAST_GAP - 0.001, "two deaths together burst apart")
	check(fx[1].tell >= float(fx[1].spec.tell), "a spread fuse is longer, never shorter")
	var hp := pc.hp
	fx[0].blast([pc])
	var one := hp - pc.hp
	check(one > 0.0, "the first burst hurts")
	fx[1].blast([pc])
	near(hp - pc.hp, one, 0.01, "a second burst straight after is guarded")
	DeathEffect.tick_clock(DeathEffect.HIT_GUARD + 0.05)
	var c := _enemy("Rustcarapace", FAR + Vector3(30, 0, 0))
	_kill(c)
	var later: DeathEffect = _effects().filter(func(n): return not n in fx)[0]
	later.blast([pc])
	check(hp - pc.hp > one + 0.5, "after the guard a burst hurts again")
	_cleanup([pc])


func test_elites_carry_it_bigger() -> void:
	var e := _enemy("Rustcarapace", FAR + Vector3(60, 0, 0), Enums.Variant.ELITE)
	var d := DeathEffect.for_enemy(e)
	check(d != null, "an Elite has the effect too")
	near(d.radius, float(d.spec.radius) * e.scale.x, 0.001, "its ring grows with its size")
	near(d.tell, float(d.spec.tell), 0.001, "the warning is never shorter")
	d.free()
	_cleanup([e])


func test_hard_hits_harder_never_sooner() -> void:
	var e := _enemy("Rustcarapace", FAR + Vector3(70, 0, 0))
	e.mode = Enums.Mode.HARD
	var d := DeathEffect.for_enemy(e)
	near(d.tell, float(d.spec.tell), 0.001, "same warning on Hard")
	var pc := _player(FAR + Vector3(70, 0, 0))
	DeathEffect.tick_clock(1.0)
	var hp := pc.hp
	d.hurt(pc)
	near(hp - pc.hp, FloorHazard.damage_for(pc, float(d.spec.share) * FloorHazard.HARD_SHARE_MULT,
		Enums.Element.GROUND), 1.0, "Hard takes the hazards' bigger share")
	d.free()
	_cleanup([e, pc])


func test_mirebulb_pops_into_a_poison_cloud() -> void:
	var pc := _player(FAR + Vector3(90, 0, 1.0))
	var e := _enemy("Mirebulb", FAR + Vector3(90, 0, 0))
	_kill(e)
	var d: DeathEffect = _effects()[0]
	d.advance(float(d.spec.settle) + 0.01)
	eq(_telegraphs().size(), 1, "a red ring warns first")
	eq(_clouds().size(), 0, "no cloud before the pop")
	var hp := pc.hp
	d.blast()
	eq(pc.hp, hp, "the pop itself doesn't hit")
	var clouds := _clouds()
	eq(clouds.size(), 1, "it leaves a spore cloud")
	var cloud: FloorHazard = clouds[0]
	eq(cloud.trap, FloorHazard.Trap.CLOUD, "already bursting")
	check(cloud._panel == null, "no trap plate under it")
	cloud.advance(0.1, [pc])
	check(pc.statuses.has(Enums.Status.POISON), "standing in it poisons you")
	cloud.advance(FloorHazard.POISON_CLOUD, [pc])
	cloud.advance(0.1, [pc])
	check(cloud.is_queued_for_deletion(), "a one-shot cloud clears and is gone")
	_cleanup([pc])
