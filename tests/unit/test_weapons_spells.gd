extends TestCase


func test_all_slice_families_build_with_right_types() -> void:
	var types := {}
	for fam in SliceContent.FAMILIES:
		var w := SliceContent.weapon(fam)
		check(w.family == fam, "family name")
		check(w.atk() > 0.0, "%s has attack" % fam)
		check(w.combo.size() > 0, "%s has a combo" % fam)
		check(w.mythic_name != "", "%s has a mythic name" % fam)
		types[w.type] = types.get(w.type, 0) + 1
	eq(types.get(Enums.WeaponType.SLASH, 0), 4)
	eq(types.get(Enums.WeaponType.BLUNT, 0), 2)
	eq(types.get(Enums.WeaponType.SHOT, 0), 3)


func test_grades_scale_attack_and_requirements() -> void:
	var a := SliceContent.weapon("Honed Axe", Enums.Grade.ALPHA)
	var g := SliceContent.weapon("Honed Axe", Enums.Grade.GAMMA)
	near(a.atk(), 20 * 1.2 * Tuning.MELEE_ATK_BONUS)
	near(g.atk(), 85 * 1.2 * Tuning.MELEE_ATK_BONUS)
	eq(g.tech_required(), 400)
	eq(g.display_name(), "Honed Axe Gamma")


func test_family_traits() -> void:
	check(SliceContent.weapon("Honed Axe").crit_chance > SliceContent.weapon("Double-Head Axe").crit_chance, "honed axe crits more")
	eq(SliceContent.weapon("Honed Axe").status, Enums.Status.BLEED)
	near(SliceContent.weapon("Double-Head Axe").arc_degrees, 360.0, 0.0, "hits front and back")
	check(SliceContent.weapon("Rifle").pierce, "rifle pierces")
	eq(SliceContent.weapon("Scattergun").pellets, 5)
	check(SliceContent.weapon("Handcannon").ranged, "guns are ranged")
	check(not SliceContent.weapon("Longblade").ranged, "blades aren't")


func test_relics_only_work_with_their_type() -> void:
	var relics := SliceContent.relics()
	eq(relics.filter(func(r): return r.slot == 1 and not r.is_reward()).size(), 13, "thirteen starter slot-1 relics, two for Slash")
	var quake: RelicDef = relics.filter(func(r): return r.id == &"quake_brand")[0]
	check(quake.active_for(SliceContent.weapon("Honed Axe")), "quake brand works with axes")
	check(not quake.active_for(SliceContent.weapon("Longblade")), "not with blades")
	check(not quake.active_for(null), "not with nothing")


func test_status_dot_ticks_and_expires() -> void:
	var st := StatusEffects.new()
	st.apply_from_hit(Enums.Status.BURN, 100.0)    # 25/s for 3 s
	near(st.tick(0.5), 0.0, 0.0, "no damage before a full second")
	near(st.tick(0.5), 25.0)
	near(st.tick(1.0), 25.0)
	near(st.tick(1.0), 25.0)
	check(not st.has(Enums.Status.BURN), "burn expired after 3 ticks")
	near(st.tick(1.0), 0.0)


func test_status_refresh_keeps_stronger() -> void:
	var st := StatusEffects.new()
	st.apply_from_hit(Enums.Status.BLEED, 200.0)   # 30/s
	st.apply_from_hit(Enums.Status.BLEED, 100.0)   # weaker: keep 30/s, refresh duration
	near(st.tick(1.0), 30.0)
	st.apply_from_hit(Enums.Status.NONE, 999.0)
	check(not st.has(Enums.Status.NONE), "NONE is ignored")


func test_spell_effect_lands_on_the_cast_contact_frame() -> void:
	for id in [&"ember_bolt", &"flare_burst", &"minor_mend"]:
		var sp := SliceContent.spell(id)
		near(SpellCaster.release_delay(sp), sp.cast_time * CreatureModel.CONTACT["cast"], 0.0001, "%s releases at the contact frame" % id)
		check(SpellCaster.release_delay(sp) > 0.0 and SpellCaster.release_delay(sp) < sp.cast_time, "%s releases inside the cast" % id)


