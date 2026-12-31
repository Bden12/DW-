extends TestCase
## Step 676 (playtest 6 row G): the Lantern Deep's own gear: saves, locks, no leaks, the perks' numbers, the relief cap and the odds.

const FAR := Vector3(1500, 0, 1500)


func _piece(id: StringName, rarity := Enums.Rarity.RARE) -> GearItem:
	return DeepGear.make(dice, id, {"rarity": rarity, "grade": Enums.Grade.BETA, "prime": false, "chip_slots": 1, "stat_roll": 1.0, "affixes": 2})


var dice := rng(676)


func _player(ids: Array) -> PlayerController:
	var pr := PlayerProgress.new()
	pr.level = 60
	for id in ids:
		var g := _piece(id)
		pr.inventory.add_gear(g)
		if g.is_weapon():
			pr.equipment.weapon = g
		elif g.armor.slot == ArmorDef.Slot.CORE:
			pr.equipment.core = g
		else:
			pr.equipment.board = g
	var p := PlayerController.new()
	p.setup(pr, SliceContent.form(&"cindrel"))
	tree.root.add_child(p)
	own(p)
	p.set_physics_process(false)
	p.global_position = FAR
	if pr.equipment.weapon != null:
		p.equip_weapon(pr.equipment.weapon)
	p._sync_chip_rules()
	return p


