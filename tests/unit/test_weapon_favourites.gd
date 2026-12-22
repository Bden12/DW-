extends TestCase
## C2: four favourite weapon slots, the swap cycle, the save round-trip and the swap lock.


func _pc() -> PlayerController:
	var pc := PlayerController.new()
	own(pc)
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


func _add(pc: PlayerController, fam: String) -> GearItem:
	var g := GearItem.of_weapon(SliceContent.weapon(fam), Enums.Rarity.COMMON, 1)
	pc.progress.inventory.add_gear(g)
	return g


func test_fresh_game_seeds_slot_one() -> void:
	var pc := _pc()
	eq(WeaponFavourites.slot_of(pc.progress, pc.weapon_item), 0, "starter weapon is favourite 1")


func test_toggle_fills_first_empty_clears_and_caps_at_four() -> void:
	var pc := _pc()
	var p := pc.progress
	var a := _add(pc, "Twinblades")
	var b := _add(pc, "Rapier")
	var c := _add(pc, "Warhammer")
	var d := _add(pc, "Greatblade")
	eq(WeaponFavourites.toggle(p, a), 1)
	eq(WeaponFavourites.toggle(p, b), 2)
	eq(WeaponFavourites.toggle(p, c), 3)
	eq(WeaponFavourites.toggle(p, d), -2, "all four taken")
	eq(WeaponFavourites.toggle(p, b), -1, "toggling a favourite clears it")
	eq(WeaponFavourites.toggle(p, d), 2, "the freed slot is reused")


func test_cycle_order_skips_empty_slots() -> void:
	var pc := _pc()
	var p := pc.progress
	var start := pc.weapon_item
	var a := _add(pc, "Twinblades")
	var b := _add(pc, "Rapier")
	WeaponFavourites.toggle(p, a)   # slot 2
	p.fav_weapons[3] = b            # slot 4, slot 3 empty
	check(WeaponFavourites.next(p, start) == a, "1 -> 2")
	check(WeaponFavourites.next(p, a) == b, "2 -> 4 skipping the empty 3")
	check(WeaponFavourites.next(p, b) == start, "4 wraps to 1")
	check(WeaponFavourites.next(p, _add(pc, "Warhammer")) == start, "a non-favourite in hand goes to the first")


func test_nothing_to_swap_to() -> void:
	var pc := _pc()
	check(WeaponFavourites.next(pc.progress, pc.weapon_item) == null, "only one favourite")
	check(not pc.swap_favourite(), "no swap")


func test_gone_weapon_is_dropped() -> void:
	var pc := _pc()
	var a := _add(pc, "Twinblades")
	WeaponFavourites.toggle(pc.progress, a)
	pc.progress.inventory.remove_gear(a)
	eq(WeaponFavourites.slots(pc.progress)[1], null)


func test_swap_equips_next_and_is_blocked_mid_swing() -> void:
	var pc := _pc()
	var start := pc.weapon_item
	var a := _add(pc, "Twinblades")
	WeaponFavourites.toggle(pc.progress, a)
	pc._swing_cd = 0.4
	check(not pc.swap_favourite(), "blocked mid-swing")
	check(pc.weapon_item == start, "still the same weapon")
	pc._swing_cd = 0.0
	check(pc.swap_favourite(), "allowed between blows")
	check(pc.weapon_item == a and pc.weapon == a.weapon, "drew the favourite")
	check(pc._swing_cd > 0.0, "the draw takes a beat")
	check(not pc.swap_favourite(), "no instant second swap")


func test_save_round_trip_and_old_save() -> void:
	var pc := _pc()
	var p := pc.progress
	var a := _add(pc, "Twinblades")
	var b := _add(pc, "Rapier")
	WeaponFavourites.toggle(p, a)
	p.fav_weapons[3] = b
	var back := SaveService.from_dict(JSON.parse_string(JSON.stringify(SaveService.to_dict(p))))
	var s := WeaponFavourites.slots(back)
	eq(s.map(func(g): return null if g == null else g.weapon.family), ["Longblade", "Twinblades", null, "Rapier"])
	check(back.fav_seeded, "saved favourites are not re-seeded")
	# A save from before favourites: no key, so the weapon in hand takes slot 1 at setup.
	var d := SaveService.to_dict(p)
	d.erase("fav_weapons")
	var old := SaveService.from_dict(d)
	check(not old.fav_seeded, "old save")
	var pc2 := PlayerController.new()
	own(pc2)
	pc2.setup(old, SliceContent.form(&"cindrel"))
	eq(WeaponFavourites.slot_of(old, pc2.weapon_item), 0, "equipped weapon in slot 1")
	# All cleared on purpose stays cleared.
	var q := _pc().progress
	WeaponFavourites.toggle(q, q.equipment.weapon)
	var again := SaveService.from_dict(JSON.parse_string(JSON.stringify(SaveService.to_dict(q))))
	check(WeaponFavourites.slots(again).all(func(g): return g == null), "stays empty")


func test_swap_action_is_bound_and_free() -> void:
	PlayerInput.path = "user://test_weapon_swap.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PlayerInput.path))
	PlayerInput.reset()
	PlayerInput.ensure(0)
	eq(PlayerInput.describe("weapon_swap", "key"), "Z")
	check(PlayerInput.describe("weapon_swap", "pad") != "-", "bound on the pad")
	for kind in PlayerInput.KINDS:
		for spec in PlayerInput.bindings["weapon_swap"][kind]:
			for other in PlayerInput.ACTIONS:
				if other != "weapon_swap":
					check(not PlayerInput.bindings.get(other, {}).get(kind, []).has(spec), "%s shares %s" % [other, spec])
