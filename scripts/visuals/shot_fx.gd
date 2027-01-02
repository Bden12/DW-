class_name ShotFx
## The look of a weapon effect's projectile (a relic's wave, a Prime wave or spike): instead of a plain
## ball, a shape that follows the effect and its element, a launch burst, a trail and its own impact.
## Data-driven: EFFECTS names each effect's default shape and the shape each element swaps in; SHAPES
## says how each is built. Colours come from SpellFx.LOOK (red = fire = danger, blue-white = safe/aether;
## no lights, no glow beyond the additive unshaded surfaces). Visual only: the hit radius is the shot's
## own size. EVOSHARD_NO_SPELLFX turns it off with SpellFx.

## effect id -> {default shape, by_element shapes, len (m), width (m), weight (impact size 0..1)}
const EFFECTS := {
	"wind_wave": {"default": "crescent", "len": 1.3, "width": 1.5, "weight": 0.45,
		"by_element": {Enums.Element.WATER: "wave", Enums.Element.THUNDER: "bolt", Enums.Element.GROUND: "thorn",
			Enums.Element.DARK: "shard"}},
	"gale_line": {"default": "needle", "len": 2.2, "width": 0.5, "weight": 0.4,
		"by_element": {Enums.Element.FIRE: "crescent", Enums.Element.WATER: "wave", Enums.Element.THUNDER: "bolt",
			Enums.Element.GROUND: "thorn", Enums.Element.DARK: "shard"}},
	"seam_wave": {"default": "crescent", "len": 1.8, "width": 2.5, "weight": 0.6,
		"by_element": {Enums.Element.WATER: "wave", Enums.Element.THUNDER: "bolt", Enums.Element.GROUND: "thorn",
			Enums.Element.DARK: "shard"}},
	"gale_gust": {"default": "needle", "len": 2.8, "width": 1.2, "weight": 0.55,
		"by_element": {Enums.Element.FIRE: "crescent", Enums.Element.WATER: "wave", Enums.Element.THUNDER: "bolt",
			Enums.Element.GROUND: "thorn", Enums.Element.DARK: "shard"}},
	# Step 730: a Prime's own wave, a second crescent riding behind the first (a relic's Wind Seam has one). The star on it is PrimeFx.ride.
	"prime_wave": {"default": "crescent", "len": 1.3, "width": 1.5, "weight": 0.45, "twin": 0.75,
		"by_element": {Enums.Element.WATER: "wave", Enums.Element.THUNDER: "bolt", Enums.Element.GROUND: "thorn",
			Enums.Element.DARK: "shard"}},
	"prime_spike": {"default": "needle", "len": 2.6, "width": 0.45, "weight": 0.3,
		"by_element": {Enums.Element.THUNDER: "bolt", Enums.Element.GROUND: "thorn", Enums.Element.DARK: "shard",
			Enums.Element.WATER: "shard"}},
}


static func attach(shot: Projectile, dir: Vector3, effect: String, element: int, size_mult: float = 1.0) -> void:
	if not SpellFx.enabled or shot == null or not EFFECTS.has(effect):
		return
	var fx: Dictionary = EFFECTS[effect]
	var shape: String = fx.by_element.get(element, fx.default)
	var l := SpellFx.look(element)
	FinisherFx._hide_orb(shot)
	var pivot := Node3D.new()
	pivot.rotation.y = atan2(-dir.x, -dir.z)   # local -Z is the flight direction
	DrawnFrame.of(shot).add_child(pivot)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh_for(shape, fx.len * size_mult, fx.width * size_mult)
	mi.material_override = _mat(l.edge, 0.8)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(mi)
	var core := MeshInstance3D.new()   # a pale heart so the head reads as the brightest part
	core.mesh = mesh_for(shape, fx.len * 0.55 * size_mult, fx.width * 0.55 * size_mult)
	core.material_override = _mat(l.core, 0.9)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core.position.y = 0.01
	pivot.add_child(core)
	if fx.has("twin"):
		var second := MeshInstance3D.new()
		second.mesh = mesh_for(shape, fx.len * 0.7 * size_mult, fx.width * 0.7 * size_mult)
		second.material_override = _mat(PrimeFx.COLOR, 0.7)
		second.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		second.position = Vector3(0, 0.0, fx.twin * size_mult)
		pivot.add_child(second)
	var w: float = fx.weight
	var parent := shot.get_parent()
	SpellFx.cast_flash(parent, shot.global_position, element, w)   # the launch burst
	SpellFx.trail(shot, element)
	shot.impact_fx = func(at: Vector3) -> void:
		if is_instance_valid(parent):
			SpellFx.impact(parent, at + Vector3(0, 0.9, 0), element, w)


