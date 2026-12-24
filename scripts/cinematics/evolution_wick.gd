class_name EvolutionWick
extends EvolutionStage
## The Wick: Cindrel becomes Ashveil (step 541). The fox writes a ring of burning letters on the air; more rings answer behind it, and it
## feeds them all to its own fire until it burns like a candle. A wind blows it out. Dark, and one thread of smoke where it stood. A spark
## finds the top of the thread and the flame runs down it, as it does over a real candle. In the smoke: two eyes. Ashveil draws the
## smoke in as its mane, lifts its staff under a ring that stays broken, and brings it down: an alley of fire.
## The beats (seconds) are read by tools/audio/evolution_score.py: bake the sound track again after moving one.

const WAKE := 1.9
const WRITE := 2.7                      # its claw touches the air
const WROTE := 4.35                     # the ring is as closed as it gets
const RINGS := [4.5, 4.75, 5.0]         # the others answer
const FEED := 5.35                      # they fall into the fox
const SNUFF := 6.75                     # out
const SPARK := 7.75                     # a spark comes down
const CATCH := 8.45                     # the top of the thread takes fire
const HIT := 9.15                       # the flame is down
const EYES := 10.15
const STEP := 10.75                     # it draws the smoke in
const RAISE := 11.25
const CAST := 12.0                      # the staff comes down
const PILLARS := [12.05, 12.15, 12.25, 12.35, 12.45]
const NAME := 12.8
const END := 15.2

const SMOKE := Color(0.095, 0.085, 0.105)
const HEAD := 5.2                       # metres: where the spark meets the thread
const GLYPHS := preload("res://scripts/visuals/shaders/evolve_glyphs.gdshader")
const THREAD := preload("res://scripts/visuals/shaders/evolve_smoke.gdshader")
## The rings that answer, behind the fox: [middle, radius of the quad, letters].
const ANSWERS := [[Vector3(0, 1.55, 1.3), 2.3, 30.0], [Vector3(0, 1.7, 2.3), 3.5, 40.0], [Vector3(0, 1.9, 3.4), 4.9, 52.0]]
const WRITTEN := Vector3(0, 1.2, -0.95)
const WRITTEN_R := 1.0

var _shape: Actor                       # Ashveil as a black shape in the smoke
var _shape_eyes: Array[MeshInstance3D] = []
var _rings: Array = []                  # {node, mat, home, size}: [0] is the one the fox writes, then ANSWERS
var _halo: Dictionary                   # the broken ring behind Ashveil
var _thread: ShaderMaterial
var _thread_node: MeshInstance3D
var _pen: GPUParticles3D
var _candle: GPUParticles3D
var _mote: MeshInstance3D
var _run: GPUParticles3D                # the flame on the thread
var _smoke: GPUParticles3D
var _burn: GPUParticles3D
var _mane: GPUParticles3D               # smoke off its shoulders
var _embers: GPUParticles3D
var _pillars: Array = []                # {fire, lamp, at, beat}, far to near
var _palm: GPUParticles3D
var _wave := -1.0


