class_name EmberTrail
extends Node3D
## Step 250 (plan row T1b): the Ember Trail notable's fire. While Hastened, the player lays short patches of
## fire behind them; a patch Burns every enemy standing in it. Friendly: it never touches a player (it only
## looks at the "enemies" group), and it is the build's own fire, so no hazard warning is needed.
## Built by `lay` from PlayerController (a patch every SPACING metres run, at most Tuning.EMBER_TRAIL_MAX alive).

const SPACING := 1.4
const LIFE := 3.0
const TICK := 0.5
const RADIUS := 1.1
const MAX_ALIVE := 8

var owner_player: PlayerController
var _age := 0.0
var _tick_t := 0.0
var _flame: MeshInstance3D


## Lays one patch at `at`. Returns it (null when the player is gone or outside the tree).
static func lay(p: PlayerController, at: Vector3) -> EmberTrail:
	if p == null or not p.is_inside_tree():
		return null
	var live := p.get_tree().get_nodes_in_group("ember_trail").filter(func(n): return not n.is_queued_for_deletion())
	if live.size() >= MAX_ALIVE:
		(live[0] as Node).queue_free()   # the oldest patch gives way
	var t := EmberTrail.new()
	t.owner_player = p
	p.get_parent().add_child(t)
	t.global_position = Vector3(at.x, p.global_position.y, at.z)
	DeepLight.fire(p.get_tree(), t.global_position, RADIUS, LIFE, t)   # step 451: in the Lantern Deep, fire is light
	Sfx.play("ember_lay", t.global_position, -8.0, 1.0, true)
	return t


func _ready() -> void:
	add_to_group("ember_trail")
	if FxKit.enabled:
		_flame = FxKit.part(self, FxKit.puff(), FxKit.PUFF, Color(1.0, 0.85, 0.4), Color(1.0, 0.35, 0.08), Vector3(0, 0.35, 0))
		_flame.scale = Vector3.ONE * RADIUS * 1.5
		var ring := FxKit.part(self, FxKit.ring(), FxKit.RIBBON, Color(1.0, 0.8, 0.4), Color(1.0, 0.4, 0.1), Vector3(0, 0.05, 0))
		ring.scale = Vector3.ONE * RADIUS
		ring.set_instance_shader_parameter(&"alpha", 0.6)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	if _flame != null:   # a flicker, fading over the last second
		_flame.scale = Vector3.ONE * RADIUS * (1.3 + 0.25 * sin(_age * 17.0)) * clampf(LIFE - _age, 0.2, 1.0)
	_tick_t -= delta
	if _tick_t > 0.0:
		return
	_tick_t = TICK
	var p := owner_player
	if p == null or not is_instance_valid(p) or p.is_dead():
		return
	var lit := false
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Combatant
		if e == null or e.is_dead() or e.global_position.distance_to(global_position) > RADIUS:
			continue
		p.inflict(e, Enums.Status.BURN, p.stats.strength * Tuning.REACTION_STR_BASIS * 0.3, false, false)
		lit = true
	if lit:
		Sfx.play("ember_burn", global_position, -10.0)
