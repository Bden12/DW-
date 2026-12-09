extends TestCase
## Step 33: the status and field foundation (GDD 17 §A): stat debuffs, stacks, enemy buffs,
## resistance cuts duration, the telegraph budget, enemy-placed fields, cleansing and the
## Purge disk, the HUD row and the status sounds.


func _player() -> PlayerController:
	var pc := PlayerController.new()
	var p := PlayerProgress.new()
	SliceContent.starter_kit(p)
	pc.setup(p, SliceContent.form(&"cindrel"))
	pc.max_hp = 9999.0
	pc.hp = 9999.0
	return pc


func _enemy(kind: String, at: Vector3 = Vector3.ZERO) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 5, Enums.Variant.NORMAL, 11)
	e.position = at
	return e


func test_every_status_has_a_row() -> void:
	for k in [Enums.Status.BURN, Enums.Status.BLEED, Enums.Status.POISON, Enums.Status.CHILL, Enums.Status.NUMB,
			Enums.Status.SHOCK, Enums.Status.WEAKEN, Enums.Status.EXPOSED, Enums.Status.BIND,
			Enums.Status.RALLIED, Enums.Status.FORTIFIED, Enums.Status.HASTENED]:
		var c := StatusEffects.cfg(k)
		check(not c.is_empty(), "%s has a row" % Enums.STATUS_NAMES[k])
		if not StatusEffects.is_buff(k):
			check(float(c.duration) <= 6.0, "%s never outlasts the fight by much" % Enums.STATUS_NAMES[k])
		check(StatusIcons.image(k).get_used_rect().size.x > 20, "%s has an icon" % Enums.STATUS_NAMES[k])
	eq(Enums.STATUS_NAMES.size(), Enums.Status.size(), "every status has a name")
	eq(StatusEffects.res_element(Enums.Status.BURN), Enums.Element.FIRE)
	eq(StatusEffects.res_element(Enums.Status.CHILL), Enums.Element.WATER)
	eq(StatusEffects.res_element(Enums.Status.NUMB), Enums.Element.WATER)
	eq(StatusEffects.res_element(Enums.Status.SHOCK), Enums.Element.THUNDER)
	eq(StatusEffects.res_element(Enums.Status.POISON), Enums.Element.DARK)


func test_poison_stacks_each_on_its_own_timer() -> void:
	var st := StatusEffects.new()
	st.apply(Enums.Status.POISON, 1, 100.0)          # 10/s for 6 s
	near(st.tick(1.0), 10.0, 0.001, "one stack: 10% of the hit a second")
	st.apply(Enums.Status.POISON, 1, 100.0)
	eq(st.stacks(Enums.Status.POISON), 2)
	near(st.tick(1.0), 20.0, 0.001, "two stacks tick twice as hard")
	st.apply(Enums.Status.POISON, 1, 100.0)
	eq(st.stacks(Enums.Status.POISON), 3)
	st.apply(Enums.Status.POISON, 1, 100.0)
	eq(st.stacks(Enums.Status.POISON), 3, "three at most: a fourth replaces the oldest")
	for i in 5:
		st.tick(1.0)
	eq(st.stacks(Enums.Status.POISON), 2, "the second stack ran out on its own; the later ones go on")
	st.tick(1.0)
	check(not st.has(Enums.Status.POISON), "all gone after the last runs out")


func test_chill_slows_then_numbs() -> void:
	var st := StatusEffects.new()
	st.apply(Enums.Status.CHILL)
	near(st.move_mult(), 0.7, 0.001, "chilled: 30% slower")
	near(st.attack_speed_mult(), 1.0, 0.001, "not slower to swing yet")
	st.apply(Enums.Status.CHILL, 2)
	eq(st.stacks(Enums.Status.CHILL), 3)
	check(st.has(Enums.Status.NUMB), "three stacks of Chill numb you")
	near(st.attack_speed_mult(), 0.7, 0.001, "numb: attacks 30% slower")


func test_shock_jolts_at_three_and_resets() -> void:
	var st := StatusEffects.new()
	var jolts := [0]
	st.jolted.connect(func(): jolts[0] += 1)
	st.apply(Enums.Status.SHOCK, 2)
	eq(jolts[0], 0)
	st.apply(Enums.Status.SHOCK)
	eq(jolts[0], 1, "the third stack jolts")
	check(not st.has(Enums.Status.SHOCK), "and the stacks reset")


