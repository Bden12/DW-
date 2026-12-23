extends TestCase
## Step 438 (PLAN-knellborn row K3; GDD 09 "Second floors"): the Strike Floor. Its map, its three puzzles (the Test Circuit, the Proving
## Belts, the Hammer Line) and the stair that leads to it.

const WALK := 5.1      # m/s, a player at a walk


func _floor(m: Enums.Mode = Enums.Mode.HARD, s := 4) -> StrikeFloor:
	var d := StrikeFloor.new()
	d.mode = m
	d.entry_level = 74
	d.rng.seed = s
	TestCase.tree.root.add_child(d)
	return d


## As much of TestArena as a boss's death asks of UnderTrip.
class Scene:
	extends RefCounted
	var dungeon: DungeonBase
	var hud = null
	func current_def() -> RegionDef:
		return RegionDef.aetherworks()


func _reach(d: StrikeFloor, from: Vector2i) -> Dictionary:
	var seen := {from: true}
	var todo: Array[Vector2i] = [from]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for dv in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + dv
			if not seen.has(n) and d.layout.is_floor(n.x, n.y) and not d.is_blocked(n):
				seen[n] = true
				todo.append(n)
	return seen


func _player() -> PlayerController:
	var p := PlayerController.new()
	p.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	TestCase.tree.root.add_child(p)
	p.max_hp = 1000.0
	p.hp = 1000.0
	own(p)
	return p


# --- The floor ----------------------------------------------------------------------------------------------

func test_the_map_and_its_pieces() -> void:
	var d := _floor()
	check(d.layout.rooms_are_rectangles(), "rooms are rectangles")
	eq(d.rooms.size(), 4, "three sealing rooms and the boss hall")
	eq(d.triggers.size(), 2, "two path ambushes")
	eq(d.chimes.size(), 3, "three chimes")
	eq(d.secret_walls.size(), 2, "two secrets")
	check(d.chests.size() >= 6, "a chest behind each puzzle and secret (%d)" % d.chests.size())
	var kinds := {}
	for h in d.hazards:
		kinds[h.kind] = true
		check(d.layout.is_floor(d.layout.cell_of(h.position).x, d.layout.cell_of(h.position).y), "a hazard lies on the floor at %s" % h.position)
	eq(kinds.size(), 2, "gratings and vents")
	eq(d.lasers.size(), 2, "and laser gates")
	var foes := {}
	for r in d.rooms + d.triggers:
		for w in r.waves:
			for e in w:
				foes[e.kind] = true
	check(foes.size() >= 8, "at least seven kinds and the boss (%s)" % [foes.keys()])
	eq(d.boss_room.level_bonus, Tuning.KB_FLOOR_LEVELS + 3, "the boss stands over its floor")
	for r in [d.hall, d.circuit_room, d.belts_room]:
		eq(r.level_bonus, Tuning.KB_FLOOR_LEVELS, "%s: over the floor above" % r.room_id)
	for c in d.chimes + d.chests:
		check(d.layout.is_floor(d.layout.cell_of(c.position).x, d.layout.cell_of(c.position).y), "%s stands on the floor" % c)
	for wp in d.route():
		var cell := d.layout.cell_of(wp.at)
		check(d.layout.is_floor(cell.x, cell.y), "the bot's way stays on the floor at %s" % wp.at)
	d.free()


