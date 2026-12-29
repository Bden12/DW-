class_name FinishMountain
extends BossFinish
## Mountainfall: Magmaul, the slow one. It does not dodge. It walks through the roar, takes the blow in one hand and stops it dead; then it is
## the boss that cannot keep up: a fist, a fist that lifts it off the ground, a pillar of rock that gets there first, and the way down.

const STEPS := [0.35, 0.85, 1.35]
const CATCH := 1.95
const FIST := 2.85
const UPPER := 3.35          # off the ground with it
const PILLAR := 3.75         # the rock goes up under Magmaul
const TOP := 4.65            # over it, both fists up
const HIT := 5.3             # down
const RISE := 6.1
const NAME := 6.6
const END := 9.4

const HIGH := 7.4            # metres: where the pillar stops
const FALL_X := 3.4

var _pillar: MeshInstance3D
var _vents: Array[GPUParticles3D] = []
var _foe_up := 0.0


func film_name() -> String:
	return "finish_mountain"


func _arms() -> Array:
	return ["Breakers", "Warhammer", "Mace", "Greatblade", "Double-Head Axe", "Flail"]


func _script() -> void:
	length = END
	name_at = NAME
	title = "MOUNTAINFALL"
	foe_at = Vector3(3.0, 0, 0)
	_build_chunks(28)
	var slab := ShaderMaterial.new()
	slab.shader = ROCK
	_pillar = _mesh(boulder(), slab, Vector3(0, -12, 0))
	_pillar.scale = Vector3(2.7, 11.0, 2.7)
	_pillar.set_instance_shader_parameter(&"glow", 0.7)
	for x in [-3.4, -0.6, 3.6, 6.4]:
		_vents.append(flames(Vector3(FALL_X + x - 1.5, 0.0, -2.6 - 0.2 * absf(x)), 0.3, 60, 1.2, Vector3(0, 2.4, 0)))
	ground.set_shader_parameter(&"crack_color", Color(1.0, 0.36, 0.05))

	var meet := Vector3(foe_at.x - foe_front - 2.6, 0, 0)
	var top := Vector3(FALL_X - 1.5, HIGH, 0.0)
	var over_it := Vector3(FALL_X - 0.6, HIGH + 0.5, 0.2)
	var down := Vector3(FALL_X - 0.8, 0, 0.6)
	walk(me, 0.0, STEPS[2] + 0.1, meet - Vector3(3.2, 0, 0), meet, 0.0)
	walk(me, STEPS[2] + 0.1, FIST - 0.2, meet, meet - Vector3(0.25, 0, 0), 0.0, Vector3.RIGHT, "out")
	walk(me, FIST - 0.2, FIST, meet - Vector3(0.25, 0, 0), meet + Vector3(0.7, 0, 0), 0.0, Vector3.RIGHT)
	walk(me, UPPER - 0.2, UPPER, meet + Vector3(0.7, 0, 0), meet + Vector3(1.9, 0, 0), 0.0, Vector3.RIGHT)
	walk(me, PILLAR, TOP - 0.1, meet + Vector3(1.9, 0, 0), top, 0.0, Vector3.RIGHT, "out")
	walk(me, TOP - 0.1, HIT - 0.22, top, over_it, 0.3, Vector3.RIGHT)
	walk(me, HIT - 0.22, HIT, over_it, down, 0.0, Vector3.RIGHT, "in")
	walk(me, HIT, END, down, down, 0.0, Vector3(-0.55, 0, 1.0))

	# 1. Its feet. It is in no hurry.
	shot(0.0, STEPS[2] - 0.1, [[0.0, Vector3(meet.x - 6.6, 0.4, 3.0), Vector3(meet.x + 0.4, 1.9, 0.0), 44.0],
		[STEPS[2] - 0.1, Vector3(meet.x - 4.9, 0.45, 3.3), Vector3(meet.x + 1.2, 2.0, 0.0), 46.0]], {"hand": 0.012})
	# 2. The blow, and the hand.
	shot(STEPS[2] - 0.1, FIST - 0.25, [[STEPS[2] - 0.1, Vector3(meet.x - 0.6, 0.6, 7.6), Vector3(meet.x + 1.7, 1.9, 0.0), 44.0],
		[CATCH, Vector3(meet.x - 0.2, 0.6, 6.6), Vector3(meet.x + 1.5, 1.8, 0.0), 42.0],
		[FIST - 0.25, Vector3(meet.x - 0.1, 0.7, 5.0), Vector3(meet.x + 1.0, 1.8, 0.0), 40.0]], {"hand": 0.012})
	# 3. Two fists.
	shot(FIST - 0.25, PILLAR - 0.05, [[FIST - 0.25, Vector3(meet.x + 0.4, 0.6, 8.6), Vector3(meet.x + 2.6, 1.9, 0.0), 46.0],
		[PILLAR - 0.05, Vector3(meet.x + 1.4, 0.4, 8.2), Vector3(meet.x + 3.2, 3.2, 0.0), 50.0]], {"hand": 0.03})
	# 4. Up past it.
	shot(PILLAR - 0.05, TOP - 0.12, [[PILLAR - 0.05, Vector3(meet.x - 2.2, 0.8, 7.4), Vector3(FALL_X - 1.2, 2.6, 0.0), 54.0],
		[TOP - 0.12, Vector3(meet.x - 1.4, 5.4, 8.6), Vector3(FALL_X - 0.8, 7.0, 0.0), 52.0]], {"hand": 0.025})
	# 5. The top: from under, against the sky; then down.
	shot(TOP - 0.12, HIT - 0.16, [[TOP - 0.12, Vector3(FALL_X + 2.6, 6.2, 8.2), Vector3(FALL_X - 0.2, HIGH + 0.7, 0.0), 50.0],
		[HIT - 0.16, Vector3(FALL_X + 3.0, 5.9, 7.6), Vector3(FALL_X - 0.2, HIGH + 0.9, 0.0), 47.0]], {"hand": 0.008})
	shot(HIT - 0.16, RISE - 0.05, [[HIT - 0.16, Vector3(FALL_X - 4.5, 1.1, 11.5), Vector3(FALL_X, 2.4, 0.0), 50.0],
		[RISE - 0.05, Vector3(FALL_X - 4.7, 1.2, 12.3), Vector3(FALL_X, 2.2, 0.0), 50.0]], {"hand": 0.02})
	# 6. What stands up out of it.
	shot(RISE - 0.05, END, [[RISE - 0.05, Vector3(FALL_X - 3.0, 0.5, 5.4), Vector3(FALL_X - 0.8, 1.0, 0.5), 40.0],
		[NAME + 0.3, Vector3(FALL_X - 3.2, 0.5, 5.9), Vector3(FALL_X - 0.8, 1.5, 0.5), 41.0],
		[END, Vector3(FALL_X - 3.5, 0.5, 6.7), Vector3(FALL_X - 0.8, 1.6, 0.5), 41.0]], {"hand": 0.01})

	cue(0.0, func():
		mood(arena(Vector3(-2.6, 2.6, 3.6), 1.35))
		_embers.emitting = true
		roar(1.4))
	for at: float in STEPS:
		cue(at, func():
			jolt(0.4)
			dust(me.position + Vector3(0.3, 0.05, 0), 12, 2.6, DUST, 0.9, 1.0)
			spray(me.position + Vector3(0.3, 0.05, 0), 14, 3.5, 80.0, 0.5))
	blow(CATCH, Move.STRIKE, 2.3, 1.0)
	cue(CATCH - 0.2, func(): me.act("fin_catch", 1.6))
	cue(CATCH, func():
		flash(0.5)
		_wave = 0.3
		spray(me.position + Vector3(1.0, 1.5, 0), 110, 11.0, 180.0, 0.9)
		dust(me.position, 40, 8.0, DUST, 1.8, 1.8)
		slow(0.1, 40.0))
	cue(CATCH + 0.38, func(): slow(1.0, 7.0))
	cue(FIST - 0.2, func(): me.act("gt_cross", 0.5))
	cue(FIST, func(): hurt(me.position + Vector3(1.4, 1.6, 0.4), 0.8, 1.0, 0.5))
	cue(UPPER - 0.2, func(): me.act("gt_upper", 0.6))
	cue(UPPER, func():
		hurt(me.position + Vector3(1.5, 2.0, 0.4), 1.0, 0.0, 0.6)
		flash(0.45)
		foe_looks = false
		foe.act(_move(Move.REEL), 4.0)
		dust(Vector3(foe_at.x, 0.1, 0), 40, 7.0, DUST, 1.8, 1.8)
		slow(0.5, 20.0))
	cue(PILLAR, func():
		slow(1.0, 12.0)
		jolt(0.7)
		me.act("evo_brace", 1.4)
		dust(Vector3(me.position.x, 0.1, 0), 34, 6.0, DUST, 1.7, 2.0)
		spray(Vector3(me.position.x, 0.2, 0), 70, 9.0, 70.0, 0.9))
	cue(TOP - 0.12, func():
		mood(arena(Vector3(3.0, 1.0, 3.0), 1.3, 3.0, Vector3(-2.6, 1.8, -3.4)))
		me.act("evo_slam", 0.45 / EvolutionMoves.SLAM_AT)
		slow(0.55, 14.0))
	cue(HIT - 0.24, func():
		mood(arena(Vector3(-2.6, 2.6, 3.6), 1.35))
		slow(1.0, 40.0))
	cue(HIT - 0.02, func():
		burst()
		for v in _vents:
			v.emitting = true)
	cue(HIT + 0.08, func():
		jolt(1.0)
		slow(0.35, 14.0))
	cue(RISE - 0.1, func():
		slow(1.0, 8.0)
		me.act("evo_rise", 0.9))
	cue(NAME, func():
		me.act("evo_loom", 5.0)
		jolt(0.6))


