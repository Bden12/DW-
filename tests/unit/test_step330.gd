extends TestCase
## Step 330 (R4-18): the Lunarch. Its two kit moves run on a host (the Well pulls then pushes and hurts in the core only;
## the Ring hurts feet low in its band and proposes the opening), the boss's host keeps every shove inside an isle's
## warn line, the opening gates the moon-disk anchor and the disk, Mirror Phase's copies hit and take nothing, phases
## and the Royal's stats.

const FAR := Vector3(-1150, 0, 1150)


class Host:
	extends Node3D
	var dealt: Array = []
	var shoves: Array = []
	var players: Array = []
	func move_origin() -> Vector3:
		return Vector3.ZERO
	func move_parent() -> Node:
		return null
	func move_players() -> Array:
		return players
	func move_deal(p, mult: float, element, can_block: bool) -> void:
		dealt.append([p, mult, element, can_block])
	func move_beat(_n: String, _s: float) -> void:
		pass
	func move_set_pos(_p: Vector3) -> void:
		pass
	func move_clamp(p: Vector3) -> Vector3:
		return p
	func move_add_piece(_n: Node) -> void:
		pass
	func move_shove(p, v: Vector3) -> void:
		shoves.append([p, v])


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _lunarch(lv: int = 55) -> Lunarch:
	var b := Lunarch.new()
	b.setup("Lunarch", lv, Enums.Variant.NORMAL, 7)
	_root().add_child(b)
	b.set_physics_process(false)
	b.global_position = FAR
	b.set_arena([Rect2(FAR.x - 12, FAR.z - 12, 24, 24), Rect2(FAR.x + 20, FAR.z - 6, 12, 12)], [])
	return b


func test_the_well_pulls_then_pushes_and_hurts_in_the_core_only() -> void:
	var h := Host.new()
	_root().add_child(h)
	var p := _player(FAR)
	p.global_position = Vector3.ZERO
	h.players = [p]
	var m := GravityWell.new()
	m.start(h, p)
	p.global_position = Vector3(3.0, 0, 0)   # the well is where you stood at the tell (the origin): you are 3 m off
	m.centre = Vector3.ZERO
	for i in 120:
		if m.is_done():
			break
		m.tick(0.05)
	eq(h.dealt.size(), 0, "outside the core nothing hurts")
	check(h.shoves.size() > 0, "the well moves you through the host")
	var first: Vector3 = h.shoves[0][1]
	check(first.x < 0.0, "the first thing it does is pull toward the middle")
	var last: Vector3 = h.shoves[h.shoves.size() - 1][1]
	check(last.x > 0.0, "and the last is the push out")
	eq(m.element, Enums.Element.WATER, "Water")
	var h2 := Host.new()
	_root().add_child(h2)
	var q := _player(FAR)
	q.global_position = Vector3.ZERO
	h2.players = [q]
	var m2 := GravityWell.new()
	m2.start(h2, q)
	for i in 120:
		if m2.is_done():
			break
		m2.tick(0.05)
	eq(h2.dealt.size(), 1, "standing in the core when it pushes: one blow")
	p.free()
	q.free()
	h.free()
	h2.free()


func test_the_ring_hurts_low_feet_and_a_jump_clears_it() -> void:
	var h := Host.new()
	_root().add_child(h)
	var low := _player(FAR)
	var up := _player(FAR)
	h.players = [low, up]
	var m := TideRing.new()
	m.start(h, low)
	for i in 20:
		m.tick(0.05)   # the tell (0.9 s) is over
	check(m.beat == BossMove.Beat.ACTIVE, "the wave is running")
	m.radius = 6.0
	check(m.hits(Vector3(6.0, 0.1, 0.0)), "feet on the floor in the band are hit")
	check(not m.hits(Vector3(6.0, 1.0, 0.0)), "feet over the wave's height are not")
	check(not m.hits(Vector3(3.0, 0.1, 0.0)), "inside the band is not")
	var open := [0.0]
	m.finished.connect(func(_hit, o): open[0] = o)
	m.radius = 0.0
	for i in 200:
		if m.is_done():
			break
		m.tick(0.05)
	eq(open[0], Tuning.RK_TIDE_OPEN, "it proposes the opening")
	low.free()
	up.free()
	h.free()


