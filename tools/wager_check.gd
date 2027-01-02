extends SceneTree
## Plays The Long Wager (GDD 23) in the real game scene: in from the camp's table, a run of waves with every
## modifier taken, cash out, then a second run lost on purpose. Prints each wave and "WAGER CHECK: n problems".
## The bot kills one enemy about every KILL_EVERY s (the player's own damage isn't measured) and walks a ring.
##   godot --headless --path . --script res://tools/wager_check.gd            (the check; about 2 minutes)
##   tools/sh/render.sh wager_check out_dir                                    (the same, saving PNGs on the way)
## Never touches the player's save.

const WAVES := 10   # the prize and the relic join the pot at 10 on Normal (step 736)
const KILL_EVERY := 0.55
const MAX_SECONDS := 900.0

var arena: Node
var out_dir := ""
var t := 0.0
var step := 0
var step_t := 0.0
var kill_t := 0.0
var problems: Array[String] = []
var seen := {}               # what the run was seen to do
var shots := {}
var most_alive := 0
var wave_t := 0.0
var marks_before := 0
var god := true
var stand := 0.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
		DirAccess.make_dir_recursive_absolute(out_dir)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false
	root.add_child(arena)


func _bad(text: String) -> void:
	problems.append(text)
	print("PROBLEM: ", text)


func _next() -> void:
	step += 1
	step_t = 0.0


func _shot(nm: String) -> void:
	if out_dir == "" or shots.has(nm):
		return
	shots[nm] = true
	root.get_texture().get_image().save_png(out_dir.path_join(nm + ".png"))
	print("shot ", nm)


