extends SceneTree
## The Crucible's two trials (step 678), played in the real game with the stick held, real jumps and real blows: prints how it went
## and, with a screen, saves pictures on the way.
##   $GODOT --headless --fixed-fps 60 --path . --script res://tools/screenshot_crucible_trials.gd -- <grid|swarm> [mode=0-3] [seed=n] [immortal]
##   UNDRAWN=1 xvfb-run -a -s "-screen 0 1600x900x24" $GODOT --path . --rendering-driver vulkan --display-driver x11 --resolution 1600x900
##       --fixed-fps 60 --script res://tools/screenshot_crucible_trials.gd -- out.png <grid|swarm> [only=plate,run]
##       grid: _plate _r1 _fire _bar _run _end   swarm: _womb _plate _glow _fight _mother _end   (stepped by hand between pictures)

const SHOTS := {"grid": ["plate", "r1", "fire", "bar", "run", "end"], "swarm": ["womb", "plate", "glow", "fight", "mother", "end"]}
var which := "grid"
var mode := 0
var immortal := false
var dice := 1
var out_path := "user://trials.png"
var arena: Node
var t: CrucibleTrial
var entered := false
var frames := 0
var time := 0.0
var ended := -1
var held := false
var idle := 0.0
var shots: Array = []
var shot := 0
var settle := 0
var least_hp := 1.0
var notes: Array = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.ends_with(".png"): out_path = a
		elif a.begins_with("mode="): mode = int(a.trim_prefix("mode="))
		elif a == "immortal": immortal = true
		elif a.begins_with("seed="): dice = int(a.trim_prefix("seed="))
		elif a.begins_with("only="): shots = Array(a.trim_prefix("only=").split(","))
		else: which = a
	if shots.is_empty():
		shots = SHOTS[which].duplicate()
	GameSettings.ensure_loaded()
	var scratch := "user://trials_%d.json" % OS.get_process_id()
	SaveService.save(SaveService.load_progress(RegionDef.by_key("aetherworks").entry_fixture()), scratch)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = scratch
	arena.tool_films = false
	root.add_child(arena)


func _stick(p: PlayerController, to: Vector3) -> void:
	var acts := {"left": maxf(-to.x, 0.0), "right": maxf(to.x, 0.0), "up": maxf(-to.z, 0.0), "down": maxf(to.z, 0.0)}
	for a in acts:
		var n := PlayerInput.action(p.player_id, a)
		if acts[a] > 0.02:
			Input.action_press(n, acts[a])
		else:
			Input.action_release(n)


## The stick toward `goal` (local), let go within `near`.
func _go(p: PlayerController, goal: Vector3, near: float = 0.15) -> bool:
	var to := goal - t.local_of(p)
	to.y = 0.0
	_stick(p, to.normalized() if to.length() > near else Vector3.ZERO)
	return to.length() <= near


func _process(delta: float) -> bool:
	frames += 1
	time += delta
	if _undrawn and frames == 1:
		RenderingServer.render_loop_enabled = false
	var p: PlayerController = arena.player
	if p == null or time > 150.0:
		if t is SwarmTrial:
			print("STUCK ", t.waiting_on())
		return time > 150.0
	if not entered:
		if frames < 3:
			return false
		arena.mode = mode
		arena.travel_to_region(p, RegionDef.by_key("aetherworks").id)
		arena.build_dungeon()
		arena.enter_dungeon(p)
		entered = arena.dungeon != null
		frames = 0
		return false
	var d := arena.dungeon as Crucible
	t = d.grid if which == "grid" else d.swarm
	if frames == 5:
		var w := d.secret_walls["X" if which == "grid" else "V"] as BreakableWall
		while not w.is_broken:
			w.strike()
		t.rng.seed = dice
		time = 0.0
		p.set_down(t.to_global(Vector3(0, 0.1, -t.hall.y * 0.5 + 1.5)))
		t.said.connect(func(line): notes.append("%.1f %s" % [t.elapsed, line]))
	if DisplayServer.get_name() != "headless":
		return _pictures(p) if frames > 8 and time > 1.5 else false
	if frames < 60:
		return false
	if immortal:
		p.hp = p.max_hp
	least_hp = minf(least_hp, p.hp / p.max_hp)
	if t.state != CrucibleTrial.State.RUNNING:
		if t.finishes + t.losses > 0 or p.is_dead():
			ended += 1
			_stick(p, Vector3.ZERO)
			if ended > 30:
				_report(p)
				return true
			return false
		_go(p, t.plate_at, 0.4)
		return false
	if t is SwarmTrial and frames % 30 == 0 and (t.waiting_on().contains("OUT OF") or t.waiting_on().contains("NOT HUNTING")):
		print("STRAY %.1f s: %s" % [t.elapsed, t.waiting_on()])
	if t is GridTrial:
		_play_grid(p, t)
	else:
		_play_swarm(p, t)
	return false


func _report(p: PlayerController) -> void:
	for n in notes:
		print("  ", n)
	print("%s mode %d seed %d: finished %d, lost %d, grade %d, %.1f s, %s, chest %s, least hp %.0f%%, level %d" % [t.title, mode, dice, t.finishes, t.losses,
		t.last_grade, t.elapsed, "fuses %d" % t.fuses if t is GridTrial else "bursts %d, wasted %d, mothers %d, par %.0f" % [t.bursts, t.wasted, t.mothers, t.par()],
		t.chest.loot_table, least_hp * 100.0, p.progress.level if "level" in p.progress else 0])


