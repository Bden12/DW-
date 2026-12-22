extends TestCase
## Step 420 (docs/PLAN-top-tier.md row T11): the Prime Imprint: a Prime used up to make another weapon of its type Prime.


func _w(fam: String, grade := Enums.Grade.GAMMA) -> GearItem:
	return GearItem.of_weapon(SliceContent.weapon(fam, grade), Enums.Rarity.EPIC, 2)


func _prime(fam := "Longblade") -> GearItem:
	var g := _w(fam)
	g.prime = true
	g.prime_level = 7
	g.prime_points = 12.0
	g.prime_choice = [1, 0, -1]
	return g


func _owner(gear: Array, cores := 1) -> PlayerProgress:
	var p := PlayerProgress.new()
	for g in gear:
		p.inventory.add_gear(g)
	p.inventory.add_material(Tuning.PRIME_MATERIAL, cores)
	return p


func test_it_moves_the_prime_and_uses_up_the_first() -> void:
	var from := _prime()
	var chip := ChipDef.make(ChipDef.Family.POWER, 1)
	from.socket(chip, 0)
	var to := _w("Greatblade", Enums.Grade.OMEGA)
	to.masterwork = 3
	to.perk = &"x"
	var atk := to.atk()
	var p := _owner([from, to])
	check(PrimeUpgrade.imprint(p, from, to), "imprinted")
	eq([to.prime, to.prime_level, to.prime_points, to.prime_choice], [true, 7, 12.0, [1, 0, -1]], "level, points and picks")
	near(to.atk(), atk * PrimeUpgrade.atk_mult(7), 0.01, "its ATK")
	eq([to.masterwork, to.perk, to.weapon.family], [3, &"x", "Greatblade"], "the rest of it stays")
	check(not p.inventory.gear.has(from), "the first is gone")
	eq(p.inventory.chip_count(chip.id()), 1, "its chip is back")
	eq(int(p.inventory.materials[Tuning.PRIME_MATERIAL]), 0, "one Spire Core")
	var h: GearItem = SaveService.from_dict(SaveService.to_dict(p)).inventory.gear[0]
	eq([h.prime, h.prime_level, h.prime_choice], [true, 7, [1, 0, -1]], "saved")


func test_blockers() -> void:
	var from := _prime()
	var to := _w("Twinblades")
	var gun := _w("Rifle")
	var other := _prime("Greatblade")
	var p := _owner([from, to, gun, other], 0)
	eq(PrimeUpgrade.imprint_blocker(p, from, to), "needs a Spire Core")
	check(not PrimeUpgrade.imprint(p, from, to) and p.inventory.gear.has(from) and not to.prime, "nothing changes")
	p.inventory.add_material(Tuning.PRIME_MATERIAL, 1)
	eq(PrimeUpgrade.imprint_blocker(p, from, to), "")
	eq(PrimeUpgrade.imprint_targets(p, from), [to] as Array[GearItem], "its type only, never a Prime or itself")
	check(PrimeUpgrade.imprint_blocker(p, from, gun).contains("another Slash weapon"), "not across types")
	eq(PrimeUpgrade.imprint_blocker(p, to, from), "not a Prime weapon")
	from.locked = true
	eq(PrimeUpgrade.imprint_blocker(p, from, to), "Locked")
	from.locked = false
	from.implicit = &"swift"
	eq(PrimeUpgrade.imprint_blocker(p, from, to), Ascension.CLOSED)
	from.implicit = &""
	to.implicit = &"swift"
	check(PrimeUpgrade.imprint_blocker(p, from, to) != "", "nor onto an ascended one")
	to.implicit = &""
	p.equipment.weapon = from
	eq(PrimeUpgrade.imprint_blocker(p, from, to), "Unequip first")
	p.equipment.weapon = to
	check(PrimeUpgrade.imprint(p, from, to) and to.prime, "a worn weapon can receive it")


func test_worn_gear_is_listed_once() -> void:
	var worn := _w("Twinblades")
	var from := _prime()
	var p := _owner([from, worn])
	p.equipment.weapon = worn   # and still in the bag's list, as in play
	eq(p.all_gear(), [worn, from] as Array[GearItem], "worn first, once")
	eq(PrimeUpgrade.imprint_targets(p, from), [worn] as Array[GearItem])
