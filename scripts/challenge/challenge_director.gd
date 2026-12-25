class_name ChallengeDirector
extends Node
## Runs one Challenge Run in the world (step 545, GDD 24): its clock and splits, the ember, the weapon that turns, and the end.
## TestArena adds it only when the creature carries a run, and tells it about kills, bosses and knock-outs; nothing here
## exists in the story.

const LOW_EMBER := 15.0
const NEAR := 30.0               # an enemy within this many metres is hunting you, for the ember
const TURN_WARN := 5.0
const RESULT_AFTER := 3.2        # s from the last blow to the result, so the fall is seen
const FLASH := 7.0               # s a split stays on the panel

var run: ChallengeRun
var arena: Node3D
var panel: ChallengeHud
var result: ChallengeResult
var rng := RandomNumberGenerator.new()
## What the panel shows of the last split: {"name", "time", "delta" (NAN without a best), "gold", "t"}.
var flash := {}
var _best := {}
var _last_us := 0
var _armed := false              # every button has been let go once since the run opened
var _from := Vector3.INF
var _beat := 0
var _end_t := -1.0
var _ending := {}


func setup(p_run: ChallengeRun, p_arena: Node3D) -> void:
	run = p_run
	arena = p_arena
	process_mode = Node.PROCESS_MODE_ALWAYS   # the clock runs through menus; whatever belongs to the world asks for itself
	rng.randomize()
	_best = ChallengeRecords.best(run.key())
	panel = ChallengeHud.new()
	panel.setup(self)
	arena.hud.set_run_panel(panel)


func _ready() -> void:
	_last_us = Time.get_ticks_usec()


func best_split(id: StringName) -> float:
	return float((_best.get("splits", {}) as Dictionary).get(String(id), NAN))


func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()   # the real clock: hitstop and slow motion never bend a time
	var real := (now - _last_us) / 1000000.0
	_last_us = now
	if not run.started:
		_wait_for_you()
	var stopped := get_tree().paused
	run.tick(real, ScreenTransition.covering, stopped)
	for s in run.mark(arena.progress):
		_split(s)
	if not flash.is_empty():
		flash.t -= delta
		if flash.t <= 0.0:
			flash = {}
	if run.state == ChallengeRun.State.RUNNING:
		if run.at_finish():
			win()
		elif not stopped and run.started:
			world_tick(delta)
	elif _end_t > 0.0 and not stopped:
		_end_t -= delta
		if _end_t <= 0.0:
			_show_result()


## The clock starts with your first move or button, not with the last press on the title screen.
func _wait_for_you() -> void:
	var p: PlayerController = arena.player
	if not is_instance_valid(p) or ScreenTransition.covering:
		return
	if _from == Vector3.INF:
		_from = p.global_position
	var pressing := Input.is_anything_pressed()
	_armed = _armed or not pressing
	var d := p.global_position - _from
	if (_armed and pressing) or Vector2(d.x, d.z).length() > 0.3:
		run.started = true


func _split(s: Dictionary) -> void:
	var gold := ChallengeRecords.gold(run)
	var had := best_split(s.id)
	flash = {"name": ChallengeRules.split_name(s.id), "time": s.time, "delta": s.time - had, "gold": gold, "t": FLASH}
	if not run.at_finish():
		Sfx.ui("ui_start" if gold else "ui_confirm", -4.0)


# --- The rules that need the world ----------------------------------------------------------------

## The ember and the turning weapon: only out in the world, only while it moves. Public so tests can step it.
func world_tick(delta: float) -> void:
	var p: PlayerController = arena.player
	if arena.zone == "camp":
		if run.has(&"ember"):
			run.feed(delta * 30.0)   # the camp's fires
		return
	if not is_instance_valid(p) or p.is_dead() or ScreenTransition.covering:
		return
	if run.has(&"ember"):
		_burn(delta * (1.0 if _hunted(p) else ChallengeRun.EMBER_CALM), p)
	if run.has(&"fickle"):
		_turn(delta, p)


func _hunted(p: PlayerController) -> bool:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and not e.is_dead() and e.global_position.distance_squared_to(p.global_position) < NEAR * NEAR:
			return true
	return false


func _burn(by: float, p: PlayerController) -> void:
	run.feed(-by)
	if run.ember <= 0.0:
		run.ember = 0.0
		arena.hud.message("Your ember has gone out.", 5.0, true)
		p.receive({"damage": ceili(p.hp + p.barrier) * 4 + 1, "crit": false, "blocked": false, "dot": true, "hazard": true, "ember": true})
		return
	var beat := ceili(run.ember) if run.ember <= LOW_EMBER * 0.5 else -1
	if beat != _beat and beat > 0:
		Sfx.ui("ui_move", -5.0)
	_beat = beat