func test_rapier_dodge_scales_with_grade_and_others_have_none() -> void:
	var r := SliceContent.weapon("Rapier")
	near(r.dodge_chance(), 0.20, 0.0001, "Alpha rapier dodges 20%")
	r.grade = Enums.Grade.GAMMA
	near(r.dodge_chance(), 0.28, 0.0001, "+4% per grade")
	for fam in ["Spear", "Lance", "Longblade", "Rifle", "Greatblade"]:
		near(SliceContent.weapon(fam).dodge_chance(), 0.0, 0.0001, "%s has no dodge" % fam)
	for fam in ["Twinblades", "Thin Axe", "Gauntlets", "Talons", "Handcannon"]:
		near(SliceContent.weapon(fam).dodge_chance(), 0.15, 0.0001, "%s (light) dodges 15%%" % fam)
	check(SliceContent.weapon("Rapier").reach > SliceContent.weapon("Twinblades").reach * 0.0 + 3.0, "the rapier reaches past 3 m")


func test_weapon_effect_shots_have_a_shape_per_element() -> void:
	for id in ShotFx.EFFECTS:
		var fx: Dictionary = ShotFx.EFFECTS[id]
		var shapes: Array = [fx.default] + fx.by_element.values()
		for sh in shapes:
			var m := ShotFx.mesh_for(sh, fx.len, fx.width)
			check(m.get_surface_count() == 1 and m.surface_get_array_len(0) >= 3, "%s/%s builds a mesh" % [id, sh])
	check(ShotFx.EFFECTS.wind_wave.by_element[Enums.Element.WATER] != ShotFx.EFFECTS.wind_wave.default, "water changes the wave's shape")
	var shot := Projectile.new()
	shot.impact_fx = func(at: Vector3): pass
	check(shot.impact_fx.is_valid(), "a projectile carries its own impact")
	shot.free()


func test_pierce_weapons_only_thrust() -> void:
	for fam in ["Rapier", "Lance"]:
		var m := MoveSets.of(fam)
		for a in m.combo + [m.finisher]:
			check(str(a).begins_with("rp_") or str(a).begins_with("ln_"), "%s: %s is its own move" % [fam, a])
			var keys := CreatureModel.keys_of(a)
			var lunge_peak := 0.0
			for k in keys:
				lunge_peak = maxf(lunge_peak, float(k[1].get("lunge", 0.0)))
				check(not k[1].has("arm_yaw"), "%s: %s never swings sideways (a thrust, not a slash)" % [fam, a])
			check(lunge_peak >= 0.3, "%s: %s drives forward (%.2f)" % [fam, a, lunge_peak])


func test_spell_caster_mp_and_cooldown() -> void:
	var c := SpellCaster.new()
	c.set_max_mp(30, true)
	var bolt := SliceContent.spell(&"ember_bolt")
	c.slots = [bolt, SliceContent.spell(&"minor_mend")]
	c.on_damaged()   # in combat: no MP regen during this test
	check(c.begin_cast(bolt), "first cast")
	near(c.mp, 26.0)
	check(not c.begin_cast(bolt), "on cooldown")
	c.tick(1.0)
	check(c.begin_cast(bolt), "cooldown over")
	near(c.mp, 22.0)
	c.mp = 2.0
	c.tick(1.0)
	check(not c.can_cast(bolt), "not enough MP")
	eq(c.spell_in(1).id, &"minor_mend")
	check(c.spell_in(2) == null, "no third slot")


func test_mp_regen_waits_after_damage() -> void:
	var c := SpellCaster.new()
	c.set_max_mp(100, true)
	c.mp = 0.0
	c.on_damaged()
	c.tick(3.0)
	near(c.mp, 0.0, 0.0, "no regen within 4 s of a hit")
	c.tick(2.0)
	check(c.mp > 0.0 and c.mp <= 4.0, "regen at 2%%/s afterwards, got %f" % c.mp)


