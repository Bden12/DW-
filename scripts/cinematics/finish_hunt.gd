class_name FinishHunt
extends BossFinish
## Red Hunt: Pyrefang, the fast one. It goes for the boss head on, and splits in three at the blow. Then a ring of fire round something that
## can no longer turn fast enough to see what is hunting it; three wolves off the ground at once; three claw marks. It howls as it dies.

const EYES := 0.0
const GO := 1.1
const BLOW1 := 1.85
const RING := 2.0            # it runs round it
const BLOW2 := 3.0           # behind it, as ever
const POUNCE := 3.95
const RIPS := [4.55, 4.67, 4.8]
const LAND := 5.15
const HOWL := 5.75
const HIT := 6.2
const NAME := 6.45
const END := 9.2

const R := 4.7               # the ring it runs
const LAPS := 1.75

var _pack: Array[Actor] = []
var _trail: GPUParticles3D
var _marks: Array = []


func film_name() -> String:
	return "finish_hunt"


func _arms() -> Array:
	return ["Talons", "Gauntlets", "Twinblades", "Longblade", "Thin Axe", "Honed Axe", "Spear", "Rapier"]


func _script() -> void:
	length = END
	name_at = NAME
	title = "RED HUNT"
	foe_at = Vector3(1.6, 0, 0)
	for side in [1.0, -1.0]:
		var w := echo()
		w.set_meta(&"side", side)
		flames(Vector3(0, 0.8, 0), 0.25, 34, 0.4, Vector3.ZERO, w).local_coords = true
		_pack.append(w)
	_trail = flames(Vector3.ZERO, 0.25, 160, 0.6)
	_trail.lifetime = 0.9
	_build_chunks()
	_build_marks()
	ground.set_shader_parameter(&"rune_color", Color(1.0, 0.4, 0.1))

	walk(me, 0.0, GO, Vector3(-6.4, 0, 0.5), Vector3(-5.6, 0, 0.4), 0.0, Vector3.RIGHT)
	walk(me, GO, BLOW1, Vector3(-5.6, 0, 0.4), Vector3(-2.7, 0, 0.6), 0.0)
	walk(me, POUNCE, RIPS[0], _round(1.0), Vector3(1.6, 0, 0) + Vector3(-0.8, foe_tall * 0.5, 1.0), 1.7, Vector3.ZERO)
	walk(me, RIPS[0], LAND, Vector3(1.6, 0, 0) + Vector3(-0.8, foe_tall * 0.5, 1.0), Vector3(-3.6, 0, 1.7), 0.7, Vector3(-1, 0, 0.2))
	walk(me, LAND, END, Vector3(-3.6, 0, 1.7), Vector3(-4.7, 0, 1.9), 0.0, Vector3(-1, 0, 0.25), "out")

	# 1. Its eyes, low; what it is looking at.
	shot(0.0, 0.62, [[0.0, Vector3(-3.6, 1.45, 1.7), Vector3(-6.1, 1.55, 0.5), 34.0],
		[0.62, Vector3(-3.8, 1.4, 1.5), Vector3(-6.0, 1.5, 0.45), 30.0]], {"hand": 0.008, "focus": 3.6})
	shot(0.62, GO + 0.1, [[0.62, Vector3(-9.4, 0.8, 2.9), Vector3(0.0, 1.9, 0.0), 42.0],
		[GO + 0.1, Vector3(-9.0, 0.7, 2.8), Vector3(0.0, 1.8, 0.0), 45.0]], {"hand": 0.02})
	# 2. Head on, and three of it.
	shot(GO + 0.1, RING + 0.25, [[GO + 0.1, Vector3(-4.6, 0.6, 5.6), Vector3(-3.6, 1.2, 0.0), 44.0],
		[RING + 0.25, Vector3(-2.2, 0.8, 7.6), Vector3(-0.8, 1.6, 0.0), 46.0]], {"hand": 0.035})
	# 3. Round and round: from above, then down among it.
	shot(RING + 0.25, POUNCE - 0.05, [[RING + 0.25, Vector3(-3.6, 6.4, 9.6), Vector3(1.4, 0.9, 0.0), 46.0],
		[POUNCE - 0.05, Vector3(3.0, 2.2, 9.8), Vector3(1.6, 1.7, 0.0), 44.0]], {"hand": 0.03, "roll": [-0.05, 0.05]})
	# 4. Off the ground, all three.
	shot(POUNCE - 0.05, LAND - 0.12, [[POUNCE - 0.05, Vector3(-3.4, 0.45, 7.6), Vector3(0.6, 2.3, 0.0), 48.0],
		[LAND - 0.12, Vector3(-4.4, 0.5, 8.2), Vector3(0.4, 2.2, 0.0), 46.0]], {"hand": 0.012})
	# 5. The skid, the howl, and what is behind it.
	shot(LAND - 0.12, END, [[LAND - 0.12, Vector3(-8.0, 0.4, 3.9), Vector3(-3.2, 1.2, 1.2), 42.0],
		[HOWL, Vector3(-8.4, 0.6, 3.9), Vector3(-3.6, 1.5, 1.2), 41.0],
		[END, Vector3(-9.3, 0.55, 4.0), Vector3(-3.6, 1.75, 1.0), 42.0]], {"hand": 0.012})

	cue(0.0, func():
		mood(arena(Vector3(-2.0, 1.8, 3.0), 1.1, 2.6))
		_embers.emitting = true
		me.act("evo_stalk", 2.4))
	cue(0.62, func():
		mood(arena(Vector3(-3.0, 2.4, 3.4)))
		roar(1.0)
		jolt(0.5))
	cue(GO, func():
		me.model.reset()
		dust(me.position + Vector3(0, 0.1, 0), 14, 3.0, DUST, 1.0, 1.0))
	blow(BLOW1, Move.STRIKE, 1.4, 0.7)
	cue(BLOW1 - 0.12, func():
		for w in _pack:
			w.visible = true
			w.model.reset()
			w.ghost.set_shader_parameter(&"alpha", 0.95)
			(w.get_child(1) as GPUParticles3D).emitting = true
		_trail.emitting = true)
	cue(BLOW1, func():
		flash(0.35)
		spray(Vector3(-2.4, 0.9, 0.5), 70, 8.0, 180.0, 0.8))
	cue(RING + 0.3, func(): foe_turn = 2.2)
	blow(BLOW2, Move.STRIKE2, 1.0, 0.5)
	cue(3.45, func(): hurt(heart_of(0.3) + Vector3(0, 0, 1.0), 0.3))
	cue(POUNCE, func():
		foe_looks = false
		foe.act(_move(Move.REEL), 4.0)
		me.act("evo_leap", 1.3)
		dust(Vector3(me.position.x, 0.1, me.position.z), 18, 4.0)
		for w in _pack:
			w.act("evo_leap", 1.3)
		slow(0.45, 14.0))
	for i in 3:
		cue(RIPS[i] - 0.05, func():
			if i == 0:
				strike(0.05)
				slow(0.25, 30.0))
		cue(RIPS[i], func():
			hurt(heart_of(0.62 - 0.12 * i) + Vector3(-0.4, 0, foe_front * 0.5), 0.6 + 0.15 * i, 0.0, 0.3)
			flash(0.3 + 0.2 * i)
			slash(heart_of(0.62 - 0.12 * i) + Vector3(0, 0, 0.6), -0.5 + 0.2 * i, 0.75, Color(1.0, 0.55, 0.2), 3.2, i != 1)
			_marks[i].visible = true)
	cue(RIPS[2] + 0.12, func():
		slow(1.0, 10.0)
		for w in _pack:
			w.visible = false
		_trail.emitting = false)
	cue(LAND, func():
		me.act("evo_land", 1.0)
		jolt(0.5)
		dust(Vector3(-3.7, 0.1, 1.7), 26, 4.5)
		spray(Vector3(-3.7, 0.1, 1.7), 50, 6.0, 70.0, 0.7))
	cue(HOWL - 0.25, func(): me.act("evo_howl", 1.5))
	cue(HIT - 0.02, func():
		for m in _marks:
			m.visible = false
		burst())
	cue(NAME + 0.75, func():
		me.act("evo_stalk", 5.0)
		for w in _pack:
			w.visible = true
			w.model.reset()
			w.model.trigger("evo_stalk", 5.0))


