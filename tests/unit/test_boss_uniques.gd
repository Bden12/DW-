extends TestCase
## Step 206 (grind pass): boss unique relics.


func test_every_unique_is_a_slot2_rule_of_a_known_boss() -> void:
	var n := 0
	for r in SliceContent.relics():
		if r.boss == &"":
			continue
		n += 1
		eq(r.slot, 2, "%s is a slot-2 relic" % r.id)
		check(not r.rule.is_empty() and r.rule.has("trigger") and r.rule.has("effect"), "%s has a rule" % r.id)
		check(r.boss_name != "", "%s names its boss" % r.id)
		eq(BossUniques.boss_for_kind(r.boss_name), r.boss)
	check(n >= 6, "six uniques")
	check(BossUniques.of_boss(&"spire_leviathan").size() == 2, "the Leviathan has two")


func test_not_owned_until_found_and_saved() -> void:
	var p := PlayerProgress.new()
	var r: RelicDef = BossUniques.of_boss(&"spire_leviathan")[0]
	check(not r.owned_by(p), "not owned before it drops")
	check(r.unlock_text().contains("Spire Leviathan"), r.unlock_text())
	p.relics_found[r.id] = true
	p.unique_pity[&"gloam_matriarch"] = 4
	var back := SaveService.from_dict(SaveService.to_dict(p))
	check(r.owned_by(back), "found survives a save")
	eq(int(back.unique_pity.get(&"gloam_matriarch", 0)), 4, "pity survives a save")
	var d := SaveService.to_dict(PlayerProgress.new())
	d.erase("relics_found")
	d.erase("unique_pity")
	check(SaveService.from_dict(d).relics_found.is_empty(), "older saves start empty")


func test_chance_pity_and_the_chase_ends() -> void:
	var p := PlayerProgress.new()
	var boss := &"spire_leviathan"
	near(BossUniques.chance(p, boss, Enums.Mode.HARD, false), Tuning.BOSS_UNIQUE_CHANCE[1])
	near(BossUniques.chance(p, &"sluiceguard", Enums.Mode.HARD, true), Tuning.BOSS_UNIQUE_CHANCE[1] * Tuning.BOSS_UNIQUE_MINI_MULT)
	p.unique_pity[boss] = 5
	near(BossUniques.chance(p, boss, Enums.Mode.HARD, false), Tuning.BOSS_UNIQUE_CHANCE[1] + 5 * Tuning.BOSS_UNIQUE_PITY, 0.0001, "pity adds up")
	var r := rng(3)
	var kills := 0
	while BossUniques.missing(p, boss).size() > 0 and kills < 500:
		var got := BossUniques.roll(r, p, boss, Enums.Mode.HARD, false)
		kills += 1
		if got != null:
			eq(int(p.unique_pity.get(boss, 0)), 0, "pity resets on a drop")
	check(kills < 500, "pity ends the chase (%d kills)" % kills)
	eq(BossUniques.chance(p, boss, Enums.Mode.HARD, false), 0.0, "nothing left: no roll")
	check(BossUniques.roll(r, p, boss, Enums.Mode.HARD, false) == null, "and never a duplicate")
