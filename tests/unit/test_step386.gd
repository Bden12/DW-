extends TestCase
## Step 386: region 4's pass on mechanics and execution. What each check pins was a fault a player could feel: a hook press
## swallowed in flight, a bridge that went with no warning, a fall that put you back on nothing, a wave that hurt and was never
## drawn, a lion that leapt sideways, a stag jerked out of its kneel, a Sovereign left standing over a floor about to fall.

const FAR := Vector3(-2300, 0, 2300)


class Host:
	extends Node3D
	var beats: Array = []
	var players: Array = []
	var quiet := false
	func move_origin() -> Vector3:
		return global_position
	func move_parent() -> Node:
		return self
	func move_players() -> Array:
		return players
	func move_deal(_p, _mult: float, _element, _can_block: bool) -> void:
		pass
	func move_beat(n: String, _s: float) -> void:
		beats.append(n)
	func move_set_pos(_p: Vector3) -> void:
		pass
	func move_clamp(p: Vector3) -> Vector3:
		return p
	func move_add_piece(n: Node) -> void:
		add_child(n)   # as the bosses do: a crater nobody adds is never freed
	func move_shove(_p, _v: Vector3) -> void:
		pass


func _root() -> Node:
	return TestCase.tree.root


func _player(at: Vector3 = FAR) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _host() -> Host:
	var h := Host.new()
	_root().add_child(h)
	h.global_position = FAR
	return h


func _anchor(at: Vector3) -> StarAnchor:
	var a := StarAnchor.new()
	_root().add_child(a)
	a.global_position = at
	return a


# --- Starhook ----------------------------------------------------------------------------------------------

func test_a_press_late_in_the_flight_is_kept_for_the_hang() -> void:
	var a := _anchor(FAR + Vector3(0, 4, -9))
	var h := Starhook.new()
	h.begin(a, FAR)
	h.queue_press()
	check(not h.queued, "a press right after the throw is the throw's own: dropped")
	h._t = h._total - Tuning.HOOK_BUFFER * 0.5
	h.queue_press()
	check(h.queued and not h.take_queued(), "a late one is kept, and waits for the hang")
	h.phase = Starhook.Phase.HANG
	check(h.take_queued() and not h.take_queued(), "due once, as the hang begins")
	h.queued = true
	h.cancel()
	check(not h.queued, "letting go forgets it")
	a.free()


func test_the_mark_shows_what_a_press_takes() -> void:
	var pc := _player()
	var a := _anchor(FAR + Vector3(0, 3, -8))
	pc.rotation.y = 0.0
	check(pc.hook_target().is_empty(), "no Starhook, no mark")
	pc.progress.grant_tool(ToolItem.STARHOOK)
	pc.progress.tool_selected = ToolItem.STARHOOK
	var t := pc.hook_target()
	check(not t.is_empty() and t.node == a and not t.pull, "the anchor ahead is marked, as a hook")
	check(pc._try_hook() and pc.hook_anchor() == a, "and the press takes that one")
	pc.free()
	a.free()


func test_the_mark_never_leaves_the_screen() -> void:
	var size := Vector2(1600, 900)
	var on := HookFx.place(Vector2(700, 300), false, size)
	check(not on.off and on.at == Vector2(700, 300), "on the anchor when it is in view")
	var up := HookFx.place(Vector2(800, -400), false, size)
	check(up.off and up.at.is_equal_approx(Vector2(800, HookFx.EDGE)) and up.dir == Vector2.UP, "past the top: an arrow at the top (%s)" % up.at)
	var back := HookFx.place(Vector2(800, 100), true, size)
	check(back.off and back.dir.y > 0.9, "behind the camera: at the bottom")


func test_letting_go_is_a_steered_fall_never_a_hop() -> void:
	var pc := _player()
	var a := _anchor(FAR + Vector3(0, 4, -6))
	pc._hook.begin(a, pc.global_position)
	pc._move_dir = Vector3(1, 0, 0)
	pc._end_hook()
	near(pc.velocity.x, pc.move_speed() * Tuning.HOOK_LET_GO, 0.01, "it falls the way you hold")
	eq(pc.velocity.y, 0.0, "with no height gained")
	check(pc.velocity.length() < pc.move_speed(), "slower than a run")
	pc._hook.begin(a, pc.global_position)
	pc._move_dir = Vector3.ZERO
	pc._end_hook()
	eq(pc.velocity, Vector3.ZERO, "and straight down with the stick at rest")
	pc.free()
	a.free()


