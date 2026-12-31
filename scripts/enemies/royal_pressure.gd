class_name RoyalPressure
extends RefCounted
## Step 360 (owner's playtest: "all three in 15 seconds each"; GDD 18 "The Royals' pressure"): what the three Royals share so a
## strong build still meets the whole fight. The boss owns one, feeds it (move_done, phase_began, toppled) and ticks it.
## The Zenith Sovereign uses the hold and the topple rule alone (no kinds = no guards, no circles; a "move" is a whole cycle);
## its phase 1 warband (step 366) is its own call, kept in `adds` so `clear` takes it away.
## - The hold: HP can't pass the end of a phase until the boss has finished Tuning.RP_PHASE_MOVES moves in it, and never passes
##   more than one threshold at a time. While held it wears the blue shell and blows say "Unbroken".
## - No chained topples: the break gauge stays empty until RP_TOPPLE_MOVES moves after a topple.
## - Adds: a few regular guards every RP_ADD_CD s and at each phase, never more than RP_ADD_MAX alive. They pay nothing and
##   go when the Royal falls.
## - Star-strikes: a red circle under each player where they stand, RP_STRIKE_COUNT[phase] in a row; so no spot is safe for long.
##   They stop in a topple and a roar (from before the boss arena standard, GDD 18, which wants
##   half pace there: unchanged until the owner has judged it on Klaxon and Vesper, step 663), and while the boss says a spot must be held (strikes_ok: Glare's shade).

var boss: Enemy
var kinds: Array = []
var element: int = Enums.Element.NEUTRAL
var phase_moves := 0
var hold_moves: int = Tuning.RP_PHASE_MOVES   # moves a phase must see; fewer against a Fault's clock (FaultWardens)
var since_topple := 99
var adds: Array[BossAdds] = []
var calls := 0          # add waves called (tests, tools)
var strikes := 0        # circles laid
var _add_t := Tuning.RP_ADD_FIRST
var _strike_t := Tuning.RP_STRIKE_FIRST
var _chain := 0
var _chain_t := 0.0
var _circles: Array = []
var _ping_t := 0.0


func _init(p_boss: Enemy, p_kinds: Array, p_element: int) -> void:
	boss = p_boss
	kinds = p_kinds
	element = p_element


# --- What the boss reports --------------------------------------------------------------------------------

func move_done() -> void:
	phase_moves += 1
	since_topple += 1
	if not holding():
		_drop_shell()


func phase_began() -> void:
	phase_moves = 0
	_drop_shell()
	_add_t = minf(_add_t, Tuning.RP_ADD_PHASE)


func toppled() -> void:
	since_topple = 0
	_chain = 0
	clear_strikes()


# --- The hold ---------------------------------------------------------------------------------------------

func gauge_open() -> bool:
	return since_topple >= Tuning.RP_TOPPLE_MOVES


## The HP a blow can't take it below right now. A point above a threshold until the phase's moves are done, so the phase can't
## turn early; then the threshold after it, so one great blow never skips a phase.
func hp_floor() -> float:
	var next: int = boss.phase if phase_moves < hold_moves else boss.phase + 1
	if next < boss.PHASE_HP.size():
		return boss.max_hp * float(boss.PHASE_HP[next]) + 1.0
	return boss.max_hp * Tuning.RP_LAST_HOLD if next == boss.PHASE_HP.size() else 0.0


func holding() -> bool:
	return phase_moves < hold_moves and boss.hp <= hp_floor() + 0.5


## A held Royal attacks at once: the quiet between its moves shrinks, so the hold is short and dangerous.
func gap_share() -> float:
	return Tuning.RP_HELD_GAP if holding() else 1.0


## A blow while it is held: true = it did nothing (the shell and the word say so).
func blocks(result: Dictionary) -> bool:
	if result.get("heal", false) or not holding():
		return false
	if boss.is_inside_tree():
		_raise_shell()
		if not result.get("dot", false) and _ping_t <= 0.0:
			_ping_t = 0.3
			boss.popup_text("Unbroken", Color(0.55, 0.8, 1.0))
			Sfx.play("ward_block", boss.global_position + Vector3(0, 1.2, 0), -4.0, boss.size_pitch())
	return true


