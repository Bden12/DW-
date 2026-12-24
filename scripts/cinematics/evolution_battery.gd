class_name EvolutionBattery
extends EvolutionStage
## The Battery: Cindrel becomes Flarelock (step 530). Four great guns of slag stand up behind the fox; a fuse runs round it and lights
## them one by one; they fire straight up. Then quiet, and four new stars, which come down on it. In the smoke four chimneys light,
## then two eyes. It walks out, levels its gun at you, and fires.
## The beats (seconds) are read by tools/audio/evolution_score.py: bake the sound track again after moving one.

const WAKE := 1.9
const GUNS := 2.7                       # they stand up
const FUSE := 3.55                      # the spark starts round the ring
const LIT := [4.55, 4.8, 5.05, 5.3]
const FIRES := [5.8, 6.0, 6.2, 6.4]
const HUSH := 6.75                      # four stars, and nothing else
const HIT := 8.55
const VENTS := [9.35, 9.6, 9.85, 10.1]  # its chimneys, in the smoke
const EYES := 10.35
const STEP := 10.7                      # out of the smoke
const DRAW := 11.45
const SHOT := 12.0
const NAME := 12.75
const END := 15.2

const TALL := 5.4                       # metres, a gun from foot to mouth
const LUMP := 2.6                       # a barrel is made this much smaller and scaled up, so its seams are as big as a boulder's
const SMOKE := Color(0.16, 0.12, 0.11)
## Where the chimneys end, from the hips (tools/blender/flarelock_hero.py).
const TOPS := [Vector3(-0.40, 0.84, 0.21), Vector3(0.40, 0.84, 0.21), Vector3(-0.24, 0.73, 0.33), Vector3(0.24, 0.73, 0.33)]

var _shape: Actor                       # Flarelock as a black shape in the smoke
var _shape_eyes: Array[MeshInstance3D] = []
var _rock: ShaderMaterial
var _guns: Array = []                   # {node, foot, mouth, bore, fire, kick}
var _shells: Array = []                 # {node, trail, from, over}
var _embers: GPUParticles3D
var _spark: GPUParticles3D
var _smoke: GPUParticles3D
var _burn: GPUParticles3D
var _chimneys: Array[GPUParticles3D] = []
var _wave := -1.0


