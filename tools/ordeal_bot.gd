extends SceneTree
## Step 572: plays the Ordeals of regions 2 to 4 for real (the scene, the buttons) and prints how each try went. (`ordeal_play.gd` is Saltmere's.)
##   $GODOT --headless --fixed-fps 60 --path . --script res://tools/ordeal_bot.gd -- region=gloamfen [style=play|mash|idle] [tries=20]
##       [mode=0] [level=0: the region's own] [weapon=Longblade] [form=] [seed=4] [react=0.45] [slip=0.12] [err=0.09] [miss=0.08]
## react: s the hand lags what it sees (someone who has just learned is slow); slip: how often it misjudges (a lantern, a circle, a jump);
## limit: s on the clock, in place of the Ordeal's own.
## err, miss: how far off a parry's press is, and the share of blows it doesn't answer (as ordeal_play.gd).
## With out=<png> (tools/sh/render.sh ordeal_bot region=gloamfen out=x.png) it saves pictures at `shots` seconds into the first try and as it is
## won (x_win.png); `landmark=1` saves the landmark from the track and quits; `cheat=1` never lets the bot be hurt (to see the end).

var arena: Node
var opt := {"region": "gloamfen", "style": "play", "tries": "1", "mode": "0", "level": "0", "weapon": "", "form": "", "seed": "4", "react": "0.45", "slip": "0.12",
	"err": "0.09", "miss": "0.08", "out": "", "shots": "3,14,30", "landmark": "0", "cheat": "0", "trace": "0"}
var frames := 0
var o: Ordeal
var t := 0.0
var rng := RandomNumberGenerator.new()
var shots: Array = []
var shot_n := 0
var tries := 0
var wins: Array = []
var ends := {}
var win_t := -1.0
var ending := false
var press := 0.0
var clock := 0.0
# what the hand believes, `react` s late
var _seen_t := 0.0
var _goal: Dictionary = {}
var _dodge := {}          # telegraph -> will it be stepped out of?
var _wrong := {}          # guardian -> a lantern it has mistaken for the right one
var _jump := 0.0
var _plan := -1.0
var _last_blow := -1.0
var _runner: JumpBot
var _leap := {}           # beams it has judged


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		opt[kv[0]] = kv[1]
	rng.seed = int(opt.seed)
	shots = Array(String(opt.shots).split(",")).map(func(x): return float(x))
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false
	arena.forced_field_hunt = 0
	arena.forced_field_events = ["", "", "", ""]
	arena.rng.seed = int(opt.seed)
	root.add_child(arena)
	process_frame.connect(func(): if o != null and o.state == Ordeal.State.RUN: _play(arena.player, root.get_process_delta_time()))


func _save(tag: String) -> void:
	if opt.out != "":
		root.get_texture().get_image().save_png(String(opt.out).replace(".png", "_%s.png" % tag))


