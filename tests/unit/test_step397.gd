extends TestCase
## Step 397 (GDD 23): The Long Wager's first playable. The pot, the offers, the stakes, the save rules, the
## waves and what each of the six modifiers does.


func _run(mode: int = Enums.Mode.NORMAL) -> WagerRun:
	var r := WagerRun.new(mode, 77)
	r.start()
	return r


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


## An arena in the tree with a player in it; its wave is on but nobody has arrived.
func _arena(pot: int = 1000) -> WagerArena:
	var a := WagerArena.new()
	a.run = _run()
	a.player = _player()
	var host := Node3D.new()   # popups land beside the player: they go with it
	tree.root.add_child(host)
	host.add_child(a.player)
	host.add_child(a)
	a.run.pot = pot
	return a


func _fx(a: WagerArena, id: StringName, rank: int = 1) -> WagerEffect:
	var fx := WagerMods.make_effect(id)
	fx.arena = a
	fx.rank = rank
	a.effects[id] = fx
	a.add_child(fx)
	fx.begin_wave()
	return fx


func _enemy(a: WagerArena, at: Vector3, kind: String = "Gristlehop") -> Enemy:
	var e := SliceContent.make_enemy(kind)
	e.setup(kind, 10, Enums.Variant.NORMAL, 5)
	a.add_enemy(e, a.global_position + at)
	return e


func _done(a: WagerArena) -> void:
	a.get_parent().free()


# --- The pot ------------------------------------------------------------------------------------

func test_pay_follows_the_design_table() -> void:
	var pot := 0
	for n in range(1, 21):
		pot += WagerRun.pay(n, 0.2 * (n - 1), Enums.Mode.NORMAL)
		if n == 5:
			eq(pot, 230, "five waves at +20% each")
		elif n == 10:
			eq(pot, 1210, "ten waves")
	eq(pot, 7420, "twenty waves")
	eq(WagerRun.pay(4, 0.0, Enums.Mode.NIGHTMARE), 100, "Nightmare pays x2.5")
	eq(Tuning.WAGER_MODE_PAY.size(), Enums.MODE_NAMES.size(), "one pay per mode")


func test_a_wave_pays_then_offers_and_a_push_risks_it() -> void:
	var r := _run()
	eq(r.pending(), {}, "nothing is safe during a wave")
	eq(r.cash_out(), 0, "no way out during a wave")
	eq(r.clear_wave(), 10, "wave 1 pays 10")
	eq(r.clear_wave(), 0, "a wave pays once")
	eq(r.offers.size(), 3, "three offers")
	eq(r.pending().pot, 10, "the pot is safe at the break")
	check(not r.push(&"nonsense"), "only an offer can be taken")
	var id := r.offers[2]
	eq(r.next_pay(id), WagerRun.pay(2, WagerMods.stake(id), 0), "the page shows the pay with its stake")
	check(r.push(id), "taking an offer starts the next wave")
	eq(r.wave, 2)
	eq(r.pending(), {}, "at risk again")
	eq(r.fall(), 0, "falling mid-wave loses the pot")
	eq(r.cleared, 1, "the wave cleared still counts")


func test_cash_out_and_a_fall_at_the_break_both_pay() -> void:
	var r := _run()
	r.clear_wave()
	eq(r.cash_out(), 10)
	eq(r.cash_out(), 0, "only once")
	var s := _run()
	s.clear_wave()
	eq(s.fall(), 10, "a last bolt at the break can't take the pot")


func test_offers_are_one_of_each_size_then_rank_up() -> void:
	for seed_value in 30:
		var r := WagerRun.new(0, seed_value + 1)
		r.start()
		for _w in 14:
			r.clear_wave()
			eq(r.offers.map(func(id): return WagerMods.size_of(id)), [0, 1, 2], "mild, medium, nasty")
			var fams := {}
			for id in r.offers:
				fams[WagerMods.family_of(id)] = true
			eq(fams.size(), 3, "three families")
			r.push(r.offers[r.rng.randi_range(0, 2)])
		check(r.ranks.size() <= Tuning.WAGER_SLOTS and r.hunters() <= Tuning.WAGER_MAX_HUNTERS, "slots and hunters hold")
		var total := 0
		for id in r.ranks:
			total += r.ranks[id]
		eq(total, 14, "every push added a rank")


func test_every_modifier_is_complete() -> void:
	for id in WagerMods.ids():
		var d: Dictionary = WagerMods.DATA[id]
		for key in ["name", "burden", "out", "rank", "family"]:
			check(String(d.get(key, "")) != "", "%s has %s" % [id, key])
		var fx := WagerMods.make_effect(id)
		check(fx != null, "%s has an effect" % id)
		if fx:
			fx.free()
	eq(WagerMods.title(&"crown", 3), "The crown III")
	eq(WagerRun.marks(1234567), "1,234,567")
	eq(WagerRun.marks(999), "999")


