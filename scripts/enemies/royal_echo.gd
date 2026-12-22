class_name RoyalEcho
extends Enemy
## A Royal echo (step 342, plan row R4-23; GDD 18 "The Zenith Sovereign, part B"): at 50% and 20% of its HP the Zenith Sovereign
## calls up an afterimage of one Royal (the Solarch, Lunarch or Astrarch: its own model, pale and see-through). It channels for
## Tuning.ZS_ECHO_TELL s (that Royal's tell clip, a red ring round it on the floor and its ring's chime), then does that Royal's
## signature move once (Sun: Corona Beam, Moon: Gravity Well, Star: Starfall; kit moves, no opening) and vanishes. It has
## little HP (Tuning.ZS_ECHO_HP of the Sovereign's): kill it first and the move never comes. It pays nothing and gates nothing
## else (GDD 18: an add that does a job, never padding). The Sovereign drives it every physics step (its own brain is off) and
## is the kit's host for everything that touches the arena: the blow (its move_deal), where a point may be (move_clamp) and how
## far a player may be pushed (move_shove), so an echo obeys the isles' rules like the Sovereign.

signal finished_echo(cast: bool)

const KINDS := ["Solarch", "Lunarch", "Astrarch"]
const SCALES := [Solarch.MODEL_SCALE, Lunarch.MODEL_SCALE, Astrarch.MODEL_SCALE]
const SIGNATURE := ["corona", "well", "starfall"]
const CLIPS := [["so_flare", "so_sweep"], ["td_pulse", "td_spit"], ["as_starfall", "as_stamp"]]
const RING_RADIUS := 3.5

enum Beat { CHANNEL, CAST, GONE }

var boss: ZenithSovereign
var ring := 0
var beat: Beat = Beat.CHANNEL
var channel_left := Tuning.ZS_ECHO_TELL
var cast_move: BossMove
var moves := BossMoveSet.new()
var _decal: Node


## An echo of ring `p_ring`'s Royal for `p_boss`, `share` of its max HP. Call before adding it to the tree.
static func make(p_boss: ZenithSovereign, p_ring: int) -> RoyalEcho:
	var e := RoyalEcho.new()
	e.overload = p_boss.overload
	e.setup(KINDS[p_ring], p_boss.level, Enums.Variant.NORMAL, p_boss.rng.randi() | 1, p_boss.mode)
	e.boss = p_boss
	e.ring = p_ring
	e.boss_rank = ""
	e.reward_mult = 0.0
	e.stats.hp = maxf(1.0, p_boss.max_hp * Tuning.ZS_ECHO_HP)
	e.set_stats(e.stats)
	if e.model:
		e.model.scale = Vector3.ONE * SCALES[p_ring] * 0.8
		for m in e.model.find_children("*", "MeshInstance3D", true, false):
			(m as GeometryInstance3D).transparency = 0.45   # an afterimage: you see the Sovereign's floor through it
	return e


func _ready() -> void:
	set_physics_process(false)   # the Sovereign drives it (tick)
	if is_inside_tree() and get_parent() != null:
		_decal = AttackTelegraph.circle(get_parent(), Vector3(global_position.x, 0.0, global_position.z), RING_RADIUS, channel_left)
		Sfx.play("moon_chime", global_position + Vector3(0, 2.0, 0), 2.0, ZenithSovereign.CHIME_PITCH[ring] * 0.75)
		popup_text("Echo of the %s!" % KINDS[ring], ZenithSovereign.RING_COL[ring])
		WaveRing.pulse(get_parent(), global_position, 0.5, RING_RADIUS, 0.6, ZenithSovereign.RING_COL[ring], 0.9)
		ImpactFx.burst(get_parent(), global_position + Vector3(0, 2.0, 0), Vector3.UP, ZenithSovereign.RING_COL[ring], 14)
	animate(CLIPS[ring][0], channel_left)


func stun(_seconds: float, _say: String = "Stunned!") -> void:
	pass


func apply_status(_kind: Enums.Status, _hit_damage: float = 0.0, _add_stack: bool = true, _seconds: float = -1.0) -> String:
	return ""


func is_channeling() -> bool:
	return beat == Beat.CHANNEL and not is_dead()


## One step, from the Sovereign's physics: the channel runs down, then the move runs once, then it is gone.
func tick(delta: float) -> void:
	if is_dead() or beat == Beat.GONE:
		return
	match beat:
		Beat.CHANNEL:
			channel_left -= delta
			if channel_left <= 0.0:
				_cast()
		Beat.CAST:
			moves.tick(delta)
			if cast_move == null or cast_move.is_done():
				vanish(true)


func _cast() -> void:
	beat = Beat.CAST
	match SIGNATURE[ring]:
		"corona":
			var c := CoronaBeam.new()
			c.mirrors = []
			cast_move = c
		"well":
			cast_move = GravityWell.new()
		_:
			var s := StarfallMove.new()
			if boss != null:
				s.on_star_pulled = boss._on_star_pulled
			cast_move = s
	var tg: Node3D = boss.target if boss != null and is_instance_valid(boss.target) else null
	if tg == null or not moves.start(cast_move, self, tg, 1.0, false):
		vanish(false)


## Gone: after its move (`cast` true), or killed first. Either way nothing it started outlives it but the hazards it left.
func vanish(cast: bool) -> void:
	if beat == Beat.GONE:
		return
	beat = Beat.GONE
	if not cast:
		moves.cancel_all()
	if is_instance_valid(_decal):
		_decal.queue_free()
	finished_echo.emit(cast)
	if is_inside_tree():
		ImpactFx.burst(get_parent(), global_position + Vector3(0, 2.0, 0), Vector3.UP, ZenithSovereign.RING_COL[ring], 10)
		if not is_dead():
			queue_free()


## Killed first: the move never comes. An afterimage only fades: no corpse, no drop token, no kill counted (the arena never
## tracks it), none of a Royal's death branches (so Enemy._on_died is not called).
func _on_died() -> void:
	vanish(false)
	if is_inside_tree():
		popup_text("The echo fades", ZenithSovereign.RING_COL[ring])
	queue_free()


# --- The kit's host: its own place and clips; the arena and the blow are the Sovereign's -------------------------------

func move_origin() -> Vector3:
	return global_position


func move_parent() -> Node:
	return get_parent()


func move_players() -> Array:
	return boss.move_players() if boss != null and is_instance_valid(boss) else []


func move_deal(p: Combatant, mult: float, p_element: Enums.Element, can_block: bool) -> void:
	if boss != null and is_instance_valid(boss) and not boss.is_dead():
		boss.move_deal(p, mult, p_element, can_block)


func move_beat(beat_name: String, seconds: float) -> void:
	match beat_name:
		"tell":
			animate(CLIPS[ring][0], seconds)
		"strike":
			animate(CLIPS[ring][1], maxf(seconds, 0.3))


func move_set_pos(p: Vector3) -> void:
	global_position = Vector3(p.x, global_position.y, p.z)


func move_clamp(p: Vector3) -> Vector3:
	return boss.move_clamp(p) if boss != null and is_instance_valid(boss) else p


func move_shove(p, v: Vector3) -> void:
	if boss != null and is_instance_valid(boss):
		boss.move_shove(p, v)


func move_add_piece(n: Node) -> void:
	if boss != null and is_instance_valid(boss):
		boss.move_add_piece(n)
	elif get_parent() != null and n.get_parent() == null:
		get_parent().add_child(n)