func _script() -> void:
	length = END
	name_at = NAME
	sky.set_shader_parameter(&"zenith", Color(0.012, 0.011, 0.024))
	sky.set_shader_parameter(&"horizon", Color(0.085, 0.075, 0.12))
	sky.set_shader_parameter(&"cloud", Color(0.13, 0.12, 0.16))
	sky.set_shader_parameter(&"stars", 0.5)
	sky.set_shader_parameter(&"ridge", 0.1)
	sky.set_shader_parameter(&"glow_color", Color(1.0, 0.46, 0.14))
	ground.set_shader_parameter(&"rock", Color(0.125, 0.12, 0.14))
	ground.set_shader_parameter(&"rune_color", Color(1.0, 0.52, 0.14))
	_rings.append(_ring(WRITTEN, WRITTEN_R, 20.0, 0))
	for i in ANSWERS.size():
		_rings.append(_ring(ANSWERS[i][0], ANSWERS[i][1], ANSWERS[i][2], i + 1))
	_halo = _ring(Vector3(0, 1.72, 0.75), 1.45, 24.0, 7)
	_thread = ShaderMaterial.new()
	_thread.shader = THREAD
	var sheet := QuadMesh.new()
	sheet.size = Vector2(3.0, 7.0)
	sheet.center_offset = Vector3(0, 3.5, 0)
	_thread_node = _mesh(sheet, _thread, Vector3(0, 0.35, 0))
	_thread_node.extra_cull_margin = 8.0
	_thread_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dot := SphereMesh.new()
	dot.radius = 0.035
	dot.height = 0.07
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(3.0, 1.9, 0.8)
	_mote = _mesh(dot, hot, Vector3.ZERO)
	_mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shape = spirit(SliceContent.ashveil(), 1.0, 1.0)
	_shape.ghost.set_shader_parameter(&"power", 0.5)
	_shape.ghost.set_shader_parameter(&"rim_size", 4.5)
	_shape_eyes = DarkEyes.build(_shape.model, Color(1.0, 0.68, 0.26))
	for g in _shape_eyes:
		g.scale = Vector3.ONE * 0.36          # made for the game's camera, far too big this near
	_shape.visible = false
	to_actor.model.hold(ModelLibrary.weapon_shape(SliceContent.weapon("Staff", Enums.Grade.DELTA)))
	to_actor.visible = false
	_embers = embers(60)
	_pen = flames(Vector3.ZERO, 0.03, 60, 0.15)
	_pen.lifetime = 0.4
	_candle = flames(Vector3(0, 0.75, 0.45), 0.2, 44, 0.8, Vector3(0, 2.4, 0))   # behind it: in front there is only white
	_run = flames(Vector3.ZERO, 0.08, 90, 0.42)
	_burn = flames(Vector3(0, 0.5, 0.2), 1.2, 90, 0.9)
	_smoke = smoke_bank(Vector3(0, 0.9, 0.5), Vector3(3.0, 0.9, 1.4), 40, SMOKE)
	_smoke.lifetime = 1.7
	_mane = smoke_bank(Vector3(0, 0.62, 0.34), Vector3(0.2, 0.16, 0.1), 44, Color(0.24, 0.23, 0.27), to_actor.model.hips, 0.42)
	(_mane.process_material as ParticleProcessMaterial).gravity = Vector3(0.25, 0.55, 1.1)
	_mane.lifetime = 1.5
	_palm = flames(Vector3.ZERO, 0.03, 30, 0.24)
	_palm.lifetime = 0.5
	for i in PILLARS.size():
		for side: float in [-1.0, 1.0]:
			var at := Vector3(side * (2.7 + 0.1 * i), 0.0, 4.0 - 1.6 * i)
			var fire := flames(at, 0.12, 20, 0.95, Vector3(0, 3.2, 0))
			var lamp := OmniLight3D.new()
			lamp.light_color = EMBER
			lamp.omni_range = 5.0
			lamp.light_energy = 0.0
			lamp.position = at + Vector3(-side * 0.3, 1.1, 0)
			add_child(lamp)
			_pillars.append({"fire": fire, "lamp": lamp, "at": at, "beat": PILLARS[i]})
	_shots_()
	_cues_()


