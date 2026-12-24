extends TestCase
## Steps 405-406 (docs/PLAN-top-tier.md T1-T6): seed pools and trades, implicits, Mythic uniques, full corruption, names, saves.


func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


func _make(rng: RandomNumberGenerator, weapon := true, rarity := Enums.Rarity.EPIC, slots := 2) -> GearItem:
	var g := GearItem.of_weapon(SliceContent.weapon("Longblade", Enums.Grade.GAMMA)) if weapon else GearItem.of_armor(SliceContent.armor("Bark Plate", Enums.Grade.GAMMA))
	return LootFactory.finish_gear(rng, g, {"rarity": rarity, "grade": Enums.Grade.GAMMA, "prime": false, "chip_slots": slots,
		"stat_roll": 1.0, "affixes": Tuning.AFFIX_COUNT[rarity]})


func _owner(g: GearItem, seeds := 1) -> PlayerProgress:
	var p := PlayerProgress.new()
	p.inventory.add_gear(g)
	BlightSeeds.add(p, Ascension.seed_type(g), seeds)
	return p


func test_every_seed_type_has_a_boss() -> void:
	for t in BlightSeeds.TYPES:
		check(BlightSeeds.sources(t).size() >= (1 if t == BlightSeeds.PRISM else 2), "%s has its bosses" % t)
	for b in BlightSeeds.POOLS:
		check(BossUniques.bosses().has(b), "%s is a kill the game rolls seeds for" % b)
		check(BlightSeeds.pool(b).size() in [2, 3], "%s drops 2-3 types" % b)
		for t in BlightSeeds.pool(b):
			check(BlightSeeds.TYPES.has(t), "a real type")
	for t in Enums.WEAPON_TYPE_NAMES.size():
		check(BlightSeeds.TYPES.has(StringName(Enums.WEAPON_TYPE_NAMES[t].to_lower())), "a seed per weapon type")


func test_seed_trade() -> void:
	var p := PlayerProgress.new()
	BlightSeeds.add(p, &"shot", 2)
	check(not BlightSeeds.trade(p, &"slash"), "two are too few")
	BlightSeeds.add(p, BlightSeeds.PRISM, 1)
	eq(BlightSeeds.trade_cost(p, BlightSeeds.PRISM), {}, "no Prism for sale")
	BlightSeeds.add(p, &"blast", 1)
	eq(BlightSeeds.trade_cost(p, &"slash"), {&"shot": 2, &"blast": 1}, "the Prism is kept while it can be")
	check(BlightSeeds.trade(p, &"slash"), "traded")
	eq([BlightSeeds.count(p, &"slash"), BlightSeeds.count(p, &"shot"), BlightSeeds.total(p)], [1, 0, 2])


func test_implicits_are_whole() -> void:
	for f in SliceContent.FAMILIES:
		check(Implicits.MYTHIC_NAMES.has(f), "%s has a mythic name" % f)
	for id in Tuning.IMPLICITS:
		check(not Implicits.describe(id).contains("{"), "%s's text is filled in" % id)
		if Tuning.IMPLICITS[id].get("prime", false):
			continue
		check(not Implicits.rules(id).is_empty(), "%s does something" % id)
		check(Implicits.describe(id) != Implicits.describe(id, 0.5), "%s is weaker as a unique" % id)
		for r in Implicits.rules(id):
			check(r.source == Implicits.SOURCE, "its source")
			check(BuildEvents.ALL.has(r.get("trigger", &"")) or r.has("mod"), "a real trigger or mod")
	eq(Implicits.rules(&"hungering", 0.5)[0].effect.v, 0.015)


func test_mythics_carry_a_unique() -> void:
	var rng := _rng(2)
	for i in 30:
		var g := _make(rng, i % 2 == 0, Enums.Rarity.MYTHIC)
		check(Implicits.valid(g, g.unique, true), "a unique of its slot")
		check(not Implicits.pool(g).has(g.unique), "ascending gives another")
	eq(_make(rng, true, Enums.Rarity.LEGENDARY).unique, &"")


func test_blockers() -> void:
	var rng := _rng(3)
	var g := _make(rng)
	var p := _owner(g, 0)
	eq(Ascension.blocker(p, g), "needs a Slash Blightseed")
	BlightSeeds.add(p, BlightSeeds.PRISM)
	eq(Ascension.blocker(p, g), "", "a Prism fits")
	g.locked = true
	eq(Ascension.blocker(p, g), "Locked")
	g.locked = false
	p.equipment.weapon = g
	eq(Ascension.blocker(p, g), "Unequip first")
	eq(Ascension.corrupt(rng, p, g), {}, "blocked: nothing happens")
	eq(BlightSeeds.count(p, BlightSeeds.PRISM), 1, "and no seed is spent")
	p.equipment.weapon = null
	check(Ascension.blocker(p, _make(rng, true, Enums.Rarity.RARE)).contains("Epic"), "Epic or better")
	g.warped = true
	eq(Ascension.blocker(p, g), "", "early corruption doesn't close it")


