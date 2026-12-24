class_name EvolutionHunt
extends EvolutionStage
## The Hunt: Cindrel becomes Pyrefang (step 502). Two wolves of flame come out of the dark and circle the fox; it runs with
## them, burning whiter with every stride; they leap into it, and what comes down is not a fox. Then it howls.
## The beats (seconds) sit on a 128 bpm grid from RUN to NAME. tools/audio/evolution_score.py reads them from this file:
## bake the sound track again after moving one.

const WAKE := 1.9        # its eyes open
const CALL := 2.7        # the runes light, the wolves come
const RUN := 5.0
const JOIN := 6.875       # the wolves leap into it
const SWAP := 7.58        # fox becomes wolf, behind the light
const LEAP := 7.95
const LAND := 8.75
const HOWL := 10.625      # its head goes back
const NAME := 12.5
const END := 15.2

const SPEED := 9.0       # m/s the floor runs under them

var _wolves: Array[Actor] = []
var _run := 0.0          # 0 standing .. 1 at full speed
var _scroll := 0.0
var _embers: GPUParticles3D
var _streaks: GPUParticles3D
var _trail: GPUParticles3D
var _mane: GPUParticles3D
var _pillars: Array[GPUParticles3D] = []
var _wave := -1.0


func _script() -> void:
	length = END
	name_at = NAME
	sky.set_shader_parameter(&"moon_dir", Vector3(0.12, 0.27, -1.0))
	sky.set_shader_parameter(&"moon", 1.0)
	sky.set_shader_parameter(&"moon_size", 0.21)
	sky.set_shader_parameter(&"zenith", Color(0.012, 0.02, 0.05))
	sky.set_shader_parameter(&"horizon", Color(0.09, 0.14, 0.26))
	ground.set_shader_parameter(&"rock", Color(0.13, 0.15, 0.19))
	ground.set_shader_parameter(&"rune_color", Color(1.0, 0.55, 0.16))
	for side in [1.0, -1.0]:
		var w := spirit(SliceContent.pyrefang(), 0.0, 1.0)
		w.ghost.set_shader_parameter(&"alpha", 0.0)
		flames(Vector3(0, 0.8, 0), 0.3, 40, 0.42, Vector3.ZERO, w).local_coords = true   # they stay on it through a cut
		w.set_meta(&"side", side)
		_wolves.append(w)
	_embers = embers(70)
	_streaks = streaks(70, 24.0)
	_trail = flames(Vector3(0, 0.75, 0.2), 0.3, 140, 0.58, Vector3(0, 0, 4.0))
	_mane = flames(Vector3(0, 0.72, 0.16), 0.13, 36, 0.3, Vector3.ZERO, to_actor.model.hips)
	for x in [-5.2, -2.9, 2.9, 5.2]:
		_pillars.append(flames(Vector3(x, 0.0, 4.2 + absf(x) * 0.25), 0.35, 60, 1.1))
	to_actor.visible = false

	# 1. The ember, then the face over it.
	shot(0.0, CALL, [[0.0, Vector3(0.14, 0.62, -0.85), Vector3(0.0, 0.67, 0.0), 30.0],
		[1.35, Vector3(0.27, 0.98, -1.2), Vector3(0.0, 1.02, 0.0), 32.0],
		[CALL, Vector3(0.36, 1.16, -1.45), Vector3(0.0, 1.17, 0.0), 32.0]], {"focus": 2.2, "hand": 0.006})
	# 2. From behind: the fox small before the moon, the wolves going round.
	shot(CALL, RUN, [[CALL, Vector3(-1.9, 1.5, 6.6), Vector3(0.1, 1.35, 0.0), 40.0],
		[RUN, Vector3(0.5, 0.8, 5.3), Vector3(0.1, 1.4, 0.0), 40.0]], {"hand": 0.012})
	# 3. Beside them at a run.
	shot(RUN, JOIN + 0.05, [[RUN, Vector3(5.6, 0.9, -1.7), Vector3(0.0, 1.08, 0.25), 37.0],
		[JOIN, Vector3(4.5, 0.7, -2.6), Vector3(0.0, 1.08, 0.0), 37.0]], {"hand": 0.03, "roll": [0.03, -0.04]})
	# 4. In front, low: white with heat, straight at you, and over.
	shot(JOIN + 0.05, LAND - 0.28, [[JOIN, Vector3(0.6, 0.5, -6.6), Vector3(0.0, 1.1, 0.0), 36.0],
		[LEAP, Vector3(0.25, 0.4, -5.6), Vector3(0.0, 1.2, 0.0), 40.0],
		[LAND - 0.28, Vector3(0.05, 0.4, -5.4), Vector3(0.0, 2.7, -2.2), 58.0]], {"hand": 0.03})
	# 5. The landing.
	shot(LAND - 0.28, HOWL - 0.45, [[LAND - 0.28, Vector3(-2.7, 0.45, -3.8), Vector3(0.0, 1.9, 0.0), 42.0],
		[LAND + 0.3, Vector3(-2.5, 0.4, -3.6), Vector3(0.0, 0.95, 0.0), 38.0],
		[HOWL - 0.45, Vector3(-1.5, 0.7, -4.4), Vector3(0.0, 1.5, 0.0), 36.0]], {"hand": 0.012})
	# 6. The howl, from the side, its muzzle against the moon.
	shot(HOWL - 0.45, NAME - 0.25, [[HOWL - 0.45, Vector3(4.6, 1.25, -1.5), Vector3(0.0, 1.8, -0.25), 32.0],
		[NAME - 0.25, Vector3(4.0, 0.95, -0.9), Vector3(0.0, 1.95, -0.25), 32.0]], {"hand": 0.012})
	# 7. The pack, and its name.
	shot(NAME - 0.25, END, [[NAME - 0.25, Vector3(1.0, 0.55, -5.9), Vector3(0.0, 1.35, 0.0), 40.0],
		[NAME + 0.4, Vector3(0.65, 0.55, -5.2), Vector3(0.0, 1.25, 0.0), 38.0],
		[END, Vector3(0.3, 0.58, -4.8), Vector3(0.0, 1.22, 0.0), 37.0]], {"hand": 0.012})

	cue(0.0, func():
		from_actor.act("evo_wake", 3.4)
		_embers.emitting = true)
	cue(CALL, func():
		for w in _wolves:
			(w.get_child(1) as GPUParticles3D).emitting = true)
	cue(RUN - 0.35, func(): from_actor.act("windup", 0.6))
	cue(RUN, func():
		_streaks.emitting = true
		from_actor.model.reset())
	cue(RUN + 0.7, func(): _trail.emitting = true)
	cue(JOIN, func():
		flash(0.55)
		jolt(0.4)
		spray(Vector3(0, 0.9, 0), 50, 7.0, 90.0, 0.7)
		for w in _wolves:
			w.visible = false
			(w.get_child(1) as GPUParticles3D).emitting = false)
	cue(SWAP, func():
		flash(0.8)
		jolt(0.35)
		from_actor.visible = false
		to_actor.visible = true)
	cue(LEAP - 0.12, func():
		to_actor.act("evo_leap", 1.0)
		slow(0.55, 14.0))
	cue(LAND - 0.28, func():
		flash(0.7)
		slow(1.0, 30.0)
		_streaks.emitting = false
		_trail.emitting = false
		_trail.visible = false
		_streaks.visible = false)
	cue(LAND, func():
		to_actor.act("evo_land", 1.75)
		jolt(0.85)
		_wave = 0.1
		spray(Vector3(0, 0.15, 0), 110, 9.0, 80.0, 1.0)
		dust(Vector3.ZERO, 40, 6.0, Color(0.14, 0.14, 0.15))
		_mane.emitting = true
		slow(0.4, 9.0))
	cue(LAND + 0.75, func(): slow(1.0, 3.0))
	cue(HOWL - 0.45, func():
		_wave = -1.0
		to_actor.act("evo_howl", 2.0))
	cue(HOWL, func():
		jolt(0.3)
		for p in _pillars:
			p.emitting = true)
	cue(NAME - 0.25, func():
		to_actor.act("evo_stalk", 4.0)
		for w in _wolves:
			w.visible = true
			w.model.reset()
			w.model.trigger("evo_stalk", 4.0)
			(w.get_child(1) as GPUParticles3D).emitting = true)
	cue(NAME, func():
		jolt(0.5)
		_wave = 0.1
		spray(Vector3(0, 0.3, 0.4), 90, 9.0, 60.0, 1.1))


