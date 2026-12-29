extends TestCase
## Step 561: the game shows how statuses combine: on the cards of weapons, spells and Element chips, in the popup and a tip
## the first time, and with the Twinblades the first pack leaves.

const St := Enums.Status


func _player() -> PlayerController:
	var world := Node3D.new()
	own(world)
	TestCase.tree.root.add_child(world)
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	world.add_child(pc)
	pc.recompute_stats(true)
	pc.rng.seed = 561
	return pc


func _foe(pc: PlayerController) -> Combatant:
	var e := Combatant.new()
	e.set_stats(StatBlock.make(10000000, 0, 10, 50, 50, 0, 0), true)
	pc.get_parent().add_child(e)
	e.global_position = Vector3(3, 0, 0)
	return e


func _applies(g: GearItem) -> Array:
	return g.sections()[0].lines.filter(func(l): return l.begins_with("Applies ") or l.begins_with("Reacts with "))


func test_every_weapon_says_what_it_applies() -> void:
	for f in SliceContent.FAMILIES:
		var w := SliceContent.weapon(f)
		var lines := _applies(GearItem.of_weapon(w))
		check(not lines.is_empty() and String(lines[0]).begins_with("Applies " + Enums.STATUS_NAMES[w.status]), "%s names its status: %s" % [f, lines])
		check(lines.size() == 2 and String(lines[1]).begins_with("Reacts with "), "%s names a partner" % f)
	eq(_applies(GearItem.of_weapon(SliceContent.weapon("Twinblades"))), ["Applies Poison, 6% per hit", "Reacts with Burn (Blight Flare), Chill (Black Ice), Shock (Neurotoxin), Bleed (Septic), Weaken (Wither), Exposed (Blister)"])
	eq(_applies(GearItem.of_weapon(SliceContent.weapon("Rapier")))[0], "Applies Exposed, 35% per critical hit")
	check(_applies(GearItem.of_armor(SliceContent.armor("Bark Plate"))).is_empty(), "armor applies nothing")


func test_an_element_chip_adds_its_status() -> void:
	var g := GearItem.of_weapon(SliceContent.weapon("Longblade"), Enums.Rarity.COMMON, 1)
	g.socket(ChipDef.make(ChipDef.Family.ELEMENT, 0, Enums.Element.FIRE), 0)
	eq(g.applied().size(), 2, "Bleed and Burn")
	check("Applies Burn, 20% per hit" in _applies(g), str(_applies(g)))
	g = GearItem.of_weapon(SliceContent.weapon("Twinblades"), Enums.Rarity.COMMON, 1)
	g.socket(ChipDef.make(ChipDef.Family.ELEMENT, 0, Enums.Element.DARK), 0)
	eq(g.applied().size(), 1, "one status, two rolls")
	near(g.applied()[0][1], 1.0 - 0.94 * 0.8, 0.001)
	g = GearItem.of_weapon(SliceContent.weapon("Burner"), Enums.Rarity.COMMON, 1)
	g.socket(ChipDef.make(ChipDef.Family.ELEMENT, 0, Enums.Element.FIRE), 0)
	eq(g.applied(), [[St.BURN, 0.30, false]], "the family's better roll stands alone, as in play")
	var tip := ChipHelp.tooltip(ChipDef.make(ChipDef.Family.ELEMENT, 0, Enums.Element.THUNDER))
	check(tip.contains("Applies Shock, 20% per hit.") and tip.contains("Burn (Overload)"), tip)


func test_every_pair_is_named_from_both_sides() -> void:
	for p in Reactions.PAIRS:
		check(Reactions.reacts_text(p[2]).contains("%s (%s)" % [Enums.STATUS_NAMES[p[3]], p[1]]), "%s one way" % p[1])
		check(Reactions.reacts_text(p[3]).contains("%s (%s)" % [Enums.STATUS_NAMES[p[2]], p[1]]), "%s the other" % p[1])
	eq(Reactions.reacts_text(St.BIND), "", "Bind reacts with nothing")


func test_spell_cards_name_the_status() -> void:
	var pc := _player()
	var bolt := GameMenus._spell_line(SliceContent.spell(&"ember_bolt"), pc)
	check(bolt.contains("Applies Burn, 20% per hit. Reacts with Chill (Shatter)"), bolt)
	var storm := GameMenus._spell_line(SliceContent.spell(&"maelstrom"), pc)
	check(storm.contains("Applies Chill. Reacts with Burn (Shatter)"), storm)
	check(not GameMenus._spell_line(SliceContent.spell(&"minor_mend"), pc).contains("Applies"), "a heal applies nothing")


func test_the_first_ones_spell_the_pair_out_and_count() -> void:
	var pc := _player()
	var e := _foe(pc)
	eq(pc.last_reaction, &"")
	for i in Reactions.PAIR_SHOWN:
		Reactions.clock_override = 1000.0 + 100.0 * i
		e.statuses.active.clear()
		pc.inflict(e, St.POISON, 1.0)
		eq(pc.inflict(e, St.BURN, 1.0), "reaction")
		eq(Reactions.popup(pc, &"blight"), "Blight Flare\nPoison + Burn", "time %d" % (i + 1))
	Reactions.clock_override = -1.0
	eq(pc.last_reaction, &"blight")
	eq(int(pc.progress.kills[&"reaction"]), Reactions.PAIR_SHOWN)
	pc.progress.add_kill(Reactions.counter(&"blight"))
	eq(Reactions.popup(pc, &"blight"), "Blight Flare", "then the name alone")
	eq(Reactions.popup(pc, &"shatter"), "Shatter\nChill + Burn", "each reaction is new once")
	check(Goals.is_done(pc.progress, Goals.find(&"first_reaction")), "and the goal is met")


func test_the_first_pack_leaves_twinblades() -> void:
	var p := PlayerProgress.new()
	check(FirstPair.owed(p, true) and not FirstPair.owed(p, false), "only out in Saltmere")
	p.quests_done[Goals.FIRST_PACK] = true
	check(not FirstPair.owed(p, true), "only the first")
	var g := FirstPair.make()
	eq(g.weapon.family, "Twinblades")
	eq(g.perk_name(), "Sting", "with the perk that Poisons more")
	eq(Equipment.blocker(g, PlayerProgress.new()), "", "a new player can hold them")


func test_the_cards() -> void:
	var c := LaterCards.new()
	c._player = PlayerController.new()
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	c._player.progress = p
	var blade := GearItem.of_weapon(SliceContent.weapon("Longblade"))
	p.inventory.add_gear(blade)
	p.equipment.equip(blade, p)
	check(not c.due("pair") and not c.due("react"), "nothing yet")
	var twins := FirstPair.make()
	p.inventory.add_gear(twins)
	check(c.due("pair") and not c.done("pair"), "Twinblades in the bag")
	p.equipment.equip(twins, p)
	check(c.done("pair") and not c.due("pair"), "held: done")
	c._player.last_reaction = &"blight"
	check(c.due("react"), "a reaction went off")
	for r in Reactions.PAIRS:
		c._player.last_reaction = r[0]
		check(c.words("react").length() <= 75 and c.words("react").begins_with(Reactions.pair_text(r[0])), c.words("react"))
	c._player.free()
	c.free()
