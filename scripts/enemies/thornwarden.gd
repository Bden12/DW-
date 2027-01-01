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
## The room (step 680, playtest 6 row B6; GDD 18 "The boss arena standard"): BriarBed's thorns run through where you stand from the start and through
## him whenever he is open; from half health (Overgrowth) they leave a hedge. Two ways to turn it on him: a charge into the hedge holds him longer
## (Tuning.TW_TANGLE), and a rot bulb burst beside him, or run over by his charge, rots his bark: he kneels, open from every side, the room at half pace.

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
const BODY := 1.0                 # m: what his charge catches on
const ADD_KINDS := ["Gloomtoad", "Rootstalker", "Sporewing", "Bogmarshal"]   # region 2 regular kinds

var _move_index := 1           # opens with thorns: thorns → uproot → roots, so a bind never feeds the charge
var stuck_t := 0.0               # > 0 while it is stuck in the mud after a charge
var stuck_count := 0             # tests and the bot: charges that ended stuck
var stuck_hits := 0              # tests and the bot: hits it took while stuck
var bark_hits := 0               # hits its bark caught
var _bark_say_t := 0.0
var called := false              # the elites have been called (once per fight)
var bed: BriarBed                # his room's, found by tag (tests may set it); he fights without
var grown := false               # past half health
var rot_t := 0.0                 # > 0 while he kneels, his bark rotted
var rots := 0                    # tests and the bot
var rot_hits := 0
var tangles := 0
var _rot_cd := 0.0
var _roaring := false
var _looked := false
var _tw_marks: Array = []           # his own red marks: they go when he is brought down
var adds: BossAdds               # tests and the bot: the tracker of the called elites


func is_stuck() -> bool:
	return stuck_t > 0.0


func is_rotted() -> bool:
	return rot_t > 0.0


func is_open() -> bool:
	return is_stuck() or is_rotted() or super()


func bar_state_text() -> String:
	if is_rotted():
		return "BARK ROTTED  ·  STRIKE NOW"
	return "STUCK  ·  STRIKE NOW" if is_stuck() else ""


## The bark guards its front arc unless it is stuck (or dead, or coming out of the ground).
func claw_guards(from: Vector3, _shot: bool = false) -> bool:
	if is_dead() or is_open() or _state == State.EMERGE:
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
	if is_open() and not result.get("dot", false) and not result.get("heal", false):
		if is_rotted():
			rot_hits += 1
		else:
			stuck_hits += 1
		return damage * Tuning.THORNWARDEN_OPEN_MULT
	return damage


func receive(result: Dictionary, from: Node = null) -> void:
	var alive := not is_dead()
	super(result, from)
	if alive and is_dead():
		clear_arena()
	elif alive and not grown and hp <= max_hp * 0.5:
		_overgrow()


func _physics_process(delta: float) -> void:
	_tw_room(delta)
	super(delta)
	if _state == State.TRAVEL:
		_tw_run_into()
	_rot_cd = maxf(_rot_cd - delta, 0.0)
	if rot_t > 0.0:
		rot_t = maxf(rot_t - delta, 0.0)
	_bark_say_t = maxf(_bark_say_t - delta, 0.0)
	if not called and _state == State.MOVE and is_instance_valid(target) and is_inside_tree():
		_call_elites()
	if stuck_t > 0.0:
		stuck_t = maxf(stuck_t - delta, 0.0)


# --- The room (step 680) ----------------------------------------------------------------------------------

func room_pace() -> float:
	return Tuning.BOSS_TOPPLE_PACE if is_rotted() else 1.0


func _tw_room(delta: float) -> void:
	if not _looked and is_inside_tree():
		_looked = true
		if bed == null:
			bed = get_tree().get_first_node_in_group(BriarBed.TAG) as BriarBed
	if not is_instance_valid(bed) or not is_instance_valid(target) or is_dead():
		return
	bed.run(delta * room_pace(), self, target.global_position, grown, hard != null and hard.running())


func _tw_call_briar() -> void:
	if is_instance_valid(bed):
		bed.call_through(global_position, target.global_position if is_instance_valid(target) else bed.global_position, grown, hit_radius())


func _overgrow() -> void:
	grown = true
	if is_inside_tree():
		popup_text("Overgrowth!", Color(1.0, 0.55, 0.4))
		Sfx.play("beast_roar", global_position, -2.0, 0.85)
		get_tree().call_group("camera_rig", "add_trauma", 0.3)


## His charge meets a bulb (it bursts on him at once) or, past half health, a hedge.
func _tw_run_into() -> void:
	if not is_instance_valid(bed):
		return
	var r := bed.bulb_at(global_position, BODY + 0.9)
	if r != null and _rot_cd <= 0.0:
		r.burst([])   # on him: no ring was shown, so it hurts nobody else
		return
	var k := bed.clump_at(global_position, BODY)
	if k < 0:
		return
	bed.smash_clump(k)
	_tw_stop_run()
	tangles += 1
	_get_stuck(Tuning.TW_TANGLE, "Tangled!")


