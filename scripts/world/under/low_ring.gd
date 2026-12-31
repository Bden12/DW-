class_name LowRing
extends Node3D
## A low ring of sound running out over a floor (step 427): what a wrong bell answers with. A warning circle first, then the ring; feet
## higher than Tuning.RK_TIDE_HEIGHT are clear, so it is one jump. Players only, once each, a share of max HP like any floor hazard.
## The bells of Tolmarrow's hall send them too (step 668): `driven` by the boss at its room's pace, and drawn in tongues.

signal hurt(player: PlayerController, amount: float)

const WARN := 0.7
const GOLD := Color(0.95, 0.8, 0.45)

var mode: Enums.Mode = Enums.Mode.NORMAL
var reach := 20.0
var warn := WARN
var speed := Tuning.KB_RING_SPEED
var share := Tuning.KB_WRONG_BELL
var col := GOLD
var strokes := 0
var driven := false      # its owner calls `advance`; no clock of its own
var warn_pace := 1.0     # how fast the warning runs, fixed as it is drawn, so the circle closes as the ring leaves
var struck := {}
var t := 0.0
var _wave: WaveRing
var _warned := false
var _who = null   # tests


static func send(parent: Node, at: Vector3, p_mode: Enums.Mode, p_reach := 20.0) -> LowRing:
	var r := LowRing.new()
	r.mode = p_mode
	r.reach = p_reach
	r.position = Vector3(at.x, 0.0, at.z)
	parent.add_child(r)
	return r


func _ready() -> void:
	AttackTelegraph.circle(self, global_position, Tuning.KB_RING_MARK, warn / warn_pace).parry_cue = false   # a hazard: no parry answers it
	_wave = WaveRing.make(col, GroundFx.DANGER, Tuning.RK_TIDE_WIDTH * 0.5, Tuning.RK_TIDE_HEIGHT)
	_wave.set_strokes(strokes)
	add_child(_wave)
	_wave.position.y = 0.04
	set_physics_process(not driven)


func radius() -> float:
	return (t - warn) * speed if t > warn else -1.0


func touches(p: Vector3) -> bool:
	var r := radius()
	if r <= 0.0 or p.y >= Tuning.RK_TIDE_HEIGHT:
		return false
	return absf(Vector2(p.x - global_position.x, p.z - global_position.z).length() - r) <= Tuning.RK_TIDE_WIDTH * 0.5 + 0.2


func _physics_process(delta: float) -> void:
	advance(delta)


## `pace`: how fast it runs once it is out.
func advance(delta: float, pace := 1.0) -> void:
	t += delta * (warn_pace if t < warn else pace)
	var r := radius()
	if r > reach:
		queue_free()
		return
	_wave.pose(maxf(r, 0.0), 1.0 if r > 0.0 else 0.0)
	for p in _who if _who != null else get_tree().get_nodes_in_group("players"):
		if struck.has(p.get_instance_id()) or p.is_dead() or not touches(p.global_position):
			continue
		struck[p.get_instance_id()] = true
		var dmg := FloorHazard.damage_for(p, share * FloorHazard.share_mult(mode, 0), Enums.Element.WATER)
		p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false, "telegraphed": true, "hazard": true})
		hurt.emit(p, dmg)
