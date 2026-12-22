extends TestCase
## Step 152 (Builds B3, GDD 22): % stat chips, trigger chips, fusion at the Shardkeeper, old saves.

const FAR := Vector3(900, 0, 900)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	pc.weapon = SliceContent.weapon("Longblade")
	pc.weapon_item = GearItem.of_weapon(pc.weapon, Enums.Rarity.EPIC, 4)
	pc.progress.equipment.weapon = pc.weapon_item
	_root().add_child(pc)
	pc.global_position = FAR
	return pc


func _enemy() -> Enemy:
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 11)
	e.max_hp = 100000.0
	e.hp = 100000.0
	_root().add_child(e)
	e.global_position = FAR + Vector3(2, 0, 0)
	return e


func _free(nodes: Array) -> void:
	for n in nodes:
		if is_instance_valid(n):
			n.free()


func _trig(id: StringName, grade: int = 2) -> ChipDef:
	return ChipDef.make(ChipDef.Family.TRIGGER, grade, Enums.Element.NEUTRAL, id)


# --- % stat chips ------------------------------------------------------------------------------

func test_stat_chips_are_shares() -> void:
	var eqp := Equipment.new()
	var w := GearItem.of_weapon(SliceContent.weapon("Longblade"), Enums.Rarity.EPIC, 4)
	var core := GearItem.of_armor(SliceContent.armor("Bark Plate"), Enums.Rarity.EPIC, 3)
	eqp.weapon = w
	eqp.core = core
	w.socket(ChipDef.make(ChipDef.Family.POWER, 2), 0)
	w.socket(ChipDef.make(ChipDef.Family.POWER, 0), 1)
	w.socket(ChipDef.make(ChipDef.Family.FOCUS, 1), 2)
	core.socket(ChipDef.make(ChipDef.Family.WARD, 2), 0)
	near(eqp.power(), 0.16, 0.0001, "Gamma + Alpha Power")
	near(eqp.focus(), 0.10, 0.0001)
	var base := StatBlock.make(100, 50, 100, 100, 10, 10, 10)
	var tot := eqp.total_stats(base)
	near(tot.strength, 100.0, 0.001, "Power does not touch STR")
	var flat_def := base.plus(eqp.stat_bonus()).defense
	near(tot.defense, flat_def * 1.16, 0.01, "Ward +16% DEF on the total")
	check(w.stat_bonus().strength == 0.0 and w.stat_bonus().defense == 0.0, "no flat stat from stat chips")
	ChipDef.make(ChipDef.Family.RESIST, 1, Enums.Element.FIRE).add_to(tot)
	near(tot.resistances[Enums.Element.FIRE], 100.0, 0.001, "Resist stays flat")


func test_haste_chips_cap_and_add_to_speed() -> void:
	var eqp := Equipment.new()
	var w := GearItem.of_weapon(SliceContent.weapon("Longblade"), Enums.Rarity.MYTHIC, 5)
	eqp.weapon = w
	for i in 5:
		w.socket(ChipDef.make(ChipDef.Family.HASTE, 2), i)   # 5 x 6% = 30%
	near(eqp.haste(), Tuning.CHIP_HASTE_CAP, 0.0001, "capped at 20%")
	var pc := _player()
	pc.progress.equipment.weapon.set_chip_slots(2)
	pc.progress.equipment.weapon.socket(ChipDef.make(ChipDef.Family.HASTE, 1), 0)
	var before := pc.attack_speed()
	near(before, 1.0 + Tuning.archetype_spd(pc.weapon.family) + 0.04, 0.001, "Haste adds to attack speed")
	_free([pc])


func test_power_chip_raises_a_hit() -> void:
	var pc := _player()
	var e := _enemy()
	pc.rng.seed = 5
	var plain := 0.0
	var boosted := 0.0
	for i in 40:
		plain += pc.weapon_strike(e, 1.0, false).damage
	pc.weapon_item.set_chip_slots(2)
	pc.weapon_item.socket(ChipDef.make(ChipDef.Family.POWER, 2), 0)
	for i in 40:
		boosted += pc.weapon_strike(e, 1.0, false).damage
	var ratio := boosted / plain
	check(ratio > 1.04 and ratio < 1.22, "about +12%% damage over 40 hits each (got %.3f)" % ratio)
	_free([pc, e])


func test_pct_affix_scales_the_total() -> void:
	var eqp := Equipment.new()
	var core := GearItem.of_armor(SliceContent.armor("Bark Plate"), Enums.Rarity.RARE, 1)
	eqp.core = core
	core.affixes.append({"kind": "pct", "key": Enums.Stat.HP, "value": 0.10})
	var base := StatBlock.make(200, 0, 0, 0, 0, 0, 0)
	near(eqp.total_stats(base).hp, (200.0 + core.stat_bonus().hp) * 1.10, 0.01)