func _script() -> void:
	length = END
	name_at = NAME
	sky.set_shader_parameter(&"zenith", Color(0.010, 0.013, 0.028))
	sky.set_shader_parameter(&"horizon", Color(0.09, 0.085, 0.12))
	sky.set_shader_parameter(&"cloud", Color(0.13, 0.11, 0.13))
	sky.set_shader_parameter(&"stars", 0.55)
	sky.set_shader_parameter(&"ridge", 0.15)
	sky.set_shader_parameter(&"glow_color", Color(1.0, 0.5, 0.16))
	ground.set_shader_parameter(&"rock", Color(0.13, 0.125, 0.14))
	ground.set_shader_parameter(&"rune_color", Color(1.0, 0.56, 0.14))
	_rock = ShaderMaterial.new()
	_rock.shader = ROCK
	for i in 4:
		_guns.append(_gun([-6.6, -2.5, 2.5, 6.6][i], [4.6, 6.4, 6.4, 4.6][i]))
	for i in 4:
		var ball := SphereMesh.new()
		ball.radius = 0.16
		ball.height = 0.32
		var node := _mesh(ball, _light(6.0), Vector3.ZERO)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visible = false
		var trail := flames(Vector3.ZERO, 0.12, 60, 0.75, Vector3.ZERO, node)
		_shells.append({"node": node, "trail": trail, "over": Vector3([-3.4, -1.2, 1.2, 3.4][i], [12.6, 13.4, 13.4, 12.6][i], -10.5)})
	_shape = spirit(SliceContent.flarelock(), 1.0, 1.0)
	_shape.ghost.set_shader_parameter(&"power", 0.5)
	_shape.ghost.set_shader_parameter(&"rim_size", 5.0)
	_shape_eyes = DarkEyes.build(_shape.model, Color(1.0, 0.72, 0.3))
	for g in _shape_eyes:
		g.scale = Vector3.ONE * 0.5          # made for the game's camera, far too big this near
	_shape.visible = false
	for at: Vector3 in TOPS:
		var f := flames(at, 0.03, 20, 0.15, Vector3.ZERO, _shape.model.hips)
		f.local_coords = true
		f.lifetime = 0.4
		_chimneys.append(f)
	for at: Vector3 in TOPS:
		var f := flames(at, 0.03, 20, 0.15, Vector3.ZERO, to_actor.model.hips)
		f.local_coords = true
		f.lifetime = 0.4
		_chimneys.append(f)
	to_actor.model.hold(ModelLibrary.weapon_shape(SliceContent.weapon("Handcannon", Enums.Grade.DELTA)))
	to_actor.visible = false
	_embers = embers(70)
	_spark = flames(Vector3.ZERO, 0.05, 80, 0.26)
	_burn = flames(Vector3(0, 0.5, 0.2), 1.3, 90, 0.9)
	_smoke = _bank(Vector3(0, 0.9, 0.6), Vector3(3.4, 0.9, 1.6), 46)

	# 1. The ember, then the face over it.
	shot(0.0, GUNS, [[0.0, Vector3(0.14, 0.62, -0.85), Vector3(0.0, 0.67, 0.0), 30.0],
		[1.35, Vector3(0.27, 0.98, -1.2), Vector3(0.0, 1.02, 0.0), 32.0],
		[GUNS, Vector3(0.36, 1.16, -1.45), Vector3(0.0, 1.17, 0.0), 32.0]], {"focus": 2.2, "hand": 0.006})
	# 2. Low and wide: the guns stand up behind the fox, the fuse goes round it.
	shot(GUNS, LIT[0] - 0.12, [[GUNS, Vector3(-1.2, 0.45, -6.4), Vector3(0.0, 1.3, 0.0), 46.0],
		[LIT[0] - 0.12, Vector3(-0.3, 0.5, -7.2), Vector3(0.0, 2.3, 0.0), 50.0]], {"hand": 0.015})
	# 3. Along the row as they light.
	shot(LIT[0] - 0.12, FIRES[0] - 0.12, [[LIT[0] - 0.12, Vector3(-9.6, 2.0, -1.6), Vector3(-3.0, 3.1, 5.6), 40.0],
		[FIRES[0] - 0.12, Vector3(-8.4, 1.6, -2.8), Vector3(-1.4, 3.1, 5.6), 42.0]], {"hand": 0.015})
	# 4. The salvo, from the fox's feet.
	shot(FIRES[0] - 0.12, HUSH, [[FIRES[0] - 0.12, Vector3(0.9, 0.3, -5.2), Vector3(0.0, 2.7, 2.0), 58.0],
		[HUSH, Vector3(0.6, 0.3, -5.0), Vector3(0.0, 4.4, 2.0), 60.0]], {"hand": 0.02})
	# 5. Quiet: over its shoulder, up.
	shot(HUSH, HIT - 0.55, [[HUSH, Vector3(0.75, 0.95, 1.75), Vector3(0.2, 2.35, 0.0), 52.0],
		[HIT - 0.55, Vector3(0.6, 0.9, 1.5), Vector3(0.12, 2.3, -0.2), 50.0]], {"hand": 0.006})
	# 6. All four at once.
	shot(HIT - 0.55, VENTS[0] - 0.2, [[HIT - 0.55, Vector3(-2.6, 0.6, -8.4), Vector3(0.0, 2.6, 0.0), 46.0],
		[VENTS[0] - 0.2, Vector3(-2.9, 0.7, -9.2), Vector3(0.0, 2.2, 0.0), 46.0]], {"hand": 0.02})
	# 7. The smoke.
	shot(VENTS[0] - 0.2, STEP, [[VENTS[0] - 0.2, Vector3(-0.35, 1.25, -4.4), Vector3(0.0, 1.35, 0.0), 36.0],
		[STEP, Vector3(-0.2, 1.3, -3.6), Vector3(0.0, 1.4, 0.0), 34.0]], {"hand": 0.006})
	# 8. Out of it, and the gun comes up.
	shot(STEP, NAME - 0.12, [[STEP, Vector3(1.0, 0.75, -4.6), Vector3(0.05, 1.15, 0.0), 38.0],
		[SHOT - 0.2, Vector3(0.62, 1.12, -3.5), Vector3(0.12, 1.3, 0.0), 34.0],
		[NAME - 0.12, Vector3(0.75, 1.1, -3.8), Vector3(0.12, 1.3, 0.0), 35.0]], {"hand": 0.012})
	# 9. The battery and its captain.
	shot(NAME - 0.12, END, [[NAME - 0.12, Vector3(-0.9, 0.5, -6.6), Vector3(0.0, 1.75, 0.0), 45.0],
		[NAME + 0.5, Vector3(-0.55, 0.5, -5.3), Vector3(0.0, 1.4, 0.0), 44.0],
		[END, Vector3(-0.3, 0.52, -4.9), Vector3(0.0, 1.36, 0.0), 43.0]], {"hand": 0.01})

	cue(0.0, func():
		from_actor.act("evo_wake", 3.4)
		_embers.emitting = true)
	cue(GUNS, func():
		jolt(0.5)
		from_actor.act("evo_brace", 3.6)
		for g in _guns:
			dust(g.foot, 14, 3.0, Color(0.10, 0.09, 0.09)))
	cue(FUSE, func(): _spark.emitting = true)
	cue(LIT[0], func(): _spark.emitting = false)
	for i in 4:
		cue(LIT[i], func():
			jolt(0.25)
			_guns[i].fire.emitting = true
			spray(_guns[i].mouth, 26, 4.5, 60.0, 0.7))
		cue(FIRES[i], func():
			_fire(i)
			flash(0.35)
			jolt(0.7)
			_shells[i].node.visible = true
			_shells[i].trail.emitting = true)
	cue(HUSH, func():
		_embers.emitting = false
		from_actor.act("evo_look_up", 4.0)
		for g in _guns:
			g.fire.emitting = false)
	cue(HIT, func():
		flash(1.0)
		jolt(1.0)
		from_actor.visible = false
		for s in _shells:
			s.node.visible = false
			s.trail.emitting = false
		_wave = 0.3
		_burn.emitting = true
		_smoke.emitting = true
		spray(Vector3(0, 0.8, 0), 150, 13.0, 90.0, 1.2)
		dust(Vector3(0, 0.2, 0), 46, 8.0, SMOKE, 2.2, 2.4))
	cue(HIT + 0.35, func(): _burn.emitting = false)
	cue(VENTS[0] - 0.2, func():
		_shape.visible = true
		_shape.model.trigger("evo_bow", 1.6))
	for i in 4:
		cue(VENTS[i], func():
			_chimneys[i].emitting = true
			spray(_shape.model.hips.global_transform * (TOPS[i] as Vector3), 10, 2.4, 40.0, 0.5))
	cue(STEP, func():
		_shape.visible = false
		to_actor.visible = true
		to_actor.model.reset()
		for i in 4:
			_chimneys[i].emitting = false
			_chimneys[i + 4].emitting = true
		_embers.emitting = true)
	cue(STEP + 0.15, func(): _smoke.emitting = false)
	cue(DRAW, func(): to_actor.act("evo_aim", 1.3))
	cue(SHOT, func():
		flash(0.75)
		jolt(0.75)
		to_actor.act("evo_fire", 2.4)
		var mouth := Vector3(0.36, 1.32, -1.15)
		spray(mouth, 70, 11.0, 28.0, 0.6, Vector3(0.1, 0.05, -1.0))
		FinisherFx.flash(self, mouth, EMBER, 1.5, 0.22)
		dust(mouth - Vector3(0, 0.25, 0), 10, 1.6, SMOKE, 0.7, 1.2)
		slow(0.3, 14.0))
	cue(NAME - 0.12, func():
		slow(1.0, 30.0)
		to_actor.model.reset()
		to_actor.act("evo_captain", 4.0))
	for i in 4:
		cue(NAME + 0.09 * i, func():
			_fire(i)
			jolt(0.6)
			_guns[i].fire.emitting = true)


