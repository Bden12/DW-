extends SceneTree
## Step 623: Gloamfen's leaf skimmer played with real keys and real physics (GDD 09 "The leaf skimmer"). Cases:
##   south, north   the whole ride, steered for the lights        idle    hands off, start to end
##   leap           ashore part way                               hit     blows and shoves all the way
##   ko, travel     knocked out / teleported in mid ride          past    walks the shore both ways: never boards
##   $GODOT --headless --fixed-fps 60 --path . --script res://tools/ride_play.gd -- south north idle ...
##   tools/sh/render.sh ride_play shot=0.4 out.png      one picture from the game camera, `shot` of the way along (southward;
##                                                  -0.4 rides north; 0 the landing from the bank), after 1.4 s of riding
## Exits 1 if a case fails.

var arena: Node
var ride: MereRide
var cases: Array = []
var out_path := ""
var bot := RideBot.new()
var frames := 0
var failed := 0
var _case := ""
var _t := 0
var _n := {}
var shot := ""
var _secs := 0.0
var _stuck := Vector3.INF
var _hp := 0.0
var _top := 0.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.ends_with(".png"):
			out_path = a
		elif a.begins_with("shot="):
			shot = a.substr(5)
		else:
			cases.append(a)
	if cases.is_empty() and shot == "":
		cases = ["south", "north", "idle", "leap", "hit", "ko", "travel", "past"]
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false
	arena.forced_field_hunt = 0
	arena.forced_field_events = ["", "", "", "", "", "", "", "", ""]
	arena.forced_field_waysides = [""]
	arena.rng.seed = 4
	root.add_child(arena)


func _process(delta: float) -> bool:
	frames += 1
	var p: PlayerController = arena.player
	if frames == 1:
		arena.progress.dungeon_records[RegionDef.by_key("gloamfen").unlock_after] = {"best_time": 600.0, "best_mode": 0}
		arena.travel_to_region(p, RegionDef.by_key("gloamfen").id)
		return false
	if frames < 12 or not is_instance_valid(arena.field):
		return false
	if ride == null:
		ride = (arena.field as GloamfenField).leaf_ride
		for e in get_nodes_in_group("enemies"):
			e.queue_free()
		return false
	if shot != "":
		return _shoot(p, delta)
	if _case == "":
		if cases.is_empty():
			print("RIDE_PLAY %d failed" % failed)
			quit(1 if failed > 0 else 0)
			return true
		_begin(p, cases.pop_front())
		return false
	_t += 1
	if p.ride == ride:
		_n["rode"] = _n.get("rode", 0) + 1
		_top = maxf(_top, ride.pace)
	_play(p, delta)
	if _case != "" and _t > (3000 if _case == "past" else 1500):
		_end(p, false, "timed out at %s" % p.global_position)
	return false


func _begin(p: PlayerController, what: String) -> void:
	_case = what
	_t = 0
	_n = {}
	_top = 0.0
	bot = RideBot.new()
	bot.hands_off = what in ["idle", "hit", "ko", "travel"]
	p.hp = p.max_hp
	_hp = p.hp
	var end := 1 if what == "north" else 0
	p.set_down(ride.boarding(end) + (MereRide.LANDINGS[end] as Vector3) * 1.0 + Vector3(0, 0.1, 0))
	arena.rig.global_position = p.global_position


func _walk(p: PlayerController, to: Vector3) -> void:
	var dir := (to - p.global_position).slide(Vector3.UP).limit_length(1.0)
	if _t % 60 == 0:   # a stump in the way: round it
		_n["turn"] = -float(_n.get("turn", 1.0))   # the other way each time
		_n["side"] = 25 if _stuck.distance_to(p.global_position) < 1.0 else 0
		_stuck = p.global_position
	if _n.get("side", 0) > 0:
		_n.side -= 1
		dir = dir.rotated(Vector3.UP, 1.2 * _n.turn)
	bot.press(p, dir)


