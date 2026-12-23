extends TestCase
## Step 427 (PLAN-knellborn row K1; GDD 09 "Second floors"): the Sunken Belfry. Its map, its three puzzles (the Peal, the Tide Locks, the
## bell rope), the stair that leads to it, and what its boss pays.


func _floor(m: Enums.Mode = Enums.Mode.HARD) -> SunkenBelfry:
	var d := SunkenBelfry.new()
	d.mode = m
	d.entry_level = 60
	d.rng.seed = 4
	TestCase.tree.root.add_child(d)
	return d


func _reach(d: SunkenBelfry, from: Vector2i) -> Dictionary:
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


func _sees(d: SunkenBelfry, seen: Dictionary, at: Vector3) -> bool:
	return seen.has(d.layout.cell_of(at))


# --- The floor ----------------------------------------------------------------------------------------------

func test_the_map_and_its_pieces() -> void:
	var d := _floor()
	check(d.layout.rooms_are_rectangles(), "rooms are rectangles")
	eq(d.rooms.size(), 4, "three sealing rooms and the boss hall")
	eq(d.triggers.size(), 2, "two path ambushes")
	eq(d.chimes.size(), 3, "three chimes")
	eq(d.secret_walls.size(), 2, "two secrets")
	check(d.chests.size() >= 6, "a chest behind each puzzle and secret (%d)" % d.chests.size())
	for b in SunkenBelfry.BELLS:
		var off: Vector3 = b - SunkenBelfry.LISTEN
		check(absf(off.x) < 9.5 and off.z > -9.5 and off.z < 0.0, "a bell of the Peal is on the screen from the listening mark (%s)" % off)
	check(d.hazards.size() >= 10, "shock panels and geysers (%d)" % d.hazards.size())
	eq(d.boss_room.level_bonus, Tuning.KB_FLOOR_LEVELS + 3, "the boss stands over its floor")
	for r in [d.hall, d.peal_room, d.rope_room]:
		eq(r.level_bonus, Tuning.KB_FLOOR_LEVELS, "%s: over the floor above" % r.room_id)
	d.free()


func test_each_puzzle_guards_its_chime() -> void:
	var d := _floor()
	var start: Vector2i = d.layout.find("E")[0]
	var seen := _reach(d, start)
	for room in ["H", "P", "R"]:
		check(_sees(d, seen, d.layout.room_center(room)), "%s is open from the start" % room)
	for room in ["C", "D", "G", "U", "M", "N", "V"]:
		check(not _sees(d, seen, d.layout.room_center(room)), "%s is behind something" % room)
	d.peal_gate.open()
	seen = _reach(d, start)
	check(_sees(d, seen, d.layout.room_center("C")), "the Peal opens its chamber")
	check(not _sees(d, seen, d.layout.room_center("G")) and not _sees(d, seen, d.layout.room_center("D")), "and no other")
	d.rope_gate.open()
	seen = _reach(d, start)
	check(_sees(d, seen, d.layout.room_center("G")), "the grille opens the rope's chamber")
	check(not _sees(d, seen, d.layout.room_center("M")), "the boss's door is still shut")
	d.chimes[1].interact(null)
	seen = _reach(d, start)
	check(_sees(d, seen, d.layout.room_center("D")), "the tide chime opens the way back round the locks")
	d.chimes[0].interact(null)
	check(not d.boss_gate.is_open, "two chimes are not enough")
	d.chimes[2].interact(null)
	d.chimes[2].interact(null)
	eq(d.boss_gate.have, 3, "a chime counts once")
	check(_sees(d, _reach(d, start), d.layout.room_center("M")), "three chimes open the great door")
	d.free()


func test_dressing_keeps_off_what_you_use() -> void:
	var d := _floor()
	for h in d.hazards:
		check(d.layout.is_floor(d.layout.cell_of(h.position).x, d.layout.cell_of(h.position).y), "a hazard lies on the floor at %s" % h.position)
	for c in d.chimes + d.chests:
		var cell := d.layout.cell_of(c.position)
		check(d.layout.is_floor(cell.x, cell.y) or d.locks.over(c.global_position), "%s stands on the floor or an isle" % c)
	d.free()


# --- The Peal -----------------------------------------------------------------------------------------------

func _until(p: BellPeal, s: BellPeal.State) -> void:
	for i in 400:
		if p.state == s:
			return
		p.advance(0.05)


func test_the_peal_is_answered_note_for_note() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for k in 40:
		var ph := BellPeal.compose(rng)
		eq([ph[0].size(), ph[1].size(), ph[2].size()], BellPeal.LENGTHS, "3, 4 and 5 notes")
		for one in ph:
			for i in range(1, one.size()):
				check(one[i] != one[i - 1], "never the same bell twice running (a combo's second blow would count)")
	var d := _floor()
	var p := d.peal
	p._on_struck(0)
	eq(p.state, BellPeal.State.ASLEEP, "it sleeps until the room is won")
	p.wake()
	eq(p.state, BellPeal.State.PLAYING, "then it plays")
	p._on_struck(p.phrases[0][0])
	eq(p.heard, 0, "a strike while it plays counts for nothing")
	_until(p, BellPeal.State.LISTENING)
	p._on_struck(p.phrases[0][0])
	p._on_struck(p.phrases[0][0])
	eq([p.heard, p.wrong], [1, 0], "the same swing hitting twice is forgiven")
	var bad := range(4).filter(func(i): return i != p.phrases[0][1] and i != p.phrases[0][0])
	p._on_struck(bad[0])
	eq(p.wrong, 1, "a wrong bell is wrong")
	check(TestCase.tree.root.find_children("*", "LowRing", true, false).size() == 1, "and answers with a ring to jump")
	_until(p, BellPeal.State.LISTENING)
	eq([p.heard, p.stage], [0, 0], "the phrase starts over, not the puzzle")
	for ph in p.phrases:
		_until(p, BellPeal.State.LISTENING)
		for b in ph:
			p._on_struck(b)
	eq(p.state, BellPeal.State.SOLVED, "three phrases answered")
	check(d.peal_gate.is_open, "its gate opens")
	d.free()


