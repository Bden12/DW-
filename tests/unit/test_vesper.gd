extends TestCase
## Step 445 (PLAN-knellborn row K4; GDD 18): Vesper, the Folded Bell: everything it rings sounds again in the same place, the lights that go out, the
## comets on the chart's circles, all twelve echoes between the four Knellborn, and The Whole Bell for beating them all.

const FAR := Vector3(-1150, 0, 1150)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	pc.max_hp = 1.0e7
	pc.hp = 1.0e7
	return pc


func _boss(target: Combatant, kind := "Vesper") -> Knellborn:
	var e: Knellborn = SliceContent.make_enemy(kind)
	e.setup(kind, 88, Enums.Variant.NORMAL, 7, Enums.Mode.HARD)
	_root().add_child(e)
	e.global_position = Vector3.ZERO
	e.target = target
	e._physics_process(0.0)
	e._retarget = 1000.0
	return e


func _free(list: Array) -> void:
	for n in list:
		if n is Knellborn:
			n.clear_arena()
		n.free()
	for n in _root().get_children():
		if n is AttackTelegraph or n is WaveRing or n is FloorHazard or n is GPUParticles3D or n is Label3D or n is MeshInstance3D or n.get_class() == "Node3D":
			n.free()


func _run(e: Enemy, done: Callable, seconds := 40.0, dt := 0.05) -> bool:
	var t := 0.0
	while t < seconds:
		if done.call():
			return true
		e._physics_process(dt)
		t += dt
	return done.call()


# --- Resound: the signature ------------------------------------------------------------------------------------------

func test_the_first_pass_follows_you_and_the_second_keeps_its_places() -> void:
	for ph in [1, 3]:
		var p := _player(Vector3(0, 0, 9))
		var e := _boss(p) as Vesper
		e.phase = ph
		eq(e.passes(), 2 if ph == 1 else 3)
		check(e.use("resound"), "starts")
		var m := e._cur as PatternMove
		eq(m.id, "resound", "a move of its own: 'echo' is the base's word for a borrowed one")
		eq(m.shots.size(), Vesper.MARKS * e.passes())
		var clock := [0.0]
		_run(e, func():
			clock[0] += 0.05
			p.global_position = Vector3(8.0 * cos(clock[0]), 0, 8.0 * sin(clock[0]))
			return e.is_open(), 16.0)
		for i in Vesper.MARKS:
			for k in range(1, e.passes()):
				var s: Dictionary = m.shots[i + k * Vesper.MARKS]
				check(s.pos.distance_to(m.shots[i].pos) < 0.01, "phase %d: mark %d sounds where it did" % [ph, i])
				check(s.r > m.shots[i + (k - 1) * Vesper.MARKS].r, "wider")
				check(s.at > m.shots[i].at + 1.5, "well after (%.1f s)" % (s.at - m.shots[i].at))
			if i > 0:
				check(m.shots[i].pos.distance_to(m.shots[i - 1].pos) > 2.0, "each where you were by then")
		for s in m.shots:
			check(s.tell >= 0.9, "every blast, first or last, has its own full warning")
			check(absf(s.pos.x) <= 14.5 and absf(s.pos.z) <= 14.5, "inside: %s" % s.pos)
		eq(e.bar_state_text(), "VOICE SPENT  ·  STRIKE NOW")
		_free([p, e])


## Walk on in one direction along a circle and nothing of it lands: the marks that sound again are behind you.
func test_walking_on_is_always_an_answer() -> void:
	for ph in [1, 3]:
		for way in [1.0, -1.0]:
			var p := _player(Vector3(0, 0, 9))
			var e := _boss(p) as Vesper
			e.phase = ph
			e.use("resound")
			var m := e._cur as PatternMove
			var a := [PI * 0.5]
			var hits := [0]
			_run(e, func():
				# 5.1 m/s round a circle of 9 m, standing still while the way on is about to ring
				var next: float = a[0] + way * 5.1 / 9.0 * 0.05
				var at := Vector3(9.0 * cos(next), 0, 9.0 * sin(next))
				var waits := m.shots.any(func(s): return s.get("lit", false) and not s.get("done", false) and s.pos.distance_to(at) < s.r + 0.6 \
					and s.pos.distance_to(p.global_position) > s.r + 0.6)
				if not waits:
					a[0] = next
					p.global_position = at
				if m.hits(p.global_position):
					hits[0] += 1
				return e.is_open(), 16.0)
			check(hits[0] <= 1, "phase %d, way %.0f: at most one of %d catches a walker (%d)" % [ph, way, m.shots.size(), hits[0]])
			_free([p, e])


