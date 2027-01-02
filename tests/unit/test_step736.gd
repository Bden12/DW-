extends TestCase
## Step 736 (GDD 23 Rewards): what the Long Wager pays. The prize that grows, the relic won from the pot, the marks shop, the
## save, the three relics in a fight and the cup in camp.


func _p() -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	p.add_kill(&"spire_leviathan", 1)
	p.add_kill(&"zenith_sovereign", 1)
	return p


func _run(mode: int = Enums.Mode.NORMAL, relic: StringName = &"", p: PlayerProgress = null) -> WagerRun:
	p = p if p != null else _p()
	if relic != &"":
		WagerSpoils.pledge_relic(p, String(relic))
	else:
		WagerSpoils.pledge_relic(p, WagerSpoils.NO_RELIC)
	var r := WagerRun.new(mode, 77)
	WagerSpoils.stake(r, p)
	r.start()
	return r


func _to(r: WagerRun, wave: int) -> void:
	while r.cleared < wave:
		if r.state == WagerRun.State.BREAK:
			r.push(r.offers[0])
		r.clear_wave()


func _pc(relic: StringName = &"", p: PlayerProgress = null) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(p if p != null else _p(), SliceContent.form(&"cindrel"))
	if relic != &"":
		pc.progress.relics_found[relic] = true
		pc.refresh_relics()
		check(pc.set_relic2(WagerSpoils.find(relic)), "%s goes in slot 2" % relic)
	return pc


func _host(pc: PlayerController) -> Node3D:
	var host := Node3D.new()
	tree.root.add_child(host)
	host.add_child(pc)
	return host


func _foe(host: Node3D, at: Vector3, variant := Enums.Variant.NORMAL) -> Enemy:
	var e := SliceContent.make_enemy("Gristlehop")
	e.setup("Gristlehop", 30, variant, 5)
	host.add_child(e)
	e.global_position = at
	return e


# --- The prize -----------------------------------------------------------------------------------

func test_the_prize_climbs_its_ladder_on_every_mode() -> void:
	eq(Tuning.WAGER_PRIZE_WAVES.size(), Enums.MODE_NAMES.size(), "one ladder per mode")
	for m in Enums.Mode.values():
		var w: Array = Tuning.WAGER_PRIZE_WAVES[m]
		var r := _run(m)
		_to(r, w[0] - 1)
		check(r.prize.item == null, "nothing before wave %d" % w[0])
		_to(r, w[0])
		var g: GearItem = r.prize.item
		eq(g.rarity, Enums.Rarity.RARE)
		eq(r.joined.size(), 1, "the break says so")
		check(not r.prize.can_choose() and not r.prize.choose(r.prize.perks()[0]), "no perk to choose yet")
		_to(r, w[1])
		eq(g.rarity, Enums.Rarity.EPIC)
		_to(r, w[2])
		check(r.prize.can_choose(), "its perk is yours to choose")
		for id in r.prize.perks():
			check(r.prize.choose(id) and g.perk == id, "any of its family's")
		check(not r.prize.choose(&"nonsense"), "and no other")
		var roll := g.stat_roll
		_to(r, w[3])
		check(r.prize.item == g, "the same piece all the way")
		eq(g.rarity, Enums.Rarity.LEGENDARY)
		check(g.stat_roll >= roll, "never worse")
		eq(g.affixes.size(), Tuning.AFFIX_COUNT[Enums.Rarity.LEGENDARY])
		eq(g.chips.size(), g.chip_slots)
		eq(r.prize.next_text(), "", "the ladder ends there")
		_to(r, w[3] + 6)
		eq(g.rarity, Enums.Rarity.LEGENDARY, "never a Mythic")


func test_the_prize_never_beats_the_runs_mode_or_what_you_can_use() -> void:
	var p := _p()
	p.level = 90
	for t in Enums.WeaponType.values():
		p.tech.values[t] = 9999.0
	for m in Enums.Mode.values():
		p.unlock_mode(m) if p.has_method("unlock_mode") else p.modes_unlocked.append(m)
	for theme in BuildTargets.weapon_families() + BuildTargets.armor_families(p):
		for m in Enums.Mode.values():
			check(WagerPrize.grade_of(p, theme, m) <= Tuning.MODE_TOP_GRADE[m], "%s on %s" % [theme.name, Enums.MODE_NAMES[m]])
	eq(WagerPrize.grade_of(_p(), BuildTargets.weapon_family_theme("Rapier"), Enums.Mode.NIGHTMARE), Enums.Grade.ALPHA, "a novice gets what a novice can hold")


