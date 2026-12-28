extends TestCase
## Step 37: the attack-pattern pass on the first five kinds (GDD 17 E). Strings, the relay pounce,
## the ricochet and its stomp, bulb patterns and the ring's pack combo, the cross-dive and the
## Hard feint, the tether, and delays.

const FAR := Vector3(-900, 0, 900)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _enemy(kind: String, at: Vector3, target: Combatant, mode: Enums.Mode = Enums.Mode.NORMAL) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 5, Enums.Variant.NORMAL, 9, mode)
	_root().add_child(e)
	e.global_position = at
	e.target = target
	return e


## The telegraphs added to the root since `before`.
func _new_telegraphs(before: Array) -> Array:
	return _root().get_children().filter(func(n): return n is AttackTelegraph and not (n in before))


func _telegraphs() -> Array:
	return _root().get_children().filter(func(n): return n is AttackTelegraph)


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.free()
	for t in _telegraphs():
		t.free()
	EnemyProfiles.clear_bonus()


func test_each_kind_has_its_new_move() -> void:
	var gh := EnemyProfiles.of("Gristlehop")
	eq(gh.string, ["gh_bite", "gh_bite2"], "Gristlehop: bite → bite")
	near(float(gh.relay_gap), 0.5, 0.001, "relay pounces 0.5 s apart")
	var rc := EnemyProfiles.of("Rustcarapace")
	near(float(rc.stomp_range), 3.0, 0.001, "the roll ends in a stomp within 3 m")
	check(float(rc.delay) > 0.0 and float(rc.delay_chance) > 0.0, "its jab is sometimes delayed")
	eq(EnemyProfiles.of("Mirebulb").patterns, ["line", "ring", "trail"], "Mirebulb: three bulb patterns")
	check(EnemyProfiles.of("Stormwing").has("cross_range"), "Stormwing: the cross-dive")
	check(EnemyProfiles.of("Hexlantern").has("tether_share"), "Hexlantern: the tether")
	for a in ["gh_bite2", "rc_stomp", "mb_root", "mb_chase", "sw_feint", "hx_tether"]:
		check(EnemyMoves.KEYS.has(a), "%s is keyed" % a)
	for a in ["mb_root", "hx_tether"]:
		check(a in EnemyMoves.HOLDS, "%s is a held tell" % a)
	for a in ["gh_bite2", "rc_stomp"]:
		check(EnemyMoves.CONTACT.has(a), "%s lands on its contact frame" % a)
	# A string's last blow carries the long recovery (the punish).
	var gaps: Array = gh.string_time
	check(float(gaps[1]) + float(gh.recover) > float(gaps[0]) * 2.0, "the last bite has the long recovery")


func test_bite_string_then_hop_back() -> void:
	var pc := _player(FAR)
	var g := _enemy("Gristlehop", FAR + Vector3(0, 0, 1.2), pc)
	g._melee()
	eq(g._string.size(), 1, "the first bite, one to come")
	g._timer = 0.0
	g._physics_process(0.01)
	eq(g._string.size(), 0, "then the second")
	check(g._state == Enemy.State.RECOVER, "recovering after it")
	_free([g, pc])


func test_relay_pounce() -> void:
	var pc := _player(FAR)
	var lead := _enemy("Gristlehop", FAR + Vector3(5, 0, 0), pc)
	var m1 := _enemy("Gristlehop", FAR + Vector3(0, 0, 5), pc)
	var m2 := _enemy("Gristlehop", FAR + Vector3(0, 0, -5), pc)
	var far := _enemy("Gristlehop", FAR + Vector3(40, 0, 0), pc)
	lead._start_special()
	eq(m1._state, Enemy.State.SPECIAL, "a pack mate joins")
	eq(m2._state, Enemy.State.SPECIAL, "and the third")
	eq(far._state, Enemy.State.MOVE, "not one far off")
	# Step 562: 0.5 s apart was less than a parry needs to be ready again; each lands the mode's gap after the one before now.
	var gap := GroupTactics.gap(lead.mode) + Tuning.CONTACT_SLACK
	var delays := [m1._timer, m2._timer]
	delays.sort()
	near(delays[0], gap, 0.001, "the second a gap after the leader")
	near(delays[1], gap * 2.0, 0.001, "the third a gap after that")
	var before := _telegraphs()
	m1._timer = 0.0
	m1._physics_process(0.01)
	eq(_new_telegraphs(before).size(), 1, "each with its own circle")
	_free([lead, m1, m2, far, pc])


