extends TestCase
## Step 45 (C): mob density up about 30%. Every recipe fight is bigger (rounded, at least one more
## body), the Elite-led pack with it; per-spawn variant odds are unchanged so Rares and Elites rise
## with the crowd; attack tokens still cap how many strike at once.

## Bodies per recipe before step 45 C (step 41's numbers; colour_pack: each pool had 4).
const BEFORE := {"warband": 5, "burrow_ambush": 4, "swarm": 6, "kill_zone": 3, "treasure_trap": 1,
	"colour_pack": 4, "skirmish": 3, "crossfire": 3, "guard": 3, "elite": 3, "rockslide": 6,
	"rise": 3, "pass": 3}


static func _bodies(waves: Array) -> int:
	var n := 0
	for w in waves:
		for entry in w:
			n += int(entry.get("count", 1))
	return n


func test_recipes_grew_about_a_third() -> void:
	var before := 0
	var after := 0
	for id in BEFORE:
		var r: Dictionary = Encounter.RECIPES[id]
		var pools: Array = [r.waves] if r.has("waves") else r.pools
		for p in pools:
			var n := _bodies(p)
			check(n > BEFORE[id], "%s has more bodies (%d, was %d)" % [id, n, BEFORE[id]])
			before += BEFORE[id]
			after += n
	var growth := float(after) / before
	check(growth >= 1.25 and growth <= 1.45, "recipes grew about 30%% (%.2f)" % growth)


func test_elite_pack_grew_and_odds_held() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var p := Encounter.pack("elite", r, Enums.Mode.NORMAL)
	eq(p.kinds.size(), 4, "the Elite leads three now")
	eq(p.variants[0], Enums.Variant.ELITE, "the Elite still leads")
	# Variant odds stay per spawn: more spawns means more Rares and Elites, at the same rate.
	eq(Tuning.VARIANT_ODDS[Enums.Mode.NORMAL], [0.05, 0.0125, 0.004], "Normal variant odds as tuned (step 139)")


func test_a_crowd_still_gets_capped_slots() -> void:
	EnemyProfiles._tokens.clear()
	var player := Combatant.new()
	var crowd: Array = []
	for i in 10:
		var e := Enemy.new()
		e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 7)
		crowd.append(e)
	var melee := 0
	var ranged := 0
	for e in crowd:
		melee += 1 if EnemyProfiles.take_token(player, e, "melee") else 0
		ranged += 1 if EnemyProfiles.take_token(player, e, "ranged") else 0
	eq(melee, EnemyProfiles.MELEE_TOKENS, "ten in melee, only the capped few swing")
	eq(ranged, EnemyProfiles.RANGED_TOKENS, "ten shooters, only the capped few fire")
	for e in crowd:
		EnemyProfiles.drop_token(e)
		e.free()
	player.free()


func test_role_hp_and_elite_tempo() -> void:
	# Weak fodder gets the smaller boost, the rest the larger; brutes were already tough.
	var gh := Enemy.new()
	gh.setup("Gristlehop", 5, Enums.Variant.NORMAL, 7)
	var raw: float = StatBlock.at_level(
		StatBlock.make(60, 0, 22, 40, 30, 10, 60), StatBlock.make(9, 0, 2.2, 2.0, 1.5, 0.5, 1.0), 5).hp
	check(gh.max_hp >= raw * 2.4, "a Gristlehop carries its role's HP (%d vs %d raw)" % [gh.max_hp, raw])
	var boss := Enemy.new()
	boss.setup("Spire Leviathan", 10, Enums.Variant.NORMAL, 7)
	var braw: float = StatBlock.at_level(StatBlock.make(3400, 100, 34, 80, 70, 40, 30),
		StatBlock.make(240, 5, 3.2, 3.0, 3.0, 2.0, 0.5), 10).hp
	check(absf(boss.max_hp - braw) < 1.0, "the boss keeps its own HP (%d vs %d)" % [boss.max_hp, braw])
	# An Elite strikes again sooner and harder; its tells don't speed up.
	var el := Enemy.new()
	el.setup("Gristlehop", 5, Enums.Variant.ELITE, 7)
	check(el.cd_rate > gh.cd_rate, "an Elite's cooldowns run down faster")
	eq(gh.cd_rate, Tuning.REGULAR_CD, "a regular's cooldowns run at the regular rate")
	eq(boss.cd_rate, 1.0, "a boss keeps its own loop")
	check(el.dmg_mult > gh.dmg_mult * 1.9, "an Elite hits about twice as hard")
	eq(el.windup_mult if not el.has_trait(EliteTraits.Trait.HASTED) else 1.0, 1.0, "its tells are as long")
	for e in [gh, boss, el]:
		e.free()


func test_regular_enemies_hit_softer_than_bosses() -> void:
	var gh := Enemy.new()
	gh.setup("Gristlehop", 5, Enums.Variant.NORMAL, 7)
	var boss := Enemy.new()
	boss.setup("Spire Leviathan", 10, Enums.Variant.NORMAL, 7)
	near(gh.dmg_mult, Tuning.REGULAR_DMG, 0.0001, "a regular enemy hits at REGULAR_DMG on Normal")
	near(boss.dmg_mult, 1.0, 0.0001, "the boss keeps its full damage")
	gh.free()
	boss.free()
