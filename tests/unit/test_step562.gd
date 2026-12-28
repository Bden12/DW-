extends TestCase
## Step 562: attack timing (GDD 17 H). Every regular enemy's attack books the moment it lands; two enemies' contacts on one player
## are a parry apart or together, red circles keep to the special budget, and enemies you can see go first.

const FAR := Vector3(-1500, 0, 1500)
const DT := 1.0 / 60.0


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _enemy(kind: String, at: Vector3, target: Combatant, mode: int = Enums.Mode.NORMAL) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 5, Enums.Variant.NORMAL, 13, mode)
	_root().add_child(e)
	e.global_position = at
	e.target = target
	e.aggro_range = 0.0
	return e


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.free()
	for n in _root().get_children():
		if n is AttackTelegraph or n is FieldEffect:
			n.free()
	GroupTactics.clear_bookings()


func _telegraphs() -> Array:
	return _root().get_children().filter(func(n): return n is AttackTelegraph)


func test_the_gap_is_the_owners() -> void:
	eq(Tuning.CONTACT_GAP.size(), Enums.Mode.size(), "one for every mode")
	eq(Tuning.CONTACT_GAP, [0.85, 0.80, 0.75, 0.70])
	check(Tuning.CONTACT_GAP.min() > Tuning.PARRY_COOLDOWN, "a parry that caught nothing is ready again before the next contact")


func test_the_schedule() -> void:
	var pc := _player(FAR)
	var a := Object.new()
	var b := Object.new()
	var c := Object.new()
	for m in Enums.Mode.size():
		GroupTactics.clear_bookings()
		var gap := GroupTactics.gap(m)
		eq(GroupTactics.book(pc, [GroupTactics.part(a, 0.5)], m), 0.0, "the first keeps its time")
		near(GroupTactics.book(pc, [GroupTactics.part(b, 0.5 + gap - 0.3)], m), 0.3 + Tuning.CONTACT_SLACK, 0.001, "the next holds its tell until it is clear")
		eq(GroupTactics.book(pc, [GroupTactics.part(c, 0.5)], m), -1.0, "one that would have to hold longer than BEAT_MAX_HOLD doesn't start")
		eq(GroupTactics.booked_by(pc, c).size(), 0, "and books nothing")
	# A string or a trail holds the floor from its first contact to its last.
	GroupTactics.clear_bookings()
	GroupTactics.book(pc, [{"who": a, "hits": [[0.5, 1.4]]}], 0)
	eq(GroupTactics.book(pc, [GroupTactics.part(b, 1.0)], 0), -1.0, "nobody lands in the middle of a string")
	check(GroupTactics.book(pc, [GroupTactics.part(b, 1.4 + 0.85 + Tuning.CONTACT_SLACK)], 0) == 0.0, "after it, a gap later")
	# A designed pair lands as one, and moves as one.
	GroupTactics.clear_bookings()
	GroupTactics.book(pc, [GroupTactics.part(c, 0.4)], 0)
	near(GroupTactics.book(pc, [GroupTactics.part(a, 1.0), GroupTactics.part(b, 1.0)], 0), 0.25 + Tuning.CONTACT_SLACK, 0.001, "the pair is held together")
	eq(GroupTactics.booked_by(pc, a)[0].hits, GroupTactics.booked_by(pc, b)[0].hits, "one parry answers both")
	GroupTactics.release(a)
	eq(GroupTactics.booked_by(pc, a).size(), 0, "a stunned one's time is free again")
	for x in [a, b, c]:
		x.free()
	_free([pc])


func test_circles_keep_to_the_budget_and_apart() -> void:
	var pc := _player(FAR)
	var who: Array = [Object.new(), Object.new(), Object.new()]
	eq(GroupTactics.book(pc, [GroupTactics.part(who[0], 1.0, 1.0, FAR)], 0), 0.0)
	eq(GroupTactics.book(pc, [GroupTactics.part(who[1], 2.0, 2.0, FAR + Vector3(2.5, 0, 0))], 0), -1.0, "not on top of another's live circle")
	check(GroupTactics.crowded(pc, who[1], FAR + Vector3(2.5, 0, 0), 1.0) and not GroupTactics.crowded(pc, who[1], FAR + Vector3(3.5, 0, 0), 1.0),
		"3 m is clear")
	eq(GroupTactics.book(pc, [GroupTactics.part(who[1], 2.0, 2.0, FAR + Vector3(3.5, 0, 0))], 0), 0.0)
	eq(GroupTactics.book(pc, [GroupTactics.part(who[2], 3.0, 3.0, FAR + Vector3(9, 0, 0))], 0), -1.0, "a third shape is over the special budget")
	eq(GroupTactics.book(pc, [GroupTactics.part(who[2], 3.0)], 0), 0.0, "a plain blow has no shape to count")
	for x in who:
		x.free()
	_free([pc])