func test_ricochet() -> void:
	var out := Enemy.ricochet(Vector3(1, 0, 0), Vector3(-1, 0, 0))
	near(out.x, -1.0, 0.001, "straight into a wall: straight back")
	out = Enemy.ricochet(Vector3(1, 0, 1).normalized(), Vector3(-1, 0, 0))
	near(out.x, -0.707, 0.01, "at an angle: the mirror angle")
	near(out.z, 0.707, 0.01)
	# A real wall 4 m ahead of a beetle rolling 10 m.
	var pc := _player(FAR + Vector3(0, 0, 30))
	var rc := _enemy("Rustcarapace", FAR, pc)
	# (Unit tests run no physics steps, so the ray is stood in for: a wall face at x = 4.)
	rc.wall_probe = func(from: Vector3, dir: Vector3, length: float) -> Dictionary:
		if dir.x <= 0.01:
			return {}
		var d := (FAR.x + 4.0 - from.x) / dir.x
		if d < 0.0 or d > length:
			return {}
		return {"position": from + dir * d, "normal": Vector3(-1, 0, 0)}
	var legs := rc.roll_legs(FAR, Vector3(1, 0, 0), 10.0)
	if legs.size() == 2:
		check(legs[0].length < 4.0 and legs[0].length > 2.5, "it stops short of the wall (%.2f)" % legs[0].length)
		near(legs[1].dir.x, -1.0, 0.01, "and comes back off it")
		check(legs[1].length <= float(rc.profile.bounce_max) + 0.001, "for at most bounce_max")
	else:
		check(false, "the wall turns the roll (%d legs)" % legs.size())
	eq(rc.roll_legs(FAR, Vector3(-1, 0, 0), 10.0).size(), 1, "no wall: one leg")
	_free([rc, pc])


func test_stomp_ring_follow_up() -> void:
	var pc := _player(FAR + Vector3(0, 0, 2.0))
	var rc := _enemy("Rustcarapace", FAR, pc)
	var before := _telegraphs()
	rc._roll_end()
	eq(rc._state, Enemy.State.SPECIAL, "you're within 3 m: it rears to stomp")
	var t: Array = _new_telegraphs(before)
	eq(t.size(), 1, "a ring round it")
	near(t[0].radius, 3.0, 0.01)
	pc.global_position = FAR + Vector3(0, 0, 8.0)
	rc._roll_end()
	eq(rc._state, Enemy.State.DAZED, "you're away: straight into its daze")
	_free([rc, pc])


func test_bulb_patterns_leave_a_way_out() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6))
	var mb := _enemy("Mirebulb", FAR, pc)
	var line: Dictionary = mb.bulb_spots("line", FAR, pc.global_position)
	eq(line.bulbs.size(), 5, "a line of five")
	check(line.bulbs.all(func(p): return absf(p.x - FAR.x) < 0.01), "toward you")
	check(line.bulbs.any(func(p): return p.distance_to(pc.global_position) < 1.5), "through you")
	var ring: Dictionary = mb.bulb_spots("ring", FAR, pc.global_position)
	eq(ring.bulbs.size(), 6, "one under you and five round you")
	check(ring.gap != Vector3.INF, "with one gap")
	var r: float = ring.radius
	for p in ring.bulbs:
		check(p.distance_to(ring.gap) > r, "the gap is clear")
	# The combo: a Gristlehop close by pounces into the gap, its circle up with the ring's.
	var g := _enemy("Gristlehop", FAR + Vector3(3, 0, -3), pc)
	var before := _telegraphs()
	mb._bulb_turn = 1   # the ring's turn
	mb._start_special()
	var tells: Array = _new_telegraphs(before)
	eq(g._state, Enemy.State.SPECIAL, "the Gristlehop joins in")
	check(tells.size() >= 7, "ring, centre and the pounce circle all show at once (%d)" % tells.size())
	var gap_circle: Array = tells.filter(func(t): return absf(t.radius - 2.2 * g.scale.x) < 0.01)
	eq(gap_circle.size(), 1, "the pounce lands in the gap")
	check(gap_circle[0].duration > tells.filter(func(t): return t != gap_circle[0])[0].duration, "a beat after the ring")
	_free([g, mb, pc])