## Where it is on its ring, `u` 0..1 of the run.
func _round(u: float) -> Vector3:
	var a := PI - 0.25 - LAPS * TAU * u
	return Vector3(1.6 + cos(a) * R, 0, sin(a) * R * 0.86)


func _tick(dt: float) -> void:
	super(dt)
	if t >= BLOW1 and t < POUNCE:
		var u := (t - BLOW1) / (POUNCE - BLOW1)
		var near := ramp(BLOW1, BLOW1 + 0.25)
		var at := Vector3(-2.7, 0, 0.6).lerp(_round(u), near)
		put(me, at, _round(minf(u + 0.02, 1.0)) - _round(u - 0.01), 13.0)
	for i in 2:
		var w := _pack[i]
		var side: float = w.get_meta(&"side")
		var third := (i + 1) / 3.0 / LAPS
		if t < POUNCE:
			var u := clampf((t - BLOW1) / (POUNCE - BLOW1), 0.0, 1.0)
			var at := Vector3(-2.7, 0, 0.6).lerp(_round(u + third), ramp(BLOW1, BLOW1 + 0.35))
			put(w, at, _round(u + third + 0.02) - _round(u + third), 13.0)
		elif t < HIT:
			var u := clampf((t - POUNCE) / (RIPS[i + 1] - POUNCE), 0.0, 1.0)
			var from := _round(1.0 + third)
			put(w, arc(from, heart_of(0.5), 1.5, u), heart_of() - from, 0.0)
		else:
			put(w, Vector3(-3.1 + 0.7 * i, 0, 1.6 + 2.0 * side), Vector3(-1, 0, 0.2), 0.0)
			w.ghost.set_shader_parameter(&"alpha", 0.8 * ramp(NAME + 0.75, NAME + 1.4))
	_trail.position = me.position + Vector3(0, 0.6, 0)
	for i in 3:
		var hot := ramp(RIPS[i], RIPS[i] + 0.05)
		var m: MeshInstance3D = _marks[i]
		var to_eye := (camera.global_position - heart_of()).normalized()     # torn in whichever side you see
		m.transform = Transform3D(camera.global_basis, heart_of(0.78 - 0.2 * i) + to_eye * (foe_front * 0.75 + 0.3))
		(m.material_override as StandardMaterial3D).albedo_color = Color(2.6, 1.0 + 0.8 * ramp(HOWL, HIT), 0.3, hot)
	if t >= RIPS[0]:
		foe_burn = 0.25 * ramp(RIPS[0], RIPS[2]) + 0.75 * pow(ramp(LAND, HIT), 1.6)
		foe_shake = 0.06 * ramp(LAND, HIT)
	ground.set_shader_parameter(&"rune", ramp(NAME, NAME + 0.5))
	ground.set_shader_parameter(&"crack", 5.0 * ramp(HIT, HIT + 0.15))


