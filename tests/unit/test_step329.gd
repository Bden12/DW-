extends TestCase
## Step 329 (PLAN-region4 row R4-16): the Solarch, the Dawn Sanctum's Royal (GDD 18). Corona Beam and Sunfall Pounce are kit
## moves (R4-04): the beam's drawn path is its hit path and reflects off the court's mirrors; the pounce is a leap, never a
## teleport; the beam leaves the 2.5 s pant; the mane's break takes the reflections and halves Glare; phase 2 turns the
## mirrors, phase 3 drops pillars (never the last); Fire hits harder on a player with no Fire resistance.

const FAR := Vector3(-1150, 0, 1150)


class Host:
	extends Node3D
	var dealt: Array = []
	var players: Array = []
	var pos := Vector3.ZERO
	var trail: Array = []

	func move_origin() -> Vector3:
		return pos

	func move_parent() -> Node:
		return self

	func move_players() -> Array:
		return players

	func move_deal(p, mult: float, element, can_block: bool) -> void:
		dealt.append([p, mult, element, can_block])

	func move_beat(_name: String, _seconds: float) -> void:
		pass

	func move_set_pos(p: Vector3) -> void:
		pos = p
		trail.append(p)

	func move_clamp(p: Vector3) -> Vector3:
		return p

	func move_add_piece(_n: Node) -> void:
		pass


## What the Solarch's arena (the DawnSanctum) offers it, by the same names.
class Arena:
	extends Node3D
	var court_posts: Array = []
	var court_pillars: Array = []
	var court_live: Array = []
	var shades: Array = []
	var woke := -1

	func live_shades() -> Array:
		var out: Array = []
		for i in shades.size():
			if court_live[i]:
				out.append(shades[i])
		return out

	func fall_pillar(i: int) -> void:
		if court_live.count(true) > 1:
			court_live[i] = false

	func pillars_standing() -> int:
		return court_live.count(true)

	func wake_court(level: int, _beams: bool = true) -> void:
		woke = level


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	pc.max_hp = 1.0e7
	pc.hp = pc.max_hp
	return pc


func _host() -> Host:
	var h := Host.new()
	_root().add_child(h)
	return h


func _mirror(at: Vector3, yaw_deg: float) -> SunMirror:
	var m := SunMirror.new()
	m.half_width = 2.0
	_root().add_child(m)
	m.global_position = at
	m.rotation.y = deg_to_rad(yaw_deg)
	return m


func _run(m: BossMove, steps: int = 400, dt: float = 0.05) -> void:
	for i in steps:
		if m.is_done():
			return
		m.tick(dt)


func test_data_rig_and_mane() -> void:
	check(SliceContent.BOSSES.has("Solarch"), "a boss-table kind")
	eq(SliceContent.BOSSES["Solarch"].boss, "boss")
	check(own(SliceContent.make_enemy("Solarch")) is Solarch, "its own brain")
	check(ModelLibrary.has_recipe(ModelLibrary.id_for("Solarch")), "it has a rig")
	var m := ModelLibrary.build(&"solarch", Color(0.9, 0.62, 0.22), Enums.Element.FIRE)
	check(m.find_children("*mane*", "MeshInstance3D", true, false).size() >= 1, "the mane is a mesh of its own: the boss hides every \"*mane*\" node when it breaks")
	check(m.find_children("Hips__*", "MeshInstance3D", true, false).size() >= 1, "and the body stays when it breaks")
	eq(BossUniques.of_boss(&"solarch").size(), 2, "two uniques")
	m.free()


func test_the_beam_reflects_and_its_hit_path_is_its_drawn_path() -> void:
	var h := _host()
	var p := _player(FAR)
	var mirror := _mirror(Vector3(10, 0, 0), 90.0)   # faces -X... the beam from the middle hits its front and bounces back
	var b := CoronaBeam.new()
	b.mirrors = [mirror]
	b.spin = 1.0
	b.start(h, p)
	b.angle0 = 0.0   # straight at the mirror
	b.arc = 0.0
	b.angle = 0.0
	var pts := b.path_at(0.0)
	check(pts.size() >= 3, "a bounce adds a segment (%d points)" % pts.size())
	var off_axis := pts[pts.size() - 1]
	check(off_axis.distance_to(pts[0]) > 1.0, "and runs on")
	var plain := CoronaBeam.new()
	plain.mirrors = []
	plain.start(h, p)
	eq(plain.path_at(0.0).size(), 2, "with no mirrors the beam is one straight line")
	plain.cancel()
	b.cancel()
	mirror.free()
	p.free()
	h.free()


func test_beam_hits_only_where_it_is_and_proposes_the_pant() -> void:
	var h := _host()
	var p := _player(Vector3(6, 0, 0))
	h.players = [p]
	var b := CoronaBeam.new()
	var got: Array = []
	b.finished.connect(func(hit, open): got.append([hit, open]))
	b.start(h, p)
	b.angle0 = -0.1   # sweeping across +X where the player stands
	b.spin = 1.0
	_run(b)
	eq(h.dealt.size(), 1, "the sweep crosses you once")
	eq(h.dealt[0][2], Enums.Element.FIRE, "Fire")
	eq(got[0][1], Tuning.RK_CORONA_PANT, "and leaves the 2.5 s pant")
	check(Tuning.RK_CORONA_PANT == 2.5, "the pant is 2.5 s (GDD 18)")
	p.free()
	h.free()


