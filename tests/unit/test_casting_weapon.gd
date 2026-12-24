extends TestCase
## Step 517 (docs/PLAN-new-forms.md sections 10 and 11, row SP4): Cast as a weapon type, and weapon families the game knows but doesn't give out yet.

const CAST := Enums.WeaponType.CAST
const HELD := "Staff"


func _staff(grade: Enums.Grade = Enums.Grade.ALPHA, rarity: Enums.Rarity = Enums.Rarity.COMMON) -> GearItem:
	return GearItem.of_weapon(SliceContent.weapon(HELD, grade), rarity)


func _player(form: StringName = &"cindrel", weapon: GearItem = null) -> PlayerController:
	var p := PlayerProgress.new()
	p.form_id = form
	p.level = 20
	SliceContent.starter_kit(p)
	if weapon:
		p.inventory.add_gear(weapon)
		p.equipment.equip(weapon, p)
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.form(form))
	own(pc)
	TestCase.tree.root.add_child(pc)
	pc.recompute_stats(true)
	return pc


func _enemy(defense: float, spirit: float) -> Combatant:
	var e := Combatant.new()
	e.set_stats(StatBlock.make(1000000, 0, 10, defense, spirit, 10, 0), true)
	own(e)
	TestCase.tree.root.add_child(e)
	return e


## Runs `body` with the held-back families given out, as the launch option does.
func _open(body: Callable) -> void:
	SliceContent.held_open = true
	body.call()
	SliceContent.held_open = false


# --- The held-back list -----------------------------------------------------------------------------

func test_held_back_families_are_known_but_not_given() -> void:
	check(not SliceContent.held_open, "off unless the game starts with the option")
	eq(SliceContent.families(), SliceContent.FAMILIES)
	for f in SliceContent.HELD_BACK:
		check(not SliceContent.FAMILIES.has(f), "%s is on one list only" % f)
		check(SliceContent.known_families().has(f), f)
		eq(SliceContent.weapon(f).type, CAST, "%s has its own data" % f)
	_open(func(): eq(SliceContent.families(), SliceContent.known_families(), "the option gives them out"))


func _names(shop: Shop) -> Array:
	return shop.entries.map(func(e): return e.name)


func _drops_staff() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 517
	for i in 1500:
		var d := LootFactory.make(rng, {"rarity": i % 5, "grade": i % 4, "prime": i % 9 == 0, "chip_slots": 1, "stat_roll": 1.0, "affixes": 1}, Enums.Mode.HARD)
		if d.type == "gear" and d.item.is_weapon() and d.item.weapon.family == HELD:
			return true
	return false


func test_nothing_gives_one_out() -> void:
	var part := SliceContent.component_name(HELD)
	var c := Compendium.context(_player().progress)
	var told := func(): return str(CompendiumPages.weapon_entries(c)) + str(Compendium.element_entries(c)) + str(BuildTargets.weapon_families())
	check(not _drops_staff(), "no drop")
	check(not _names(Shop.arms_dealer(true)).any(func(n): return n.contains(HELD)), "not at the Arms Dealer")
	check(not _names(Shop.forge_stock()).has(part), "nor its parts at the Forge")
	check(not told.call().contains(HELD), "not in the Compendium or the cache list")
	_open(func():
		check(_drops_staff(), "it drops with the option")
		check(_names(Shop.arms_dealer(true)).any(func(n): return n.contains(HELD)), "sold with it")
		check(_names(Shop.forge_stock()).has(part), "and its parts")
		check(told.call().contains(HELD), "and the Compendium has it"))


func test_a_save_keeps_a_held_back_weapon() -> void:
	var g := _staff(Enums.Grade.ALPHA, Enums.Rarity.RARE)
	var p := _player(&"cindrel", g).progress
	p.tech.values[CAST] = 321.0
	var back := SaveService.from_dict(SaveService.to_dict(p))
	eq(back.equipment.weapon.weapon.family, HELD, "still in hand without the option")
	eq(back.equipment.weapon.rarity, Enums.Rarity.RARE)
	near(back.tech.get_tech(CAST), 321.0)
	check(BagSort._type_key(g) < 100, "and sorts among the weapons")
	eq(FaultCode._family(FaultCode.tag(HELD, 4)), HELD, "a Fault code names it")


