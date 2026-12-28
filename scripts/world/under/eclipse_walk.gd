class_name EclipseWalk
extends Node3D
## The Eclipse Walk (step 445, docs/PLAN-knellborn.md): seventy metres under a star that burns whatever its light falls on. Small moons cross it, and you
## walk in their shade: round, blue-rimmed, always leaving from the shaded ground you stand on. Three stretches between rests: shades that drift straight
## on; shades that weave; and shades that stand still and answer one another, each showing where the next will be before it goes. Out of the shade you
## have GRACE s, then it burns: a share of max HP every TICK s, and Burn. The chime at the far end puts the star out for good.
## Local space: u runs along +x from the west door (-LENGTH/2); z 0 is the middle of the walk (10 m across). One clock, so it is learnt by watching.

signal hurt(player: PlayerController, amount: float)

const LENGTH := 70.0
const WIDTH := 10.0
const RESTS := [Vector2(-1.0, 6.0), Vector2(24.0, 29.0), Vector2(47.0, 52.0), Vector2(66.0, 71.0)]
## kind "drift": every `every` s a shade leaves `from` at `speed` m/s along u, weaving `sway` m either way once in `wave` m. "step": the shades at `at`
## show one after another, `every` s apart, `stay` s each.
const STRETCHES := [
	{"kind": "drift", "from": 3.6, "to": 26.4, "speed": 3.4, "every": 4.4, "sway": 0.0, "wave": 12.0, "r": 2.6},
	{"kind": "drift", "from": 26.6, "to": 49.4, "speed": 3.0, "every": 4.6, "sway": 2.1, "wave": 13.0, "r": 2.4},
	{"kind": "step", "at": [Vector2(53.2, -1.4), Vector2(56.8, 1.6), Vector2(60.4, -1.6), Vector2(64.2, 1.0)], "every": 1.35, "stay": 2.3, "r": 2.3},
]
const FADE := 0.35                               # s a shade takes to come and to go
const GOING := 0.6                               # s its rim dashes before it goes
const GRACE := 0.45
const TICK := 0.45

var mode: Enums.Mode = Enums.Mode.NORMAL
var stopped := false
var clock := 0.0
var burns := 0
var _bare := {}                                  # player id -> seconds in the light
var _mat: ShaderMaterial
var _moons: Array[Node3D] = []


static func at_u(u: float, z := 0.0) -> Vector3:
	return Vector3(u - LENGTH * 0.5, 0, z)


static func u_of(p: Vector3) -> float:
	return p.x + LENGTH * 0.5


## Every shade at time `t`: [u, z, radius, how much of it is there, going].
static func shades(t: float) -> Array:
	var out := []
	for s in STRETCHES:
		if s.kind == "drift":
			var length: float = (s.to - s.from) / s.speed
			for k in ceili(length / s.every):
				var age: float = fposmod(t, s.every) + k * s.every
				if age >= length:
					continue
				out.append([s.from + age * s.speed, weave(s, age), s.r, clampf(minf(age, length - age) / FADE, 0.0, 1.0), false])
		else:
			var period: float = s.every * s.at.size() + s.every
			for k in s.at.size():
				var age := fposmod(t - k * s.every, period)
				if age < s.stay:
					out.append([s.at[k].x, s.at[k].y, s.r, clampf(minf(age, s.stay - age) / FADE, 0.0, 1.0), age > s.stay - GOING])
	return out


static func weave(s: Dictionary, age: float) -> float:
	return s.sway * sin(TAU * age * s.speed / s.wave)


static func shaded(p: Vector3, t: float) -> bool:
	var u := u_of(p)
	for r in RESTS:
		if u >= r.x and u <= r.y:
			return true
	for s in shades(t):
		if s[3] >= 0.5 and Vector2(u - s[0], p.z - s[1]).length() <= s[2]:
			return true
	return false


## The way through, point by point: a walker waits on each until the next lies in the shade (the bot, the test).
static func stations() -> Array[Vector3]:
	var out: Array[Vector3] = [at_u(4.0)]
	for s in STRETCHES:
		if s.kind == "drift":
			var n := 14
			for i in n + 1:
				var age: float = (s.to - s.from) / s.speed * i / n
				out.append(at_u(s.from + age * s.speed, weave(s, age)))
		else:
			for a in s.at:
				out.append(at_u(a.x, a.y))
	out.append(at_u(67.5))
	return out