## A gun of slag, `x`, `z` on the floor, leaning a little toward the fox. It starts under the ground.
func _gun(x: float, z: float) -> Dictionary:
	var node := Node3D.new()
	add_child(node)
	node.rotation = Vector3(-0.2, 0.0, 0.035 * x)
	var barrel := MeshInstance3D.new()
	# [height, radius] from the foot, over the lip, down the bore: collars like the chimneys' rings of ash.
	barrel.mesh = _lathe([[0.0, 1.25], [0.9, 1.12], [1.0, 1.28], [1.35, 1.25], [1.45, 1.02], [3.0, 0.92], [3.1, 1.06], [3.4, 1.03],
		[3.5, 0.86], [4.7, 0.82], [4.8, 1.05], [TALL, 1.0], [TALL, 0.66], [4.2, 0.6]], 14)
	barrel.material_override = _rock
	barrel.scale = Vector3.ONE * LUMP
	node.add_child(barrel)
	barrel.set_instance_shader_parameter(&"seed", _rng.randf())
	var disc := CylinderMesh.new()
	disc.top_radius = 0.62
	disc.bottom_radius = 0.62
	disc.height = 0.05
	var bore := _light(0.0)
	_mesh(disc, bore, Vector3(0, 4.5, 0), node)
	var lamp := OmniLight3D.new()
	lamp.light_color = EMBER
	lamp.omni_range = 6.0
	lamp.light_energy = 0.0
	lamp.position = Vector3(0, TALL + 0.5, -0.4)
	node.add_child(lamp)
	var foot := Vector3(x, 0.0, z)
	barrel.rotation.y = 1.9 * x          # no two show the same seams
	node.position = foot
	var mouth := node.transform * Vector3(0, TALL, 0)
	return {"node": node, "barrel": barrel, "foot": foot, "mouth": mouth, "bore": bore, "lamp": lamp, "kick": 0.0,
		"fire": flames(mouth - Vector3(0, 0.4, 0), 0.35, 70, 1.1)}


