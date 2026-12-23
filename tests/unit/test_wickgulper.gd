extends TestCase
## Step 477 (GDD 20): the Wickgulper's fight (a seed turns its lunge and chokes it, the Gulp's wind, the prowl in the dark, the lure that breaks off),
## the colossus caves of every tenth row below the Gate, the miner's pouch, and the Fault Key.

const DT := 1.0 / 60.0

var _stage: Node3D


func _root() -> Node3D:
	if not is_instance_valid(_stage):
		_stage = Node3D.new()
		(Engine.get_main_loop() as SceneTree).root.add_child(_stage)
	return _stage


func _light() -> DeepLight:
	var l := DeepLight.new()
	_root().add_child(l)
	return l


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.set_physics_process(false)
	pc.global_position = at
	pc.max_hp = 1.0e7
	pc.hp = pc.max_hp
	return pc


func _boss(pc: Node3D, at := Vector3.ZERO, mode := Enums.Mode.NORMAL) -> Wickgulper:
	var e := SliceContent.make_enemy("Wickgulper") as Wickgulper
	e.setup("Wickgulper", 60, Enums.Variant.NORMAL, 7, mode)
	_root().add_child(e)
	e.set_physics_process(false)
	e.global_position = at
	e.target = pc
	e._anchor()
	return e


## A glowseed that lies and burns at `at`.
func _seed(l: DeepLight, at: Vector3) -> DeepThrown:
	var t := DeepThrown.new()
	t.id = DeepShop.SEED
	t.light = l
	t.from = at
	t.to = at
	_root().add_child(t)
	t.set_physics_process(false)
	t._land()
	t.circle.power = 1.0
	return t


func _play(e: Wickgulper, which: String, each := Callable(), most := 1500) -> void:
	e.use(which)
	for i in most:
		if e.stage == Wickgulper.Stage.IDLE:
			return
		if each.is_valid():
			each.call()
		e._attack_timer = 99.0
		e._physics_process(DT)
	check(false, "%s never ended" % which)


## What a frame's end would free: the seeds that went down.
func _sweep() -> void:
	for n in _stage.get_children():
		if n is DeepThrown and n.is_queued_for_deletion():
			n.free()


func _end() -> void:
	_stage.free()


func _blow(damage: float) -> Dictionary:
	return {"damage": damage, "crit": false, "blocked": false}


func test_it_is_a_mini_boss_in_every_list() -> void:
	eq(SliceContent.enemy_data("Wickgulper").boss, "mini_boss")
	eq(BossUniques.of_boss(&"wickgulper").size(), 1)
	check(&"wickgulper" in BossUniques.MINI and HardMove.DATA.has("Wickgulper"), "mini-boss rates, a Hard move")
	for k in ["wg_ready", "wg_coil", "wg_run", "wg_choke", "wg_sprawl", "wg_gape", "wg_snap", "wg_shut", "wg_rear", "wg_flop", "wg_flat", "wg_topple", "wg_up", "wg_roar"]:
		check(EnemyMoves.KEYS.has(k), k)


func test_a_burning_seed_turns_the_lunge_and_chokes_it() -> void:
	var l := _light()
	var pc := _player(Vector3(0, 0, 7.0))
	var e := _boss(pc, Vector3(0, 0, -5.0))
	var s := _seed(l, Vector3(7.0, 0, -5.0))
	var open := [0.0]
	_play(e, "lunge", func():
		if e.is_open():
			open[0] += DT)
	eq(e.chokes, 1, "it swallowed it")
	eq(pc.hp, pc.max_hp, "and left you alone")
	check(s.is_queued_for_deletion(), "the seed is gone")
	near(open[0], Tuning.WG_CHOKE, 0.1)
	check(e.global_position.x > 3.0, "it went for the seed (%.1f)" % e.global_position.x)
	_end()


