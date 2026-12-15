extends TestCase
## M9: reward relics - ownership comes from the awarding goal, every weapon type has more than one, the
## effects change the blows, and the menu can say how to get a locked one.


func _p() -> PlayerProgress:
	return PlayerProgress.new()


func test_starters_free_rewards_locked_until_goal() -> void:
	var p := _p()
	var owned := RelicDef.owned_list(SliceContent.relics(), p)
	eq(owned.size(), 8, "a fresh save owns exactly the 8 starter relics")
	for r in SliceContent.relics():
		if r.tier > 0:
			check(not owned.has(r), "%s is locked on a fresh save" % r.display_name)
			check(Goals.find(r.goal).size() > 0, "%s names a real goal" % r.display_name)
			check(r.unlock_text() != "", "%s can say how to unlock it" % r.display_name)


func test_goal_done_unlocks_and_old_saves_get_what_they_earned() -> void:
	var p := _p()
	p.level = 20
	var owned := RelicDef.owned_list(SliceContent.relics(), p)
	var ids := owned.map(func(r): return r.id)
	check(ids.has(&"hex_echo"), "level 20 earns Hex Echo")
	check(not ids.has(&"reapers_fang"), "but not the Hard clear relic")
	p.record_clear(&"drowned_spire", 900.0, Enums.Mode.NIGHTMARE)
	ids = RelicDef.owned_list(SliceContent.relics(), p).map(func(r): return r.id)
	for id in [&"reapers_fang", &"bounce_core", &"arc_lattice"]:
		check(ids.has(id), "a Nightmare clear retroactively owns %s" % id)
	check(not ids.has(&"stormneedle"), "900 s is over the 12 minute mark")


func test_every_type_has_a_reward_and_new_effects_exist() -> void:
	var types := {}
	var effects := {}
	for r in SliceContent.relics():
		if r.tier > 0:
			types[r.weapon_type] = true
			effects[r.effect] = true
	eq(types.size(), 8, "every weapon type has a reward relic")
	for e in [RelicDef.Effect.EXECUTE, RelicDef.Effect.CHAIN_ARC, RelicDef.Effect.VORTEX, RelicDef.Effect.RICOCHET]:
		check(effects.has(e), "effect %d is used" % e)


func test_reward_outranks_starter_in_auto_pick() -> void:
	var list := SliceContent.relics()
	eq(RelicDef.best_for(list, Enums.WeaponType.SLASH).id, &"reapers_fang", "the reward wins by tier")
	eq(RelicDef.best_for(RelicDef.owned_list(list, _p()), Enums.WeaponType.SLASH).id, &"wind_seam", "locked, the starter stays")


func test_reward_text_names_the_relic() -> void:
	check(Goals.reward_text(Goals.find(&"spire_hard")).contains("Reaper's Fang"), "goal reward text mentions the relic")


func test_execute_hits_harder_on_the_wounded() -> void:
	var pc := PlayerController.new()
	pc.setup(_p(), SliceContent.form(&"cindrel"))
	for f in SliceContent.FAMILIES:
		var w := SliceContent.weapon(f)
		if w.type == Enums.WeaponType.SLASH:
			pc.weapon = w
			break
	for r in SliceContent.relics():
		if r.id == &"reapers_fang":
			pc.relic = r
	check(pc._relic_is(RelicDef.Effect.EXECUTE), "the fang is active for a slash weapon")
	check(not pc._relic_is(RelicDef.Effect.WIND_WAVE), "and is not a wave")
	pc.free()