func test_a_special_that_does_not_fit_waits_and_keeps_its_turn() -> void:
	var pc := _player(FAR)
	var a := _enemy("Rustcarapace", FAR + Vector3(0, 0, 2), pc)
	var m := _enemy("Mirebulb", FAR + Vector3(6, 0, 0), pc)
	GroupTactics.clear_bookings()
	GroupTactics.book(pc, [{"who": a, "hits": [[0.2, 3.0]]}], 0)
	check(m._token("special"), "it has a slot")
	var before := _telegraphs().size()
	m._start_special()
	eq(m._state, Enemy.State.MOVE, "it didn't start")
	eq(_telegraphs().size(), before, "so nothing red is on the ground")
	eq(EnemyProfiles.holders(pc, "special"), 0, "it gave its slot back")
	eq(m._bulb_turn, 0, "the same pattern is next")
	check(not m._token("special"), "it doesn't ask again at once")
	m._retry_t = 0.0
	GroupTactics.release(a, true)
	check(m._token("special"), "but shortly")
	m._start_special()
	eq(m._state, Enemy.State.SPECIAL, "and now it fits")
	_free([a, m, pc])


## Every kind's special, one of each on its own player: it books, and never with a shorter tell than its own.
func test_every_special_books() -> void:
	for kind in EnemyProfiles.DATA:
		var p := EnemyProfiles.of(kind)
		if not SliceContent.ENEMIES.has(kind) or p.get("special", "none") in ["none", "boss", "ward", "command", "overseer"]:
			continue
		var pc := _player(FAR)
		var e := _enemy(kind, FAR + Vector3(0, 0, 5), pc)
		GroupTactics.clear_bookings()
		if p.special in ["surface", "grab"]:
			e._set_buried(true)
		e._start_special()
		check(not GroupTactics.booked_by(pc, e).is_empty(), "%s: its %s is booked" % [kind, p.special])
		_free([e, pc])


func test_bosses_keep_their_own_timing() -> void:
	var pc := _player(FAR)
	var e := _enemy("Rustcarapace", FAR + Vector3(0, 0, 2), pc)
	GroupTactics.clear_bookings()
	e.boss_rank = "Boss"
	e._begin_windup()
	eq(GroupTactics.booked_by(pc, e).size(), 0)
	_free([e, pc])


func test_relay_mates_need_their_own_slot() -> void:
	var pc := _player(FAR)
	var lead := _enemy("Gristlehop", FAR + Vector3(5, 0, 0), pc)
	var mate := _enemy("Gristlehop", FAR + Vector3(0, 0, 5), pc)
	var others: Array = [_enemy("Mirebulb", FAR + Vector3(-9, 0, 0), pc), _enemy("Mirebulb", FAR + Vector3(0, 0, -9), pc)]
	GroupTactics.clear_bookings()
	lead._start_special()
	var hits := [GroupTactics.booked_by(pc, lead)[0].hits[0][0], GroupTactics.booked_by(pc, mate)[0].hits[0][0]]
	check(hits[1] - hits[0] >= GroupTactics.gap(0), "the relay lands a gap apart (%.2f)" % (hits[1] - hits[0]))
	for o in others:
		EnemyProfiles.take_token(pc, o, "special")
	mate._timer = 0.0
	mate._physics_process(DT)
	eq(mate._state, Enemy.State.MOVE, "both slots are taken when its tell would start: it gives its part up")
	eq(GroupTactics.booked_by(pc, mate).size(), 0, "and its time")
	_free([lead, mate, pc] + others)


func test_who_you_see_goes_first_but_nobody_starves() -> void:
	var pc := _player(FAR)
	var foes: Array = []
	for i in 4:
		foes.append(_enemy("Rustcarapace", FAR + Vector3(i * 2.0 - 3.0, 0, 3), pc))
	EnemyProfiles._wants.clear()
	for e in foes:
		e._seen_next = INF   # whether it is on screen is set by hand here
	foes[0]._seen = false
	for e in [foes[1], foes[2], foes[3]]:
		EnemyProfiles.take_token(pc, _filler(pc), "melee")
	check(not foes[0]._token("melee") and not foes[1]._token("melee"), "all three slots are taken: both wait")
	EnemyProfiles.drop_token(_fillers[0])
	check(not foes[0]._token("melee"), "a slot frees: the one off your screen leaves it")
	check(foes[1]._token("melee"), "to the one you can see")
	EnemyProfiles.drop_token(foes[1])
	foes[0]._want["melee"][0] = GroupTactics.now() - Tuning.TOKEN_STARVE - 0.1
	eq(foes[0].want_rank("melee"), 2, "it has waited long enough")
	foes[2]._token("melee")
	check(EnemyProfiles.has_token(pc, foes[2], "melee") == false and foes[0]._token("melee"), "now it goes before those you see")
	_free(foes + _fillers + [pc])
	_fillers.clear()


