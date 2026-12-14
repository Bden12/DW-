extends TestCase
## Step 28: each weapon family's own crit chance and multiplier, and stuns for impact weapons
## (GDD 04, Crits and stuns).


func _player(family: String) -> PlayerController:
	var pc := PlayerController.new()
	var p := PlayerProgress.new()
	SliceContent.starter_kit(p)
	pc.setup(p, SliceContent.form(&"cindrel"))
	var g := GearItem.of_weapon(SliceContent.weapon(family), Enums.Rarity.COMMON, 0)
	p.inventory.add_gear(g)
	pc.equip_weapon(g)
	return pc


func _enemy(kind: String, v: Enums.Variant = Enums.Variant.NORMAL) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 5, v, 3)
	return e


func test_every_family_has_its_crit_profile() -> void:
	for fam in SliceContent.FAMILIES:
		var w := SliceContent.weapon(fam)
		check(w.crit_chance >= 0.03 and w.crit_chance <= 0.2, "%s crit chance %.2f" % [fam, w.crit_chance])
		check(w.crit_mult >= 1.4 and w.crit_mult <= 2.2, "%s crit multiplier %.1f" % [fam, w.crit_mult])
		# Crits shape the feel, not the power: each adds 3-12% on average.
		var gain := w.crit_chance * (w.crit_mult - 1.0)
		check(gain >= 0.03 and gain <= 0.125, "%s gains %.1f%% from crits" % [fam, gain * 100])
	# Light, precise weapons crit often and small; heavy ones rarely and big.
	var rapier := SliceContent.weapon("Rapier")
	var hammer := SliceContent.weapon("Warhammer")
	check(rapier.crit_chance > 3.0 * hammer.crit_chance and hammer.crit_mult > rapier.crit_mult + 0.5, "rapier vs warhammer")
	check(SliceContent.weapon("Honed Axe").crit_chance > SliceContent.weapon("Double-Head Axe").crit_chance, "the honed axe is the crit axe")
	check(SliceContent.weapon("Rifle").crit_mult > SliceContent.weapon("Handcannon").crit_mult, "the rifle's aimed shot crits hardest")


func test_stuns_only_on_impact_weapons() -> void:
	var stunners := ["Lance", "Double-Head Axe", "Thin Axe", "Warhammer", "Mace", "Flail", "Launcher", "Lobber",
		"Gauntlets", "Breakers"]
	for fam in SliceContent.FAMILIES:
		var w := SliceContent.weapon(fam)
		eq(w.stun_chance > 0.0, fam in stunners, "%s stuns" % fam)
		if w.stun_chance > 0.0:
			check(w.stun_time >= 0.5 and w.stun_time <= 1.2, "%s stun %.1f s" % [fam, w.stun_time])
	check(SliceContent.weapon("Warhammer").stun_chance > SliceContent.weapon("Mace").stun_chance, "the warhammer stuns most")
	check(SliceContent.weapon("Thin Axe").stun_chance < SliceContent.weapon("Double-Head Axe").stun_chance, "the thin axe staggers less")


func test_stun_rules() -> void:
	var pc := _player("Warhammer")
	var e := _enemy("Gristlehop")
	var base := pc.weapon.stun_chance
	near(pc.stun_chance_on(e, 1.0), base, 0.0001, "a plain hit")
	near(pc.stun_chance_on(e, 1.8), base * 1.8, 0.0001, "a finisher stuns more")
	near(pc.stun_chance_on(e, Tuning.CHARGE_MULT), base * 2.0, 0.0001, "a charged blow at most doubles it")
	var elite := _enemy("Gristlehop", Enums.Variant.ELITE)
	near(pc.stun_chance_on(elite, 1.0), base * Tuning.STUN_ELITE_MULT, 0.0001, "Elites half as often")
	var boss := _enemy("Gristlehop")
	boss.boss_rank = "boss"
	near(pc.stun_chance_on(boss, 1.0), 0.0, 0.0, "never a boss")
	e.stun(1.0)
	near(pc.stun_chance_on(e, 1.0), 0.0, 0.0, "not while stunned")
	e._stun_guard = 0.0
	check(pc.stun_chance_on(e, 1.0) > 0.0, "again once the guard wears off")
	pc.weapon = SliceContent.weapon("Longblade")
	near(pc.stun_chance_on(e, 2.0), 0.0, 0.0, "blades don't stun")
	for n in [pc, e, elite, boss]:
		n.free()


func test_strikes_use_the_weapon_numbers() -> void:
	# Over many strikes on a dummy, each weapon crits about as often as it says.
	for fam in ["Rapier", "Warhammer"]:
		var pc := _player(fam)
		pc.rng.seed = 7
		var e := _enemy("Rustcarapace")
		# In the tree, far from anything: strikes read world positions, which a loose node can't give.
		var root := (Engine.get_main_loop() as SceneTree).root
		root.add_child(pc)
		root.add_child(e)
		pc.global_position = Vector3(1300, 0, -1300)
		e.global_position = Vector3(1301.5, 0, -1300)
		e.max_hp = 1.0e9
		e.hp = 1.0e9
		e.stats.speed = 0.0          # no auto-blocks to muddy the count
		var crits := 0
		var stuns := 0
		var n := 1500
		for i in n:
			var r: Dictionary = pc.weapon_strike(e, 1.0)
			if r.crit:
				crits += 1
			if e._state == Enemy.State.DAZED:
				stuns += 1
				e._state = Enemy.State.MOVE
				e._stun_guard = 0.0
		near(crits / float(n), pc.weapon.crit_chance, 0.03, "%s crit rate" % fam)
		near(stuns / float(n), pc.weapon.stun_chance, 0.03, "%s stun rate" % fam)
		pc.free()
		e.free()
	# The item says what it does.
	var d := GearItem.of_weapon(SliceContent.weapon("Mace")).describe()
	check(d.contains("Crit 6% ×1.8") and d.contains("Stun 16% (0.9 s)"), d)