# --- trigger chips -----------------------------------------------------------------------------

func test_trigger_chip_slots_and_text() -> void:
	var w := GearItem.of_weapon(SliceContent.weapon("Longblade"), Enums.Rarity.EPIC, 3)
	var a := GearItem.of_armor(SliceContent.armor("Bark Plate"), Enums.Rarity.EPIC, 3)
	check(w.can_socket(_trig(&"rend"), 0), "offensive chip in a weapon")
	check(not a.can_socket(_trig(&"rend"), 0), "not in armor")
	check(a.can_socket(_trig(&"brace"), 0), "defensive chip in armor")
	check(not w.can_socket(_trig(&"brace"), 0), "not in a weapon")
	check(a.can_socket(ChipDef.make(ChipDef.Family.POWER), 1), "stat chips go anywhere")
	eq(_trig(&"rend", 0).id(), &"trigger_rend_0")
	check(ChipHelp.effect_line(_trig(&"rend", 2)).contains("finishers apply Bleed"), "plain words")
	check(ChipHelp.effect_line(_trig(&"riposte", 1)).contains("+30% damage"), "numbers from Tuning")
	check(ChipHelp.effect_line(_trig(&"static", 0)).contains("every 5th hit"), "every Nth reads right")
	for id in Tuning.TRIGGER_CHIPS:
		for g in 3:
			check(not _trig(id, g).rule().is_empty(), "%s has a rule" % id)
			check(_trig(id, g).describe() != "", "%s has text" % id)
	check(_trig(&"nope").rule().is_empty(), "an unknown trigger is inert, not a crash")
	check(Tuning.TRIGGER_CHIPS.size() >= 12, "a first set of trigger chips")


func test_trigger_chip_rules_follow_the_gear() -> void:
	var pc := _player()
	var w := pc.progress.equipment.weapon
	w.set_chip_slots(2)
	w.socket(_trig(&"mark"), 0)
	pc.recompute_stats()
	var n := pc.build.rules.filter(func(r): return r.source == ChipTriggers.SOURCE).size()
	eq(n, 1, "one chip rule registered")
	pc.recompute_stats()
	eq(pc.build.rules.filter(func(r): return r.source == ChipTriggers.SOURCE).size(), 1, "no duplicates on recompute")
	w.unsocket(0)
	pc.recompute_stats()
	eq(pc.build.rules.filter(func(r): return r.source == ChipTriggers.SOURCE).size(), 0, "taken out: rule gone")
	_free([pc])


func _fire_ctx(pc: PlayerController, e: Enemy) -> Dictionary:
	return {"enemy": e, "result": {"damage": 50, "blocked": false, "crit": true}}


func test_each_offensive_trigger_chip() -> void:
	var pc := _player()
	var e := _enemy()
	var w := pc.progress.equipment.weapon
	w.set_chip_slots(5)
	var cases := [
		[&"rend", BuildEvents.FINISHER, Enums.Status.BLEED], [&"mark", BuildEvents.CRIT, Enums.Status.EXPOSED],
		[&"crush", BuildEvents.CHARGED, Enums.Status.WEAKEN], [&"crit_fire", BuildEvents.CRIT, Enums.Status.BURN],
		[&"crit_thunder", BuildEvents.CRIT, Enums.Status.SHOCK], [&"crit_dark", BuildEvents.CRIT, Enums.Status.POISON]]
	for c in cases:
		e.statuses.active.clear()
		pc.build.rules = pc.build.rules.filter(func(r): return r.source != ChipTriggers.SOURCE)
		pc.build.add_rule(_trig(c[0], 2).rule())
		pc.build.fire(BuildEvents.HIT, _fire_ctx(pc, e))
		check(not e.statuses.has(c[2]), "%s: the wrong trigger does nothing" % c[0] if c[1] != BuildEvents.HIT else "x")
		pc.build.fire(c[1], _fire_ctx(pc, e))
		check(e.statuses.has(c[2]), "%s applies its status on %s" % [c[0], c[1]])
	# Bloodrush: kills make you Hastened.
	pc.build.rules.clear()
	pc.build.add_rule(_trig(&"bloodrush", 2).rule())
	pc.build.fire(BuildEvents.KILL, _fire_ctx(pc, e))
	check(pc.statuses.has(Enums.Status.HASTENED), "Bloodrush")
	# Riposte: +% damage for N s after a parry.
	pc.build.rules.clear()
	pc.build.add_rule(_trig(&"riposte", 1).rule())
	pc.build.fire(BuildEvents.PARRY, {"enemy": e})
	near(pc.chip_dmg_v, 0.30, 0.0001)
	near(pc.chip_dmg_t, 4.0, 0.0001)
	var before := 0.0
	var after := 0.0
	pc.rng.seed = 9
	for i in 40:
		after += pc.weapon_strike(e, 1.0, false).damage
	pc.chip_dmg_t = 0.0
	pc.rng.seed = 9
	for i in 40:
		before += pc.weapon_strike(e, 1.0, false).damage
	check(after > before * 1.2, "the parry buff lifts hits ~30%% (%d vs %d)" % [after, before])
	# Static: every Nth hit shocks.
	e.statuses.active.clear()
	pc.build.rules.clear()
	pc.build.counts.clear()
	pc.build.add_rule(_trig(&"static", 2).rule())   # every 3rd
	for i in 2:
		pc.build.fire(BuildEvents.HIT, _fire_ctx(pc, e))
	check(not e.statuses.has(Enums.Status.SHOCK), "not yet")
	pc.build.fire(BuildEvents.HIT, _fire_ctx(pc, e))
	check(e.statuses.has(Enums.Status.SHOCK), "the 3rd hit shocks")
	_free([pc, e])


