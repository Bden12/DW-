class_name EvolutionStage
extends Node3D
## The set of an evolution film (step 502, GDD 21 V1): a world of its own, built in code inside EvolutionSequence's viewport,
## with the two forms as actors, a floor of runes and cracks, a sky, lights and one camera. A film (EvolutionHunt,
## EvolutionMountain) is a list of shots (`shot`: camera keys over a stretch of time, hard cuts between them) and cues (`cue`: something
## that happens once). Everything runs on the film's own clock `t`; `rate` slows the bodies and the fire, never the camera or the cues,
## so the picture and the baked sound track (tools/audio/evolution_score.py, same times) stay together.
## A new evolution without a film of its own plays EvolutionHunt.

const EMBER := Color(1.0, 0.45, 0.08)
const AETHER := Color(0.45, 0.85, 1.0)
const HEAT := preload("res://scripts/visuals/shaders/evolve_heat.gdshader")
const SPIRIT := preload("res://scripts/visuals/shaders/evolve_spirit.gdshader")
const FLAME := preload("res://scripts/visuals/shaders/evolve_flame.gdshader")
const ROCK := preload("res://scripts/visuals/shaders/evolve_rock.gdshader")


## A body on the stage. CreatureModel reads `velocity` from its mover, so legs run while the actor stays in front of the camera.
class Actor:
	extends Node3D
	var velocity := Vector3.ZERO
	var model: CreatureModel
	var heat: ShaderMaterial        # the white-heat overlay (null on a spirit)
	var ghost: ShaderMaterial       # the outline (spirits only)

	func burn(k: float) -> void:
		heat.set_shader_parameter(&"heat", k)

	func act(move: String, secs: float) -> void:
		model.trigger(move, secs)


var t := 0.0
var rate := 1.0                    # 1 = life speed; bodies, fire and rocks run at this share of it
var white := 0.0                   # 0..1 screen flash, read by EvolutionSequence; it drains by itself
var flash_color := Color(1.0, 0.86, 0.62)
var length := 14.0
var name_at := 12.0                # when the new name arrives
var from_actor: Actor
var to_actor: Actor
var camera: Camera3D
var ground: ShaderMaterial
var sky: ShaderMaterial
var env: Environment
var key: DirectionalLight3D
var rim: DirectionalLight3D
var core: OmniLight3D              # the light a burning body throws on the floor
var dome: MeshInstance3D           # what the sky is drawn on
var stone: MeshInstance3D          # what the floor of runes is drawn on

var _rate_to := 1.0
var _rate_k := 8.0
var _cues: Array = []              # [time, Callable], played once in order
var _next := 0
var _shots: Array = []
var _parts: Array[GPUParticles3D] = []
var _actors: Array[Actor] = []
var _movers: Array = []            # Callables (dt) run every frame until they return true
var _flame: ShaderMaterial
var _shake := 0.0
var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()


func setup(from_form: CreatureFormDef, to_form: CreatureFormDef, coat := Color.WHITE) -> void:
	_rng.seed = 502
	_noise.seed = 7
	_noise.frequency = 0.9
	_build_set()
	_cast_forms(from_form, to_form, coat)
	_script()
	_cues.sort_custom(func(a, b): return a[0] < b[0])
	_tick(0.0)
	_place_camera(0.0)


## The two bodies of an evolution (a TitleFilm brings its own cast).
func _cast_forms(from_form: CreatureFormDef, to_form: CreatureFormDef, coat: Color) -> void:
	from_actor = cast(from_form, coat)
	to_actor = cast(to_form, coat)


## The film itself: shots, cues and whatever they need.
func _script() -> void:
	pass


## What changes with the time every frame (light levels, the floor, how hot a body is).
func _tick(_dt: float) -> void:
	pass


## The film moves on by `delta` seconds of real time.
func advance(delta: float) -> void:
	t += delta
	while _next < _cues.size() and _cues[_next][0] <= t:
		(_cues[_next][1] as Callable).call()
		_next += 1
	rate = lerpf(rate, _rate_to, 1.0 - exp(-_rate_k * delta))
	var dt := delta * rate
	for i in range(_movers.size() - 1, -1, -1):
		if (_movers[i] as Callable).call(dt):
			_movers.remove_at(i)
	_tick(dt)
	for a in _actors:
		if a.visible:
			a.model._process(dt)
	for p in _parts:
		if is_instance_valid(p):
			p.speed_scale = maxf(rate, 0.02)
	white = maxf(white - delta / 0.45, 0.0)
	_shake = maxf(_shake - 1.5 * delta, 0.0)
	_place_camera(delta)