func _process(delta: float) -> bool:
	if not is_instance_valid(arena.player):
		return false
	t += delta
	step_t += delta
	var p: PlayerController = arena.player
	if t > MAX_SECONDS:
		_bad("ran out of time at step %d" % step)
		return _finish()
	if god and not p.is_dead():
		p.hp = p.max_hp   # several blows can land in one frame: from 70% that killed the bot about once in 20 runs (step 609)
	if step in [3, 4, 6] and arena.wager == null:
		_bad("the run ended by itself at step %d, %.0f s into a wave: knocked out?" % [step, wave_t])
		return _finish()
	match step:
		0:
			if step_t < 1.0:
				return false
			p.progress.level = 60
			p.recompute_stats(true)
			if arena.enter_wager(p, Enums.Mode.NORMAL):
				_bad("the wager opened before the Sovereign fell")
			p.progress.add_kill(&"zenith_sovereign")
			arena.camp.apply_progress(p.progress)   # the table sleeps until the camp sees the wager is open, as after a real fight
			p.global_position = FrontierCamp.ORIGIN + FrontierCamp.HOOKS["wager"] + Vector3(0, 0.1, -2.4)
			p.snap_visual()
			_next()
		1:
			if step_t < 1.5:
				return false
			if not arena._nearest_interactable(p) is WagerTable:
				_bad("the camp's table is out of reach")
			_shot("camp")
			arena._on_interact(p)
			_next()
		2:
			if step_t < 0.8:
				return false
			if not arena.menu.is_open():
				_bad("the table opened no page")
			_shot("page")
			arena.menu.close()
			marks_before = p.progress.wagermarks
			WagerSpoils.pledge_prize(p.progress, "wfam:Rapier")
			WagerSpoils.pledge_relic(p.progress, "second_shadow")
			if not arena.enter_wager(p, Enums.Mode.NORMAL):
				_bad("could not enter")
				return _finish()
			_next()
		3:
			_play(p, delta)
			var w: WagerArena = arena.wager
			if w.run.state == WagerRun.State.BREAK and wave_t > 0.0:
				print("wave %d cleared in %.0f s  %s  pot %d  most alive %d" % [w.run.wave, wave_t, w.recipe, w.run.pot, most_alive])
				wave_t = 0.0
				step_t = 0.0
			elif w.run.state == WagerRun.State.BREAK and step_t > 1.2:
				if w.run.wave == 1:
					_shot("break")
					if arena.score.area != &"wager" or arena.ambience.area != &"spire":   # step 592
						_bad("the wager plays the score %s over %s" % [arena.score.area, arena.ambience.area])
				if p.progress.wager_pending.get("pot", 0) != w.run.pot:
					_bad("the pot is not in the save at the break")
				p.global_position = w.global_position + Vector3(0, 0.1, 2.4)
				p.snap_visual()
				if arena._nearest_interactable(p) != w.table:
					_bad("the arena's table is out of reach")
				arena._on_interact(p)
				_next()
		4:
			if step_t < 0.6:
				return false
			var w: WagerArena = arena.wager
			if not arena.menu.is_open():
				_bad("no offer page")
			if w.run.wave in [1, 6, WAVES]:
				_shot("offers_%d" % w.run.wave)
			arena.menu.close()
			if w.run.wave >= WAVES:
				var pot := w.run.pot
				if w.run.prize.item == null or not w.run.relic_in:
					_bad("wave %d: the prize and the relic should be in the pot (%s)" % [WAVES, w.run.relic_text()])
				seen["prize"] = w.run.prize.item
				arena.cash_out_wager()
				seen["pot"] = pot
				_next()
				return false
			arena.push_wager(_fresh_offer(w.run))
			if not p.progress.wager_pending.is_empty():
				_bad("the pot stayed in the save after a push")
			step = 3
		5:
			if step_t < 3.0:
				return false
			if arena.in_wager() or arena.region != &"" or arena.zone != "camp":
				_bad("not back in camp after cashing out")
			if arena.score.area != &"":
				_bad("the wager's score followed the player home")
			if p.progress.wagermarks - marks_before != seen.pot:
				_bad("cashed out %d, got %d" % [seen.pot, p.progress.wagermarks - marks_before])
			if not p.progress.inventory.gear.has(seen.get("prize")) or not WagerSpoils.find(&"second_shadow").owned_by(p.progress):
				_bad("the prize or the relic did not come home")
			if not arena.camp.wager_cup.visible or arena.camp.wager_cup.tier != 1:
				_bad("no silver cup in camp after wave %d" % WAVES)
			if p.progress.wager_best[0] != WAVES:
				_bad("best wave %d" % p.progress.wager_best[0])
			if p.disks_left != -1 or p.statuses.run_weaken != 1.0:
				_bad("the run left a mark on the player")
			for n in ["tide", "crown", "weakened", "cleansed", "thief", "storm", "collapse", "shadow"]:
				if not seen.has(n):
					_bad("never saw: %s" % n)
			marks_before = p.progress.wagermarks
			p.progress.shards_carried = 500
			arena.enter_wager(p, Enums.Mode.NIGHTMARE)
			if arena.in_wager():
				_bad("a locked mode let you in")
			arena.enter_wager(p, Enums.Mode.NORMAL)
			_next()
		6:   # the second run: one wave, a push, then a fall
			_play(p, delta)
			var w: WagerArena = arena.wager
			if w.run.state == WagerRun.State.BREAK:
				arena.push_wager(w.run.offers[0])
				_next()
		7:
			if step_t < 4.0:
				return false
			god = false
			p.receive({"damage": p.max_hp * 50.0, "crit": false, "blocked": false, "dot": false})
			_next()
		8:
			if step_t > 1.0:
				_shot("fall")
			if step_t < 9.0:
				return false
			if arena.in_wager() or arena.zone != "camp" or p.is_dead():
				_bad("not back on your feet in camp after a fall")
			if p.progress.wagermarks != marks_before:
				_bad("a lost run paid")
			if p.progress.shards_carried < 500:
				_bad("a fall in the wager cost shards")
			if not arena.travel_to_region(p, SaltmereFlats.ID):
				_bad("the portal is shut after a run")
			return _finish()
	return false