func test_ascend_names_and_closes() -> void:
	var rng := _rng(4)
	var g := _make(rng)
	var p := _owner(g)
	eq(Ascension.corrupt(rng, p, g, "ascend").kind, "ascend")
	eq(BlightSeeds.total(p), 0, "the seed is spent")
	check(g.is_ascended() and g.row_name().begins_with("Oathblade Gamma, the "), g.row_name())
	check(g.describe().contains(Implicits.describe(g.implicit)), "the card says what it does")
	p.gold = 10000000
	for s in 3:
		Sapstones.add(p, s, 5)
	BlightSeeds.add(p, &"slash")
	eq(Ascension.blocker(p, g), "already ascended")
	eq(Masterwork.blocker(p, g), Ascension.CLOSED)
	eq(Corruption.blocker(p, g), Ascension.CLOSED)
	eq(Reroll.blocker(p, g, {"kind": "perk"}, Reroll.STONE), Ascension.CLOSED)
	g.prime = true
	eq(PrimeUpgrade.blocker(g, [], p), Ascension.CLOSED)
	g.prime = false
	var other := _make(rng)
	other.prime = true
	check(not PrimeUpgrade.fodder_candidates(other, p).has(g), "never fodder")


func test_reforge_twist_none_leave_it_open() -> void:
	var rng := _rng(5)
	for i in 40:
		var g := _make(rng, i % 2 == 0, Enums.Rarity.LEGENDARY)
		var p := _owner(g, 3)
		var before := g.affixes.duplicate(true)
		var r := Ascension.corrupt(rng, p, g, "twist")
		var changed := range(before.size()).filter(func(k): return before[k] != g.affixes[k]).size()
		check(changed <= 2 and (r.kind == "none") == (changed == 0), "two affixes move, or it says nothing did")
		for a in g.affixes:
			check(a.value <= Ascension.affix_top(a, g.grade()) + 0.0001, "never past its top roll")
		eq(Ascension.corrupt(rng, p, g, "reforge").kind, "reforge")
		eq(g.affixes.size(), before.size(), "as many affixes as before")
		eq(Ascension.corrupt(rng, p, g, "none").kind, "none")
		BlightSeeds.add(p, Ascension.seed_type(g))
		eq(Ascension.blocker(p, g), "", "still open")


func test_shatter_gives_back_what_the_plan_says() -> void:
	var rng := _rng(6)
	var g := _make(rng)
	g.prime = true
	g.prime_level = 10
	g.masterwork = 10
	g.socket(ChipDef.make(ChipDef.Family.POWER, 2), 0)
	var p := _owner(g)
	p.loadouts[0] = {"gear": [g, null, null], "names": [g.full_name(), "", ""], "relic": &"", "relic2": &"", "spells": [&"", &""]}
	eq(Ascension.corrupt(rng, p, g, "shatter").kind, "shatter")
	check(not p.inventory.gear.has(g), "gone")
	eq(p.inventory.chip_count(ChipDef.make(ChipDef.Family.POWER, 2).id()), 1, "the chip is back")
	eq(int(p.inventory.materials[Tuning.PRIME_MATERIAL]), 4, "four Spire Cores")
	eq(int(p.inventory.materials[Dismantle.component_id(g)]), 24, "24 components")
	eq(Sapstones.count(p, 2), 2, "two Radiant Sapstones")
	check(Loadouts._held(p, p.loadouts[0], 0) == null, "its loadout knows it is gone")
	var q := SaveService.from_dict(SaveService.to_dict(p))
	check(Loadouts._held(q, q.loadouts[0], 0) == null and String(q.loadouts[0].names[0]) != "", "also after a load")


func test_odds_in_the_end() -> void:
	for o in [Tuning.ASCEND_ODDS, Tuning.ASCEND_ODDS_PRIME]:
		check(absf(o.values().reduce(func(a, b): return a + b, 0.0) - 1.0) < 0.0001, "the odds sum to 1")
	var rng := _rng(7)
	var g := _make(rng)
	for prime in [false, true]:
		g.prime = prime
		g.prime_level = 10 if prime else 0
		var won := 0
		var tries := 0
		for i in 4000:
			var k := ""
			while not k in ["ascend", "shatter"]:
				k = Ascension.outcome_for(g, rng.randf())
				tries += 1
			won += int(k == "ascend")
		check(absf(won / 4000.0 - (0.80 if prime else 0.667)) < 0.03, "ascends in the end %.3f" % (won / 4000.0))
		check(absf(tries / 4000.0 - (4.0 if prime else 3.33)) < 0.25, "seeds used %.2f" % (tries / 4000.0))


func test_prime_ten_implicits() -> void:
	var g := _make(_rng(8), true, Enums.Rarity.MYTHIC, 5)
	g.prime = true
	g.prime_level = 9
	check(not Implicits.pool(g).has(&"overfull"), "not below +10")
	g.prime_level = 10
	check(Implicits.pool(g).has(&"overfull") and Implicits.pool(g).has(&"awakened"), "both at +10")
	eq(Implicits.prime_every(g), Tuning.PRIME_EVERY_N)
	g.implicit = &"awakened"
	eq(Implicits.prime_every(g), 3)
	g.implicit = &"overfull"
	g.set_chip_slots(6)
	eq(g.chip_slots, 6, "a sixth slot")
	g.socket(ChipDef.make(ChipDef.Family.POWER, 2), 5)
	var p := PlayerProgress.new()
	p.inventory.add_gear(g)
	var h: GearItem = SaveService.from_dict(SaveService.to_dict(p)).inventory.gear[0]
	check(h.chip_slots == 6 and h.chips[5] != null, "kept by a save, chip and all")


