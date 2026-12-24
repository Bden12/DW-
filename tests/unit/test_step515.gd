extends TestCase
## Step 515: special chip sockets on Zeta and Omega gear (SocketMods).


func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


func _gear(weapon: bool, mod: StringName, slots := 1) -> GearItem:
	var g := GearItem.of_weapon(SliceContent.weapon("Longblade", Enums.Grade.OMEGA), Enums.Rarity.EPIC, slots) if weapon \
		else GearItem.of_armor(SliceContent.armor(SliceContent.ARMOR_FAMILIES[0], Enums.Grade.OMEGA), Enums.Rarity.EPIC, slots)
	g.socket_mods[0] = mod
	return g


func _wear(g: GearItem) -> Equipment:
	var e := Equipment.new()
	if g.is_weapon():
		e.weapon = g
	else:
		e.core = g
	return e


## Every number a chip can reach the game by, read the way the game reads it.
func _reach(g: GearItem, c: ChipDef) -> float:
	var e := _wear(g)
	match c.family:
		ChipDef.Family.POWER: return e.power()
		ChipDef.Family.WARD: return e.stat_pct().defense
		ChipDef.Family.FOCUS: return e.focus()
		ChipDef.Family.HASTE: return e.chip_haste()
		ChipDef.Family.RESIST: return e.stat_bonus().resistances[c.element] - _wear(_gear(g.is_weapon(), &"")).stat_bonus().resistances[c.element]
		ChipDef.Family.KEEN: return e.crit_bonus()
		ChipDef.Family.LEECH: return e.leech()
		ChipDef.Family.ELEMENT: return g.hit_element()[1]
	return 0.0


func test_surge_reaches_every_stat_chip() -> void:
	for f in ChipDef.Family.size() - 1:
		for grade in Tuning.CHIP_GRADES:
			var el := Enums.Element.FIRE if f in [ChipDef.Family.RESIST, ChipDef.Family.ELEMENT] else Enums.Element.NEUTRAL
			var c := ChipDef.make(f, grade, el)
			var plain := _gear(true, &"")
			var surge := _gear(true, &"surge")
			plain.socket(c, 0)
			surge.socket(c, 0)
			near(_reach(surge, c), _reach(plain, c) * 1.5, 0.0001, c.display_name())
			if c.value() > 0.0:
				check(_reach(plain, c) > 0.0, c.display_name() + " is measured")
				check(surge.describe() != plain.describe() and surge.describe().contains("Surge Socket"), "the card shows it")


func test_every_trigger_chip_grows() -> void:
	for k in Tuning.TRIGGER_CHIPS:
		for grade in Tuning.CHIP_GRADES:
			var c := ChipDef.make(ChipDef.Family.TRIGGER, grade, Enums.Element.NEUTRAL, k)
			var weapon := c.slot_kind() == "weapon"
			for mod in [&"surge", &"spark"]:
				var g := _gear(weapon, mod)
				g.socket(c, 0)
				var w := g.worn_chip(0)
				var name := "%s in %s" % [c.display_name(), mod]
				check(ChipTriggers.text(w) != ChipTriggers.text(c), name + ": text")
				if c.trig_data().trigger == "passive":
					check(_wear(g).lab_chip(k) > ChipTriggers.rule(c).effect.v, name + ": passive")
				else:
					var r: Dictionary = ChipTriggers.rules_for([g])[0]
					check(str(r) != str(c.rule()), name + ": rule")
					check(float(r.chance) <= 1.0, name + ": chance")
				check(float(w.rule().effect.get("v", 0.0)) <= float(c.trig_data().get("cap", INF)), name + ": cap")


func test_a_level_and_a_socket_multiply() -> void:
	var c := ChipDef.make(ChipDef.Family.POWER, 3)
	c.level = 5
	var g := _gear(true, &"surge")
	g.socket(c, 0)
	near(_wear(g).power(), 0.16 * 1.25 * 1.5)
	var haste := _gear(true, &"surge", 5)
	for i in 5:
		haste.socket(ChipDef.make(ChipDef.Family.HASTE, 3), i)
	near(_wear(haste).chip_haste(), Tuning.CHIP_HASTE_CAP, 0.0001, "the Haste cap holds")


