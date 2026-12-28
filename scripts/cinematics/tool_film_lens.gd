class_name ToolFilmLens
extends ToolFilm
## The Sunlens (step 558): the fallen Solarch's light gathers into a glass in your hand; then what sunlight does. It wakes a dial and the
## door it keeps, burns thornglass, turns corners off mirrors, brings out a hidden star, and blinds what comes at you.

const FALL := 0.35         # the Solarch goes down
const STREAM := 1.5        # its light leaves it
const TAKE := 2.9          # and is yours: the name
const DIAL := 5.6
const AIM := 6.6           # Tool held
const LIT := 7.35          # the dial locks, the door sinks
const GLASS := 9.0
const AIM2 := 9.7
const BURNT := 11.35
const BEND := 12.5         # round two corners
const AIM3 := 13.3
const LIT3 := 14.05
const NIGHT := 15.6        # nothing there, until you look
const AIM4 := 16.4
const SHOWN := 17.05
const LIONS := 18.4
const AIM5 := 19.3
const BLIND := 19.55
const HIT := 21.1          # your weapon's own blow
const POSE := 22.5
const END := 27.6

const EYE := 1.0                   # how high the beam runs
const SUN := Color(1.0, 0.86, 0.45)
const MOON_BEHIND := Vector3(1.0, 0.3, 0.55)
const BEAST := Vector3(0, 0, -4.6)
const BRINK := Vector3(0, 0, -0.2)
const HIDDEN := Vector3(0.6, 1.35, -7.6)

var _beam: LightBeam
var _lamp: OmniLight3D
var _shine: Array = []             # [{from, to, turn: [a, b], range, mirrors, targets}]: while Tool is held
var _k := 0.0
var _end: Variant = null           # where the light rests now
var _done := -1.0
var _solarch: Actor
var _lions: Array[Actor] = []
var _doors := {}


func film_name() -> String:
	return "tool_sunlens"


func _init() -> void:
	tool_id = ToolItem.SUNLENS


