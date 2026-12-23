class_name DeepFlame
extends Node3D
## A flame you carry through the dark (step 441, GDD 20): taken from the Glimmerwick or any lamp that burns, it floats at your
## shoulder and holds the Hush off in a small circle that draws in as it burns down. In any other lamp's light it feeds and grows
## back. A blow makes it gutter. `left` is seconds; the circle you see is the one that counts.

signal went_out
signal low            # once, each time it burns down to its last seconds

const AT := Vector3(0.75, 2.0, 0.2)      # beside your head
const FEED := 7.0                        # seconds of flame a second beside a lamp

var who: PlayerController
var light: DeepLight
var left := 0.0
var circle := {}
var _omni: OmniLight3D
var _wick: MeshInstance3D
var _hp := 0.0
var _said := false
var _t := 0.0


func _ready() -> void:
	left = Tuning.DEEP_GATE.flame
	circle = light.add_lamp(self, _radius())
	_hp = who.hp
	_wick = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.13
	ball.height = 0.26
	ball.radial_segments = 12
	ball.rings = 6
	_wick.mesh = ball
	_wick.material_override = DeepKit.material("wick")
	add_child(_wick)
	var tongue := MeshInstance3D.new()      # drawn up to a point, like any flame
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.118
	cone.height = 0.36
	cone.radial_segments = 12
	cone.rings = 1
	tongue.mesh = cone
	tongue.material_override = _wick.material_override
	tongue.position.y = 0.235
	_wick.add_child(tongue)
	var embers := GroundFx.sparks(Vector3(0.08, 0.05, 0.08), 8)
	add_child(embers)
	_omni = OmniLight3D.new()
	_omni.light_color = DeepKit.WICK
	_omni.omni_attenuation = 1.1
	_omni.position.y = 0.4
	add_child(_omni)
	_follow(1.0)
	Sfx.play("flame_take", global_position)


func _exit_tree() -> void:
	if light != null and is_instance_valid(light):
		light.remove_lamp(circle)


func share() -> float:
	return clampf(left / float(Tuning.DEEP_GATE.flame), 0.0, 1.0)


func _radius() -> float:
	return lerpf(Tuning.DEEP_GATE.least, Tuning.DEEP_GATE.most, sqrt(share()))


## How far inside some other lamp's circle a spot is (DeepLight.light_at without this flame).
func lamp_near(p: Vector3) -> float:
	var mine: float = circle.power
	circle.power = 0.0
	var out := light.light_at(p)
	circle.power = mine
	return out


func _physics_process(delta: float) -> void:
	if not is_instance_valid(who) or who.is_dead():
		_out()
		return
	if who.hp < _hp - who.max_hp * 0.02:      # a real blow, not a burn's tick
		left -= Tuning.DEEP_GATE.blow
		if is_inside_tree():
			Sfx.play("flame_gutter", global_position)
	_hp = who.hp
	if lamp_near(who.global_position) > 0.0:
		left = minf(left + FEED * delta, Tuning.DEEP_GATE.flame)
	else:
		left -= delta
	if left <= 0.0:
		_out()
		return
	if left < Tuning.DEEP_GATE.low and not _said:
		_said = true
		low.emit()
	elif left > Tuning.DEEP_GATE.low + 2.0:
		_said = false
	circle.radius = _radius()


func _out() -> void:
	if is_queued_for_deletion():
		return
	Sfx.play("flame_out", global_position)
	went_out.emit()
	queue_free()


func _process(delta: float) -> void:
	_t += delta
	_follow(MoveFeel.smooth(9.0, delta))
	var s := share()
	var beat := 1.0 + 0.06 * sin(_t * 7.0) + 0.04 * sin(_t * 17.0)
	if left < float(Tuning.DEEP_GATE.low):      # its last seconds: a slow, plain flutter, never a strobe
		beat -= 0.22 * (0.5 + 0.5 * sin(_t * 9.0))
	_omni.light_energy = lerpf(1.0, 2.6, s) * beat
	_omni.omni_range = circle.radius * 2.0
	_wick.scale = Vector3(1.0, 0.85 + 0.3 * beat, 1.0) * lerpf(0.55, 1.25, s) * beat
	_wick.rotation = Vector3(0.10 * sin(_t * 5.0), 0, 0.12 * sin(_t * 3.7))


func _follow(k: float) -> void:
	if not is_instance_valid(who):
		return
	var at := who.visual_position() if who.has_method("visual_position") else who.global_position
	var goal := at + who.global_basis * AT + Vector3(0, 0.1 * sin(_t * 2.6), 0)
	global_position = goal if k >= 1.0 or global_position.distance_to(goal) > 8.0 else global_position.lerp(goal, k)
