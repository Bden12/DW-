extends TestCase
## Step 169 (Builds B11): glass chips and perks (Hard and up only, a real downside), early corruption at the
## Forge (reroll / twist, never destroys), and the save fields reading with defaults.


func _rng(seed_: int = 5) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	return r


func _drop(rng: RandomNumberGenerator, mode := Enums.Mode.NORMAL, weapon := true) -> GearItem:
	var g := GearItem.of_weapon(SliceContent.weapon("Longblade", 0)) if weapon else GearItem.of_armor(SliceContent.armor("Bark Plate", 0))
	return LootFactory.finish_gear(rng, g, {"rarity": Enums.Rarity.EPIC, "grade": 0, "prime": false, "chip_slots": 2,
		"stat_roll": 1.0, "affixes": 2})


func test_tuning_arrays_cover_every_mode() -> void:
	eq(Tuning.GLASS_CHIP_CHANCE.size(), Enums.Mode.size())
	eq(Tuning.GLASS_PERK_CHANCE.size(), Enums.Mode.size())
	eq(Tuning.GLASS_CHIP_CHANCE[0], 0.0, "Normal drops no glass")
	var odds := 0.0
	for k in Tuning.CORRUPT_ODDS:
		odds += Tuning.CORRUPT_ODDS[k]
	check(absf(odds - 1.0) < 0.001, "corruption odds sum to 1")


func test_glass_chips_drop_only_from_hard_and_up() -> void:
	var rng := _rng()
	for i in 600:
		check(not LootFactory.random_chip(rng, Enums.Mode.NORMAL).glass, "no glass chip on Normal")
	var seen := 0
	for i in 600:
		if LootFactory.random_chip(rng, Enums.Mode.HARD).glass:
			seen += 1
	check(seen > 0, "Hard drops some glass chips")
	check(seen < 200, "but not most")


func test_glass_perks_drop_only_from_hard_and_up() -> void:
	var rng := _rng(9)
	for i in 300:
		check(not GlassPerks.has(_drop(rng, Enums.Mode.NORMAL, i % 2 == 0).perk), "no glass perk on Normal")
	var seen := 0
	for i in 400:
		var g := LootFactory._gear(rng, GearItem.of_weapon(SliceContent.weapon("Longblade", 0)),
			{"rarity": Enums.Rarity.EPIC, "grade": 0, "prime": false, "chip_slots": 1, "stat_roll": 1.0, "affixes": 0},
			Enums.Element.NEUTRAL, Enums.Mode.VERY_HARD)["item"] as GearItem
		if GlassPerks.has(g.perk):
			seen += 1
			check(GlassPerks.valid(true, g.perk), "a weapon rolls a weapon glass perk")
	check(seen > 0, "Very Hard rolls glass perks")


func test_glass_chip_upside_and_downside() -> void:
	var plain := ChipDef.make(ChipDef.Family.POWER, 2)
	var glass := ChipDef.make(ChipDef.Family.POWER, 2)
	glass.glass = true
	check(glass.value() > plain.value(), "glass has the bigger upside")
	check(glass.glass_taken() > 0.0 and plain.glass_taken() == 0.0, "only glass costs damage taken")
	var ratio := glass.glass_taken() / glass.value()
	check(ratio >= 0.5 and ratio <= 0.67, "downside is half to two-thirds of the upside")
	check(glass.id() != plain.id(), "glass stacks apart")
	var e := Equipment.new()
	e.weapon = GearItem.of_weapon(SliceContent.weapon("Longblade", 0), Enums.Rarity.EPIC, 2)
	e.weapon.socket(glass, 0)
	eq(e.power(), glass.value(), "the upside reaches the power share")
	eq(e.glass_taken(), glass.glass_taken(), "the downside reaches damage taken")
	e.weapon.unsocket(0)
	eq(e.glass_taken(), 0.0, "taking it out removes the downside")


func test_glass_perk_applies_both_sides() -> void:
	var g := GearItem.of_weapon(SliceContent.weapon("Longblade", 0), Enums.Rarity.EPIC, 1)
	g.perk = &"glass_edge"
	var e := Equipment.new()
	e.weapon = g
	eq(e.power(), GlassPerks.up(&"glass_edge"))
	check(absf(e.glass_taken() - GlassPerks.down(&"glass_edge")) < 0.0001, "the perk costs damage taken")
	check(g.perk_name() == "Glass Edge" and g.perk_text().contains("take"), "named and described")
	g.perk = &"glass_fury"
	eq(g.crit_bonus(), GlassPerks.up(&"glass_fury"))
	var a := GearItem.of_armor(SliceContent.armor("Bark Plate", 0))
	a.perk = &"glass_mind"
	e.core = a
	eq(e.focus(), GlassPerks.up(&"glass_mind"))