func _shots_() -> void:
	# 1. The ember, then the face over it.
	shot(0.0, WRITE, [[0.0, Vector3(0.14, 0.62, -0.85), Vector3(0.0, 0.67, 0.0), 30.0],
		[1.35, Vector3(0.27, 0.98, -1.2), Vector3(0.0, 1.02, 0.0), 32.0],
		[WRITE, Vector3(0.36, 1.16, -1.45), Vector3(0.0, 1.17, 0.0), 32.0]], {"focus": 2.2, "hand": 0.006})
	# 2. Over its shoulder: it writes on the air.
	shot(WRITE, WROTE + 0.05, [[WRITE, Vector3(-0.95, 1.2, 2.0), Vector3(0.1, 1.1, -0.95), 44.0],
		[WROTE + 0.05, Vector3(-0.55, 1.35, 2.5), Vector3(0.0, 1.2, -0.95), 46.0]], {"hand": 0.01})
	# 3. From the front, through the ring: the others answer.
	shot(WROTE + 0.05, FEED, [[WROTE + 0.05, Vector3(0.25, 0.85, -4.6), Vector3(0.0, 1.3, 0.0), 44.0],
		[FEED, Vector3(0.15, 0.6, -6.6), Vector3(0.0, 1.75, 0.0), 47.0]], {"hand": 0.012})
	# 4. It burns like a candle.
	shot(FEED, SNUFF + 0.3, [[FEED, Vector3(-1.5, 0.45, -4.2), Vector3(0.0, 1.45, 0.0), 44.0],
		[SNUFF, Vector3(-0.8, 0.5, -3.7), Vector3(0.0, 1.5, 0.0), 42.0],
		[SNUFF + 0.3, Vector3(-0.75, 0.5, -3.7), Vector3(0.0, 1.5, 0.0), 42.0]], {"hand": 0.012})
	# 5. Dark. Up along the thread, to the spark.
	shot(SNUFF + 0.3, CATCH + 0.12, [[SNUFF + 0.3, Vector3(0.5, 0.75, -4.6), Vector3(0.0, 1.1, 0.0), 38.0],
		[CATCH + 0.12, Vector3(0.3, 3.7, -4.4), Vector3(0.0, 4.95, 0.0), 40.0]], {"ease": "io", "hand": 0.005})
	# 6. Down it with the flame.
	shot(CATCH + 0.12, EYES - 0.55, [[CATCH + 0.12, Vector3(-1.4, 0.8, -7.8), Vector3(0.0, 3.0, 0.0), 50.0],
		[HIT, Vector3(-1.6, 0.6, -7.4), Vector3(0.0, 1.9, 0.0), 48.0],
		[EYES - 0.55, Vector3(-1.9, 0.6, -7.8), Vector3(0.0, 1.7, 0.0), 47.0]], {"hand": 0.018})
	# 7. In the smoke.
	shot(EYES - 0.55, STEP, [[EYES - 0.55, Vector3(-0.4, 1.2, -3.6), Vector3(0.0, 1.25, 0.0), 36.0],
		[STEP, Vector3(-0.2, 1.4, -2.8), Vector3(0.0, 1.45, 0.0), 34.0]], {"hand": 0.006})
	# 8. The smoke goes into its mane; the staff goes up, and the ring with it.
	shot(STEP, CAST - 0.02, [[STEP, Vector3(-2.2, 1.05, -3.1), Vector3(0.1, 1.45, 0.1), 42.0],
		[CAST - 0.02, Vector3(-1.5, 0.45, -4.9), Vector3(0.15, 1.85, 0.1), 48.0]], {"hand": 0.012})
	# 9. Down.
	shot(CAST - 0.02, NAME - 0.1, [[CAST - 0.02, Vector3(0.35, 0.4, -6.6), Vector3(0.0, 1.45, 0.0), 52.0],
		[NAME - 0.1, Vector3(0.25, 0.5, -7.4), Vector3(0.0, 1.6, 0.0), 54.0]], {"hand": 0.02})
	# 10. Ashveil.
	shot(NAME - 0.1, END, [[NAME - 0.1, Vector3(-0.9, 0.55, -6.2), Vector3(0.0, 1.6, 0.0), 45.0],
		[NAME + 0.5, Vector3(-0.6, 0.6, -5.3), Vector3(0.0, 1.48, 0.0), 44.0],
		[END, Vector3(-0.35, 0.62, -4.9), Vector3(0.0, 1.45, 0.0), 43.0]], {"hand": 0.01})