func test_each_puzzle_guards_its_chime() -> void:
	var d := _floor()
	var start: Vector2i = d.layout.find("E")[0]
	var sees := func(room: String) -> bool: return _reach(d, start).has(d.layout.cell_of(d.layout.room_center(room)))
	for room in ["H", "F", "P", "A", "S"]:
		check(sees.call(room), "%s is open from the start" % room)
	for room in ["C", "D", "U", "M", "N", "V"]:
		check(not sees.call(room), "%s is behind something" % room)
	d.circuit_gate.open()
	check(sees.call("C") and not sees.call("D"), "the circuit opens its chamber and no other")
	d.belts_gate.open()
	check(sees.call("D") and not sees.call("M"), "the light opens the second; the great door is still shut")
	check(d.is_blocked(d.layout.find("d")[0]), "the way round is barred from the hub's side")
	d.chimes[2].interact(null)
	check(d.back_gate.is_open and d.hammers.stopped, "the hammers' chime stills the line and opens the way round it")
	d.chimes[0].interact(null)
	check(not d.boss_gate.is_open, "two chimes are not enough")
	d.chimes[1].interact(null)
	check(sees.call("M"), "three chimes open the great door")
	d.free()


func test_a_live_puzzle_is_framed_whole() -> void:
	var d := _floor()
	eq(d.puzzle_frame(d.circuit.position), [], "asleep: the room's own camera")
	d.circuit.wake()
	d.belts.wake()
	eq(d.puzzle_frame(d.circuit.position + Vector3(0, 0, 3))[0], d.circuit.position)
	eq(d.puzzle_frame(d.belts.position)[0], d.belts.position)
	var last := INF
	for u in [5.0, 35.0, 60.0]:
		var f := d.puzzle_frame(d.hammers.position + HammerLine.at_u(u, 0))
		check(f[0].x < last and f[1].x <= 24.0, "a stretch at a time (%s)" % [f])
		last = f[0].x
	d.circuit.done = true
	eq(d.puzzle_frame(d.circuit.position), [], "solved: let go")
	d.hammers.stop()
	eq(d.puzzle_frame(d.hammers.position), [])
	d.free()


# --- The Test Circuit --------------------------------------------------------------------------------------

func test_every_board_can_be_solved_and_none_starts_so() -> void:
	var forks := 0
	for s in 60:
		var b := StrikeCircuit.compose(rng(s))
		eq(StrikeCircuit.flood(b).fed, [], "seed %d starts dark" % s)
		eq(b.shape.size(), 15)
		var moves := 0
		for cell in b.answer:
			moves += posmod(b.answer[cell] - b.turn[cell], 4)
			b.turn[cell] = b.answer[cell]
			forks += maxi(StrikeCircuit.ARMS[b.shape[cell]].size() - 2, 0)
		eq(StrikeCircuit.flood(b).fed.size(), 3, "seed %d is fed by its answer" % s)
		check(moves >= 4, "seed %d takes some turning (%d)" % [s, moves])
	eq(forks, 120, "one line forks into three")


func _circuit(s := 7) -> StrikeCircuit:
	var c := StrikeCircuit.new()
	c.board = StrikeCircuit.compose(rng(s))
	TestCase.tree.root.add_child(c)
	c.set_physics_process(false)
	return c


func test_the_circuit_sleeps_then_answers_every_turn() -> void:
	var c := _circuit()
	check(c.plates.values().all(func(p): return not p.enabled), "asleep until the room is won")
	c.wake()
	var rang := [false]
	c.solved.connect(func(): rang[0] = true)
	for cell in c.board.answer:
		while not c.done and c.plates[cell].turned != c.board.answer[cell]:
			c.plates[cell].interact(null)
			eq(c.board.turn[cell], c.plates[cell].turned)
			for q in c.plates:
				eq(c.plates[q].powered, c.state.live.has(q), "a plate shows its current")
	check(rang[0] and c.done, "solved")
	c.free()