func _raise_shell() -> void:
	if boss._shield_mesh != null or boss.body_mesh == null:
		return
	boss._build_shield_mesh()
	var r := maxf(boss.hit_radius() * 1.3, 1.0)
	boss._shield_mesh.scale = Vector3.ONE * r
	boss._shield_mesh.position.y = maxf(r * 0.8, boss._shield_mesh.position.y)


func _drop_shell() -> void:
	if boss._shield_mesh != null and boss.shield <= 0.0:
		boss._shield_mesh.queue_free()
		boss._shield_mesh = null


# --- Adds and star-strikes ----------------------------------------------------------------------------------

## `quiet`: the boss is down or roaring, so no new circle is laid.
func tick(delta: float, quiet: bool) -> void:
	if boss.is_dead() or not boss.is_inside_tree():
		return
	_ping_t = maxf(_ping_t - delta, 0.0)
	if kinds.is_empty():
		return   # the Zenith Sovereign (step 364): the hold only
	_add_t -= delta
	if _add_t <= 0.0:
		_add_t = Tuning.RP_ADD_CD
		_call_adds()
	if boss.hard != null and boss.hard.running():   # step 388: never on top of the extra attack, but the clock runs on
		_strike_t = maxf(_strike_t - delta, 0.3)
		return
	if quiet or not boss.strikes_ok():
		return
	if _chain > 0:
		_chain_t -= delta
		if _chain_t <= 0.0:
			_chain -= 1
			_chain_t = Tuning.RP_STRIKE_STEP
			_strike()
		return
	_strike_t -= delta
	if _strike_t <= 0.0:
		_strike_t = float(Tuning.RP_STRIKE_CD[boss.phase]) * SpireLeviathan.gap_mult(boss.mode)
		_chain = int(Tuning.RP_STRIKE_COUNT[boss.phase])
		_chain_t = 0.0


func adds_alive() -> int:
	adds = adds.filter(func(a): return is_instance_valid(a) and not a.is_queued_for_deletion())
	var n := 0
	for a in adds:
		n += a.alive()
	return n


func _call_adds() -> void:
	var n := mini(int(Tuning.RP_ADD_COUNT[boss.mode]), int(Tuning.RP_ADD_MAX[boss.mode]) - adds_alive())
	if n <= 0:
		return
	calls += 1
	var near: Vector3 = boss.target.global_position if is_instance_valid(boss.target) else boss.global_position
	var spots: Array = []
	var spin := boss.rng.randf() * TAU
	for i in n:
		var a := spin + TAU * i / n
		spots.append(boss.move_clamp(near + Vector3(cos(a), 0, sin(a)) * Tuning.RP_ADD_RING))
	adds.append(BossAdds.call_in(boss, kinds, n, Enums.Variant.NORMAL, "drop", Tuning.RP_ADD_RING, Tuning.RP_ADD_HP, spots, false))
	boss.popup_text("Guards!", Color(1.0, 0.7, 0.45))


func _strike() -> void:
	_circles = _circles.filter(func(c): return is_instance_valid(c))
	for p in boss.move_players():
		strikes += 1
		var at: Vector3 = p.global_position
		var t := AttackTelegraph.circle(boss.get_parent(), at, Tuning.RP_STRIKE_RADIUS, Tuning.RP_STRIKE_TELL)
		_circles.append(t)
		t.landed.connect(_land)
	Sfx.play("moon_chime", boss.global_position + Vector3(0, 3.0, 0), -6.0, 1.5)


func _land(at: Vector3, r: float) -> void:
	if not is_instance_valid(boss) or boss.is_dead() or not boss.is_inside_tree():
		return
	Sfx.play("slab_crack", at, -2.0, 1.3)
	ImpactFx.burst(boss.get_parent(), at + Vector3(0, 0.3, 0), Vector3.UP, Color(1.0, 0.8, 0.5), 10)
	for p in boss.move_players():
		if AttackTelegraph.point_in_circle(p.global_position, at, r, p.telegraph_margin()):
			boss.move_deal(p, Tuning.RP_STRIKE_BLOW, element, false)


func clear_strikes() -> void:
	for c in _circles:
		if is_instance_valid(c):
			c.queue_free()
	_circles.clear()


## The fight is over (or being reset): the circles and the guards go with it.
func clear() -> void:
	_chain = 0
	clear_strikes()
	for a in adds:
		if is_instance_valid(a):
			a.dismiss()
	adds.clear()
	_drop_shell()