func _script() -> void:
	length = END
	tint = LightBeam.SUN
	flash_color = Color(1.0, 0.9, 0.66)
	_beam = LightBeam.make(LightBeam.SUN, 0.05, 0.2)
	add_child(_beam)
	_lamp = OmniLight3D.new()
	_lamp.light_color = LightBeam.SUN
	_lamp.omni_range = 6.0
	_lamp.light_energy = 0.0
	add_child(_lamp)
	cloud_sea(self, Vector3(0, 0, -18))
	_build_hall()
	var dial := _build_dial()
	var glass := _build_glass()
	var bend := _build_bend()
	var hidden := _build_night()
	_build_court()

	card = {"from": TAKE + 0.1, "to": DIAL - 0.1, "over": "NEW TOOL", "name": "SUNLENS", "under": "The last light of the Solarch, in your hand."}
	captions = [
		{"from": DIAL + 0.25, "to": GLASS - 0.05, "act": "tool", "word": "LIGHT", "line": "Rest sunlight on a dial to wake it.", "held": [[AIM, LIT + 0.55]]},
		{"from": GLASS + 0.15, "to": BEND - 0.05, "act": "tool", "word": "BURN", "line": "Thornglass burns away. Keep the light on it.", "held": [[AIM2, BURNT + 0.15]]},
		{"from": BEND + 0.15, "to": NIGHT - 0.05, "act": "tool", "word": "BOUNCE", "line": "Mirrors carry the light round corners.", "held": [[AIM3, LIT3 + 0.7]]},
		{"from": NIGHT + 0.15, "to": LIONS - 0.05, "act": "tool", "word": "REVEAL", "line": "Hidden stars come out for the Starhook.", "held": [[AIM4, SHOWN + 0.4]]},
		{"from": LIONS + 0.15, "to": POSE - 0.1, "act": "tool", "word": "BLIND", "line": "Dazzle your foes, then strike while they reel.", "held": [[AIM5, BLIND + 0.65]]}]
	last_card = {"from": POSE + 0.5, "lines": [["tool", "SUNLENS", "Hold"], ["tool_next", "SWAP TOOLS"]], "under": "Shadow parts for it. Doors open for it."}

	_shine = [{"from": AIM, "to": LIT + 0.55, "range": 6.8, "mirrors": [], "targets": [dial]},
		{"from": AIM2, "to": BURNT + 0.15, "range": 5.6, "mirrors": [], "targets": [glass]},
		{"from": AIM3, "to": LIT3 + 0.7, "range": 15.4, "mirrors": bend[0], "targets": [bend[1]]},
		{"from": AIM4, "to": SHOWN + 0.4, "range": 7.6, "mirrors": [], "targets": [hidden], "turn": [-0.24, -0.079], "swing": 0.24, "up": HIDDEN.y},
		{"from": AIM5, "to": BLIND + 0.65, "range": 6.4, "mirrors": [], "targets": [], "turn": [0.42, -0.42]}]

	go(0.0, 1.1, Vector3(0.5, 0, 1.6), Vector3(0, 0, 0.0))
	go(1.1, DIAL, Vector3(0, 0, 0), BEAST, "stand")
	go(DIAL, DIAL + 0.6, Vector3(0, 0, 2.3), Vector3.ZERO)
	go(DIAL + 0.6, GLASS, Vector3.ZERO, Vector3.FORWARD, "stand")
	go(GLASS, GLASS + 0.45, Vector3(0, 0, 1.6), Vector3.ZERO)
	go(GLASS + 0.45, BURNT + 0.6, Vector3.ZERO, Vector3.FORWARD, "stand")
	go(BURNT + 0.6, BEND, Vector3.ZERO, Vector3(0, 0, -2.6))
	go(BEND, NIGHT, Vector3.ZERO, Vector3.FORWARD, "stand")
	go(NIGHT, LIONS, BRINK, BRINK + Vector3.FORWARD, "stand")
	go(LIONS, HIT - 0.75, Vector3.ZERO, Vector3.FORWARD, "stand")
	var close := Vector3(-0.75, 0, -1.8 if not shoots() else 0.0)
	go(HIT - 0.75, HIT - 0.3, Vector3.ZERO, close)
	go(HIT - 0.3, POSE, close, Vector3(-1.1, 0, -4.4), "stand")
	go(POSE, END + 1.0, BRINK, BRINK + Vector3(0.2, 0, -1.0), "stand")
	_shots_of(tall / 1.75)
	_happenings(dial, bend[1])