func _cues_() -> void:
	cue(0.0, func():
		from_actor.act("evo_wake", 3.4)
		_embers.emitting = true)
	cue(WRITE - 0.1, func():
		from_actor.act("evo_write", WROTE - WRITE + 0.35)
		_pen.emitting = true)
	cue(WROTE, func():
		_pen.emitting = false
		from_actor.act("evo_brace", 1.6))
	for at: float in RINGS:
		cue(at, func(): jolt(0.35))
	cue(FEED, func():
		from_actor.act("evo_candle", 2.2)
		_candle.emitting = true)
	cue(FEED + 0.75, func():
		flash(0.4)
		jolt(0.4)
		spray(Vector3(0, 0.8, 0), 70, 8.0, 40.0, 0.9))
	cue(SNUFF, func():
		_candle.emitting = false
		_embers.emitting = false
		spray(Vector3(0, 1.4, 0.3), 64, 13.0, 22.0, 0.6, Vector3(1.0, 0.1, 0.25)))   # the wind takes the fire with it
	cue(SNUFF + 0.1, func():
		from_actor.visible = false
		_candle.visible = false)
	cue(CATCH, func():
		_run.emitting = true
		spray(_on_thread(HEAD), 24, 3.0, 90.0, 0.6))
	cue(HIT, func():
		flash(1.0)
		jolt(1.0)
		_run.emitting = false
		_wave = 0.3
		_burn.emitting = true
		_smoke.emitting = true
		spray(Vector3(0, 0.7, 0), 130, 12.0, 85.0, 1.2)
		dust(Vector3(0, 0.2, 0), 46, 7.0, SMOKE, 2.2, 2.4))
	cue(HIT + 0.4, func(): _burn.emitting = false)
	cue(EYES - 0.55, func():
		_shape.visible = true
		_shape.model.trigger("evo_uncurl", 1.3))
	cue(STEP, func():
		_shape.visible = false
		to_actor.visible = true
		to_actor.model.reset()
		to_actor.act("evo_gather", 0.6)
		_mane.emitting = true
		_embers.emitting = true
		_smoke.emitting = false
		_drink())
	cue(RAISE - 0.02, func(): to_actor.act("evo_lift", 1.0))
	cue(CAST - 0.12, func(): to_actor.act("evo_strike", 1.1))
	cue(CAST, func():
		flash(0.7)
		jolt(0.8)
		_wave = 0.3
		spray(Vector3(0.3, 0.1, -0.5), 60, 8.0, 80.0, 0.7)
		dust(Vector3(0.3, 0.1, -0.5), 26, 6.0, SMOKE, 1.4, 1.6))
	for p in _pillars:
		cue(p.beat, func():
			p.fire.emitting = true
			jolt(0.45)
			spray(p.at, 26, 7.0, 25.0, 0.7))
	cue(NAME - 0.1, func():
		var staff := to_actor.model.find_child("Weapon", true, false)
		if staff != null and staff.has_meta("off_grip"):
			staff.remove_meta("off_grip")         # the other hand lets go: it holds a flame
		to_actor.model.reset()
		to_actor.act("evo_oracle", 4.0)
		_palm.emitting = true)


## A ring of script, its middle at `at`, its quad `size` metres from middle to edge.
func _ring(at: Vector3, size: float, letters: float, seed_at: int) -> Dictionary:
	var mat := ShaderMaterial.new()
	mat.shader = GLYPHS
	mat.set_shader_parameter(&"letters", letters)
	mat.set_shader_parameter(&"tall", 2.4 / letters)
	mat.set_shader_parameter(&"seed", 3.7 * seed_at)
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var node := _mesh(quad, mat, at)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.scale = Vector3.ONE * size
	return {"node": node, "mat": mat, "home": at, "size": size}


## How far the thread leans to the side at `y` metres up it: the same curve as `drift` in evolve_smoke.gdshader.
func drift(y: float) -> float:
	return sin(y * 1.3 - t * 0.9) * 0.05 * y + sin(y * 2.9 - t * 1.7) * 0.018 * y


func _on_thread(y: float) -> Vector3:
	var side := camera.basis.x
	return _thread_node.position + Vector3(side.x, 0, side.z).normalized() * drift(y) + Vector3(0, y, 0)


## The smoke on the floor runs back to it from all sides.
func _drink() -> void:
	var p := GroundFx._particles(60, 0.75, 0.9, false)
	p.one_shot = true
	p.explosiveness = 0.7
	var pm: ParticleProcessMaterial = p.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = 3.0
	pm.emission_ring_inner_radius = 1.8
	pm.emission_ring_height = 0.6
	pm.direction = Vector3.UP
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 1.4
	pm.radial_velocity_min = -3.4
	pm.radial_velocity_max = -2.6
	pm.gravity = Vector3.ZERO
	pm.scale_curve = GroundFx._curve(1.0, 0.25)
	pm.color_ramp = GroundFx._ramp([Color(SMOKE, 0.0), Color(SMOKE, 0.4), Color(SMOKE, 0.35), Color(SMOKE, 0.0)])
	_add(p, Vector3(0, 0.5, 0.2))
	p.emitting = true


