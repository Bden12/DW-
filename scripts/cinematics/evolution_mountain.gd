class_name EvolutionMountain
extends EvolutionStage
## The Mountain: Cindrel becomes Magmaul (step 502). The ground opens; something as big as a hill stands up behind the fox and
## opens its eyes; rock slams shut around it. Then nothing, only a heart, slower and heavier. Then it comes out.
## The beats (seconds) are read by tools/audio/evolution_score.py: bake the sound track again after moving one.

const WAKE := 1.9
const CRACK := 2.7        # the ground opens
const EYES := 4.55        # the giant looks down
const SLAMS := [5.6, 6.05, 6.4, 6.68, 6.9]
const HUSH := 7.1         # shut: silence
const HEARTS := [7.55, 8.3]
const BURST := 8.95
const RISE := 9.55
const FISTS := 11.55      # both fists reach the ground
const NAME := 12.75
const END := 15.2

const GIANT := 5.2        # times life size

var _giant: Actor
var _giant_eyes: Array[MeshInstance3D] = []
var _rock: ShaderMaterial
var _shell: Array = []            # {node, home, from, wave, out, spin}
var _loose: Array = []            # {node, home, lift, spin}
var _embers: GPUParticles3D
var _fire: GPUParticles3D
var _vents: Array[GPUParticles3D] = []
var _wave := -1.0


