class_name Thornwarden
extends Enemy
## Mini-boss of Blightroot Hollow (step 149, plan row 136; GDD 08/09): a hulking root-clad warden in
## the Thornwarden's room (`B`), whose clearing drops the Rot Key (the room does it, BlightrootHollow).
## It stands rooted and turns slowly, so its back is a real place to stand. Its specials rotate:
##   Thorn lines - three red lines fan out along the floor toward you (THORN_TELL s), then thorns burst up them
##   Root ring   - a ring of red circles round it fills; roots grab whoever stands in one (Bind)
##   Uproot      - it tears free on a red line and charges down it (a real run), then sticks in the mud
##                 for Tuning.THORNWARDEN_STUCK s: the opening its own move makes (x1.5 damage, bark open)
## Bark armour: a blow or shot from its front arc (profile guard_arc) does Tuning.THORNWARDEN_BARK_MULT
## of its damage (the claw-guard hook in PlayerController.weapon_strike), unless it is stuck. The ring
## comes before the thorn lines and the charge, so a bind has run out before the charge's line shows.
## The call (playtest 3 E1, GDD 18 as amended): when the fight starts it roars (a held tell, ROAR_TELL s)
## and Tuning.THORNWARDEN_ELITES[mode] region-2 elites burrow up round it (BossAdds). They are the
## fight's pressure, not a gate: the room (so the Rot Key) is clear only when they are dead too.

const MOVES := ["roots", "thorns", "uproot"]
const THORN_TELL := 0.8
const THORN_FAN := 22.0          # degrees between the three lines
const THORN_LENGTH := 13.0
const THORN_WIDTH := 1.6
const RING_COUNT := 7
const RING_DISTANCE := 4.2
const RING_RADIUS := 1.5
const RING_TELL := 1.1
const UPROOT_TELL := 1.1
const ROAR_TELL := 1.2
const ADD_KINDS := ["Gloomtoad", "Rootstalker", "Sporewing", "Bogmarshal"]   # region 2 regular kinds

var _move_index := 1           # opens with thorns: thorns → uproot → roots, so a bind never feeds the charge
var stuck_t := 0.0               # > 0 while it is stuck in the mud after a charge
var stuck_count := 0             # tests and the bot: charges that ended stuck
var stuck_hits := 0              # tests and the bot: hits it took while stuck
var bark_hits := 0               # hits its bark caught
var _bark_say_t := 0.0
var called := false              # the elites have been called (once per fight)
var adds: BossAdds               # tests and the bot: the tracker of the called elites


func is_stuck() -> bool:
	return stuck_t > 0.0


## The bark guards its front arc unless it is stuck (or dead, or coming out of the ground).
func claw_guards(from: Vector3, _shot: bool = false) -> bool:
	if is_dead() or is_stuck() or _state == State.EMERGE:
		return false
	var to := from - global_position
	to.y = 0.0
	return to.length() < 0.05 or _facing_angle(to) <= float(profile.guard_arc) * 0.5


func claw_block(result: Dictionary) -> Dictionary:
	bark_hits += 1
	if _bark_say_t <= 0.0 and is_inside_tree():
		_bark_say_t = 1.5
		popup_text("Bark!", Color(0.75, 0.6, 0.4))   # a word as well as the bark's dull thud
	return super(result)


func modify_incoming(damage: float, result: Dictionary) -> float:
	damage = super(damage, result)
	if is_stuck() and not result.get("dot", false) and not result.get("heal", false):
		stuck_hits += 1
		return damage * Tuning.THORNWARDEN_OPEN_MULT
	return damage


func _physics_process(delta: float) -> void:
	super(delta)
	_bark_say_t = maxf(_bark_say_t - delta, 0.0)
	if not called and _state == State.MOVE and is_instance_valid(target) and is_inside_tree():
		_call_elites()
	if stuck_t > 0.0:
		stuck_t = maxf(stuck_t - delta, 0.0)


## The roar: a held tell (it stamps and bellows), then the elites burrow up round it.
func _call_elites() -> void:
	called = true
	_state = State.SPECIAL
	_timer = ROAR_TELL * windup_mult
	_special_cd = maxf(_special_cd, ROAR_TELL + 1.5)
	animate("tw_stamp", _timer)
	popup_text("Roar!", Color(1.0, 0.55, 0.4))
	Sfx.play("hit_blunt", global_position, 2.0, 0.5)
	get_tree().call_group("camera_rig", "add_trauma", 0.4)
	_queued = func():
		_state = State.MOVE
		adds = BossAdds.call_in(self, ADD_KINDS, Tuning.THORNWARDEN_ELITES[mode])


func _special_range() -> float:
	return 14.0


