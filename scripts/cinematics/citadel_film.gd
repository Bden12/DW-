class_name CitadelFilm
extends ToolFilm
## The Orrery Citadel opens (step 673): you come back to the hub with all three Royal seals. They leave their sockets for the orrery, its rings
## wake one by one and stand up into one dial, its light falls on the gate, and the stair climbs out of the clouds.
## The gate and the orrery are the field's own (CitadelGate): what you see here is what you will walk up to. Middle of the set: the gate's door.
## The beats are consts, read by tools/audio/citadel_score.py: bake the sound track again after moving one.

const LIT := [0.45, 0.8, 1.15]     # Sun, Moon, Star answer in their sockets
const RISE := 1.6                  # and leave them
const WAKE := [3.0, 3.6, 4.2]      # each reaches its ring
const ALIGN := 5.0
const OPEN := 6.0                  # the light reaches the door
const WIDE := 7.5
const NAME := 8.1
const END := 11.0

const YOU := Vector3(0, 0, 5.6)
const LIGHT := Color(1.0, 0.86, 0.55)

## The orrery's light on the door: brightest through its middle, nothing at its edge, so it has no skin.
const SHAFT := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color;
uniform float power = 0.0;
void fragment() {
	float middle = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 3.0);
	float ends = smoothstep(0.0, 0.12, UV.y) * (1.0 - smoothstep(0.3, 0.5, UV.y));
	ALBEDO = tint * middle * ends * power * 0.55;
}
"""

var gate: CitadelGate
var _shaft: MeshInstance3D
var _shaft_mat: ShaderMaterial
var _trails: Array[GPUParticles3D] = []


func film_name() -> String:
	return "citadel_opens"


func _init() -> void:
	tool_id = ToolItem.STARHOOK   # you carry it by now; it stays put away


func _script() -> void:
	length = END
	name_at = NAME
	tint = LIGHT
	cloud_sea(self, Vector3(0, 0, -8), 13.0, 84.0, 8)
	isle(self, Vector3(0, 0, 8.6), 3.5, [[-9.0, 1.0, 1.4]])
	gate = CitadelGate.new()
	gate.set_process(false)   # the film poses it, and it must not touch the game's camera
	add_child(gate)
	gate.set_seals([true, true, true])
	for i in 3:
		gate.glow(i, 0.12)
		_trails.append(_trail(SkyOrrery.COLORS[i], gate.emblems[i]))
	var sh := Shader.new()
	sh.code = SHAFT
	_shaft_mat = ShaderMaterial.new()
	_shaft_mat.shader = sh
	_shaft_mat.set_shader_parameter("tint", LIGHT)
	var tube := CylinderMesh.new()
	tube.top_radius = 0.9
	tube.bottom_radius = 1.7
	tube.radial_segments = 40
	tube.height = 1.0
	tube.cap_top = false
	tube.cap_bottom = false
	_shaft = _mesh(tube, _shaft_mat, Vector3.ZERO)
	_shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var top := CitadelGate.ORRERY_AT
	var foot := Vector3(0, 2.6, CitadelGate.PLANE - 0.6)
	_shaft.basis = Basis(Quaternion(Vector3.UP, (top - foot).normalized())) * Basis.from_scale(Vector3(1, top.distance_to(foot), 1))
	_shaft.position = (top + foot) * 0.5
	go(0.0, 99.0, YOU, YOU + Vector3.FORWARD, "stand")
	_shots_of(tall / 1.75)
	_happenings()


func _shots_of(h: float) -> void:
	# 1. You before the shut gate, the three seals over you.
	shot(0.0, RISE, [[0.0, Vector3(3.0, 1.2 * h, 16.6), Vector3(0, 5.3, -1.7), 50.0],
		[RISE, Vector3(2.5, 1.1 * h, 14.8), Vector3(0, 5.7, -1.7), 50.0]], {"hand": 0.012})
	# 2. They tear loose and are gone over the gate.
	shot(RISE, WAKE[0], [[RISE, Vector3(-7.0, 2.6, 6.6), Vector3(0, 7.6, -1.6), 46.0],
		[WAKE[0], Vector3(-7.6, 3.2, 7.6), Vector3(0.2, 12.4, -9.0), 50.0]], {"hand": 0.02})
	# 3. The orrery wakes, ring by ring, and stands up.
	shot(WAKE[0], OPEN - 0.35, [[WAKE[0], Vector3(-13.5, 12.0, 4.0), Vector3(0, 9.6, -23.0), 50.0],
		[OPEN - 0.35, Vector3(-11.0, 13.4, 6.5), Vector3(0, 9.2, -21.0), 48.0]], {"hand": 0.02})
	# 4. Its light on the door, and the door opens on you.
	shot(OPEN - 0.35, WIDE, [[OPEN - 0.35, Vector3(1.9, 1.9 * h, 12.6), Vector3(0, 3.7, -1.7), 46.0],
		[WIDE, Vector3(1.5, 2.2 * h, 11.4), Vector3(0, 3.9, -5.0), 46.0]], {"hand": 0.014})
	# 5. All of it.
	shot(WIDE, END, [[WIDE, Vector3(19.0, 5.0, 11.0), Vector3(1.0, 4.6, -9.0), 54.0],
		[END, Vector3(26.0, 8.6, 16.0), Vector3(1.0, 3.6, -9.5), 52.0]], {"hand": 0.012, "ease": "out"})


func _happenings() -> void:
	var o := gate.orrery
	cue(0.0, func(): mood(night(Vector3(-5, 6, 5), Vector3(5, 5, -7), 1.25, 1.6, {"moon_dir": Vector3(0.75, 0.42, -1.0)})))
	for i in 3:
		cue(LIT[i], func():
			over(0.35, func(u: float): gate.glow(i, lerpf(0.12, 1.0, u) + 1.2 * sin(u * PI)))
			glint(CitadelGate.socket(i) + Vector3(0, 0, 1.2), SkyOrrery.COLORS[i], 3.0, 6.0, 0.6))
		cue(RISE + 0.12 * i, func(): _fly(i))
		cue(WAKE[i], func():
			gate.emblems[i].visible = false
			_trails[i].emitting = false
			over(0.5, func(u: float): o.wake[i] = u)
			glint(CitadelGate.ORRERY_AT + _goal(i), SkyOrrery.COLORS[i], 9.0, 16.0, 0.8)
			jolt(0.25)
			flash(0.18))
	cue(WAKE[0], func(): over(ALIGN - WAKE[0], func(u: float): o.heart = 0.35 * u))
	cue(ALIGN - 0.55, func(): over(0.6, func(u: float): o.align = u * u * u))
	cue(ALIGN, func():
		jolt(0.6)
		flash(0.55)
		o.heart = 1.0
		over(0.8, func(u: float): o.speed = 1.0 + 6.0 * (1.0 - u))
		over(0.3, func(u: float): _shaft_mat.set_shader_parameter("power", 0.9 * u)))
	cue(OPEN - 0.35, func():
		for i in 3:
			gate.emblems[i].position = CitadelGate.socket(i)
			gate.emblems[i].scale = Vector3.ONE
			gate.emblems[i].rotation = Vector3.ZERO
			gate.emblems[i].visible = true
		over(0.4, func(u: float): gate.seam(u))
		glint(Vector3(0, 3.5, 1.0), LIGHT, 5.0, 12.0, 0.8))
	cue(OPEN, func():
		jolt(0.35)
		over(1.15, func(u: float): gate.swing(1.0 - pow(1.0 - u, 2.5)))
		over(1.5, func(u: float): gate.seam(1.0 - 0.7 * u))
		over(WIDE - OPEN + 1.7, func(u: float): gate.stair(0.25 * minf(u * 4.0, 1.0) + 0.75 * smoothstep(0.2, 1.0, u))))
	cue(WIDE + 0.3, func(): over(1.2, func(u: float): _shaft_mat.set_shader_parameter("power", 0.9 - 0.6 * u)))
	cue(NAME, func():
		jolt(0.3)
		flash(0.3))


## Where seal `i` meets its ring, from the orrery's middle.
static func _goal(i: int) -> Vector3:
	return Vector3([-0.75, 0.8, 0.0][i], [0.45, 0.35, 1.0][i], 0.0).normalized() * float(SkyOrrery.RADII[i])


func _fly(i: int) -> void:
	var e := gate.emblems[i]
	var from := CitadelGate.socket(i)
	var to := CitadelGate.ORRERY_AT + _goal(i)
	var bend := from + Vector3([-3.0, 3.0, 0.0][i], [6.0, 6.5, 8.0][i], 3.5)
	_trails[i].emitting = true
	spark(from, 24, 3.5)
	jolt(0.22)
	over(WAKE[i] - RISE - 0.12 * i, func(u: float):
		var k := u * u * (1.6 - 0.6 * u)
		e.position = from.lerp(bend, k).lerp(bend.lerp(to, k), k)
		e.scale = Vector3.ONE * (1.0 + 1.1 * k)
		e.rotation = Vector3(0, 0, [3.0, -3.0, 5.0][i] * k))


func _trail(col: Color, on: Node3D) -> GPUParticles3D:
	var p := GroundFx._particles(70, 0.8, 0.22, true)
	var pm: ParticleProcessMaterial = p.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.5
	pm.spread = 180.0
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.8
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.4
	pm.scale_max = 1.5
	pm.color_ramp = GroundFx._ramp([Color(1, 1, 1, 1), Color(col, 0.8), Color(col, 0.0)])
	p.explosiveness = 0.0
	_add(p, Vector3.ZERO, on)
	p.emitting = false
	return p


func _tick(dt: float) -> void:
	_follow()
	gate.orrery.tick(dt)


func _place_camera(delta: float) -> void:
	super(delta)
	camera.far = 260.0
