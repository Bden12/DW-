extends TestCase
## Step 33: the status and field foundation (GDD 17 A). Stacking debuffs that change stats,
## enemy buffs, resistance cutting duration, cleansing, the HUD's icons, enemy-placed fields with
## their warning and limits, and the telegraph budget.


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


func _enemy(kind: String) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 5, Enums.Variant.NORMAL, 7)
	return e


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func test_every_status_has_numbers_and_a_glyph() -> void:
	for k in Tuning.STATUSES:
		var c: Dictionary = Tuning.STATUSES[k]
		check(c.has("duration") and c.has("res"), "%s: duration and resistance" % Enums.STATUS_NAMES[k])
		if not c.get("buff", false):
			check(float(c.duration) <= 6.0, "%s: debuffs never outlast the fight by much" % Enums.STATUS_NAMES[k])
		check(UiIcon.KINDS.has(UiIcon.status_kind(k)), "%s has an icon" % Enums.STATUS_NAMES[k])
	eq(Enums.STATUS_NAMES.size(), Enums.Status.size(), "every status is named")


func test_poison_stacks_each_on_its_own_timer() -> void:
	var st := StatusEffects.new()
	st.apply(Enums.Status.POISON, 100.0)     # 10/s
	st.tick(2.0)
	st.apply(Enums.Status.POISON, 100.0)
	st.apply(Enums.Status.POISON, 100.0)
	eq(st.stacks(Enums.Status.POISON), 3, "three stacks")
	st.apply(Enums.Status.POISON, 100.0)
	eq(st.stacks(Enums.Status.POISON), 3, "capped at three: the oldest made way")
	near(st.time_left(Enums.Status.POISON), 6.0, 0.001)
	# Each stack ticks: 30 a second with three of them.
	near(st.tick(1.0), 30.0, 0.001, "every stack deals its own damage")
	st.apply_from_hit(Enums.Status.POISON, 100.0)
	eq(st.stacks(Enums.Status.POISON), 3, "a refresh (a hazard you stand in) never adds a stack")


func test_chill_becomes_numb_and_shock_jolts() -> void:
	var st := StatusEffects.new()
	eq(st.apply(Enums.Status.CHILL), "applied")
	near(st.move_mult(), 0.7, 0.0001, "Chill: -30% move")
	eq(st.apply(Enums.Status.CHILL), "stacked")
	eq(st.apply(Enums.Status.CHILL), "numb", "the third stack turns to Numb")
	check(not st.has(Enums.Status.CHILL) and st.has(Enums.Status.NUMB), "Chill gone, Numb on")
	near(st.attack_speed_mult(), 0.7, 0.0001, "Numb: -30% attack speed")
	st.apply(Enums.Status.SHOCK)
	st.apply(Enums.Status.SHOCK)
	eq(st.stacks(Enums.Status.SHOCK), 2)
	eq(st.apply(Enums.Status.SHOCK), "jolt", "three Shock stacks jolt")
	eq(st.stacks(Enums.Status.SHOCK), 0, "and reset")


func test_stat_debuffs_and_buffs() -> void:
	var st := StatusEffects.new()
	st.apply(Enums.Status.WEAKEN)
	st.apply(Enums.Status.EXPOSED)
	near(st.dealt_mult(), 0.8, 0.0001, "Weaken: -20% damage dealt")
	near(st.taken_mult(), 1.2, 0.0001, "Exposed: +20% damage taken")
	st.apply(Enums.Status.BIND)
	check(st.rooted() and st.move_mult() == 0.0, "Bind roots you")
	var buffs := StatusEffects.new()
	buffs.apply(Enums.Status.RALLIED)
	buffs.apply(Enums.Status.FORTIFIED)
	buffs.apply(Enums.Status.HASTENED)
	near(buffs.attack_speed_mult(), 1.25, 0.0001, "Rallied: faster")
	near(buffs.move_mult(), 1.15 * 1.3, 0.0001, "Rallied and Hastened: quicker on their feet")
	near(buffs.taken_mult(), 0.75, 0.0001, "Fortified: -25% damage taken")
	check(StatusEffects.is_buff(Enums.Status.RALLIED) and not StatusEffects.is_buff(Enums.Status.WEAKEN), "buffs are marked")