func test_a_loose_end_warns_then_bites_and_the_board_is_kept() -> void:
	var c := _circuit()
	c.wake()
	while c.state.loose.is_empty():
		c.plates[StrikeCircuit.SOURCE[0]].interact(null)
	var p := _player()
	p.position = StrikeCircuit.end_point(c.state.loose[0][0], c.state.loose[0][1])
	var turn: Dictionary = c.board.turn.duplicate()
	c.advance(StrikeCircuit.ARC_EVERY, [p])
	eq(p.hp, 1000.0, "a warning first")
	check(c._due.size() <= StrikeCircuit.ARC_MAX, "never more than %d at once" % StrikeCircuit.ARC_MAX)
	c.advance(StrikeCircuit.ARC_WARN + 0.01, [p])
	check(p.hp < 1000.0 and p.hp > 800.0, "it bites (%.0f)" % p.hp)
	eq(c.board.turn, turn, "nothing is lost: try again")
	var hp := p.hp
	p.position = StrikeCircuit.point(StrikeCircuit.SOURCE[0]) + Vector3(0, 0, 0)
	c.advance(StrikeCircuit.ARC_EVERY, [p])
	c.advance(StrikeCircuit.ARC_WARN + 0.01, [p])
	eq(p.hp, hp, "a plate's middle is always safe")
	c.free()


# --- The Proving Belts -------------------------------------------------------------------------------------

func test_every_beam_can_reach_the_eye_and_none_does_at_first() -> void:
	for s in 60:
		var b := ProvingBelts.compose(rng(s))
		var at := []
		for i in 3:
			check(b.stop[i] >= 0 and b.stop[i] < b.belts[i].stations, "seed %d: a real station" % s)
			at.append(b.belts[i].from + b.belts[i].dir * b.stop[i] * ProvingBelts.STEP)
			check(b.facing[i] != b.face[i], "seed %d: prism %d has to be turned" % [s, i])
		var r := PrismRelay.trace(b.emitter, 1, at, b.face, b.target)
		check(r.hit and r.bends == 3, "seed %d: the answer reaches the eye over all three" % s)
		check(not PrismRelay.trace(b.emitter, 1, [], [], b.target).hit, "seed %d: never straight" % s)


func _belts(s := 3) -> ProvingBelts:
	var b := ProvingBelts.new()
	b.board = ProvingBelts.compose(rng(s))
	TestCase.tree.root.add_child(b)
	b.set_physics_process(false)
	return b


func _brake_at(b: ProvingBelts, i: int, station: int) -> void:
	for k in 4000:
		if not b.braking[i] and b.next_station(i) == station:
			b.brake(i)
		b.advance(1.0 / 60.0, [])
		if b.held(i):
			return


func test_brakes_hold_a_prism_at_a_mark_and_let_it_go() -> void:
	var b := _belts()
	b.brake(0)
	check(not b.braking[0], "asleep")
	b.wake()
	b.advance(0.1, [])
	b.brake(0)
	var goal := b.next_station(0)
	for k in 90:
		b.advance(1.0 / 60.0, [])
	check(b.held(0) and b.station(0) == goal, "it runs on to the mark that was lit")
	var at := b.along[0]
	b.advance(0.5, [])
	eq(b.along[0], at, "and stays")
	b.brake(0)
	for k in 30:
		b.advance(1.0 / 60.0, [])
	check(absf(b.along[0] - at) > 0.5, "let go, it rides again: a wrong mark costs nothing")
	b.free()


func test_the_light_led_to_the_eye_opens() -> void:
	var b := _belts()
	b.wake()
	_brake_at(b, 0, (b.board.stop[0] + 2) % 5)   # a wrong mark first
	check(not b.trace().hit, "a wrong mark: no light")
	b.brake(0)
	for i in 3:
		_brake_at(b, i, b.board.stop[i])
		eq(b.station(i), b.board.stop[i])
		while b.facing[i] != b.board.face[i]:
			b.prisms[i].strike()
	check(b.trace().hit, "the light is on the eye")
	check(not b.done, "not at once")
	for k in 120:
		b.advance(1.0 / 60.0, [])
	check(b.done, "held there, it opens")
	b.free()