func test_glass_chips_are_not_fusion_material() -> void:
	var a := ChipDef.make(ChipDef.Family.KEEN, 0)
	var b := ChipDef.make(ChipDef.Family.ELEMENT, 0, Enums.Element.FIRE)
	check(Shardkeeper.fusion_result(a, b) != null, "plain Keen + Element fuses")
	a.glass = true
	check(Shardkeeper.fusion_result(a, b) == null, "glass Keen does not")


func test_corruption_never_destroys() -> void:
	var rng := _rng(3)
	for i in 60:
		var g := _drop(rng, Enums.Mode.NORMAL, i % 2 == 0)
		var n := g.affixes.size()
		var r := Corruption.resolve(rng, g)
		check(["reroll", "twist", "none"].has(r.kind), "a known outcome")
		eq(g.affixes.size(), n, "no affix is lost")
		check(g.perk != &"", "the item keeps a perk")
		eq(g.warped, r.kind != "none")


func test_corruption_outcomes_and_once_per_item() -> void:
	var rng := _rng(4)
	var p := PlayerProgress.new()
	var g := _drop(rng)
	check(Corruption.blocker(p, g) != "", "needs gold and a stone")
	p.gold = 5000
	Sapstones.add(p, 0, 2)
	eq(Corruption.blocker(p, g), "")
	var gold := p.gold
	check(Corruption.pay(p, g), "paid")
	eq(p.gold, gold - Corruption.gold_cost(g))
	eq(Sapstones.count(p, 0), 1)
	var r := Corruption.resolve(rng, g, "twist")
	check(GlassPerks.valid(true, g.perk), "twist makes a glass perk")
	check(g.warped and r.text.contains("Twisted"), "marked")
	check(Corruption.blocker(p, g) == "already corrupted", "once per item")
	var h := _drop(rng)
	var before := h.affixes.duplicate(true)
	Corruption.resolve(rng, h, "reroll")
	var changed := 0
	for i in before.size():
		if h.affixes[i] != before[i]:
			changed += 1
	check(changed <= 1, "a reroll changes at most one affix")
	var n := _drop(rng)
	var snap := [n.perk, n.affixes.duplicate(true)]
	Corruption.resolve(rng, n, "none")
	eq([n.perk, n.affixes], snap, "'none' changes nothing")
	check(not n.warped, "and leaves the item open")
	eq(Corruption.outcome_for(0.0), "reroll")
	eq(Corruption.outcome_for(0.99), "none")


func test_saves_round_trip_and_old_saves_load() -> void:
	var rng := _rng(6)
	var p := PlayerProgress.new()
	var g := _drop(rng)
	g.perk = &"glass_edge"
	g.warped = true
	var gc := ChipDef.make(ChipDef.Family.HASTE, 1)
	gc.glass = true
	g.socket(gc, 0)
	p.inventory.add_gear(g)
	var spare := ChipDef.make(ChipDef.Family.KEEN, 2)
	spare.glass = true
	p.inventory.add_chip(spare, 2)
	var d := SaveService.to_dict(p)
	var q := SaveService.from_dict(d)
	var h := q.inventory.gear[0] as GearItem
	eq(h.perk, &"glass_edge")
	check(h.warped, "warped kept")
	check(h.chips[0] != null and h.chips[0].glass, "the socketed glass chip stays glass")
	var found := false
	for id in q.inventory.chip_defs:
		if q.inventory.chip_defs[id].glass and q.inventory.chip_count(id) == 2:
			found = true
	check(found, "bagged glass chips stay glass")
	# An old save: none of the new keys.
	for gd in d.gear:
		gd.erase("warped")
		for c in gd.chips:
			c.erase("glass")
	var old := SaveService.from_dict(d)
	var og := old.inventory.gear[0] as GearItem
	check(not og.warped, "old gear is not corrupted")
	check(not og.chips[0].glass, "old chips are plain")
	eq(og.perk, &"glass_edge", "a known perk id loads")
	# A glass perk on the wrong kind of piece loads as no perk.
	d.gear[0].wperk = "glass_mind"
	var bad := SaveService.from_dict(d)
	eq((bad.inventory.gear[0] as GearItem).perk, &"")