static func _mat(c: Color, a: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(c, a)
	return m


static var _meshes := {}

## Flat shapes in the XZ plane, the point toward -Z.
static func mesh_for(shape: String, length: float, width: float) -> ArrayMesh:
	var key := "%s:%.2f:%.2f" % [shape, length, width]
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match shape:
		"crescent":
			_crescent(st, width * 0.5, length * 0.34, 0.0)
		"wave":   # three ripples, each smaller and further back
			for i in 3:
				_crescent(st, width * 0.5 * (1.0 - 0.28 * i), length * 0.2 * (1.0 - 0.2 * i), 0.45 * i)
		"bolt":   # a zig-zag of five legs
			var pts: Array[Vector3] = []
			for i in 6:
				pts.append(Vector3(width * 0.2 * (1.0 if i % 2 == 0 else -1.0) * (0.0 if i == 0 or i == 5 else 1.0),
					0, -length * float(5 - i) / 5.0 + length * 0.4))
			for i in pts.size() - 1:
				_strip(st, pts[i], pts[i + 1], 0.09)
		"thorn":   # a volley of three spikes
			for a in [-0.4, 0.0, 0.4]:
				var f := length * (1.0 if a == 0.0 else 0.7)
				var tip := Vector3(sin(a), 0, -cos(a)) * f
				var side := Vector3(cos(a), 0, sin(a)) * 0.1
				_tri(st, -side, side, tip)
		"shard":   # a fan of three faceted diamonds
			for a in [-0.5, 0.0, 0.5]:
				var f := length * (1.0 if a == 0.0 else 0.75)
				var d := Vector3(sin(a), 0, -cos(a))
				var side := Vector3(cos(a), 0, sin(a)) * 0.14
				_tri(st, side, -side, d * f)
				_tri(st, side, -side, -d * f * 0.2)
		_:   # needle
			var tip := Vector3(0, 0, -length * 0.5)
			var tail := Vector3(0, 0, length * 0.5)
			var s := Vector3(width * 0.2, 0, 0)
			_tri(st, -s, s, tip)
			_tri(st, -s, s, tail)
	var m := st.commit()
	_meshes[key] = m
	return m


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for v in [a, b, c]:
		st.add_vertex(v)


static func _strip(st: SurfaceTool, a: Vector3, b: Vector3, half: float) -> void:
	var d := (b - a)
	var n := Vector3(-d.z, 0, d.x).normalized() * half
	_tri(st, a - n, a + n, b + n)
	_tri(st, a - n, b + n, b - n)


## A tapering arc bulging toward -Z, `back` metres behind the head.
static func _crescent(st: SurfaceTool, radius: float, thick: float, back: float) -> void:
	var half := deg_to_rad(65.0)
	var n := 9
	var prev_o := Vector3.ZERO
	var prev_i := Vector3.ZERO
	for k in n + 1:
		var u := float(k) / n
		var t := -half + u * half * 2.0
		var w := sin(PI * u) * thick * 0.5 + 0.01
		var o := Vector3(sin(t) * (radius + w), 0, -cos(t) * (radius + w) + back + radius * 0.6)
		var i := Vector3(sin(t) * (radius - w), 0, -cos(t) * (radius - w) + back + radius * 0.6)
		if k > 0:
			_tri(st, prev_o, o, i)
			_tri(st, prev_o, i, prev_i)
		prev_o = o
		prev_i = i
