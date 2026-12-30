class_name WitherFx
extends ComboFx
## Step 608: Wither's moment, the slow, dry one: stalks grow up out of the ground round the enemy, one for each stack of
## Poison it ends with, stand over it like a closed flower, then go limp: they bow outward, lay their heads on the floor
## and dry to dust, while dead leaves come down. Nothing bursts and nothing flashes. Dusk purple going to straw, with one
## green bead of venom on each head. One it killed dries out and comes apart into slow, fluttering scraps.

const BOW_AT := 0.26
const BOW := 0.55                 # seconds a stalk takes to lie down
const GONE := 0.7                 # and to dry away
const CORE := Color(0.86, 0.7, 0.98)
const DUSK := Color(0.48, 0.26, 0.66)
const STRAW := Color(0.8, 0.74, 0.5)
const HUSK := Color(0.4, 0.38, 0.24)     # olive, not brown: thin and dark, brown reads as red
const BEAD := Color(0.84, 1.0, 0.5)
const VENOM := Color(0.42, 0.72, 0.16)
const LEAVES := [Color(0.56, 0.38, 0.68), Color(0.6, 0.5, 0.36), Color(0.36, 0.26, 0.34)]
const JOINTS := 9

static var _dry: StandardMaterial3D


func _start() -> void:
	life = 2.6
	_hold_dead()
	var stalks: int = int(StatusEffects.cfg(Enums.Status.POISON).stacks)
	var turn: float = randf_range(-0.2, 0.2)
	for i in stalks:
		_stalk(TAU * i / stalks + turn + PI * 0.5 + 0.5, 0.035 * i)
	at_time(BOW_AT, _bow)


## One stalk: rises curving in over the enemy, then bows out and down, drying from its head back.
func _stalk(a: float, late: float) -> void:
	var out := Vector3(cos(a), 0, sin(a))
	var wide := maxf(_half.x, _half.z) + 0.3
	var foot := Vector3(_mid.x, 0.04, _mid.z) + out * wide
	var tall := clampf(_half.y * 2.0 + 0.7, 1.7, 4.2)
	var shape := func(bend: float) -> Array:
		var pts := []
		for k in JOINTS + 1:
			var u := float(k) / JOINTS
			var up := foot + Vector3(0, tall * u, 0) + out * (0.35 * sin(PI * u) - wide * 0.75 * u * u)
			# Limp: up a little way still, then over in a hook with its head on the floor.
			var low := foot + out * (tall * 0.5 * u) + Vector3(0, tall * 0.42 * sin(PI * minf(u * 1.04, 1.0)), 0)
			var give := clampf(bend * 1.5 - 0.5 * (1.0 - u), 0.0, 1.0)   # the head goes first
			pts.append(up.lerp(low, give * give * (3.0 - 2.0 * give)))
		return pts
	var stem := FxKit.part(self, FxKit.ribbon(shape.call(0.0), 0.26), FxKit.RIBBON, CORE, DUSK)
	var head := FxKit.part(self, FxKit.shell(), FxKit.SOLID, BEAD, VENOM)
	var refs := [weakref(stem), weakref(head)]
	move(func(age: float) -> bool:
		var s = refs[0].get_ref()
		var h = refs[1].get_ref()
		if s == null or h == null:
			return false
		var grown := clampf((age - late) / (BOW_AT - 0.08), 0.0, 1.0)
		grown = 1.0 - (1.0 - grown) * (1.0 - grown)
		var bend := clampf((age - BOW_AT - late) / BOW, 0.0, 1.0)
		var dry := clampf((age - BOW_AT - late - BOW * 0.4) / GONE, 0.0, 1.0)
		var pts: Array = shape.call(bend)
		if bend > 0.0 and bend < 1.0:
			s.mesh = FxKit.ribbon(pts, 0.26 * (1.0 - 0.25 * bend))
		s.set_instance_shader_parameter(&"reveal", grown * 1.07)
		s.set_instance_shader_parameter(&"core_color", CORE.lerp(STRAW, minf(bend * 1.3, 1.0)))
		s.set_instance_shader_parameter(&"edge_color", DUSK.lerp(HUSK, bend))
		s.set_instance_shader_parameter(&"erode", dry * 0.95)
		var u := grown * JOINTS
		var k := mini(int(u), JOINTS - 1)
		h.position = (pts[k] as Vector3).lerp(pts[k + 1], u - k)
		h.scale = Vector3.ONE * 0.17 * (0.4 + 0.6 * grown) * (1.0 - dry)
		h.visible = grown > 0.02 and dry < 1.0
		if dry >= 1.0:
			s.queue_free()
			h.queue_free()
		return dry < 1.0)


