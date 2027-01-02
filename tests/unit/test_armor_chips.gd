extends TestCase
## Step 723 (PLAN-armor-links AL2): Power, Keen, Haste and Focus chips work at half in armor not made for them, and a heavy blow spends Stoke.

const FAR := Vector3(900, 0, 900)


func _armor(family: String, c: ChipDef) -> GearItem:
	var g := GearItem.of_armor(SliceContent.armor(family), Enums.Rarity.RARE, 2)
	g.socket(c, 0)
	return g


func test_every_family_is_home_to_what_its_row_says() -> void:
	for key in Tuning.ARMOR_CHIP_HOME:
		var f: ChipDef.Family = ChipDef.FAMILY_KEYS.find(key) as ChipDef.Family
		for fam in SliceContent.ARMOR_FAMILIES:
			var c := ChipDef.make(f, 2)
			var full: bool = Tuning.ARMOR_CHIP_HOME[key].has(fam)
			near(_armor(fam, c).chip_sum(f), c.value() * (1.0 if full else 0.5), 0.0001, "%s in %s" % [key, fam])
		for fam in Tuning.ARMOR_CHIP_HOME[key]:
			check(SliceContent.ARMOR_FAMILIES.has(fam), fam + " is a family")


func test_weapons_and_the_other_chips_are_full() -> void:
	var w := GearItem.of_weapon(SliceContent.weapon("Longblade"), Enums.Rarity.RARE, 2)
	var p := ChipDef.make(ChipDef.Family.POWER, 2)
	w.socket(p, 0)
	near(w.chip_sum(ChipDef.Family.POWER), p.value())
	for f in [ChipDef.Family.WARD, ChipDef.Family.LEECH]:
		var c := ChipDef.make(f, 2)
		near(_armor("Scout Board", c).chip_sum(f), c.value())
	near(_armor("Scout Board", ChipDef.make(ChipDef.Family.RESIST, 1, Enums.Element.FIRE)).stat_bonus().resistances[Enums.Element.FIRE], 100.0)


func test_glass_costs_half_too_and_the_bag_chip_is_untouched() -> void:
	var c := ChipDef.make(ChipDef.Family.POWER, 2)
	c.glass = true
	var g := _armor("Bark Plate", c)
	near(g.chip_sum(ChipDef.Family.POWER), c.value() * 0.5)
	near(g.glass_taken(), c.glass_taken() * 0.5)
	eq(g.chips[0].boost, 1.0, "the chip itself keeps its strength")
	check(g.unsocket(0) == c, "and comes back out whole")


func test_a_special_socket_still_counts() -> void:
	var g := _armor("Bark Plate", ChipDef.make(ChipDef.Family.POWER, 2))
	g.socket_mods[0] = Tuning.SOCKET_MODS.keys().filter(func(id): return Tuning.SOCKET_MODS[id].on == "any")[0]
	near(g.chip_sum(ChipDef.Family.POWER), 0.12 * float(Tuning.SOCKET_MODS[g.socket_mods[0]].boost) * 0.5)


func test_the_menus_say_so() -> void:
	var c := ChipDef.make(ChipDef.Family.POWER, 2)
	check(_armor("Bark Plate", c).describe().contains("+6% weapon damage (half here)"), "the card shows what it really gives")
	check(not _armor("Siege Board", c).describe().contains("half here"), "full where it is at home")
	check(ChipHelp.tooltip(c).contains("Cinder Coat, Bloodrust Cage and Siege Board"), "the chip names its homes")
	eq(ChipHelp.fit_note(_armor("Siege Board", c), c), "")
	check(ChipHelp.fit_note(_armor("Bark Plate", c), c).begins_with("HALF STRENGTH"), "the socket page warns")
	eq(ChipHelp.home_line(ChipDef.Family.WARD), "")


# --- Stoke --------------------------------------------------------------------------

func _stoker(weapon := "") -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	var g := GearItem.of_armor(SliceContent.armor("Cinder Coat"))
	g.perk = &"stoke"
	pc.progress.inventory.add_gear(g)
	pc.progress.equipment.equip(g, pc.progress)
	if weapon != "":
		pc.equip_weapon(GearItem.of_weapon(SliceContent.weapon(weapon)))
	tree.root.add_child(pc)
	own(pc)
	pc.global_position = FAR
	return pc


func _enemy() -> Enemy:
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 11)
	tree.root.add_child(e)
	own(e)
	e.global_position = FAR + Vector3(1, 0, 0)
	e.max_hp = 1.0e6
	e.hp = 1.0e6
	return e


func test_a_wand_finisher_spends_it_and_a_plain_bolt_does_not() -> void:
	var pc := _stoker()
	var e := _enemy()
	pc._stoke = 3
	pc._bolt_hit(e, 1.0, {})
	check(pc._stoke >= 3, "a plain blow keeps it")
	pc._bolt_hit(e, 1.6, {"finisher": true})
	eq(pc._stoke, 0, "the finisher spends it")
	pc._stoke = 3
	pc._bolt_hit(e, 2.0, {"charged": true})
	eq(pc._stoke, 0, "so does a charged blow")


func test_a_gun_spends_it_on_the_fifth_shot_for_every_pellet() -> void:
	var pc := _stoker()
	var e := _enemy()
	pc._stoke = 4
	pc._shot = {"stoke_go": true, "seen": {}, "hit": false}
	near(pc._perk_damage_mult(e, 1.0), 1.20, 0.0001, "the first pellet takes it all")
	eq(pc._stoke, 0, "spent")
	near(pc._perk_damage_mult(e, 1.0), 1.20, 0.0001, "the next pellet of the same pull has it too")
	pc._perk_after_hit(e, {})
	eq(pc._stoke, 0, "and that shot doesn't stoke again")
	pc._shot = {"stoke_go": false, "seen": {}, "hit": false}
	for i in 6:
		pc._perk_after_hit(e, {})
	eq(pc._stoke, 1, "six pellets of one pull stoke once")
	pc._shot = {}
