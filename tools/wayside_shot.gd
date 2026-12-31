extends SceneTree
## Step 564: a wayside from the game camera and a real ride of it (GDD 09 "Waysides"). Walks the player to
## one of the trip's waysides with the movement keys, lets the pads or the wind do their work and prints
## what was caught. With a PNG path it saves <out>_see (from a few metres off), <out>_ride (part way) and
## <out>_end; with "-" it only rides (headless is fine then).
## Step 568: `hops`, `herd` and `ruin` are run too (keys and jumps), and `chain` finishes an event and follows its light.
## Step 671: SIZE=0|1|2 is the leaning ruin's size; a big one also saves <out>_on<step> from every step, and FALL=<step> jumps wide of
## that step once (the tall one's ledge takes you back).
##   tools/sh/render.sh wayside_shot <saltmere|gloamfen|aetherworks|skyreach> <launch|gust|hops|herd|ruin|chain> out.png
##   $GODOT --headless --fixed-fps 60 --path . --script res://tools/wayside_shot.gd -- saltmere gust -

var arena: Node
var frames := 0
var key := "saltmere"
var want: StringName = &"launch"
var out_path := "-"
var way: Wayside
var phase := "see"
var _t := 0
var _shot := {}
var _held: Array = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		key = args[0]
	if args.size() > 1:
		want = StringName(args[1])
	if args.size() > 2:
		out_path = args[2]
	WaysideRuin.forced_size = int(OS.get_environment("SIZE"))
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false
	arena.forced_field_hunt = 0
	if want != &"chain":
		arena.forced_field_events = ["", "", "", "", "", "", "", "", ""]
	arena.forced_field_waysides = [String(want)] if want in [&"hops", &"herd", &"ruin"] else []
	arena.rng.seed = int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 4
	root.add_child(arena)


var _over := false


func _process(delta: float) -> bool:
	if _drawing():
		if not _over:
			_over = _play(delta)
		return false
	_over = _over or _play(delta)
	return _over and _draw_for == 0


func _play(_delta: float) -> bool:
	frames += 1
	if frames == 4 and _undrawn:
		RenderingServer.render_loop_enabled = false
	if frames == 1:
		var def := RegionDef.by_key(key)
		if def.unlock_after != &"" and not arena.progress.dungeon_records.has(def.unlock_after):
			arena.progress.dungeon_records[def.unlock_after] = {"best_time": 600.0, "best_mode": 0}
		arena.travel_to_region(arena.player, def.id)
		return false
	if not is_instance_valid(arena.field):
		frames = 2
		return false
	var player: PlayerController = arena.player
	player.hp = player.max_hp
	if frames < 10:
		return false
	if want == &"chain":
		return _follow(player)
	if way == null:
		var picks: Array = arena.field.waysides.filter(func(w): return w.kind == want)
		if picks.is_empty():
			print("no %s wayside this trip" % want)
			return true
		picks.sort_custom(func(a, b): return a.points().size() > b.points().size())   # the longest first
		way = picks[int(OS.get_environment("PICK")) % picks.size()]
		for e in get_nodes_in_group("enemies"):
			e.queue_free()
		_place(player, _start() - _dir() * (8.5 if way is WaysideHerd else 5.0) + Vector3(0, 0.1, 0))
		print("%s %s at cell %s" % [key, want, arena.field.layout.cell_of(_start())])
		return false
	_t += 1
	match phase:
		"see":
			if _t == 70:
				_save("see")
				phase = "go"
				_t = 0
		"go":
			return _ride(player)
		"end":
			if _t == 30:
				_save("end")
				if not (way is WaysideLaunch or way is WaysideGust):
					print("RIDE %s: done %s, paid %d, %.1f s, falls %d, player at %s" % [want, way.done, way.paid, _secs, _falls, player.global_position])
				if way is WaysideRuin:
					var r := way as WaysideRuin
					print("ruin size %d: ledge caught %d (missed on purpose %s), chest %s" % [r.size, r.falls, _missed, "none" if r.chest == null else "open to you %s at %s" % [r.chest.enabled, r.chest.global_position]])
				elif way is WaysideLaunch:
					var line := way as WaysideLaunch
					print("RIDE launch: %d of %d shards, done %s, paid %d" % [line.got.count(true), line.got.size(), line.done, line.paid])
				else:
					var lane := way as WaysideGust
					print("RIDE gust: %d of %d lights, done %s, paid %d" % [lane.lit.count(true), lane.lit.size(), lane.done, lane.paid])
				return true
	return false


func _start() -> Vector3:
	match way.kind:
		&"launch", &"hops":
			return way.layout.pads[0]
		&"ruin":
			return way.layout.steps[0]
		&"herd":
			return way.layout.path[2]
	return (way as WaysideGust).path[0]


