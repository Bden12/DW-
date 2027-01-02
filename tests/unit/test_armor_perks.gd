extends TestCase
## Step 129: rolled armor perks (ArmorPerks, GDD 06 Armor perks).

const FAR := Vector3(900, 0, 900)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _drop() -> Dictionary:
	return {"rarity": Enums.Rarity.COMMON, "stat_roll": 1.0, "prime": false, "chip_slots": 0, "affixes": 0}


func _armor(family: String, perk: StringName) -> GearItem:
	var g := GearItem.of_armor(SliceContent.armor(family))
	g.perk = perk
	return g


## A Cindrel wearing `perk` on the right slot.
func _player(family: String, perk: StringName) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	var g := _armor(family, perk)
	pc.progress.inventory.add_gear(g)
	pc.progress.equipment.equip(g, pc.progress)
	_root().add_child(pc)
	pc.global_position = FAR
	return pc


func _enemy(at: Vector3) -> Enemy:
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 11)
	_root().add_child(e)
	e.global_position = at
	return e


func _hit(dmg: int, guardable: bool = true, telegraphed: bool = false) -> Dictionary:
	return {"damage": dmg, "crit": false, "blocked": false, "guardable": guardable, "telegraphed": telegraphed}


# --- Data, rolls, saves -------------------------------------------------------------

func test_every_pool_perk_has_text_and_numbers() -> void:
	for fam in SliceContent.ARMOR_FAMILIES:
		check(not ArmorPerks.pool(fam).is_empty(), fam + " has a pool")
		for id in ArmorPerks.pool(fam):
			check(ArmorPerks.INFO.has(id), "%s has text" % id)
			check(Tuning.PERK.has(id), "%s has numbers" % id)


func test_drops_roll_a_perk_from_their_family() -> void:
	var r := rng(129)
	for fam in SliceContent.ARMOR_FAMILIES:
		for i in 20:
			var d: Dictionary = LootFactory._gear(r, GearItem.of_armor(SliceContent.armor(fam)), _drop())
			check(ArmorPerks.pool(fam).has((d.item as GearItem).perk), fam + " rolls from its pool")
	var w: Dictionary = LootFactory._gear(r, GearItem.of_weapon(SliceContent.weapon("Longblade")), _drop())
	check(not ArmorPerks.pool("Bark Plate").has((w.item as GearItem).perk), "a weapon never rolls an armor perk (step 154: it rolls a weapon perk)")


func test_shop_armor_has_no_perk() -> void:
	eq(GearItem.of_armor(SliceContent.armor("Bark Plate")).perk, &"")


func test_perk_saves_and_old_saves_load() -> void:
	var g := _armor("Tide Mail", &"ebb")
	var d := SaveService._gear_to(g)
	eq(SaveService._gear_from(d).perk, &"ebb", "round trip")
	d["perk"] = "no_such_perk"
	eq(SaveService._gear_from(d).perk, &"", "an unknown id loads as none")
	d["perk"] = "kindle"
	eq(SaveService._gear_from(d).perk, &"", "a perk from another family loads as none")
	d.erase("perk")
	check(ArmorPerks.pool("Tide Mail").has(SaveService._gear_from(d).perk), "an old dropped piece rolls one")
	d["bought"] = true
	eq(SaveService._gear_from(d).perk, &"", "an old bought piece stays plain")


func test_name_and_page_show_the_perk() -> void:
	var g := _armor("Bark Plate", &"thornbark")
	check(g.display_name().contains("Thornbark"), "name")
	check(g.describe().contains("Perk: Thornbark"), "page")


# --- Effects ------------------------------------------------------------------------

func test_rooted_guards_more_and_halves_jolts() -> void:
	var pc := _player("Bark Plate", &"rooted")
	var e := _enemy(FAR + Vector3(1, 0, 0))
	pc.guarding = true
	var before := pc.hp
	pc.receive(_hit(100), e)
	near(before - pc.hp, 20.0, 0.6, "80% blocked")
	pc._on_jolt(1.0)
	near(pc._jolt_t, 0.5)
	pc.free()
	e.free()


func test_thornbark_hurts_a_close_attacker() -> void:
	var pc := _player("Bark Plate", &"thornbark")
	var e := _enemy(FAR + Vector3(1, 0, 0))
	pc.guarding = true
	var hp := e.hp
	pc.receive(_hit(100), e)
	check(e.hp < hp, "the attacker took damage back")
	pc.free()
	e.free()


func test_last_stand_fortifies_low() -> void:
	var pc := _player("Bark Plate", &"last_stand")
	var e := _enemy(FAR + Vector3(1, 0, 0))
	pc.receive(_hit(roundi(pc.max_hp * 0.8), false), e)
	check(pc.statuses.has(Enums.Status.FORTIFIED), "Fortified under a third")
	pc.free()
	e.free()