func _script() -> void:
	length = END
	name_at = NAME
	sky.set_shader_parameter(&"zenith", Color(0.012, 0.010, 0.016))
	sky.set_shader_parameter(&"horizon", Color(0.13, 0.10, 0.085))
	sky.set_shader_parameter(&"cloud", Color(0.15, 0.10, 0.09))
	sky.set_shader_parameter(&"stars", 0.12)
	sky.set_shader_parameter(&"ridge", 0.22)
	sky.set_shader_parameter(&"glow_color", Color(1.0, 0.56, 0.22))
	core.light_color = Color(1.0, 0.55, 0.2)
	env.fog_light_color = Color(0.10, 0.055, 0.04)
	env.ambient_light_color = Color(0.6, 0.5, 0.5)
	ground.set_shader_parameter(&"rock", Color(0.15, 0.13, 0.13))
	ground.set_shader_parameter(&"rune_color", Color(1.0, 0.5, 0.14))
	_giant = spirit(SliceContent.magmaul(), 1.0, GIANT)
	_giant_eyes = DarkEyes.build(_giant.model, Color(1.0, 0.72, 0.3))
	_giant.visible = false
	_rock = ShaderMaterial.new()
	_rock.shader = ROCK
	# The shell: rocks that come in five waves and fit over the fox from the feet up.
	var rows := [[0.28, 0.72, 7], [0.72, 0.80, 7], [1.14, 0.70, 6], [1.52, 0.44, 4], [1.78, 0.0, 1]]
	for wave in rows.size():
		var n: int = rows[wave][2]
		for i in n:
			var a := TAU * (i + 0.5 * (wave % 2)) / n
			var home := Vector3(cos(a) * rows[wave][1], rows[wave][0], sin(a) * rows[wave][1])
			var out := Vector3(cos(a), 0.25, sin(a)) if n > 1 else Vector3.UP
			var node := rock(home, 0.86 if n > 1 else 0.8, _rock)
			_shell.append({"node": node, "home": home, "out": out, "wave": wave, "rot": node.rotation, "from": out * _rng.randf_range(4.0, 5.5)
				+ Vector3(0, _rng.randf_range(1.0, 2.6), 0), "spin": Vector3(_rng.randf(), _rng.randf(), _rng.randf()) * 5.0, "throw": _rng.randf_range(6.0, 11.0)})
	# Loose stones that lift off the floor.
	for i in 26:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(1.5, 6.5)
		var home := Vector3(cos(a) * r, -0.05, maxf(sin(a) * r, -1.9 + 0.3 * _rng.randf()))   # none between the fox and the camera
		if home.z < 0.0 and absf(home.x) < 1.6:
			home.x += 2.2 * signf(home.x)
		_loose.append({"node": rock(home, _rng.randf_range(0.12, 0.42), _rock), "home": home, "lift": _rng.randf_range(0.5, 2.4),
			"spin": Vector3(_rng.randf(), _rng.randf(), 0.0) * 1.2, "late": _rng.randf() * 0.9})
	_embers = embers(90, Vector3(0, 0.9, 0))
	_fire = flames(Vector3(0, 0.6, 0.1), 0.75, 90, 0.7)
	for i in 6:
		var a := TAU * i / 6.0 + 0.35
		_vents.append(flames(Vector3(cos(a) * 3.6, 0.0, sin(a) * 2.2 + 2.6), 0.22, 40, 0.8))
	to_actor.visible = false

	# 1. The ember, then the face over it (the other side from the Hunt's).
	shot(0.0, CRACK, [[0.0, Vector3(-0.14, 0.62, -0.85), Vector3(0.0, 0.67, 0.0), 30.0],
		[1.35, Vector3(-0.27, 0.98, -1.2), Vector3(0.0, 1.02, 0.0), 32.0],
		[CRACK, Vector3(-0.36, 1.16, -1.45), Vector3(0.0, 1.17, 0.0), 32.0]], {"focus": 2.2, "hand": 0.006})
	# 2. Low and wide: the fox at the bottom of the frame, the giant filling the rest.
	shot(CRACK, SLAMS[0] - 0.25, [[CRACK, Vector3(0.5, 0.42, -5.6), Vector3(0.0, 1.1, 0.0), 44.0],
		[EYES, Vector3(0.15, 0.3, -6.3), Vector3(0.0, 3.6, 2.0), 50.0],
		[SLAMS[0] - 0.25, Vector3(0.05, 0.28, -6.5), Vector3(0.0, 4.0, 2.0), 50.0]], {"hand": 0.015})
	# 3. The rock comes: closer with every blow.
	shot(SLAMS[0] - 0.25, SLAMS[2] - 0.1, [[SLAMS[0] - 0.25, Vector3(2.9, 1.3, -3.6), Vector3(0.0, 0.8, 0.0), 40.0],
		[SLAMS[2] - 0.1, Vector3(2.5, 1.1, -3.4), Vector3(0.0, 0.8, 0.0), 38.0]], {"hand": 0.02})
	shot(SLAMS[2] - 0.1, HUSH, [[SLAMS[2] - 0.1, Vector3(-0.7, 1.35, -2.5), Vector3(0.0, 1.2, 0.0), 34.0],
		[HUSH, Vector3(-0.55, 1.3, -2.3), Vector3(0.0, 1.2, 0.0), 32.0]], {"hand": 0.02})
	# 4. Shut.
	shot(HUSH, BURST, [[HUSH, Vector3(2.2, 0.9, -5.6), Vector3(0.0, 1.0, 0.0), 34.0],
		[BURST, Vector3(1.6, 0.85, -4.3), Vector3(0.0, 1.05, 0.0), 34.0]], {"hand": 0.006})
	# 5. Out.
	shot(BURST, RISE, [[BURST, Vector3(0.7, 0.5, -5.8), Vector3(0.0, 1.2, 0.0), 42.0],
		[RISE, Vector3(0.8, 0.5, -6.2), Vector3(0.0, 1.25, 0.0), 42.0]], {"hand": 0.02})
	# 6. It stands up.
	shot(RISE, FISTS - 0.62, [[RISE, Vector3(-2.0, 0.4, -4.4), Vector3(0.0, 0.9, 0.0), 38.0],
		[FISTS - 0.62, Vector3(-1.3, 0.35, -4.6), Vector3(0.0, 1.6, 0.0), 40.0]], {"ease": "io", "hand": 0.01})
	# 7. Both fists.
	shot(FISTS - 0.62, NAME - 0.25, [[FISTS - 0.62, Vector3(4.1, 0.7, -5.2), Vector3(0.0, 1.95, 0.0), 42.0],
		[FISTS, Vector3(3.6, 0.65, -4.4), Vector3(0.0, 1.1, 0.0), 40.0],
		[NAME - 0.25, Vector3(3.9, 0.75, -4.9), Vector3(0.0, 1.25, 0.0), 42.0]], {"hand": 0.012})
	# 8. The giant and the one it became.
	shot(NAME - 0.25, END, [[NAME - 0.25, Vector3(-0.5, 0.5, -7.2), Vector3(0.0, 2.0, 0.0), 44.0],
		[NAME + 0.4, Vector3(-0.3, 0.5, -6.5), Vector3(0.0, 1.95, 0.0), 44.0],
		[END, Vector3(-0.1, 0.52, -6.1), Vector3(0.0, 1.95, 0.0), 43.0]], {"hand": 0.01})

	cue(0.0, func():
		from_actor.act("evo_wake", 3.4)
		_embers.emitting = true)
	cue(CRACK - 0.3, func(): jolt(0.35))
	cue(CRACK, func():
		jolt(0.7)
		from_actor.act("evo_brace", 4.2)
		dust(Vector3.ZERO, 24, 4.0, Color(0.10, 0.08, 0.07))
		_giant.visible = true)
	cue(EYES, func(): jolt(0.45))
	for i in SLAMS.size():
		cue(SLAMS[i], func():
			jolt(0.6 + 0.08 * i)
			spray(Vector3(0, 0.3 + 0.35 * i, 0), 26, 6.0, 90.0, 0.6)
			dust(Vector3(0, 0.1, 0), 12, 3.5, Color(0.11, 0.09, 0.08), 1.0, 1.2))
	cue(HUSH, func():
		from_actor.visible = false
		_embers.emitting = false
		_giant.visible = false)
	cue(BURST, func():
		flash(1.0)
		jolt(1.0)
		to_actor.visible = true
		to_actor.act("evo_rise", 2.0)
		_fire.emitting = true
		_embers.emitting = true
		_wave = 0.3
		spray(Vector3(0, 1.0, 0), 140, 13.0, 90.0, 1.2)
		dust(Vector3(0, 0.2, 0), 44, 8.0, Color(0.13, 0.10, 0.08), 2.0, 2.2)
		slow(0.35, 12.0))
	cue(RISE - 0.05, func(): slow(1.0, 6.0))
	cue(RISE + 0.7, func(): _fire.emitting = false)
	cue(FISTS - 0.62, func(): to_actor.act("evo_slam", 0.62 / EvolutionMoves.SLAM_AT))
	cue(FISTS, func():
		flash(0.5)
		jolt(1.0)
		_wave = 0.2
		spray(Vector3(0, 0.2, -0.9), 130, 12.0, 80.0, 1.1)
		dust(Vector3(0, 0.1, -0.6), 40, 7.5, Color(0.13, 0.10, 0.09), 1.7, 2.0)
		for v in _vents:
			v.emitting = true)
	cue(NAME - 0.25, func():
		to_actor.act("evo_loom", 4.0)
		_giant.visible = true
		_giant.model.reset()
		_giant.model.trigger("evo_loom", 4.0))
	cue(NAME, func():
		jolt(0.8)
		spray(Vector3(0, 0.3, 0.6), 90, 10.0, 60.0, 1.1))