func _dir() -> Vector3:
	if way is WaysideRuin:
		return Vector3(-way.layout.hand, 0, -0.6).normalized()
	var line: Array = way.layout.pads if way.layout.has("pads") else way.layout.path
	return ((line[1] if way.layout.has("pads") else line[4]) - line[0]).normalized()


func _place(player: PlayerController, at: Vector3) -> void:
	player.set_down(at)


var _secs := 0.0
var _falls := 0
var _next := 0
var _was_up := false
var _jump_held := 0


## Climbs `pads` (JumpPlatforms, bottom first) with the keys: walk to the first's foot, jump when the near edge is close, steer in the air.
func _climb(player: PlayerController, pads: Array) -> Vector3:
	var at := player.global_position
	var on := -1
	for i in pads.size():
		if pads[i].holds(at) and player.is_on_floor():
			on = i
	if on != _on_last:
		_on_t = 0
		_on_last = on
	_on_t += 1
	if on >= 0 and _on_t == 5 and way is WaysideRuin and (way as WaysideRuin).size > 0 and not _shot.has("on%d" % on):
		_save("on%d" % on)
	if on >= 0:
		_was_up = true
		_next = on + 1
	elif player.is_on_floor() and at.y < 0.3 and _next > 0:
		if _was_up:
			_falls += 1
			print("fell before pad %d at %s" % [_next, at])
		_was_up = false
		_next = 0
	if _next >= pads.size():
		return Vector3.INF
	var p: JumpPlatform = pads[_next]
	var to: Vector3 = p.global_position if p.moves() else p.get_parent().to_global(p._home)
	if _wide >= 0 and _next == _wide and way is WaysideRuin:   # miss it on purpose, once
		if on < 0 and _was_up:
			if at.y < pads[_wide].position.y - 1.2:
				_wide = -1
				_missed = true
			return way.layout.mid + (to - way.layout.mid) * 1.35
	var act := PlayerInput.action(player.player_id, "jump")
	if _jump_held > 0:
		_jump_held -= 1
		if _jump_held == 0:
			Input.action_release(act)
	var r := Rect2(to.x - p.size.x * 0.5, to.z - p.size.z * 0.5, p.size.x, p.size.z)
	var edge := Vector2(maxf(maxf(r.position.x - at.x, at.x - r.end.x), 0.0), maxf(maxf(r.position.y - at.z, at.z - r.end.y), 0.0)).length()
	if player.is_on_floor() and _jump_held == 0 and p.solid() and (edge < (1.3 if on < 0 else 2.1) or (on >= 0 and _to_rim(pads[on], at, to) < 0.35)) and p.top_y() - at.y > -0.2 and p.top_y() > to.y - 0.1:
		Input.action_press(act)
		_jump_held = 24
	if on >= 0 and not (p.solid() and p.top_y() > to.y - 0.1):
		return pads[on].global_position   # wait for it in the middle
	return to


## How far it is to the edge of the step under you, going toward `to`.
func _to_rim(p: JumpPlatform, at: Vector3, to: Vector3) -> float:
	var d := Vector2(to.x - at.x, to.z - at.z).normalized()
	var off := at - p.global_position
	var x := INF if absf(d.x) < 0.01 else (p.size.x * 0.5 - off.x * signf(d.x)) / absf(d.x)
	var z := INF if absf(d.y) < 0.01 else (p.size.z * 0.5 - off.z * signf(d.y)) / absf(d.y)
	return minf(x, z)


var _on_last := -1
var _on_t := 0
var _missed := false
var _wide := int(OS.get_environment("FALL")) if OS.get_environment("FALL") != "" else -1
var _chain_shots := 0


## Finishes the first event that wakes a chain, then runs after the light.
func _follow(player: PlayerController) -> bool:
	var f: FieldArea = arena.field
	_t += 1
	if f.chain == null:
		f.forced_chain = 1
		for e in get_nodes_in_group("enemies"):
			e.queue_free()
		for ev in f.events:
			ev.fired = true
			f.finish_event(ev)
			if f.chain:
				_place(player, ev.at + Vector3(0, 0.1, 0))
				print("chain from %s to a %s at %s, %.0f m, map shows its start: %s" % [ev.kind, f.chain.way.kind, f.chain.path[-1], f.chain.length, f.explored.call(f.chain.path[-1])])
				break
		_t = 0
		if f.chain == null:
			print("no chain")
			return true
		return false
	var c := f.chain
	if _t == 45:
		_save("start")
	if not c.arrived:
		_steer(player, c.at_run(minf(c.run, Wayside.flat(player.global_position, c.path[0]) + 200.0)))
		_secs += 1.0 / 60.0
		_shot["arrived_t"] = _t
		return _t > 3000
	_steer(player, c.path[-1] if Wayside.flat(player.global_position, c.path[-1]) > 4.0 else Vector3.INF)
	if _t == int(_shot.arrived_t) + 25:
		_save("arrive")
	if _t > int(_shot.arrived_t) + 40:
		print("RIDE chain: arrived in %.1f s" % _secs)
		return true
	return false


