class_name FinishCandle
extends BossFinish
## Last Candle: Ashveil, who is mostly smoke. The boss strikes it twice and hits nothing. Three rings of burning script close round the boss,
## the staff comes down, and it burns as a candle does, from the top. Then Ashveil shuts its hand, and the light goes out.

const BLOW1 := 1.35
const BACK1 := 1.6           # out of the smoke, somewhere else
const BLOW2 := 2.35
const BACK2 := 2.6
const RINGS := [2.95, 3.2, 3.45]
const BIND := 3.85           # they close
const RAISE := 3.95
const CAST := 4.65
const SNUFF := 6.0           # dark
const HIT := 6.35            # what is left falls down
const NAME := 6.75
const END := 9.4

const SMOKE := Color(0.22, 0.2, 0.24)
const SPOTS := [Vector3(-3.0, 0, 0.3), Vector3(0.2, 0, 4.0), Vector3(-4.2, 0, 1.2)]

var _rings: Array = []             # {node, mat}
var _candle: GPUParticles3D
var _palm: GPUParticles3D
var _wisps: Array[GPUParticles3D] = []


func film_name() -> String:
	return "finish_candle"


func _arms() -> Array:
	return ["Staff", "Wand"]


func _script() -> void:
	length = END
	name_at = NAME
	title = "LAST CANDLE"
	horizon = 0.12
	_build_chunks(12)
	for i in 3:
		var mat := ShaderMaterial.new()
		mat.shader = EvolutionWick.GLYPHS
		mat.set_shader_parameter(&"letters", 34.0 + 6.0 * i)
		mat.set_shader_parameter(&"tall", 0.075)
		mat.set_shader_parameter(&"gap", 0.0)
		mat.set_shader_parameter(&"seed", 3.7 * i)
		var q := QuadMesh.new()
		q.size = Vector2(2, 2)
		var n := _mesh(q, mat, Vector3.ZERO)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rings.append({"node": n, "mat": mat})
	_candle = flames(Vector3.ZERO, 1.3, 150, 1.7, Vector3(0, 4.0, 0))
	_palm = flames(Vector3.ZERO, 0.03, 30, 0.26)
	_palm.lifetime = 0.5
	for i in 2:
		_wisps.append(smoke_bank(Vector3.ZERO, Vector3(0.35, 0.8, 0.35), 40, SMOKE, null, 1.3))
	# The heat stands on its head: it burns from the top down.
	foe.heat.set_shader_parameter(&"lo", foe_tall)
	foe.heat.set_shader_parameter(&"hi", 0.0)

	walk(me, 0.0, BACK1, SPOTS[0], SPOTS[0], 0.0, Vector3.RIGHT)
	walk(me, BACK1, BACK2, SPOTS[1], SPOTS[1], 0.0, foe_at - SPOTS[1])
	walk(me, BACK2, SNUFF - 0.4, SPOTS[2], SPOTS[2], 0.0, foe_at - SPOTS[2])
	walk(me, SNUFF - 0.4, END, SPOTS[2], SPOTS[2], 0.0, Vector3(-0.8, 0, 1.0))

	# 1. Head bowed. It lets it come.
	shot(0.0, BLOW1 - 0.4, [[0.0, Vector3(-6.2, 1.0, 2.5), Vector3(0.0, 2.2, 0.0), 45.0],
		[BLOW1 - 0.4, Vector3(-5.8, 1.05, 2.3), Vector3(0.0, 2.1, 0.0), 43.0]], {"hand": 0.006})
	# 2. Smoke, and smoke.
	shot(BLOW1 - 0.4, RINGS[0] - 0.12, [[BLOW1 - 0.4, Vector3(-4.0, 0.9, 9.4), Vector3(-0.9, 1.6, 0.0), 42.0],
		[RINGS[0] - 0.12, Vector3(-2.4, 0.8, 10.2), Vector3(-0.6, 1.6, 0.0), 42.0]], {"hand": 0.015})
	# 3. The script goes round it.
	shot(RINGS[0] - 0.12, RAISE, [[RINGS[0] - 0.12, Vector3(-1.4, 4.4, 8.2), Vector3(2.4, 1.6, 0.0), 44.0],
		[RAISE, Vector3(1.0, 2.6, 8.4), Vector3(2.4, 1.9, 0.0), 42.0]], {"hand": 0.012})
	# 4. The staff.
	shot(RAISE, CAST - 0.04, [[RAISE, Vector3(-6.0, 0.7, 3.3), Vector3(-3.6, 1.6, 0.9), 42.0],
		[CAST - 0.04, Vector3(-5.8, 0.6, 3.0), Vector3(-3.4, 1.7, 0.8), 40.0]], {"hand": 0.008})
	# 5. A candle.
	shot(CAST - 0.04, SNUFF - 0.4, [[CAST - 0.04, Vector3(-5.8, 0.7, 7.8), Vector3(0.4, 2.5, 0.0), 48.0],
		[SNUFF - 0.4, Vector3(-6.4, 0.9, 7.2), Vector3(0.0, 2.6, 0.0), 47.0]], {"hand": 0.014})
	# 6. The hand shuts.
	shot(SNUFF - 0.4, END, [[SNUFF - 0.4, Vector3(-6.7, 1.15, 4.2), Vector3(-3.6, 1.35, 0.8), 38.0],
		[SNUFF + 0.2, Vector3(-6.6, 1.1, 4.0), Vector3(-3.6, 1.35, 0.8), 37.0],
		[END, Vector3(-6.9, 0.95, 4.4), Vector3(-3.7, 1.3, 0.9), 38.0]], {"hand": 0.006})

	cue(0.0, func():
		mood(arena(Vector3(-2.6, 2.4, 3.4), 1.2, 2.4))
		_embers.emitting = true
		me.act("evo_bow", 5.0)
		roar(1.0))
	cue(0.3, func(): jolt(0.4))
	blow(BLOW1, Move.STRIKE, 2.0, 0.6)
	blow(BLOW2, Move.STRIKE2, 1.8, 0.6)
	for i in 2:
		cue([BLOW1, BLOW2][i] - 0.04, func(): _to_smoke(i))
		cue([BACK1, BACK2][i], func():
			me.visible = true
			me.model.reset()
			dust(SPOTS[i + 1] + Vector3(0, 0.6, 0), 14, 1.4, SMOKE, 1.1, 1.0)
			spray(SPOTS[i + 1] + Vector3(0, 0.9, 0), 24, 3.0, 180.0, 0.6)
			me.act("evo_gather" if i == 1 else "evo_oracle", 1.3 if i == 1 else 0.9))
	for i in 3:
		cue(RINGS[i], func():
			jolt(0.2)
			spray(foe_at + Vector3(0, 0.4 + 1.3 * i, 2.6), 16, 3.0, 180.0, 0.5))
	cue(BIND, func():
		foe_looks = false
		foe.act(_move(Move.REEL), 6.0)
		flash(0.3)
		jolt(0.5))
	cue(RAISE, func(): me.act("evo_lift", CAST - RAISE + 0.3))
	cue(CAST - 0.12, func(): me.act("evo_strike", 1.6))
	cue(CAST, func():
		flash(0.9)
		jolt(0.9)
		_wave = 0.3
		_candle.emitting = true
		dust(me.position, 20, 5.0)
		spray(foe_at + Vector3(0, foe_tall, 0), 120, 12.0, 80.0, 1.2))
	cue(SNUFF - 0.4, func(): me.act("fin_snuff", 5.0))
	cue(SNUFF - 0.34, func(): _palm.emitting = true)
	cue(SNUFF, _put_out)
	cue(HIT, func():
		jolt(0.4)
		dust(foe_at, 40, 4.0, SMOKE.darkened(0.3), 2.2, 2.6)
		_wisps[0].emitting = false)
	cue(NAME - 0.05, func():
		_palm.emitting = true
		_embers.emitting = true)