# --- The save -------------------------------------------------------------------------------------

func test_save_keeps_marks_best_and_a_safe_pot() -> void:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	p.wagermarks = 40
	p.wager_best[2] = 9
	p.wager_pending = {"pot": 120, "wave": 4, "mode": 1}
	var q := SaveService.from_dict(JSON.parse_string(JSON.stringify(SaveService.to_dict(p))))
	eq(q.wagermarks, 40)
	eq(q.wager_best, [0, 0, 9, 0] as Array[int])
	eq(q.settle_wager(), 120, "the pot left at a break is paid")
	eq(q.wagermarks, 160)
	eq(q.settle_wager(), 0, "and only once")
	var old := SaveService.to_dict(p)
	for key in ["wagermarks", "wager_best", "wager_pending"]:
		old.erase(key)
	var o := SaveService.from_dict(old)
	eq(o.wagermarks, 0, "an older save has none")
	eq(o.wager_best.size(), Enums.MODE_NAMES.size())
	check(not o.wager_open(), "shut until the Sovereign falls")
	o.add_kill(&"zenith_sovereign")
	check(o.wager_open(), "then open")


# --- The waves ------------------------------------------------------------------------------------

func test_waves_grow_and_keep_known_kinds() -> void:
	near(WagerRun.hp_mult(10), 2.288, 0.01, "wave 10 HP")
	near(WagerRun.dmg_mult(20), 2.594, 0.01, "wave 20 damage")
	eq(WagerRun.enemy_level(60, Enums.Mode.HARD), 68, "the mode's lead")
	var r := rng(5)
	for id in WagerWaves.RECIPES:
		check(not Encounter.RECIPES[id].has("hazard") and not Encounter.RECIPES[id].has("mimic"), "%s needs no ground of its own" % id)
		for m in Enums.Mode.values():
			var first := WagerWaves.build(id, r, 1, m).size()
			var late := WagerWaves.build(id, r, 40, m)
			check(first >= 2 and late.size() > first, "%s grows (%d to %d)" % [id, first, late.size()])
			for e in late:
				check(Encounter.ROLES.has(e.kind) and not e.has("count"), "%s: single known bodies" % id)
	check(WagerWaves.pick(r, "guard") != "guard", "never the same twice running")


# --- The arena and the modifiers ----------------------------------------------------------------------

func test_enemies_are_scaled_once_and_counted() -> void:
	var a := _arena()
	a.run.wave = 10
	var plain := SliceContent.make_enemy("Gristlehop")
	plain.setup("Gristlehop", 10, Enums.Variant.NORMAL, 5)
	var e := _enemy(a, Vector3(4, 0, 0))
	near(e.max_hp / plain.max_hp, WagerRun.hp_mult(10), 0.001, "HP")
	near(e.dmg_mult / plain.dmg_mult, WagerRun.dmg_mult(10), 0.001, "damage")
	var hp := e.max_hp
	a.adopt(e)
	eq(e.max_hp, hp, "never twice")
	eq(a.alive(), 1)
	plain.hp = plain.max_hp * 0.5   # a robot that got up again at half its HP
	a.add_child(plain)
	a._catch(plain)
	eq(a.alive(), 2, "whoever turns up is part of the wave")
	near(plain.hp / plain.max_hp, 0.5, 0.01, "with the share of HP it had")
	_done(a)


func test_a_modifier_hit_never_kills_from_healthy_and_hunters_take_turns() -> void:
	var a := _arena()
	var p := a.player
	p.hp = p.max_hp * 0.2
	check(a.hurt(p, 5.0, Enums.Element.WATER, true), "it lands")
	check(p.hp >= 1.0 and not p.is_dead(), "but leaves you standing")
	p.hp = p.max_hp
	check(not a.hurt(p, 0.1, Enums.Element.DARK, true), "no second Hunter for a moment")
	check(a.hurt(p, 0.1, Enums.Element.WATER), "the floor does not wait")
	a.run.clear_wave()
	check(not a.hurt(p, 0.1, Enums.Element.WATER), "nothing hurts at a break")
	_done(a)


func test_tide_is_jumped() -> void:
	var a := _arena()
	var t := _fx(a, &"rolling_tide") as WagerTide
	t._tick(t._t - 0.01)
	check(t.radius < 0.0, "not before its time")
	t._tick(0.02)
	check(t.radius > 0.0, "a wave is out")
	t.radius = 5.0
	check(t.touches(Vector3(5, 0.1, 0)), "it catches feet on the floor")
	check(not t.touches(Vector3(5, 0.9, 0)), "a jump clears it")
	check(not t.touches(Vector3(7, 0, 0)), "and it is only a band")
	check((_fx(a, &"rolling_tide", 3) as WagerTide).period() < t.period(), "a rank brings it sooner")
	_done(a)