func _play_grid(p: PlayerController, g: GridTrial) -> void:
	var at := g.local_of(p)
	_go(p, g.guide(at))
	var act := PlayerInput.action(p.player_id, "jump")
	if p.is_on_floor():
		if g.jump_now(at, Vector3(p.velocity.x, 0, p.velocity.z)):
			Input.action_press(act)
			held = true
		elif held and not Input.is_action_just_pressed(act):
			Input.action_release(act)
			held = false


## Tanks first; the nearest of the brood while no tank is worth going to.
func _play_swarm(p: PlayerController, s: SwarmTrial) -> void:
	var at := s.local_of(p)
	var act := PlayerInput.action(p.player_id, "attack")
	Input.action_release(act)
	for c in s._clutches:
		if is_instance_valid(c) and c.is_live():
			if _go(p, c.position, 1.3):
				_hit(p, c.position - at)
			return
	var k := s.next_tank(at, 6.0)
	var foe: Enemy = null
	var near := INF
	for e in s._brood:
		if is_instance_valid(e) and not e.is_dead() and not e.buried and CrucibleTrial.flat(s.local_of(e) - at) < near:
			near = CrucibleTrial.flat(s.local_of(e) - at)
			foe = e
	if k != null and not (foe != null and near < 2.2 and not k.hot and CrucibleTrial.flat(k.position - at) > 4.0):
		if _go(p, k.position, 1.5) and k.hot:
			_hit(p, k.position - at)
		return
	# Nothing in sight for 5 s and the try still runs: what is it waiting on?
	idle = 0.0 if foe != null and near < 22.0 and not foe.shielded() and not foe.gated() or s.phase in [&"rest", &"tell"] else idle + 1.0 / 60.0
	if idle > 5.0:
		idle = -20.0
		print("IDLE %.1f s, player at %s: %s" % [s.elapsed, at, s.waiting_on()])
	if foe != null and near < 22.0 and _go(p, s.local_of(foe), foe.hit_radius() + 1.2):
		_hit(p, s.local_of(foe) - at)


func _hit(p: PlayerController, to: Vector3) -> void:
	p.rotation.y = atan2(-to.x, -to.z)
	if p._swing_cd <= 0.0:
		p.attack_once()


## One picture after another: step the trial to its moment, give the camera a few drawn frames, save.
func _pictures(p: PlayerController) -> bool:
	var key: String = shots[shot]
	if settle == 0:
		t.set_physics_process(key == "fight" or key == "mother")
		p.set_physics_process(false)
		_stage(p, key)
		p.snap_visual()
		arena.get_tree().call_group("camera_rig", "snap")
	settle += 1
	var frames_for := 60 if key in ["fight", "mother"] else 40
	# UNDRAWN=1, only with --fixed-fps 60 (tools/wayside_shot.gd): draw just the frames before a picture. Remove it if the picture
	# ever needs GPU particles that have been running for longer.
	RenderingServer.render_loop_enabled = not _undrawn or settle > frames_for - 4
	if settle < frames_for:
		return false
	root.get_viewport().get_texture().get_image().save_png(out_path.replace(".png", "_%s_%s.png" % [which, key]))
	print("%s (%.0f s in): %s" % [key, Time.get_ticks_msec() * 0.001, t.timer_text().replace("\n", " / ")])
	settle = 0
	shot += 1
	return shot >= shots.size()


var _undrawn := OS.get_environment("UNDRAWN") == "1" and DisplayServer.get_name() != "headless"


func _until(p: PlayerController, done: Callable) -> void:
	for i in 60 * 120:
		if done.call() or t.state != CrucibleTrial.State.RUNNING:
			return
		if t is GridTrial:
			p.global_position = t.to_global(t.local_of(p).move_toward((t as GridTrial).guide(t.local_of(p)), 0.1))
			(t as GridTrial)._grace = 9.0
		t.advance(1.0 / 60.0, [p])


func _stage(p: PlayerController, key: String) -> void:
	if key == "womb":
		p.set_down(t.to_global(SwarmTrial.MOTHER_AT + Vector3(-3.4, 0, -1.5)))
		return
	if key == "plate":
		p.set_down(t.to_global(t.plate_at + Vector3(0, 0, -2.2)))
		return
	if t.state != CrucibleTrial.State.RUNNING and key != "end":
		p.set_down(t.to_global(t.plate_at))
		t.start(p)
	if t is GridTrial:
		var g := t as GridTrial
		match key:
			"r1": _until(p, func(): return g.beat == 2 and g.phase == &"show" and g._t < 1.0)
			"fire": _until(p, func(): return g.phase == &"fire" and g._t < 0.25)
			"bar": _until(p, func(): return g.round_no() >= 2 and g.bar.active and g.bar.look() == &"live" and absf(g.bar.pose_at(g.bar._t).u - 0.5) < 0.2)
			"run": _until(p, func(): return g.beat == g.beats.size() - 4 and g._t < 0.5)
			"end":
				g._short_out()
				p.global_position = g.to_global(GridTrial.FUSE_AT + Vector3(0, 0, 2.5))
		return
	var s := t as SwarmTrial
	match key:
		"glow":
			_until(p, func(): return s.phase == &"round" and s.row(0)[1].hot)
			p.global_position = s.to_global(s.row(0)[1].position + Vector3(0.6, 0, 1.6))
		"fight":
			s._clear_brood()
			s.round_i = 2
			s._open_round()
			p.global_position = s.to_global(Vector3(-1, 0, 4.6))
		"mother":
			s._clear_brood()
			s.lines.clear()
			s.phase = &"tell"
			s._t = 0.1
			p.global_position = s.to_global(Vector3(1.5, 0, 10.5))
		"end":
			if s.state == CrucibleTrial.State.RUNNING:
				s.finish(2)
			p.global_position = s.to_global(s.chest_at + Vector3(1.8, 0, -1.0))