func test_a_star_that_burns_out_mid_flight_breaks_nothing() -> void:
	var pc := _player()
	pc.progress.grant_tool(ToolItem.STARHOOK)
	pc.progress.tool_selected = ToolItem.STARHOOK
	var a := _anchor(FAR + Vector3(0, 4, -6))
	pc._try_hook()
	a.free()
	pc._hook_latched()
	check(pc.hook_anchor() == null and pc.hook_look() == Vector3.ZERO, "nothing to hold, nothing to look at")
	check(pc.is_hooked(), "the flight still ends where the star was (step 331)")
	for i in 240:   # the body follows by hand: no physics step runs in a unit test
		if not pc._update_tool(1.0 / 60.0):
			break
		pc.global_position += pc.velocity / 60.0
	check(not pc.is_hooked(), "then the hang runs out and it lets go")
	eq(pc._hook.last_end, "hang over")
	pc.free()


# --- Falls and bridges --------------------------------------------------------------------------------------

func test_a_fall_returns_to_ground_that_stays() -> void:
	var span := MoonHazard.bridge(FAR, Vector2(4, 10))
	_root().add_child(span)
	span.global_position = FAR
	check(not FallReturn.stays(TestCase.tree, FAR), "a moonlight span is not ground that stays, solid or not")
	check(FallReturn.stays(TestCase.tree, FAR + Vector3(0, 0, 8)), "the bank is")
	var hole := Rect2(-2, -5, 4, 10)
	var back := FallReturn.inward(Vector3(0, 0, 5.1), hole)
	near(back.z, 5.1 + FallReturn.STEP_IN, 0.001, "set back from the very edge")
	near(FallReturn.span_end(hole, Vector3(0, -3, -2), 0.0).z, -6.0, 0.001, "with nothing known: the nearer end of its long side")
	var pc := _player()
	pc.velocity = Vector3(3, -20, 0)
	pc._shove = Vector3(5, 0, 0)
	FallReturn.put(pc, FAR + Vector3(0, 0, 8))
	check(pc.velocity == Vector3.ZERO and pc._shove == Vector3.ZERO and pc._fall_speed == 0.0, "nothing left of the fall")
	pc.free()
	span.free()


func test_the_plate_never_takes_a_bridge_without_its_warning() -> void:
	for at in [0.2, 1.0, 2.0, 3.0]:
		var b := MoonHazard.bridge(Vector3.ZERO, Vector2(5, 10))
		b.advance(at)
		check(b.is_solid(), "standing at %.1f s" % at)
		b.shift_phase(b.bridge_period() * 0.5)
		check(b.is_solid(), "%.1f s: still there the moment the plate turns" % at)
		var t := 0.0
		var warned := 0.0
		while b.is_solid() and t < 10.0:
			if b.look() == &"warn":
				warned += 0.05
			b.advance(0.05)
			t += 0.05
		check(warned >= MoonHazard.BRIDGE_WARN - 0.11, "%.1f s: a whole second of red before it goes (%.2f)" % [at, warned])
		b.free()
	var g := MoonHazard.bridge(Vector3.ZERO, Vector2(5, 10))
	g.advance(MoonHazard.BRIDGE_SOLID + MoonHazard.BRIDGE_WARN + 0.1)
	check(not g.is_solid(), "gone")
	g.shift_phase(g.bridge_period() * 0.5)
	check(g.is_solid(), "one that was gone simply comes back")
	g.free()


# --- Sun ----------------------------------------------------------------------------------------------------