func test_naming_a_prize() -> void:
	var p := _p()
	eq(WagerSpoils.theme(p).families[0], "Longblade", "with nothing named")
	WagerSpoils.pledge_prize(p, "nonsense")
	eq(WagerSpoils.theme(p).families[0], "Longblade")
	var armor: Dictionary = BuildTargets.armor_families(p)[0]
	WagerSpoils.pledge_prize(p, armor.id)
	eq(WagerSpoils.theme(p).id, armor.id)
	var r := _run(Enums.Mode.NORMAL, &"", p)
	_to(r, 10)
	check(not r.prize.item.is_weapon() and r.prize.item.armor.family == armor.families[0], "armor works too")


# --- The relic ----------------------------------------------------------------------------------

func test_the_relics_burden_is_offered_until_taken_and_then_it_joins() -> void:
	for relic in WagerSpoils.relics():
		var r := _run(Enums.Mode.NORMAL, relic.id)
		for _i in 4:   # left lying, it comes back
			r.clear_wave()
			check(r.offers.has(relic.wager), "%s is offered" % relic.wager)
			eq(r.offers.map(func(id): return WagerMods.size_of(id)), [0, 1, 2], "still one of each size")
			var other: StringName = r.offers.filter(func(id): return id != relic.wager and WagerMods.family_of(id) != "hunter")[0]
			r.push(other)
		r.clear_wave()
		eq(r.carried, 0)
		r.push(relic.wager)
		_to(r, 9)
		check(not r.relic_in, "not by wave 9")
		_to(r, 10)
		check(r.relic_in, "%s joins at wave 10, five waves under its burden" % relic.id)
		eq(r.winnings().relic, relic.id)


func test_taken_late_it_still_needs_its_five_waves() -> void:
	var r := _run(Enums.Mode.NORMAL, &"stolen_crown")
	while r.cleared < 8:
		if r.state == WagerRun.State.BREAK:
			r.push(r.offers.filter(func(id): return id != &"crown")[0])
		r.clear_wave()
	r.push(&"crown")
	_to(r, 12)
	check(not r.relic_in, "four waves under it")
	_to(r, 13)
	check(r.relic_in, "five")


func test_cash_out_pays_it_all_and_a_fall_loses_it_all() -> void:
	var p := _p()
	while not p.inventory.is_full():
		p.inventory.add_gear(GearItem.of_weapon(SliceContent.weapon("Rapier")))
	var r := _run(Enums.Mode.NORMAL, &"second_shadow", p)
	r.clear_wave()
	r.push(&"your_shadow")
	_to(r, 10)
	var won := r.winnings()
	check(WagerSpoils.words(won).contains("Wagermarks") and WagerSpoils.words(won).contains("Second Shadow"), WagerSpoils.words(won))
	r.cash_out()
	WagerSpoils.take(p, won)
	check(p.inventory.gear.has(won.prize) and won.prize.is_new, "a full bag never turns the prize away")
	check(WagerSpoils.find(&"second_shadow").owned_by(p), "the relic is yours")
	eq(p.wagermarks, r.pot)
	var s := _run(Enums.Mode.NORMAL, &"bottled_storm", p)
	s.clear_wave()
	s.push(&"storm_chaser")
	_to(s, 10)
	s.push(s.offers[0])
	eq(s.fall(), 0)
	eq(s.pending(), {}, "nothing is kept")


func test_naming_and_buying_relics() -> void:
	var p := _p()
	eq(WagerSpoils.relics().size(), 3)
	check(WagerSpoils.relic(p) != null, "you play for one without having to ask")
	WagerSpoils.pledge_relic(p, "stolen_crown")
	eq(WagerSpoils.relic(p).id, &"stolen_crown")
	WagerSpoils.pledge_relic(p, WagerSpoils.NO_RELIC)
	check(WagerSpoils.relic(p) == null, "or for none")
	var r := WagerSpoils.find(&"stolen_crown")
	p.wagermarks = Tuning.WAGER_RELIC_PRICE
	check(not WagerSpoils.buy(p, r), "not for sale before it was in a pot")
	p.wager_seen[r.id] = true
	check(WagerSpoils.buy(p, r) and r.owned_by(p), "then it is")
	eq(p.wagermarks, 0)
	check(not WagerSpoils.buy(p, r), "once")
	for x in WagerSpoils.relics():
		p.relics_found[x.id] = true
	p.wager_pledge["relic"] = "stolen_crown"
	check(WagerSpoils.relic(p) == null, "nothing left to play for")


# --- The save ---------------------------------------------------------------------------------------