func test_weaken_exposed_bind_and_buffs() -> void:
	var st := StatusEffects.new()
	st.apply(Enums.Status.WEAKEN)
	near(st.damage_out_mult(), 0.8, 0.001, "weakened: 20% less damage dealt")
	st.apply(Enums.Status.EXPOSED)
	near(st.damage_in_mult(), 1.2, 0.001, "exposed: 20% more damage taken")
	st.apply(Enums.Status.BIND)
	eq(st.move_mult(), 0.0, "bound: rooted")
	var en := StatusEffects.new()
	en.apply(Enums.Status.RALLIED)
	near(en.attack_speed_mult(), 1.25, 0.001)
	near(en.move_mult(), 1.15, 0.001)
	en.apply(Enums.Status.FORTIFIED)
	near(en.damage_in_mult(), 0.75, 0.001)
	en.apply(Enums.Status.HASTENED)
	near(en.move_mult(), 1.45, 0.001, "rallied and hastened add up")


func test_resistance_cuts_duration() -> void:
	near(StatusEffects.duration_for(Enums.Status.BURN, 0.0), 3.0, 0.001)
	check(StatusEffects.duration_for(Enums.Status.BURN, 100.0) < 3.0, "fire res shortens Burn")
	near(StatusEffects.duration_for(Enums.Status.BURN, 400.0), 1.5, 0.001, "same curve as damage")
	check(StatusEffects.duration_for(Enums.Status.BURN, 99999.0) >= 3.0 * Tuning.STATUS_RES_FLOOR, "never to nothing")
	var pc := _player()
	pc.stats.resistances[Enums.Element.WATER] = 400.0
	pc.apply_status(Enums.Status.CHILL)
	near(pc.statuses.time_left(Enums.Status.CHILL), 2.0, 0.001, "Water res halves Chill")
	pc.free()


func test_player_feels_its_statuses() -> void:
	var pc := _player()
	var base := pc.move_speed()
	pc.apply_status(Enums.Status.CHILL)
	near(pc.move_speed(), base * 0.7, 0.01, "chill slows your walk")
	pc.statuses.clear()
	pc.apply_status(Enums.Status.NUMB)
	near(pc.charge_time(), Tuning.CHARGE_TIME / 0.7, 0.001, "numb: the charge winds up slower")
	pc._swing_cd = 0.0
	pc.swing()
	var numb_cd := pc._swing_cd
	pc.statuses.clear()
	pc._combo_index = 0
	pc.swing()
	near(numb_cd, pc._swing_cd / 0.7, 0.001, "numb: swings take longer")
	# Exposed: hits hurt more.
	var e := _enemy("Gristlehop", Vector3(0, 0, -1.5))
	var before := pc.hp
	pc.receive({"damage": 100, "crit": false, "blocked": false}, null)
	var plain := before - pc.hp
	pc.apply_status(Enums.Status.EXPOSED)
	before = pc.hp
	pc.receive({"damage": 100, "crit": false, "blocked": false}, null)
	near(before - pc.hp, plain * 1.2, 1.0, "exposed: +20%")
	e.free()
	pc.free()


func test_jolt_staggers_but_guard_still_works() -> void:
	var pc := _player()
	pc.apply_status(Enums.Status.SHOCK, 3)
	eq(pc.jolts, 1, "three shocks jolt you")
	near(pc.stagger_t, Tuning.JOLT_STAGGER, 0.001, "a half-second stagger")
	var serial := pc._strike_serial
	pc.apply_status(Enums.Status.SHOCK, 3)
	check(pc._strike_serial > serial, "a jolt cuts off the swing waiting for its contact frame")
	pc.guard_up()
	check(pc.guarding, "you can still block while staggered")
	pc.free()