func test_spark_and_tempered_only_help_their_own() -> void:
	var power := ChipDef.make(ChipDef.Family.POWER, 2)
	for mod in [&"spark", &"tempered"]:
		var g := _gear(true, mod)
		g.socket(power, 0)
		near(_wear(g).power(), power.value())
		check(g.describe().contains("chips only"), "the card says it does nothing here")
	var glass := ChipDef.make(ChipDef.Family.POWER, 2)
	glass.glass = true
	var t := _gear(true, &"tempered")
	t.socket(glass, 0)
	near(_wear(t).power(), glass.value(), 0.0001, "the upside stays")
	near(_wear(t).glass_taken(), glass.glass_taken() * 0.5, 0.0001, "the cost is halved")
	var s := _gear(true, &"surge")
	s.socket(glass, 0)
	near(_wear(s).glass_taken(), glass.glass_taken() * 1.5, 0.0001, "Surge raises the cost too")


func test_the_boost_stays_with_the_socket() -> void:
	var inv := Inventory.new()
	var c := ChipDef.make(ChipDef.Family.POWER, 2)
	inv.add_chip(c, 2)
	var g := _gear(true, &"surge", 2)
	g.socket(inv.take_chip(c.id()), 0)
	near(inv.chip_defs[c.id()].value(), 0.12, 0.0001, "the other chip of the stack is plain")
	var back := g.unsocket(0)
	eq([back.id(), back.boost], [c.id(), 1.0], "it comes out plain")
	eq(g.socket_mods, [&"surge", &""], "the socket keeps its modifier")
	check(g.describe().contains("Surge Socket, empty") and g.describe().contains("1 empty slot"), g.describe())


func test_what_drops_with_one() -> void:
	var rng := _rng(515)
	var seen := {}
	for grade in Enums.Grade.values():
		var hits := 0
		for i in 600:
			var g := LootFactory.finish_gear(rng, GearItem.of_weapon(SliceContent.weapon("Longblade", grade)),
				{"rarity": Enums.Rarity.MYTHIC, "stat_roll": 1.0, "prime": false, "chip_slots": 4, "affixes": 0})
			var mods := g.socket_mods.filter(func(m): return m != &"")
			check(mods.size() <= 1, "one at most")
			for m in mods:
				seen[m] = true
				hits += 1
		near(hits / 600.0, Tuning.SOCKET_MOD_CHANCE.get(grade, 0.0), 0.07, Enums.GRADE_NAMES[grade])
		check(grade > Enums.Grade.EPSILON or hits == 0, "never up to Epsilon")
	eq(seen.size(), Tuning.SOCKET_MODS.size(), "every kind drops")
	var bare := LootFactory.finish_gear(rng, GearItem.of_weapon(SliceContent.weapon("Longblade", Enums.Grade.OMEGA)),
		{"rarity": Enums.Rarity.COMMON, "stat_roll": 1.0, "prime": false, "chip_slots": 0, "affixes": 0})
	eq(bare.socket_mods, [])


func test_saves() -> void:
	var g := _gear(true, &"", 5)
	g.prime = true   # the Overfull is a Prime implicit
	g.prime_level = Tuning.PRIME_MAX_LEVEL
	g.implicit = &"overfull"
	g.set_chip_slots(6)
	eq(g.socket_mods.size(), 6, "the Overfull's sixth is plain")
	g.socket_mods[5] = &"spark"
	g.socket(ChipDef.make(ChipDef.Family.TRIGGER, 1, Enums.Element.NEUTRAL, &"riposte"), 5)
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveService._gear_to(g)))
	var back := SaveService._gear_from(d)
	eq(back.socket_mods, g.socket_mods)
	eq(back.chips[5].boost, 1.0, "the chip is saved plain")
	near(back.worn_chip(5).rule().effect.v, 0.30 * 1.75)
	d.socket_mods = ["no_such_thing"]
	eq(SaveService._gear_from(d).socket_mods[0], &"", "an unknown one loads as plain")
	d.erase("socket_mods")
	eq(SaveService._gear_from(d).socket_mods, [&"", &"", &"", &"", &"", &""], "an older save has plain sockets")