func _physics_process(delta: float) -> bool:
	frames += 1
	clock += delta
	Reactions.clock_override = clock
	var pc: PlayerController = arena.player
	if frames == 2:
		var p: PlayerProgress = arena.progress
		var reg := RegionDef.by_key(opt.region)
		p.level = int(opt.level) if int(opt.level) > 0 else {"gloamfen": 14, "aetherworks": 40, "skyreach": 55}.get(opt.region, 14)
		if opt.form != "":
			p.form_id = StringName(opt.form)
		pc.setup(p, SliceContent.form(p.form_id))
		if opt.weapon != "":
			pc.equip_weapon(GearItem.of_weapon(SliceContent.weapon(opt.weapon)))
		arena.mode = int(opt.mode)
		if reg.unlock_after != &"" and not p.dungeon_records.has(reg.unlock_after):
			p.dungeon_records[reg.unlock_after] = {"best_time": 600.0, "best_mode": 0}
		arena.travel_to_region(pc, reg.id)
	if frames < 20:
		return false
	if o == null:
		if arena.field == null or arena.field.ordeal == null:
			print("no Ordeal here")
			return true
		o = arena.field.ordeal
		if opt.has("limit"):   # another clock, to try one
			o.limit = float(opt.limit)
		o.rng.seed = int(opt.seed)
		arena._place(pc, o.door_step() + Vector3(2.4 if opt.landmark == "1" else 0.0, 0, -2.6 if opt.landmark == "1" else 0.0))
		return false
	if opt.landmark == "1":
		if frames == 150:
			_save("landmark")
			arena.ask_ordeal(pc)
		if frames == 190:
			_save("ask")
			return true
		return false
	if not o.running():
		if ending:
			return true
		if frames == 90:
			o.over.connect(_over)
			if opt.trace == "1":
				pc.damaged.connect(func(_w, r): print("   %.1f hurt %s" % [t, r]))
			arena.enter_ordeal(pc, false)
		return false
	t += delta
	if opt.cheat == "1":
		pc.hp = pc.max_hp
	if shot_n < shots.size() and t >= shots[shot_n] and tries == 0:
		_save(str(shot_n))
		shot_n += 1
	if o.state == Ordeal.State.SHOWN and o._did_win:
		if win_t < 0.0:
			win_t = t
		elif win_t < INF and t > win_t + 2.0:
			_save("win")
			win_t = INF
	if opt.trace == "1" and frames % int(60.0 / float(opt.get("rate", "1"))) == 0:
		print("%.0f s hp %d goals %s %s at %s" % [t, pc.hp, o.hud_state().goals, o.hud_state().line, pc.global_position - o.arena_at])
		if _runner != null:
			print("      link %d %s vel %s" % [_on, _runner.phase, pc.velocity])
		if o is OrdealLights:
			for g in (o as OrdealLights).living():
				print("      husk at %s r %.2f far %.2f state %s covers %s quiet %.1f" % [g.global_position - o.arena_at, g.hit_radius(), _flat(pc.global_position, g.global_position).length(),
					Enemy.State.keys()[g._state], (o as OrdealLights).lanterns.map(func(l): return l.covers(g.global_position, g.hit_radius() * 0.3)), g._quiet])
	return false


# --- The hand ----------------------------------------------------------------------------------------

func _act(what: String) -> StringName:
	return PlayerInput.action(arena.player.player_id, what)


## Leans the stick toward `dir` (world, the camera looks north). ZERO lets go.
func _steer(dir: Vector3) -> void:
	for a in [["left", -dir.x], ["right", dir.x], ["up", -dir.z], ["down", dir.z]]:
		if a[1] > 0.05:
			Input.action_press(_act(a[0]), clampf(a[1], 0.0, 1.0))
		else:
			Input.action_release(_act(a[0]))


func _swing(delta: float) -> void:
	press -= delta
	if press <= 0.0:
		press = 0.24
		Input.action_press(_act("attack"))
	elif press < 0.14:
		Input.action_release(_act("attack"))


func _flat(a: Vector3, b: Vector3) -> Vector3:
	return Vector3(b.x - a.x, 0, b.z - a.z)


func _play(pc: PlayerController, delta: float) -> void:
	if opt.style == "idle":
		return
	if opt.style == "mash":   # runs at the nearest one and swings
		var g := _nearest(pc)
		if g != null:
			_steer(_flat(pc.global_position, g.global_position).normalized())
		_swing(delta)
		return
	if o is OrdealStarStair:
		_stair(pc, o as OrdealStarStair, delta)
	elif o is OrdealLights:
		_lights(pc, o as OrdealLights, delta)
	elif o is OrdealColdCore:
		_core(pc, o as OrdealColdCore, delta)


func _nearest(pc: PlayerController) -> OrdealGuardian:
	var best: OrdealGuardian = null
	if o is OrdealLights:
		for g in (o as OrdealLights).living():
			if best == null or _flat(pc.global_position, g.global_position).length() < _flat(pc.global_position, best.global_position).length():
				best = g
	return best