func test_no_shove_carries_a_player_off_an_isle() -> void:
	var b := _lunarch()
	var p := _player(FAR)
	var c := Vector3(FAR.x, 0, FAR.z)
	p.global_position = c + Vector3(10.0, 0, 0)   # past the warn line (the isle is 12 m to a side)
	var n0 := b.shoves_stopped
	b.move_shove(p, Vector3(8, 0, 0))
	eq(b.shoves_stopped, n0 + 1, "a push toward the rim, near the rim, stops")
	p.global_position = c + Vector3(2.0, 0, 0)
	b.move_shove(p, Vector3(-3, 0, 0))
	eq(b.shoves_stopped, n0 + 1, "a pull toward the middle goes through")
	p.global_position = c + Vector3(16.0, 0, 0)   # on the gap between the isles
	b.move_shove(p, Vector3(3, 0, 0))
	eq(b.shoves_stopped, n0 + 2, "on a bridge nothing moves you")
	b.free()
	p.free()


func test_the_opening_gates_the_anchor_and_the_disk() -> void:
	var b := _lunarch()
	b._anchored = true
	b._make_disk()
	check(not b.disk_anchor.active, "the anchor over its back is dead while it flies")
	var p := _player(FAR)
	eq(b.disk_exposed(p), false, "the disk takes nothing while it is closed")
	b._open(2.5)
	check(b.disk_anchor.active, "the anchor lives while it is open")
	check(b.is_open(), "it is open")
	p.global_position = FAR + Vector3(0, 0.0, 3)
	check(not b.disk_exposed(p), "a blow from the floor does not reach the disk")
	p.global_position = FAR + Vector3(0, 2.4, 3)
	check(b.disk_exposed(p), "a blow from a hook's height does")
	var seen := [false]
	b.disk_shattered.connect(func(): seen[0] = true)
	var res := {"damage": b.disk_max + 1.0, "crit": false, "blocked": false, "dot": false}
	b.hp = b.max_hp
	b.receive(res, p)
	check(b.disk_broken and seen[0], "enough from above breaks the disk")
	check(not b.disk_anchor.active, "and the anchor goes dark for good")
	b.free()
	p.free()


func test_the_ring_opens_it_and_phase_three_throws_two() -> void:
	var b := _lunarch()
	var p := _player(FAR + Vector3(3, 0, 3))
	b.target = p
	b.phase = 3
	b._cast_ring()
	eq(b.moves.running.size(), 1, "the first ring")
	b._cast(2.0)   # the stagger passes: the second joins it
	eq(b.moves.running.size(), 2, "two rings run at once in phase three")
	b.free()
	p.free()


func test_phases_change_the_arena_and_the_stats_are_a_royals() -> void:
	var b := _lunarch()
	var span := MoonHazard.bridge(FAR, Vector2(5, 10))
	own(span)
	b.spans = [span]
	b.hp = b.max_hp * 0.6
	b._check_phase()
	eq(b.phase, 2, "below 65% it is the second phase")
	check(span.solid_scale < 1.0, "the bridges fade sooner")
	b.hp = b.max_hp * 0.25
	b._check_phase()
	eq(b.phase, 3, "below 30% the third")
	eq(b.lowgrav.size(), 2, "low gravity over every isle")
	var sz := SliceContent.make_enemy("Specimen Zero")
	sz.setup("Specimen Zero", 55, Enums.Variant.NORMAL, 7)
	check(b.max_hp >= sz.max_hp * 1.3 - 1.0, "at least 1.3x Specimen Zero's health")
	check(b.stats.strength >= sz.stats.strength * 1.3 - 0.01, "and its strength")
	eq(b.element, Enums.Element.WATER, "Water")
	b.free()
	sz.free()


func test_copies_hit_and_take_nothing() -> void:
	var b := _lunarch()
	var p := _player(FAR + Vector3(3, 0, 3))
	b.target = p
	b._anchored = true
	b._make_disk()
	b._start_mirror()
	eq(b.copies.size(), 2, "two copies")
	var c: MoonCopy = b.copies[0]
	var hp0 := c.hp
	c.receive({"damage": 500.0, "crit": false, "blocked": false, "dot": false}, p)
	eq(c.hp, hp0, "a copy takes no damage")
	check(c.sparks == 1, "it only sparks")
	check(b.shadow.visible, "the real one casts its shadow")
	b._break_disk()
	check(b.disk_broken, "the disk breaks")
	b._start_mirror()
	b._clear_copies()
	eq(b.copies.size(), 0, "Mirror Phase's copies go")
	b.free()
	p.free()