func _shots_of(h: float) -> void:
	# 1. It has lost.
	shot(0.0, STREAM, [[0.0, Vector3(2.6, 1.6 * h, 4.9), Vector3(0.0, 1.5, -3.6), 44.0],
		[STREAM, Vector3(2.0, 1.4 * h, 4.0), Vector3(0.0, 1.2, -3.8), 44.0]], {"hand": 0.02})
	# 2. Its light comes to you.
	shot(STREAM, TAKE, [[STREAM, Vector3(5.0, 1.3, -1.6), Vector3(0.0, 1.35, -2.4), 48.0],
		[TAKE, Vector3(4.2, 1.2, -0.6), Vector3(0.0, 1.6 * h, -1.2), 46.0]], {"hand": 0.012})
	# 3. Yours.
	shot(TAKE, DIAL, [[TAKE, Vector3(-2.1, 0.7, -2.2) * h, Vector3(0.0, 1.85 * h, 0), 48.0],
		[DIAL, Vector3(-2.9, 0.55, -3.4) * h, Vector3(0.0, 1.6 * h, 0), 48.0]], {"hand": 0.012, "ease": "out"})
	# 4. A dial, and the door it keeps.
	shot(DIAL, LIT - 0.1, [[DIAL, Vector3(2.4 * h, 2.9 * h, 5.0), Vector3(0.3, 1.1, -5.0), 44.0],
		[LIT - 0.1, Vector3(2.1 * h, 2.5 * h, 4.0), Vector3(0.3, 1.1, -5.4), 42.0]], {"hand": 0.012})
	shot(LIT - 0.1, GLASS, [[LIT - 0.1, Vector3(-2.5, 1.7, -4.3), Vector3(0.1, 1.15, -8.0), 44.0],
		[GLASS, Vector3(-2.0, 1.6, -4.9), Vector3(0.2, 1.4, -8.6), 44.0]], {"hand": 0.012})
	# 5. Thornglass: past your shoulder, then from the side as it goes.
	shot(GLASS, AIM2 + 0.75, [[GLASS, Vector3(2.4 * h, 2.2 * h, 4.1), Vector3(0.3, 1.2, -4.0), 44.0],
		[AIM2 + 0.75, Vector3(2.2 * h, 2.0 * h, 3.4), Vector3(0.3, 1.2, -4.4), 42.0]], {"hand": 0.012})
	shot(AIM2 + 0.75, BEND, [[AIM2 + 0.75, Vector3(-3.0, 1.3, -1.4), Vector3(0.1, 1.4, -4.8), 46.0],
		[BEND, Vector3(-2.7, 1.2, -0.7), Vector3(0.1, 1.3, -4.6), 46.0]], {"hand": 0.015})
	# 6. The corner, from above, as the game shows it.
	shot(BEND, NIGHT, [[BEND, Vector3(0.6, 9.6, 7.0), Vector3(2.0, 0.3, -3.5), 48.0],
		[NIGHT, Vector3(1.6, 9.0, 6.0), Vector3(2.3, 0.3, -3.8), 48.0]], {"hand": 0.01})
	# 7. A star that was not there.
	shot(NIGHT, LIONS, [[NIGHT, Vector3(-3.1, 2.3 * h, 3.9), Vector3(0.0, 1.2, -4.4), 46.0],
		[LIONS, Vector3(-2.9, 2.0 * h, 3.1), Vector3(0.1, 1.2, -4.8), 44.0]], {"hand": 0.012})
	# 8. Two of them.
	shot(LIONS, BLIND + 0.35, [[LIONS, Vector3(2.4, 2.1 * h, 4.4), Vector3(-0.2, 1.0, -4.4), 46.0],
		[BLIND + 0.35, Vector3(2.0, 1.8 * h, 3.6), Vector3(-0.1, 1.0, -4.0), 46.0]], {"hand": 0.02})
	shot(BLIND + 0.35, HIT - 0.4, [[BLIND + 0.35, Vector3(-5.0, 1.6, 0.4), Vector3(0.0, 1.1, -2.7), 50.0],
		[HIT - 0.4, Vector3(-4.7, 1.4, 0.7), Vector3(-0.1, 1.0, -2.8), 50.0]], {"hand": 0.015})
	shot(HIT - 0.4, POSE, [[HIT - 0.4, Vector3(4.4, 1.2, 0.4) * h, Vector3(-0.7, 1.1 * h, -2.8), 48.0],
		[POSE, Vector3(4.8, 1.3, -0.8) * h, Vector3(-0.8, 1.0 * h, -2.9), 46.0]], {"hand": 0.02})
	# 9. Where to next?
	shot(POSE, END, [[POSE, BRINK + Vector3(-1.9, 0.7, -2.9) * h, BRINK + Vector3(0.35, 1.7, 0) * h, 46.0],
		[END, BRINK + Vector3(-2.9, 0.6, -3.5) * h, BRINK + Vector3(0.35, 1.45, 0) * h, 46.0]], {"hand": 0.01})


## The sanctum under the moon: silver from above, gold from its own lamps.
static func _sanctum(from := Vector3(-4, 8, 3), bright := 0.95) -> Dictionary:
	var m := night(from, Vector3(3, 5, -6), bright, 0.9)
	m.fog = [Color(0.13, 0.12, 0.17), 0.012]
	m.air = [Color(0.5, 0.47, 0.55), 0.5]
	return m