## Three tears that stay in it, wide in the middle and gone at the ends.
func _build_marks() -> void:
	for i in 3:
		var im := ImmediateMesh.new()
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		var l := 1.7
		for tri in [[Vector3(-l, 0.62, 0), Vector3(0, 0.1, 0), Vector3(0, -0.1, 0)], [Vector3(l, -0.62, 0), Vector3(0, -0.1, 0), Vector3(0, 0.1, 0)]]:
			for v in tri:
				im.surface_set_color(Color.WHITE)
				im.surface_add_vertex(v)
		im.surface_end()
		var m := FinisherFx._unshaded(Color(2.6, 1.0, 0.3, 0.0), true)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		var mi := _mesh(im, m, Vector3.ZERO)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		_marks.append(mi)


## Three claw marks, as when it was born (EvolutionHunt).
func draw_mark(on: Control, at: Vector2, w: float, age: float) -> void:
	for i in 3:
		var k := CreatureModel.ease_by((age - 0.08 - 0.05 * i) / 0.22, "out")
		if k <= 0.0:
			continue
		var a := at + Vector2(-w * 0.62 + 26.0 * i, 26.0 + 8.0 * i)
		var b := a + Vector2(w * 1.2, -11.0) * k
		var mid := a.lerp(b, 0.45)
		var up := Vector2(0, 2.6 - 0.6 * i)
		on.draw_colored_polygon(PackedVector2Array([a, mid - up, b, mid + up]), Color(1.0, 0.55, 0.18, 0.9 - 0.22 * i))