# --- The Tide Locks ----------------------------------------------------------------------------------------

func test_the_locks_keep_to_the_jump_rules_and_need_the_wheels() -> void:
	var d := _floor()
	var l := d.locks
	eq(l.course.validate(), [], "every gap is a plain jump")
	for w in TideLocks.WHEELS:
		check(TideLocks.ISLES.has(w), "wheel on %s" % w)
	# Every (isle, tide) you can stand in, walking the ways the tide allows and turning where there is a wheel.
	var seen := {["start", true]: 0}
	var todo := [["start", true]]
	while not todo.is_empty():
		var s: Array = todo.pop_front()
		var next := []
		if s[0] in TideLocks.WHEELS:
			next.append([s[0], not s[1]])
		for w in TideLocks.WAYS:
			if w[2] == s[1] and s[0] in [w[0], w[1]]:
				next.append([w[1] if s[0] == w[0] else w[0], s[1]])
		for n in next:
			if not seen.has(n):
				seen[n] = seen[s] + (1 if n[0] == s[0] else 0)
				todo.append(n)
	check(seen.has(["far", false]), "the far side can be reached")
	check(seen.get(["far", false], 0) >= 3, "and not without turning the tide (%s turns)" % seen.get(["far", false]))
	check(seen.has(["chest", false]), "so can the chest")
	for s in seen:   # nowhere to be stuck: every state leads back to a wheel
		var ok: bool = s[0] in TideLocks.WHEELS
		var at := [s[0]]
		var been := {s[0]: true}
		while not at.is_empty() and not ok:
			var here: String = at.pop_back()
			for w in TideLocks.WAYS:
				if w[2] == s[1] and here in [w[0], w[1]]:
					var to: String = w[1] if here == w[0] else w[0]
					ok = ok or to in TideLocks.WHEELS
					if not been.has(to):
						been[to] = true
						at.append(to)
		check(ok, "from %s with the tide %s a wheel is in reach" % [s[0], "high" if s[1] else "low"])
	d.free()


func test_turning_the_tide_swaps_the_floats() -> void:
	var d := _floor()
	var l := d.locks
	var up := func(): return l.floats.map(func(f): return l.course.platforms[f[0]].raised)
	eq(up.call(), l.floats.map(func(f): return f[1]), "bronze stands at high tide")
	l.turn()
	eq(l.high, false, "the tide is out")
	l.turn()
	eq(l.high, false, "a wheel takes a moment to turn again")
	for i in 20:
		l._physics_process(0.1)
		for f in l.floats:
			l.course.platforms[f[0]]._physics_process(0.1)
	eq(l.floats.map(func(f): return f[2].visible), l.floats.map(func(f): return f[1]), "what is under leaves its mark on the water")
	l.open_all()
	l.turn()
	check(l.floats.all(func(f): return not f[2].visible), "with the chime rung every float stands for good")
	d.free()


# --- The rope ---------------------------------------------------------------------------------------------

func test_the_rope_counts_down_and_can_be_pulled_again() -> void:
	var d := _floor()
	check(not d.rope.enabled, "not before its room is won")
	d.rope_room.cleared.emit(d.rope_room)
	check(d.rope.enabled, "then it hangs ready")
	d.rope.interact(null)
	check(d.rope_gate.is_open and d.status_text() != "", "the grille lifts and the clock shows")
	for i in int(Tuning.KB_ROPE_TIME * 10) + 5:
		d.rope.advance(0.1)
	check(not d.rope_gate.is_open and d.status_text() == "", "too late: it falls shut")
	d.rope.interact(null)
	d.chimes[2].interact(null)
	for i in 300:
		d.rope.advance(0.1)
	check(d.rope_gate.is_open, "past it, it stays open")
	check(d.run_hazards.all(func(h): return not h.active), "and the way back is only a walk")
	d.free()


# --- The way down and the purse ---------------------------------------------------------------------------

func test_every_region_knows_its_lower_floor() -> void:
	var s := RegionDef.saltmere()
	check(s.lower != null and s.dungeon(UnderTrip.KEY) == s.lower, "the Spire has one")
	check(s.lower.dungeon_script == SunkenBelfry and s.lower.records_id == SunkenBelfry.ID, "the Sunken Belfry")
	check(Records.TIMES.has(s.lower.records_id), "its clears are ranked")
	check(not s.dungeons.has(s.lower), "and it is not one of the region's dungeons (doors, seals and Overload list those)")


func test_a_bell_shard_raises_the_held_weapon_type() -> void:
	var item := UnderTrip.shard(70)
	eq(item.type, "bell_shard", "its own type")
	var t := TechProgress.new()
	var one := 0.0
	for i in Tuning.KB_SHARD_HITS:
		one += t.add_hit(Enums.WeaponType.values()[0], false, 60, 70, false, Enums.Mode.HARD)
	check(one > 5.0 and one < 60.0, "worth a few minutes of blows (%.1f)" % one)