func _happenings(dial: SunDial, far_dial: SunDial) -> void:
	cue(0.0, func():
		go_to("hall", _sanctum())
		_solarch.act("so_roar", 0.8))
	cue(FALL + 0.35, func(): _solarch.act("so_pant", 8.0))
	cue(FALL + 0.75, func():
		jolt(0.7)
		dust(BEAST + Vector3(0, 0.1, 1.2), 34, 5.0, Color(0.4, 0.37, 0.32), 1.9, 1.6))
	cue(STREAM - 0.1, _stream)
	cue(TAKE - 0.75, func(): raise_it(DIAL - TAKE + 0.75))
	cue(TAKE, func():
		in_hand = true
		_solarch.visible = false       # all of it went into the glass
		sky.set_shader_parameter(&"moon_dir", MOON_BEHIND)
		flash(0.8)
		jolt(0.25)
		glint(hand() + Vector3(-0.8, 0.5, -1.0), SUN, 5.0, 10.0, 1.6)
		spark(hand() + Vector3(0, 0.3, 0), 34, 3.4))

	cue(DIAL, func():
		in_hand = false
		aloft = 0.0
		me.model.reset()
		go_to("dial", _sanctum()))
	cue(LIT + 0.1, func(): _sink("dial"))
	cue(LIT, func():
		spark(dial.global_position + Vector3(0, 1.1, 0), 18, 2.6))
	cue(GLASS, func():
		me.model.reset()
		go_to("glass", _sanctum(Vector3(5, 8, 3))))
	cue(BURNT, func():
		jolt(0.55)
		flash(0.35)
		spark(Vector3(0, 1.5, -5.8), 46, 6.0)
		glint(Vector3(0, 1.5, -5.2), SUN, 7.0, 10.0, 0.6))
	cue(BEND, func():
		me.model.reset()
		go_to("bend", _sanctum(Vector3(-3, 9, 4), 1.1)))
	cue(LIT3 + 0.1, func(): _sink("bend"))
	cue(LIT3, func(): spark(far_dial.global_position + Vector3(0, 1.1, 0), 22, 2.8))
	cue(NIGHT, func():
		me.model.reset()
		go_to("night", night(Vector3(-5, 6, 4), Vector3(4, 4, -7), 1.2, 1.7, {"moon_dir": Vector3(-1.0, 0.4, -0.8)})))
	cue(SHOWN, func():
		glint(HIDDEN, HookFx.COL, 6.0, 9.0, 0.8)
		spark(HIDDEN, 30, 3.5))
	cue(LIONS, func():
		me.model.reset()
		go_to("court", _sanctum(Vector3(-5, 7, 4), 1.1))
		for l in _lions:
			l.visible = true)
	for at in [AIM, AIM2, AIM3, AIM4, AIM5]:
		cue(at - 0.14, func():
			in_hand = true
			me.act("tool_aim", 2.6))
	for i in 2:
		cue(BLIND + 0.22 * i, _dazzle.bind(i))
	cue(BLIND + 0.66, func(): in_hand = false)
	cue(HIT - 0.42, func(): strike(0.42))
	cue(HIT, func():
		var at := _lions[1].position + Vector3(0, 1.0, 0.8)
		if shoots():
			bolt(me.position + Vector3(0.2, tall * 0.62, -0.6), at, SUN, 0.1)
		else:
			slash(me.position + Vector3(0, tall * 0.58, 0), 0.0, -0.35, SUN, 1.9)
		jolt(0.65)
		flash(0.4)
		slow(0.12, 40.0)
		glint(at, SUN, 8.0, 9.0, 0.5)
		spark(at, 40, 7.0)
		_lions[1].act("hit", 0.7))
	cue(HIT + 0.22, func(): slow(1.0, 9.0))
	cue(HIT + 0.3, func(): _lions[1].act("die", 1.0))
	cue(POSE, func():
		slow(1.0, 60.0)
		in_hand = true
		for l in _lions:
			l.visible = false
		me.model.reset()
		go_to("night", night(Vector3(-6, 5, -4), Vector3(5, 3, 5), 1.35, 2.0, {"moon_dir": MOON_BEHIND})))
	cue(POSE + 0.35, func(): raise_it(9.0))
	cue(POSE + 0.75, func(): glint(hand() + Vector3(-0.8, 0.4, -1.0), SUN, 3.5, 9.0, 1.4))


func _tick(dt: float) -> void:
	_follow()
	_carry()
	_lead_lions()
	_light(dt)


# --- The light -----------------------------------------------------------------------------------------