func test_a_pot_left_at_a_break_keeps_its_prize_and_relic() -> void:
	var p := _p()
	WagerSpoils.pledge_prize(p, "wfam:Rapier")
	var r := _run(Enums.Mode.NORMAL, &"second_shadow", p)
	r.clear_wave()
	r.push(&"your_shadow")
	_to(r, 20)
	r.prize.choose(r.prize.perks()[-1])
	p.wager_pending = r.pending()
	p.wager_seen[&"second_shadow"] = true
	var q := SaveService.from_dict(JSON.parse_string(JSON.stringify(SaveService.to_dict(p))))
	eq(q.wager_pledge, p.wager_pledge)
	check(q.wager_seen.has(&"second_shadow"), "what has been in a pot")
	var bag := q.inventory.gear.size()
	eq(q.settle_wager(), r.pot)
	eq(q.inventory.gear.size(), bag + 1)
	var g: GearItem = q.inventory.gear[-1]
	eq(g.full_name(), r.prize.item.full_name())
	eq(g.perk, r.prize.item.perk)
	check(q.relics_found.has(&"second_shadow"), "the relic too")
	eq(q.settle_wager(), 0, "only once")
	eq(q.inventory.gear.size(), bag + 1)
	var old := SaveService.to_dict(p)
	for key in ["wager_pledge", "wager_seen"]:
		old.erase(key)
	old["wager_pending"] = {"pot": 120, "wave": 4, "mode": 1}
	var o := SaveService.from_dict(JSON.parse_string(JSON.stringify(old)))
	eq(o.settle_wager(), 120, "a pot from before step 736")
	check(WagerSpoils.theme(o).size() > 0, "and there is something to play for")


# --- The relics in a fight --------------------------------------------------------------------------

func test_the_relics_are_rewards_with_a_way_to_get_them() -> void:
	var burdens := {}
	for r in WagerSpoils.relics():
		check(r.slot == 2 and r.is_reward() and not r.owned_by(_p()), "%s is earned" % r.id)
		check(WagerMods.DATA.has(r.wager) and r.unlock_text().contains(WagerMods.title(r.wager)), "%s names its burden" % r.id)
		burdens[r.wager] = true
	eq(burdens.size(), 3, "a burden each")


func test_second_shadow_strikes_where_you_stood() -> void:
	var pc := _pc(&"second_shadow")
	var host := _host(pc)
	pc.build.fire(BuildEvents.ATTACK, {"finisher": true})
	check(not is_instance_valid(pc.wager_relics.shadow), "only a charged blow leaves one")
	pc.build.fire(BuildEvents.ATTACK, {"charged": true})
	var s: SecondShadow = pc.wager_relics.shadow
	check(is_instance_valid(s), "a shadow stands")
	pc.build.fire(BuildEvents.ATTACK, {"charged": true})
	check(pc.wager_relics.shadow == s, "one at a time")
	pc.global_position = Vector3(12, 0, 0)
	var at_it := _foe(host, Vector3(1.5, 0, 0))
	var by_you := _foe(host, Vector3(12, 0, 1.5))
	var hp := at_it.hp
	s._physics_process(Tuning.RELIC_SHADOW_DELAY - 0.1)
	eq(at_it.hp, hp, "not before its time")
	s._physics_process(0.2)
	check(at_it.hp < hp, "what stands at the shadow is struck")
	eq(by_you.hp, by_you.max_hp, "what stands by you is not")
	pc.wager_relics.tick(Tuning.RELIC_SHADOW_CD + 0.1)
	pc.build.fire(BuildEvents.ATTACK, {"charged": true})
	check(pc.wager_relics.shadow != s and is_instance_valid(pc.wager_relics.shadow), "and again after its rest")
	host.free()


func test_bottled_storms_cross_enemies_and_burst_where_they_meet() -> void:
	var pc := _pc(&"bottled_storm")
	var host := _host(pc)
	pc.build.fire(BuildEvents.ATTACK, {})
	eq(pc.wager_relics.live_storms(), 0, "a plain blow lets none go")
	pc.build.fire(BuildEvents.ATTACK, {"finisher": true})
	pc.build.fire(BuildEvents.ATTACK, {"finisher": true})
	eq(pc.wager_relics.live_storms(), 1, "one every few seconds")
	pc.wager_relics.tick(Tuning.RELIC_STORM_CD + 0.1)
	pc.build.fire(BuildEvents.ATTACK, {"charged": true})
	eq(pc.wager_relics.live_storms(), 2)
	pc.wager_relics.tick(Tuning.RELIC_STORM_CD + 0.1)
	pc.build.fire(BuildEvents.ATTACK, {"charged": true})
	eq(pc.wager_relics.live_storms(), Tuning.RELIC_STORM_MAX, "two at most")
	var a: BottledStorm = pc.wager_relics.storms[0]
	var b: BottledStorm = pc.wager_relics.storms[1]
	a.t = BottledStorm.OUT_TIME
	b.t = BottledStorm.OUT_TIME
	a.global_position = Vector3(5, 0, 0)
	b.global_position = Vector3(-5, 0, 0)
	var foe := _foe(host, Vector3(5, 0, 0))
	a._physics_process(0.05)
	var after := foe.hp
	check(after < foe.max_hp, "it hurts what it crosses")
	a._physics_process(0.05)
	eq(foe.hp, after, "once a tick")
	check(a.global_position.x < 5.0, "and comes back to you")
	b.global_position = a.global_position + Vector3(0.5, 0, 0)
	a._physics_process(0.05)
	check(a.gone and b.gone and foe.hp < after, "two that meet burst")
	eq(pc.wager_relics.live_storms(), 0)
	host.free()