## The film's name: its sound track is <name>_score.ogg and <name>_fx.ogg.
func film_name() -> String:
	return "hunt"


## Everything visible for the first frames, behind the black (true), then as the film wants it (false).
var _warm_hidden: Array[Node3D] = []

func warm(on: bool) -> void:
	if on:
		for n: Node3D in find_children("*", "Node3D", true, false):
			if not n.visible:
				_warm_hidden.append(n)
				n.visible = true
	else:
		for n in _warm_hidden:
			n.visible = false
		_warm_hidden.clear()


## The mark under the name, `w` wide with its middle under `at`, `age` seconds after the name lands.
func draw_mark(_on: Control, _at: Vector2, _w: float, _age: float) -> void:
	pass


# --- Script words -------------------------------------------------------------------------------------

func cue(at: float, what: Callable) -> void:
	_cues.append([at, what])


## A camera take from `t0` to `t1`. keys: [[time, position, looking at, fov], ...]; it glides through them, and carries straight on
## at both ends so a take never starts or stops dead. opts: `ease` ("" even, "io", "out", "in"), `focus` (metres: what is much
## farther goes soft; 0 all sharp), `hand` (how much the camera breathes), `roll` ([from, to] radians).
func shot(t0: float, t1: float, keys: Array, opts := {}) -> void:
	_shots.append({"t0": t0, "t1": t1, "keys": keys, "opts": opts})


func slow(to: float, how_fast := 8.0) -> void:
	_rate_to = to
	_rate_k = how_fast


func jolt(amount: float) -> void:
	_shake = clampf(maxf(_shake, amount), 0.0, 1.0)


func flash(amount := 1.0) -> void:
	white = maxf(white, amount)


## Runs `step(share 0..1)` over `secs` of body time, starting now.
func over(secs: float, step: Callable) -> void:
	var state := [0.0]
	_movers.append(func(dt: float) -> bool:
		state[0] += dt
		var u := clampf(state[0] / maxf(secs, 0.001), 0.0, 1.0)
		step.call(u)
		return u >= 1.0)


## 0 before `a`, 1 after `b`, eased between: most levels in a film are one of these.
func ramp(a: float, b: float) -> float:
	return smoothstep(a, b, t)


func step_at(at: float) -> float:
	return 1.0 if t >= at else 0.0


## A heartbeat that starts at `at`: up fast, down slow, gone in half a second.
func beat(at: float, length_s := 0.5) -> float:
	var u := (t - at) / length_s
	return 0.0 if u <= 0.0 or u >= 1.0 else sin(pow(u, 0.45) * PI)


# --- Camera -------------------------------------------------------------------------------------------

func _shot_now() -> Dictionary:
	for s in _shots:
		if t < s.t1:
			return s
	return _shots[-1] if not _shots.is_empty() else {}


## The camera of a take at `time`: [position, looking at, fov].
static func eye_at(keys: Array, time: float, ease_kind := "") -> Array:
	if keys.size() == 1:
		return [keys[0][1], keys[0][2], keys[0][3]]
	var i := 0
	while i < keys.size() - 2 and time > keys[i + 1][0]:
		i += 1
	var a: Array = keys[i]
	var b: Array = keys[i + 1]
	var span: float = maxf(b[0] - a[0], 0.001)
	var u: float = clampf((time - a[0]) / span, 0.0, 1.0)
	if ease_kind != "" and keys.size() == 2:
		u = CreatureModel.ease_by(u, ease_kind)
	var out := []
	for c in [1, 2]:
		var pa: Vector3 = a[c]
		var pb: Vector3 = b[c]
		var before: Vector3 = keys[i - 1][c] if i > 0 else pa * 2.0 - pb
		var after: Vector3 = keys[i + 2][c] if i + 2 < keys.size() else pb * 2.0 - pa
		var t_before: float = keys[i - 1][0] - a[0] if i > 0 else -span
		var t_after: float = keys[i + 2][0] - a[0] if i + 2 < keys.size() else span * 2.0
		out.append(pa.cubic_interpolate_in_time(pb, before, after, u, span, t_before, t_after))
	out.append(lerpf(a[3], b[3], u))
	return out


