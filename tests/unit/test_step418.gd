extends TestCase
## Step 418 (docs/PLAN-top-tier.md row T10): the Pure Cut: what pays one, what it does, and that a cut piece stays pure.


func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


func _make(s := 1, weapon := true, rarity := Enums.Rarity.MYTHIC) -> GearItem:
	var g := GearItem.of_weapon(SliceContent.weapon("Longblade", Enums.Grade.OMEGA)) if weapon else GearItem.of_armor(SliceContent.armor("Bark Plate", Enums.Grade.OMEGA))
	return LootFactory.finish_gear(_rng(s), g, {"rarity": rarity, "grade": Enums.Grade.OMEGA, "prime": false, "chip_slots": 2,
		"stat_roll": 1.05, "affixes": Tuning.AFFIX_COUNT[rarity]})


func _owner(g: GearItem, cuts := 1) -> PlayerProgress:
	var p := PlayerProgress.new()
	p.inventory.add_gear(g)
	p.inventory.add_material(PureCut.CUT, cuts)
	return p


func _close(p: PlayerProgress, tier: int, rng: RandomNumberGenerator, seconds := 60.0) -> FaultRun:
	var f := FaultRun.new(tier)
	f.start()
	f.tick(seconds)
	for i in Tuning.FAULT_ROOMS:
		f.clear_room()
	f.finish()
	f.settle(p, rng)
	return f


func _pure(g: GearItem) -> bool:
	return is_equal_approx(g.stat_roll, 1.3) and g.affixes.all(func(a): return a.value >= Ascension.affix_top(a, g.grade()) - 0.0001)


func test_the_first_is_certain_then_rare() -> void:
	var rng := _rng(3)
	var p := PlayerProgress.new()
	p.overload_open = true
	_close(p, Tuning.PURE_CUT_TIER - 1, rng)
	_close(p, Tuning.PURE_CUT_TIER, rng, Tuning.fault_time() + 1.0)
	eq([PureCut.count(p), p.fault_pure], [0, false], "not below the tier, nor late")
	var f := _close(p, Tuning.PURE_CUT_TIER, rng)
	check(PureCut.count(p) == 1 and f.chase_text().contains("PURE CUT"), "the first pays")
	check(SaveService.from_dict(SaveService.to_dict(p)).fault_pure, "saved, so it is first only once")
	for i in 2000:
		_close(p, Tuning.PURE_CUT_TIER, rng)
	check(absf((PureCut.count(p) - 1) / 2000.0 - Tuning.PURE_CUT_CHANCE) < 0.02, "then rarely: %d in 2000" % (PureCut.count(p) - 1))


func test_the_message_names_all_three() -> void:
	var p := PlayerProgress.new()
	p.overload_open = true
	p.fault_timed = Tuning.FAULT_CACHE_EVERY - 1
	var t := _close(p, Tuning.PURE_CUT_TIER, _rng(1)).chase_text()
	check(t.contains("1 Faultglass, a PURE CUT and a themed cache."), t)


func test_a_cut_tops_every_roll_and_it_stays_so() -> void:
	for s in 20:
		var g := _make(s, s % 2 == 0)
		var p := _owner(g)
		check(PureCut.cut(p, g) and _pure(g), "every roll at its top")
		eq(PureCut.count(p), 0, "spent")
		var rng := _rng(s)
		for i in 10:
			var t := {"kind": "affix", "index": i % g.affixes.size()}
			Reroll.apply(g, t, Reroll.roll_new(rng, g, t))
		check(_pure(g), "after rerolls")
		BlightSeeds.add(p, Ascension.seed_type(g), 2)
		Ascension.corrupt(rng, p, g, "reforge")
		check(_pure(g), "after a reforge")
		eq(Ascension.corrupt(rng, p, g, "twist").kind, "none", "and it never twists")
		check(_pure(g), "still")


func test_blockers_names_save_shatter() -> void:
	var g := _make()
	var p := _owner(g, 0)
	eq(PureCut.blocker(p, g), "needs a Pure Cut")
	var was := g.affixes.duplicate(true)
	check(not PureCut.cut(p, g) and g.affixes == was and not g.pure, "nothing changes")
	p.inventory.add_material(PureCut.CUT, 2)
	eq(PureCut.blocker(p, _make(1, true, Enums.Rarity.LEGENDARY)), "Mythic only")
	g.implicit = &"echoing"
	eq(PureCut.blocker(p, g), Ascension.CLOSED)
	g.implicit = &""
	g.aetherforged = true
	var row := g.row_name()
	PureCut.cut(p, g)
	eq(PureCut.blocker(p, g), "already Pure-cut")
	check(g.full_name().begins_with("Mythic Pure-cut Aetherforged Longblade Omega"), g.full_name())
	eq(g.row_name(), row, "rows stay short")
	var prime := _make(2)
	prime.prime = true
	check(not PrimeUpgrade.fodder_candidates(prime, p).has(g), "never fodder")
	var d := SaveService.to_dict(p)
	var h: GearItem = SaveService.from_dict(d).inventory.gear[0]
	check(h.pure and _pure(h), "kept by a save")
	d.gear[0].erase("pure")
	d.fault.erase("pure")
	var old := SaveService.from_dict(d)
	check(not old.inventory.gear[0].pure and not old.fault_pure, "an older save loads without")
	BlightSeeds.add(p, &"slash")
	Ascension.corrupt(_rng(5), p, g, "shatter")
	eq([PureCut.count(p), Aetherforge.glass(p)], [1, Tuning.AETHERFORGE_COST], "a shatter returns the glass, not the cut")