var _fillers: Array = []

func _filler(pc: PlayerController) -> Enemy:
	var f := _enemy("Rustcarapace", FAR + Vector3(0, 0, -20), pc)
	_fillers.append(f)
	return f


## A Rootstalker's snare can't hold its ring longer, so in a crowd it rarely fits as it is: once it has waited TOKEN_STARVE s the
## others make room, instead of it going without for the whole fight.
func test_a_snare_that_never_fits_gets_its_turn() -> void:
	var pc := _player(FAR)
	var r := _enemy("Rootstalker", FAR + Vector3(0, 0, 5), pc)
	var a := _enemy("Rustcarapace", FAR + Vector3(0, 0, -2), pc)
	GroupTactics.clear_bookings()
	r._set_buried(true)
	GroupTactics.book(pc, [GroupTactics.part(a, FloorHazard.ROOTS_WARN)], 0)
	check(r._token("special"), "it has a slot")
	r._start_special()
	eq(r._state, Enemy.State.MOVE, "another's blow lands just then: no snare")
	GroupTactics.release(a)
	eq(GroupTactics.book(pc, [GroupTactics.part(a, FloorHazard.ROOTS_WARN)], 0), 0.0, "and the others still book as they like")
	r._retry_t = 0.0
	r._token("special")
	r._want["special"][0] = GroupTactics.now() - Tuning.TOKEN_STARVE - 0.1
	r._start_special()
	eq(r._state, Enemy.State.MOVE, "still no room")
	GroupTactics.release(a)
	eq(GroupTactics.book(pc, [GroupTactics.part(a, 0.5)], 0), -1.0, "but now it is its turn: nobody else books")
	r._start_special()
	check(not GroupTactics.booked_by(pc, r).is_empty(), "and the snare springs")
	_free([r, a, pc])


## A plain shot lands when it booked, whatever its shooter did while it drew.
func test_a_shot_keeps_its_booking() -> void:
	var pc := _player(FAR)
	var h := _enemy("Hexlantern", FAR + Vector3(0, 0, 8), pc)
	var shots := func() -> int: return _root().get_children().filter(func(n): return n is Projectile and not n.is_queued_for_deletion()).size()
	for case in [[1.5, 0, true, "too close for its booking: it holds the shot"], [30.0, 0, false, "too far to make it: it lets it go and draws again"],
			[8.0, 1, true, "in range: it fires"]]:
		GroupTactics.clear_bookings()
		h.global_position = FAR + Vector3(0, 0, 8)
		GroupTactics.book(pc, [GroupTactics.part(h, h._flight(h._bolt_speed(), 0.2), -1.0, Vector3.INF, true)], 0)
		h.global_position = FAR + Vector3(0, 0, case[0])
		var before: int = shots.call()
		h._fire_bolt()
		eq(shots.call() - before, case[1], case[3])
		eq(not GroupTactics.booked_by(pc, h).is_empty(), case[2], "its time is %s" % ("kept" if case[2] else "free again"))
	for n in _root().get_children():
		if n is Projectile:
			n.free()
	_free([h, pc])


## Three beetles in reach at once, on every mode: each one's blow is met by a press of its own (the shield down in between), with
## the parry's cooldown as it is. The gap alone makes it possible.
func test_three_attackers_in_a_row_can_each_be_parried() -> void:
	for mode in Enums.Mode.size():
		GroupTactics.clear_bookings()
		var pc := _player(FAR)
		var foes: Array = []
		for i in 3:
			var at := Vector3(0, 0, 1.4).rotated(Vector3.UP, TAU * i / 3.0)
			var e := _enemy("Rustcarapace", FAR + at, pc, mode)
			e.face(-at, 1.0, 1000.0)
			e._special_cd = 99.0
			foes.append(e)
		var met := {}
		var presses := 0
		var down_in := 0.0
		for tick in 480:
			pc._parry_t = maxf(pc._parry_t - DT, 0.0)
			pc._window_age += DT
			down_in -= DT
			if pc.guarding and down_in <= 0.0:
				pc.guard_down()
			for e in foes:
				for b in GroupTactics.booked_by(pc, e):
					var lands: float = b.hits[0][0]
					if not met.has(lands) and lands - GroupTactics.now() <= 0.12:
						met[lands] = true
						pc._press_age = 0.0
						pc.guard_up()
						presses += 1
						down_in = 0.25
			for e in foes:
				e._physics_process(DT)
			if pc.parries >= 3:
				break
		eq(pc.parries, 3, "%s: three attackers, three parries" % Enums.Mode.keys()[mode])
		eq(presses, 3, "a press for each")
		eq(pc.hp, pc.max_hp, "and nothing got through")
		_free(foes + [pc])