func test_a_sun_beam_is_drawn_where_it_hits() -> void:
	var b := SunHazard.beam(FAR, deg_to_rad(-90.0))
	b.guide = true
	_root().add_child(b)
	b.global_position = FAR
	b.advance(0.2)
	b._animate(0.0)
	check(b._guide_line != null and b._guide_line.visible, "a puzzle's eye always shows where its light would run")
	b.advance(SunHazard.BEAM_REST)
	b._animate(0.0)
	eq(b.look(), &"warn")
	check(b._warn_line.count() > 0, "the warning is dashes")
	near(b._warn_line.floor_y(), FAR.y, 0.001, "on the floor, not floating at the knee")
	b.advance(SunHazard.BEAM_WARN)
	b._animate(0.0)
	eq(b.look(), &"live")
	check(b._line.legs() >= 1 and not b._warn_line.visible, "then the light")
	near((b._line._segs[0].core as Node3D).global_position.y, b.beam_path()[0].y, 0.01, "at the height of the path that hits")
	b.free()


func test_one_pulse_locks_a_dial() -> void:
	var d := SunDial.new()
	var t := 0.0
	while t < SunHazard.BEAM_LIVE - 0.034:   # a frame lost at each end
		d.sun_hit(DungeonBase.PULSE_WARMS / 60.0)
		t += 1.0 / 60.0
	check(d.is_lit, "a right answer is answered by the first pulse")
	d.free()


func test_a_mirror_turns_at_once_for_the_light_and_swings_for_the_eye() -> void:
	var m := SunMirror.new()
	_root().add_child(m)
	var n0 := m.normal()
	m.turn()
	near(rad_to_deg(n0.angle_to(m.normal())), SunMirror.TURN_DEG, 0.1, "the light answers at once")
	check(absf(m._mesh.rotation.y) > 0.5, "the glass still has its turn to swing")
	m.free()


# --- The Royals' kit ---------------------------------------------------------------------------------------

func test_the_tide_is_drawn_where_it_hurts() -> void:
	var h := _host()
	var m := TideRing.new()
	m.start(h, null)
	while m.beat != BossMove.Beat.ACTIVE:
		m.tick(0.05)
	for i in 8:
		m.tick(0.05)
	check(m._wave != null and m._wave.visible, "the wave is there to be seen")
	near(m._wave.radius, m.radius, 0.001, "at the radius that hits")
	check(m.hits(FAR + Vector3(m._wave.radius, 0, 0)), "it hurts there")
	check(not m.hits(FAR + Vector3(m._wave.radius, Tuning.RK_TIDE_HEIGHT, 0)), "and is jumped at the height it is drawn")
	m.cancel()
	h.free()


func test_lines_with_no_nodes_light_nothing() -> void:
	var h := _host()
	var m := ConstellationLines.new()
	m.node_points = func(): return []
	m.start(h, null)
	for i in 200:
		m.tick(0.05)
	check(m.is_done(), "it runs out quietly")
	h.free()


func test_a_silent_move_never_drives_the_pose() -> void:
	var h := _host()
	var m := StarfallMove.new()
	m.silent = true
	m.kneel = 0.0
	m.start(h, h)
	for i in 80:
		m.tick(0.05)
	eq(h.beats, [], "the Astrarch's trickle asks for no clip")
	var loud := StarfallMove.new()
	loud.start(h, h)
	check(not h.beats.is_empty(), "its own volley does")
	loud.cancel()
	h.free()


func test_the_solarch_faces_where_it_leaps() -> void:
	var pc := _player(FAR + Vector3(9, 0, 0))
	var e := Solarch.new()
	e.setup("Solarch", 40, Enums.Variant.NORMAL, 7)
	_root().add_child(e)
	e.set_physics_process(false)
	e.global_position = FAR
	e.target = pc
	e._physics_process(0.0)
	e._retarget = 100.0
	e.rotation.y = PI * 0.5   # its back to you
	e.last_beam = CoronaBeam.new()   # a beam already fired, as in every loop after the first
	e.last_beam.beat = BossMove.Beat.DONE
	e._start_pounce()
	var m := e.moves.running[0] as SunfallPounce
	while m.beat == BossMove.Beat.TELL:
		e._physics_process(0.05)
	var to := (m.to - Vector3(e.global_position.x, 0, e.global_position.z)).normalized()
	check((-e.global_transform.basis.z).dot(to) > 0.9, "it leaps head first (%.2f)" % (-e.global_transform.basis.z).dot(to))
	e.clear_arena()
	e.free()
	pc.free()


