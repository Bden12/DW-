extends SceneTree
## Step 571: plays Saltmere's Ordeal, the Tide Bell, for real (the scene, the door, the block button) and prints how it went.
##   $GODOT --headless --fixed-fps 60 --path . --script res://tools/ordeal_play.gd -- [style=parry|hold|mash|idle] [err=0.05] [late=0]
##       [mode=0] [level=8] [tries=1] [seed=4]
## style parry: presses block as the next booked blow nears, `err` s off at random either way (a new player is off by more; `miss`= the
## share of blows they don't answer at all; `pull`= how far the last gap still sets their hand: 0.2 shifts a press by a fifth of the change); hold: the guard is up all the while; mash: a press every 0.35 s; idle: stands there.
## With out=<png> (tools/sh/render.sh ordeal_play style=parry out=x.png) it saves a picture at `shots` seconds into the try, x_0.png
## and so on, and x_win.png as it is won; `landmark=1` saves the landmark from the track and quits.

var arena: Node
var opt := {"style": "parry", "err": "0.05", "miss": "0", "pull": "0", "mode": "0", "level": "8", "tries": "1", "seed": "4", "out": "", "shots": "3,14,30", "landmark": "0"}
var frames := 0
var o: OrdealTideBell
var t := 0.0
var press := 0.0
var plan := -1.0
var last_blow := -1.0
var tries := 0
var rng := RandomNumberGenerator.new()
var shots: Array = []
var shot_n := 0
var marks: Array = []
var gaps: Array = []
var prev_bell := 0
var ending := false
var last_gap := -1.0
var ends := {}               # bells rung as a lost try ended -> how many
var wins: Array = []          # s each win took
var win_t := -1.0
var off: Array = []          # what landed: s after its booked moment (g: on the guard)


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
	# Buttons go down between ticks, as a real press does: Input counts one made inside a tick as new only on the next, too late to parry.
	process_frame.connect(func(): if o != null and o.state == Ordeal.State.RUN: _play(arena.player, root.get_process_delta_time()))


func _save(tag: String) -> void:
	if opt.out == "":
		return
	var img := root.get_texture().get_image()
	img.save_png(String(opt.out).replace(".png", "_%s.png" % tag))


func _physics_process(delta: float) -> bool:
	frames += 1
	var pc: PlayerController = arena.player
	if frames == 2:
		var p: PlayerProgress = arena.progress
		p.level = int(opt.level)
		pc.setup(p, SliceContent.form(p.form_id))
		arena.mode = int(opt.mode)
		arena.travel_to_region(pc, RegionDef.by_key("saltmere").id)
	if frames < 20:
		return false
	if o == null:
		o = arena.field.ordeal
		o.rng.seed = int(opt.seed)
		arena._place(pc, o.door_step() + Vector3(1.5 if opt.landmark == "1" else 0.0, 0, 3.0 if opt.landmark == "1" else 0.0))
		return false
	if opt.landmark == "1":
		if frames == 150:
			_save("landmark")
			arena.ask_ordeal(pc)
		if frames == 200:
			_save("ask")
			return true
		return false
	if not o.running():
		if ending:
			return true
		if frames == 90:
			arena.enter_ordeal(pc, false)
			o.over.connect(_over)
			pc.damaged.connect(func(_w, r):
				if off.size() < 12 and not o._calls.is_empty():
					off.append("%.2f%s" % [GroupTactics.now() - o._calls[0].at, "g" if r.get("guarded", false) else ""]))
		return false
	t += delta
	if shot_n < shots.size() and t >= shots[shot_n]:
		_save(str(shot_n))
		shot_n += 1
	if o.bell > prev_bell:
		prev_bell = o.bell
		marks.append("%.0f" % t)
	if o.state == Ordeal.State.SHOWN and o._did_win:
		if win_t < 0.0:
			win_t = t
		elif win_t < INF and t > win_t + 2.6:
			_save("win")
			win_t = INF
	return false


func _play(pc: PlayerController, delta: float) -> void:
	var act := PlayerInput.action(pc.player_id, "block")
	press -= delta
	match opt.style:
		"hold":
			Input.action_press(act)
		"mash":
			if press <= 0.0:
				press = 0.35
				Input.action_press(act)
			elif press < 0.2:
				Input.action_release(act)
		"parry":
			var now := GroupTactics.now()
			for c in o._calls:
				if c.begun and c.at > now and c.at > last_blow + 0.05:
					var gap: float = c.at - last_blow
					if last_blow > 0.0:
						gaps.append(gap)
					var drag := clampf(last_gap - gap, -0.8, 0.8) * float(opt.pull) if last_gap > 0.0 and gap < 2.5 else 0.0
					last_gap = gap if last_blow > 0.0 and gap < 2.5 else -1.0
					last_blow = c.at
					plan = -1.0 if rng.randf() < float(opt.miss) else c.at - Tuning.PARRY_WINDOW * 0.5 + rng.randfn(0.0, float(opt.err)) + drag
			if plan > 0.0 and now >= plan:
				plan = -1.0
				press = 0.32   # letting go closes the window, so a parry is a short hold
				Input.action_press(act)
			elif press <= 0.0:
				Input.action_release(act)


func _over(did_win: bool, why: String) -> void:
	tries += 1
	Input.action_release(PlayerInput.action(arena.player.player_id, "block"))
	gaps.sort()
	print("landed off the beat: ", ", ".join(off))
	print("ORDEAL style=%s err=%s mode=%s: %s%s in %.0f s, bells %d at [%s], best chain %d, %s, gaps %s..%s, points %d, hp back %d/%d" % [opt.style, opt.err, opt.mode,
		"WON" if did_win else "lost", "" if did_win else " (%s)" % why, t, o.bell, ", ".join(marks), o.best, o.counts,
		"%.2f" % gaps[0] if gaps else "-", "%.2f" % gaps[-1] if gaps else "-", Ordeals.points(arena.progress), arena.player.hp, arena.player.max_hp])
	if did_win:
		wins.append(roundi(t))
	else:
		ends[o.bell] = int(ends.get(o.bell, 0)) + 1
	last_gap = -1.0
	if tries >= int(opt.tries):
		print("TOTAL style=%s err=%s miss=%s pull=%s mode=%s: won %d of %d, in %s s; lost with bells rung %s" % [opt.style, opt.err, opt.miss, opt.pull, opt.mode,
			wins.size(), tries, wins, ends])
		ending = true
		return
	t = 0.0
	prev_bell = 0
	marks.clear()
	gaps.clear()
	last_blow = -1.0
	plan = -1.0
	(func():
		arena.menu.close()
		arena.enter_ordeal(arena.player, false)).call_deferred()