func test_a_seed_thrown_into_the_lane_does_too() -> void:
	var l := _light()
	var pc := _player(Vector3(0, 0, 7.0))
	var e := _boss(pc, Vector3(0, 0, -5.0))
	var thrown := [false]
	_play(e, "lunge", func():
		if not thrown[0] and e._cur is WickMoves.Lunge and (e._cur as WickMoves.Lunge).running:
			thrown[0] = true
			_seed(l, Vector3(0.5, 0, 1.0)))
	eq(e.chokes, 1)
	check(e.global_position.z < 1.5, "the lane ends there (%.1f)" % e.global_position.z)
	_end()


func test_with_no_seed_it_comes_for_you_and_sprawls() -> void:
	_light()
	var pc := _player(Vector3(0, 0, 4.0))
	var e := _boss(pc, Vector3(0, 0, -5.0))
	var open := [0.0]
	_play(e, "lunge", func():
		if e.is_open():
			open[0] += DT)
	check(pc.hp < pc.max_hp, "it runs through you")
	near(open[0], Tuning.WG_SPRAWL, 0.1)
	check(_flat(e.global_position - Vector3(0, 0, -5.0)).length() <= Tuning.WG_LUNGE_REACH.x + 0.1, "only so far")
	pc.hp = pc.max_hp
	e.global_position = Vector3(0, 0, -5.0)
	var moved := [false]
	_play(e, "lunge", func():
		if not moved[0]:
			moved[0] = true
			pc.global_position = Vector3(5.0, 0, 1.0))
	eq(pc.hp, pc.max_hp, "step out of the lane and it misses")
	_end()


static func _flat(p: Vector3) -> Vector3:
	return Vector3(p.x, 0, p.z)


func test_the_gulp_draws_you_and_your_seeds() -> void:
	var l := _light()
	var pc := _player(Vector3(0, 0, 6.0))
	var e := _boss(pc)
	check(Tuning.WG_GULP_DRAG < PlayerController.BASE_MOVE_SPEED - 1.5, "you can walk out of it")
	_play(e, "gulp")
	check(pc.hp < pc.max_hp, "stand still and it bites")
	pc.hp = pc.max_hp
	pc.global_position = Vector3(0, 0, 6.0)
	var aside := [false]
	_play(e, "gulp", func():
		if not aside[0]:
			aside[0] = true
			pc.global_position = Vector3(7.5, 0, 1.0))
	eq(pc.hp, pc.max_hp, "beside the cone it can't")
	eq(e.chokes, 0)
	pc.global_position = Vector3(0, 0, 8.0)
	_seed(l, Vector3(0.6, 0, 6.0))
	var open := [0.0]
	_play(e, "gulp", func():
		if e.is_open():
			open[0] += DT)
	eq(e.chokes, 1, "a seed in the cone goes down")
	near(open[0], Tuning.WG_CHOKE, 0.1)
	_end()


func test_what_it_swallowed_lights_the_ground_round_it() -> void:
	var l := _light()
	var pc := _player(Vector3(0, 0, 7.0))
	var e := _boss(pc, Vector3(0, 0, -5.0))
	_seed(l, Vector3(6.0, 0, -5.0))
	var lit := [-INF]
	_play(e, "lunge", func():
		e._process(DT)
		_sweep()
		if e.choking():
			lit[0] = maxf(lit[0], l.light_at(e.global_position + Vector3(0, 0, 3.0))))
	check(lit[0] > 2.0, "you can stand at its flank in its light (%.1f)" % lit[0])
	for i in 60:
		e._physics_process(DT)
		e._process(DT)
	check(l.light_at(e.global_position) < 0.0, "until the seed is out")
	_end()


func test_the_lure_breaks_in_openings_and_burns_on_the_floor() -> void:
	var l := _light()
	var pc := _player(Vector3(0, 0, 5.0))
	var e := _boss(pc)
	var far := e.reach()
	e.receive(_blow(e.lure_max * 2.0), pc)
	check(not e.lure_gone, "only in an opening")
	e.break_gauge = 0.0
	_seed(l, Vector3(0, 0, 4.0))
	_play(e, "lunge", func():
		if e.is_open() and not e.lure_gone:
			e.receive(_blow(e.lure_max), pc))
	check(e.lure_gone and e.reach() < far - 3.0, "it breaks, and the lunge is shorter")
	check(is_instance_valid(e._fallen) and l.light_at(e._fallen.global_position) > 3.0, "it burns where it fell")
	_end()



