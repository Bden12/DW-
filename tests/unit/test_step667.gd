extends TestCase
## Step 667 (playtest 6 row B4; GDD 20 and 18): the Lode Warden puts the lamps out, what crawls in carries light, and the hall has hazards of its own.

const DT := 1.0 / 60.0
## The middle, off it, beside a post, by a wall, in corners: as near a wall as it stands.
const SPOTS := [Vector3.ZERO, Vector3(-6, 0, 0), Vector3(3.9, 0, -3.6), Vector3(0, 0, 10.4), Vector3(-6, 0, -10.4), Vector3(12.9, 0, 10.4)]
const MODES := [Enums.Mode.NORMAL, Enums.Mode.HARD, Enums.Mode.NIGHTMARE]

var _stage: Node3D
var _hall: LodeHall
var _light: DeepLight


func _set_up(at: Vector3, you: Vector3, mode: int = Enums.Mode.NORMAL, quiet := true) -> LodeWarden:
	_stage = Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(_stage)
	_light = DeepLight.new()
	_stage.add_child(_light)
	_hall = LodeHall.new()
	_hall.light = _light
	_stage.add_child(_hall)
	_hall.room.quiet = quiet
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_stage.add_child(pc)
	pc.set_physics_process(false)
	pc.global_position = you
	pc.max_hp = 1.0e7
	pc.hp = pc.max_hp
	var e := SliceContent.make_enemy("Lode Warden") as LodeWarden
	e.setup("Lode Warden", 40, Enums.Variant.NORMAL, 7, mode as Enums.Mode)
	_stage.add_child(e)
	e.set_physics_process(false)
	e.global_position = at
	e.set_hall(_hall)
	e.target = pc
	e._retarget = 1.0e6
	e._last_at = at
	e._attack_timer = 1.0e6
	return e


func _end() -> void:
	_stage.free()


func _play(e: LodeWarden, which: String, each := Callable()) -> void:
	check(e.use(which), "%s begins" % which)
	for i in 1500:
		if e.stage == LodeWarden.Stage.IDLE:
			return
		if each.is_valid():
			each.call()
		e._attack_timer = 99.0
		e._physics_process(DT)
	check(false, "%s never ended" % which)


## As one of them comes in, without waiting for it to dig itself out.
func _bearer(at: Vector3) -> Enemy:
	var g := SliceContent.make_enemy(Tuning.LW_BEARER_KIND)
	g.setup(Tuning.LW_BEARER_KIND, 20, Enums.Variant.NORMAL, 3)
	_stage.add_child(g)
	g.set_physics_process(false)
	g.global_position = at
	_hall.carry(g)
	return g


# --- Lamps ---------------------------------------------------------------------------------------------------

func test_it_goes_for_the_lamp_nearest_you_and_never_fells_the_post() -> void:
	var e := _set_up(Vector3(0, 0, -4), Vector3(9, 0, 8))
	e.phase = 2
	var open := [0.0, 0.0]
	_play(e, "snuff", func():
		if e._cur is LodeMoves.Snuff and e._cur.beat == BossMove.Beat.TELL:
			open[1] += DT
		if e.is_open():
			open[0] += DT)
	eq(_hall.posts[3].state, LodeHall.Post.DARK, "the one nearest you is out")
	eq([_hall.lit_posts(), _hall.standing(), e.snuffed, e.caught], [3, 4, 1, 0])
	check(open[1] >= Tuning.LW_SNUFF_TELL - 0.05, "a full tell (%.2f s)" % open[1])
	near(open[0], Tuning.LW_SNUFF_OPEN, 0.1)
	check(e.bearers_called > 0 and e.bearers_alive() <= Tuning.LW_BEARERS_MAX, "and things crawl in with lamps")
	for i in 4:
		_hall.put_out(i, e)
	check(not e.use("snuff"), "nothing burns: nothing to eat")
	_end()