func _place_camera(_delta: float) -> void:
	var s := _shot_now()
	if s.is_empty():
		return
	var o: Dictionary = s.opts
	var e := eye_at(s.keys, t, o.get("ease", ""))
	var pos: Vector3 = e[0]
	var look: Vector3 = e[1]
	var hand: float = o.get("hand", 0.012) * CameraRig.shake_scale
	pos += Vector3(_noise.get_noise_2d(t, 0.0), _noise.get_noise_2d(t, 40.0), 0.0) * hand * 3.0
	var jar := _shake * _shake * CameraRig.shake_scale
	look += Vector3(_noise.get_noise_2d(t * 22.0, 80.0), _noise.get_noise_2d(t * 22.0, 120.0), 0.0) * jar * 0.55
	camera.fov = e[2]
	camera.look_at_from_position(pos, look, Vector3.UP)
	var turn: Array = o.get("roll", [0.0, 0.0])
	camera.rotate_object_local(Vector3.BACK, lerpf(turn[0], turn[1], clampf(inverse_lerp(s.t0, s.t1, t), 0.0, 1.0))
		+ _noise.get_noise_2d(t * 18.0, 200.0) * jar * 0.07)
	var focus: float = o.get("focus", 0.0)
	var lens := camera.attributes as CameraAttributesPractical
	lens.dof_blur_far_enabled = focus > 0.0 and GraphicsQuality.level > GraphicsQuality.LOW
	lens.dof_blur_far_distance = focus
	lens.dof_blur_far_transition = maxf(focus * 1.2, 0.5)


# --- The set ------------------------------------------------------------------------------------------

func _build_set() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.45, 0.7)
	env.ambient_light_energy = 0.25
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.set_glow_level(1, 0.6)
	env.set_glow_level(2, 1.0)
	env.set_glow_level(4, 0.8)
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.07, 0.12)
	env.fog_density = 0.035
	env.fog_sky_affect = 0.0
	env.ssao_enabled = GraphicsQuality.now().ssao
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	camera = Camera3D.new()
	camera.near = 0.05
	camera.far = 200.0
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_amount = 0.12
	camera.attributes = lens
	add_child(camera)
	camera.current = true
	ground = ShaderMaterial.new()
	ground.shader = load("res://scripts/visuals/shaders/evolve_ground.gdshader")
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(120, 120)
	stone = _mesh(floor_mesh, ground, Vector3.ZERO)
	sky = ShaderMaterial.new()
	sky.shader = load("res://scripts/visuals/shaders/evolve_sky.gdshader")
	var ball := SphereMesh.new()
	ball.radius = 90.0
	ball.height = 180.0
	dome = _mesh(ball, sky, Vector3.ZERO)
	key = _sun(Color(1.0, 0.9, 0.78), true)
	rim = _sun(Color(0.5, 0.65, 1.0), false)
	core = OmniLight3D.new()
	core.light_color = EMBER
	core.omni_range = 7.0
	core.light_energy = 0.0
	core.position = Vector3(0, 0.7, -0.3)
	add_child(core)


func _sun(color: Color, shadow: bool) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.light_color = color
	l.shadow_enabled = shadow
	l.directional_shadow_max_distance = 20.0
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(l)
	return l


## Points a sun: the light comes from `from` toward the middle of the stage.
func aim(l: DirectionalLight3D, from: Vector3, energy: float) -> void:
	l.light_energy = energy
	l.look_at_from_position(from, Vector3.ZERO, Vector3.UP if absf(from.normalized().y) < 0.98 else Vector3.RIGHT)