## The blow goes through: nobody there.
func _to_smoke(i: int) -> void:
	me.visible = false
	var at := me.position + Vector3(0, tall * 0.5, 0)
	_wisps[i].position = at
	_wisps[i].emitting = true
	dust(at, 26, 3.4, SMOKE, 1.4, 1.5)
	spray(at, 40, 4.0, 180.0, 0.8)
	over(0.3, func(u: float):
		if u >= 1.0:
			_wisps[i].emitting = false)


## Out: no fire, no boss, only a shape of ash that has not yet noticed.
func _put_out() -> void:
	_candle.emitting = false
	_candle.visible = false
	_palm.emitting = false
	_embers.emitting = false
	foe.visible = false
	var dark := arena(Vector3(-2.0, 1.6, 3.0), 0.32, 1.7, Vector3(1.6, 2.2, -3.6))
	dark.sky.lift = 0.35
	dark.air = [Color(0.42, 0.46, 0.62), 0.12]
	mood(dark)
	_wisps[0].position = foe_at + Vector3(0, 1.4, 0)
	_wisps[0].emitting = true
	for c: Dictionary in _chunks:
		c.node.position = foe_at + Vector3(_rng.randf_range(-1.2, 1.2), _rng.randf_range(0.5, foe_tall * 0.7), _rng.randf_range(-1, 1))
		c.node.visible = true
		c["vel"] = Vector3.ZERO