func test_ebb_and_riptide_on_parry() -> void:
	var pc := _player("Tide Mail", &"ebb")
	var e := _enemy(FAR + Vector3(30, 0, 0))
	pc.hp = 10.0
	pc._parry(e)
	check(pc.hp > 10.0, "a parry heals")
	pc.free()
	var pr := _player("Tide Mail", &"riptide")
	pr._parry(e)
	check(pr._riptide_t > 0.0, "the next blow is primed")
	pr.weapon_strike(e, 1.0)
	near(pr._riptide_t, 0.0, 0.0001, "spent on the blow")
	pr.free()
	e.free()


func test_tidewall_wards_after_a_special() -> void:
	var pc := _player("Tide Mail", &"tidewall")
	var e := _enemy(FAR + Vector3(1, 0, 0))
	pc.receive(_hit(5, false, true), e)
	check(pc.barrier > 0.0, "a ward goes up")
	pc.free()
	e.free()


func test_still_water_and_cleansing_flow() -> void:
	var pc := _player("Tide Mail", &"still_water")
	pc._physics_process(0.01)
	near(pc.caster.regen_mult, 2.0)
	pc.free()
	var pf := _player("Tide Mail", &"cleansing_flow")
	pf.apply_status(Enums.Status.WEAKEN)
	near(pf.statuses.time_left(Enums.Status.WEAKEN), 3.0, 0.05, "half of 6 s")
	pf.free()


func test_cinder_perks_on_blows() -> void:
	var pk := _player("Cinder Coat", &"kindle")
	var e := _enemy(FAR + Vector3(1, 0, 0))
	e.set_meta(&"react_until", INF)   # step 597: the weapon's own Bleed would react now and then
	pk.links.begin()   # step 732: the Burn is the Coat's own now, left as the blow ends; Kindle makes it stronger (test_step732)
	pk._finishing = true
	pk.weapon_strike(e, 1.0, false)
	pk.links.over(true, false)
	check(e.statuses.has(Enums.Status.BURN), "a finisher burns")
	pk.free()
	var pf := _player("Cinder Coat", &"flashpoint")
	near(pf._perk_damage_mult(e, 2.0), 1.3, 0.0001, "heavy blow vs burning")
	near(pf._perk_damage_mult(e, 1.0), 1.0, 0.0001, "a light blow gets nothing")
	pf.free()
	var po := _player("Cinder Coat", &"overheat")
	near(po._perk_damage_mult(e, 1.0), 1.0, 0.0001, "not a boss")
	e.boss_rank = "boss"
	near(po._perk_damage_mult(e, 1.0), 1.15, 0.0001, "a boss")
	po.free()
	var pb := _player("Cinder Coat", &"firebrand")
	e.remove_meta(&"react_until")
	pb._perk_after_hit(e, {"crit": true})
	eq(pb.last_reaction, &"slag", "on a Burning enemy a crit's Weaken reacts (step 597)")
	var fresh := _enemy(FAR + Vector3(1, 0, 0))
	pb._perk_after_hit(fresh, {"crit": true})
	check(fresh.statuses.has(Enums.Status.WEAKEN), "a crit Weakens")
	fresh.free()
	pb.free()
	e.free()


func test_board_perks() -> void:
	var ps := _player("Scout Board", &"slipstream")
	var e := _enemy(FAR + Vector3(1, 0, 0))
	e.hp = 0.0
	ps._perk_after_hit(e, {})
	check(ps.statuses.has(Enums.Status.HASTENED), "a kill hastens")
	ps.free()
	var pw := _player("Bulwark Board", &"second_wind")
	var hp := pw.hp
	near(pw.modify_incoming(hp * 5.0, {}), hp - 1.0, 0.01, "lethal leaves 1 HP")
	check(pw.modify_incoming(hp * 5.0, {}) >= hp * 5.0, "then waits out its cooldown")
	pw.free()
	var pb := _player("Bulwark Board", &"bloodwell")
	pb.hp = 1.0
	pb.heal(10.0)
	near(pb.hp, 14.0, 0.01, "+30% healing")
	pb.free()
	e.free()


# --- Step 130 -----------------------------------------------------------------------

func test_bulwark_stance_holds_a_guard_break() -> void:
	var pc := _player("Bark Plate", &"bulwark_stance")
	var e := _enemy(FAR + Vector3(1, 0, 0))
	pc.guarding = true
	pc.guard_held = 1.2
	var before := pc.hp
	var r := _hit(100, false, true)
	r["guard_break"] = true
	pc.receive(r, e)
	near(before - pc.hp, 30.0, 0.6, "held like a guarded blow")
	check(e.statuses.has(Enums.Status.EXPOSED), "the attacker is Exposed")
	pc.guard_held = 0.2
	pc._perk_cd.clear()
	check(not pc._stance_up(), "needs the guard held a second")
	pc.free()
	e.free()


func test_deep_roots_grow_while_still_and_drop_on_moving() -> void:
	var pc := _player("Bark Plate", &"deep_roots")
	pc.velocity = Vector3.ZERO
	for i in 40:
		pc._tick_roots(0.25)   # 10 s
	eq(pc._roots, 3, "capped at 3")
	near(pc.modify_incoming(100.0, {}), 76.0, 0.01, "-24%")
	pc.velocity = Vector3(3, 0, 0)
	pc._tick_roots(0.1)
	eq(pc._roots, 0, "moving drops them")
	pc.free()


