extends TestCase
## Step 474 (GDD 20): the endless Deep's colossus. One cave of every tenth row holds it and nothing else on any chart moves; its lair is a square
## hall whichever way it lies; the Gulp goes for the light nearest you and chokes on it; the Fault Key on Nightmare.

const DT := 1.0 / 60.0

var _stage: Node3D


func _root() -> Node:
	if not is_instance_valid(_stage):
		_stage = Node3D.new()
		(Engine.get_main_loop() as SceneTree).root.add_child(_stage)
	return _stage


func _end() -> void:
	_stage.free()


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.set_physics_process(false)
	pc.global_position = at
	pc.max_hp = 1.0e7
	pc.hp = pc.max_hp
	return pc


func _lair() -> GulperLair:
	var l := GulperLair.new()
	l.light = DeepLight.new()
	l.add_child(l.light)
	_root().add_child(l)
	l.set_physics_process(false)
	return l


func _boss(pc: Node3D, l: GulperLair, at := Vector3.ZERO, mode := Enums.Mode.NORMAL) -> Wickgulper:
	var e := SliceContent.make_enemy("Wickgulper") as Wickgulper
	e.setup("Wickgulper", 40, Enums.Variant.NORMAL, 7, mode)
	_root().add_child(e)
	e.set_physics_process(false)
	e.global_position = at
	e.set_lair(l)
	e.target = pc
	e._last_at = at
	return e


## One move until it opens, or ends.
func _until_open(e: Wickgulper, which: String) -> void:
	e.use(which)
	for i in 600:
		if e.is_open() or e.stage == Wickgulper.Stage.IDLE:
			return
		e._physics_process(DT)
	check(false, "%s never ended" % which)


func _blow(damage: float) -> Dictionary:
	return {"damage": damage, "crit": false, "blocked": false}


func _seed(l: GulperLair, at: Vector3) -> DeepThrown:
	var t := DeepThrown.new()
	t.id = DeepShop.SEED
	t.light = l.light
	t.from = at + Vector3(0, 1, 0)
	t.to = at
	t.radius = 6.0
	t.burn = 25.0
	_root().add_child(t)
	t.set_physics_process(false)
	t._land()
	return t


# --- The chart ----------------------------------------------------------------------------------------------

func test_one_colossus_every_tenth_row_and_only_there() -> void:
	for s in 60:
		var c := DeepChart.make(474_000 + s, 63)
		for depth in range(1, 64):
			var row := c.values().filter(func(v: Dictionary) -> bool: return v.depth == depth)
			var n := row.filter(func(v: Dictionary) -> bool: return v.kind == DeepChart.COLOSSUS).size()
			eq(n, 1 if depth in [20, 30, 40, 50, 60] else 0, "chart %d, depth %d" % [s, depth])
			if depth % 3 == 0 and depth != DeepChart.LAST:
				eq(row.filter(func(v: Dictionary) -> bool: return v.kind == DeepChart.LAMP).size(), 1, "the great lamp stays at depth %d" % depth)
			if n == 1:
				check(row.size() >= 3, "and there is a way round it")
				var it: Dictionary = row.filter(func(v: Dictionary) -> bool: return v.kind == DeepChart.COLOSSUS)[0]
				if row.any(func(v: Dictionary) -> bool: return v.kind == DeepChart.ROAD):
					eq(it.was, DeepChart.ROAD, "an old road goes first")
	check(not DeepChart.title(DeepChart.COLOSSUS).is_empty() and not DeepChart.about(DeepChart.COLOSSUS).is_empty(), "it has its words")
	check(DeepChart.COLOSSUS in DeepChartView.LEGEND_BELOW and not DeepChart.COLOSSUS in DeepChartView.LEGEND, "in the legend once you can meet it")


## Everything a chart was before: its roads, and every cave but the one that changed.
func test_drawing_further_changes_nothing() -> void:
	DeepChart._drawn.erase(474_999)
	DeepChart._rows.erase(474_999)
	var a := var_to_str(DeepChart.make(474_999, 31).values().filter(func(v: Dictionary) -> bool: return v.depth <= 30))
	var b := var_to_str(DeepChart.make(474_999, 70).values().filter(func(v: Dictionary) -> bool: return v.depth <= 30))
	eq(a, b, "a row once drawn stays as it was")


# --- The cave -----------------------------------------------------------------------------------------------