func _play(p: PlayerController, delta: float) -> void:
	if _t < 40:
		bot.release()
		return
	match _case:
		"south", "north", "idle":
			if bot.step(p, ride, delta, _walk):
				var want := 1 if _case != "north" else 0
				var ok := ride.last_end == "landed" and Wayside.flat(p.global_position, ride.landing_at(want)) < 5.0
				if _case != "idle":
					ok = ok and ride.caught.count(true) >= 8
				_end(p, ok, "")
		"leap":
			if p.ride == ride and ride.s > 0.44 * ride.length:   # where the lane swings to the west shore
				bot.release()
				bot.press(p, Vector3(-1, 0, 0))
				if ride.can_leap(Vector3(-1, 0, 0)):
					bot.hold(PlayerInput.action(0, "jump"), 1.0)
			elif ride.last_end == "leapt" and ride.rider == null and p.is_on_floor() and _t > 100 and _n.has("rode"):
				bot.release()
				_n["ashore"] = _n.get("ashore", 0) + 1
				if _n.ashore > 30:
					_end(p, _dry(p) and p.hp >= _hp, "")
			else:
				bot.step(p, ride, delta, _walk)
		"hit":
			if p.ride == ride and _t % 25 == 0:
				p.shove(Vector3(9, 0, 5))
				p.hp = maxf(p.hp - 1.0, 1.0)
				p._jolt_t = 0.4
			if bot.step(p, ride, delta, _walk):
				_end(p, ride.last_end in ["landed", "in the water"] and _dry(p), "")
		"ko":
			if p.ride == ride and ride.s > 20.0:
				p.take_damage(1.0e9) if p.has_method("take_damage") else p.set("hp", 0.0)
				_n["ko"] = true
			elif _n.has("ko"):
				_n["after"] = _n.get("after", 0) + 1
				if _n.after > 5:
					_end(p, ride.rider == null and p.ride == null, "")
			else:
				bot.step(p, ride, delta, _walk)
		"travel":
			if p.ride == ride and ride.s > 20.0:
				bot.release()
				p.set_down(arena.field.arrival_point() + Vector3(0, 0.1, 0))
				_n["gone"] = 0
			elif _n.has("gone"):
				_n.gone += 1
				if _n.gone > 20:
					_end(p, p.ride == null and Wayside.flat(p.global_position, arena.field.arrival_point()) < 1.5, "")
			else:
				bot.step(p, ride, delta, _walk)
		"past":
			var l: TileLayout = arena.field.layout
			var stops := [l.center_v(Vector2i(14, 2)), l.center_v(Vector2i(14, 13)), l.center_v(Vector2i(22, 13)), l.center_v(Vector2i(14, 13)),
				l.center_v(Vector2i(14, 2)), l.center_v(Vector2i(16, 2))]
			var i: int = _n.get("stop", 0)
			bot.release()
			if i >= stops.size():
				_end(p, not _n.has("rode") and ride.rides_done >= 0, "")
			else:
				_walk(p, stops[i])
				if _t % 120 == 0 and OS.get_environment("TRACE") != "" or (_t > 2100 and _t % 120 == 0):
					print("  past t%d stop %d at %s v %.1f delta %.4f touching %s" % [_t, i, p.global_position, p.velocity.length(), delta,
						range(p.get_slide_collision_count()).map(func(k): return p.get_slide_collision(k).get_collider().position)])
				if Wayside.flat(p.global_position, stops[i]) < 0.6:
					_n["stop"] = i + 1


## Back on land with every wall of the mere solid for them again.
func _dry(p: PlayerController) -> bool:
	var c: Vector2i = arena.field.layout.cell_of(p.global_position)
	return arena.field.walkable(c.x, c.y) and not p.get_collision_exceptions().any(func(b): return b in ride._walls)


func _end(p: PlayerController, ok: bool, why: String) -> void:
	bot.release()
	var walls: bool = p.get_collision_exceptions().any(func(b): return b in ride._walls)
	if walls and _case != "ko":
		ok = false
		why += " still passes the walls"
	print("RIDE %s: %s%s | %.1f s aboard, top %.1f m/s, lights %d/%d, paid %d, %s, falls %d, hp %.0f/%.0f, at %s" % [_case, "ok" if ok else "FAILED ", why,
		_n.get("rode", 0) / 60.0, _top, ride.caught.count(true), ride.lights.size(), ride.paid, ride.last_end, ride.falls, p.hp, _hp, p.global_position])
	if not ok:
		failed += 1
	_case = ""


## Boards `shot` of the way along, less the 1.4 s it then rides.
func _shoot(p: PlayerController, delta: float) -> bool:
	_t += 1
	var share := float(shot)
	var end := 1 if share < 0.0 else 0
	if _t == 1:
		p.set_down(ride.boarding(end) + (MereRide.LANDINGS[end] as Vector3) * 0.8)
		if share != 0.0:
			ride.board(p, end)
			ride.s = clampf(ride.length * (absf(share) if end == 0 else 1.0 + share) - 14.0 * ride.way, 0.0, ride.length)
			p.global_position = ride.spot(ride.s, 0.0)
			ride._slip = Vector3.ZERO
			ride.pace = Tuning.RIDE_PACE
		arena.rig.global_position = p.global_position
	elif share != 0.0:
		bot.step(p, ride, delta, _walk)
	_secs += delta   # by the clock: a picture is taken at --fixed-fps 10, since every drawn frame costs about a second here
	if _secs < 1.4:
		return false
	bot.release()
	print("SHOT %s: s %.0f of %.0f, view %.1f m back" % [shot, ride.s, ride.length, arena.rig._current_distance])
	if _secs < 50.0:   # the picture, then two frames without the ride: what it costs to draw
		root.get_viewport().get_texture().get_image().save_png(out_path)
		_cost("with the ride")
		ride._look.visible = false
		_secs = 100.0
		return false
	if _secs < 100.25:
		return false
	_cost("without it")
	return true


func _cost(what: String) -> void:
	print("DRAW %s: %d calls, %d triangles" % [what, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
