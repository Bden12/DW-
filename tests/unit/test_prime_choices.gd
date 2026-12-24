extends TestCase
## Step 160 (Builds B9): Prime effect choices. See scripts/items/prime_effects.gd.

func _setup() -> Array:
	var p := PlayerProgress.new()
	SliceContent.starter_kit(p)
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.cindrel())
	var prime := SliceContent.prime_longblade()
	p.inventory.add_gear(prime)
	pc.equip_weapon(prime)
	return [p, pc, prime]


func test_every_type_has_two_distinct_options_per_tier() -> void:
	for t in Enums.WEAPON_TYPE_NAMES.size():
		for tier in 3:
			var a := PrimeEffects.text(t, tier, 0)
			var b := PrimeEffects.text(t, tier, 1)
			check(a != "" and b != "" and a != b, "%s tier %d has two options" % [Enums.WEAPON_TYPE_NAMES[t], tier])
		var texts := {}
		for tier in 3:
			for o in 2:
				texts[PrimeEffects.text(t, tier, o)] = true
		eq(texts.size(), 6, "%s: six distinct options" % Enums.WEAPON_TYPE_NAMES[t])


func test_rules_use_the_b2_format_for_every_type() -> void:
	for t in Enums.WEAPON_TYPE_NAMES.size():
		for tier in 3:
			var r: Dictionary = PrimeEffects._alt()[t][tier].rule
			check(BuildEvents.ALL.has(r.trigger) and r.effect.has("kind") and r.source == PrimeEffects.SOURCE, "%s tier %d rule shape" % [Enums.WEAPON_TYPE_NAMES[t], tier])


func test_old_prime_keeps_its_effect_until_switched() -> void:
	var s := _setup()
	var pc: PlayerController = s[1]
	var prime: GearItem = s[2]
	prime.prime_level = 10
	pc.recompute_stats()
	eq(prime.prime_choice, [-1, -1, -1], "nothing chosen yet")
	eq(PrimeEffects.rules_for(prime).size(), 0, "no rule effects")
	near(PrimeUpgrade.crit_dmg_bonus(prime), Tuning.PRIME_CRIT_DMG, 0.0001, "+6 is still crit damage")
	var fires := []
	for i in 4:
		fires.append(pc._prime_tick())
	eq(fires, [0, 0, 0, 3], "+3 every 4th, +10 the big version")
	pc.free()


func test_switching_rule_and_fee() -> void:
	var s := _setup()
	var p: PlayerProgress = s[0]
	var pc: PlayerController = s[1]
	var prime: GearItem = s[2]
	prime.prime_level = 6
	p.gold = 0
	check(PrimeEffects.blocker(prime, 2, 1, p) != "", "+10 not unlocked at +6")
	# First pick of a tier is free.
	check(PrimeEffects.choose(prime, 1, 1, p), "first +6 pick is free")
	eq(p.gold, 0)
	pc.recompute_stats()
	near(PrimeUpgrade.crit_dmg_bonus(prime), 0.0, 0.0001, "crit damage gone once swapped out")
	eq(pc.build.rules.filter(func(r): return r.source == PrimeEffects.SOURCE).size(), 1, "its rule is registered")
	# Switching back costs the fee.
	check(PrimeEffects.blocker(prime, 1, 0, p).begins_with("needs"), "no gold, no switch")
	p.gold = 5000
	check(PrimeEffects.choose(prime, 1, 0, p), "switch back")
	eq(p.gold, 5000 - Tuning.PRIME_SWITCH_FEE[1], "fee paid")
	pc.recompute_stats()
	eq(pc.build.rules.filter(func(r): return r.source == PrimeEffects.SOURCE).size(), 0, "rule dropped")
	near(PrimeUpgrade.crit_dmg_bonus(prime), Tuning.PRIME_CRIT_DMG, 0.0001, "crit damage back")
	pc.free()


func test_plus3_swap_stops_the_attack_effect_and_blocks_grow() -> void:
	var s := _setup()
	var p: PlayerProgress = s[0]
	var pc: PlayerController = s[1]
	var prime: GearItem = s[2]
	prime.prime_level = 10
	p.gold = 10000
	check(PrimeEffects.choose(prime, 0, 1, p), "take the +3 alternative")
	check(PrimeEffects.blocker(prime, 2, 0, p) != "", "+10 grow is blocked")
	pc.recompute_stats()
	var fires := []
	for i in 8:
		fires.append(pc._prime_tick())
	eq(fires, [0, 0, 0, 0, 0, 0, 0, 0], "no every-4th effect")
	eq(pc.build.rules.filter(func(r): return r.source == PrimeEffects.SOURCE).size(), 2, "+3 and +10 alternatives are both rules")
	pc.free()


func test_rule_fires_through_the_bus() -> void:
	var s := _setup()
	var p: PlayerProgress = s[0]
	var pc: PlayerController = s[1]
	var prime: GearItem = s[2]
	prime.prime_level = 6
	check(PrimeEffects.choose(prime, 1, 1, p), "pick Slash +6 alternative (crit: Hastened)")
	pc.recompute_stats()
	pc.build.fire(BuildEvents.CRIT, {})
	check(pc.statuses.has(Enums.Status.HASTENED), "Hastened after a crit")
	pc.free()


func test_save_round_trip_and_old_saves() -> void:
	var s := _setup()
	var p: PlayerProgress = s[0]
	var prime: GearItem = s[2]
	prime.prime_level = 10
	prime.prime_choice = [1, 0, 1]
	var d := SaveService._gear_to(prime)
	var back := SaveService._gear_from(d)
	eq(back.prime_choice, [1, 0, 1], "choices round-trip")
	d.erase("prime_choice")
	eq(SaveService._gear_from(d).prime_choice, [-1, -1, -1], "old save: nothing chosen, same effect as before")
	d["prime_choice"] = [7, -9]
	eq(SaveService._gear_from(d).prime_choice, [1, -1, -1], "malformed values are clamped")
	(s[1] as PlayerController).free()
