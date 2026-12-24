class_name BloomSurge
extends Node3D
## Bloom surge (step 68): an aether bloom overgrows and small waves boil out of the ground.
## Stand inside the ring for SECONDS (the clock only runs while you are in it) and the bloom
## settles into a big shard bloom. `tick` takes the delta and whether a player is inside, so
## tests can drive it without a scene.
## Step 513: each wave leaves a root pod on the ring. A standing pod feeds the next wave one more
## (up to PODS_MAX); smash it and the bloom calms by POD_CALM seconds. So there is always a choice:
## hold still, or go out and cut the roots. The ring fills from its rim as you hold it.

signal completed
signal wave_due
## A pod wants placing (the owner knows the ground): answer with `add_pod`.
signal pod_due

const SECONDS := 25.0
const RADIUS := 6.0
const WAVE_EVERY := 7.0
const WAVE_SIZE := 2
const SHARDS := 70
const PODS_MAX := 3
const POD_CALM := 3.0

var active := false
var done := false
var held := 0.0
var pods: Array[StrikeProp] = []
var _since_wave := 0.0
var _heave := 0.0
var _ring: MeshInstance3D
var _label: Label3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # posed every rendered frame in _process: interpolating would smear it
	_ring = EventStage.safe_ring(self, Vector3.ZERO, RADIUS)
	for i in 7:   # the overgrowth: crystal fangs shouldering up through the turf
		var a := TAU * i / 7.0 + 0.3
		var fang := EventStage.sky(self, &"vein_crystal", Vector3(cos(a), -0.25, sin(a)) * (2.3 + 0.35 * (i % 3)), 0.34 + 0.1 * (i % 3), a * 1.7)
		fang.rotation.x = 0.35 * sin(a)
		fang.rotation.z = -0.35 * cos(a)
	_label = Interactable.label(self, "", Color(0.7, 0.92, 1.0), 3.2, 44)
	_label.visible = false


func start() -> void:
	if done:
		return
	active = true
	_since_wave = WAVE_EVERY - 1.5
	_label.visible = true
	_update_label()


func inside(p: Vector3) -> bool:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length() <= RADIUS


func _process(delta: float) -> void:
	if not active or done or not is_inside_tree():
		return
	var in_ring := false
	for pl in get_tree().get_nodes_in_group("players"):
		if inside((pl as Node3D).global_position):
			in_ring = true
			break
	tick(delta, in_ring)


func tick(delta: float, in_ring: bool) -> void:
	if not active or done:
		return
	_since_wave += delta
	if _since_wave >= WAVE_EVERY:
		_since_wave = 0.0
		_heave = 1.0
		wave_due.emit()
		if live_pods() < PODS_MAX:
			pod_due.emit()
	if in_ring:
		held += delta
	_update_label()
	if held >= SECONDS:
		done = true
		active = false
		_label.visible = false
		for p in pods:
			if is_instance_valid(p):
				p.live = false
				p.queue_free()
		_ring.visible = false
		if is_inside_tree():
			EventStage.payoff(self, global_position, EventStage.AETHER, 1)
		completed.emit()


## Root pods still standing: each adds one to the next wave.
func live_pods() -> int:
	return pods.filter(func(p): return is_instance_valid(p) and p.live).size()


## A root pod at `at` (this node's space): two blows, and the bloom calms.
func add_pod(at: Vector3) -> StrikeProp:
	var p := StrikeProp.make(self, at, 2, 0.75, "strike_wood")
	p.height = 1.3
	p.note = "calmed"
	p.break_sound = "spore_pop"
	EventStage.siege(p, &"sap_pod", 0.8, Color(0.35, 0.75, 1.0))
	pods.append(p)
	p.broken.connect(func():
		held = minf(held + POD_CALM, SECONDS)
		if is_inside_tree():
			RewardFx.burst(self, p.global_position + Vector3(0, 0.6, 0), EventStage.AETHER, 22, 4.0, 0.7)
		p.visible = false)
	if is_inside_tree():
		EventStage.dust(self, at, 1.0)
		Sfx.play("roots_creak", to_global(at), -4.0)
		p.scale = Vector3.ONE * 0.1
		p.create_tween().tween_property(p, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return p


func _update_label() -> void:
	EventStage.warn_to(_ring, held / SECONDS)
	_label.text = "Hold the ring  %d s" % ceili(maxf(SECONDS - held, 0.0))