## The beam while Tool is held: SunLens' own path, from the glass, doing its own work on what it rests on.
func _light(dt: float) -> void:
	var now := {}
	for s in _shine:
		if t >= s.from and t < s.to:
			now = s
	_k = move_toward(_k, 0.0 if now.is_empty() else 1.0, dt * LensFx.EASE)
	if now.is_empty():
		_end = null
		_done = -1.0
		if _k <= 0.0:
			_beam.clear()
			_lamp.light_energy = 0.0
		else:
			_beam.strength = _k
			_lamp.light_energy = 1.3 * _k
		return
	var way: Array = now.get("turn", [0.0, 0.0])
	var yaw := lerpf(way[0], way[1], smoothstep(0.0, 1.0, (t - now.from) / float(now.get("swing", 0.65))))
	var dir := Vector3(-sin(yaw), 0, -cos(yaw))
	_face = dir
	me.rotation.y = yaw
	var res := SunLens.trace(null, Vector3(me.position.x, float(now.get("up", EYE)), me.position.z), dir, now.mirrors, now.targets, [], now.range)
	for h in res.hits:
		h.sun_hit(dt)
	var pts: PackedVector3Array = res.points
	pts[0] = prop.global_position
	_beam.strength = _k
	_beam.set_path(pts, 0.5 + 0.5 * sin(t * 9.0))
	_end = pts[pts.size() - 1]
	_done = SunLens.progress_of(res.hits)
	_lamp.position = _end + (pts[pts.size() - 2] - _end).normalized() * 0.5 + Vector3(0, 0.3, 0)
	_lamp.light_energy = 1.3 * _k


func draw_marks(on: Control) -> void:
	super(on)
	if _end == null or _k < 0.5:
		return
	var at: Variant = on_glass(on, _end)
	if at != null:
		AimReticle.sun_mark(on, at, _done >= 0.0, _done)


## Its light leaves the Solarch in beads and runs into your hand.
func _stream() -> void:
	glint(BEAST + Vector3(0, 1.4, 0.6), SUN, 6.0, 12.0, 1.6)
	var ball := SphereMesh.new()
	ball.radius = 0.07
	ball.height = 0.14
	var mat := EnvMaterials.flat(SUN, SUN, 3.0, 0.3)
	for i in 46:
		var from := BEAST + Vector3(_rng.randf_range(-1.1, 1.1), _rng.randf_range(0.5, 1.9), _rng.randf_range(-0.8, 1.4))
		var bend := Vector3(_rng.randf_range(-1.6, 1.6), _rng.randf_range(0.4, 2.0), 0.0)
		var wait := 0.75 * i / 46.0
		var b := _mesh(ball, mat, from)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.scale = Vector3.ZERO
		var big := _rng.randf_range(0.5, 1.5)
		over(TAKE - STREAM + 0.1, func(u: float):
			var k := clampf((u - wait) / (1.0 - 0.75), 0.0, 1.0)
			k = k * k * (3.0 - 2.0 * k)
			var goal := hand() + Vector3(0, 0.3, 0)
			b.position = from.lerp(goal, k) + bend * sin(k * PI)
			b.scale = Vector3.ONE * big * smoothstep(0.0, 0.15, u - wait + 0.15) * (1.0 - 0.5 * k)
			if u >= 1.0:
				b.queue_free())


# --- The lions -----------------------------------------------------------------------------------------

## They come at a run until the light has them.
func _lead_lions() -> void:
	if t < LIONS or t >= POSE:
		return
	for i in 2:
		var side := 1.25 if i == 0 else -1.25
		var stop := BLIND + 0.22 * i
		var u := (minf(t, stop) - LIONS) / (stop - LIONS)
		put(_lions[i], Vector3(side * 1.9, 0, -11.5).lerp(Vector3(side, 0, -4.4), u), Vector3(-side * 0.25, 0, 1), 6.2 if t < stop else 0.0)


func _dazzle(i: int) -> void:
	var l := _lions[i]
	l.act("hit", 0.6)
	glint(l.position + Vector3(0, 1.4, 1.2), SUN, 6.0, 7.0, 0.5)
	spark(l.position + Vector3(0, 1.3, 0.9), 20, 3.5)
	var fx := StatusFx.make(Enums.Status.BLIND, 1.15, 0.45)
	if fx != null:
		l.add_child(fx)
	cue_after(0.62, func(): l.act("dl_ready", 0.9))