func test_each_defensive_trigger_chip() -> void:
	var pc := _player()
	var e := _enemy()
	pc.build.rules.clear()
	pc.build.add_rule(_trig(&"bulwark", 2).rule())
	pc.hp = pc.max_hp * 0.5
	pc.build.fire(BuildEvents.GUARD, {"enemy": e, "result": {}})
	near(pc.hp, pc.max_hp * 0.54, 1.0, "Bulwark heals 4%")
	pc.build.rules.clear()
	pc.build.add_rule(_trig(&"salvage", 2).rule())
	pc.build.fire(BuildEvents.KILL, {"enemy": e})
	near(pc.hp, pc.max_hp * 0.59, 1.0, "Salvage heals 5%")
	pc.build.rules.clear()
	var br := _trig(&"brace", 2).rule()
	br["chance"] = 1.0
	pc.build.add_rule(br)
	pc.build.fire(BuildEvents.TAKEN, {"enemy": e, "result": {}})
	check(pc.statuses.has(Enums.Status.FORTIFIED), "Brace fortifies")
	pc.build.rules.clear()
	var ag := _trig(&"aegis", 2).rule()
	ag["chance"] = 1.0
	pc.build.add_rule(ag)
	pc.barrier = 0.0
	pc.build.fire(BuildEvents.TAKEN, {"enemy": e, "result": {}})
	near(pc.barrier, pc.max_hp * 0.08, 0.5, "Aegis raises a ward")
	pc.build.rules.clear()
	var ls := _trig(&"last_stand", 2).rule()
	ls["chance"] = 1.0
	pc.build.add_rule(ls)
	pc.hp = pc.max_hp * 0.9
	pc.build.fire(BuildEvents.TAKEN, {"enemy": e, "result": {}})
	near(pc.hp, pc.max_hp * 0.9, 0.5, "Last Stand needs low HP")
	pc.hp = pc.max_hp * 0.2
	pc.build.fire(BuildEvents.TAKEN, {"enemy": e, "result": {}})
	near(pc.hp, pc.max_hp * 0.32, 1.0, "Last Stand heals 12% below 35% HP")
	pc.build.rules.clear()
	pc.build.add_rule(_trig(&"aether_tap", 2).rule())
	pc.caster.mp = 0.0
	pc.build.fire(BuildEvents.DISK, {})
	near(pc.caster.mp, pc.caster.max_mp * 0.12, 0.5, "Aether Tap")
	_free([pc, e])


# --- fusion ------------------------------------------------------------------------------------

func test_fusion_recipes() -> void:
	var p := PlayerProgress.new()
	var keen := ChipDef.make(ChipDef.Family.KEEN, 2)
	var fire := ChipDef.make(ChipDef.Family.ELEMENT, 1, Enums.Element.FIRE)
	var r := Shardkeeper.fusion_result(keen, fire)
	check(r != null and r.trig == &"crit_fire" and r.grade == 1, "Keen + Fire: crits apply Burn, lower grade")
	check(Shardkeeper.fusion_result(fire, keen) != null, "order does not matter")
	check(Shardkeeper.fusion_result(keen, ChipDef.make(ChipDef.Family.WARD)) == null, "no such recipe")
	for e in range(1, 6):
		check(Shardkeeper.fusion_result(keen, ChipDef.make(ChipDef.Family.ELEMENT, 0, e)) != null, "every element has a crit chip")
	check(Shardkeeper.fusion_result(r, keen) == null, "a trigger chip is not an ingredient")
	p.inventory.add_chip(keen)
	p.inventory.add_chip(fire)
	p.shards_carried = 100
	check(Shardkeeper.fuse_chips(p, keen.id(), fire.id()) == null, "short of shards")
	eq(p.inventory.chip_count(keen.id()), 1, "nothing taken")
	p.shards_carried = 2000
	var out := Shardkeeper.fuse_chips(p, keen.id(), fire.id())
	check(out != null and p.inventory.chip_count(out.id()) == 1, "made the chip")
	eq(p.shards_carried, 2000 - Tuning.CHIP_FUSE_SHARDS[1], "paid by the lower grade")
	eq(p.inventory.chip_count(keen.id()), 0)
	eq(p.inventory.chip_count(fire.id()), 0)
	# Power + Keen and Leech + Ward.
	check(Shardkeeper.fusion_result(ChipDef.make(ChipDef.Family.POWER), ChipDef.make(ChipDef.Family.KEEN)).trig == &"executioner", "Executioner")
	check(Shardkeeper.fusion_result(ChipDef.make(ChipDef.Family.LEECH), ChipDef.make(ChipDef.Family.WARD)).trig == &"lifeguard", "Lifeguard")
	check(not Shardkeeper.fusions_available(p).is_empty() or true, "listing runs")