func test_resistance_cuts_duration() -> void:
	var plain := StatusEffects.new()
	var resistant := StatusEffects.new()
	plain.apply(Enums.Status.BURN, 100.0)
	resistant.apply(Enums.Status.BURN, 100.0, 100.0)
	check(resistant.time_left(Enums.Status.BURN) < plain.time_left(Enums.Status.BURN), "Fire res shortens Burn")
	near(resistant.time_left(Enums.Status.BURN), 3.0 * DamageCalc.elem_mult(100.0), 0.001, "as it cuts damage")
	# On a body: its own matching resistance does it.
	var pc := _player()
	pc.stats.resistances[Enums.Element.WATER] = 200.0
	pc.apply_status(Enums.Status.CHILL)
	check(pc.statuses.time_left(Enums.Status.CHILL) < 4.0, "Water res shortens Chill")
	pc.free()


func test_statuses_change_damage_both_ways() -> void:
	var pc := _player()
	var e := _enemy("Gristlehop")
	pc.apply_status(Enums.Status.EXPOSED)
	pc.receive({"damage": 100, "crit": false, "blocked": false}, e)
	eq(pc.max_hp - pc.hp, 120.0, "Exposed: 100 becomes 120")
	pc.hp = pc.max_hp
	e.apply_status(Enums.Status.WEAKEN)
	pc.receive({"damage": 100, "crit": false, "blocked": false}, e)
	eq(pc.max_hp - pc.hp, 96.0, "and a weakened attacker hits for 80% of that")
	e.hp = e.max_hp
	e.statuses.clear_debuffs()
	e.apply_status(Enums.Status.FORTIFIED)
	var before := e.hp
	e.receive({"damage": 100, "crit": false, "blocked": false}, pc)
	eq(before - e.hp, 75.0, "Fortified takes a quarter less")
	pc.hp = pc.max_hp
	pc.receive({"damage": 50, "crit": false, "blocked": false, "dot": true}, null)
	eq(pc.max_hp - pc.hp, 50.0, "damage over time isn't multiplied")
	pc.free()
	e.free()


func test_numb_slows_your_swings_and_charge() -> void:
	var pc := _player()
	var plain := pc.charge_needed()
	pc.apply_status(Enums.Status.NUMB)
	near(pc.charge_needed(), plain / 0.7, 0.001, "a numbed wind-up takes longer to charge")
	near(pc.attack_speed(), 0.7 * (1.0 + Tuning.archetype_spd(pc.weapon.family)), 0.0001)
	var speed := pc.move_speed()
	pc.apply_status(Enums.Status.CHILL)
	near(pc.move_speed(), speed * 0.7, 0.001, "Chill slows your feet")
	pc.free()


func test_jolt_staggers_and_cuts_a_swing() -> void:
	var pc := _player()
	var serial := pc._swing_serial
	pc.apply_status(Enums.Status.SHOCK)
	pc.apply_status(Enums.Status.SHOCK)
	eq(pc.apply_status(Enums.Status.SHOCK), "jolt")
	near(pc._jolt_t, 0.5, 0.0001, "a 0.5 s stagger")
	check(pc._swing_serial != serial, "the swing in progress is cut short")
	pc.free()


func test_enemy_buffs_never_shorten_a_tell() -> void:
	var e := _enemy("Rustcarapace")
	var tell := e._tell_mult()
	var rec := e._recover_mult()
	e.apply_status(Enums.Status.RALLIED)
	near(e._tell_mult(), tell, 0.0001, "Rallied: the tell is as long as ever")
	near(e._recover_mult(), rec / 1.25, 0.0001, "but it recovers faster")
	e.statuses.clear_debuffs(true)
	e.apply_status(Enums.Status.NUMB)
	near(e._tell_mult(), tell / 0.7, 0.0001, "Numb stretches its tells")
	e.free()