func test_trail_chases() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6))
	var mb := _enemy("Mirebulb", FAR, pc)
	mb._bulb_turn = 2
	var before := _telegraphs()
	mb._start_special()
	eq(_new_telegraphs(before).size(), 1, "the first bulb at once; the rest follow you")
	check(mb._timer >= float(mb.profile.trail_gap) * (int(mb.profile.trail_count) - 1), "it keeps casting for the trail")
	_free([mb, pc])


func test_cross_dive_and_hard_feint() -> void:
	var pc := _player(FAR)
	var a := _enemy("Stormwing", FAR + Vector3(-8, 0, 0), pc)
	var b := _enemy("Stormwing", FAR + Vector3(0, 0, -8), pc)
	var before := _telegraphs()
	a._start_special()
	eq(b._state, Enemy.State.SPECIAL, "a second Stormwing dives with it")
	var lines: Array = _new_telegraphs(before)
	eq(lines.size(), 2, "two lines")
	check(absf(lines[0].direction.dot(lines[1].direction)) < 0.2, "crossing in an X")
	near(lines[0].duration, lines[1].duration, 0.001, "on the same beat")
	_free([a, b])
	# A lone one on Hard: its first rear-up is a feint (a longer tell), the next isn't.
	var h := _enemy("Stormwing", FAR + Vector3(-8, 0, 0), pc, Enums.Mode.HARD)
	before = _telegraphs()
	h._start_special()
	var first: float = _new_telegraphs(before)[0].duration
	h._state = Enemy.State.MOVE
	GroupTactics.clear_bookings()
	before = _telegraphs()
	h._start_special()
	var second: float = _new_telegraphs(before)[0].duration
	GroupTactics.clear_bookings()   # (or the next would wait for this one: step 562)
	near(first - second, float(h.profile.feint) * h._tell_mult(), 0.01, "the feint holds the tell (and its line) longer")
	var n := _enemy("Stormwing", FAR + Vector3(-8, 0, 0), pc)
	before = _telegraphs()
	n._start_special()
	near(_new_telegraphs(before)[0].duration, float(n.profile.tell), 0.01, "no feint on Normal")
	_free([h, n, pc])


func test_tether_shares_damage_until_broken() -> void:
	var pc := _player(FAR + Vector3(0, 0, 20))
	var hx := _enemy("Hexlantern", FAR, pc)
	var a := _enemy("Rustcarapace", FAR + Vector3(3, 0, 0), pc)
	var b := _enemy("Gristlehop", FAR + Vector3(-3, 0, 0), pc)
	eq(hx._tether_pair().size(), 2, "two allies close by")
	hx._hex_turn = 1   # the tether's turn
	hx._start_special()
	hx._timer = 0.0
	hx._physics_process(0.01)
	check(a.tether != null and a.tether == b.tether, "a beam links them")
	var ha := a.hp
	var hb := b.hp
	a.receive({"damage": 40, "crit": false, "blocked": false})
	near(ha - a.hp, 20.0, 1.01, "it takes half")
	near(hb - b.hp, 20.0, 1.01, "the other takes the rest")
	check(a.tether.tick(0.1), "it holds while both stand")
	var t: Tether = a.tether
	b.hp = 0.0
	check(not t.tick(0.1), "it breaks when one falls")
	check(a.tether == null, "and the survivor takes its own damage again")
	ha = a.hp
	a.receive({"damage": 40, "crit": false, "blocked": false})
	near(ha - a.hp, 40.0, 1.01)
	_free([hx, a, b, pc, t])


func test_delayed_jab_keeps_its_tell_up() -> void:
	var pc := _player(FAR + Vector3(0, 0, 2))
	var rc := _enemy("Rustcarapace", FAR, pc)
	var base := float(rc.profile.windup) * rc._tell_mult()
	var seen := {}
	for i in 40:
		rc._begin_windup()
		seen[snappedf(rc._timer - base, 0.01)] = true
	check(seen.has(0.0) and seen.has(snappedf(float(rc.profile.delay) * rc._tell_mult(), 0.01)),
		"some jabs come on the beat, some a beat late (%s)" % [seen.keys()])
	_free([rc, pc])