func test_stolen_crown() -> void:
	var pc := _pc(&"stolen_crown")
	var host := _host(pc)
	var plain := _foe(host, Vector3(2, 0, 0))
	var elite := _foe(host, Vector3(3, 0, 0), Enums.Variant.ELITE)
	pc.build.fire(BuildEvents.KILL, {"enemy": plain, "result": {}})
	check(not pc.wager_relics.crowned(), "not for a plain kill")
	pc.build.fire(BuildEvents.KILL, {"enemy": elite, "result": {}})
	check(pc.wager_relics.crowned(), "an Elite's death crowns you")
	near(pc.modify_incoming(100.0, {}), 100.0 * (1.0 - Tuning.RELIC_CROWN_CUT), 0.01, "less gets through")
	pc.recompute_stats()
	check(pc.wager_relics.crowned(), "a level or a new chip doesn't take it off")
	pc.set_relic2(null)
	check(not pc.wager_relics.crowned(), "another relic does")
	pc.set_relic2(WagerSpoils.find(&"stolen_crown"))
	pc.wager_relics.crown()
	pc.wager_relics.struck()
	check(not pc.wager_relics.crowned(), "a blow knocks it off")
	near(pc.modify_incoming(100.0, {}), 100.0, 0.01)
	pc.wager_relics.counterburst()
	check(pc.wager_relics.crowned(), "so does a counterburst")
	pc.wager_relics.tick(4.0)
	var left := pc.wager_relics.crown_t
	pc.wager_relics.counterburst()
	eq(pc.wager_relics.crown_t, left, "which never renews it")
	pc.wager_relics.tick(Tuning.RELIC_CROWN_SECS)
	check(not pc.wager_relics.crowned(), "it runs out")
	host.free()


func test_a_toppling_boss_crowns_you() -> void:
	var pc := _pc(&"stolen_crown")
	var host := _host(pc)
	var boss := SliceContent.make_enemy("Solarch")
	boss.setup("Solarch", 40, Enums.Variant.NORMAL, 5)
	boss.boss_rank = "BOSS"
	host.add_child(boss)
	pc.wager_relics.tick(0.2)
	check(not pc.wager_relics.crowned(), "a boss on its feet")
	boss.set("topples", 1)
	pc.wager_relics.tick(0.2)
	check(pc.wager_relics.crowned(), "its topple")
	host.free()


func test_every_boss_with_a_break_gauge_counts_its_topples() -> void:
	for f in DirAccess.get_files_at("res://scripts/enemies"):
		if not f.ends_with(".gd"):
			continue
		var src := FileAccess.get_file_as_string("res://scripts/enemies/" + f)
		if f != "enemy.gd" and src.contains("func has_break_gauge"):
			check(src.contains("topples += 1") and src.contains("var topples"), "%s: the Stolen Crown reads `topples`" % f)


func test_a_guarded_blow_leaves_the_crown_on() -> void:
	var pc := _pc(&"stolen_crown")
	var host := _host(pc)
	var foe := _foe(host, Vector3(0, 0, 1.5))
	pc.wager_relics.crown()
	pc.guarding = true
	pc.receive({"damage": 5, "crit": false, "blocked": false, "guardable": true}, foe)
	check(pc.wager_relics.crowned(), "guarded")
	pc.guarding = false
	pc._parry_t = 0.0
	pc.receive({"damage": 5, "crit": false, "blocked": false, "guardable": true}, foe)
	check(not pc.wager_relics.crowned(), "unguarded")
	host.free()


# --- The cup ---------------------------------------------------------------------------------------

func test_the_cup_shows_your_best_wave() -> void:
	var p := _p()
	var cup := WagerCup.new()
	cup.refresh(p)
	check(not cup.visible, "no cup before wave 5")
	p.wager_best = [12, 10, 0, 0]
	cup.refresh(p)
	check(cup.visible and cup.tier == 1 and cup.plate.text.contains("12") and cup.plate.text.contains("Normal"), cup.plate.text)
	p.wager_best = [30, 0, 0, 31]
	cup.refresh(p)
	eq(cup.tier, 3)
	check(cup.plate.text.contains("Nightmare"), cup.plate.text)
	cup.free()