func _mesh(mesh: Mesh, mat: Material, at: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	(parent if parent != null else self).add_child(mi)
	return mi


# --- The cast -----------------------------------------------------------------------------------------

func _stand(form: CreatureFormDef, coat: Color) -> Actor:
	return _enter(ModelLibrary.build(form.id, form.color, form.element, coat))


func _enter(model: CreatureModel) -> Actor:
	var a := Actor.new()
	a.model = model
	a.model.mover = a
	add_child(a)
	a.add_child(a.model)
	a.model.set_process(false)       # the film poses it, on the film's clock (set after it is in the tree: entering turns it on)
	_actors.append(a)
	return a


## A form in the flesh, with the white-heat overlay ready (burn 0..1).
func cast(form: CreatureFormDef, coat: Color) -> Actor:
	var a := _stand(form, coat)
	a.heat = ShaderMaterial.new()
	a.heat.shader = HEAT
	a.heat.set_shader_parameter(&"hi", form.body_height)
	for mi: MeshInstance3D in a.model.find_children("*", "MeshInstance3D", true, false):
		mi.material_overlay = a.heat
	return a


## The player's own Core and Board on a cast actor ([core, board]), burning as its body does.
func wear_armor(a: Actor, worn: Array) -> void:
	ArmorShapes.dress(a.model, worn[0], worn[1])
	for n in a.model.find_children(ArmorShapes.NODE_PREFIX + "*", "Node3D", true, false):
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			mi.material_overlay = a.heat


## A form as a burning outline: `solid` for a giant in the dark, else a ghost of flame.
func spirit(form: CreatureFormDef, solid: float, size: float) -> Actor:
	return outline(_stand(form, Color.WHITE), solid, size)


## Turns a body into that outline.
func outline(a: Actor, solid: float, size: float) -> Actor:
	a.ghost = ShaderMaterial.new()
	a.ghost.shader = SPIRIT
	a.ghost.set_shader_parameter(&"solid", solid)
	for mi: MeshInstance3D in a.model.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = a.ghost
	ShadowShape.none(a.model)
	a.scale = Vector3.ONE * size
	return a


# --- Fire, dust, rock ---------------------------------------------------------------------------------

func _add(p: GPUParticles3D, at: Vector3, parent: Node3D = null) -> GPUParticles3D:
	p.position = at
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-20, -5, -20), Vector3(40, 25, 40))
	p.emitting = false
	(parent if parent != null else self).add_child(p)
	_parts.append(p)
	return p


## Flames from a ball of `radius`, licking up (and along `wind`). Off until `emitting` is set.
func flames(at: Vector3, radius: float, amount: int, size := 0.5, wind := Vector3.ZERO, parent: Node3D = null) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = 0.75
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := QuadMesh.new()
	q.size = Vector2(size * 0.85, size * 1.5)
	q.center_offset = Vector3(0, size * 0.55, 0)
	if _flame == null:
		_flame = ShaderMaterial.new()
		_flame.shader = FLAME
	q.material = _flame
	p.draw_pass_1 = q
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius
	pm.direction = (Vector3.UP + wind * 0.4).normalized()
	pm.spread = 12.0
	pm.initial_velocity_min = 0.3 + wind.length() * 0.5
	pm.initial_velocity_max = 1.2 + wind.length()
	pm.gravity = Vector3(0, 1.6, 0)
	pm.scale_min = 0.55
	pm.scale_max = 1.25
	p.process_material = pm
	return _add(p, at, parent)


## Embers hanging in the air of the whole stage, drifting by `wind`.
func embers(amount: int, wind := Vector3(0, 0.5, 0), box := Vector3(5, 2.2, 5), color := EMBER) -> GPUParticles3D:
	var p := GroundFx._particles(amount, 3.0, 0.045, true)
	var pm: ParticleProcessMaterial = p.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box
	pm.direction = wind.normalized()
	pm.spread = 25.0
	pm.initial_velocity_min = wind.length() * 0.5
	pm.initial_velocity_max = wind.length() * 1.4
	pm.gravity = Vector3.ZERO
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 2.0
	pm.scale_min = 0.4
	pm.scale_max = 1.5
	pm.color_ramp = GroundFx._ramp([Color(color, 0.0), Color(1.0, 0.8, 0.5, 1.0).lerp(color, 0.3), Color(color, 0.9), Color(color, 0.0)])
	return _add(p, Vector3(0, box.y * 0.8, 0))


## Sparks thrown out at once: thin bars that point the way they fly.
func spray(at: Vector3, amount: int, speed: float, spread := 80.0, life := 0.9, dir := Vector3.UP) -> void:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.96
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.draw_pass_1 = _bar(0.011, 0.2)
	var pm := ParticleProcessMaterial.new()
	pm.particle_flag_align_y = true
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.25
	pm.direction = dir
	pm.spread = spread
	pm.initial_velocity_min = speed * 0.35
	pm.initial_velocity_max = speed
	pm.gravity = Vector3(0, -7.0, 0)
	pm.scale_min = 0.4
	pm.scale_max = 1.3
	pm.color_ramp = GroundFx._ramp([Color(1, 0.95, 0.8, 1), Color(1.0, 0.6, 0.15, 1), Color(1.0, 0.3, 0.04, 0.0)])
	p.process_material = pm
	_add(p, at)
	p.emitting = true