func _tick(dt: float) -> void:
	var fox := from_actor
	var wolf := to_actor
	# The ember beats, and lights the chest and chin.
	var heart := maxf(beat(0.35), beat(1.2)) + beat(WAKE, 0.8)
	var opening := 1.0 - ramp(CALL, CALL + 0.1)
	core.position = Vector3(0, 0.62, -0.75) if t < CALL else Vector3(0, 0.5, -0.9)
	if fox.model.skin:
		fox.model.skin.hold_blinks()
		fox.model.skin.lids = 1.0 - smoothstep(WAKE - 0.1, WAKE + 0.12, t)
	# Running: the floor slides, the bodies stay.
	_run = ramp(RUN - 0.1, RUN + 0.35) * (1.0 - ramp(LEAP, LEAP + 0.15))
	var skid := (1.0 - ramp(LAND, LAND + 0.9)) * 5.0 * step_at(LAND)
	_scroll -= (SPEED * _run + skid) * dt
	ground.set_shader_parameter(&"scroll", Vector2(0.0, _scroll))
	for a in [fox, wolf]:
		a.velocity = Vector3(0, 0, -SPEED * _run)
	# White heat climbs the fox, hides the change, then burns off the wolf.
	fox.burn(ramp(RUN + 0.45, JOIN + 0.1))
	fox.heat.set_shader_parameter(&"hi", 1.7)
	var stretch := ramp(JOIN, SWAP)
	fox.scale = Vector3(1.0 + 0.10 * stretch, 1.0 + 0.28 * stretch, 1.0 + 0.10 * stretch)
	var cool := ramp(LAND + 0.35, LAND + 1.55)
	wolf.burn(1.0 - cool)
	wolf.scale = Vector3.ONE * lerpf(0.86, 1.0, ramp(SWAP, LEAP))
	var hot := maxf(ramp(RUN + 0.5, JOIN), 0.0) * (1.0 - cool)
	core.light_energy = opening * (0.16 + 0.5 * heart) + (1.0 - opening) * (0.15 + 2.6 * hot) \
		+ 1.5 * beat(LAND, 1.0)
	core.omni_range = 3.0 if t < CALL else 7.0
	# The leap goes over the camera; the landing drops in from above.
	if t >= LEAP and t < LAND - 0.28:
		var u := (t - LEAP) / (LAND - 0.28 - LEAP)
		wolf.position = Vector3(0, 1.9 * u - 0.5 * u * u, -2.3 * u)
		_trail.position = wolf.position + Vector3(0, 0.75, 0.2)
	elif t >= LAND - 0.28 and t < LAND:
		var u := (t - LAND + 0.28) / 0.28
		wolf.position = Vector3(0, 3.0 * (1.0 - u * u), 0.9 * (1.0 - u))
	elif t >= LAND:
		wolf.position = Vector3.ZERO
	# The wolves: round the fox, then beside it, then into it; at the end they stand behind.
	var come := ramp(CALL + 0.1, CALL + 0.7)
	for w in _wolves:
		var side: float = w.get_meta(&"side")
		if t < RUN:
			var a := (t - CALL) * 1.9 + (0.0 if side > 0.0 else PI)
			var r := lerpf(5.0, 2.35, ramp(CALL, CALL + 1.4))
			w.position = Vector3(cos(a), 0.0, sin(a)) * r
			w.rotation.y = atan2(-(-sin(a)), -cos(a))
			w.velocity = Vector3(-sin(a), 0.0, cos(a)) * r * 1.9
		elif t < JOIN:
			var near := ramp(JOIN - 0.45, JOIN)
			w.position = Vector3(1.0 * side, 0.45 * sin(near * PI), 1.55 * side + 0.3 * sin(t * 2.1 + side)).lerp(Vector3.ZERO, near * near)
			w.rotation.y = 0.0
			w.velocity = Vector3(0, 0, -SPEED)
		else:
			w.position = Vector3(1.9 * side, 0.0, 1.7)
			w.rotation.y = -0.22 * side
			w.velocity = Vector3.ZERO
			come = 0.85 * ramp(NAME - 0.2, NAME + 0.5)
		w.ghost.set_shader_parameter(&"alpha", come)
	# Runes: drawn round as the wolves come, gone in the run, back for the name.
	ground.set_shader_parameter(&"rune", ramp(CALL + 0.1, CALL + 1.3) if t < RUN else (ramp(NAME - 0.2, NAME + 0.4) if t > LAND else 0.0))
	ground.set_shader_parameter(&"rune_power", 0.9 + 0.3 * sin(t * 3.0))
	if _wave > 0.0:
		_wave += 9.0 * dt
	ground.set_shader_parameter(&"ring_wave", _wave)
	ground.set_shader_parameter(&"crack", 3.2 * ramp(LAND, LAND + 0.15))
	ground.set_shader_parameter(&"crack_power", 1.4 * (1.0 - 0.75 * ramp(LAND + 0.4, LAND + 2.0)) + 0.6 * ramp(NAME, NAME + 0.3))
	# Light: a cold moon behind them; a warm key only on faces.
	var dark := opening
	var face := t > RUN and t < JOIN
	if t < CALL:
		aim(key, Vector3(-2.5, 1.8, -2.0), 0.35 + 0.35 * ramp(WAKE, WAKE + 0.4))
		aim(rim, Vector3(2.4, 2.2, 2.6), 1.3)
	elif t < RUN:
		aim(key, Vector3(-3.0, 1.5, 2.5), 0.12)
		aim(rim, Vector3(0.6, 1.9, -5.0), 2.4)
	elif face:
		aim(key, Vector3(3.5, 2.4, -3.5), 0.55)
		aim(rim, Vector3(-3.0, 2.2, 1.5), 1.8)
	elif t < HOWL - 0.45:
		aim(key, Vector3(-3.0, 2.2, -3.4), 0.55 * ramp(LAND, LAND + 1.2))
		aim(rim, Vector3(2.8, 2.6, 3.0), 2.2)
	elif t < NAME - 0.25:
		aim(key, Vector3(3.4, 1.4, -3.0), 0.22)
		aim(rim, Vector3(-4.0, 2.4, 0.6), 2.8)
	else:
		aim(key, Vector3(2.6, 2.2, -3.6), 0.75)
		aim(rim, Vector3(-2.4, 2.8, 3.2), 2.4)
	var beside := t > HOWL - 0.45 and t < NAME - 0.25
	sky.set_shader_parameter(&"moon_dir", Vector3(-1.0, 0.2, 0.2) if beside else (Vector3(0.12, 0.27, -1.0) if t < NAME - 0.25 else Vector3(-0.42, 0.42, 1.0)))
	sky.set_shader_parameter(&"lift", lerpf(1.0, 0.35, dark))
	sky.set_shader_parameter(&"slide", _scroll * 0.012)
	sky.set_shader_parameter(&"glow_at_horizon", 0.35 * ramp(HOWL, HOWL + 0.5))


## Three claw marks, torn from left to right.
func draw_mark(on: Control, at: Vector2, w: float, age: float) -> void:
	for i in 3:
		var k := CreatureModel.ease_by((age - 0.08 - 0.05 * i) / 0.22, "out")
		if k <= 0.0:
			continue
		var a := at + Vector2(-w * 0.62 + 26.0 * i, 26.0 + 8.0 * i)
		var b := a + Vector2(w * 1.2, -11.0) * k
		var thick := (5.0 - 1.2 * i) * lerpf(2.2, 1.0, smoothstep(0.1, 0.6, age))
		var mid := a.lerp(b, 0.45)
		var up := Vector2(0, thick * 0.5)
		on.draw_colored_polygon(PackedVector2Array([a, mid - up, b, mid + up]), Color(1.0, 0.62, 0.2, 0.9 - 0.22 * i))