func test_the_wing_cut_comes_back_through_the_same_cone() -> void:
	var p := _player(Vector3(0, 0, 4))
	var e := _boss(p) as Vesper
	e.use("cut")
	var m := e._cur as PatternMove
	eq(m.id, "cut")
	_run(e, func():
		if m._t > 1.0:
			p.global_position = Vector3(-6, 0, -6)
		return e.is_open(), 8.0)
	check(m.shots[1].dir.distance_to(m.shots[0].dir) < 0.01 and m.shots[1].pos.distance_to(m.shots[0].pos) < 0.01, "though you have gone")
	eq(e.bar_state_text(), "WINGS SPENT  ·  STRIKE NOW")
	_free([p, e])


func test_stars_and_wells_ring_twice_and_bring_no_element() -> void:
	var p := _player(Vector3(5, 0, 5))
	var e := _boss(p) as Vesper
	for which in ["starfall", "well"]:
		check(e.use(which), which)
		var lent := e.moves.running.filter(func(r): return r is StarfallMove or r is GravityWell)
		eq(lent.size(), 1, "%s: the first pass is the kit's own" % which)
		eq(lent[0].element, Enums.Element.NEUTRAL)
		var m := e._cur as PatternMove
		check(m.shots.size() >= 1, "%s: and it sounds again" % which)
		_run(e, func(): return e.stage == Knellborn.Stage.IDLE, 20.0)
		for i in m.shots.size():
			var at: Vector3 = lent[0].points[i % lent[0].points.size()] if lent[0] is StarfallMove else lent[0].centre
			check(m.shots[i].pos.distance_to(Vector3(at.x, 0, at.z)) < 0.05, "%s: in the same place" % which)
	_free([p, e])


# --- The arena --------------------------------------------------------------------------------------------------------

func test_the_lights_go_out_in_phase_two_and_come_back() -> void:
	var p := _player(FAR)
	var e := _boss(p) as Vesper
	check(e.is_in_group(&"darkens"), "the scene reads it")
	_run(e, func(): return false, 2.0)
	eq(e.dark, 0.0, "lit at first")
	e.phase = 2
	e._phase_began()
	_run(e, func(): return false, 2.0)
	eq(e.dark, 1.0)
	e.clear_arena()
	eq(e.dark, 0.0, "back on when it is over, however it ends")
	eq(e.comets.size(), 0)
	_free([p, e])