func _tick(dt: float) -> void:
	var fox := from_actor
	var seer := to_actor
	if fox.model.skin:
		fox.model.skin.hold_blinks()
		fox.model.skin.lids = 1.0 - smoothstep(WAKE - 0.1, WAKE + 0.12, t)
	if seer.model.skin:
		seer.model.skin.hold_blinks()
	var candle := ramp(FEED + 0.3, FEED + 0.9) * (1.0 - ramp(SNUFF, SNUFF + 0.12))
	fox.burn(0.85 * candle)
	seer.burn(0.4 * (1.0 - ramp(STEP, STEP + 0.4)))
	# The rings: written, answered, fed to the fire.
	var fed := ramp(FEED, FEED + 0.8)
	for i in _rings.size():
		var r: Dictionary = _rings[i]
		var node: MeshInstance3D = r.node
		var way := -1.0 if i % 2 else 1.0
		var on := ramp(WRITE, WROTE) if i == 0 else ramp(RINGS[i - 1], RINGS[i - 1] + 0.5)
		var close := pow(fed, 2.0)
		node.visible = on > 0.0 and fed < 1.0
		node.position = (r.home as Vector3).lerp(Vector3(0, 0.95, 0), close)
		node.scale = Vector3.ONE * float(r.size) * (1.0 - 0.9 * close)
		node.rotation.z = way * (0.12 * maxf(t - RINGS[0], 0.0) + 1.6 * close)
		r.mat.set_shader_parameter(&"drawn", on)
		r.mat.set_shader_parameter(&"power", (1.0 if i == 0 else 0.75 - 0.12 * i) * (1.0 + 0.8 * fed) * (1.0 - ramp(FEED + 0.6, FEED + 0.8)))
	var a := ramp(WRITE, WROTE) * 0.87 * TAU
	_pen.position = WRITTEN + Vector3(-sin(a), -cos(a), 0) * WRITTEN_R * 0.8
	# The thread, and the flame on it.
	_thread_node.visible = t > SNUFF + 0.1 and t < HIT + 0.05
	var front := lerpf(HEAD, 0.1, pow(clampf((t - CATCH) / (HIT - CATCH), 0.0, 1.0), 1.5))
	_thread.set_shader_parameter(&"clock", t)
	_thread.set_shader_parameter(&"top", 1.2 + 6.0 * ramp(SNUFF - 0.2, SPARK))
	_thread.set_shader_parameter(&"burn", front if t >= CATCH else 100.0)
	_run.position = _on_thread(front)
	var down := clampf((t - SPARK) / (CATCH - SPARK), 0.0, 1.0)
	_mote.position = _on_thread(HEAD) + Vector3(sin(t * 5.0) * 0.22, 1.7, 0) * (1.0 - down)
	_mote.visible = t >= SPARK and t < CATCH
	# Ashveil and its ring.
	var up := ramp(RAISE, CAST - 0.1)
	_halo.node.visible = t >= RAISE
	_halo.node.rotation.z = 0.5 - 0.10 * (t - RAISE)
	_halo.mat.set_shader_parameter(&"drawn", up)
	_halo.mat.set_shader_parameter(&"power", 0.8 + 1.2 * beat(CAST, 0.5) + 0.5 * beat(NAME, 0.6))
	var palm := seer.model.find_child("hand_l", true, false) as Node3D
	if palm != null and palm.is_inside_tree():
		_palm.global_position = palm.global_position + Vector3(0, 0.1, -0.04)
	for p in _pillars:
		(p.lamp as OmniLight3D).light_energy = ramp(p.beat, p.beat + 0.1) * (0.8 + 0.2 * sin(t * 13.0 + p.at.z * 3.0)) + 1.8 * beat(p.beat, 0.4)
	_floor(dt, fed)
	_light(candle, up)


func _floor(dt: float, fed: float) -> void:
	ground.set_shader_parameter(&"rune", ramp(WRITE + 0.3, WROTE + 0.5) if t < HIT else ramp(CAST, CAST + 0.35))
	ground.set_shader_parameter(&"rune_power", (0.7 + 0.5 * fed) * (1.0 - ramp(SNUFF, SNUFF + 0.15)) if t < HIT else 0.8)
	ground.set_shader_parameter(&"crack", 4.6 * ramp(HIT, HIT + 0.15))
	ground.set_shader_parameter(&"crack_power", 1.3 * (1.0 - 0.75 * ramp(HIT + 0.3, HIT + 1.6)) + 0.5 * beat(CAST, 0.6))
	if _wave > 0.0:
		_wave += 10.0 * dt
	ground.set_shader_parameter(&"ring_wave", _wave if _wave < 30.0 else -1.0)
	DarkEyes.show(_shape_eyes, ramp(EYES, EYES + 0.12) if _shape.visible else 0.0)