func test_cleansing() -> void:
	var st := StatusEffects.new()
	for i in 3:
		st.apply(Enums.Status.POISON, 10.0)
	st.apply(Enums.Status.WEAKEN)
	st.apply(Enums.Status.RALLIED)
	eq(st.cleanse_one(), 2, "one stack off each debuff")
	eq(st.stacks(Enums.Status.POISON), 2)
	check(not st.has(Enums.Status.WEAKEN), "a single stack goes entirely")
	check(st.has(Enums.Status.RALLIED), "buffs stay")
	st.clear_debuffs()
	check(st.active.keys() == [Enums.Status.RALLIED], "a Cure clears every debuff")
	# The Purge disk does a cleanse_one, Minor Mend too.
	var d := SliceContent.disk(&"purge_disk_a")
	eq(d.kind, DiskDef.Kind.PURGE)
	check(SliceContent.DISK_IDS.has(&"purge_disk_a"), "the Disk Shop stocks it")
	var pc := _player()
	pc.progress.inventory.add_disk(d, 1)
	pc.apply_status(Enums.Status.CHILL)
	pc.apply_status(Enums.Status.CHILL)
	check(pc.use_disk(pc.progress.inventory.quick_slots.find(&"purge_disk_a")), "used")
	eq(pc.statuses.stacks(Enums.Status.CHILL), 1, "Purge took a stack off")
	pc.free()


func test_hud_status_icons() -> void:
	eq(Hud.status_color(Enums.Status.POISON), UiStyle.DANGER, "a debuff on you is rimmed red")
	eq(Hud.status_color(Enums.Status.RALLIED), UiStyle.AQUA, "a buff blue")
	var st := StatusEffects.new()
	st.apply(Enums.Status.RALLIED)
	st.apply(Enums.Status.POISON, 10.0)
	st.apply(Enums.Status.POISON, 10.0)
	st.tick(3.0)
	var list := st.entries()
	eq(list[0].kind, Enums.Status.POISON, "debuffs first")
	eq(list[0].stacks, 2, "stack pips")
	near(list[0].frac, 0.5, 0.01, "the sweep shows half the time gone")


func test_field_warns_then_works_and_fades() -> void:
	var root := _root()
	var anchor := Node3D.new()
	root.add_child(anchor)
	var f := FieldEffect.place(anchor, null, Vector3.ZERO, Enums.Status.CHILL, 2.5, 1.0, 5.0)
	check(f != null, "placed")
	var pc := _player()
	var foe := _enemy("Gristlehop")
	pc.position = Vector3(1.0, 0, 0)
	foe.position = Vector3(0.5, 0, 0)
	f.advance(0.5, [pc, foe])
	eq(f.phase, FieldEffect.Phase.WARN, "it warns first")
	check(not pc.statuses.has(Enums.Status.CHILL), "nothing happens before the circle has filled")
	f.advance(0.6, [pc, foe])
	eq(f.phase, FieldEffect.Phase.ACTIVE)
	f.advance(0.016, [pc, foe])
	eq(pc.statuses.stacks(Enums.Status.CHILL), 1, "stepping in: one stack")
	check(not foe.statuses.has(Enums.Status.CHILL), "a debuff field never touches enemies")
	f.advance(FieldEffect.STACK_EVERY, [pc, foe])
	eq(pc.statuses.stacks(Enums.Status.CHILL), 2, "standing in it: another stack each second")
	pc.position = Vector3(5, 0, 0)
	f.advance(4.0, [pc, foe])
	eq(f.phase, FieldEffect.Phase.FADE, "it times out")
	var buff := FieldEffect.place(anchor, null, Vector3(20, 0, 0), Enums.Status.RALLIED, 3.0)
	foe.position = Vector3(20, 0, 0)
	pc.position = Vector3(20.5, 0, 0)
	buff.advance(1.3, [pc, foe])
	buff.advance(0.016, [pc, foe])
	check(foe.statuses.has(Enums.Status.RALLIED), "a buff field works on enemies")
	check(not pc.statuses.has(Enums.Status.RALLIED), "and never on you")
	anchor.free()
	pc.free()
	foe.free()