func test_crown_halves_damage_near_it_and_passes_on() -> void:
	var a := _arena()
	var king := _enemy(a, Vector3(0, 0, -5), "Rustcarapace")
	var near_one := _enemy(a, Vector3(3, 0, -5))
	var far := _enemy(a, Vector3(12, 0, 8))
	var c := _fx(a, &"crown") as WagerCrown
	c._tick(0.1)
	c._tick(0.1)
	eq(c.king, king, "the sturdiest is crowned")
	near(near_one.ward_mult, 0.5, 0.001, "near it: half")
	near(far.ward_mult, 1.0, 0.001, "outside its ring: all")
	near(king.ward_mult, 1.0, 0.001, "the crowned one: all")
	near(near_one.modify_incoming(100.0, {}) / far.modify_incoming(100.0, {}), 0.5, 0.001, "the damage follows")
	king.hp = 0.0
	c.enemy_died(king)
	c._tick(1.1)
	eq(c.king, near_one, "it passes to the nearest")
	_done(a)


func test_weakening_stacks_to_half_and_the_well_clears_it() -> void:
	var a := _arena()
	var w := _fx(a, &"weakening_kills") as WagerWeakening
	var p := a.player
	p.global_position = w.well + Vector3(9, 0, 0)
	for _i in 2:
		w.enemy_died(null)
	near(p.statuses.dealt_mult(), 0.8, 0.001, "two kills: -20%")
	p.statuses.clear_debuffs(true)
	near(p.statuses.dealt_mult(), 0.8, 0.001, "no cure lifts it")
	for _i in 9:
		w.enemy_died(null)
	near(p.statuses.dealt_mult(), 0.5, 0.001, "never past half")
	var was := w.well
	p.global_position = was
	w._tick(0.1)
	near(p.statuses.dealt_mult(), 1.0, 0.001, "the well washes it off")
	check(w.well.distance_to(was) > 1.0, "and moves")
	w.enemy_died(null)
	w.end_wave()
	near(p.statuses.dealt_mult(), 1.0, 0.001, "clean at the break")
	_done(a)


func test_pickpocket_takes_a_share_and_a_kill_returns_it() -> void:
	var a := _arena(1000)
	var k := _fx(a, &"pickpocket") as WagerPickpocket
	var thief := k._make(a.global_position + Vector3(10, 0, 0)) as WagerThief
	thief.grabbed.emit()
	eq(a.run.pot, 900, "a tenth is gone")
	eq(k.held, 100)
	k.enemy_died(thief)
	eq(a.run.pot, 1000, "a kill brings it back")
	var second := k._make(a.global_position + Vector3(10, 0, 0)) as WagerThief
	second.grabbed.emit()
	second.got_away.emit()
	eq(a.run.pot, 900, "a clean getaway keeps it")
	eq(k.held, 0)
	_done(a)


func test_storms_collapse_when_they_touch() -> void:
	var a := _arena()
	var s := _fx(a, &"storm_chaser") as WagerStorms
	for _i in 2:
		s._form()
	for t in s.storms:
		t._t = WaterTornado.RISE
		t.scale = Vector3.ONE * Tuning.WAGER_STORM_SIZE
	s.storms[0].global_position = a.global_position + Vector3(8, 0, 0)
	s.storms[1].global_position = a.global_position + Vector3(-8, 0, 0)
	s._collide()
	eq(s.collapsed, 0, "apart, both hunt")
	s.storms[1].global_position = s.storms[0].global_position + Vector3(1, 0, 0)
	s._collide()
	eq(s.collapsed, 1, "touching, both go")
	s._sweep()
	eq(s.storms.size(), 0)
	_done(a)


func test_shadow_walks_your_path_and_starts_over_after_a_touch() -> void:
	var a := _arena()
	var sh := _fx(a, &"your_shadow") as WagerShadow
	var p := a.player
	p.hp = p.max_hp
	var start := a.global_position + Vector3(-10, 0.1, 0)
	for i in 40:   # four seconds along a line at 5 m/s
		p.global_position = start + Vector3(0.5 * i, 0, 0)
		sh._tick(0.1)
	check(sh.walking(), "it has set off")
	near(sh.spot_at(sh.clock - sh.delay()).x, p.global_position.x - 15.0, 0.6, "3 s behind")
	eq(p.hp, p.max_hp, "keep moving and it never touches you")
	for _i in 40:
		sh._tick(0.1)
	check(p.hp < p.max_hp, "stand still and it does")
	check(sh.clock < 4.0, "then it starts over")
	_done(a)


func test_disk_uses_run_out() -> void:
	var p := _player()
	p.disks_left = 1
	p.progress.inventory.add_disk(SliceContent.disk(&"hp_disk"), 3)
	check(p.use_disk_id(&"hp_disk"), "the last use")
	p._disk_cd = 0.0
	check(not p.use_disk_id(&"hp_disk"), "then none")
	eq(p.progress.inventory.disk_count(&"hp_disk"), 2, "and the disk is not spent")
	p.free()