func test_what_carries_light_drops_it_and_it_burns_down() -> void:
	var e := _set_up(Vector3(0, 0, -8), Vector3(0, 0, 9))
	e.phase = 2
	e._advance_phase()
	for q in _hall.posts:      # their light goes over a second; not waited for here
		q.circle.power = 0.0
	var at := Vector3(6, 0, 2)
	var g := _bearer(at)
	var m := _light.light_at(at)
	check(m > 1.0 and m < 2.5, "a small light goes with it (%.1f)" % m)
	g.hp = 0.0
	g.died.emit(g)
	eq([_hall.carried.size(), _hall.drops.size(), _hall.drops_made], [0, 1, 1])
	near(_light.light_at(at), Tuning.LW_DROP_LIGHT, 0.1)
	_hall.burn(Tuning.LW_DROP_BURN - Tuning.LW_DROP_FADE)
	near(_light.light_at(at), Tuning.LW_DROP_LIGHT, 0.1, "whole until its last seconds")
	_hall.burn(Tuning.LW_DROP_FADE + 0.1)
	check(_hall.drops.is_empty() and _light.light_at(at) < 0.0, "then it is out")
	# One that is taken away, not killed, leaves nothing, and no ghost of a safe circle.
	var h := _bearer(at)
	h.free()
	check(_hall.carried.is_empty() and _hall.drops.is_empty() and _light.light_at(at) < 0.0, "gone with it")
	_end()


func test_a_fresh_light_baits_one_rush_onto_a_post_and_is_trampled() -> void:
	var e := _set_up(Vector3(0, 0, -5.5), Vector3(-9, 0, 9))
	e.phase = 2
	_hall.drop_light(Vector3(12, 0, -5.5))      # beyond the north-east post
	_play(e, "rush")
	eq([e.baited, e.caught], [1, 1], "it goes for the light, not for you, and the post holds it")
	eq(_hall.posts[1].state, LodeHall.Post.DARK)
	eq(_hall.drops.size(), 1, "it never got there")
	check(_hall.bait(e.global_position).is_empty(), "but it has smelt that one now")
	_hall.clear_lights()
	e.global_position = Vector3(0, 0, 0)
	_hall.drop_light(Vector3(0, 0, -9))
	e.phase = 1
	check(e._rush_move().lure.is_empty(), "in phase 1 it has no taste for them yet")
	e.phase = 2
	_play(e, "rush")
	eq(_hall.drops.size(), 0, "run over, it is out")
	_end()


func test_there_is_always_a_light_to_win_and_never_a_crowd() -> void:
	var e := _set_up(Vector3(0, 0, -8), Vector3(0, 0, 4))
	e.phase = 2
	e._advance_phase()
	e.call_bearers(9)
	eq(e.bearers_alive(), Tuning.LW_BEARERS_MAX, "the cap holds, those still digging counted")
	for b in e._bearers:
		b.dismiss()
	e._bearers.clear()
	e._enter(LodeWarden.Stage.IDLE, 0.0)
	var was := e.bearers_called
	_hall.drop_light(Vector3(3, 0, 3))
	e._bearer_cd = 0.0
	e._call_for_light(DT)
	eq(e.bearers_called, was, "one still lies there")
	_hall.clear_lights()
	e._call_for_light(DT)
	check(e.bearers_called > was, "none: another comes")
	e.phase = 2
	e._bearers[0].dismiss()
	e._bearers.clear()
	was = e.bearers_called
	e._bearer_cd = 0.0
	_hall.posts[0].state = LodeHall.Post.LIT
	e._call_for_light(DT)
	eq(e.bearers_called, was, "phase 2: a post still burns")
	_hall.posts[0].state = LodeHall.Post.DARK
	e._call_for_light(DT)
	check(e.bearers_called > was, "every post out before lights out: it holds there too")
	for s in e._bearers[0]._spawners:
		var d: float = s.global_position.distance_to(e.target.global_position)
		check(d > 2.0 and d < Tuning.LW_BEARER_RING + 1.0, "within reach (%.1f m)" % d)
	_end()