func _tick(dt: float) -> void:
	if t >= CAST and t < SNUFF:
		foe_burn = pow(ramp(CAST, SNUFF - 0.2), 0.7)
	if t >= BIND:
		foe_shake = 0.05 * (1.0 - ramp(SNUFF - 0.2, SNUFF))
	horizon = lerpf(0.12, 0.45, ramp(CAST, CAST + 0.2)) * (1.0 - ramp(SNUFF - 0.02, SNUFF + 0.04))
	super(dt)
	_candle.position = foe_at + Vector3(0, lerpf(foe_tall * 0.85, 0.5, ramp(CAST, SNUFF)), 0)
	var wide := maxf(foe_front, 1.8)
	for i in 3:
		var r: Dictionary = _rings[i]
		var drawn := ramp(RINGS[i], RINGS[i] + 0.55)
		var shut := ramp(BIND - 0.15, BIND)
		var node: MeshInstance3D = r.node
		node.visible = drawn > 0.0 and t < SNUFF
		node.position = foe_at + Vector3(0, foe_tall * (0.2 + 0.27 * i), 0)
		var lie := Basis(Vector3.RIGHT, -PI * 0.5 + [0.14, -0.1, 0.12][i] * (1.0 - 0.5 * shut)) * Basis(Vector3.BACK, t * [0.9, -1.2, 1.5][i])
		node.basis = lie.scaled(Vector3.ONE * lerpf(wide * 2.0, wide * 1.35, shut))
		(r.mat as ShaderMaterial).set_shader_parameter(&"drawn", drawn)
		(r.mat as ShaderMaterial).set_shader_parameter(&"power", 0.9 + 1.3 * beat(BIND, 0.6) + 0.9 * ramp(CAST, CAST + 0.1))
	var hand := me.model.find_child("hand_l", true, false) as Node3D
	_palm.position = (hand.global_position if hand != null else me.position + Vector3(0, 1.1, 0)) + Vector3(0, 0.1, 0)


func _light(dt: float) -> void:
	super(dt)
	sky.set_shader_parameter(&"glow_at_horizon", horizon)
	if t >= SNUFF:       # only the flame in its palm
		core.position = _palm.position + Vector3(-0.2, 0.15, 0.35)
		core.omni_range = 4.0
		core.light_energy = 1.7 * ramp(NAME - 0.05, NAME + 0.25) * (0.85 + 0.15 * sin(t * 21.0))
	elif t >= CAST:
		core.position = foe_at + Vector3(-1.0, foe_tall * 0.8, 2.4)
		core.omni_range = 16.0
		core.light_energy = 6.0 * (0.85 + 0.15 * sin(t * 27.0))


## One flame under the middle of the name, and its light along the line.
func draw_mark(on: Control, at: Vector2, w: float, age: float) -> void:
	super(on, at, w, age * 0.6)
	var k := smoothstep(0.0, 0.3, age)
	if k <= 0.01:
		return
	var h := 15.0 * k * (1.0 + 0.1 * sin(age * 19.0))
	var p := at + Vector2(0.8 * sin(age * 11.0), 31.0)
	on.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -h), p + Vector2(4.5 * k, 0), p + Vector2(0, 5.0 * k), p + Vector2(-4.5 * k, 0)]),
		Color(1.0, 0.88, 0.6, 0.95 * k))