## Bars of light flying past a runner.
func streaks(amount: int, speed: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = 14.0 / speed
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.draw_pass_1 = _bar(0.007, 1.3)
	var pm := ParticleProcessMaterial.new()
	pm.particle_flag_align_y = true
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(3.6, 1.4, 1.0)
	pm.direction = Vector3(0, 0, 1)
	pm.spread = 0.5
	pm.initial_velocity_min = speed * 0.8
	pm.initial_velocity_max = speed * 1.2
	pm.gravity = Vector3.ZERO
	pm.color_ramp = GroundFx._ramp([Color(1, 0.6, 0.2, 0.0), Color(1, 0.62, 0.25, 0.7), Color(1, 0.4, 0.1, 0.0)])
	p.process_material = pm
	return _add(p, Vector3(0, 1.6, -7.0))


static func _bar(width: float, long: float, bright := 2.5) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(width, long, width)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(bright, bright, bright)   # over 1: it glows
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA   # a spark at the lens would be a white plank
	m.distance_fade_min_distance = 1.6
	m.distance_fade_max_distance = 3.4
	b.material = m
	return b


## A ring of dust or smoke rolling out along the floor.
func dust(at: Vector3, amount: int, speed: float, color := Color(0.11, 0.095, 0.09), size := 1.5, life := 1.8) -> void:
	var p := GroundFx._particles(amount, life, size, false)
	p.one_shot = true
	p.explosiveness = 0.92
	var pm: ParticleProcessMaterial = p.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = 0.7
	pm.emission_ring_inner_radius = 0.3
	pm.emission_ring_height = 0.1
	pm.direction = Vector3.UP
	pm.spread = 25.0
	pm.initial_velocity_min = 0.2
	pm.initial_velocity_max = 1.0
	pm.radial_velocity_min = speed * 0.4
	pm.radial_velocity_max = speed
	pm.damping_min = speed * 0.6
	pm.damping_max = speed * 0.9
	pm.gravity = Vector3(0, 0.25, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.5
	pm.scale_curve = GroundFx._curve(0.4, 1.0)
	pm.color_ramp = GroundFx._ramp([Color(color, 0.0), Color(color, 0.42), Color(color, 0.24), Color(color, 0.0)])
	_add(p, at)
	p.emitting = true


## Smoke that hangs, in a box (half sizes) round `at`; `size` across a puff.
func smoke_bank(at: Vector3, box: Vector3, amount: int, color: Color, parent: Node3D = null, size := 2.6) -> GPUParticles3D:
	var p := GroundFx._particles(amount, 2.6, size, false)
	var pm: ParticleProcessMaterial = p.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box
	pm.direction = Vector3.UP
	pm.spread = 60.0
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.45
	pm.gravity = Vector3(0, 0.12, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	pm.scale_curve = GroundFx._curve(0.6, 1.0)
	pm.color_ramp = GroundFx._ramp([Color(color, 0.0), Color(color, 0.34), Color(color, 0.24), Color(color, 0.0)])
	p.explosiveness = 0.0
	return _add(p, at, parent)


## A lump of rock: a ball pushed in and out, with flat faces.
func boulder() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rows := 5
	var cols := 8
	var pts := []
	for y in rows + 1:
		var line := []
		for x in cols:
			var polar := PI * y / rows
			var round_ := TAU * (x + 0.5 * (y % 2)) / cols
			var r := 0.5 * _rng.randf_range(0.76, 1.12)
			line.append(Vector3(sin(polar) * cos(round_), cos(polar), sin(polar) * sin(round_)) * r)
		pts.append(line)
	for end in [0, rows]:
		for x in cols:
			pts[end][x] = pts[end][0]
	for y in rows:
		for x in cols:
			var a: Vector3 = pts[y][x]
			var b: Vector3 = pts[y][(x + 1) % cols]
			var c: Vector3 = pts[y + 1][x]
			var d: Vector3 = pts[y + 1][(x + 1) % cols]
			for v in ([a, b, d, a, d, c] if y % 2 == 0 else [a, b, c, b, d, c]):
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


## A rock on the stage, in the seamed basalt (`glow` lights its seams).
func rock(at: Vector3, size: float, mat: ShaderMaterial) -> MeshInstance3D:
	var mi := _mesh(boulder(), mat, at)
	mi.scale = Vector3(size * _rng.randf_range(0.85, 1.2), size * _rng.randf_range(0.75, 1.1), size * _rng.randf_range(0.85, 1.2))
	mi.rotation = Vector3(_rng.randf(), _rng.randf(), _rng.randf()) * TAU
	mi.set_instance_shader_parameter(&"seed", _rng.randf())
	return mi
