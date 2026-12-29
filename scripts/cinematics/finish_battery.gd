class_name FinishBattery
extends BossFinish
## Full Battery: Flarelock, the one who chose the ground. Three shots as it comes; over its back as it strikes, two more on the way; four
## shells straight up out of the chimneys. Then it turns away and lowers the gun, because the sum is already done.

const SHOTS := [0.95, 1.3, 1.65]
const VAULT := 2.15
const BLOW1 := 2.35
const AIR := [2.6, 2.85]     # fired from above
const DOWN := 3.25
const LIT := 3.6
const FIRES := [3.95, 4.07, 4.19, 4.31]
const TURN := 4.7
const FALLS := [5.75, 5.87, 5.99]
const HIT := 6.12            # the fourth
const NAME := 6.35
const END := 9.1

const TOPS := EvolutionBattery.TOPS
const SMOKE := Color(0.12, 0.11, 0.115)

var _shells: Array = []            # {node, trail, from}
var _chimneys: Array[GPUParticles3D] = []


func film_name() -> String:
	return "finish_battery"


func _arms() -> Array:
	return SliceContent.GUNNER_ARMS


func _script() -> void:
	length = END
	name_at = NAME
	title = "FULL BATTERY"
	foe_at = Vector3(3.6, 0, 0)
	_build_chunks()
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(3.2, 1.7, 0.6)
	for i in 4:
		var ball := SphereMesh.new()
		ball.radius = 0.24
		ball.height = 0.48
		var n := _mesh(ball, hot, Vector3(0, -9, 0))
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		_shells.append({"node": n, "trail": flames(Vector3.ZERO, 0.1, 70, 0.6, Vector3.ZERO, n), "from": Vector3.ZERO})
		_chimneys.append(flames(TOPS[i], 0.04, 26, 0.2, Vector3.ZERO, me.model.hips))

	var spot := Vector3(-3.6, 0, 0.3)
	var beyond := Vector3(7.6, 0, 1.4)
	var away := beyond + Vector3(1.9, 0, 0.3)
	walk(me, 0.0, SHOTS[0], spot, spot, 0.0, Vector3.RIGHT)
	for i in 3:                      # a step back with each shot: the kick, no more
		walk(me, SHOTS[i], SHOTS[i] + 0.18, spot - Vector3(0.22 * i, 0, 0), spot - Vector3(0.22 * (i + 1), 0, 0), 0.0, Vector3.RIGHT, "out")
	walk(me, VAULT, DOWN, spot - Vector3(0.66, 0, 0), beyond, foe_tall + 0.4, Vector3.RIGHT)
	walk(me, DOWN, LIT - 0.1, beyond, beyond + Vector3(0.7, 0, 0), 0.0, Vector3.LEFT, "out")
	walk(me, LIT - 0.1, TURN, beyond + Vector3(0.7, 0, 0), beyond + Vector3(0.7, 0, 0), 0.0, Vector3.LEFT)
	walk(me, TURN, TURN + 0.9, beyond + Vector3(0.7, 0, 0), away)
	walk(me, TURN + 0.9, END, away, away, 0.0, Vector3(1, 0, -0.35))

	# 1. Down the barrel, and up at what is coming.
	shot(0.0, SHOTS[0] - 0.1, [[0.0, Vector3(-5.0, 1.5, 1.35), Vector3(1.5, 1.9, 0.0), 40.0],
		[SHOTS[0] - 0.1, Vector3(-4.9, 1.45, 1.2), Vector3(1.5, 1.8, 0.0), 36.0]], {"hand": 0.008})
	# 2. Three shots. It keeps coming.
	shot(SHOTS[0] - 0.1, VAULT - 0.05, [[SHOTS[0] - 0.1, Vector3(-3.4, 0.7, 7.4), Vector3(-0.8, 1.6, 0.0), 44.0],
		[VAULT - 0.05, Vector3(-3.0, 0.6, 7.0), Vector3(-1.0, 1.7, 0.0), 44.0]], {"hand": 0.02})
	# 3. Over.
	shot(VAULT - 0.05, DOWN - 0.05, [[VAULT - 0.05, Vector3(-0.8, 0.6, 12.4), Vector3(0.4, 3.1, 0.0), 50.0],
		[DOWN - 0.05, Vector3(4.6, 0.7, 12.6), Vector3(3.6, 3.2, 0.0), 50.0]], {"hand": 0.012, "roll": [-0.05, 0.05]})
	# 4. The chimneys.
	shot(DOWN - 0.05, TURN, [[DOWN - 0.05, Vector3(10.9, 0.8, 3.6), Vector3(7.8, 1.3, 1.0), 42.0],
		[LIT, Vector3(10.5, 1.0, 3.2), Vector3(8.1, 1.5, 1.2), 40.0],
		[TURN, Vector3(10.7, 0.45, 3.5), Vector3(7.6, 2.8, 0.9), 50.0]], {"hand": 0.015})
	# 5. It walks. Over its shoulder, four stars are falling.
	shot(TURN, END, [[TURN, Vector3(14.2, 0.8, -0.5), Vector3(8.0, 1.9, 1.0), 44.0],
		[HIT, Vector3(13.7, 0.7, -0.3), Vector3(8.0, 2.0, 1.0), 43.0],
		[END, Vector3(14.0, 0.6, 0.2), Vector3(8.4, 1.7, 1.2), 41.0]], {"hand": 0.01})

	cue(0.0, func():
		mood(arena(Vector3(-2.6, 2.6, 3.6)))
		_embers.emitting = true
		me.act("evo_aim", 6.0)
		roar(1.0))
	cue(0.25, func(): jolt(0.4))
	for i in 3:
		cue(SHOTS[i], func(): _fire(0.5))
	blow(BLOW1, Move.STRIKE2, 2.2, 0.85)
	cue(VAULT - 0.12, func(): me.act("windup", 0.25))
	cue(VAULT, func():
		me.act("evo_leap", 2.2)
		dust(me.position, 20, 4.0)
		foe_turn = 1.2)
	cue(BLOW1 + 0.05, func(): slow(0.5, 18.0))
	for i in 2:
		cue(AIR[i], func(): _fire(0.55))
	cue(DOWN - 0.1, func(): slow(1.0, 14.0))
	cue(DOWN, func():
		me.act("tool_land", 0.6)
		jolt(0.35)
		dust(beyond, 20, 4.0))
	cue(LIT - 0.1, func(): me.act("evo_captain", 2.0))
	cue(LIT, func():
		foe_turn = 0.9
		for c in _chimneys:
			c.emitting = true)
	for i in 4:
		cue(FIRES[i], func():
			var s: Dictionary = _shells[i]
			s.from = me.model.hips.global_transform * (TOPS[i] as Vector3)
			s.node.visible = true
			s.trail.emitting = true
			spray(s.from, 40, 8.0, 25.0, 0.6)
			dust(s.from, 8, 1.6, SMOKE, 0.8, 1.4)
			flash(0.2)
			jolt(0.4))
	cue(TURN, func():
		mood(arena(Vector3(3.6, 2.0, 2.6), 1.1, 2.6, Vector3(-3.0, 2.0, -2.4)))
		me.model.reset()
		foe_turn = 3.0
		roar(1.0)
		for c in _chimneys:
			c.emitting = false)
	cue(TURN + 0.9, func(): me.act("evo_captain", 5.0))
	for i in 3:
		cue(FALLS[i], func():
			_shells[i].node.visible = false
			_shells[i].trail.emitting = false
			hurt(heart_of(0.7) + Vector3(0.6, 0, [0.9, -0.9, 0.3][i]), 0.7, 0.0, 0.3)
			flash(0.35)
			foe_burn = 0.25 * (i + 1)
			dust(heart_of(0.5), 16, 4.0, SMOKE, 1.6, 1.6))
	cue(HIT - 0.02, func():
		_shells[3].node.visible = false
		_shells[3].trail.emitting = false
		burst())
	cue(NAME + 0.5, func():
		for i in 2:
			dust(me.model.hips.global_transform * (TOPS[i] as Vector3), 8, 0.6, SMOKE, 0.7, 2.2))