## A turned shape: `line` is [height, radius] pairs; every facet is a little off, so it reads as rock, not as pipe.
func _lathe(line: Array, sides: int) -> ArrayMesh:
	var pts := []
	for p in line:
		var row := []
		for i in sides:
			var a := TAU * i / sides
			var r: float = p[1] * _rng.randf_range(0.95, 1.05)
			row.append(Vector3(cos(a) * r, p[0] + _rng.randf_range(-0.05, 0.05), sin(a) * r) / LUMP)
		pts.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for y in line.size() - 1:
		for i in sides:
			var j := (i + 1) % sides
			for v in [pts[y][i], pts[y][j], pts[y + 1][j], pts[y][i], pts[y + 1][j], pts[y + 1][i]]:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


func _light(energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.02, 0.015, 0.015)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.56, 0.16)
	m.emission_energy_multiplier = energy
	return m


## Gun `i` goes off: the barrel jumps back, fire and smoke out of the mouth.
func _fire(i: int) -> void:
	var g: Dictionary = _guns[i]
	g.kick = 1.0
	var way: Vector3 = (g.node as Node3D).basis.y
	spray(g.mouth, 60, 13.0, 22.0, 0.7, way)
	dust(g.mouth, 14, 2.6, SMOKE, 1.6, 1.8)
	dust(g.foot, 12, 4.0, Color(0.11, 0.10, 0.10), 1.4, 1.6)


## Smoke that hangs, in a box round `at`.
func _bank(at: Vector3, box: Vector3, amount: int) -> GPUParticles3D:
	var p := GroundFx._particles(amount, 2.6, 2.6, false)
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
	pm.color_ramp = GroundFx._ramp([Color(SMOKE, 0.0), Color(SMOKE, 0.34), Color(SMOKE, 0.24), Color(SMOKE, 0.0)])
	p.explosiveness = 0.0
	return _add(p, at)


