class_name Glimmerwick
extends Node3D
## The Lantern Deep's guide (step 402, GDD 20): a placid lantern-backed beetle that crawls a chosen road from stop to
## stop. Its lamp is the safe circle. It never fights and nothing attacks it; it halts where the road says to
## (`halts`, metres along it), opens its shutters wide and flares while the fight is on, and goes on when told.

signal halted(index: int)
signal arrived

enum State { WAIT, CRAWL, HALT, DONE }

const GROUP := &"glimmerwick"   # the map asks it where it is (step 649)

const ORGAN := "res://scripts/visuals/shaders/wick_organ.gdshader"
const SCALE := 1.15
const SHUT := 0.42            # shutters while it crawls
const WIDE := 0.95            # and while it is halted
const LAMP_COLOR := Color(1.0, 0.80, 0.56)
const OWN_LAYER := 1 << 10    # its body: lit by its lamp, but no shutter ever shades the safe circle

var speed := 1.7              # m/s, a slow walk
var radius: float = Tuning.DEEP_LAMP.x      # the safe circle (Marrow widens it: DeepShop.lamp_radius)
var road: Curve3D
var halts: Array[float] = []
var state := State.WAIT
var along := 0.0
var velocity := Vector3.ZERO  # read by CreatureModel for the gait
var model: CreatureModel
var lamp: OmniLight3D
var circle := {}              # this lamp's entry in DeepLight
var _organ: ShaderMaterial
var _halt := 0
var dim := 1.0                # its flame: 0 when something has drunk it (LodeHall)
var _flare := 0.0             # 0 crawling .. 1 flared at a halt
var _t := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	model = ModelLibrary.build(&"glimmerwick", Color("4a5148"), Enums.Element.GROUND)
	model.scale = Vector3.ONE * SCALE
	model.mover = self
	model.shutters = SHUT
	add_child(model)
	# You walk round it, not through it. Shots pass: it must never be cover for what you aim at.
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.set_meta(Projectile.SHOTS_PASS, true)
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.05
	cyl.height = 2.4
	shape.shape = cyl
	shape.position.y = 1.2
	body.add_child(shape)
	add_child(body)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mi.layers = OWN_LAYER | 1
	ShadowShape.none(model)   # from inside the lantern everything would be shade
	for mi: MeshInstance3D in model.find_children("*sac*", "MeshInstance3D", true, false):
		_organ = ShaderMaterial.new()
		_organ.shader = load(ORGAN)
		mi.material_override = _organ
	lamp = OmniLight3D.new()
	lamp.light_color = LAMP_COLOR
	lamp.omni_attenuation = 0.75
	lamp.light_size = 0.12
	lamp.shadow_enabled = true
	lamp.shadow_bias = 0.06
	lamp.shadow_normal_bias = 1.5
	lamp.shadow_blur = 1.6
	lamp.position = Vector3(0, 3.1, 0.35)
	lamp.light_volumetric_fog_energy = 2.2
	add_child(lamp)
	add_child(_motes())
	_light(0.0)


## Dust and spores that only show where its lamp reaches: the air of the safe circle.
func _motes() -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius * 0.8
	pm.gravity = Vector3(0, 0.03, 0)
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.2
	pm.spread = 180.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.35
	pm.turbulence_noise_scale = 3.0
	pm.scale_min = 0.5
	pm.scale_max = 1.5
	var fade := Gradient.new()
	fade.set_color(0, Color(LAMP_COLOR, 0.0))
	fade.set_color(1, Color(LAMP_COLOR, 0.0))
	fade.add_point(0.3, Color(LAMP_COLOR, 0.55))
	fade.add_point(0.7, Color(LAMP_COLOR, 0.55))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	pm.color_ramp = ramp
	var dot := SphereMesh.new()
	dot.radius = 0.011
	dot.height = 0.022
	dot.radial_segments = 6
	dot.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	dot.material = mat
	var p := GPUParticles3D.new()
	p.name = "Motes"
	p.process_material = pm
	p.draw_pass_1 = dot
	p.amount = 90
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.local_coords = false
	p.position.y = 2.0
	p.visibility_aabb = AABB(Vector3.ONE * -radius, Vector3.ONE * radius * 2.0)
	return p


## Puts it at the start of `p_road`, lit, and waiting for `go`.
func set_road(p_road: Curve3D, p_halts: Array[float], light: DeepLight) -> void:
	road = p_road
	halts = p_halts
	along = 0.0
	_halt = 0
	if light != null:
		circle = light.add_lamp(self, radius)
	place_at(0.0)


## Which halt it stands at (-1: none).
func halted_at() -> int:
	return _halt - 1 if state == State.HALT else -1


func go() -> void:
	if state == State.WAIT or state == State.HALT:
		state = State.CRAWL
		Sfx.play("glim_chirr", global_position)


func _physics_process(delta: float) -> void:
	if road == null:
		return
	if state != State.CRAWL:
		velocity = Vector3.ZERO
		return
	var stop := halts[_halt] if _halt < halts.size() else road.get_baked_length()
	# It eases down over its last steps rather than stopping dead.
	var v := speed * clampf((stop - along) / 1.6 + 0.15, 0.15, 1.0)
	_place(minf(along + v * delta, stop), delta)
	velocity = -global_basis.z * v
	if along >= stop - 0.001:
		velocity = Vector3.ZERO
		if _halt < halts.size():
			state = State.HALT
			Sfx.play("glim_flare", global_position)
			_halt += 1
			halted.emit(_halt - 1)
		else:
			state = State.DONE
			Sfx.play("glim_flare", global_position)
			arrived.emit()


## Sets it down `metres` along the road at once.
func place_at(metres: float) -> void:
	_place(clampf(metres, 0.0, road.get_baked_length()), 0.0)


func _place(metres: float, delta: float) -> void:
	along = metres
	position = road.sample_baked(along)
	var d := road.sample_baked(minf(along + 1.4, road.get_baked_length())) - road.sample_baked(maxf(along - 1.4, 0.0))
	if d.length() > 0.05:
		var yaw := atan2(-d.x, -d.z)
		rotation.y = yaw if delta <= 0.0 else lerp_angle(rotation.y, yaw, MoveFeel.smooth(3.0, delta))


func _process(delta: float) -> void:
	_t += delta
	_flare = lerpf(_flare, 1.0 if state == State.HALT or state == State.DONE else 0.0, MoveFeel.smooth(2.2, delta))
	model.shutters = lerpf(SHUT, WIDE, _flare)
	_light(_flare)


func _light(flare: float) -> void:
	# A living flame: two slow beats and a faint quick one, never a strobe.
	var beat := 1.0 + 0.035 * sin(_t * 1.9) + 0.025 * sin(_t * 3.8 + 0.6) + 0.012 * sin(_t * 11.3)
	lamp.light_energy = lerpf(6.6, 8.2, flare) * beat * dim
	lamp.omni_range = radius * 1.9
	if _organ != null:
		_organ.set_shader_parameter(&"power", lerpf(1.0, 1.45, flare) * beat * dim)
	if not circle.is_empty():
		circle.radius = radius