## One modifier not yet carried, so the run meets all six; else the last offer.
func _fresh_offer(run: WagerRun) -> StringName:
	for id in run.offers:
		if run.rank(id) == 0:
			return id
	return run.offers[-1]


func _play(p: PlayerController, delta: float) -> void:
	var w: WagerArena = arena.wager
	if w.run.state != WagerRun.State.FIGHT:
		return
	wave_t += delta
	kill_t += delta
	most_alive = maxi(most_alive, w.alive())
	if wave_t > 120.0:
		_bad("wave %d (%s) stuck: %s" % [w.run.wave, w.recipe, w.living().map(func(e): return "%s at %s" % [e.kind, e.global_position - w.global_position])])
		for e in w.living():
			e.receive({"damage": 1e12, "crit": false, "blocked": false, "dot": true}, p)
		wave_t = 1.0
	_watch(w, p)
	# Walk a ring; now and then stand still (the shadow), or go to the well.
	stand = fmod(wave_t, 14.0)
	var goal := w.global_position + Vector3(cos(t * 0.75), 0, sin(t * 0.75)) * 7.0
	var weak: WagerWeakening = w.effects.get(&"weakening_kills")
	if weak and weak.kills >= 3:
		goal = weak.well
	if stand < 9.0 or (weak and weak.kills >= 3):
		var d := goal - p.global_position
		d.y = 0.0
		p.global_position += d.limit_length(6.0 * delta)
	if kill_t >= KILL_EVERY and wave_t > (9.0 if w.run.wave > 1 else 3.0):
		kill_t = 0.0
		var l := w.living()
		var thief := l.filter(func(e): return e is WagerThief)
		if not thief.is_empty() and thief[0].fleeing and thief[0].clock > 2.0:
			l = thief
		else:
			l = l.filter(func(e): return not e is WagerThief)
		if not l.is_empty():
			# Any of them in turn: a commander can't be hurt while its Warden stands.
			l[randi() % l.size()].receive({"damage": 1e12, "crit": false, "blocked": false, "dot": true}, p)


## Notes what each modifier was seen to do, and shoots it.
func _watch(w: WagerArena, p: PlayerController) -> void:
	for id in w.effects:
		var fx: WagerEffect = w.effects[id]
		if fx is WagerTide and fx.radius > 7.0:
			seen["tide"] = true
			_shot("tide")
		elif fx is WagerCrown and is_instance_valid(fx.king) and w.living().size() > 4:
			seen["crown"] = true
			_shot("crown")
		elif fx is WagerWeakening:
			if fx.kills >= 2:
				seen["weakened"] = true
				_shot("weakening")
			elif seen.has("weakened") and fx.kills == 0:
				seen["cleansed"] = true
		elif fx is WagerPickpocket and fx.held > 0:
			seen["thief"] = true
			_shot("thief")
		elif fx is WagerStorms:
			if fx.storms.size() >= 2 and is_instance_valid(fx.storms[0]) and fx.storms[0].is_up():
				seen["storm"] = true
				_shot("storm")
				# They only meet by luck on the bot's ring (one run in three never did): bring the second to the first.
				if fx.collapsed == 0 and wave_t > 6.0 and fx.storms[1].is_up():
					fx.storms[1].global_position = fx.storms[0].global_position + Vector3(0.5, 0, 0)
			if fx.collapsed > 0:
				seen["collapse"] = true
		elif fx is WagerShadow and is_instance_valid(fx.ghost) and fx.ghost.visible and fx.clock > fx.delay() + 1.5:
			seen["shadow"] = true
			_shot("shadow")
	if w.effects.size() == 6 and wave_t > 8.0:
		_shot("all_six")
	if absf(p.global_position.x - w.global_position.x) > WagerArena.HALF or absf(p.global_position.z - w.global_position.z) > WagerArena.HALF:
		_bad("the player is outside the walls")


func _finish() -> bool:
	print("WAGER CHECK: %d problems, %.0f s of play" % [problems.size(), t])
	quit(1 if not problems.is_empty() else 0)
	return true