func test_each_lunarch_phase_starts_its_own_rotation() -> void:
	var b := Lunarch.new()
	b.setup("Lunarch", 55, Enums.Variant.NORMAL, 7)
	_root().add_child(b)
	b.set_physics_process(false)
	b.global_position = FAR
	b.set_arena([Rect2(FAR.x - 12, FAR.z - 12, 24, 24)], [])
	b._move_index = 3
	b.hp = b.max_hp * (Lunarch.PHASE_HP[1] - 0.01)
	b._check_phase()
	eq(b.phase, 2)
	eq(b._move_index, 0, "from its first move")
	check(b._roar_due, "and the body says so, not only a word")
	var early: Array = Lunarch.ROTATION[2].slice(0, Tuning.RP_PHASE_MOVES)
	check(early.has("mirror"), "Mirror Phase comes before phase 2 can end (%s)" % [early])
	b.free()


func test_the_sovereign_goes_home_after_a_topple() -> void:
	var pc := _player(FAR + Vector3(0, 0, 8))
	pc.max_hp = 1.0e7
	pc.hp = pc.max_hp
	var e := ZenithSovereign.new()
	e.setup("Zenith Sovereign", 45, Enums.Variant.NORMAL, 7)
	_root().add_child(e)
	e.set_physics_process(false)
	e.global_position = FAR
	e.target = pc
	e._physics_process(0.0)
	e._retarget = 100.0
	e.global_position = FAR + Vector3(7, 0, 0)   # where a borrowed pounce left it
	e._topple()
	var far_step := 0.0
	var t := 0.0
	while t < Tuning.ZS_TOPPLE + 3.0 and e.global_position.distance_to(FAR) > 0.1:
		var was := e.global_position
		e._physics_process(0.05)
		far_step = maxf(far_step, was.distance_to(e.global_position))
		t += 0.05
	check(e.global_position.distance_to(FAR) < 0.2, "back on its dais")
	check(far_step < 1.0, "it travelled there (%.2f m a step)" % far_step)
	e.clear_arena()
	e.free()
	pc.free()


func test_the_shared_effects_build_nothing_once_warm() -> void:
	var b := LightBeam.make()
	_root().add_child(b)
	b.set_path(PackedVector3Array([Vector3.ZERO, Vector3(5, 0, 0), Vector3(5, 0, 5)]))
	eq(b.legs(), 2, "a leg a segment")
	var n := b.get_child_count()
	for i in 20:
		b.set_path(PackedVector3Array([Vector3.ZERO, Vector3(5 + i, 0, 0)]))
	eq(b.get_child_count(), n, "no new nodes")
	eq(b.legs(), 1, "and the spare leg hides")
	var tr := LightBeam.rod_transform(Vector3(0, 0, 0), Vector3(0, 4, 0), 0.1)
	near((tr * Vector3(0, 0.5, 0)).y, 4.0, 0.001, "a rod ends on its point, straight up too")
	b.free()


# --- Keys --------------------------------------------------------------------------------------------------

func test_the_tool_never_opens_the_controls_list() -> void:
	var was := PlayerInput.path
	PlayerInput.path = "user://test_step386.cfg"
	PlayerInput.reset()
	var h := PlayerInput.key_spec(KEY_H)
	check(not PlayerInput.in_use("key", h), "H is the Controls list's alone")
	check(Hud.help_key_free(), "so the HUD keeps it")
	PlayerInput.bindings["tool"]["key"] = [h]
	check(not Hud.help_key_free(), "bound to something, the HUD lets it go")
	PlayerInput.save_to()
	PlayerInput.load_from(PlayerInput.path)
	eq(PlayerInput.bindings["tool"]["key"], [PlayerInput.key_spec(KEY_V)], "a file with the old default moves to V")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PlayerInput.path))
	PlayerInput.path = was
	PlayerInput.reset()