func _tick(dt: float) -> void:
	# The boss goes up with the fist and hangs there; it meets the ground under Magmaul.
	if t >= UPPER:
		if t < HIT - 0.22:
			_foe_up = 4.3 * (1.0 - pow(1.0 - ramp(UPPER, UPPER + 1.0), 2.0))
		else:
			_foe_up = 4.3 * (1.0 - pow(clampf((t - HIT + 0.22) / 0.2, 0.0, 1.0), 2.0))
		foe_at = Vector3(move_toward(foe_at.x, FALL_X + 0.6, 2.5 * dt), 0, -0.4)
		foe_burn = 0.18 + 0.3 * ramp(TOP, HIT)
	super(dt)
	if t >= UPPER and foe.visible:
		foe.position.y += _foe_up
		foe.rotation.z = 0.9 * ramp(UPPER, TOP)
	me.heat.set_shader_parameter(&"hi", 12.0 if t < HIT else 2.2)
	me.burn(0.35 * ramp(PILLAR, TOP) * (1.0 - ramp(RISE, NAME)))
	# The pillar: always just under its feet.
	_pillar.visible = t >= PILLAR and t < HIT - 0.02
	if _pillar.visible:
		_pillar.position = Vector3(me.position.x if t < TOP - 0.1 else FALL_X - 1.5, minf(me.position.y, HIGH) - 5.3, 0.0)
	var walked := 0.0
	for at: float in STEPS:
		walked += ramp(at, at + 0.1)
	ground.set_shader_parameter(&"crack", 0.7 * walked + 3.0 * ramp(CATCH, CATCH + 0.1) + 9.0 * ramp(HIT, HIT + 0.3))
	ground.set_shader_parameter(&"crack_width", 0.04 + 0.05 * ramp(HIT, HIT + 0.2))
	ground.set_shader_parameter(&"crack_power", 0.9 + 1.2 * beat(CATCH, 0.8) + 1.4 * beat(HIT, 1.4))
	horizon = 0.3 + 0.45 * ramp(HIT, HIT + 0.3)


## One heavy bar that cracks open from the middle (EvolutionMountain).
func draw_mark(on: Control, at: Vector2, w: float, age: float) -> void:
	var k := CreatureModel.ease_by((age - 0.05) / 0.3, "out")
	if k <= 0.0:
		return
	var half := w * 0.58 * k
	for side in [-1.0, 1.0]:
		var a := at + Vector2(5.0 * side, 22.0)
		on.draw_colored_polygon(PackedVector2Array([a, a + Vector2(half * side, 2.0), a + Vector2(half * side * 0.97, 6.0), a + Vector2(-4.0 * side, 9.0)]),
			Color(1.0, 0.55, 0.16, 0.95))