## Whoever goes for each light as it comes: it digs itself out, 6 m to walk, three seconds to kill it, and then stands in its light until that shrinks.
func test_the_hush_cannot_kill_who_does_the_right_thing() -> void:
	var hush := DeepHush.new()
	eq(hush.strength, 1.0, "at full strength: the half of step 650 is for after the win")
	var lost := 0.0
	var worst := 0.0
	var wait: float = SpawnStyle.TELL["burrow"] + 0.3 + 1.0 + 3.0
	var t := 0.0
	while t < 180.0:
		var c := fmod(t, wait + Tuning.LW_DROP_BURN - Tuning.LW_DROP_FADE)
		var step := hush.tick(DT, c > wait)
		lost += step
		worst = maxf(worst, hush.stacks)
		t += DT
		if absf(t - wait) < DT:
			check(lost < 0.15, "the first wait costs %d%%" % roundi(lost * 100.0))
	check(worst < 5.0, "never five stacks (%.1f)" % worst)
	check(lost / 3.0 < 0.3, "%d%% a minute at the very worst" % roundi(lost / 3.0 * 100.0))
	var e := _set_up(Vector3.ZERO, Vector3(0, 0, 6))
	check(Tuning.LW_BACK_LIGHT[1] < e.hit_radius(), "in the dark its own glow is no shelter")
	_end()


func test_nothing_of_it_outlives_the_fight() -> void:
	for how in ["won", "retry"]:
		var e := _set_up(Vector3(0, 0, -5), Vector3(0, 0, 6), Enums.Mode.NORMAL, false)
		e.phase = 3
		e.pressure.phase_moves = 9
		_hall.drink(e)
		e.call_bearers(2)
		_bearer(Vector3(2, 0, 2))
		_hall.drop_light(Vector3(4, 0, 4))
		for i in 330:
			e._attack_timer = 99.0
			e._physics_process(DT)
		check(_hall.room.ran.values().any(func(n): return n > 0), "%s: the room was at it" % how)
		if how == "won":
			e.hp = 0.0
			e._on_died()
		else:
			e.get_parent().remove_child(e)
			e.free()
		var r := _hall.room
		eq([_hall.drops.size(), _hall.carried.size(), r.carts.size(), r.drags.size(), r.roofs.size()], [0, 0, 0, 0, 0], how)
		check(e._bearers.is_empty() if is_instance_valid(e) else true, "and the bearers are sent away")
		_end()


# --- The room --------------------------------------------------------------------------------------------------

func test_the_room_wakes_by_itself_in_phase_one() -> void:
	for mode in MODES:
		var e := _set_up(Vector3.ZERO, Vector3(0, 0, 5), mode, false)
		var t := ArenaStandard.wakes(e)
		check(t <= 10.0, "something within 10 s (%.1f)" % t)
		eq(e.uses.size(), 0, "and it cast nothing")
		_end()


func test_an_opening_is_never_quiet_and_there_is_always_a_place_to_hit_from() -> void:
	for ph in [1, 2, 3]:
		var e := _set_up(Vector3.ZERO, Vector3(0, 0, 5), MODES[ph - 1], false)
		e.phase = ph
		for i in SPOTS.size():
			for w in seeds(1, 3):
				for down in [false, true]:
					var wait: float = [0.0, 1.1, 2.3][(i + w) % 3]
					_stand(e, SPOTS[i], 3.0 + wait)
					if down:
						e._topple()
					else:
						_open(e, 2.6)
					var got := ArenaStandard.opening(e, Tuning.LW_TOPPLE if down else 2.6)
					var where := "phase %d at %s after %.1f s, %s" % [ph, SPOTS[i], wait, "toppled" if down else "open"]
					check(got.was_open, "%s: open throughout" % where)
					check(got.events >= 1, "%s: something reaches its side" % where)
					check(got.safe >= 1.0 / 3.0, "%s: a third of its edge is safe (%.2f)" % [where, got.safe])
		_end()


func _open(e: LodeWarden, seconds: float) -> void:
	var m := PatternMove.new("test")
	m.opening = seconds
	e.moves.start(m, e, e.target, 1.0, true)
	e._cur = m
	e._enter(LodeWarden.Stage.MOVE, 0.0)
	for i in 40:
		if e.is_open():
			return
		e._physics_process(0.05)


