class_name LowRing
extends Node3D
## A low ring of sound running out over a floor (step 427): what a wrong bell answers with. A warning circle first, then the ring; feet
## higher than Tuning.RK_TIDE_HEIGHT are clear, so it is one jump. Players only, once each, a share of max HP like any floor hazard.

signal hurt(player: PlayerController, amount: float)

const WARN := 0.7

var mode: Enums.Mode = Enums.Mode.NORMAL
var reach := 20.0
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
	AttackTelegraph.circle(self, global_position, Tuning.KB_RING_MARK, WARN).parry_cue = false   # a hazard: no parry answers it
	_wave = WaveRing.make(Color(0.95, 0.8, 0.45), GroundFx.DANGER, Tuning.RK_TIDE_WIDTH * 0.5, Tuning.RK_TIDE_HEIGHT)
	add_child(_wave)
	_wave.position.y = 0.04


func radius() -> float:
	return (t - WARN) * Tuning.KB_RING_SPEED if t > WARN else -1.0


func touches(p: Vector3) -> bool:
	var r := radius()
	if r <= 0.0 or p.y >= Tuning.RK_TIDE_HEIGHT:
		return false
	return absf(Vector2(p.x - global_position.x, p.z - global_position.z).length() - r) <= Tuning.RK_TIDE_WIDTH * 0.5 + 0.2


func _physics_process(delta: float) -> void:
	t += delta
	var r := radius()
	if r > reach:
		queue_free()
		return
	_wave.pose(maxf(r, 0.0), 1.0 if r > 0.0 else 0.0)
	for p in _who if _who != null else get_tree().get_nodes_in_group("players"):
		if struck.has(p.get_instance_id()) or p.is_dead() or not touches(p.global_position):
			continue
		struck[p.get_instance_id()] = true
		var dmg := FloorHazard.damage_for(p, Tuning.KB_WRONG_BELL * FloorHazard.share_mult(mode, 0), Enums.Element.WATER)
		p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false, "telegraphed": true, "hazard": true})
		hurt.emit(p, dmg)