func _foe(at: Vector3) -> Enemy:
	var e := SliceContent.make_enemy("Gristlehop")
	e.setup("Gristlehop", 40, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
	tree.root.add_child(e)
	own(e)
	e.set_physics_process(false)
	e.global_position = at
	return e


func _light() -> DeepLight:
	var l := DeepLight.new()
	tree.root.add_child(l)
	own(l)
	return l


func test_the_table_is_two_boards_two_cores_three_weapons() -> void:
	var n := {"board": 0, "core": 0, "weapon": 0}
	for id in DeepGear.ROWS:
		var g := _piece(id)
		eq(g.perk, id, "the perk survives the drop's own rolls")
		n["weapon" if g.is_weapon() else ("core" if g.armor.slot == ArmorDef.Slot.CORE else "board")] += 1
		check(g.full_name().contains(DeepGear.piece_name(id)) and g.perk_text() != "" and g.perk_name() != "", "%s is named" % id)
		check(Tuning.DEEP_GEAR.has(id) and not DeepGear.rules(id).is_empty() or id == &"deep_tithe", "%s has numbers and rules" % id)
	eq(n, {"board": 2, "core": 2, "weapon": 3})
	for id in [&"deep_afterglow", &"deep_lampwake", &"deep_tracer"]:   # step 681: their circles burn as long or longer than the loan
		check(DeepGear.describe(id).contains("holds off the Hush for 4 s in all"), "%s says how long its light helps" % id)


func test_saves() -> void:
	for id in DeepGear.ROWS:
		var g := _piece(id)
		var back := SaveService._gear_from(JSON.parse_string(JSON.stringify(SaveService._gear_to(g))))
		eq(back.perk, id, "%s loads" % id)
		eq(back.full_name(), g.full_name())
	var wrong := SaveService._gear_to(_piece(&"deep_lampwake"))
	wrong.family = "Spear"
	eq(SaveService._gear_from(wrong).perk, &"", "not on another family")
	var p := PlayerProgress.new()
	p.deep_dry = 3
	var d := SaveService.to_dict(p)
	eq(SaveService.from_dict(d).deep_dry, 3)
	d.deep.erase("dry")
	eq(SaveService.from_dict(d).deep_dry, 0, "an older save has no dry trips")


func test_the_perk_is_locked() -> void:
	var p := PlayerProgress.new()
	p.gold = 1000000
	for id in DeepGear.ROWS:
		var g := _piece(id)
		check(Reroll.targets(g).all(func(t): return t.kind == "affix"), "only affixes reroll")
		eq(Reroll.blocker(p, g, {"kind": "perk"}, Reroll.STONE), "a Deep perk is fixed")
		for kind in ["twist", "reroll", "none"]:
			Corruption.resolve(dice, g, kind)
			eq(g.perk, id, "the Blightwell's %s leaves it" % kind)
		g.affixes.clear()
		eq(Corruption.resolve(dice, g, "twist").kind, "none")
		eq(g.perk, id)
		check(not LootFilter._may_take(p, g), "the filter never takes it")


func test_no_leaks() -> void:
	for fam in SliceContent.FAMILIES + SliceContent.ARMOR_FAMILIES:
		for id in WeaponPerks.pool(fam) + WeaponPerks.mastery(fam) + ArmorPerks.pool(fam):
			check(not DeepGear.has(id), "%s rolls no Deep perk" % fam)
	var p := PlayerProgress.new()
	p.add_kill(&"spire_leviathan")
	var roller := LootRoller.new()
	var found := 0
	for i in 1500:      # chests, enemies, bosses and Faults all go through this
		var made := LootFactory.make(dice, DeepGear.roll_drop(dice, roller, 60, Enums.Mode.NIGHTMARE, 10), Enums.Mode.NIGHTMARE)
		if made.type == "gear":
			found += int(DeepGear.is_deep(made.item))
			for t in Reroll.targets(made.item):
				var r := Reroll.roll_new(dice, made.item, t)
				found += int(DeepGear.has(r.get("perk", &"")))
			Corruption.resolve(dice, made.item)
			found += int(DeepGear.is_deep(made.item))
	for s: Shop in [Shop.armory(true, SliceContent.ARMOR_FAMILIES), Shop.arms_dealer(true)]:
		for e in s.entries:
			if e.get("item") is GearItem:
				found += int(DeepGear.is_deep(e.item))
	for theme in BuildTargets.weapon_families() + BuildTargets.armor_families(p) + BuildTargets.statuses():
		for i in 5:
			found += int(DeepGear.is_deep(BuildTargets.make_gear(dice, theme, Enums.Grade.GAMMA)))
	eq(found, 0, "nothing outside the Deep makes one")
	var arena: Node = load("res://scripts/world/test_arena.gd").new()
	arena.progress = p
	for source in Tuning.DEEP_GEAR_DROP.odds:
		p.deep_dry = 99
		check(arena._deep_find(source, Vector3.ZERO) == null, "%s gives nothing out of the Deep" % source)
	arena.free()


func test_perks_anywhere() -> void:
	var p := _player([&"deep_embrace", &"deep_lamplighter", &"deep_brand"])
	var foe := _foe(FAR + Vector3(2, 0, 0))
	var B := BuildEvents
	near(p.build.mod(B.MOD_HIT_DMG, {"enemy": foe}), 0.0, 0.0001, "nothing at rest")
	p.statuses.apply_from_hit(Enums.Status.POISON, 1.0)
	near(p.build.mod(B.MOD_SPELL_DMG, {"enemy": foe}), 0.05, 0.0001, "poisoned: +5%")
	p.statuses.active.clear()
	p.statuses.hold(Enums.Status.HUSH, 4)
	near(p.build.mod(B.MOD_HIT_DMG, {"enemy": foe}), 0.10, 0.0001, "four Hush stacks: +10%, and the Hush is not counted twice")
	p.statuses.hold(Enums.Status.HUSH, 10)
	near(p.build.mod(B.MOD_HIT_DMG, {"enemy": foe}), 0.25, 0.0001, "ten: +25%")
	p.statuses.hold(Enums.Status.HUSH, 0)
	near(p.build.mod(B.MOD_DMG_TAKEN, {"enemy": foe, "dot": false}), -0.04, 0.0001, "a close enemy hurts 4% less")
	near(p.build.mod(B.MOD_DMG_TAKEN, {"enemy": foe, "dot": true}), 0.0, 0.0001, "never the Hush's drain")
	p.build.fire(B.CHARGED, {"enemy": foe, "result": {"damage": 10}, "charged": true})
	near(p.build.mod(B.MOD_HIT_DMG, {"enemy": foe}), 0.06, 0.0001, "branded: +6%")
	var l := _light()
	near(p.build.mod(B.MOD_HIT_DMG, {"enemy": foe}), 0.20, 0.0001, "in the Deep's dark: +20%")
	check(not DeepVeil.hides(foe, -5.0), "and it can't hide")
	l.add_lamp(null, 6.0, 1.0, foe.global_position)
	near(p.build.mod(B.MOD_HIT_DMG, {"enemy": foe}), 0.06, 0.0001, "in the light: +6% again")


func test_tracer_and_light_makers() -> void:
	var p := _player([&"deep_afterglow", &"deep_tracer"])
	var foe := _foe(FAR + Vector3(12, 0, 0))
	var ctx := {"enemy": foe, "result": {"damage": 10}, "shot": {"seen": {}}}
	near(p.build.mod(BuildEvents.MOD_HIT_DMG, ctx), 0.06, 0.0001, "far off: +6%")
	p.build.fire(BuildEvents.SHOT_HIT, ctx)
	p.build.fire(BuildEvents.KILL, {"enemy": foe, "result": {}})
	near(p.chip_dmg_v, 0.08, 0.0001, "a kill: +8%")
	var l := _light()
	near(p.build.mod(BuildEvents.MOD_HIT_DMG, ctx), 0.12, 0.0001, "in the Deep: +12%")
	for i in 5:
		p.build.fire(BuildEvents.SHOT_HIT, ctx)
		p.build.fire(BuildEvents.KILL, {"enemy": foe, "result": {}})
		l.burn(0.01)
	eq(l.lamps.size(), 2, "one circle each, however often")
	near(l.light_at(p.global_position), 4.0, 0.05, "4 m round you")
	eq(l.light_at(p.global_position, false), -INF, "and none of it a lamp's")
	p.global_position += Vector3(0, 0, 9)
	near(l.light_at(p.global_position), 4.0, 0.05, "it walks with you")


func test_the_tithe() -> void:
	var p := _player([&"deep_tithe"])
	p.barrier = 0.0
	p.damaged.emit(p, {"damage": 100, "dot": true, "hush": true, "hazard": true})
	p.damaged.emit(p, {"damage": 100, "dot": true})
	p.damaged.emit(p, {"damage": 500})
	p.damaged.emit(p, {"damage": 500, "dot": true, "drain": true})
	near(p._tithe, minf(85.0, p.max_hp * 0.10), 0.01, "60% of the Hush's, 25% of other damage over time")
	p._tick_tithe(1.0)
	eq(p.barrier, 0.0, "not while it lasts")
	p._tick_tithe(1.0)
	near(p.barrier, minf(85.0, p.max_hp * 0.10), 0.01, "then a ward")
	for i in 50:
		p.damaged.emit(p, {"damage": 1000, "dot": true, "hush": true})
	p._tick_tithe(2.0)
	near(p.barrier, p.max_hp * 0.10, 0.01, "10% of your HP at most")


## Walks `secs` out of every lamp with a gear circle made anew on you ten times a second: [seconds lit, share of max HP lost].
func _in_the_dark(secs: float, rate: float, with_gear: bool) -> Array:
	var l := _light()
	var h := DeepHush.new()
	h.rate = rate
	var lit := 0.0
	var lost := 0.0
	for i in roundi(secs * 10.0):
		if with_gear:
			DeepLight.gear(tree, &"deep_afterglow", FAR, 4.0, 5.0)
		var on := l.light_at(FAR) > -DeepDungeon.SLACK
		l.lend(0.1, l.light_at(FAR, false) > -DeepDungeon.SLACK, on)
		lit += 0.1 if on else 0.0
		lost += h.tick(0.1, on)
		l.burn(0.1)
	l.free()
	return [lit, lost]


func test_the_relief_cap() -> void:
	var lent := float(Tuning.DEEP_GEAR_LIGHT.lent)
	for rate in [1.0, 1.0 - Tuning.DEEP_WARD * Tuning.DEEP_PRICES.size()]:      # Marrow's Hush ward at no rank and at the last
		var bare := _in_the_dark(60.0, rate, false)
		var geared := _in_the_dark(60.0, rate, true)
		near(geared[0], lent, 0.15, "a kill every tick still lights you for 4 s of a minute, no more")
		near(geared[1], _in_the_dark(60.0 - lent, rate, false)[1], 0.02, "and the Hush takes all it would from then on")
		check(geared[1] > 0.75 * bare[1], "at least three quarters of the bare drain (%.2f of %.2f)" % [geared[1], bare[1]])
		check(geared[1] > 1.0, "a minute in the dark is still deadly")
	# The worst case with Dark resistance too: gear brings none, so the drain is only what your chips already made it.
	for id in DeepGear.ROWS:
		if not DeepGear.ROWS[id].weapon:
			eq(SliceContent.armor(DeepGear.ROWS[id].family).base.resistances[Enums.Element.DARK], 0.0, "%s has no Dark resistance of its own" % id)


func test_a_lamp_pays_it_back() -> void:
	var l := _light()
	check(not l.lend(3.9, false, true) and l.lend(0.2, false, true) and l.guttered, "4 s (owner, step 681), then it goes out, and says so once")
	DeepLight.gear(tree, &"deep_lampwake", FAR, 2.5, 6.0)
	eq(l.lamps.size(), 0, "none is made while it is out")
	l.lend(2.0, true, false)
	check(l.guttered, "half paid back is not enough")
	l.lend(3.0, true, false)
	check(not l.guttered and l.lent == 0.0, "all of it, and it burns again")
	DeepLight.gear(tree, &"deep_lampwake", FAR, 2.5, 6.0)
	near(l.light_at(FAR), 2.5, 0.01)
	DeepLight.fire(tree, FAR + Vector3(50, 0, 0), 2.0, 5.0)
	check(l.light_at(FAR + Vector3(50, 0, 0), false) > 0.0, "a real fire is nobody's loan")


func test_the_odds() -> void:
	near(DeepGear.chance(&"stead", 1, 1), 0.15, 0.0001)
	near(DeepGear.chance(&"stead", 1, 3), 0.35, 0.0001, "two dry trips before it: +20%")
	eq(DeepGear.chance(&"stead", 1, 5), 1.0, "the fifth is certain")
	eq(DeepGear.chance(&"cache", 1, 5), DeepGear.chance(&"cache", 1), "only the lampstead's chest is kind")
	near(DeepGear.chance(&"elite", 11), 0.03, 0.0001, "half as much again at depth 11")
	near(DeepGear.chance(&"stead", 90, 1), 0.30, 0.0001, "twice at most")
	eq(DeepGear.chance(&"warden", 40), 1.0)
	eq(DeepGear.chance(&"chest", 5), 0.0, "an unknown source gives nothing")
	var p := PlayerProgress.new()
	p.inventory.add_gear(_piece(&"deep_brand"))
	var n := {}
	for i in 3800:
		var id := DeepGear.pick(dice, p)
		n[id] = n.get(id, 0) + 1
	eq(n.size(), 7, "every piece can come")
	near(n[&"deep_brand"], 200.0, 60.0, "one you own comes a third as often")
	var d := DeepGear.roll_drop(dice, LootRoller.new(), 30, Enums.Mode.NORMAL, 0)
	check(d.rarity >= Enums.Rarity.RARE, "Rare or better")