func _stand(e: LodeWarden, at: Vector3, seconds: float) -> void:
	e.moves.cancel_all()
	e._idle(1.0)
	e._attack_timer = 1.0e6
	e.target.hp = e.target.max_hp
	e.target.global_position = at + Vector3(0, 0, -4.4 if at.z > 0.0 else 4.4)
	for k in roundi(seconds / 0.05):
		e.global_position = at
		e._physics_process(0.05)
	e.global_position = at


## Two red marks on one spot at most, the room's and its own together, over a whole rotation of each phase, wherever you stand still.
func test_two_reds_at_most() -> void:
	for ph in [1, 2, 3]:
		var e := _set_up(Vector3(0, 0, -5), Vector3(1.0, 0, 5), Enums.Mode.NORMAL, false)
		e.phase = ph
		e._attack_timer = 1.0
		var most := 0
		var long := 0.0
		for i in 1600:
			e.target.hp = e.target.max_hp
			e._physics_process(0.025)
			for m in _stage.find_children("*", "Node3D", true, false):
				if m is AttackTelegraph and m.is_processing() and not m.is_queued_for_deletion():
					m._process(0.025)
			var n := _hall.room.red_on(e.target.global_position)
			most = maxi(most, n)
			if n > 2:
				long += 0.025
		check(long < 0.5, "phase %d: more than two for %.2f s of 40 (most %d)" % [ph, long, most])
		_end()


func test_a_cart_hits_you_in_its_lane_not_over_it_and_never_kills() -> void:
	var e := _set_up(Vector3(0, 0, 9), Vector3(0, 0, LodeRoom.RAILS[0]))
	var p := e.target as PlayerController
	var send := func() -> void:
		_hall.room._send_cart(0, e, 1.0)
		for i in 400:
			_hall.room.run(DT, e)
	p.max_hp = 1000.0
	p.hp = 160.0
	_hall.mode = Enums.Mode.HARD
	send.call()
	check(_hall.room.hits == 1 and p.hp >= 1.0, "it hits once and leaves you standing (%.0f HP)" % p.hp)
	p.hp = 1000.0
	p.global_position.y = 1.6
	send.call()
	eq(p.hp, 1000.0, "jumped over")
	p.global_position = Vector3(0, 0, 0)
	send.call()
	eq(p.hp, 1000.0, "between the rails nothing touches you")
	_end()


func test_a_cart_hurts_it_only_while_it_is_open() -> void:
	var e := _set_up(Vector3(4, 0, LodeRoom.RAILS[0]), Vector3(0, 0, 9))
	var was := e.hp
	_hall.room._send_cart(0, e, 1.0)
	for i in 300:
		_hall.room.run(DT, e)
	eq([e.hp, e.carts_hit, _hall.room.carts.size()], [was, 0, 0], "shut, it only rings")
	# Hung on the post across the rail: the lode calls one by itself, in time.
	e.global_position = Vector3(0, 0, -1.0)
	e.target.global_position = _hall.post_at(1) + Vector3(2, 0, -1.2)
	_hall.room.quiet = false
	var gauge := [0.0]
	_play(e, "rush", func(): gauge[0] = maxf(gauge[0], e.break_gauge))
	check(e.caught == 1 and e.carts_hit == 1, "caught %d, carts %d" % [e.caught, e.carts_hit])
	near((was - e.hp) / e.max_hp, Tuning.LW_CART.into, 0.004)
	check(gauge[0] > e.break_max * 0.3, "its gauge fills")
	check(e.lamp_hp < e.lamp_max, "and a lamp cracks")
	_end()


# --- Where it is drawn (step 675) ----------------------------------------------------------------------------

func test_it_is_drawn_with_its_feet_on_the_floor() -> void:
	var e := _set_up(Vector3(0, 0, -4), Vector3(9, 0, 8))
	for i in 30:
		e._process(DT)
	var y := e.model.global_position.y - e.global_position.y
	check(absf(y) < 0.05, "its model stands on the floor (%.2f m off it)" % y)
	e._down_goal = LodeWarden.HALF_OUT
	e._down = LodeWarden.HALF_OUT
	e.under = true
	e._process(DT)
	y = e.model.global_position.y - e.global_position.y
	check(absf(y + LodeWarden.HALF_OUT) < 0.05, "half out, it is down by that much (%.2f m)" % y)
	_end()
