extends TestCase
## Step 535 (docs/PLAN-new-forms.md section 10, row SP6): the wand. It throws a bolt with each blow of its combo. Its hits are weapon hits:
## never a gun's rounds, never spells.


func _player(family: String = "Wand") -> PlayerController:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	p.level = 20
	SliceContent.starter_kit(p)
	var w := GearItem.of_weapon(SliceContent.weapon(family))
	p.inventory.add_gear(w)
	p.equipment.equip(w, p)
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.form(&"cindrel"))
	own(pc)
	TestCase.tree.root.add_child(pc)
	pc.recompute_stats(true)
	pc.caster.slots.assign([SliceContent.spell(&"ember_bolt"), SliceContent.spell(&"flare_burst")])
	return pc


## An enemy `at` metres ahead of the player, `side` metres to the right.
func _enemy(pc: PlayerController, at: float, side: float = 0.0) -> Combatant:
	var e := Combatant.new()
	e.set_stats(StatBlock.make(1000000, 0, 10, 50, 50, 10, 0), true)
	own(e)
	TestCase.tree.root.add_child(e)
	e.add_to_group("enemies")
	e.global_position = pc.global_position + pc.forward() * at + pc.forward().cross(Vector3.UP) * side
	return e


func _heard(pc: PlayerController) -> Array:
	var fired := []
	pc.build.fired.connect(func(trigger, _c): fired.append(trigger))
	return fired


## The bolts in the air, taken out of the world.
func _bolts() -> Array:
	var out := []
	for n in TestCase.tree.root.get_children():
		if n is Projectile and not n.is_queued_for_deletion():
			out.append({"dir": n.direction, "from": n.global_position, "range": n.max_distance})
			n.queue_free()
	return out


func test_its_reach_is_short_of_the_long_guns() -> void:
	var w := SliceContent.weapon("Wand")
	near(w.reach, 8.0, 0.01)
	for g in ["Handcannon", "Rifle"]:
		check(w.reach < SliceContent.weapon(g).reach, "shorter than the %s" % g)
	check(w.uses_wisdom() and not w.charges_spells, "it casts, but only the staff charges spells")
	check(Tuning.is_light("Wand"), "a light weapon")


func test_a_bolt_is_a_weapon_hit_and_not_a_guns() -> void:
	var pc := _player()
	var e := _enemy(pc, 4.0)
	var fired := _heard(pc)
	var guns := []
	pc.build.fired.connect(func(_t, c): guns.append(c.has("shot")))
	pc.open_crit_window(5.0, 1.0)
	var tech := pc.progress.tech.get_tech(Enums.WeaponType.CAST)
	pc._bolt_hit(e, 1.0, {"finisher": false})
	check(BuildEvents.HIT in fired and e.hp < e.max_hp, "it hits")
	for t in [BuildEvents.SPELL_HIT, BuildEvents.SPELL_CAST, BuildEvents.FINISHER, BuildEvents.CHARGED, BuildEvents.SHOT_HIT]:
		check(not t in fired, "not %s" % t)
	check(not true in guns, "nothing made for guns sees it")
	check(pc._snap_t > 0.0 and pc._snap_cd <= 0.0, "nor does it count as a shot in a gun's crit window (its pause would start)")
	check(pc.progress.tech.get_tech(Enums.WeaponType.CAST) > tech, "and it trains Cast")
	pc._bolt_hit(e, 1.0, {"charged": true})
	check(BuildEvents.CHARGED in fired, "a volley's bolts are charged blows")
	check(not pc._charged_blow and not pc._finishing, "and nothing stays on after")


func test_aiming_a_wand_is_not_aiming_a_gun() -> void:
	var pc := _player()
	pc._aim_on = true
	check(pc.is_aiming() and not pc.is_aiming_gun(), "it aims, and gun perks stay out of it")
	var gun := _player("Handcannon")
	gun._aim_on = true
	check(gun.is_aiming_gun(), "a gun still is")


func test_the_star_ends_the_combo_and_gives_mp_back() -> void:
	var pc := _player()
	var e := _enemy(pc, 4.0)
	var got := func(finisher: bool) -> float:
		var best := 0.0
		for i in 12:   # a blocked one pays nothing
			pc.caster.mp = 0.0
			pc.caster._since_paid = 0.0
			pc._bolt_hit(e, 1.0, {"finisher": finisher})
			best = maxf(best, pc.caster.mp)
		return best
	near(got.call(false), 0.0, 0.01, "a plain bolt: only what any weapon's hit gives (by time)")
	near(got.call(true), pc.caster.form_mp * Tuning.WAND_STAR_MP, 0.01, "the star pays")
	var fired := _heard(pc)
	pc._bolt_hit(e, 1.0, {"finisher": true})
	check(BuildEvents.FINISHER in fired, "and is a finisher")


func test_a_volley_is_shared_among_those_in_front() -> void:
	var pc := _player()
	_bolts()
	pc._throw_volley(1.0)
	var fan := _bolts()
	eq(fan.size(), Tuning.WAND_VOLLEY, "nobody there: a fan")
	check(fan.any(func(b): return b.dir.angle_to(pc.forward()) > 0.5), "that spreads")
	var three := [_enemy(pc, 5.0), _enemy(pc, 4.0, 3.0), _enemy(pc, 4.0, -3.0)]
	var behind := _enemy(pc, -3.0)
	var far := _enemy(pc, 30.0)
	pc._throw_volley(1.0)
	var bolts := _bolts()
	var at := func(e: Combatant, list: Array) -> int:
		return list.filter(func(b): return b.dir.angle_to(((e.global_position - b.from) * Vector3(1, 0, 1)).normalized()) < 0.05).size()
	for e in three:
		check(at.call(e, bolts) >= 1, "each one in front gets at least one")
	eq(at.call(behind, bolts), 0, "nobody behind")
	for e in three + [behind]:
		e.remove_from_group("enemies")
	far.global_position = pc.global_position + pc.forward() * 5.0   # alone now
	pc._throw_volley(1.0)
	eq(at.call(far, _bolts()), Tuning.WAND_VOLLEY, "one enemy: every bolt goes to it")


func test_a_full_hold_is_a_volley_and_leaves_spells_alone() -> void:
	var pc := _player()
	pc.charge_attack()
	eq(pc.model.current_action(), "wd_volley")
	near(pc.caster.mp, pc.caster.max_mp, 0.01, "no MP spent")
	pc.animate("recover")
	check(pc.cast(pc.caster.spell_in(0)), "a spell still goes")
	eq(pc.model.current_action(), "wd_cast", "it casts with the wand")


## Tapping goes through the combo: the family's own moves, the last the star.
func test_tapping_walks_the_combo() -> void:
	var pc := _player()
	var seen := []
	for i in pc.weapon.combo.size():
		pc.attack_once()
		seen.append(pc.model.current_action())
	eq(seen, ["wd_flick", "wd_back", "wd_flick", "wd_star"])
	eq(pc._shots_fired, 0, "never through a gun's trigger")