func _bow() -> void:
	var feet := Vector3(_mid.x, 0.0, _mid.z)
	ImpactFeel.strike(get_parent(), to_global(feet), {"pause": 0.05, "trauma": 0.18, "light": Color(0.72, 0.5, 0.95),
		"energy": 1.5, "reach": 5.0})
	ImpactFeel.mark(get_parent(), to_global(feet), maxf(_half.x * 1.7, 1.3), FxMarks.mark(&"fern"), Color(0.1, 0.06, 0.09, 0.8), 2.2)
	if _model_of(_info) != null and not _dead:   # the colour goes out of it, from the head down, and comes back
		var top := _mid + Vector3(0, _half.y, 0)
		var mat := _skin_material(Color(0.42, 0.34, 0.4, 0.24 if _big else 0.46), VENOM, HUSK, top, 0.5)
		mat.set_shader_parameter(&"creep", 1.0)
		mat.set_shader_parameter(&"front", 0.0)
		var skins := _skin(_info, mat)
		var far := _half.y * 2.4 + _half.x
		move(func(age: float) -> bool:
			mat.set_shader_parameter(&"front", far * clampf(age / BOW, 0.0, 1.0))
			mat.set_shader_parameter(&"fade", clampf((1.2 - age) / 0.45, 0.0, 1.0))
			if age >= 1.2:
				_shed(skins)
			return age < 1.2)
	_shake_leaves(_mid + Vector3(0, _half.y * 0.9, 0), 26, maxf(_half.x, _half.z) + 0.3)
	_reach_line(_radius, DUSK, DUSK, 0.45, 0.35)
	for hit in _hits:
		at_time(BOW_AT + 0.1 + Vector2(hit.at.x, hit.at.z).length() / 12.0, _brush.bind(hit))
	if _dead:
		_crumble(_info, Vector3.ZERO)


## Flat dry leaves that let go and rock their way down.
func _shake_leaves(at: Vector3, count: int, wide: float) -> void:
	for i in count:
		var a := randf() * TAU
		var s := randf_range(0.09, 0.18)
		var bit := debris.chunk(at + Vector3(cos(a) * wide * randf(), randf_range(-0.3, 0.5), sin(a) * wide * randf()),
			Vector3(cos(a), 0, sin(a)) * randf_range(0.3, 1.5) + Vector3(0, randf_range(0.0, 1.2), 0),
			Vector3(s, 0.015, s * 0.55), LEAVES[i % 3], 0.0, randf_range(1.0, 1.7), 0.5)
		if bit:
			bit.gravity = 2.6
			bit.drag = 1.6
			bit.wander = 0.9
			bit.spin = randf_range(1.5, 4.0)
			bit.bounce = 0.0


## The burst reaches another: a few leaves off it.
func _brush(hit: Dictionary) -> void:
	_shake_leaves(hit.at + Vector3(0, 1.0, 0), 7, 0.45)
	if hit.dead:
		_crumble(hit.info, hit.at)


## A kill dries out where it stands and falls to light scraps that sink and rock like the leaves.
func _crumble(info: Dictionary, feet: Vector3) -> void:
	if _dry == null:
		_dry = StandardMaterial3D.new()
		_dry.albedo_color = Color(0.4, 0.39, 0.33)
		_dry.roughness = 1.0
	var before := debris.parts.size()
	var drift := func(at: Vector3, core: Vector3, _size: Vector3, _group: int) -> Vector3:
		return Vector3(at.x - core.x, 0, at.z - core.z) * 1.1 + Vector3(0, randf_range(0.2, 0.9), 0)
	var turn := func(_side: int) -> Array:
		return [Vector3(randf() - 0.5, 0, randf() - 0.5).normalized(), randf_range(-1.6, 1.6)]
	if not _break_apart(info, feet, {"mat": _dry, "push": drift, "turn": turn, "melt": 0.6}):
		return
	for bit in debris.parts.slice(before):
		bit.gravity = 3.2
		bit.drag = 1.0
		bit.bounce = 0.0
	_shake_leaves(feet + Vector3(0, 0.9, 0), 12, 0.5)