func test_cleanses() -> void:
	var pc := _player()
	pc.apply_status(Enums.Status.POISON, 3, 100.0)
	pc.apply_status(Enums.Status.CHILL, 2)
	pc.apply_status(Enums.Status.WEAKEN)
	pc.cleanse("stack")
	eq(pc.statuses.stacks(Enums.Status.POISON), 2, "Minor Mend eases one stack")
	eq(pc.statuses.stacks(Enums.Status.CHILL), 1)
	check(not pc.statuses.has(Enums.Status.WEAKEN), "a single-stack debuff goes")
	pc.cleanse("dots")
	check(not pc.statuses.has(Enums.Status.POISON), "Cure takes the DoTs")
	check(pc.statuses.has(Enums.Status.CHILL), "but not Chill")
	# Purge disk: everything, and a short ward.
	var inv := pc.progress.inventory
	inv.add_disk(SliceContent.disk(&"purge_disk_a"), 1)
	inv.quick_slots[0] = &"purge_disk_a"
	check(pc.use_disk(0), "the Purge disk is used")
	check(pc.statuses.active.is_empty(), "every debuff purged")
	check(not pc.apply_status(Enums.Status.SHOCK), "the ward turns new debuffs away")
	pc.cleanse_ward = 0.0
	check(pc.apply_status(Enums.Status.SHOCK), "until it fades")
	check(SliceContent.DISK_IDS.has(&"purge_disk_a"), "the shop sells it")
	pc.free()


func test_minor_mend_eases_a_stack() -> void:
	var pc := _player()
	pc.caster.slots = [SliceContent.spell(&"minor_mend")]
	pc.caster.set_max_mp(500, true)
	pc.apply_status(Enums.Status.POISON, 2, 100.0)
	pc.cast(pc.caster.slots[0])
	eq(pc.statuses.stacks(Enums.Status.POISON), 1, "the mend took one stack")
	pc.free()


func test_enemy_buffs() -> void:
	var e := _enemy("Gristlehop")
	var speed := e._speed()
	var recover := e._recovery(1.0)
	e.apply_status(Enums.Status.RALLIED)
	near(e._speed(), speed * 1.15, 0.01, "rallied: faster")
	near(e._recovery(1.0), recover / 1.25, 0.001, "rallied: shorter recoveries")
	near(float(e.profile.tell), float(EnemyProfiles.of("Gristlehop").tell), 0.0, "but never a shorter tell")
	e.apply_status(Enums.Status.FORTIFIED)
	var hp := e.hp
	e.receive({"damage": 100, "crit": false, "blocked": false}, null)
	near(hp - e.hp, 75.0, 1.0, "fortified: a quarter off")
	e.apply_status(Enums.Status.WEAKEN)
	near(e.statuses.damage_out_mult(), 0.8, 0.001, "debuffs work on enemies too")
	e.free()


func test_telegraph_budget() -> void:
	var pc := _player()
	var a := _enemy("Gristlehop")
	var b := _enemy("Mirebulb")
	var c := _enemy("Rustcarapace")
	var boss := Sluiceguard.new()
	boss.setup("Sluiceguard", 5, Enums.Variant.NORMAL, 3)
	for e in [a, b, c, boss]:
		e.target = pc
	check(a.claim_tell(1.0), "first special winds up")
	check(b.claim_tell(1.0), "second special winds up")
	check(not c.claim_tell(1.0), "a third waits")
	eq(EnemyProfiles.holders(pc, "special"), EnemyProfiles.SPECIAL_TOKENS)
	check(EnemyProfiles.take_token(pc, c, "melee"), "a plain blow doesn't need a special slot")
	a._tick_tell(1.1)
	check(c.claim_tell(1.0), "once a tell has played out the slot frees")
	check(boss.claim_tell(1.0), "a boss's own tells never wait")
	for e in [a, b, c, boss]:
		EnemyProfiles.drop_token(e)
		e.free()
	pc.free()


func test_field_lifecycle() -> void:
	var pc := _player()
	var f := FieldEffect.spawn(null, "torpor", Vector3.ZERO, null, pc, 50.0)
	check(f != null, "made")
	eq(f.phase, FieldEffect.Phase.WARNING)
	f.advance(f.warning * 0.9, [pc])
	check(pc.statuses.active.is_empty(), "nothing happens while the circle fills")
	f.advance(f.warning * 0.2, [pc])
	eq(f.phase, FieldEffect.Phase.ACTIVE)
	check(pc.statuses.has(Enums.Status.NUMB), "torpor numbs you as it takes hold")
	eq(pc.statuses.stacks(Enums.Status.CHILL), 1, "and chills you")
	f.advance(1.0, [pc])
	eq(pc.statuses.stacks(Enums.Status.CHILL), 2, "a stack a second")
	pc.position = Vector3(9, 0, 0)
	f.advance(1.0, [pc])
	eq(pc.statuses.stacks(Enums.Status.CHILL), 2, "walk out and it stops")
	f.advance(f.duration, [pc])
	eq(f.phase, FieldEffect.Phase.FADING, "times out")
	f.free()
	pc.free()