func _light(candle: float, up: float) -> void:
	var heart := maxf(beat(0.35), beat(1.2)) + beat(WAKE, 0.8)
	var opening := t < WRITE
	var dark := ramp(SNUFF, SNUFF + 0.18) * (1.0 - step_at(HIT))
	var strike := beat(CAST, 0.6)
	sky.set_shader_parameter(&"lift", 0.35 if opening else lerpf(0.9, 0.3, dark))
	sky.set_shader_parameter(&"stars", 0.5 * (1.0 - 0.6 * dark))
	sky.set_shader_parameter(&"glow_at_horizon", 0.05 if opening else 0.12 + 0.25 * candle + 0.4 * step_at(HIT) + 0.3 * strike - 0.1 * dark)
	core.omni_range = 3.0 if opening else 8.0
	if opening:
		core.position = Vector3(0, 0.62, -0.75)
		core.light_energy = 0.16 + 0.5 * heart
		aim(key, Vector3(-2.5, 1.8, -2.0), 0.35 + 0.35 * ramp(WAKE, WAKE + 0.4))
		aim(rim, Vector3(2.4, 2.2, 2.6), 1.3)
	elif t < SNUFF + 0.2:
		core.position = _pen.position.lerp(Vector3(0, 1.0, -1.3), ramp(WROTE - 0.1, WROTE))
		core.light_energy = (1.1 + 0.8 * ramp(WROTE, RINGS[2]) + 2.0 * candle) * (1.0 - dark)
		aim(key, Vector3(-3.0, 2.8, -3.0), 0.25 * (1.0 - dark))
		aim(rim, Vector3(1.6, 3.0, 3.4), 1.5 * (1.0 - 0.8 * dark))
	elif t < HIT:
		core.position = _run.position + Vector3(0, 0, -0.5) if t >= CATCH else _mote.position
		core.light_energy = 2.4 if t >= CATCH else 0.3 * step_at(SPARK)
		aim(key, Vector3(-3.0, 2.0, -3.0), 0.02)
		aim(rim, Vector3(1.2, 2.4, 3.8), 0.35)
	elif t < STEP:
		core.position = Vector3(0, 0.9, 1.9)
		core.light_energy = 3.0 - 1.2 * ramp(HIT, HIT + 1.0)
		aim(key, Vector3(-3.0, 2.0, -3.0), 0.05)
		aim(rim, Vector3(1.2, 2.4, 3.8), 1.6)
	else:
		key.light_specular = 0.15            # or the metal in its hand turns into a white ball
		core.position = Vector3(0, 1.0, -1.6)
		core.light_energy = 0.25 + 0.5 * up + 2.6 * strike
		aim(key, Vector3(2.8, 2.4, -3.6), 0.8)
		aim(rim, Vector3(-2.4, 2.8, 3.2), 2.2)
	rim.light_color = Color(0.55, 0.64, 1.0) if t < HIT or t >= STEP else Color(1.0, 0.70, 0.45)


func film_name() -> String:
	return "wick"


## A stroke of smoke under the name; the flame runs along it from the right and leaves a row of burning letters, one of them missing.
func draw_mark(on: Control, at: Vector2, w: float, age: float) -> void:
	var a := at + Vector2(-w * 0.6, 26.0)
	var long := w * 1.2
	var smoke := clampf(age / 0.35, 0.0, 1.0)
	var k := CreatureModel.ease_by(clampf((age - 0.35) / 0.65, 0.0, 1.0), "io")
	var pts := PackedVector2Array()
	for i in 41:
		var u := i / 40.0
		if u > smoke * (1.0 - k):
			break
		pts.append(a + Vector2(long * u, sin(u * 11.0 - age * 2.0) * 4.0))
	if pts.size() > 1:
		on.draw_polyline(pts, Color(0.62, 0.64, 0.74, 0.75), 2.5, true)
	var n := 15
	for i in n:
		var u := (i + 0.5) / n
		if i == 3 or u < 1.0 - k:                # the ring stays broken
			continue
		var hot := 1.0 - smoothstep(0.0, 0.4, u - (1.0 - k))
		var p := a + Vector2(long * u, 0.0)
		var c := Color(1.0, 0.62 + 0.3 * hot, 0.24 + 0.5 * hot, 0.95)
		var tall := 6.0 + 4.0 * hot
		on.draw_line(p + Vector2(-3 + (i * 5) % 7, -tall), p + Vector2(3 - (i * 3) % 7, tall), c, 2.5, true)
		on.draw_line(p + Vector2(-5, -tall + (i * 7) % 11), p + Vector2(5, -tall + (i * 4) % 11), c, 2.0, true)
	if k > 0.0 and k < 1.0:
		on.draw_circle(a + Vector2(long * (1.0 - k), 0.0), 6.0, Color(1.0, 0.92, 0.7, 0.95))
