class_name DeepThrown
extends Node3D
## A glowseed or a blast cap on its way (step 409, GDD 20). A seed lands, wakes and lights a safe circle until it burns
## down; a cap lands, its fuse runs, and it breaks cracked rock and hurts enemies, never you.

signal blew(at: Vector3)

const FLIGHT := 0.5
const ARC := 1.9
const SEED_LIGHT := 9.0
const SEED_COLOR := Color(0.78, 0.95, 0.52)    # moss, but pale enough to see colours by
const DYING := 5.0            # seconds a seed takes to fade, so its edge warns you
const FUSE_BLUE := Color(0.45, 0.85, 1.0)    # friendly: this blast never hurts you

var id: StringName
var from := Vector3.ZERO
var to := Vector3.ZERO
var light: DeepLight
var burn := 25.0              # a seed's seconds of light
var radius := 6.0             # its circle, or a cap's blast
var circle := {}
var landed := false
var left := 0.0               # seconds of light or fuse still to run
var _mesh: MeshInstance3D
var _omni: OmniLight3D
var _ring: MeshInstance3D
var _t := 0.0
var _spin := Vector3(7.0, 3.0, 5.0)


func _ready() -> void:
	position = from
	_mesh = MeshInstance3D.new()
	_mesh.mesh = DeepKit.mesh(id)
	add_child(_mesh)
	_omni = OmniLight3D.new()
	_omni.light_color = SEED_COLOR if id == DeepShop.SEED else DeepKit.WICK
	_omni.light_energy = 0.7
	_omni.omni_range = 4.0 if id == DeepShop.CAP else radius * 1.9
	_omni.omni_attenuation = 1.2
	_omni.position.y = 1.1 if id == DeepShop.CAP else 2.2
	add_child(_omni)
	Sfx.play("deep_throw", global_position, -4.0)


func _exit_tree() -> void:
	if light != null and not circle.is_empty():
		light.remove_lamp(circle)


func _physics_process(delta: float) -> void:
	_t += delta
	if not landed:
		var k := minf(_t / FLIGHT, 1.0)
		position = from.lerp(to, k) + Vector3(0, 4.0 * ARC * k * (1.0 - k), 0)
		_mesh.rotation = _spin * _t
		if k >= 1.0:
			_land()
		return
	left -= delta
	if id == DeepShop.SEED:
		_glow()
	else:
		_fuse()
	if left <= 0.0:
		if id == DeepShop.CAP:
			blew.emit(global_position)
		queue_free()


func _land() -> void:
	landed = true
	_t = 0.0
	position = to
	_mesh.rotation = Vector3(0, _spin.y, 0)
	if id == DeepShop.SEED:
		left = burn
		circle = light.add_lamp(self, radius, 0.0)
		add_to_group(GulperLair.BAIT)      # the Wickgulper would rather have this than anything growing down here
		Sfx.play("seed_wake", global_position)
		RewardFx.ring(get_parent(), global_position, DeepKit.MOSS, radius, 0.55)
		RewardFx.burst(get_parent(), global_position + Vector3(0, 0.3, 0), DeepKit.MOSS, 14, 2.6, 1.0)
		return
	left = Tuning.DEEP_CAP.fuse
	Sfx.play("cap_fuse", global_position)
	_ring = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CLOSING, Vector2(radius, 0), FUSE_BLUE, Color(FUSE_BLUE, 0.07), 0.07, 0.04)
	add_child(_ring)
	var sparks := GroundFx.sparks(Vector3(0.08, 0.05, 0.08), 12)
	sparks.position = Vector3(0.1, 0.42, 0.03)
	add_child(sparks)


## Wakes in half a second, holds, and draws in over its last seconds: the circle you see is the one that counts.
func _glow() -> void:
	var wake := smoothstep(0.0, 0.5, _t)
	var dying := clampf(left / DYING, 0.0, 1.0)
	circle.power = wake * (1.0 - pow(1.0 - dying, 2.0))
	var beat := 1.0 + 0.05 * sin(_t * 2.3) + (0.12 * sin(_t * 9.0) if left < DYING else 0.0)
	_omni.light_energy = SEED_LIGHT * circle.power * beat
	_mesh.scale = Vector3.ONE * (1.0 + 0.35 * wake * dying)


func _fuse() -> void:
	var k := 1.0 - clampf(left / Tuning.DEEP_CAP.fuse, 0.0, 1.0)
	GroundFx.set_param(_ring, &"progress", k)
	_omni.light_energy = 0.7 + 1.6 * k * (0.7 + 0.3 * sin(_t * 40.0 * (0.5 + k)))
	_mesh.scale = Vector3.ONE * (1.0 + 0.12 * k)