func _turn(delta: float, p: PlayerController) -> void:
	run.fickle -= delta
	if run.fickle > 0.0 or p._swing_cd > 0.0 or p._cast_lock > 0.0 or p.guarding:
		return   # never in the middle of a blow
	run.fickle = ChallengeRun.FICKLE_EVERY
	turn_weapon(p)


func turn_weapon(p: PlayerController) -> bool:
	var pr := p.progress
	var old := pr.equipment.weapon
	var g := run.next_weapon(pr, rng)
	if g == null or old == null:
		return false
	for c in old.unsocket_all():
		pr.inventory.add_chip(c)
	var at := WeaponFavourites.slot_of(pr, old)
	pr.inventory.remove_gear(old)
	pr.inventory.gear.append(g)   # it takes the old one's place, full bag or not
	if at >= 0:
		pr.fav_weapons[at] = g
	run.turning = g
	var ok := p.equip_weapon(g)
	run.turning = null
	Sfx.play("whoosh", WorldPos.of(p) + Vector3(0, 1, 0), -4.0, 0.8, true)
	p.popup_text(g.display_name(), Color(1.0, 0.85, 0.4))
	return ok


# --- What the arena reports -------------------------------------------------------------------------

func on_track(e: Enemy) -> void:
	if run.has(&"ember") and ChallengeRun.EMBER_BOSS.has(e.boss_rank) and not e.damaged.is_connected(_on_boss_hurt):
		e.damaged.connect(_on_boss_hurt)


## A boss is worth a fixed amount of flame, paid out by the share of its HP each blow takes.
func _on_boss_hurt(who: Combatant, r: Dictionary) -> void:
	var worth: float = ChallengeRun.EMBER_BOSS.get((who as Enemy).boss_rank, 0.0)
	run.feed(worth * clampf(float(r.get("damage", 0)) / maxf(who.max_hp, 1.0), 0.0, 1.0))


func on_kill(e: Enemy) -> void:
	if run.has(&"ember") and e.boss_rank == "" and e.reward_mult > 0.0:
		run.feed(ChallengeRun.EMBER_KILL[clampi(e.variant, 0, 3)])


## A knock-out. True if it ended the run (the arena then brings nobody back).
func on_knocked_out() -> bool:
	if run.state != ChallengeRun.State.RUNNING:
		return true   # already won or lost: only the result is left
	run.knockouts += 1
	run.ember = maxf(run.ember, ChallengeRun.EMBER_WAKE)
	if not run.has(&"one_life"):
		return false
	lose()
	return true


# --- The end ----------------------------------------------------------------------------------------

func win() -> void:
	run.state = ChallengeRun.State.DONE
	var had := Coats.ALL.keys().filter(func(id): return Coats.owns(arena.progress, id))
	_ending = ChallengeRecords.finish(run, arena.progress)
	_ending["coats"] = Coats.ALL.keys().filter(func(id): return Coats.ALL[id][2] is Dictionary and Coats.owns(arena.progress, id) and not id in had)
	_close("RUN COMPLETE")
	arena._stinger(&"cleared")


func lose() -> void:
	run.state = ChallengeRun.State.OVER
	ChallengeRecords.fall(run)
	_ending = {"new_best": false, "previous": _best}
	_close("RUN OVER")


## The run's save goes at once: a finished or lost run can't be loaded again.
func _close(banner: String) -> void:
	if arena.use_save:
		SaveService.erase(arena.save_path)
	arena.use_save = false
	arena.hud.banner(banner)
	_end_t = RESULT_AFTER


func _show_result() -> void:
	if arena.menu.is_open():
		arena.menu.close()
	arena.hud.banner("")
	result = ChallengeResult.new()
	result.setup(run, _ending, arena.progress)
	result.again.connect(func(): arena.restart_run())
	result.leave.connect(func(): arena.quit_to_title())
	arena.add_child(result)


## Given up from the menu: counted, then gone.
func give_up() -> void:
	if run.state == ChallengeRun.State.RUNNING:
		run.state = ChallengeRun.State.OVER
		ChallengeRecords.fall(run)
	if arena.use_save:
		SaveService.erase(arena.save_path)
	arena.use_save = false