func test_heal_amount() -> void:
	var mend := SliceContent.spell(&"minor_mend")
	var base := Tuning.SPELL_MEND_POWER + 50 * Tuning.SPELL_MEND_WIS + 300 * Tuning.SPELL_MEND_HP
	near(SpellCaster.heal_amount(mend, 50, 0, 300), base)
	near(SpellCaster.heal_amount(mend, 50, 2000, 300), base * 2.0)
	near(mend.cooldown, Tuning.SPELL_MEND_COOLDOWN)


func test_every_gun_family_has_its_own_round() -> void:
	for fam in ["Handcannon", "Rifle", "Scattergun", "Launcher", "Lobber", "Burner"]:
		check(RoundFx.has(fam), "%s has a round look" % fam)
		var shot := Projectile.new()
		var before := shot.size
		RoundFx.attach(shot, Vector3(0, 0, -1), fam)
		check(shot.size == before, "%s round leaves the hit size alone" % fam)
		check(shot.get_child_count() >= 1, "%s round adds its body" % fam)
		shot.free()
	check(not RoundFx.has("Longblade"), "melee families have none")


## Playtest B6: a Lobber aimed at the Leviathan lands on its near side, so the blast reaches it.
func test_lobber_lands_on_the_leviathan() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	var far := Vector3(-900, 0, 900)
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	root.add_child(pc)
	pc.global_position = far
	var w := SliceContent.weapon("Lobber")
	pc.weapon = w
	var boss := SpireLeviathan.new()
	boss.setup("Spire Leviathan", 8, Enums.Variant.NORMAL, 21)
	root.add_child(boss)
	boss.hold = true
	boss.global_position = far + Vector3(0, 0, -13.0)   # its centre is past the Lobber's reach, its near side is not
	boss._enter(SpireLeviathan.Stage.STRANDED, 3.0)
	var aim := pc._aim_direction()
	var dist := pc._aim_distance(aim)
	var land := pc.global_position + aim * dist
	var gap := (boss.global_position - land).length()
	check(gap <= w.blast_radius + boss.hit_radius(), "the blast reaches the boss (gap %.2f)" % gap)
	boss._enter(SpireLeviathan.Stage.SUBMERGED, 3.0)
	near(pc._aim_distance(pc._aim_direction()), w.reach, 0.001, "a submerged boss is not aimed at")
	boss.free()
	pc.free()


func test_finisher_scale_grows_with_grade_and_is_capped() -> void:
	var pc := PlayerController.new()
	pc.weapon = SliceContent.weapon("Honed Axe", Enums.Grade.ALPHA)
	near(pc.finisher_scale(), Tuning.FINISH_SCALE_BASE)
	pc.weapon = SliceContent.weapon("Honed Axe", Enums.Grade.GAMMA)
	near(pc.finisher_scale(), Tuning.FINISH_SCALE_BASE * 1.2)
	pc.weapon = SliceContent.weapon("Honed Axe", Enums.Grade.OMEGA)
	check(pc.finisher_scale() <= Tuning.FINISH_SCALE_MAX, "capped")
	pc.free()


## The Launcher's shrapnel: a kill blows apart and hits the enemies near it, not the far ones.
func test_launcher_shrapnel_hits_only_nearby_enemies() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	var far := Vector3(-900, 0, -900)
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	root.add_child(pc)
	pc.global_position = far
	pc.weapon = SliceContent.weapon("Launcher")
	var close := Enemy.new()
	close.setup("Gristlehop", 5, Enums.Variant.NORMAL, 11)
	root.add_child(close)
	close.global_position = far + Vector3(Tuning.SHRAPNEL_RADIUS * 0.6, 0, 0)
	var away := Enemy.new()
	away.setup("Gristlehop", 5, Enums.Variant.NORMAL, 11)
	root.add_child(away)
	away.global_position = far + Vector3(Tuning.SHRAPNEL_RADIUS + 4.0, 0, 0)
	var hp_close := close.hp
	var hp_away := away.hp
	var n := pc.shrapnel_hit(far, Tuning.SHRAPNEL_POWER)
	check(n == 1, "one enemy in reach (%d)" % n)
	check(close.hp < hp_close, "the near enemy is hurt")
	check(away.hp == hp_away, "the far enemy is not")
	check(pc.weapon.blast_radius >= 3.0, "the rocket bursts wide")
	close.free()
	away.free()
	pc.free()
