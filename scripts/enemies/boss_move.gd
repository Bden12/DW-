class_name BossMove
extends RefCounted
## One boss move as a reusable unit (step 299, plan row R4-04; GDD 18 "Boss move kit"): a tell, an attack, the
## opening it makes, its hit test and its sounds, kept apart from any one boss so a Royal runs it as its own and
## the Zenith Sovereign borrows it. Specimen Zero's moves stay inline; this is the kit new moves are built on.
##   IDLE -> TELL (red shape on the floor, tell sound/clip) -> ACTIVE (contact: sound, hit test, body moves)
##        -> OPENING (what the move leaves the boss open for) -> DONE
## An instance is one use of the move and has its own beat; it never writes the host's own stage, so a boss can
## run two (at most one that `moves_body`, see MoveSet). The host asks `committed()` before a stun or a phase
## change (as Specimen Zero refuses them mid-sweep). Logic runs headless: only drawing and sound need the tree.
##
## The host (any object; a Royal, the Sovereign, an echo) gives the move these methods, and nothing else:
##   move_origin() -> Vector3            where the boss stands
##   move_parent() -> Node               where floor decals go (null: none drawn)
##   move_players() -> Array             the players the blow can land on
##   move_deal(player, mult, element, can_block)   the host's own damage (its Burn and feral effects go through it)
##   move_beat(name, seconds)            "tell" / "strike" / "recover": the host maps it to its own clip
##   move_set_pos(p)                     only for moves with `moves_body` (a per-tick lerp, never a teleport)
##   move_clamp(p) -> Vector3            keep a point inside the host's arena
##   move_shove(player, v: Vector3)      push or pull a player at v m/s: the HOST decides how far (a Royal stops it at
##                                       its isle's warn line, so no move throws you off the floor)
##   move_add_piece(node)                lingering hazards die with the host
## The shape the tell draws is the shape that hits (`hits`). The tell is never shortened by `speed`.

## The move's attack ended: did it land on anyone, and the opening it proposes (s). A Royal takes the proposal;
## a borrower (the Sovereign) ignores it and runs its own (`own_opening` false).
signal finished(hit: bool, opening_s: float)

enum Beat { IDLE, TELL, ACTIVE, OPENING, DONE }

var id := ""
var element: Enums.Element = Enums.Element.NEUTRAL   # stays its Royal's when borrowed
var moves_body := false
var tell_time := 0.8
var active_time := 0.5
var blow := 2.0

var beat: Beat = Beat.IDLE
var host: Object
var target: Node3D
var speed := 1.0
var own_opening := true
## A move that runs beside the host's own (the Astrarch's trickle) never drives its pose (step 386).
var silent := false
var hit_any := false
var hit_count := 0
var opening_left := 0.0

var _t := 0.0
var _open_for := 0.0
var _hit: Dictionary = {}
var _decals: Array = []


## Begin the move. `speed` scales the attack and recovery only (a feral boss), never the tell.
func start(p_host: Object, p_target: Node3D, p_speed: float = 1.0, p_own_opening: bool = true) -> void:
	host = p_host
	target = p_target
	speed = maxf(p_speed, 0.1)
	own_opening = p_own_opening
	hit_any = false
	hit_count = 0
	_hit = {}
	_t = 0.0
	beat = Beat.TELL
	_aim()
	_draw_tell()
	_beat("tell", tell_time)
	_tell_sound()


func tick(delta: float) -> void:
	match beat:
		Beat.TELL:
			_t += delta
			if _t >= tell_time:
				_enter_active()
		Beat.ACTIVE:
			_t += delta
			var dur := _active_len()
			_tick_active(clampf(_t / dur, 0.0, 1.0))
			_hit_pass()
			if _t >= dur:
				_end_active()
		Beat.OPENING:
			opening_left -= delta
			if opening_left <= 0.0:
				beat = Beat.DONE


## The attack is on: a stun or phase change must wait.
func committed() -> bool:
	return beat == Beat.ACTIVE


## The boss is open because of this move (x its OPEN_MULT, break gauge x2).
func is_open() -> bool:
	return beat == Beat.OPENING


## Seconds of the tell still to run (0 once it has struck).
func tell_left() -> float:
	return maxf(tell_time - _t, 0.0) if beat == Beat.TELL else 0.0


func is_done() -> bool:
	return beat == Beat.DONE


func is_running() -> bool:
	return beat != Beat.IDLE and beat != Beat.DONE


## Stop it now: its decals go and nothing lands.
func cancel() -> void:
	_free_decals()
	beat = Beat.DONE


## The single source of truth for where it hurts, now: the same shape the tell drew.
func hits(_point: Vector3, _margin: float = 0.0) -> bool:
	return false


# --- For subclasses --------------------------------------------------------------------------------

func _aim() -> void:
	pass


func _draw_tell() -> void:
	pass


func _tell_sound() -> void:
	pass


func _contact() -> void:
	pass


func _tick_active(_k: float) -> void:
	pass


## The opening this move proposes after it ends (s); 0 for none.
func _proposed_opening() -> float:
	return 0.0


func _active_len() -> float:
	return active_time / speed


func _blow_mult() -> float:
	return blow


func _can_block() -> bool:
	return false


func _beat(name: String, seconds: float) -> void:
	if not silent:
		host.move_beat(name, seconds)


func _in_tree() -> bool:
	var p = host.move_parent()
	return p != null and p.is_inside_tree()


func _decal(t: Node) -> void:
	_decals.append(t)


# --- Internals -------------------------------------------------------------------------------------

func _enter_active() -> void:
	beat = Beat.ACTIVE
	_t = 0.0
	_beat("strike", _active_len())
	_contact()   # the sound belongs to the contact frame, played when it begins


func _hit_pass() -> void:
	for p in host.move_players():
		var key: int = p.get_instance_id()
		if _hit.has(key):
			continue
		if hits(p.global_position, p.telegraph_margin()):
			_hit[key] = true
			hit_any = true
			hit_count += 1
			host.move_deal(p, _blow_mult(), element, _can_block())


func _end_active() -> void:
	_free_decals()
	var open := _proposed_opening()
	finished.emit(hit_any, open)
	if own_opening and open > 0.0:
		beat = Beat.OPENING
		opening_left = open
		_beat("recover", open)
	else:
		beat = Beat.DONE


func _free_decals() -> void:
	for d in _decals:
		if is_instance_valid(d):
			d.queue_free()
	_decals.clear()