func _start_special() -> void:
	_state = State.SPECIAL
	_special_cd = rng.randf_range(float(profile.special_cd[0]), float(profile.special_cd[1])) * windup_mult
	var extra := hard_move_time()
	if extra > 0.0:
		_timer = extra
		return
	var move: String = MOVES[_move_index % MOVES.size()]
	_move_index += 1
	match move:
		"thorns": _tw_thorns()
		"roots": _roots()
		_: _uproot()


func _aim() -> Vector3:
	var dir := (target.global_position - global_position) if is_instance_valid(target) else forward()
	dir.y = 0.0
	return dir.normalized() if dir.length() > 0.01 else forward()


## Thorn lines: hands driven into the ground (the held tell), three lines fan toward you.
func _tw_thorns() -> void:
	var tell := THORN_TELL * windup_mult
	var dir := _aim()
	face(dir, 1.0, 1000.0)
	animate("tw_root", tell)
	_timer = tell + 0.5 * windup_mult
	var start := global_position
	for i in 3:
		var d := dir.rotated(Vector3.UP, deg_to_rad(THORN_FAN * (i - 1)))
		var t := AttackTelegraph.line(get_parent(), start, d, THORN_LENGTH, THORN_WIDTH, tell)
		t.landed.connect(func(_c, l): _thorns_landed(start, d, l))


func _thorns_landed(start: Vector3, dir: Vector3, length: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	animate("tw_rip", 0.5 * windup_mult)
	Sfx.play("hit_blunt", start + dir * 4.0, -4.0, 0.7)
	for pc in _players_where(func(p): return AttackTelegraph.point_in_line(p.global_position, start, dir, length, THORN_WIDTH, p.telegraph_margin())):
		_deal(pc, DamageCalc.spell(24.0, stats.strength * dmg_mult, 0.0, pc.stats.spirit,
			pc.stats.get_res(Enums.Element.GROUND)), false)


## The root ring: it stamps (the held tell) and a ring of red circles fills round it.
func ring_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in RING_COUNT:
		var a := TAU * i / RING_COUNT
		out.append(global_position + Vector3(sin(a), 0, cos(a)) * RING_DISTANCE)
	return out


func _roots() -> void:
	var tell := RING_TELL * windup_mult
	animate("tw_stamp", tell)
	_timer = tell + 0.4 * windup_mult
	for p in ring_points():
		var t := AttackTelegraph.circle(get_parent(), p, RING_RADIUS, tell)
		t.landed.connect(_ring_landed)


func _ring_landed(center: Vector3, radius: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, center, radius, p.telegraph_margin())):
		_deal(pc, DamageCalc.spell(16.0, stats.strength * dmg_mult, 0.0, pc.stats.spirit,
			pc.stats.get_res(Enums.Element.GROUND)), false)
		if pc is PlayerController and not pc.is_dead():
			var fresh: bool = not pc.statuses.has(Enums.Status.BIND)
			pc.statuses.apply(Enums.Status.BIND, 0.0, pc.stats.get_res(Enums.Element.GROUND), false)
			if fresh and pc.is_inside_tree():
				pc.popup_text("Bound", Color(0.7, 0.55, 0.3))


## Uproot: it heaves its roots free (the held tell, a red line), charges down it, and sticks.
func _uproot() -> void:
	var dir := _aim()
	var dist := global_position.distance_to(target.global_position) if is_instance_valid(target) else 8.0
	var length := clampf(dist + 4.0, 8.0, 16.0)
	var tell := UPROOT_TELL * windup_mult
	AttackTelegraph.line(get_parent(), global_position, dir, length, 2.6, tell)
	animate("tw_heave", tell)
	face(dir, 1.0, 1000.0)
	_timer = tell
	_queued = func():
		_begin_travel(dir, length - 1.0, float(profile.charge_speed), "tw_charge", 1.5,
			func(pc: Combatant): _deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * 1.7,
				pc.stats.spirit, pc.stats.get_res(Enums.Element.GROUND)), false),
			State.DAZED, Tuning.THORNWARDEN_STUCK, "", _get_stuck)


## However the charge ends (its full length, or running in place against a wall): stuck in the mud.
func _get_stuck() -> void:
	_stop()
	stuck_count += 1
	stuck_t = Tuning.THORNWARDEN_STUCK
	_state = State.DAZED
	_timer = Tuning.THORNWARDEN_STUCK
	_attack_cd = maxf(_attack_cd, Tuning.THORNWARDEN_STUCK)
	animate("tw_stuck", Tuning.THORNWARDEN_STUCK)
	if is_inside_tree():
		popup_text("Stuck!", Color(1.0, 0.95, 0.6))
		Sfx.play("toxic_bubble", global_position, -2.0, 0.6)
		ImpactFx.burst(get_parent(), global_position + Vector3(0, 0.3, 0), Vector3.UP, Color(0.35, 0.3, 0.2), 14)