func test_a_full_gauge_topples_it_with_no_seed_at_all() -> void:
	_light()
	var pc := _player(Vector3(0, 0, 5.0))
	var e := _boss(pc)
	e.receive(_blow(e.break_max + 10.0), pc)
	e._physics_process(DT)
	eq(e.stage, Wickgulper.Stage.TOPPLED)
	check(e.is_open() and e.topples == 1, "open")
	_end()


func test_below_half_it_goes_into_the_dark_and_comes_out_of_it() -> void:
	var l := _light()
	l.add_lamp(null, 6.0, 1.0, Vector3.ZERO)
	var pc := _player(Vector3.ZERO)
	var e := _boss(pc, Vector3(0, 0, -4.0))
	check(not DeepVeil.hides(e, -5.0), "it can't be hidden in an ordinary moment")
	e.hp = e.max_hp * 0.45
	e._attack_timer = 0.0
	e._physics_process(DT)
	eq(e.phase, 2)
	while e.stage == Wickgulper.Stage.ROAR:
		e._physics_process(DT)
	e.use("prowl")
	var out := 0
	var n := 0
	while e.stage == Wickgulper.Stage.PROWL:
		e._physics_process(DT)
		n += 1
		out += int(l.light_at(e.global_position) < -0.4 and DeepVeil.hides(e, l.light_at(e.global_position)))
	check(out > n * 0.6, "hidden for %d of %d ticks" % [out, n])
	check(e._cur is WickMoves.Lunge and not e.hides_in_dark, "then it lunges, and shows itself")
	eq((e._cur as WickMoves.Lunge).legs, 2, "twice")
	_end()


func test_it_never_goes_through_rock() -> void:
	var hid := []
	for n in 24:
		var d := DeepDungeon.new()
		d.prepare(20, Enums.Mode.NORMAL, n * 613 + 5, false, DeepChart.COLOSSUS)
		_root().add_child(d)
		d.seg.beetle.place_at(d.seg.road.get_baked_length())
		var who := "seed %d (%s)" % [d.map.seed, d.map.sections[-1]]
		eq([d.stead.waves.size(), d.stead.logic.wave_count], [1, 1], who + ": it comes alone")
		var at: Vector3 = d.stead.position + d.stead.waves[0][0].at
		check(d.clearance(d.to_global(at)) > Tuning.WG_BODY, who + ": room where it comes up (%.1f m)" % d.clearance(d.to_global(at)))
		check(d.clearance(d.pouch.global_position) > 0.6, who + ": the pouch stands clear (%.1f m)" % d.clearance(d.pouch.global_position))
		var pc := _player(d.to_global(d.stead.position))
		var e := SliceContent.make_enemy("Wickgulper") as Wickgulper
		e.setup("Wickgulper", 60, Enums.Variant.NORMAL, n)
		d.add_child(e)
		e.set_physics_process(false)
		e.global_position = d.to_global(at)
		e.target = pc
		e._anchor()
		eq(e.deep, d, "it knows the cave")
		var worst := INF
		var went := 0.0
		for i in 12:
			pc.global_position = d.to_global(d.stead.position + Vector3.FORWARD.rotated(Vector3.UP, i * 2.4) * 5.0)
			e.phase = 1 + i % 2
			var was := e.global_position
			e.use("prowl" if i % 3 == 2 else "lunge")
			for k in 900:
				e._attack_timer = 99.0
				e._physics_process(DT)
				worst = minf(worst, d.clearance(e.global_position))
				if e.stage == Wickgulper.Stage.IDLE:
					break
			went += e.global_position.distance_to(was)
		e.phase = 1
		d.seg.stead_circle.power = 1.0
		e._advance_phase()
		for k in 120:      # the tweens don't run here
			d.drink(Tuning.WG_DRINK, 0.0)
			e._physics_process(DT)
			if e.stage != Wickgulper.Stage.ROAR:
				break
		near(d.seg.stead_circle.power, Tuning.WG_DRINK, 0.001)
		pc.global_position = d.to_global(d.stead.position + Vector3(2.0, 0, 2.0))
		e.use("prowl")
		var dark := 0
		while e.stage == Wickgulper.Stage.PROWL:
			e._physics_process(DT)
			dark += int(DeepVeil.hides(e, d.seg.light.light_at(e.global_position)))
		hid.append(dark / 180.0)
		check(worst > 0.9, who + ": %.1f m clear at the tightest" % worst)
		check(went / 12.0 > 2.0, who + ": it gets about (%.1f m a move)" % (went / 12.0))
		pc.free()
		d.free()
	hid.sort()
	check(hid[0] > 0.2 and hid[12] > 0.5, "in every cave there is dark for it to go to: %s" % [hid])
	_end()