func test_groundbreaker_and_undertow() -> void:
	var pg := _player("Bark Plate", &"groundbreaker")
	var e := _enemy(FAR + Vector3(2, 0, 0))
	pg._groundbreaker()
	check(e._stun_guard > 0.0, "knocked down")
	pg.free()
	var pu := _player("Tide Mail", &"undertow")
	var far := _enemy(FAR + Vector3(4.5, 0, 0))
	var d0 := far.global_position.distance_to(pu.global_position)
	pu._parry(far)
	check(far.global_position.distance_to(pu.global_position) < d0, "dragged in")
	check(far.statuses.has(Enums.Status.CHILL), "Chilled")
	pu.free()
	e.free()
	far.free()


func test_stoke_builds_and_goes_out() -> void:
	var pc := _player("Cinder Coat", &"stoke")
	var e := _enemy(FAR + Vector3(1, 0, 0))
	for i in 7:
		pc._perk_after_hit(e, {})
	eq(pc._stoke, 5, "capped at 5")
	near(pc._perk_damage_mult(e, 1.0), 1.25, 0.0001)
	pc.receive(_hit(10, false), e)
	eq(pc._stoke, 0, "a hit puts it out")
	pc.free()
	e.free()


func test_ember_trail_burns_after_a_kill() -> void:
	var pc := _player("Cinder Coat", &"ember_trail")
	var dead := _enemy(FAR + Vector3(30, 0, 0))
	dead.hp = 0.0
	pc._perk_after_hit(dead, {})
	check(pc._ember_t > 0.0, "a kill lights the trail")
	var e := _enemy(FAR + Vector3(0.5, 0, 0))
	pc._tick_embers(0.05)
	check(e.statuses.has(Enums.Status.BURN), "an enemy on an ember burns")
	pc.free()
	dead.free()
	e.free()


# --- Step 133: Sage and Bulwark ------------------------------------------------------

func test_sage_perks() -> void:
	var pq := _player("Sage Board", &"quickcast")
	pq._physics_process(0.01)
	near(pq.caster.cooldown_mult, 0.75)
	pq.free()
	var pm := _player("Sage Board", &"mana_shield")
	pm.caster.mp = pm.caster.max_mp
	var mp0 := pm.caster.mp
	near(pm.modify_incoming(40.0, {}), 30.0, 0.01, "a quarter goes to MP")
	near(pm.caster.mp, mp0 - 5.0, 0.01, "2 HP per MP")
	pm.caster.mp = pm.caster.max_mp * 0.5
	near(pm.modify_incoming(40.0, {}), 40.0, 0.01, "never below half MP")
	pm.free()
	var e := _enemy(FAR + Vector3(1, 0, 0))
	var pw := _player("Sage Board", &"spellweave")
	pw.spell_strike(e, SliceContent.spell(SliceContent.form(&"cindrel").spells[0]))
	check(pw._weave_t > 0.0, "a spell hit weaves the next blow")
	pw.weapon_strike(e, 1.0)
	near(pw._weave_t, 0.0, 0.0001, "spent on the blow")
	pw.free()
	var ps := _player("Sage Board", &"wellspring")
	ps.caster.mp = 0.0
	e.hp = 0.0
	ps._perk_after_hit(e, {})
	near(ps.caster.mp, ps.caster.max_mp * 0.06, 0.01, "a kill restores MP")
	ps.free()
	e.free()


func test_bulwark_perks() -> void:
	var pl := _player("Bulwark Board", &"lifebloom")
	pl.hp = 10.0
	pl.caster.since_hit = 10.0
	pl._tick_perks(1.0)
	near(pl.hp, 10.0 + pl.max_hp * 0.01, 0.01, "regrows when unhit")
	pl.caster.since_hit = 1.0
	var h := pl.hp
	pl._tick_perks(1.0)
	near(pl.hp, h, 0.0001, "not while just hit")
	pl.free()
	var po := _player("Bulwark Board", &"overflow")
	po.hp = po.max_hp - 5.0
	po.heal(25.0)
	near(po.barrier, 20.0, 0.01, "the spare 20 becomes a ward")
	po.heal(po.max_hp)
	near(po.barrier, po.max_hp * 0.15, 0.01, "capped")
	po.free()
	var pe := _player("Bulwark Board", &"endurance")
	near(pe.modify_incoming(100.0, {}), 85.0, 0.01, "high HP: -15%")
	pe.hp = pe.max_hp * 0.5
	near(pe.modify_incoming(100.0, {}), 100.0, 0.01, "not when hurt")
	pe.free()
	var pg := _player("Bulwark Board", &"heartguard")
	pg.progress.inventory.add_disk(SliceContent.disk(&"hp_disk_a"))
	pg.use_disk_id(&"hp_disk_a")
	check(pg.statuses.has(Enums.Status.FORTIFIED), "an HP disk Fortifies")
	pg.free()