func cue_after(secs: float, what: Callable) -> void:
	over(secs, func(u: float):
		if u >= 1.0:
			what.call())


# --- The places ----------------------------------------------------------------------------------------

func _lamp_at(n: Node3D, at: Vector3, energy := 2.4, reach := 8.0, color := Color(1.0, 0.76, 0.42)) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.position = at
	n.add_child(l)


## The Dawn Sanctum, open to the sky: a floor `wide` across from z `z0` back to `z1`, a wall each side, pillars before them, a lamp between.
func _sanctum_room(id: String, wide: float, z0: float, z1: float, pillars := []) -> Node3D:
	var n := place(id)
	var d: Dictionary = DawnSanctum.DRESSING
	var long := z0 - z1
	var mid := (z0 + z1) * 0.5
	var slab := BoxMesh.new()
	slab.size = Vector3(wide, 0.4, long)
	_mesh(slab, EnvMaterials.flagstone(d.room_floor, d.moss, 0.25), Vector3(0, -0.2, mid), n)
	var wall := EnvMaterials.stone_wall(d.wall, d.moss, d.vein, 4.4)
	for side in [-1.0, 1.0]:
		var b := BoxMesh.new()
		b.size = Vector3(0.8, 4.4, long)
		_mesh(b, wall, Vector3(side * (wide * 0.5 + 0.4), 2.2, mid), n)
	var spots := []
	for z in pillars:
		for side in [-1.0, 1.0]:
			spots.append(Transform3D(Basis().scaled(Vector3(0.85, 1.9, 0.85)), Vector3(side * (wide * 0.5 - 0.7), 0, z)))
			_lamp_at(n, Vector3(side * (wide * 0.5 - 0.9), 2.4, z + 1.5), 1.5, 6.0)
	many(n, SpireKit.mesh(&"pillar", d), null, spots)
	return n


## The wall across the end of a room, with a doorway `gap` wide in it at `x`, and (optionally) the slab that shuts it.
func _end_wall(n: Node3D, id: String, wide: float, z: float, x := 0.0, gap := 2.6, door := true) -> void:
	var d: Dictionary = DawnSanctum.DRESSING
	var wall := EnvMaterials.stone_wall(d.wall, d.moss, d.vein, 4.4)
	var left := x - gap * 0.5 + wide * 0.5
	var right := wide * 0.5 - x - gap * 0.5
	for part in [[left, -wide * 0.5 + left * 0.5, 4.4, 2.2], [right, wide * 0.5 - right * 0.5, 4.4, 2.2], [gap, x, 1.3, 3.75]]:
		if part[0] <= 0.05:
			continue
		var b := BoxMesh.new()
		b.size = Vector3(part[0], part[2], 0.8)
		_mesh(b, wall, Vector3(part[1], part[3], z), n)
	if not door:
		return
	var slab := BoxMesh.new()
	slab.size = Vector3(gap, 3.1, 0.4)
	var leaf := _mesh(slab, EnvMaterials.flat(Color(0.42, 0.4, 0.4), Color.BLACK, 0.0, 0.7), Vector3(x, 1.55, z), n)
	var sun := TorusMesh.new()
	sun.inner_radius = 0.5
	sun.outer_radius = 0.6
	var gilt := EnvMaterials.flat(ToolProp.GILT, ToolProp.GILT, 0.5, 0.35)
	_mesh(sun, gilt, Vector3(0, 0.1, 0.2), leaf).rotation.x = PI * 0.5
	for i in 8:
		var ray := BoxMesh.new()
		ray.size = Vector3(0.07, 0.3, 0.06)
		var r := _mesh(ray, gilt, Vector3(sin(TAU * i / 8.0) * 0.82, 0.1 + cos(TAU * i / 8.0) * 0.82, 0.21), leaf)
		r.rotation.z = -TAU * i / 8.0
	_lamp_at(n, Vector3(x, 1.8, z - 2.6), 5.0, 8.0, SUN)
	_doors[id] = leaf