func test_its_lair_is_a_square_hall_with_one_way_in() -> void:
	var turned := {}
	for n in 40:
		var depth: int = [20, 30, 40, 50][n % 4]
		var m := DeepMap.make(n * 911 + 3, depth, DeepChart.COLOSSUS)
		var plain := DeepMap.make(n * 911 + 3, depth)
		eq(m.sections.slice(0, -1), plain.sections.slice(0, -1), "the way there is the cave's own")
		eq(m.sections[-1], "lair")
		m.biome = DeepBiome.NAMES.keys()[n % 4]
		var s := DeepSegment.new()
		s.biome = m.biome
		s.prepare(m)
		var mid := s.place(m.lair)
		turned[m.stead.x < m.lair.x] = true
		for x: float in [-15.0, 0.0, 15.0]:
			for z: float in [-12.0, 0.0, 12.0]:
				check(s.rock.edge_distance(mid.x + x, mid.z + z) < -0.8, "seed %d: open floor at %s, %s of it" % [n, x, z])
		var ways := 0
		var row: String = m.rows[int(m.lair.y) + 3]
		for c in range(int(m.lair.x) - 3, int(m.lair.x) + 4):
			ways += int(row[c] != "#")
		eq(ways, 1, "one doorway, in the south")
		eq(row[int(m.lair.x)], ".", "in the middle of the wall, where the bars rise")
		for h: Dictionary in s.hazards:
			var off: Vector3 = (h.at - mid).abs()
			check(off.x > 17.5 or off.z > 15.0, "seed %d: no hazard of the cave's lies in it" % n)
		for p: Array in m.pieces:
			var off := (s.spot(p[1], p[2]) - mid).abs()
			check(p[0] == "lampstead" or off.x > 17.4 or off.z > 14.9, "seed %d: %s is not in the way" % [n, p[0]])
		s.free()
	eq(turned.size(), 2, "both ways round")


func test_no_other_cave_is_drawn_differently() -> void:
	for n in 20:
		for kind in [&"", DeepChart.HAZARD]:
			check(not DeepMap.make(n * 31 + 7, 20, kind).has("lair"), "only a colossus's cave has a lair")


# --- The lights --------------------------------------------------------------------------------------------

func test_it_wants_the_light_nearest_you() -> void:
	var l := _lair()
	eq(l.lit(), 4)
	var m := l.meal(Vector3(7, 0, 4), Vector3.ZERO)
	eq(m.cap, 3, "the cap you stand by")
	eq(l.meal(Vector3(7, 0, 4), Vector3(8.5, 0, 4)).cap, 1, "not one it already lies on: it needs a run at it")
	check(l.eat(m) and l.lit() == 3 and not l.eat(m), "eaten once")
	check(l.light.light_at(GulperLair.CAPS[3]) < 0.0 or l.caps[3].circle.power > 0.0, "and its circle closes")
	l.eat(l.meal(Vector3(-7, 0, 4), Vector3.ZERO))
	l.eat(l.meal(Vector3(-7, 0, -4), Vector3.ZERO))
	eq(l.lit(), 1)
	eq(l.meal(Vector3(7, 0, -4), Vector3.ZERO), {}, "it never takes the last")
	var s := _seed(l, Vector3(0, 0, -7))
	eq(l.meal(Vector3(7, 0, 4), Vector3.ZERO).seed, s, "a glowseed before anything, even with one cap left")
	for i in int((Tuning.WG_REGROW + 1.0) / DT):
		l.grow(DT)
	eq(l.lit(), 4, "they grow back")
	_end()


func test_the_gulp_chokes_it() -> void:
	var l := _lair()
	var pc := _player(Vector3(6, 0, 3))
	var e := _boss(pc, l, Vector3(0, 0, -8))
	_until_open(e, "gulp")
	check(e.is_open() and e.fed == 1 and e.open_text() == "CHOKING", "a light sticks in its throat")
	check(not l.caps[3].lit, "the one by you")
	near(e._cur.opening_left, Tuning.WG_CHOKE, 0.05)
	check(e.bar_state_text().begins_with("CHOKING"), e.bar_state_text())
	var hp := e.hp
	e.receive(_blow(100.0), pc)
	near(hp - e.hp, 100.0 * Tuning.WG_OPEN_MULT, 1.0, "half again as much while it chokes")
	eq(e.open_hits, 1)
	_end()


