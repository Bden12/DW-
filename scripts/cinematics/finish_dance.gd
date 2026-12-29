class_name FinishDance
extends BossFinish
## Ember Dance: Cindrel, the small one. Everything the boss does lands on an ember of it, still burning where it stood. Then it stops
## running away: five cuts from five sides, too fast to turn after, and a sixth straight through. It puts up its blade. Then the boss burns.

const BLOW1 := 1.5
const BLOW2 := 2.35
const CUTS := [3.0, 3.2, 3.4, 3.58, 3.74]
const LAST := 4.5            # the sixth
const SHEATH := 5.35
const HIT := 6.15            # it goes up
const NAME := 6.3
const END := 9.0

const THROUGH := Vector3(-5.6, 0, 1.0)     # where the last cut leaves it

var _echoes: Array[Actor] = []
var _burn: GPUParticles3D


func film_name() -> String:
	return "finish_dance"


func _arms() -> Array:
	return SliceContent.cindrel().arms


func _script() -> void:
	length = END
	name_at = NAME
	title = "EMBER DANCE"
	for i in 6:
		_echoes.append(echo())
	_build_chunks()
	_burn = flames(Vector3(0, 0, -0.6), 0.18, 60, 0.3, Vector3.ZERO, me.get_meta(&"weapon"))
	_burn.lifetime = 0.35
	ground.set_shader_parameter(&"rune_color", EMBER)

	var start := Vector3(-4.2, 0, 0)
	# Round the boss: each cut starts where the one before ended.
	var ring := [Vector3(-2.2, 0, 2.6), Vector3(5.4, 0, -1.6), Vector3(0.4, 0, -3.2), Vector3(4.4, 0, 2.9), Vector3(-1.6, 0, -2.4), Vector3(6.6, 0, 0.3)]
	walk(me, 0.0, BLOW1 - 0.16, start, start, 0.0, Vector3.RIGHT)
	walk(me, BLOW1 - 0.16, BLOW1 + 0.14, start, Vector3(-3.4, 0, 2.9), 0.5, Vector3.RIGHT, "out")
	walk(me, BLOW2 - 0.16, BLOW2 + 0.14, Vector3(-3.4, 0, 2.9), ring[0] + Vector3(-1.0, 0, 0.6), 1.2, Vector3.RIGHT, "out")
	for i in CUTS.size():
		var from: Vector3 = ring[i] if i > 0 else ring[0] + Vector3(-1.0, 0, 0.6)
		walk(me, CUTS[i] - 0.08, CUTS[i] + 0.08, from, ring[i + 1], 0.7 if i % 2 else 0.25)
	walk(me, LAST - 0.6, LAST - 0.07, ring[5], ring[5], 0.0, Vector3.LEFT)
	walk(me, LAST - 0.07, LAST + 0.1, ring[5], THROUGH, 0.0, Vector3.LEFT)
	walk(me, LAST + 0.1, END, THROUGH, THROUGH + Vector3(-0.5, 0, 0.1), 0.0, Vector3.LEFT, "out")

	# 1. How small it is, and how big that is.
	shot(0.0, BLOW1 - 0.35, [[0.0, Vector3(-6.7, 0.5, 1.5), Vector3(0.6, 2.2, 0.0), 46.0],
		[BLOW1 - 0.35, Vector3(-6.3, 0.75, 1.9), Vector3(0.6, 1.9, 0.0), 44.0]], {"hand": 0.015})
	# 2. Two blows, two embers.
	shot(BLOW1 - 0.35, CUTS[0] - 0.15, [[BLOW1 - 0.35, Vector3(-4.8, 0.9, 8.8), Vector3(-1.6, 1.5, 0.0), 42.0],
		[CUTS[0] - 0.15, Vector3(-2.6, 0.7, 8.4), Vector3(-0.9, 1.7, 0.0), 42.0]], {"hand": 0.025})
	# 3. The dance, going round it.
	shot(CUTS[0] - 0.15, LAST - 0.6, [[CUTS[0] - 0.15, Vector3(-3.0, 1.0, 8.2), Vector3(2.0, 1.8, 0.0), 48.0],
		[LAST - 0.6, Vector3(5.2, 1.5, 8.4), Vector3(2.0, 2.0, 0.0), 46.0]], {"hand": 0.03, "roll": [0.05, -0.05]})
	# 4. A breath: the blade, and the thing beyond it.
	shot(LAST - 0.6, LAST - 0.1, [[LAST - 0.6, Vector3(10.6, 0.7, 2.6), Vector3(4.6, 1.5, 0.0), 38.0],
		[LAST - 0.1, Vector3(10.2, 0.75, 2.4), Vector3(4.6, 1.5, 0.0), 35.0]], {"hand": 0.008})
	# 5. Straight through.
	shot(LAST - 0.1, SHEATH - 0.15, [[LAST - 0.1, Vector3(-1.4, 0.7, 11.2), Vector3(-0.9, 1.8, 0.0), 44.0],
		[SHEATH - 0.15, Vector3(-2.6, 0.6, 10.2), Vector3(-1.7, 1.7, 0.0), 42.0]], {"hand": 0.01})
	# 6. It does not look round.
	shot(SHEATH - 0.15, END, [[SHEATH - 0.15, Vector3(-8.3, 0.75, 1.9), Vector3(-4.6, 1.15, 0.6), 38.0],
		[HIT, Vector3(-8.5, 0.62, 2.0), Vector3(-4.4, 1.35, 0.5), 40.0],
		[END, Vector3(-8.95, 0.55, 2.3), Vector3(-4.2, 1.5, 0.4), 41.0]], {"hand": 0.01})

	cue(0.0, func():
		mood(arena(Vector3(-3.0, 2.6, 3.4)))
		_embers.emitting = true
		roar(1.3)
		me.act("lb_windup", 1.6))
	cue(0.3, func(): jolt(0.45))
	blow(BLOW1, Move.STRIKE, 2.4)
	blow(BLOW2, Move.STRIKE2, 1.8)
	for i in 2:
		cue([BLOW1, BLOW2][i] - 0.16, func():
			leave(_echoes[i], "evo_brace", 0.75)
			me.act("evo_leap", 0.4))
		cue([BLOW1, BLOW2][i], func(): spray(_echoes[i].position + Vector3(0, 0.8, 0), 60, 6.0, 180.0, 0.8))
	cue(CUTS[0] - 0.3, func():
		_burn.emitting = true
		foe_turn = 2.5)
	for i in CUTS.size():
		cue(CUTS[i] - 0.08, func():
			strike(0.08, false)
			dash(_legs_from(CUTS[i]), ring[i + 1])
			if i > 0:
				leave(_echoes[i % 6], "evo_leap", 0.4, 0.8))
		cue(CUTS[i], func():
			hurt(heart_of(0.3 + 0.1 * (i % 3)) + Vector3(0, 0, foe_front * 0.5), 0.4 + 0.05 * i)
			slash(heart_of(0.35 + 0.08 * i), [-0.6, 2.4, 0.3, -2.2, 1.2][i], [0.5, -0.7, 0.9, -0.3, 0.6][i], Color(1.0, 0.7, 0.35), 2.6, i % 2 == 0)
			foe_burn = 0.06 * (i + 1))
	cue(LAST - 0.6, func():
		foe_looks = false
		foe.act(_move(Move.REEL), 4.0)
		me.act("lb_windup", 0.7))
	cue(LAST - 0.12, func(): strike(0.12))
	cue(LAST - 0.07, func():
		dash(ring[5], THROUGH)
		slow(0.12, 40.0))
	cue(LAST, func():
		flash(0.8)
		jolt(0.8)
		slash(heart_of(0.45), -PI * 0.5, 0.25, Color(1.0, 0.85, 0.6), 4.4)
		bolt(Vector3(-6.0, foe_tall * 0.45, 0.4), Vector3(9.0, foe_tall * 0.45, 0.2), Color(1.0, 0.8, 0.5), 0.22)
		spray(heart_of(0.5), 120, 11.0, 180.0, 1.0)
		dust(Vector3(-4.8, 0.1, 0.9), 16, 3.0))
	cue(LAST + 0.05, func(): _burn.emitting = false)
	cue(LAST + 0.35, func(): slow(1.0, 8.0))
	cue(SHEATH - 0.15, func():
		mood(arena(Vector3(-3.4, 1.8, 2.4), 1.0, 2.6, Vector3(3.0, 1.8, -2.4)))
		_burn.visible = false
		me.act("fin_sheath", 4.4))
	cue(HIT - 0.02, func(): burst())


## Where the leg that ends about `at` began.
func _legs_from(at: float) -> Vector3:
	for l in _legs:
		if l.who == me and l.t0 <= at and l.t1 >= at:
			return l.a
	return me.position


func _tick(dt: float) -> void:
	if t >= SHEATH - 0.15:
		foe_burn = lerpf(0.3, 1.0, pow(ramp(SHEATH, HIT), 1.4))
		foe_shake = 0.05 * ramp(SHEATH, HIT)
	super(dt)
	ground.set_shader_parameter(&"rune", 0.0)
	ground.set_shader_parameter(&"crack", 5.0 * ramp(HIT, HIT + 0.15))