func test_the_pounce_is_a_leap_with_a_ring_and_never_a_teleport() -> void:
	var h := _host()
	var p := _player(Vector3(8, 0, 0))
	h.players = [p]
	var m := SunfallPounce.new()
	m.start(h, p)
	_run(m)
	check(m.landed, "it lands")
	var max_step := 0.0
	var top := 0.0
	for i in range(1, h.trail.size()):
		max_step = maxf(max_step, (h.trail[i] as Vector3).distance_to(h.trail[i - 1]))
		top = maxf(top, (h.trail[i] as Vector3).y)
	check(h.trail.size() > 5 and max_step < 3.0, "a per-tick lerp (largest step %.2f m)" % max_step)
	check(top > 1.0, "with an arc")
	eq(h.dealt.size(), 1, "the landing hurts once")
	check(is_instance_valid(m.ring), "and leaves a molten ring")
	m.ring.free()
	p.free()
	h.free()


func test_glare_burns_outside_the_shade_only() -> void:
	var h := _host()
	var safe := _player(Vector3(10, 0, 10))
	var out := _player(Vector3(-10, 0, -10))
	h.players = [safe, out]
	var g := Glare.new()
	g.court = Vector3.ZERO
	g.shades = [Rect2(7, 7, 6, 6)]
	g.start(h, safe)
	_run(g)
	eq(h.dealt.size(), 1, "one of the two burns")
	check(h.dealt[0][0] == out, "the one in the open")
	safe.free()
	out.free()
	h.free()


func test_solarch_numbers_fire_bonus_and_the_broken_mane() -> void:
	var e := Solarch.new()
	e.setup("Solarch", 55, Enums.Variant.NORMAL, 3)
	_root().add_child(e)
	var base: float = SliceContent.BOSSES["Solarch"].stats[0] + 250.0 * 54.0
	check(e.max_hp > base * 2.5, "tankier than Specimen Zero's body (%.0f)" % e.max_hp)
	check(Tuning.SOL_DMG_MULT >= Tuning.SZ_DMG_MULT.max() * 1.3 - 0.001, "at least 1.3x Specimen Zero's blows")
	var p := _player(FAR)
	eq(Solarch.fire_mult(Enums.Element.FIRE, 0.0), 1.0 + Tuning.SOL_FIRE_BONUS, "Fire hits harder with no Fire resistance")
	eq(Solarch.fire_mult(Enums.Element.FIRE, 30.0), 1.0, "a Fire resistance takes the bonus away")
	eq(Solarch.fire_mult(Enums.Element.NEUTRAL, 0.0), 1.0, "and only Fire has it")
	e.target = p
	e._physics_process(0.0)
	var arena := Arena.new()
	e.arena = arena
	e._break_mane()
	check(e.is_mane_broken, "the mane breaks")
	e._start_beam()
	check((e.last_beam as CoronaBeam).mirrors.is_empty(), "a broken mane: no reflections")
	e.moves.cancel_all()
	e._start_glare()
	var glare: Glare = e.moves.running[0]
	eq(glare.dmg_scale, 0.5, "and Glare's burn halves")
	e.clear_arena()
	e.free()
	p.free()
	arena.free()


func test_phase_two_turns_mirrors_and_phase_three_drops_pillars_never_the_last() -> void:
	var arena := Arena.new()
	_root().add_child(arena)
	var posts: Array = []
	for i in 4:
		var mp := MirrorPost.new()
		arena.add_child(mp)
		posts.append(mp)
	arena.court_posts = posts
	for i in 4:
		arena.court_pillars.append(Vector3(i * 6.0, 0, 0))
		arena.court_live.append(true)
		arena.shades.append(Rect2(i * 6.0, 0, 3, 3))
	var e := Solarch.new()
	e.setup("Solarch", 55, Enums.Variant.NORMAL, 3)
	arena.add_child(e)
	var p := _player(FAR)
	e.target = p
	e._physics_process(0.0)
	e._retarget = 100.0
	e.arena = arena
	var yaw0 := (posts[0] as MirrorPost).notch()
	e.hp = e.max_hp * 0.6
	for i in 40:
		e._physics_process(0.1)
	eq(e.phase, 2, "below 65% it roars into phase 2")
	check(arena.woke == 2, "the court's phase 2 hazards wake (step 365)")
	for i in 200:
		e._physics_process(0.1)
	check(e.mirror_turns >= 1, "the mirrors turn on their own (%d)" % e.mirror_turns)
	check((posts[0] as MirrorPost).notch() != yaw0 or e.mirror_turns > 1, "a mirror changed its facing")
	e.hp = e.max_hp * 0.25
	for i in 80:
		e._physics_process(0.1)
	eq(e.phase, 3, "below 30% phase 3")
	for i in 1500:
		e._physics_process(0.1)
	check(e.pillars_fallen >= 1, "pillars fall (%d)" % e.pillars_fallen)
	check(arena.pillars_standing() >= 1, "never the last one")
	eq(e.pillars_fallen, 4 - arena.pillars_standing(), "each fall took its shade")
	e.clear_arena()
	arena.queue_free()
	p.free()