func test_a_glowseed_holds_it_longer_and_is_gone() -> void:
	var l := _lair()
	var pc := _player(Vector3(6, 0, 3))
	var e := _boss(pc, l, Vector3(0, 0, -8))
	var s := _seed(l, Vector3(-6, 0, 3))
	_until_open(e, "gulp")
	check(s.is_queued_for_deletion() and l.lit() == 4, "it took the seed, and no cap")
	near(e._cur.opening_left, Tuning.WG_CHOKE + Tuning.WG_SEED_MORE, 0.05)
	_end()


## The lane is drawn as far as it bites: standing clear of it is safe, standing by the light is not.
func test_leaving_the_light_is_the_answer() -> void:
	for stay in [true, false]:
		var l := _lair()
		var pc := _player(Vector3(8.0, 0, 4.5))
		var e := _boss(pc, l, Vector3(0, 0, -6))
		e.use("gulp")
		if not stay:
			pc.global_position = Vector3(1.0, 0, 8.0)
		var hp := pc.hp
		for i in 300:
			if e.is_open():
				break
			e._physics_process(DT)
		eq(pc.hp < hp, stay, "stood by the light: %s" % stay)
		_end()


func test_a_burnt_out_seed_only_makes_it_shake_its_head() -> void:
	var l := _lair()
	var pc := _player(Vector3(6, 0, 3))
	var e := _boss(pc, l, Vector3(0, 0, -8))
	var s := _seed(l, Vector3(-6, 0, 3))
	e.use("gulp")
	s.free()
	for i in 600:
		if e.is_open():
			break
		e._physics_process(DT)
	check(e.fed == 0 and e.open_text() == "NOTHING THERE", "nothing went down")
	near(e._cur.opening_left, Tuning.WG_SHAKE, 0.05)
	_end()


func test_with_one_light_left_it_comes_for_you() -> void:
	var l := _lair()
	for i in 3:
		l.eat({"cap": i, "seed": null, "at": Vector3.ZERO})
	var pc := _player(Vector3(6, 0, 3))
	var e := _boss(pc, l, Vector3(0, 0, -8))
	e.use("gulp")
	check(e._cur is WickMoves.Lunge, "the last light is yours")
	pc.global_position = Vector3(-12, 0, -8)
	for i in 600:
		if e.is_open():
			break
		e._physics_process(DT)
	check(e.open_text() == "JAWS STUCK" and e.stuck == 1, "and hangs in the wall if you were not there")
	_end()


## Wherever you are in it, there is a light to go to; and in the second phase too.
func test_there_is_always_a_light() -> void:
	var l := _lair()
	var share := 0
	var all := 0
	for x in range(-15, 16):
		for z in range(-12, 13):
			all += 1
			share += int(l.light.light_at(Vector3(x, 0, z)) > 0.0)
	check(float(share) / all > 0.5, "over half the floor is lit by the caps alone (%.2f)" % (float(share) / all))
	var pc := _player(Vector3(6, 0, 3))
	var e := _boss(pc, l, Vector3.ZERO)
	e.phase = 2
	for turn in 30:
		pc.global_position = Vector3(8.0 * sin(turn * 1.9), 0, 6.0 * cos(turn * 2.7))
		e._attack_timer = 99.0
		e.use("gulp")
		for i in 900:
			if e.stage == Wickgulper.Stage.IDLE:
				break
			e._physics_process(DT)
			l.grow(DT)
			if l.lit() < 1:
				check(false, "turn %d: every light is gone" % turn)
				break
	check(e.fed > 8, "it ate %d in 30 tries" % e.fed)
	_end()


# --- Phase, part, topple -------------------------------------------------------------------------------------

func test_its_false_lamps_hold_off_nothing() -> void:
	var l := _lair()
	var pc := _player(Vector3(0, 0, 8))
	var e := _boss(pc, l, Vector3(0, 0, -4))
	var lamps := l.light.lamps.size()
	e.use("lamps")
	eq((e._cur as PatternMove).shots.size(), Tuning.WG_FAKES[1])
	for i in 40:
		e._physics_process(DT)
	eq(l.light.lamps.size(), lamps, "no circle in the Hush")
	e.lure_broken = true
	eq((e._lamps() as PatternMove).shots.size(), Tuning.WG_FAKES_BROKEN, "one, with the lure gone")
	_end()


func test_a_false_lamp_goes_out_by_itself() -> void:
	var l := _lair()
	var e := _boss(_player(Vector3(0, 0, 8)), l)
	e._fling(Vector3(0, 0, 8), 0.5)
	e.free()
	var left := _root().get_children().filter(func(n: Node) -> bool: return n is Wickgulper.FalseLamp)
	eq(left.size(), 1, "in the air when the boss goes")
	for i in 40:
		if not left[0].is_queued_for_deletion():
			left[0]._process(DT)
	check(left[0].is_queued_for_deletion(), "and gone when its time is up")
	_end()