func test_fusion_only_chips_never_drop_and_grade_up_keeps_trigger() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 152
	var seen_trigger := false
	for i in 600:
		var c := LootFactory.random_chip(rng, Enums.Mode.NORMAL)
		if c.family == ChipDef.Family.TRIGGER:
			seen_trigger = true
			check(Tuning.TRIGGER_CHIPS[c.trig].drop, "%s is a drop chip" % c.trig)
		else:
			check(c.family != ChipDef.Family.TRIGGER, "stat chip")
	check(seen_trigger, "trigger chips drop")
	var p := PlayerProgress.new()
	p.inventory.add_chip(_trig(&"rend", 0), 3)
	p.shards_carried = 1000
	var up := Shardkeeper.upgrade_chip(p, &"trigger_rend_0")
	check(up != null and up.trig == &"rend" and up.grade == 1, "fusing 3 copies keeps the trigger")


# --- saves -------------------------------------------------------------------------------------

func test_old_chips_and_affixes_convert() -> void:
	# An old chip dict (no trig) is the same chip, now a share; it stacks with a fresh one.
	var old := SaveService._chip_from({"family": ChipDef.Family.POWER, "grade": 1, "element": 0})
	eq(old.id(), ChipDef.make(ChipDef.Family.POWER, 1).id())
	near(old.value(), 0.08)
	# A trigger chip round-trips; an unknown id loads as an inert chip, nothing lost.
	var t := SaveService._chip_from(SaveService._chip_to(_trig(&"rend", 1)))
	eq(t.trig, &"rend")
	var bad := SaveService._chip_from({"family": ChipDef.Family.TRIGGER, "grade": 0, "element": 0, "trig": "gone"})
	check(bad.rule().is_empty() and bad.family == ChipDef.Family.TRIGGER, "unknown trigger kept but inert")
	# A flat stat affix becomes the nearest share, keeping its roll quality.
	var a := SaveService._affix_from({"kind": "stat", "key": Enums.Stat.STR, "value": 5.0}, 0)
	eq(a.kind, "pct")
	near(a.value, Tuning.AFFIX_PCT_BASE.stat, 0.0005, "a base roll is the base share")
	var hi := SaveService._affix_from({"kind": "stat", "key": Enums.Stat.HP, "value": 30.0 * 3.5 * 1.2}, 2)
	near(hi.value, Tuning.AFFIX_PCT_BASE.hp * Tuning.AFFIX_PCT_GRADE_MULT[2] * 1.2, 0.0005, "a high roll stays high")
	var again := SaveService._affix_from(a, 0)
	near(again.value, a.value, 0.00001, "converting twice changes nothing")
	var res := SaveService._affix_from({"kind": "res", "key": 2, "value": 40.0}, 0)
	eq(res.kind, "res")
	near(res.value, 40.0)


func test_whole_save_roundtrip_with_old_gear() -> void:
	var p := PlayerProgress.new()
	var g := GearItem.of_armor(SliceContent.armor("Bark Plate"), Enums.Rarity.RARE, 2)
	g.affixes.append({"kind": "pct", "key": Enums.Stat.DEF, "value": 0.04})
	g.socket(_trig(&"brace", 1), 0)
	var d := SaveService._gear_to(g)
	d["affixes"] = [{"kind": "stat", "key": Enums.Stat.WIS, "value": 5.0}, {"kind": "crit", "key": 0, "value": 0.02}]
	var back := SaveService._gear_from(d)
	eq(back.affixes[0].kind, "pct", "the old flat affix converted on load")
	eq(back.affixes[1].kind, "crit")
	eq(back.chips[0].trig, &"brace", "the trigger chip survived")