func test_saves() -> void:
	var g := _make(_rng(9), true, Enums.Rarity.MYTHIC)
	g.unique = &"swift"
	g.implicit = &"echoing"
	var p := PlayerProgress.new()
	p.inventory.add_gear(g)
	var d := SaveService.to_dict(p)
	var h: GearItem = SaveService.from_dict(d).inventory.gear[0]
	eq([h.implicit, h.unique, h.row_name()], [&"echoing", &"swift", g.row_name()])
	d.gear[0]["implicit"] = "from_the_future"
	d.gear[0]["unique"] = "unmoved"
	h = SaveService.from_dict(d).inventory.gear[0]
	eq([h.implicit, h.unique], [&"", &""], "unknown or armor-only: none")
	d.gear[0].erase("implicit")
	d.gear[0].erase("unique")
	h = SaveService.from_dict(d).inventory.gear[0]
	check(h.implicit == &"" and Implicits.valid(h, h.unique, true), "an old Mythic rolls its unique")


func test_the_worn_piece_gives_its_rules() -> void:
	var player := PlayerController.new()
	player.progress = PlayerProgress.new()
	player.build = BuildEvents.new(player)
	var g := _make(_rng(10))
	g.implicit = &"piercing"
	player.progress.equipment.weapon = g
	player._sync_chip_rules()
	check(player.build.rules.any(func(r): return r.get("source") == Implicits.SOURCE), "worn: on")
	player.progress.equipment.weapon = null
	player._sync_chip_rules()
	check(not player.build.rules.any(func(r): return r.get("source") == Implicits.SOURCE), "off: gone")
	player.free()


func test_the_wells_pages() -> void:
	var player := PlayerController.new()
	player.progress = PlayerProgress.new()
	var p := player.progress
	var g := _make(_rng(11))
	p.inventory.add_gear(g)
	var menu := MenuScreen.new()
	eq(GameMenus._well_root(menu, player).size(), 4)
	check(GameMenus._ascend_items(menu, player, null)[0].disabled, "no seed: closed")
	BlightSeeds.add(p, &"slash")
	check(not GameMenus._ascend_items(menu, player, null)[0].disabled, "a seed opens it")
	var row: Dictionary = GameMenus._ascend_confirm(menu, player, g, null)[0]
	check(String(row.desc).contains("SHATTER 10%") and String(row.desc).contains("Ascend 20%"), "the odds are shown first")
	eq(GameMenus._seed_page(menu, player, null).size(), BlightSeeds.open_types().size() + 1)
	menu.free()
	player.free()


func _foe(root: Node3D, x: float) -> Enemy:
	var e := SliceContent.make_enemy("Gristlehop")
	e.setup("Gristlehop", 20, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
	e.can_leash = false
	root.add_child(e)
	e.global_position = Vector3(x, 0, 0)
	return e


func test_the_stormcaller_arcs_and_the_quaking_shakes() -> void:
	var root := Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(root)
	var pl := PlayerController.new()
	root.add_child(pl)
	pl.progress = PlayerProgress.new()
	var foes: Array = [_foe(root, 0), _foe(root, 4), _foe(root, 8), _foe(root, 12), _foe(root, 40)]
	var b := BuildEvents.new(pl)
	for r in Implicits.rules(&"stormcaller"):
		b.add_rule(r)
	var ctx := {"enemy": foes[0], "result": {"damage": 50, "blocked": false}}
	for i in 4:
		b.fire(BuildEvents.HIT, ctx)
	check(foes[1].hp == foes[1].max_hp, "not before the 5th hit")
	b.fire(BuildEvents.HIT, ctx)
	check(foes[0].hp == foes[0].max_hp, "the struck enemy takes no second hit")
	check(foes[1].hp < foes[1].max_hp and foes[2].hp < foes[2].max_hp, "two more, each from the last")
	check(foes[3].hp == foes[3].max_hp and foes[4].hp == foes[4].max_hp, "and no further")
	var q := BuildEvents.new(pl)
	for r in Implicits.rules(&"quaking"):
		q.add_rule(r)
	q.fire(BuildEvents.FINISHER, {"enemy": foes[3], "result": {"damage": 50, "blocked": false}})
	check(foes[3].hp < foes[3].max_hp and foes[4].hp == foes[4].max_hp, "the shockwave stays near the blow")
	root.free()


func test_text_reads_plainly() -> void:
	check(Implicits.describe(&"swift").contains("a 100% chance"), Implicits.describe(&"swift"))
	check(Implicits.describe(&"piercing", 0.5).contains("7.5%"), Implicits.describe(&"piercing", 0.5))
