extends TestCase
## Step 436 (PLAN-faults-2 C5): chip levels from timed Faults.


func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


func _delta(f := ChipDef.Family.POWER, level := 0, trig := &"") -> ChipDef:
	var c := ChipDef.make(f, 3, Enums.Element.NEUTRAL, trig)
	c.level = level
	return c


func _close(p: PlayerProgress, tier: int, seconds := 60.0) -> FaultRun:
	var f := FaultRun.new(tier)
	f.start()
	f.tick(seconds)
	for i in Tuning.FAULT_ROOMS:
		f.clear_room()
	f.finish()
	f.settle(p, _rng(1))
	return f


func test_a_timed_fault_pays_one_attempt_of_its_tier() -> void:
	var p := PlayerProgress.new()
	p.overload_open = true
	var f := _close(p, 3)
	eq(p.chip_attempts, {3: 1})
	check(f.chase_text().contains("1 tier 3 chip attempt."), f.chase_text())
	f.settle(p)
	eq(ChipLevels.total(p), 1, "once")
	_close(p, 3, Tuning.fault_time() + 1.0)
	eq(ChipLevels.total(p), 1, "not past the clock")
	p.fault_timed = Tuning.FAULT_CACHE_EVERY - 1
	var all := _close(p, Tuning.PURE_CUT_TIER).chase_text()
	check(all.contains("chip attempt, 1 Faultglass, a PURE CUT and a themed cache."), all)


func test_the_odds() -> void:
	near(ChipLevels.chance(1, 2), 0.8)
	near(ChipLevels.chance(4, 8), 0.8)
	near(ChipLevels.chance(5, 8), 0.4)
	near(ChipLevels.chance(1, 1), 0.6)
	near(ChipLevels.chance(5, 40), 0.8, 0.001, "never certain")
	near(ChipLevels.chance(5, 6), 0.0)
	var p := PlayerProgress.new()
	p.chip_attempts = {1: 1, 4: 1, 9: 2, 12: 1}
	eq(ChipLevels.tiers_for(p, _delta(ChipDef.Family.POWER, 1)), [4, 9, 12, 1], "the lowest tier with the best odds first")


func test_failure_costs_only_the_attempt() -> void:
	var p := PlayerProgress.new()
	p.inventory.add_chip(_delta(), 2)
	p.chip_attempts = {8: 200}
	var ref := {"id": _delta().id()}
	var rng := _rng(7)
	var ups := 0
	var before := 0
	while ChipLevels.can_level(ChipLevels.chip_of(p, ref)):
		var got := ChipLevels.try_level(p, ref, 8, rng)
		check(got != "", "an attempt was spent")
		ups += 1 if got == "up" else 0
		eq(ChipLevels.chip_of(p, ref).level, before + (1 if got == "up" else 0), "never down")
		before = ChipLevels.chip_of(p, ref).level
	eq(ups, 5)
	eq([p.inventory.chip_count(_delta().id()), p.inventory.chip_count(ref.id)], [1, 1], "one chip of the stack rose")
	var left := ChipLevels.total(p)
	eq(ChipLevels.try_level(p, ref, 8, rng), "", "top level")
	eq(ChipLevels.try_level(p, {"id": _delta().id()}, 3, rng), "", "no such attempt")
	eq(ChipLevels.total(p), left, "nothing spent")
	p.inventory.add_chip(ChipDef.make(ChipDef.Family.POWER, 2))
	eq(ChipLevels.try_level(p, {"id": &"power_2"}, 8, rng), "", "Gamma has no levels")


func test_a_worn_chip_rises_alone() -> void:
	var p := PlayerProgress.new()
	var w := GearItem.of_weapon(SliceContent.weapon("Longblade"), Enums.Rarity.EPIC, 2)
	var shared := _delta()
	w.socket(shared, 0)
	w.socket(shared, 1)
	p.inventory.add_gear(w)
	p.equipment.weapon = w
	p.chip_attempts = {8: 50}
	eq(ChipLevels.refs(p).size(), 2)
	while ChipLevels.try_level(p, {"gear": w, "slot": 0}, 8, _rng(p.chip_attempts[8])) != "up":
		pass
	eq([w.chips[0].level, w.chips[1].level], [1, 0], "its twin stays")
	near(p.equipment.power(), 0.16 * 1.05 + 0.16)


func test_levels_scale_every_chip_once() -> void:
	near(_delta(ChipDef.Family.POWER, 5).value(), 0.20)
	near(_delta(ChipDef.Family.WARD, 1).value(), 0.2205)
	check(_delta(ChipDef.Family.POWER, 1).describe().contains("16.8%"), _delta(ChipDef.Family.POWER, 1).describe())
	for id in Tuning.TRIGGER_CHIPS:
		var a := _delta(ChipDef.Family.TRIGGER, 0, id)
		var b := _delta(ChipDef.Family.TRIGGER, 5, id)
		check(str(a.rule()) != str(b.rule()) and a.describe() != b.describe(), "%s: %s" % [id, b.describe()])
	near(_delta(ChipDef.Family.TRIGGER, 5, &"rend").rule().effect.secs_mult, 1.5)
	near(_delta(ChipDef.Family.TRIGGER, 5, &"brace").rule().chance, 0.375)
	var aegis := _delta(ChipDef.Family.TRIGGER, 5, &"aegis").rule()
	near(aegis.chance, 0.3125)
	near(aegis.effect.v, 0.08, 0.001, "its chance grows, not its size too")
	near(_delta(ChipDef.Family.TRIGGER, 5, &"grounding").rule().effect.v, 0.9, 0.001, "capped")


func test_saved_grafted_and_not_fused() -> void:
	var p := PlayerProgress.new()
	var c := _delta(ChipDef.Family.KEEN, 3)
	p.inventory.add_chip(c)
	p.chip_attempts = {4: 2, 8: 1}
	p.items_held[Sapstones.item_id(0)] = 1
	var q := SaveService.from_dict(JSON.parse_string(JSON.stringify(SaveService.to_dict(p))))
	eq(q.chip_attempts, {4: 2, 8: 1})
	eq([q.inventory.chip_count(c.id()), q.inventory.chip_defs[c.id()].level], [1, 3])
	eq(SaveService._chip_from({"family": 0, "grade": 3, "element": 0}).level, 0, "older saves have none")
	eq(SaveService._chip_from({"family": 0, "grade": 2, "element": 0, "level": 4}).level, 0, "only Delta has levels")
	eq(SaveService.from_dict({}).chip_attempts if SaveService.from_dict({}) != null else {}, {})
	check(Shardkeeper.fusion_result(c, _delta()) == null and Shardkeeper.fusion_result(_delta(ChipDef.Family.KEEN), _delta()) != null, "a levelled chip isn't fused away")
	eq(Sapstones.graft_chip(p, c.id(), Sapstones.ORDER[0], 0).level, 3, "a graft keeps the level")