## Out of a filling red circle it means to leave (it misjudges some). ZERO: none.
func _step_out(pc: PlayerController) -> Vector3:
	for c in get_nodes_in_group("telegraphs"):
		if not c is AttackTelegraph or c.shape != AttackTelegraph.Shape.CIRCLE:
			continue
		if not _dodge.has(c):
			_dodge[c] = [rng.randf() > float(opt.slip) * 1.5, clock + float(opt.react)]
		var off := _flat(c.global_position, pc.global_position)
		if _dodge[c][0] and clock >= _dodge[c][1] and off.length() < c.radius + 0.7:
			return off.normalized() if off.length() > 0.1 else Vector3.RIGHT
	return Vector3.ZERO


## Leads a guardian to the lantern it lacks and strikes it there.
func _lights(pc: PlayerController, r: OrdealLights, delta: float) -> void:
	var out := _step_out(pc)
	if out != Vector3.ZERO:
		Input.action_release(_act("attack"))
		_steer(out)
		return
	_seen_t -= delta
	if _seen_t <= 0.0:   # looks again
		_seen_t = float(opt.react)
		_goal = _choose(pc, r)
	if _goal.is_empty() or not is_instance_valid(_goal.g) or _goal.g.is_dead():
		_steer(Vector3.ZERO)
		Input.action_release(_act("attack"))
		_goal = {}
		return
	var g: OrdealGuardian = _goal.g
	var l: OrdealLantern = _goal.l
	var reach := 9.0 if pc.weapon.ranged else 1.15 + g.hit_radius()
	var to := _flat(pc.global_position, g.global_position)
	if l.covers(g.global_position, g.hit_radius() * 0.3) and l.burning():
		if to.length() > reach:
			_steer(to.normalized())
		else:
			_steer(to.normalized() * (0.4 if to.length() > g.hit_radius() + 0.7 else 0.0))
			_swing(delta)
		return
	Input.action_release(_act("attack"))
	# Stand so the lantern is between them: it walks in after us.
	var side := _flat(g.global_position, l.global_position)
	side = side.normalized() if side.length() > 0.3 else Vector3.FORWARD
	var spot := l.global_position + side * 1.9
	var mid: Vector3 = (r as OrdealStarStair).centre((r as OrdealStarStair).isle) if r is OrdealStarStair else r.arena_at
	var in_off := _flat(mid, spot)
	if in_off.length() > r.ring_radius() - 0.8:
		spot = mid + in_off.normalized() * (r.ring_radius() - 0.8)
	var go := _flat(pc.global_position, spot)
	var way := go.normalized() if go.length() > 0.4 else Vector3.ZERO
	if way != Vector3.ZERO and to.length() < 3.2 and to.normalized().dot(way) > 0.5:   # it is in the way: round it
		way = (way + to.normalized().cross(Vector3.UP) * (1.0 if to.cross(way).y < 0.0 else -1.0) * 1.4).normalized()
	_steer(way)


# --- The Cold Core

var _on := -1             # the plate it runs from
var _lap := -1
var _wps: Array = []
var _hop := {}            # low fence -> does it see this pass coming, and how far off its jump is
var _hold_jump := 0.0
var _short := 0.0


## Seconds until a turning fence reaches `at` (its body's width off). Past it: a whole turn on.
func _until(f: LaserHazard, at: Vector3) -> float:
	var w := f.tip_speed * f.speed_mult / f.arm
	var d := at - o.arena_at
	var gap := angle_difference(f._sweeper_angle(f._t), atan2(d.z, d.x))
	var t0 := gap / w
	return t0 if t0 > 0.0 else t0 + TAU / absf(w)


# --- The Star Stair

var _block := 0.0