func test_field_limits() -> void:
	var root := _root()
	var anchor := Node3D.new()
	root.add_child(anchor)
	var caster := _enemy("Mirebulb")
	var a := FieldEffect.place(anchor, caster, Vector3.ZERO, Enums.Status.POISON, 2.0)
	var b := FieldEffect.place(anchor, caster, Vector3(0.5, 0, 0), Enums.Status.POISON, 2.0)
	check(a != null and b != null, "two from one caster")
	check(Vector2(a.position.x - b.position.x, a.position.z - b.position.z).length() >= 4.0 - 0.01,
		"the second poison pool is set down beside the first, not on it")
	check(FieldEffect.place(anchor, caster, Vector3(30, 0, 0), Enums.Status.WEAKEN) == null, "a caster has at most 2")
	var c := FieldEffect.place(anchor, null, Vector3(30, 0, 0), Enums.Status.WEAKEN)
	check(c != null, "a third from someone else")
	check(FieldEffect.place(anchor, null, Vector3(60, 0, 0), Enums.Status.EXPOSED) == null,
		"at most %d alive per player" % FieldEffect.MAX_PER_PLAYER)
	c.end()
	check(FieldEffect.place(anchor, null, Vector3(60, 0, 0), Enums.Status.EXPOSED) != null, "a fading one frees a place")
	anchor.free()
	caster.free()


func test_telegraph_budget() -> void:
	var player := Combatant.new()
	var a := _enemy("Gristlehop")
	var b := _enemy("Stormwing")
	var c := _enemy("Rustcarapace")
	check(EnemyProfiles.take_token(player, a, "special"), "a first special")
	check(EnemyProfiles.take_token(player, b, "special"), "a second")
	check(not EnemyProfiles.take_token(player, c, "special"), "a third waits")
	check(EnemyProfiles.take_token(player, c, "melee"), "but it may still swing")
	EnemyProfiles.drop_token(a, "special")
	check(EnemyProfiles.take_token(player, c, "special"), "its turn once a tell has played out")
	check(EnemyProfiles.holders(player, "melee") == 1, "dropping a special keeps the melee slot")
	for n in [a, b, c]:
		EnemyProfiles.drop_token(n)
	for n in [a, b, c, player]:
		n.free()


func test_status_sounds() -> void:
	for k in Combatant.STATUS_SFX:
		check(SfxSynth.SOUNDS.has(Combatant.STATUS_SFX[k]), "%s has its own sound" % Enums.STATUS_NAMES[k])
	for name in ["status_poison", "status_chill", "status_shock", "status_numb", "status_weaken",
			"status_exposed", "cleanse", "buff_on"]:
		var a := SfxSynth.render(name, 0)
		var b := SfxSynth.render(name, 3)
		var diff := 0.0
		for i in a.size():
			diff += absf(a[i] - b[i])
		check(diff / a.size() > 0.005, "%s: variants aren't copies" % name)
	check(Sfx.PRIORITY.has("status") and Sfx.PRIORITY.has("cleanse") and Sfx.PRIORITY.has("buff"),
		"status sounds have voice priorities")


func test_enemy_buffs_show_in_gold() -> void:
	var e := _enemy("Gristlehop")
	_root().add_child(e)
	e._update_buff_look()
	eq(e._marks_key, "", "no buffs, no marks")
	e.apply_status(Enums.Status.RALLIED)
	e.apply_status(Enums.Status.FORTIFIED)
	e._update_buff_look()
	check(e._marks_key != "", "buffs build a key")
	var marks := e.get_node_or_null("Drawn/BuffMarks")
	check(marks != null and marks.get_children().filter(func(c): return c is Sprite3D).size() == 2,
		"a gold mark per buff")
	check(e._buff_fx.has(Enums.Status.RALLIED), "Rallied gives off gold motes")
	near(e.modify_incoming(100.0, {}), 100.0, 0.01, "the shell only shows; Fortified cuts damage elsewhere")
	check(e._shell != null, "a Fortified hit flickers the gold shell")
	e.statuses.clear_debuffs(true)
	e._update_buff_look()
	eq(e._marks_key, "", "buffs gone, marks gone")
	e.free()
