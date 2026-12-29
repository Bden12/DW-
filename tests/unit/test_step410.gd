extends TestCase
## Step 410 (docs/PLAN-top-tier.md row T9): Faultglass from timed Faults, the Aetherforge, the themed Fault cache.


func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


func _make(weapon := true, rarity := Enums.Rarity.MYTHIC) -> GearItem:
	var g := GearItem.of_weapon(SliceContent.weapon("Longblade", Enums.Grade.OMEGA)) if weapon else GearItem.of_armor(SliceContent.armor("Bark Plate", Enums.Grade.OMEGA))
	return LootFactory.finish_gear(_rng(1), g, {"rarity": rarity, "grade": Enums.Grade.OMEGA, "prime": false, "chip_slots": 2,
		"stat_roll": 1.0, "affixes": Tuning.AFFIX_COUNT[rarity]})


func _owner(g: GearItem, glass := Tuning.AETHERFORGE_COST) -> PlayerProgress:
	var p := PlayerProgress.new()
	p.inventory.add_gear(g)
	p.inventory.add_material(Aetherforge.GLASS, glass)
	return p


func _close(p: PlayerProgress, tier: int, seconds := 60.0) -> FaultRun:
	var f := FaultRun.new(tier)
	f.start()
	f.tick(seconds)
	for i in Tuning.FAULT_ROOMS:
		f.clear_room()
	f.finish()
	f.settle(p)
	return f


func test_only_timed_faults_of_the_tier_pay() -> void:
	var p := PlayerProgress.new()
	p.overload_open = true
	check(not _close(p, Tuning.AETHERFORGE_TIER - 1).chase_text().contains("Faultglass"), "below the tier")
	_close(p, Tuning.AETHERFORGE_TIER, Tuning.fault_time() + 1.0)
	eq([Aetherforge.glass(p), p.fault_timed], [0, 0], "nor past the clock")
	var f := _close(p, Tuning.AETHERFORGE_TIER)
	f.settle(p)
	eq([Aetherforge.glass(p), p.fault_timed], [1, 1], "one each, once")
	p.fault_key = 40
	_close(p, Tuning.AETHERFORGE_TIER)
	eq(Aetherforge.glass(p), 2, "also below your key")


func test_every_tenth_pays_a_cache() -> void:
	var p := PlayerProgress.new()
	p.overload_open = true
	for i in Tuning.FAULT_CACHE_EVERY * 2:
		eq(FaultRun.to_next_cache(p), Tuning.FAULT_CACHE_EVERY - i % Tuning.FAULT_CACHE_EVERY)
		var f := _close(p, Tuning.AETHERFORGE_TIER)
		eq(f.caches, 1 if (i + 1) % Tuning.FAULT_CACHE_EVERY == 0 else 0, "run %d" % (i + 1))
	eq(BuildTargets.caches(p), 2)
	var q := SaveService.from_dict(SaveService.to_dict(p))
	eq([q.fault_timed, BuildTargets.caches(q), Aetherforge.glass(q)], [20, 2, 20], "saved")


func test_the_cache_is_always_a_mythic_omega_in_the_theme() -> void:
	var rng := _rng(4)
	var themes: Array = BuildTargets.statuses() + BuildTargets.weapon_families() + BuildTargets.armor_families()
	for t in themes:
		for i in 4:
			var p := PlayerProgress.new()   # no mode open: the grade doesn't follow your modes
			check(BuildTargets.open_cache(p, t, rng) == null, "none held")
			p.items_held[BuildTargets.CACHE_ITEM] = 1
			var g := BuildTargets.open_cache(p, t, rng)
			eq([g.rarity, g.grade()], [Enums.Rarity.MYTHIC, Enums.Grade.OMEGA], t.name)
			check(t.families.has(g.weapon.family if g.is_weapon() else g.armor.family), "in the theme")
			check(Implicits.valid(g, g.unique, true) and g.perk != &"", "a unique and a perk")
			if int(t.status) > 0:
				eq(BuildTargets.perk_status(g.perk), int(t.status), "the theme's status")
			check(p.inventory.gear.has(g) and BuildTargets.caches(p) == 0, "in the bag, the cache spent")
	var full := PlayerProgress.new()
	full.items_held[BuildTargets.CACHE_ITEM] = 1
	while not full.inventory.is_full():
		full.inventory.add_gear(_make())
	check(BuildTargets.open_cache(full, themes[0], rng) == null and BuildTargets.caches(full) == 1, "a full bag spends nothing")


func test_aetherforge_raises_only_the_pieces_own_stats() -> void:
	for weapon in [true, false]:
		var g := _make(weapon)
		var p := _owner(g)
		var atk := g.atk()
		var pct := g.stat_pct().defense
		var price := [g.price(), g.sell_price()]
		var before := g.stat_bonus()
		var own := StatBlock.new() if weapon else g.armor.stats()
		check(Aetherforge.forge(p, g), "forged")
		near(g.atk(), atk * 1.25, 0.01, "ATK")
		near(g.stat_bonus().defense - before.defense, own.defense * 0.25, 0.01, "armor stats")
		eq(g.stat_bonus().resistances, before.resistances, "resistances stay")
		eq([g.stat_pct().defense, [g.price(), g.sell_price()]], [pct, price], "affixes and prices stay")
		eq(Aetherforge.glass(p), 0, "paid")


func test_blockers() -> void:
	var g := _make()
	var p := _owner(g, Tuning.AETHERFORGE_COST - 1)
	eq(Aetherforge.blocker(p, g), "needs 5 Faultglass")
	check(not Aetherforge.forge(p, g) and Aetherforge.glass(p) == 4 and not g.aetherforged, "nothing spent")
	p.inventory.add_material(Aetherforge.GLASS, 6)
	eq(Aetherforge.blocker(p, _make(true, Enums.Rarity.LEGENDARY)), "Mythic only")
	g.implicit = &"echoing"
	eq(Aetherforge.blocker(p, g), Ascension.CLOSED)
	g.implicit = &""
	p.equipment.weapon = g
	check(Aetherforge.forge(p, g), "a worn piece works")
	eq(Aetherforge.blocker(p, g), "already Aetherforged")
	eq(Aetherforge.glass(p), 5, "once")
	p.equipment.weapon = null
	var other := _make()
	other.prime = true
	check(not PrimeUpgrade.fodder_candidates(other, p).has(g), "never fodder")


func test_names_card_save_and_shatter() -> void:
	var g := _make()
	var p := _owner(g)
	var row := g.row_name()
	Aetherforge.forge(p, g)
	check(g.full_name().begins_with("Mythic Aetherforged Longblade Omega"), g.full_name())
	eq(g.row_name(), row, "rows stay short")
	check(g.describe().contains("Aetherforged: +25%"), "the card says it")
	var d := SaveService.to_dict(p)
	var h: GearItem = SaveService.from_dict(d).inventory.gear[0]
	check(h.aetherforged and is_equal_approx(h.atk(), g.atk()), "kept by a save")
	d.gear[0].erase("aetherforged")
	d.fault.erase("timed")
	var old := SaveService.from_dict(d)
	check(not old.inventory.gear[0].aetherforged and old.fault_timed == 0, "an older save loads without")
	BlightSeeds.add(p, &"slash")
	check(Ascension.refund_text(g).contains("5 Faultglass"), "the question names it")
	eq(Ascension.corrupt(_rng(5), p, g, "shatter").kind, "shatter")
	eq(Aetherforge.glass(p), 5, "back after a shatter")