func _tw_stop_run() -> void:
	_queued = Callable()
	_travel["then"] = Callable()
	_travel["left"] = 0.0
	_stop_run_past()


## A bulb burst (BriarBed): beside him, his bark rots and he goes down on his knees.
func bulb_burst(r: RotBulb) -> void:
	if is_dead() or _state == State.EMERGE or BriarBed._flat(r.global_position - global_position) > Tuning.TW_ROT_REACH:
		return
	if _rot_cd > 0.0:
		popup_text("Fresh bark!", Color(0.75, 0.6, 0.4))
		return
	rots += 1
	_tw_stop_run()
	if _roaring:   # cut off in the roar: he calls them once he is up
		_roaring = false
		called = false
	for m in _tw_marks:
		if is_instance_valid(m):
			m.queue_free()
	_tw_marks.clear()
	if hard != null and hard.running():
		hard.cancel()
	stuck_t = 0.0
	rot_t = Tuning.TW_ROT_KNEEL
	_rot_cd = Tuning.TW_ROT_KNEEL + Tuning.TW_ROT_REST
	_stop()
	_state = State.DAZED
	_timer = rot_t
	_attack_cd = maxf(_attack_cd, rot_t)
	animate("tw_stuck", rot_t)
	popup_text("Bark rotted!", Color(1.0, 0.95, 0.6))
	if is_inside_tree():
		Sfx.play("vine_rot", global_position, 3.0, 0.7)
		Sfx.play("slam_heavy", global_position, -2.0)
		get_tree().call_group("camera_rig", "add_trauma", 0.35)
		ImpactFx.burst(get_parent(), global_position + Vector3(0, 1.6, 0), Vector3.UP, Color(0.5, 0.62, 0.22), 24)
	_tw_call_briar()


## Dead or gone: the room sleeps and its bulbs are whole, so a retry starts clean.
func clear_arena() -> void:
	if is_instance_valid(bed):
		bed.rest()


func _exit_tree() -> void:
	clear_arena()


## The roar: a held tell (it stamps and bellows), then the elites burrow up round it.
func _call_elites() -> void:
	called = true
	_roaring = true
	_state = State.SPECIAL
	_timer = ROAR_TELL * windup_mult
	_special_cd = maxf(_special_cd, ROAR_TELL + 1.5)
	animate("tw_stamp", _timer)
	popup_text("Roar!", Color(1.0, 0.55, 0.4))
	Sfx.play("beast_roar", global_position)
	get_tree().call_group("camera_rig", "add_trauma", 0.4)
	_queued = func():
		_roaring = false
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


func _tw_mark(t: AttackTelegraph) -> AttackTelegraph:
	_tw_marks = _tw_marks.filter(func(m): return is_instance_valid(m) and not m.is_queued_for_deletion())
	_tw_marks.append(t)
	return t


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
		var t := _tw_mark(AttackTelegraph.line(get_parent(), start, d, THORN_LENGTH, THORN_WIDTH, tell))
		t.landed.connect(func(_c, l): _thorns_landed(start, d, l))


func _thorns_landed(start: Vector3, dir: Vector3, length: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	animate("tw_rip", 0.5 * windup_mult)
	Sfx.play("slam_light", start + dir * 4.0, -4.0)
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
		var t := _tw_mark(AttackTelegraph.circle(get_parent(), p, RING_RADIUS, tell))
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
	_tw_mark(AttackTelegraph.line(get_parent(), global_position, dir, length, 2.6, tell))
	animate("tw_heave", tell)
	face(dir, 1.0, 1000.0)
	_timer = tell
	_queued = func():
		_begin_travel(dir, length - 1.0, float(profile.charge_speed), "tw_charge", 1.5,
			func(pc: Combatant): _deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * 1.7,
				pc.stats.spirit, pc.stats.get_res(Enums.Element.GROUND)), false),
			State.DAZED, Tuning.THORNWARDEN_STUCK, "", _get_stuck)


## However the charge ends (its full length, or running in place against a wall): stuck in the mud.
func _get_stuck(seconds := Tuning.THORNWARDEN_STUCK, say := "Stuck!") -> void:
	_stop()
	stuck_count += 1
	stuck_t = seconds
	_state = State.DAZED
	_timer = seconds
	_attack_cd = maxf(_attack_cd, seconds)
	animate("tw_stuck", seconds)
	_tw_call_briar()
	if is_inside_tree():
		popup_text(say, Color(1.0, 0.95, 0.6))
		Sfx.play("toxic_bubble", global_position, -2.0, 0.6)
		ImpactFx.burst(get_parent(), global_position + Vector3(0, 0.3, 0), Vector3.UP, Color(0.35, 0.3, 0.2), 14)

