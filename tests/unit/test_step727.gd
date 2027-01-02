extends TestCase
## Step 727 (docs/PLAN-primes.md PR1, PR2): one Prime Heart a kill, earned after the first; the Prime effects that did nothing or too much.


class Till extends "res://scripts/world/test_arena.gd":
	var dropped: Array = []

	func drop_item(_at: Vector3, drop: Dictionary) -> Pickup:
		dropped.append(drop)
		return null


func _pc(family: String, level := 10, choice: Array = [-1, -1, -1]) -> PlayerController:
	var p := PlayerProgress.new()
	SliceContent.starter_kit(p)
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.cindrel())
	var g := SliceContent.prime_of(family)
	g.prime_level = level
	g.prime_choice = choice
	p.inventory.add_gear(g)
	pc.weapon_item = g
	pc.weapon = g.weapon
	return pc


func test_one_heart_a_kill_and_after_the_first_only_for_the_part() -> void:
	var a := Till.new()
	a.progress = PlayerProgress.new()
	for boss in Materials.HEART_PARTS:
		# the first kill, part whole; then whole; then broken
		for row in [[false, 1], [false, 0], [true, 1]]:
			a.dropped.clear()
			a.progress.add_kill(boss)   # every payout counts the kill first
			var said: String = a.pay_heart(Vector3.ZERO, boss, row[0])
			eq(a.dropped.size(), row[1], "%s, %d kills, part broken %s" % [boss, a.progress.kills[boss], row[0]])
			eq(said == "", row[1] == 1, "the message says why there is none")
			if said != "":
				check(said.contains(Materials.HEART_PARTS[boss]), said)
	a.progress = PlayerProgress.new()
	a.dropped.clear()
	a.progress.add_kill(&"solarch")
	a.pay_heart(Vector3.ZERO, &"solarch", true)
	eq(a.dropped.size(), 1, "one, not two, for a first kill with the part")
	a.free()


func test_the_seven_are_the_bosses_that_pay_hearts() -> void:
	for id in FaultWardens.DATA:
		var w: Dictionary = FaultWardens.DATA[id]
		var key := BossUniques.boss_for_kind(w.kind)
		eq(Materials.HEART_PARTS.has(key), w.core != FaultWardens.BELL_SHARD, "%s: a Warden and its story fight share a counter" % w.kind)


func test_a_relics_split_and_the_primes_add_up() -> void:
	eq(PrimeUpgrade.rounds(1, false, false), 1)
	eq(PrimeUpgrade.rounds(1, true, false), 3)
	eq(PrimeUpgrade.rounds(1, false, true), 3)
	eq(PrimeUpgrade.rounds(1, true, true), 5, "nine before")
	eq(PrimeUpgrade.rounds(5, true, true), 25, "a Scattergun's pellets too")


func _dummy(boss := "", variant := Enums.Variant.NORMAL) -> Enemy:
	var e := SliceContent.make_enemy("Gullrake")
	e.setup("Gullrake", 10, variant, 3)
	e.boss_rank = boss
	(Engine.get_main_loop() as SceneTree).root.add_child(e)
	e.set_physics_process(false)
	return e


func test_one_enemy_takes_one_slash_wave_in_full() -> void:
	var pc := _pc("Longblade")
	pc.weapon.crit_chance = 0.0
	(Engine.get_main_loop() as SceneTree).root.add_child(pc)
	var e := _dummy()
	e.max_hp = 1.0e7
	var lost := []
	var seen := {}
	for i in 3:
		e.hp = e.max_hp
		pc._prime_wave_hit(e, 20.0, seen)   # a big blow, so the roll's spread stays small beside the share
		lost.append(e.max_hp - e.hp)
	for i in [1, 2]:
		check(lost[i] > 0.0 and lost[i] < lost[0] * 0.45, "wave %d: %.0f after %.0f" % [i + 1, lost[i], lost[0]])
	var other := _dummy()
	other.max_hp = 1.0e7
	other.hp = other.max_hp
	pc._prime_wave_hit(other, 20.0, seen)
	check(other.max_hp - other.hp > lost[1] * 1.8, "another enemy takes its own in full")
	for n in [pc, e, other]:
		n.free()


func test_blunt_rings_on_bosses_and_elites_alone() -> void:
	var pc := _pc("Honed Axe", 6, [0, 1, 0])
	var conds: Array = PrimeEffects.rules_for(pc.weapon_item)[0].conds
	for row in [["", Enums.Variant.NORMAL, false], ["", Enums.Variant.ELITE, true], ["boss", Enums.Variant.NORMAL, true], ["mini_boss", Enums.Variant.NORMAL, true]]:
		var e := _dummy(row[0], row[1])
		eq(pc.build.conditions_hold(conds, {"enemy": e}), row[2], str(row))
		e.free()
	pc.free()


func test_crush_pays_on_a_finisher_too() -> void:
	var g := SliceContent.prime_of("Warhammer")
	g.prime_level = 10
	g.prime_choice = [1, 0, 1]
	var on := PrimeEffects.rules_for(g).map(func(r): return [r.trigger, r.effect.kind])
	eq(on, [[BuildEvents.KILL, "heal"], [BuildEvents.FINISHER, "buff_self"], [BuildEvents.KILL, "barrier"], [BuildEvents.FINISHER, "barrier"]])
	for r in PrimeEffects.rules_for(g):
		eq(r.source, PrimeEffects.SOURCE, "cleared with the weapon")
		check(r.trigger == BuildEvents.KILL or r.effect.kind != "heal", "no heal without a kill")


func test_the_rifle_has_a_plus_three_of_its_own() -> void:
	var rifle := PrimeUpgrade.effect_texts(Enums.WeaponType.SHOT, "Rifle")
	var gun := PrimeUpgrade.effect_texts(Enums.WeaponType.SHOT, "Handcannon")
	check(rifle[0].contains("harder") and gun[0].contains("pierces"), "%s / %s" % [rifle[0], gun[0]])
	check(SliceContent.weapon("Rifle").pierce, "its rounds all pierce, which is why")
	var g := SliceContent.prime_of("Rifle")
	check("\n".join(g.sections().filter(func(s): return s.title == "Prime effects")[0].lines).contains("harder"), "and the card says so")