# --- Cast tech ---------------------------------------------------------------------------------------

func test_blows_get_the_weapon_bonuses_and_spells_do_not() -> void:
	var t := TechProgress.new()
	t.values[Enums.WeaponType.SLASH] = 400.0
	near(t.catchup_mult(CAST, true), Tuning.CATCHUP_TECH_MULT, 0.0001, "a blow catches up")
	near(t.catchup_mult(CAST), 1.0, 0.0001, "a spell does not")
	near(t.late_mult(CAST, 60, true), t.late_mult(Enums.WeaponType.SLASH, 60), 0.0001, "the late bonus too")
	near(t.late_mult(CAST, 60), 1.0, 0.0001)
	t.values[CAST] = 2000.0
	near(t.best_tech(), 400.0, 0.0001, "Cast still isn't your best weapon tech: the older evolutions read that")


func test_cast_tech_opens_its_grades() -> void:
	var pc := _player()
	var beta := _staff(Enums.Grade.BETA)
	pc.progress.inventory.add_gear(beta)
	pc.progress.tech.values[CAST] = Tuning.GRADE_TECH_REQ[Enums.Grade.BETA] - 1.0
	check(not pc.progress.equipment.equip(beta, pc.progress), "too little Cast tech")
	pc.progress.tech.values[CAST] += 1.0
	check(pc.progress.equipment.equip(beta, pc.progress), "enough")


# --- Its blows ---------------------------------------------------------------------------------------

func _blow(pc: PlayerController, e: Combatant) -> int:
	pc.rng.seed = 5
	return pc.weapon_strike(e, 1.0, false).damage


func test_a_blow_uses_wis_against_spi() -> void:
	var pc := _player(&"cindrel", _staff())
	var plain := _blow(pc, _enemy(50, 50))
	eq(_blow(pc, _enemy(5000, 50)), plain, "Defense does nothing")
	check(_blow(pc, _enemy(50, 500)) < plain, "Spirit does")
	pc.stats.strength *= 3.0
	eq(_blow(pc, _enemy(50, 50)), plain, "nor does your STR")
	pc.stats.wisdom *= 2.0
	check(_blow(pc, _enemy(50, 50)) > plain, "WIS does")
	var blade := _player()
	check(_blow(blade, _enemy(5000, 50)) < _blow(blade, _enemy(50, 50)), "a blade still meets Defense")


func test_a_blow_is_a_weapon_hit_that_trains_cast() -> void:
	var pc := _player(&"cindrel", _staff())
	var fired := []
	pc.build.fired.connect(func(trigger, _c): fired.append(trigger))
	var before := pc.progress.tech.get_tech(CAST)
	_blow(pc, _enemy(50, 50))
	check(BuildEvents.HIT in fired, "it fires HIT")
	check(not BuildEvents.SPELL_HIT in fired and not BuildEvents.SPELL_CAST in fired, "and is never a spell")
	check(pc.progress.tech.get_tech(CAST) > before, "Cast tech rises")
	eq(pc.spell_atk_share(), Tuning.SPELL_ATK_SHARE_CAST, "and it feeds your spells")


func test_every_form_can_hold_swing_and_read_one() -> void:
	for id in [&"cindrel", &"pyrefang", &"magmaul"]:
		var g := _staff(Enums.Grade.ALPHA, Enums.Rarity.MYTHIC)
		g.prime = true
		g.prime_level = 10
		var pc := _player(id, g)
		eq(pc.weapon.family, HELD, "%s holds it" % id)
		eq(pc.relic, null, "no slot-1 relic fits Cast yet (row SP7)")
		for i in pc.weapon.combo.size():
			pc._swing_cd = 0.0
			pc.swing()
		pc._swing_cd = 0.0
		pc.charge_attack()
		check(g.describe().contains("Cast"), "its page names its tech")
		var c := Compendium.context(pc.progress)
		var page: String = Compendium.damage_entries(c)[0].desc
		check(page.contains("weapon ATK + WIS") and page.contains("enemy SPI"), "the Compendium shows its own sum")