func _ride(player: PlayerController) -> bool:
	var goal := Vector3.INF
	_secs += 1.0 / 60.0
	if way is WaysideHops or way is WaysideRuin:
		var hops := way as WaysideHops
		var ruin := way as WaysideRuin
		var pads: Array = hops.pads + [hops.ledge] if hops else ruin.steps + [ruin.crown]
		if way.done:
			goal = Vector3.INF
			Input.action_release(PlayerInput.action(player.player_id, "jump"))
			_t = maxi(_t, 10000) if _t < 10000 else _t
			if _t == 10012:
				_save("top")
			if _t == 10110 and ruin:
				_save("fall")
			if _t > 10220:
				phase = "end"
				_t = 0
		else:
			goal = _climb(player, pads)
			if not _shot.has("ride") and _next >= 3 and not player.is_on_floor():
				_save("ride")
			if _t > 2400:
				print("gave up at %s: next pad %d (%s), paused %s, on floor %s" % [player.global_position, _next, pads[_next].state, paused, player.is_on_floor()])
				phase = "end"
				_t = 0
		_steer(player, goal)
		return false
	if way is WaysideHerd:
		var h := way as WaysideHerd
		goal = h.spot(0) if h.running and not h.caught and not h.over else (h.path[2] if not h.running else Vector3.INF)
		if not _shot.has("ride") and h._run_t > 1.6:
			_save("ride")
		if not _shot.has("gold") and h.caught and h._joy > 0.25:
			_save("gold")
		if h.over or _t > 1500:
			print("herd: ran %.1f s, touched %d" % [h._run_t, Array(h.touched).filter(func(x): return x >= 0.0).size()])
			phase = "end"
			_t = 0
		_steer(player, goal)
		return false
	if way is WaysideLaunch:
		var line := way as WaysideLaunch
		var pads: Array = line.layout.pads
		if _t < 90 and Wayside.flat(player.global_position, pads[0]) > 0.5 and line.got.count(true) == 0:
			goal = pads[0]
		if not _shot.has("ride") and line.got.count(true) >= 2 and not player.is_on_floor():
			_save("ride")
		if line.done or _t > 600:
			phase = "end"
			_t = 0
	else:
		var lane := way as WaysideGust
		var i := lane.nearest(player.global_position)
		goal = lane.path[mini(i + 3, lane.path.size() - 1)]
		if not _shot.has("ride") and i >= lane.path.size() / 3:
			print("in the wind: speed x%.2f" % player.terrain_mult)
			_save("ride")
		if i >= lane.path.size() - 2 or _t > 600:
			goal = Vector3.INF
			phase = "end"
			_t = 0
	_steer(player, goal)
	return false


## Holds the movement keys toward `goal` (Vector3.INF lets go).
func _steer(player: PlayerController, goal: Vector3) -> void:
	for a in _held:
		Input.action_release(a)
	_held.clear()
	if goal == Vector3.INF:
		return
	var d := goal - player.global_position
	d.y = 0.0
	if d.length() < 0.15:
		return
	d = d.normalized()
	var x: float = d.dot(arena.rig.to_world(Vector2(1, 0)))
	var y: float = d.dot(arena.rig.to_world(Vector2(0, 1)))
	for side in [["right", x], ["left", -x], ["down", y], ["up", -y]]:
		if side[1] > 0.05:
			var a := PlayerInput.action(player.player_id, side[0])
			Input.action_press(a, side[1])
			_held.append(a)


## The next four frames are drawn, then the picture is taken: the frames between are played without drawing (step 671: a climb took
## over ten minutes to render, now one). Without --fixed-fps 60 the undrawn frames would take no time at all.
func _save(tag: String) -> void:
	_shot[tag] = true
	var only := OS.get_environment("SHOTS")   # e.g. SHOTS=on3,on8,top: each picture costs up to a minute
	if only != "" and not tag in only.split(","):
		return
	if out_path == "-" or DisplayServer.get_name() == "headless":
		return
	_draw_for = 4
	_draw_tag = tag
	RenderingServer.render_loop_enabled = true


var _draw_for := 0
var _draw_tag := ""


## True while a picture is on its way (the run must not end before it).
func _drawing() -> bool:
	if _draw_for > 0:
		_draw_for -= 1
		if _draw_for == 0:
			root.get_viewport().get_texture().get_image().save_png(out_path.replace(".png", "_%s.png" % _draw_tag))
			RenderingServer.render_loop_enabled = not _undrawn
	return _draw_for > 0


## UNDRAWN=1, only together with --fixed-fps 60 (the engine doesn't show its own arguments to a script).
var _undrawn := OS.get_environment("UNDRAWN") == "1" and DisplayServer.get_name() != "headless"