## A shot at the boss from the gun's mouth.
func _fire(k: float) -> void:
	var held := me.get_meta(&"weapon") as Node3D
	var from := held.global_transform * Vector3(0, 0.05, -0.75)
	var to := heart_of(0.5)
	me.act("evo_fire", 1.2)
	bolt(from, to, Color(1.0, 0.7, 0.3), 0.16)
	FinisherFx.flash(self, from, EMBER, 1.1, 0.16)
	spray(from, 26, 8.0, 25.0, 0.4, (to - from).normalized())
	hurt(to + Vector3(-foe_front * 0.4, 0, foe_front * 0.4), k, 0.0, 0.3)
	foe_burn = minf(foe_burn + 0.04, 0.2)


func _tick(dt: float) -> void:
	super(dt)
	for i in 4:
		var s: Dictionary = _shells[i]
		var n: MeshInstance3D = s.node
		if not n.visible:
			continue
		var land: float = FALLS[i] if i < 3 else HIT
		if t < land - 0.55:
			n.position = (s.from as Vector3) + Vector3(-1.0, 26.0, 0) * (t - FIRES[i])
		else:
			var u := clampf((t - land + 0.55) / 0.55, 0.0, 1.0)
			n.position = (heart_of(0.7) + Vector3(-3.0 + 2.0 * i, 13.0, -2.0)).lerp(heart_of(0.6), u * u)
	ground.set_shader_parameter(&"crack", 6.0 * ramp(HIT, HIT + 0.15))


## A fuse with four notches (EvolutionBattery).
func draw_mark(on: Control, at: Vector2, w: float, age: float) -> void:
	var k := CreatureModel.ease_by((age - 0.05) / 0.55, "io")
	if k <= 0.0:
		return
	var a := at + Vector2(-w * 0.62, 26.0)
	on.draw_line(a, a + Vector2(w * 1.24 * k, 0.0), Color(1.0, 0.6, 0.2, 0.9), 3.0)
	for i in 4:
		var share := (i + 0.5) / 4.0
		if k >= share:
			var big := 7.0 + 5.0 * (1.0 - smoothstep(0.0, 0.5, k - share))
			var p := a + Vector2(w * 1.24 * share, 0.0)
			on.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -big), p + Vector2(5, 0), p + Vector2(0, big), p + Vector2(-5, 0)]), Color(1.0, 0.8, 0.45, 0.95))