func test_comets_keep_to_their_circles_and_come_to_her_while_she_is_open() -> void:
	var p := _player(FAR)
	var e := _boss(p) as Vesper
	e._attack_timer = 1000.0
	eq(e.comets.size(), 1, "one from the start")
	e.phase = 2
	e._phase_began()
	eq(e.comets.size(), 2)
	e.phase = 3
	e._phase_began()
	eq(e.comets.size(), 4, "the outer circle's too")
	e._phase_began()
	eq(e.comets.size(), 4, "sent once")
	_run(e, func(): return false, 3.0)
	for c in e.comets:
		near(Vector2(c.node.position.x, c.node.position.z).length(), Vesper.COMET_RINGS[c.ring], 0.05)
	var c: Dictionary = e.comets[0]
	p.max_hp = 1000.0
	p.hp = 1000.0
	p.global_position = c.node.position + Vector3(0, 1.0, 0)
	e._tick_comets(0.0)
	eq(p.hp, 1000.0, "jumped")
	e.global_position = Vector3(5, 0, 2)
	p.global_position = Vector3(5, 0, 2 + Vesper.ROUND_R)
	e._topple()
	_run(e, func(): return false, Vesper.COMET_WAKE - 0.1)
	eq(p.hp, 1000.0, "coming in, they can't hurt")
	_run(e, func(): return false, 0.3)
	for q in e.comets:
		var from := Vector3(5, 0, 2) if q.ring == 0 else Vector3.ZERO
		near(e.comet_at(q).distance_to(from), Vesper.ROUND_R if q.ring == 0 else Vesper.COMET_RINGS[1], 0.05, "the silver circle's round her, the outer's on the chart")
		check(q.node.visible == (q.ring == 1), "drawn once")
	var b: float = e.comets[0].b
	_run(e, func(): return false, 0.5)
	near((e.comets[0].b - b) * Vesper.ROUND_R, Vesper.COMET_SPEED[0] * 0.25, 0.15, "half pace while she is down")
	check(_run(e, func(): return p.hp < 1000.0, 3.0), "stand still and one reaches you")
	p.max_hp = 1.0e7
	p.hp = 1.0e7
	check(_run(e, func(): return not e.is_open(), 6.0), "up again")
	_run(e, func(): return false, Vesper.COMET_WAKE + 0.2)
	for q in e.comets:
		near(e.comet_at(q).length(), Vesper.COMET_RINGS[q.ring], 0.05, "back on the chart")
	_free([p, e])


## Her shortest long opening: stand still and a comet comes by once; walk on round her, or jump, and none does.
func test_walking_round_her_keeps_you_clear_of_the_comets() -> void:
	for walks in [false, true]:
		var p := _player(Vector3(0, 0, Vesper.ROUND_R))
		var e := _boss(p) as Vesper
		e._attack_timer = 1000.0
		e.phase = 2
		e._phase_began()
		_run(e, func(): return false, 2.0)
		var m := PatternMove.new("test")
		m.opening = Vesper.CUT_SPENT
		e.moves.start(m, e, p, 1.0, true)
		e._cur = m
		e._enter(Knellborn.Stage.MOVE, 0.0)
		check(_run(e, func(): return e.is_open(), 2.0), "open")
		p.hp = p.max_hp
		var a := [atan2(p.global_position.x, -p.global_position.z)]
		_run(e, func():
			if walks:
				a[0] += 4.6 / Vesper.ROUND_R * 0.05
				p.global_position = ThreeRings.at(Vesper.ROUND_R, a[0])
			return not e.is_open(), 4.0)
		check((p.hp < p.max_hp) != walks, "walking on" if walks else "standing still")
		_free([p, e])


func test_every_move_of_every_phase_runs_to_its_end() -> void:
	var p := _player(Vector3(5, 0, 3))
	var e := _boss(p)
	for ph in [1, 2, 3]:
		e.phase = ph
		e._phase_began()
		for which in ["cut", "resound", "starfall", "well", "orbit"]:
			check(e.use(which), which)
			check(_run(e, func(): return e.stage == Knellborn.Stage.IDLE, 24.0), "%s in phase %d ends" % [which, ph])
	p.global_position = Vector3(14, 0, 14)
	e.global_position = Vector3(-10, 0, -10)
	e.use("cut")
	eq(e._cur.id, "well", "out of its wings' reach it draws you in")
	_run(e, func(): return e.stage == Knellborn.Stage.IDLE, 20.0)
	e._begin_knell()
	check(_run(e, func(): return e.moves.running.any(func(r): return r.id == "tollmark"), 6.0), "a mark between the tolls")
	_free([p, e])


# --- The four together ---------------------------------------------------------------------------------------------------