func _sink(id: String) -> void:
	var leaf: Node3D = _doors[id]
	over(1.0, func(u: float):
		leaf.position.y = lerpf(1.55, -1.7, u * u * (3.0 - 2.0 * u)))
	jolt(0.25)


func _build_hall() -> void:
	var n := _sanctum_room("hall", 15.0, 9.0, -12.0, [5.0, 0.0, -5.0, -10.0])
	_end_wall(n, "hall", 15.0, -12.0, 0.0, 3.4, false)
	_lamp_at(n, Vector3(0, 2.5, -9.0), 2.6, 9.0, SUN)
	_solarch = beast("Solarch", Solarch.MODEL_SCALE)
	put(_solarch, BEAST, Vector3.BACK)
	remove_child(_solarch)
	n.add_child(_solarch)


func _build_dial() -> SunDial:
	var n := _sanctum_room("dial", 8.0, 7.0, -15.0, [1.5, -3.5])
	_end_wall(n, "dial", 8.0, -9.4)
	return _dial(n, Vector3(0, 0, -6.8))


func _dial(n: Node3D, at: Vector3) -> SunDial:
	var d := SunDial.new()
	d.plate_radius = 0.85
	d.position = at
	n.add_child(d)
	return d


func _build_glass() -> Thornglass:
	var n := _sanctum_room("glass", 8.0, 7.0, -16.0, [1.5, -11.0])
	_end_wall(n, "glass", 8.0, -6.2, 0.0, 3.0, false)
	_lamp_at(n, Vector3(0, 2.0, -9.5), 4.0, 8.0, SUN)
	var g := Thornglass.new()
	g.size = Vector3(3.0, 3.1, 0.5)
	g.position = Vector3(0, 0, -6.1)
	n.add_child(g)
	hush_labels(g)
	return g


func _build_bend() -> Array:
	var n := _sanctum_room("bend", 15.0, 7.0, -13.0, [])
	_end_wall(n, "bend", 15.0, -12.2, 5.0)
	for at in [Vector3(-6.4, 0, -10.5), Vector3(-6.4, 0, 0.5), Vector3(6.6, 0, 0.5)]:
		many(n, SpireKit.mesh(&"pillar", DawnSanctum.DRESSING), null, [Transform3D(Basis().scaled(Vector3(0.85, 1.9, 0.85)), at)])
		_lamp_at(n, at + Vector3(-signf(at.x) * 0.9, 2.2, 0.8), 1.6, 6.0)
	# What stands between you and it.
	var d: Dictionary = DawnSanctum.DRESSING
	var b := BoxMesh.new()
	b.size = Vector3(0.7, 2.6, 5.4)
	_mesh(b, EnvMaterials.stone_wall(d.wall, d.moss, d.vein, 2.6), Vector3(2.4, 1.3, -1.6), n)
	var mirrors := []
	for m in [[Vector3(0, 0, -6), deg_to_rad(-135.0)], [Vector3(5, 0, -6), deg_to_rad(45.0)]]:
		var g := SunMirror.new()
		g.position = m[0]
		g.rotation.y = m[1]
		n.add_child(g)
		mirrors.append(g)
	return [mirrors, _dial(n, Vector3(5, 0, -10.0))]


func _build_night() -> StarAnchor:
	var n := place("night")
	isle(n, Vector3(0, 0, 3.4), 1.25, [[-3.0, 1.6, 0.75], [3.6, 3.0, 0.6]])
	isle(n, Vector3(1.5, -0.6, -15.5), 1.3, [[-2.6, -1.6, 0.9], [2.8, -1.2, 0.8]])
	isle(n, Vector3(-11, -2.0, -19), 0.9, [[0.8, -0.6, 0.7]])
	return star(n, HIDDEN, true)


func _build_court() -> void:
	var n := _sanctum_room("court", 13.0, 8.0, -17.0, [3.5, -2.5, -8.5, -14.0])
	_end_wall(n, "court", 13.0, -17.0, 0.0, 3.4, false)
	_lamp_at(n, Vector3(0, 2.4, -13.0), 3.0, 9.0, SUN)
	for i in 2:
		var l := beast("Dawn Lion", 1.5)
		l.visible = false
		_lions.append(l)