func _stair(pc: PlayerController, s: OrdealStarStair, delta: float) -> void:
	_block -= delta
	if s.crossing:
		Input.action_release(_act("block"))
		Input.action_release(_act("attack"))
		_cross(pc, s, delta)
		return
	_lap = -1
	var g := _nearest(pc)
	if g == null or not g.sealed:
		_plan = -1.0
		if _block <= 0.0:
			Input.action_release(_act("block"))
		if g == null:
			_steer(_flat(pc.global_position, s.centre(s.isle) + Vector3(0, 0, 2.5)) * 0.5)
			Input.action_release(_act("attack"))
		else:
			_lights(pc, s, delta)
		return
	Input.action_release(_act("attack"))
	var to := _flat(pc.global_position, g.global_position)
	_steer(to.normalized() * (0.7 if to.length() > 2.6 else 0.12))
	if g._state == Enemy.State.WINDUP:
		if _plan == -2.0:
			var lands: float = g._timer
			var late := lands > 0.85   # held a beat longer: someone who has just learned goes early
			_plan = -1.0 if rng.randf() < float(opt.miss) else clock + lands - Tuning.PARRY_WINDOW * 0.5 + rng.randfn(0.0, float(opt.err)) - (rng.randf_range(0.0, 0.32) * float(opt.react) / 0.45 if late else 0.0)
	else:
		_plan = -2.0
	if _plan > 0.0 and clock >= _plan:
		_plan = -1.0
		_block = 0.3
		Input.action_press(_act("block"))
	elif _block <= 0.0:
		Input.action_release(_act("block"))


func _cross(pc: PlayerController, s: OrdealStarStair, delta: float) -> void:
	if not is_instance_valid(s.course):
		return
	if _runner == null or _lap != s.isle:
		_runner = JumpBot.new()
		_lap = s.isle
		_wps = s.course.bot_waypoints()
		_on = 0
		Input.action_release(_act("jump"))
		_seen_t = 1.8
	var walk := func(_p, at: Vector3): _steer(_flat(pc.global_position, at).normalized() * 0.7)
	if _runner.phase in ["run", "air"]:
		_steer(Vector3.ZERO)
		if _short > 0.0 and _runner.phase == "air":
			_short -= delta
			return
		_runner.step(pc, _wps[_on], delta, walk)
		return
	for i in s.course.platforms.size():
		if pc.is_on_floor() and s.course.platforms[i].holds(pc.global_position):
			if i == s.course.platforms.size() - 1:
				_steer(Vector3.FORWARD)
				return
			for k in s.course.links.size():
				if s.course.links[k].from == i:
					_on = k
	_runner.rewind = false
	_seen_t -= delta
	if _seen_t > 0.0 and s.course.platforms[s.course.links[_on].from].kind == JumpPlatform.Kind.STATIC:
		_steer(Vector3.ZERO)
		return
	var was := _runner.phase
	if was == "wait":
		_steer(Vector3.ZERO)
	_runner.step(pc, _wps[_on], delta, walk)
	if was == "wait" and _runner.phase == "run":
		_seen_t = float(opt.react) * rng.randf_range(0.5, 1.0)
		_short = 0.5 if rng.randf() < float(opt.slip) * 0.5 else 0.0