func test_all_twelve_echoes_are_real() -> void:
	var p := _player(Vector3(5, 0, 0))
	var sig := {"Tolmarrow": "bell_roll", "Bellwether": "drive", "Klaxon": "hammerfall", "Vesper": "resound"}
	eq(sig.keys().size(), Knellborn.KINDS.size())
	for who in sig:
		for from in sig:
			if who == from or (who != "Vesper" and from != "Vesper"):   # the other six: test_klaxon
				continue
			var e := _boss(p, who)
			e.phase = 2
			e.echoes = [from]
			check(e.use("echo"), "%s borrows from %s" % [who, from])
			var m := e._cur
			eq(m.id, sig[from])
			for beat in ["tell", "strike", "recover"]:
				var clip := e.clip(m.id, beat)
				check(CreatureModel.keys_of(clip).size() > 0, "%s has a pose for the %s of %s" % [who, beat, m.id])
			check(e.clip(m.id, "strike") != "", "and a strike of its own")
			check(_run(e, func(): return e.is_open(), 16.0), "%s: %s ends open" % [who, m.id])
			check(e.open_text(m) != "", "and says why")
			check(_run(e, func(): return e.stage == Knellborn.Stage.IDLE, 14.0), "and is over")
			_free([e])
	_free([p])


func test_the_whole_bell_comes_with_the_fourth_in_any_order_and_once() -> void:
	var orders := [["Tolmarrow", "Bellwether", "Klaxon", "Vesper"], ["Vesper", "Klaxon", "Bellwether", "Tolmarrow"], ["Klaxon", "Vesper", "Tolmarrow", "Bellwether"]]
	var bell: RelicDef = SliceContent.relics().filter(func(r): return r.id == &"whole_bell")[0]
	eq(bell.boss, &"", "in no boss's pool")
	eq(bell.slot, 2, "a trigger relic: any weapon")
	for order in orders:
		var a := Scene.new()
		for i in 4:
			check(not bell.owned_by(a.progress), "not before the fourth (%d)" % i)
			var k := SliceContent.make_enemy(order[i]) as Knellborn
			k.setup(order[i], 80, Enums.Variant.NORMAL, 7, Enums.Mode.HARD)
			k.reward_mult = 0.0
			UnderTrip._pay(a, k, [], Vector3.ZERO)
			k.free()
		check(bell.owned_by(a.progress), "%s: yours" % [order])
		eq(int(a.progress.kills[UnderTrip.WHOLE]), 1)
		check(not UnderTrip.whole(a.progress), "a fifth kill says nothing more")
		var back := SaveService.from_dict(SaveService.to_dict(a.progress))
		check(bell.owned_by(back), "and still yours after a load")
	check(bell.unlock_text().contains("Knellborn"), "locked, it says how: %s" % bell.unlock_text())
	eq(BossUniques.of_boss(&"whole_bell"), [], "nothing rolls it")


class Scene:
	extends RefCounted
	var progress := PlayerProgress.new()
	var dungeon: DungeonBase = null
	var rng := RandomNumberGenerator.new()
	var hud = null


func test_it_is_registered_everywhere_a_boss_must_be() -> void:
	var made := SliceContent.make_enemy("Vesper")
	check(made is Vesper, "its own class")
	for pair in [["cut", "tell"], ["cut", "strike"], ["cut", "recover"], ["resound", "tell"], ["resound", "strike"], ["resound", "recover"],
			["starfall", "tell"], ["starfall", "recover"], ["well", "tell"], ["orbit", "tell"], ["", "ready"], ["", "roar"], ["", "knell"], ["", "toll"], ["", "topple"], ["", "up"]]:
		check(CreatureModel.keys_of(made.clip(pair[0], pair[1])).size() > 0, "a clip for %s" % [pair])
	made.free()
	eq(BossUniques.of_boss(&"vesper").size(), 2)
	check(BlightSeeds.POOLS.has(&"vesper"), "seeds")
	check(HardMove.DATA.has("Vesper"), "a Hard move")
	check(UnderTrip.PHASE_LINES.has("Vesper"), "words as its phases turn")
	check(CompendiumText.BOSS_TEXT.has("Vesper"), "its page")
	eq(Knellborn.echoes_for("Vesper", {&"tolmarrow": 1, &"bellwether": 1, &"klaxon": 1}).size(), 3, "it can ring with all three")