func test_the_beam_warns_burns_and_can_be_jumped() -> void:
	var b := _belts()
	b.wake()
	for i in 3:
		_brake_at(b, i, 0 if i != 0 else (b.board.stop[0] + 1) % 5)
	b.beams.clear()
	var p := _player()
	p.position = b.board.emitter + Vector3(3, 0, 0)
	b.advance(0.05, [p])
	eq(p.hp, 1000.0, "a red line first")
	for k in 60:
		b.advance(1.0 / 60.0, [p])
	var hp := p.hp
	check(hp < 1000.0 and hp > 800.0, "then it burns (%.0f)" % hp)
	p.position.y = 0.9
	b._hit_cd.clear()
	b.advance(0.05, [p])
	eq(p.hp, hp, "over it: unhurt")
	b.free()


# --- The Hammer Line ---------------------------------------------------------------------------------------

func _line() -> HammerLine:
	var h := HammerLine.new()
	TestCase.tree.root.add_child(h)
	h.set_physics_process(false)
	return h


## Someone who looks before they step: on a plate they wait until the next hammer leaves time to pass under it. Stepping costs one tick at a time.
func test_a_walker_can_pass_every_hammer_unhurt() -> void:
	for lane in 2:
		for start in 5:
			var h := _line()
			h.clock = start * 0.37
			var p := _player()
			var u := 0.0
			var t := 0.0
			while u < HammerLine.LENGTH and t < 90.0:
				var next := INF
				for pr in h.presses:
					if pr.lane == lane and pr.u + HammerLine.BED.x * 0.5 > u:
						next = minf(next, pr.u)
				var edge: float = next - HammerLine.BED.x * 0.5 - 0.3
				if u < edge or next == INF or u > edge + 0.09 or h.clear_for(next, lane, h.clock, (HammerLine.BED.x + 0.6) / WALK + 0.05):
					u += WALK / 60.0
				p.position = HammerLine.at_u(u, lane)
				h.advance(1.0 / 60.0, [p])
				t += 1.0 / 60.0
			eq(p.hp, 1000.0, "lane %d, start %d: unhurt" % [lane, start])
			check(t < 45.0, "lane %d, start %d: in %.0f s" % [lane, start, t])
			h.free()


func test_a_hammer_warns_strikes_and_throws_you_back() -> void:
	var h := _line()
	var p := _player()
	var pr: Dictionary = h.presses[2]
	p.position = HammerLine.at_u(pr.u, pr.lane)
	h.clock = fposmod(pr.at - 0.5, pr.period)
	h._pose(h.clock)
	check(pr.bed.emission_energy_multiplier > 0.1, "its bed is red before it falls")
	h.advance(0.4, [p])
	eq(p.hp, 1000.0)
	h.advance(0.2, [p])
	check(p.hp < 900.0 and p.hp > 700.0, "a heavy blow (%.0f)" % p.hp)
	check(p.pending_launch() > 0.0 and p._throw.x > 0.0, "thrown back, towards the way in")
	for pr2 in h.presses:
		var back := HammerLine.back_of(pr2.u)
		check(not h.presses.any(func(o): return HammerLine.under(HammerLine.at_u(back, o.lane), o.u, o.lane)), "and lands on a safe plate (%s)" % back)
	h.stop()
	var hp := p.hp
	h.advance(5.0, [p])
	eq(p.hp, hp, "stopped for good")
	h.free()


func test_the_floor_is_lit_by_its_own_kit() -> void:
	var d := _floor(Enums.Mode.VERY_HARD, 9)
	eq(d.surface_at(d.layout.room_center("H")), "metal")
	var props: StrikeDressing = d.find_child("StrikeProps", false, false)
	for kind in ["anvil", "coils", "bell", "transformer", "cart", "gauges", "lamp", "stock"]:
		check(props.counts.get(kind, 0) > 0, "%s somewhere (%s)" % [kind, props.counts])
	for p in props.points:
		check(not (d.chests + d.chimes).any(func(c): return c.position.distance_to(p) < 1.5), "no prop on a chest or a chime")
	d.free()