func test_fields_pick_their_side() -> void:
	var pc := _player()
	var e := _enemy("Gristlehop")
	var hostile := FieldEffect.spawn(null, "weaken_dust", Vector3.ZERO, null, pc)
	hostile.advance(hostile.warning + 0.01, [pc, e])
	check(pc.statuses.has(Enums.Status.WEAKEN), "a debuff field hits the player")
	check(not e.statuses.has(Enums.Status.WEAKEN), "never an enemy")
	var banner := FieldEffect.spawn(null, "banner", Vector3(20, 0, 0), null, pc)
	pc.position = Vector3(20, 0, 0)
	e.position = Vector3(21, 0, 0)
	banner.advance(banner.warning + 0.01, [pc, e])
	check(e.statuses.has(Enums.Status.RALLIED) and e.statuses.has(Enums.Status.FORTIFIED), "a banner rallies and fortifies enemies")
	check(not pc.statuses.has(Enums.Status.RALLIED), "never the player")
	e.position = Vector3(40, 0, 0)
	for i in 4:
		banner.advance(0.5, [e])
		e.statuses.tick(0.5)
	check(not e.statuses.has(Enums.Status.RALLIED), "the banner's buff fades soon after leaving it")
	# Breaking the banner ends it.
	for i in 3:
		check(not banner.strike(), "it takes a few hits")
	check(banner.strike(), "the fourth breaks it")
	eq(banner.phase, FieldEffect.Phase.FADING)
	for n in [hostile, banner, e, pc]:
		n.free()


func test_field_limits() -> void:
	var pc := _player()
	var caster := _enemy("Mirebulb")
	var made := []
	made.append(FieldEffect.spawn(null, "poison_pool", Vector3.ZERO, caster, pc))
	made.append(FieldEffect.spawn(null, "poison_pool", Vector3.ZERO, caster, pc))
	check(made[1] != null, "a caster may have two")
	var d: float = Vector2(made[1].center.x, made[1].center.z).length()
	check(d >= made[0].radius * 2.0, "two of a kind never overlap: the second goes beside the first (%.2f m)" % d)
	check(FieldEffect.spawn(null, "frost_patch", Vector3.ZERO, caster, pc) == null, "but not three")
	var other := _enemy("Hexlantern")
	made.append(FieldEffect.spawn(null, "shock_ring", Vector3(10, 0, 0), other, pc))
	check(made[2] != null, "another caster adds a third on you")
	check(FieldEffect.spawn(null, "weaken_dust", Vector3(20, 0, 0), other, pc) == null, "three per player at most")
	made[0].end_now()
	check(FieldEffect.spawn(null, "weaken_dust", Vector3(20, 0, 0), other, pc) != null, "a slot frees when one ends")
	FieldEffect.end_all_from(other)
	eq(FieldEffect.count_for_caster(other), 0, "a fallen caster's fields end")
	for f in FieldEffect._all.map(func(w): return w.get_ref()):
		if f:
			f.free()
	FieldEffect._all.clear()
	for n in [caster, other, pc]:
		n.free()


func test_place_beside() -> void:
	var at := FieldEffect.place_beside(Vector3(0.5, 0, 0), 2.0, [[Vector3.ZERO, 2.0], [Vector3(4.3, 0, 0), 2.0]])
	for o in [[Vector3.ZERO, 2.0], [Vector3(4.3, 0, 0), 2.0]]:
		check(Vector2(at.x - o[0].x, at.z - o[0].z).length() >= 4.0, "clear of every same-kind field")


func test_status_sounds_render() -> void:
	for n in ["status_poison", "status_chill", "status_shock", "status_numb", "status_weaken", "status_exposed",
			"jolt", "cleanse", "buff_on", "field_plant", "field_arm"]:
		check(SfxSynth.SOUNDS.has(n), "%s is a sound" % n)
		var a := SfxSynth.render(n, 0)
		var b := SfxSynth.render(n, 3)
		var peak := 0.0
		for v in a:
			peak = maxf(peak, absf(v))
		check(peak > 0.3 and peak <= 1.0, "%s is audible and doesn't clip (%.2f)" % [n, peak])
		check(a != b, "%s variants differ" % n)
	for k in Combatant.STATUS_SFX:
		check(SfxSynth.SOUNDS.has(Combatant.STATUS_SFX[k]), "%s's sound exists" % Enums.STATUS_NAMES[k])