# --- The caves --------------------------------------------------------------------------------------------

func test_every_tenth_row_below_the_gate_is_a_colossus() -> void:
	for s in 20:
		var c := DeepChart.make(472_000 + s, 45)
		for cave: Dictionary in c.values():
			eq(cave.kind == DeepChart.COLOSSUS, cave.depth in [20, 30, 40, 50, 60], "depth %d" % cave.depth)
	check(DeepChart.starts_here({"kind": DeepChart.LAMP}) and DeepChart.starts_here({"kind": DeepChart.COLOSSUS}) and not DeepChart.starts_here({"kind": DeepChart.DEN}), "you can set off from it")
	check(DeepChart.title(DeepChart.COLOSSUS) != "" and DeepChart.about(DeepChart.COLOSSUS) != "", "it has its words")


func test_the_beetle_starts_from_a_colossus_you_beat() -> void:
	var p := PlayerProgress.new()
	p.deep_seed = 4721
	var at := DeepChart.FIRST
	var chart := DeepChart.make(p.deep_seed, 24)
	p.deep_held.append(at)
	while chart[at].depth < 20:
		at = chart[at].links.filter(func(k: int) -> bool: return chart[k].depth == chart[at].depth + 1)[0]
		p.deep_held.append(at)
	p.deep_best = 20
	var next: int = chart[at].links.filter(func(k: int) -> bool: return chart[k].depth == 21)[0]
	eq(DeepChart.walk(p, next), 0, "no walk from its lampstead")


func test_the_pouch_gives_two_and_no_more_than_you_can_carry() -> void:
	var pc := _player(Vector3.ZERO)
	var pouch := DeepPouch.new()
	_root().add_child(pouch)
	DeepShop.equip(pc.progress)
	var inv := pc.progress.inventory
	pouch.interact(pc)
	eq(inv.disk_count(DeepShop.SEED), Tuning.WG_POUCH)
	check(inv.quick_slots.has(DeepShop.SEED), "in a quick slot, ready to throw")
	check(not pouch.enabled and pouch.left == 0, "empty")
	var full := DeepPouch.new()
	_root().add_child(full)
	inv.disk_counts[DeepShop.SEED] = DeepShop.carry(pc.progress, DeepShop.SEED) - 1
	full.interact(pc)
	eq(full.left, 1, "the other waits")
	check(full.enabled, "and can still be taken")
	_end()


func test_the_key_only_ever_climbs() -> void:
	var p := PlayerProgress.new()
	eq(DeepChart.overload(20), 9)
	eq(DeepChart.overload(30), 14)
	check(not FaultRun.give_key(p, 9), "none while Overload is shut")
	p.overload_open = true
	check(FaultRun.give_key(p, 9) and p.fault_key == 9, "tier 9")
	check(FaultRun.give_key(p, 14) and not FaultRun.give_key(p, 9) and p.fault_key == 14, "never down")
