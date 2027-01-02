extends TestCase
## Step 730 (docs/PLAN-primes.md PR3): Primes seen and understood.


func _player() -> PlayerController:
	var pc: PlayerController = own(PlayerController.new())
	pc.progress = PlayerProgress.new()
	pc.form = SliceContent.form(&"cindrel")
	return pc


func _prime(level: int, choice := [-1, -1, -1]) -> GearItem:
	var g := SliceContent.prime_longblade()
	g.prime_level = level
	g.prime_choice = choice
	return g


func _row(rows: Array, starts: String) -> Dictionary:
	for r in rows:
		if String(r.get("text", "")).begins_with(starts):
			return r
	return {}


func test_the_prime_in_your_hand_says_it_can_lift_a_better_weapon() -> void:
	var pc := _player()
	var p := pc.progress
	p.equipment.weapon = _prime(4)
	var better := GearItem.of_weapon(SliceContent.weapon("Longblade", Enums.Grade.GAMMA), Enums.Rarity.EPIC)
	var gun := GearItem.of_weapon(SliceContent.weapon("Rifle"))
	p.inventory.add_gear(better)
	p.inventory.add_gear(gun)
	var row := _row(GameMenus._forge_piece(null, pc, better), "Lift it with your")
	check(not row.is_empty(), "shown")
	eq(row.disabled, true)
	eq(row.tag, "Unequip first")
	check(_row(GameMenus._forge_piece(null, pc, gun), "Lift it").is_empty(), "never across types")
	var bagged := _prime(2)
	p.inventory.add_gear(bagged)
	check(_row(GameMenus._forge_piece(null, pc, better), "Lift it with your").is_empty(), "one that can be used now takes the row")


func test_the_forge_says_levels_move() -> void:
	var pc := _player()
	var g := _prime(1)
	pc.progress.inventory.add_gear(g)
	check(String(_row(GameMenus._forge_piece(null, pc, g), "Prime: raise").desc).contains("another Slash weapon"), "levels move")
	check(String(_row(GameMenus._forge_item(null, pc, g), "Upgrade to").desc).contains("another Slash weapon"), "levels move")


func test_an_imprint_warns_of_tech_and_still_goes() -> void:
	var pc := _player()
	var p := pc.progress
	var from := _prime(4)
	var to := GearItem.of_weapon(SliceContent.weapon("Longblade", Enums.Grade.DELTA))
	p.inventory.add_gear(from)
	p.inventory.add_gear(to)
	p.inventory.add_material(Materials.HEART, 1)
	check(PrimeUpgrade.tech_warning(p, to).contains("needs Slash tech %d" % to.weapon.tech_required()), PrimeUpgrade.tech_warning(p, to))
	check(String(GameMenus._imprint_pick(null, pc, from, to, to, 2).tag).contains("needs tech"), "on its row too")
	eq(PrimeUpgrade.imprint_blocker(p, from, to), "", "a warning, not a block")
	p.tech.values[Enums.WeaponType.SLASH] = 99999.0
	eq(PrimeUpgrade.tech_warning(p, to), "")


func test_a_tier_is_picked_not_given() -> void:
	var pc := _player()
	var p := pc.progress
	var g := _prime(3)   # as an old save's: unlocked and never picked
	p.inventory.add_gear(g)
	eq(_row(GameMenus._forge_item(null, pc, g), "+3 effect").tag, "free")
	var page := GameMenus._forge_pick(null, pc, g, 0)
	eq(page.size(), 3, "both effects and Decide later")
	eq(page.map(func(r): return r.get("disabled", false)), [false, false, false])
	eq(int(g.prime_choice[0]), -1, "looking picks nothing")
	eq(PrimeEffects.chosen(g, 0), 0, "and it acts as the first meanwhile")
	check(PrimeEffects.choose(g, 0, 0, p), "the first can be picked too, free")
	check(not PrimeEffects.unpicked(g, 0), "picked")
	check(String(_row(GameMenus._forge_item(null, pc, g), "+3 effect").tag) != "free", "a switch costs from here")


func test_the_bigger_version_needs_the_effect_it_grows() -> void:
	var pc := _player()
	var g := _prime(10, [1, 0, -1])
	pc.progress.inventory.add_gear(g)
	var page := GameMenus._forge_pick(null, pc, g, 2)
	eq(page[0].disabled, true)
	check(String(page[0].tag).contains("swapped out"), page[0].tag)
	eq(page[1].disabled, false)