func _ready() -> void:
	var m := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(LENGTH, WIDTH)
	m.mesh = plane
	m.position.y = 0.045
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scripts/visuals/shaders/eclipse_floor.gdshader")
	_mat.set_shader_parameter(&"safe", SignalPalette.get_color("safe"))
	var rests := PackedVector4Array()
	for r in RESTS:
		rests.append(Vector4(r.x - LENGTH * 0.5, r.y - LENGTH * 0.5, 0, 0))
	_mat.set_shader_parameter(&"rests", rests)
	m.material_override = _mat
	add_child(m)
	for r in RESTS:                               # a rest is a silver awning's shade: a frame overhead at the walls, open to the camera
		for z in [-1.0, 1.0]:
			for u in [maxf(r.x, 0.4), minf(r.y, LENGTH - 0.4)]:
				BellKit.rod(self, at_u(u, z * 4.6), at_u(u, z * 4.6) + Vector3(0, 2.6, 0), 0.08, NadirKit.silver())
		BellKit.box(self, Vector3(minf(r.y, LENGTH) - maxf(r.x, 0.0), 0.14, 0.9), NadirKit.stone(1.2), at_u((maxf(r.x, 0.0) + minf(r.y, LENGTH)) * 0.5, -4.4) + Vector3(0, 2.66, 0))
	for i in 10:                                  # the moons: small dark globes over their shades
		var n := Node3D.new()
		add_child(n)
		BellKit.part(n, BarrowKit.ball(), NadirKit.stone(0.9), Vector3.ZERO, Vector3.ONE * 1.1)
		BellKit.ring(n, 0.66, 0.04, NadirKit.silver(), Vector3.ZERO, Vector3(0.5, 0, 0.3))
		for c in n.get_children():
			(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		_moons.append(n)
	BarrowKit.sign_text(self, "Walk in the shade", Color(0.85, 0.92, 1.0), 2.6, 56).position = at_u(3.0, -4.2) + Vector3(0, 3.2, 0)
	for u in [15.0, 38.0, 59.0]:
		NadirKit.glow(self, at_u(u) + Vector3(0, 4.0, 0), Color(1.0, 0.8, 0.55), 1.6, 13.0)
	_draw()


## The chime is rung: the star goes out.
func stop() -> void:
	stopped = true
	_bare.clear()
	for m in _moons:
		m.visible = false
	for l in get_children():
		if l is OmniLight3D:
			l.light_energy = 0.4
	_mat.set_shader_parameter(&"strength", 0.0)


func _physics_process(delta: float) -> void:
	if not stopped:
		advance(delta, get_tree().get_nodes_in_group("players").filter(func(p): return not p.is_dead()))


func _process(_delta: float) -> void:
	if not stopped:
		_draw()


func _draw() -> void:
	var now := shades(clock)
	var v := PackedVector4Array()
	for i in 10:
		var on: bool = i < now.size()
		var s: Array = now[i] if on else [0.0, 0.0, 0.0, 0.0, false]
		v.append(Vector4(s[0] - LENGTH * 0.5, s[1], s[2], (1.5 if s[4] and s[3] > 0.9 else s[3])))
		_moons[i].visible = on and s[3] > 0.05
		_moons[i].position = Vector3(s[0] - LENGTH * 0.5, 4.6, s[1] - 1.2)
		_moons[i].scale = Vector3.ONE * maxf(s[3], 0.05)
		_moons[i].rotation.y = clock
	_mat.set_shader_parameter(&"shade", v)


func inside(p: Vector3) -> bool:
	return absf(p.x) < LENGTH * 0.5 and absf(p.z) < WIDTH * 0.5 + 0.3


func advance(delta: float, who: Array) -> void:
	if stopped:
		return
	clock += delta
	for p in who:
		var l: Vector3 = to_local(p.global_position) if is_inside_tree() else p.position
		var id: int = p.get_instance_id()
		if not inside(l) or shaded(l, clock):
			_bare.erase(id)
			continue
		var was: float = _bare.get(id, 0.0)
		_bare[id] = was + delta
		if was == 0.0 and is_inside_tree():
			AttackTelegraph.circle(self, p.global_position, 0.9, GRACE).parry_cue = false   # a hazard: no parry answers it
			Sfx.play("sun_flare_warn", p.global_position, -8.0, 1.3)
		if _bare[id] < GRACE:
			continue
		_bare[id] = GRACE - TICK + 0.001               # and again in TICK s, unless you find the shade first
		burns += 1
		var dmg := NadirKit.hurt(p, Tuning.KB_STARBURN, Enums.Element.FIRE, mode)
		p.apply_status(Enums.Status.BURN, dmg)
		if is_inside_tree():
			Sfx.play("sun_flare", p.global_position, -9.0, 1.4)
		hurt.emit(p, dmg)