func _core(pc: PlayerController, c: OrdealColdCore, delta: float) -> void:
	if not is_instance_valid(c.course):
		return
	if _runner == null or _lap != c.lap:
		_runner = JumpBot.new()
		_lap = c.lap
		_wps = c.course.bot_waypoints()
		_on = 0
		Input.action_release(_act("jump"))
		_seen_t = 1.0      # the new ring is still rising
	_hold_jump -= delta
	if _hold_jump <= 0.0 and _hold_jump > -1.0 and not _runner.phase in ["run", "air"]:
		Input.action_release(_act("jump"))
	var walk := func(_p, at: Vector3): _steer(_flat(pc.global_position, at).normalized() * 0.7)
	if _runner.phase in ["run", "air"]:
		_steer(Vector3.ZERO)
		if _short > 0.0 and _runner.phase == "air":   # a jump it misjudged: nothing carries it over
			_short -= delta
			return
		_runner.step(pc, _wps[_on], delta, walk)
		return
	for i in c.course.platforms.size():   # where it stands now
		if pc.is_on_floor() and c.course.platforms[i].holds(pc.global_position):
			for k in c.course.links.size():
				if c.course.links[k].from == i:
					_on = k
	_runner.rewind = false
	if not pc.is_on_floor():
		_steer(Vector3.ZERO)
		return
	var l: Dictionary = c.course.links[_on]
	var high: bool = c.course.platforms[l.from].position.y > 0.4
	var next: Vector3 = _wps[_on].to
	var here := INF
	var there := INF
	for f in c.fences:
		if not f.low:
			continue
		var t0 := _until(f, pc.global_position)
		if t0 < here:
			here = t0
			if not _hop.has(f) or t0 > 1.5:
				_hop[f] = [rng.randf() > float(opt.slip), rng.randfn(0.0, float(opt.err))]
			if not high and t0 < 0.24 + _hop[f][1] and _hop[f][0] and _hold_jump <= 0.0:
				Input.action_press(_act("jump"))
				_hold_jump = 0.35
				_steer(Vector3.ZERO)
				return
		if c.course.platforms[l.to].position.y < 0.4:
			there = minf(there, _until(f, next))
	var chased := c.chaser != null and _until(c.chaser, pc.global_position) < 1.6
	var unsteady: bool = c.course.platforms[l.from].kind != JumpPlatform.Kind.STATIC
	if not chased and not unsteady and ((here < 0.75 and not high) or (there > 0.45 and there < 1.25)):   # let it pass first
		_steer(Vector3.ZERO)
		_seen_t = float(opt.react)
		return
	_seen_t -= delta
	if _seen_t > 0.0 and (not unsteady or _on == 0):
		_steer(Vector3.ZERO)
		return
	var was := _runner.phase
	if was == "wait":
		_steer(Vector3.ZERO)
	_runner.step(pc, _wps[_on], delta, walk)
	if was == "wait" and _runner.phase == "run":
		_seen_t = float(opt.react) * rng.randf_range(0.5, 1.0)
		_short = 0.5 if rng.randf() < float(opt.slip) * 0.5 else 0.0


func _choose(pc: PlayerController, r: OrdealLights) -> Dictionary:
	var best := {}
	var least := INF
	for g in r.living():
		if g.is_done() or g.sealed or g._state == Enemy.State.EMERGE:
			continue
		var need: int = g.lacks()
		for l in r.lanterns:
			var right: bool = l.status in g.pair() and (need < 0 or l.status == need)
			var cost := _flat(g.global_position, l.global_position).length() + _flat(pc.global_position, g.global_position).length() * 0.5
			if not right:
				continue
			cost += l.dark * 3.0 - (12.0 if need >= 0 else 0.0)
			if cost < least:
				least = cost
				best = {"g": g, "l": l}
	if not best.is_empty() and rng.randf() < float(opt.slip) * 0.35:   # misreads which lantern
		best.l = r.lanterns[rng.randi() % r.lanterns.size()]
	return best


func _over(did_win: bool, why: String) -> void:
	tries += 1
	for a in ["left", "right", "up", "down", "attack", "block", "jump"]:
		Input.action_release(_act(a))
	var s := o.hud_state()
	print("TRY %d %s mode=%s %s: %s%s at %.0f s, goals %s, hp %s" % [tries, opt.region, opt.mode, arena.player.weapon.family, "WON" if did_win else "lost",
		"" if did_win else " (%s)" % why, t - Tuning.ORDEAL_WIN_SHOW if did_win else t, s.goals, o.get("counts")])
	if did_win:
		wins.append(roundi(t - Tuning.ORDEAL_WIN_SHOW))
	else:
		var k := "%s after %d" % [why, s.goals[0]]
		ends[k] = int(ends.get(k, 0)) + 1
	if tries >= int(opt.tries):
		print("TOTAL %s style=%s react=%s slip=%s err=%s miss=%s mode=%s weapon=%s: won %d of %d, in %s s; lost %s" % [opt.region, opt.style, opt.react, opt.slip,
			opt.err, opt.miss, opt.mode, arena.player.weapon.family, wins.size(), tries, wins, ends])
		ending = true
		return
	t = 0.0
	win_t = INF
	_goal = {}
	_dodge.clear()
	_leap.clear()
	_plan = -1.0
	_last_blow = -1.0
	(func():
		arena.menu.close()
		arena.enter_ordeal(arena.player, false)).call_deferred()