func test_the_lure_breaks_in_openings_only() -> void:
	var l := _lair()
	var pc := _player(Vector3(6, 0, 3))
	var e := _boss(pc, l, Vector3(0, 0, -8))
	e.receive(_blow(e.lure_max * 1.2), pc)
	check(not e.lure_broken, "not while it is on its guard")
	e.break_gauge = 0.0
	_until_open(e, "gulp")
	e.receive(_blow(e.lure_max), pc)
	check(e.lure_broken and not (e.model.extra_joints["Stalk"] as Node3D).visible, "it comes off")
	_end()


func test_dark_water_and_the_topple_that_ends_it() -> void:
	var l := _lair()
	var b := Glimmerwick.new()
	_root().add_child(b)
	b.set_physics_process(false)
	b.circle = l.light.add_lamp(b, 9.0)
	l.beetle = b
	var pc := _player(Vector3(6, 0, 3))
	var e := _boss(pc, l)
	e.pressure.phase_moves = 99
	e.hp = e.max_hp * 0.45
	e._next_move()
	check(e.phase == 2 and l.drunk, "it drinks the beetle's lamp")
	check(l.hazards.size() >= 4, "and the cave wakes (%d)" % l.hazards.size())
	e._enter(Wickgulper.Stage.IDLE, 0.0)
	e.pressure.since_topple = 99
	e.break_gauge = e.break_max
	e._physics_process(DT)
	check(e.stage == Wickgulper.Stage.TOPPLED and not l.drunk, "toppled, it coughs it up")
	e.hp = 1.0
	e._on_died()
	check(l.hazards.is_empty(), "down: the cave is quiet")
	_end()


func test_a_lamp_given_back_stays_lit() -> void:
	for how in ["cough", "reset"]:
		var l := _lair()
		var b := Glimmerwick.new()
		_root().add_child(b)
		b.set_physics_process(false)
		b.circle = l.light.add_lamp(b, 9.0)
		l.beetle = b
		l.drink(l)
		var going := l._lamp_fade
		going.custom_step(0.5)
		check(b.dim < 0.9, "it is going out")
		l.call(how)
		if l._lamp_fade != null:
			l._lamp_fade.custom_step(2.0)
		going.custom_step(2.0)      # the old fade, driven on to its end, does nothing
		near(b.dim, 1.0, 0.01, how)
		near(b.circle.power, 1.0, 0.01, how)
		_end()


func test_left_and_tried_again() -> void:
	var l := _lair()
	var pc := _player(Vector3(6, 0, 3))
	var e := _boss(pc, l)
	l.eat({"cap": 0, "seed": null, "at": Vector3.ZERO})
	l.drink(e)
	e.free()
	check(l.lit() == 4 and not l.drunk and l.hazards.is_empty(), "the lair is as it was")
	_end()


func test_it_is_in_every_list() -> void:
	eq(SliceContent.enemy_data("Wickgulper").boss, "mini_boss")
	eq(ModelLibrary.id_for("Wickgulper"), &"wickgulper")
	check(HardMove.DATA.has("Wickgulper"), "a Hard move")
	for k: String in Wickgulper.JAW:
		check(EnemyMoves.KEYS.has(k), "clip %s" % k)
	for s in ["wick_inhale", "wick_crawl", "wick_gulp", "wick_snap", "wick_roar"]:
		check(SfxSynth.SOUNDS.has(s), "sound %s" % s)


# --- The Fault Key -------------------------------------------------------------------------------------------

func test_its_key() -> void:
	for m: Enums.Mode in [Enums.Mode.NORMAL, Enums.Mode.HARD, Enums.Mode.VERY_HARD]:
		eq(FaultRun.colossus_key(40, m), 0, "none off Nightmare")
	eq(FaultRun.colossus_key(20, Enums.Mode.NIGHTMARE), DeepChart.overload(20))
	check(FaultRun.colossus_key(30, Enums.Mode.NIGHTMARE) > FaultRun.colossus_key(20, Enums.Mode.NIGHTMARE), "deeper is stronger")
	var p := PlayerProgress.new()
	check(not FaultRun.give_key(p, 9), "nothing before Faults are open")
	p.overload_open = true
	check(FaultRun.give_key(p, 9) and not FaultRun.give_key(p, 9) and p.fault_key == 9, "then it raises yours, once")
