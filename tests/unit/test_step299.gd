extends TestCase
## Step 299 (R4-04): the Royal move kit. One move (Comet Charge) run by a "Royal" host that keeps its own opening
## and by a "borrower" (the Sovereign) that runs its own: the tell is fixed, the shape that is drawn is the shape that
## hits, the hit goes through the host's own damage with the move's element, and one body move runs at a time.

const FAR := Vector3(-1150, 0, 1150)


class Host:
	extends Node3D
	var dealt: Array = []
	var beats: Array = []
	var players: Array = []
	var pos := Vector3.ZERO

	func move_origin() -> Vector3:
		return pos

	func move_parent() -> Node:
		return self

	func move_players() -> Array:
		return players

	func move_deal(p, mult: float, element, can_block: bool) -> void:
		dealt.append([p, mult, element, can_block])

	func move_beat(name: String, seconds: float) -> void:
		beats.append([name, seconds])

	func move_set_pos(p: Vector3) -> void:
		pos = p

	func move_clamp(p: Vector3) -> Vector3:
		return p

	func move_add_piece(_n: Node) -> void:
		pass

	func move_shove(_p, _v: Vector3) -> void:
		pass


class Still:
	extends BossMove
	func _init() -> void:
		id = "still"


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _host() -> Host:
	var h := Host.new()
	_root().add_child(h)
	h.global_position = Vector3.ZERO
	return h


func _run(m: BossMove, steps: int = 200, dt: float = 0.05) -> void:
	for i in steps:
		if m.is_done():
			return
		m.tick(dt)


func test_hit_goes_through_the_host_with_the_moves_element() -> void:
	var h := _host()
	var p := _player(FAR)
	p.global_position = Vector3(0, 0, 6)   # in the lane, 6 m ahead
	h.players = [p]
	var m := CometCharge.new()
	m.start(h, p)
	_run(m)
	eq(h.dealt.size(), 1, "the lane hit lands once")
	eq(h.dealt[0][2], Enums.Element.THUNDER, "its element is the Royal's")
	eq(h.dealt[0][1], Tuning.RK_COMET_BLOW, "the blow's share is the move's")
	p.free()
	h.free()


func test_a_miss_proposes_the_pin_royal_keeps_it_borrower_swaps() -> void:
	var h := _host()
	var p := _player(FAR)
	h.players = [p]
	var royal := CometCharge.new()
	var got: Array = []
	royal.finished.connect(func(hit, open): got.append([hit, open]))
	royal.start(h, p)   # aimed at FAR: the lane runs the wrong way, nobody in it
	var seen_open := false
	for i in 200:
		royal.tick(0.05)
		seen_open = seen_open or royal.is_open()
		if royal.is_done():
			break
	check(got.size() == 1 and not got[0][0], "a miss is reported")
	eq(got[0][1], Tuning.RK_COMET_PIN, "and proposes the pin")
	check(seen_open, "the Royal host runs the opening")
	var h2 := _host()
	var b := CometCharge.new()
	var got2: Array = []
	b.finished.connect(func(hit, open): got2.append(open))
	b.start(h2, p, 1.0, false)
	var b_open := false
	for i in 200:
		b.tick(0.05)
		b_open = b_open or b.is_open()
		if b.is_done():
			break
	check(not b_open, "a borrower runs its own opening, not the move's")
	eq(got2[0], Tuning.RK_COMET_PIN, "yet the proposal still reaches it")
	p.free()
	h.free()
	h2.free()


func test_tell_is_never_shortened_by_speed() -> void:
	var h := _host()
	var m := CometCharge.new()
	m.start(h, null, 2.0)
	var t := 0.0
	while m.beat == BossMove.Beat.TELL and t < 5.0:
		m.tick(0.05)
		t += 0.05
	check(absf(t - Tuning.RK_COMET_TELL) < 0.06, "tell lasts %.2f s at speed 2 (authored %.2f)" % [t, Tuning.RK_COMET_TELL])
	var act := 0.0
	while m.beat == BossMove.Beat.ACTIVE and act < 5.0:
		m.tick(0.05)
		act += 0.05
	check(act < Tuning.RK_COMET_DASH * 0.75, "the dash itself is faster")
	m.cancel()
	h.free()


func test_cancel_frees_the_decals_and_stops_the_hit() -> void:
	var h := _host()
	var p := _player(Vector3(0, 0, 6))
	h.players = [p]
	var m := CometCharge.new()
	m.start(h, p)
	check(h.get_children().any(func(n): return n is AttackTelegraph), "the tell is drawn")
	m.tick(0.2)
	check(not m.committed(), "not committed during the tell")
	m.cancel()
	await_frame_free(h)
	check(m.is_done(), "cancelled is done")
	m.tick(1.0)
	eq(h.dealt.size(), 0, "nothing lands after a cancel")
	p.free()
	h.free()


func await_frame_free(h: Node) -> void:
	for n in h.get_children():
		if n is AttackTelegraph:
			check(n.is_queued_for_deletion(), "the decal is on its way out")


func test_the_shape_drawn_is_the_shape_that_hits() -> void:
	var h := _host()
	var p := _player(Vector3(0, 0, 6))
	var m := CometCharge.new()
	m.start(h, p)
	while m.beat == BossMove.Beat.TELL:
		m.tick(0.05)
	m.tick(0.2)   # mid-charge
	check(m.committed(), "committed while it charges")
	var run := m.from.distance_to(m._pos)
	for q in [Vector3(0, 0, 2), Vector3(1.0, 0, 3), Vector3(2.0, 0, 3), Vector3(0, 0, 11), Vector3(0, 0, -3)]:
		eq(m.hits(q, 0.0), AttackTelegraph.point_in_line(q, m.from, m.dir, run, CometCharge.WIDTH, 0.0),
			"hit test matches the line at %s" % q)
	m.cancel()
	p.free()
	h.free()


func test_one_body_move_at_a_time_but_a_stationary_one_may_join() -> void:
	var h := _host()
	var set := BossMoveSet.new()
	var a := CometCharge.new()
	var b := CometCharge.new()
	var s := Still.new()
	check(set.start(a, h, null), "the first charge starts")
	check(not set.start(b, h, null), "a second body move is refused")
	check(set.start(s, h, null), "a stationary move runs alongside")
	check(not set.committed(), "still in the tell")
	for i in 40:
		set.tick(0.05)
	check(set.committed() or a.beat != BossMove.Beat.TELL, "the charge went on")
	set.cancel_all()
	eq(set.running.size(), 0)
	h.free()