func _tick(dt: float) -> void:
	var fox := from_actor
	var brute := to_actor
	var heart := maxf(beat(0.35), beat(1.2)) + beat(WAKE, 0.8)
	var opening := t < CRACK
	if fox.model.skin:
		fox.model.skin.hold_blinks()
		fox.model.skin.lids = 1.0 - smoothstep(WAKE - 0.1, WAKE + 0.12, t)
	fox.burn(0.5 * ramp(SLAMS[1], HUSH))
	# In the shell, two slow beats, then it cannot hold.
	var inside := maxf(beat(HEARTS[0], 0.7) * 0.7, beat(HEARTS[1], 0.65)) + 1.6 * pow(ramp(HEARTS[1] + 0.3, BURST), 2.0)
	var cool := ramp(RISE + 0.1, FISTS - 0.8)
	brute.burn(1.0 - cool)
	brute.heat.set_shader_parameter(&"hi", 2.2)
	# The shell comes in, holds, bulges, flies apart.
	for r: Dictionary in _shell:
		var node: MeshInstance3D = r.node
		var at: float = SLAMS[r.wave]
		if t < at - 0.42:
			node.visible = false
		elif t < BURST:
			node.visible = true
			var u := clampf((t - at + 0.42) / 0.42, 0.0, 1.0)
			var home: Vector3 = r.home
			node.position = home + (r.from as Vector3) * (1.0 - u * u * u) + (r.out as Vector3) * (0.05 * inside + 0.05 * beat(at, 0.25))
			node.rotation = (r.rot as Vector3) + (r.spin as Vector3) * (1.0 - u)
		elif t < FISTS:
			if not r.has("vel"):
				r["vel"] = (r.out as Vector3).normalized() * float(r.throw) + Vector3(0, 3.5, 0)
			var vel: Vector3 = r.vel
			vel.y -= 11.0 * dt
			if node.position.y < 0.1 and vel.y < 0.0:
				vel = Vector3(vel.x * 0.4, -vel.y * 0.25, vel.z * 0.4)
			r["vel"] = vel
			node.position += vel * dt
			node.rotation += (r.spin as Vector3) * dt * minf(vel.length() * 0.4, 2.0)
		node.set_instance_shader_parameter(&"glow", 1.0 * beat(at, 0.4) + inside if t < BURST else 1.6 * (1.0 - ramp(BURST + 0.6, FISTS)) + 0.12)
	# Loose stones: up as the ground opens, dropped with the first blow, up again at the end.
	for r: Dictionary in _loose:
		var up := ramp(CRACK + r.late, CRACK + 1.8 + r.late) * (1.0 - ramp(HUSH, HUSH + 0.25)) + ramp(NAME - 0.4, NAME + 1.6)
		var node: MeshInstance3D = r.node
		node.position = (r.home as Vector3) + Vector3(0, r.lift * up + 0.05 * sin(t * 1.7 + r.late * 9.0) * up, 0)
		node.rotation += (r.spin as Vector3) * dt * up
		node.set_instance_shader_parameter(&"glow", 0.5 * up)
	# The giant climbs out of the ground behind the fox. At the end it stands there again.
	var climb := ramp(CRACK + 0.2, EYES) if t < HUSH else 1.0
	_giant.position = Vector3(0.0, lerpf(-12.5, -1.6, climb), 8.5 if t < HUSH else 14.0)
	_giant.ghost.set_shader_parameter(&"power", (0.55 + 0.5 * ramp(EYES, EYES + 0.3)) if t < HUSH else 0.75 * ramp(NAME - 0.25, NAME + 0.6))
	DarkEyes.show(_giant_eyes, ramp(EYES - 0.05, EYES + 0.2) if t < HUSH else ramp(NAME, NAME + 0.25))
	# The floor.
	var open := ramp(CRACK, CRACK + 1.6)
	var hush := ramp(HUSH - 0.1, HUSH + 0.3) * (1.0 - ramp(BURST - 0.05, BURST))
	ground.set_shader_parameter(&"crack", 8.0 * open + 5.0 * ramp(FISTS, FISTS + 0.4))
	ground.set_shader_parameter(&"crack_width", 0.045 + 0.02 * ramp(BURST, BURST + 0.2) + 0.03 * ramp(FISTS, FISTS + 0.2))
	ground.set_shader_parameter(&"crack_power", lerpf(0.75 + 0.5 * beat(SLAMS[0]) + 0.5 * ramp(BURST, BURST + 0.1) + 1.2 * beat(FISTS, 1.2),
		0.05 + 0.35 * minf(inside, 1.5), hush))
	ground.set_shader_parameter(&"rune", ramp(CRACK + 0.2, CRACK + 1.5) * (1.0 - ramp(HUSH, HUSH + 0.3)))
	if _wave > 0.0:
		_wave += 10.0 * dt
		if t < FISTS and _wave > 30.0:
			_wave = -1.0
	ground.set_shader_parameter(&"ring_wave", _wave)
	sky.set_shader_parameter(&"glow_at_horizon", (0.12 if opening else lerpf(0.55 + 0.4 * ramp(FISTS, FISTS + 0.3), 0.06, hush)))
	sky.set_shader_parameter(&"lift", 0.35 if opening else lerpf(1.0, 0.3, hush))
	# Light: from below, out of the cracks; a thin cold edge from behind.
	core.position = Vector3(0, 0.62, -0.75) if opening else Vector3(0, 0.35 if t < BURST else 0.6, -1.1)
	core.omni_range = 3.0 if opening else 7.0
	if opening:
		core.light_energy = 0.16 + 0.5 * heart
		aim(key, Vector3(2.5, 1.8, -2.0), 0.35 + 0.35 * ramp(WAKE, WAKE + 0.4))
		aim(rim, Vector3(-2.4, 2.2, 2.6), 1.2)
	else:
		core.light_energy = lerpf(1.7 * open + 2.2 * (1.0 - cool) * step_at(BURST) + 1.2 * beat(FISTS, 1.0) - 1.1 * cool, 0.15 + 1.2 * inside, hush)
		aim(key, Vector3(-3.2, 2.6, -2.6), lerpf(0.5, 0.06, hush))
		aim(rim, Vector3(2.6, 2.6, 3.4), lerpf(1.7, 0.7, hush))
	rim.light_color = Color(1.0, 0.72, 0.5) if not opening else Color(0.6, 0.7, 1.0)


func film_name() -> String:
	return "mountain"


## One heavy bar that cracks open from the middle.
func draw_mark(on: Control, at: Vector2, w: float, age: float) -> void:
	var k := CreatureModel.ease_by((age - 0.05) / 0.3, "out")
	if k <= 0.0:
		return
	var half := w * 0.58 * k
	for side in [-1.0, 1.0]:
		var a := at + Vector2(5.0 * side, 22.0)
		on.draw_colored_polygon(PackedVector2Array([a, a + Vector2(half * side, 2.0), a + Vector2(half * side * 0.97, 6.0), a + Vector2(-4.0 * side, 9.0)]),
			Color(1.0, 0.55, 0.16, 0.95))