func _tick(dt: float) -> void:
	var fox := from_actor
	var gunner := to_actor
	var heart := maxf(beat(0.35), beat(1.2)) + beat(WAKE, 0.8)
	var opening := t < GUNS
	if fox.model.skin:
		fox.model.skin.hold_blinks()
		fox.model.skin.lids = 1.0 - smoothstep(WAKE - 0.1, WAKE + 0.12, t)
	if gunner.model.skin:
		gunner.model.skin.hold_blinks()
	fox.burn(0.75 * ramp(HIT - 0.5, HIT))
	gunner.burn(0.55 * (1.0 - ramp(STEP, STEP + 0.5)))
	gunner.heat.set_shader_parameter(&"hi", 1.85)
	# It walks out of the smoke, slower and slower, and stops.
	var walk := clampf((t - STEP) / (DRAW + 0.1 - STEP), 0.0, 1.0)
	gunner.position = Vector3(0, 0, 1.15 * pow(1.0 - walk, 2.0))
	gunner.velocity = Vector3(0, 0, -3.0 * (1.0 - walk) if t > STEP and walk < 0.9 else 0.0)
	# The guns: up out of the ground, a jolt back with every shot.
	for i in 4:
		var g: Dictionary = _guns[i]
		var node: Node3D = g.node
		var up := ramp(GUNS + 0.07 * i, GUNS + 1.15 + 0.07 * i)
		node.visible = t >= GUNS and not (t > VENTS[0] - 0.2 and t < NAME - 0.12)
		g.kick = maxf(float(g.kick) - 2.6 * dt, 0.0)
		var back := float(g.kick) * float(g.kick) * 0.45
		node.position = (g.foot as Vector3) - Vector3(0, (TALL + 0.8) * (1.0 - up), 0) - node.basis.y * back
		var lit := ramp(LIT[i], LIT[i] + 0.12) * (1.0 - ramp(FIRES[i] + 0.1, FIRES[i] + 0.8)) if t < HUSH else ramp(NAME + 0.09 * i - 0.05, NAME + 0.09 * i)
		(g.bore as StandardMaterial3D).emission_energy_multiplier = 5.0 * lit + 6.0 * float(g.kick)
		(g.lamp as OmniLight3D).light_energy = 1.6 * lit + 5.0 * float(g.kick)
		(g.barrel as MeshInstance3D).set_instance_shader_parameter(&"glow", 0.05 + 0.22 * lit + 0.6 * float(g.kick))
	# The shells: up out of the picture, four stars that hang there, then down.
	for i in 4:
		var s: Dictionary = _shells[i]
		var node: MeshInstance3D = s.node
		var over: Vector3 = s.over
		if t < HUSH:
			var u := maxf(t - FIRES[i], 0.0)
			var from: Vector3 = _guns[i].mouth
			node.position = from + (_guns[i].node as Node3D).basis.y * 30.0 * u
		else:
			var fall := clampf((t - HUSH - 0.75) / (HIT - HUSH - 0.75), 0.0, 1.0)
			node.position = over.lerp(Vector3(0, 0.9, 0), pow(fall, 2.6))
	# The fuse.
	var run := ramp(FUSE, LIT[0])
	var a := (run - 0.5) * TAU
	_spark.position = Vector3(sin(a) * 2.78, 0.05, -cos(a) * 2.78)
	var ringed := run if t < HIT else ramp(NAME - 0.1, NAME + 0.4)
	ground.set_shader_parameter(&"rune", ringed)
	ground.set_shader_parameter(&"rune_power", 0.9 - 0.65 * ramp(HUSH - 0.1, HUSH + 0.2) + 0.65 * step_at(HIT))
	ground.set_shader_parameter(&"crack", 5.5 * ramp(HIT, HIT + 0.15))
	ground.set_shader_parameter(&"crack_power", 1.5 * (1.0 - 0.6 * ramp(HIT + 0.3, HIT + 1.6)) + 0.4 * ramp(NAME, NAME + 0.2))
	if _wave > 0.0:
		_wave += 10.0 * dt
	ground.set_shader_parameter(&"ring_wave", _wave if _wave < 30.0 else -1.0)
	DarkEyes.show(_shape_eyes, ramp(EYES, EYES + 0.12) if _shape.visible else 0.0)
	# Light.
	var quiet := ramp(HUSH - 0.1, HUSH + 0.25) * (1.0 - step_at(HIT))
	var smoke := step_at(HIT) * (1.0 - ramp(STEP, STEP + 0.5))
	var salvo := 0.0
	for i in 4:
		salvo = maxf(salvo, maxf(beat(FIRES[i], 0.35), beat(NAME + 0.09 * i, 0.5)))
	sky.set_shader_parameter(&"lift", 0.35 if opening else lerpf(1.0, 0.45, quiet))
	sky.set_shader_parameter(&"stars", 0.55 * (1.0 - 0.8 * quiet))
	sky.set_shader_parameter(&"glow_at_horizon", 0.05 if opening else 0.2 + 0.5 * salvo + 0.55 * step_at(HIT))
	core.position = Vector3(0, 0.62, -0.75) if opening else (Vector3(0, 0.9, 1.9) if smoke > 0.5 else Vector3(0, 0.6, -1.2))
	core.omni_range = 3.0 if opening else 8.0
	if opening:
		core.light_energy = 0.16 + 0.5 * heart
		aim(key, Vector3(-2.5, 1.8, -2.0), 0.35 + 0.35 * ramp(WAKE, WAKE + 0.4))
		aim(rim, Vector3(2.4, 2.2, 2.6), 1.3)
	elif t < HIT:
		core.light_energy = 0.5 * run + 1.6 * ramp(HIT - 0.7, HIT)
		aim(key, Vector3(-3.0, 2.8, -3.0), lerpf(0.55 + 0.5 * salvo, 0.12, quiet))
		aim(rim, Vector3(1.6, 3.4, 3.4), lerpf(1.5 + 1.2 * salvo, 0.9 + 1.6 * ramp(HUSH + 0.75, HIT), quiet))
	elif t < STEP:
		core.light_energy = 3.2 - 1.2 * ramp(HIT, HIT + 1.0)
		aim(key, Vector3(-3.0, 2.0, -3.0), 0.05)
		aim(rim, Vector3(1.2, 2.4, 3.8), 1.6)
	else:
		key.light_specular = 0.15            # or the steel in its hand turns into a white ball
		core.light_energy = 0.15 + 3.0 * beat(SHOT, 0.5)
		aim(key, Vector3(2.8, 2.4, -3.6), 0.85)
		aim(rim, Vector3(-2.4, 2.8, 3.2), 2.2 + 1.0 * salvo)
	rim.light_color = Color(0.55, 0.68, 1.0) if t < HUSH else Color(1.0, 0.72, 0.45)


func film_name() -> String:
	return "battery"


## A fuse that burns along under the name, with four notches that catch as the spark goes by.
func draw_mark(on: Control, at: Vector2, w: float, age: float) -> void:
	var k := CreatureModel.ease_by((age - 0.05) / 0.55, "io")
	if k <= 0.0:
		return
	var a := at + Vector2(-w * 0.62, 26.0)
	var head := a + Vector2(w * 1.24 * k, 0.0)
	on.draw_line(a, head, Color(1.0, 0.6, 0.2, 0.9), 3.0)
	for i in 4:
		var share := (i + 0.5) / 4.0
		if k >= share:
			var hot := 1.0 - smoothstep(0.0, 0.5, k - share)
			var p := a + Vector2(w * 1.24 * share, 0.0)
			on.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -7.0 - 5.0 * hot), p + Vector2(5, 0), p + Vector2(0, 7.0 + 5.0 * hot), p + Vector2(-5, 0)]),
				Color(1.0, 0.72 + 0.2 * hot, 0.35 + 0.4 * hot, 0.95))
	if k < 1.0:
		on.draw_circle(head, 6.0, Color(1.0, 0.92, 0.7, 0.95))
