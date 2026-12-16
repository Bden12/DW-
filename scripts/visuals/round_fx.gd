class_name RoundFx
## The look of the player's gun rounds, one per family (Handcannon, Rifle, Scattergun, Launcher, Lobber,
## Burner), instead of the plain glowing ball: a body shaped for the gun, a bright core inside an additive
## halo, a trail that suits it, and an impact. Opt-in from the fire loop (enemy shots keep Projectile's
## ball). Mesh only per round (no particle system per pellet: split shot and Prime can fire dozens);
## the one particle burst is the muzzle, once per trigger pull. Visual only: the hit radius is the shot's
## own `size`. Tinted with the weapon's colour (red = danger, so the Burner is amber). Off with
## SHARDFALL_NO_SPELLFX.
##
## family -> {body: [length, radius] of the core capsule (m), halo: [length, radius], tail: length of the
## streak behind (m), weight: impact size, trail: spark motes (0 = none)}
const LOOKS := {
	"Handcannon": {"body": [0.5, 0.13], "halo": [0.85, 0.24], "tail": 0.9, "weight": 0.6, "trail": 6},
	"Rifle": {"body": [1.7, 0.05], "halo": [2.1, 0.13], "tail": 3.2, "weight": 0.5, "trail": 6},
	"Scattergun": {"body": [0.3, 0.07], "halo": [0.5, 0.13], "tail": 0.55, "weight": 0.3, "trail": 0},
	"Launcher": {"body": [0.7, 0.13], "halo": [1.0, 0.25], "tail": 1.6, "weight": 0.9, "trail": 12},
	"Lobber": {"body": [0.0, 0.2], "halo": [0.0, 0.36], "tail": 0.0, "weight": 0.9, "trail": 8},
	"Burner": {"body": [0.0, 0.14], "halo": [0.0, 0.34], "tail": 0.8, "weight": 0.4, "trail": 5},
}


static func has(family: String) -> bool:
	return LOOKS.has(family)


## Dress `shot` (just fired along `dir`) in its family's round. Does nothing for an unknown family.
static func attach(shot: Projectile, dir: Vector3, family: String) -> void:
	if not SpellFx.enabled or not FinisherFx.enabled or shot == null or not LOOKS.has(family):
		return
	var l: Dictionary = LOOKS[family]
	var c := SignalPalette.shot(shot.color)
	FinisherFx._hide_orb(shot)
	var pivot := Node3D.new()
	pivot.rotation.y = atan2(-dir.x, -dir.z)    # local -Z is the flight direction
	shot.add_child(pivot)
	match family:
		"Lobber":
			_canister(pivot, c, l)
		"Burner":
			_flame(pivot, c, l)
		"Launcher":
			_shell(pivot, c, l)
		_:
			_tracer(pivot, c, l, family == "Rifle")
	if l.trail > 0:
		FinisherFx._trail_sparks(shot, c, l.trail)
	if not shot.on_burst.is_valid():      # a blast round bursts in _blast instead
		var parent := shot.get_parent()
		var w: float = l.weight
		shot.impact_fx = func(at: Vector3) -> void:
			if is_instance_valid(parent):
				_impact(parent, at + Vector3(0, 0.9, 0), -dir, c, w)


## A bullet along -Z: hot core, soft halo, and a tapering streak behind it. A long round (the Rifle's)
## is longer than one physics step so it reads as a line, never a strobe.
static func _tracer(pivot: Node3D, c: Color, l: Dictionary, needle: bool) -> void:
	_add(pivot, _capsule(l.halo[0], l.halo[1]), Color(c, 0.3), Vector3.ZERO)
	_add(pivot, _capsule(l.body[0], l.body[1]), Color(c.lightened(0.65), 0.95), Vector3.ZERO)
	_add(pivot, _streak(l.tail, l.halo[1] * (0.9 if needle else 1.1)), Color(c, 0.4), Vector3(0, 0, l.halo[0] * 0.5))
	if needle:   # a bright point at the head
		_add(pivot, _ball(0.09), Color(1, 1, 1, 0.9), Vector3(0, 0, -l.body[0] * 0.5))


## A rocket: a pale body with a nose, fins' worth of halo, and a flame cone out of the back.
static func _shell(pivot: Node3D, c: Color, l: Dictionary) -> void:
	_add(pivot, _capsule(l.halo[0], l.halo[1]), Color(c, 0.22), Vector3.ZERO)
	_add(pivot, _capsule(l.body[0], l.body[1]), Color(c.lightened(0.5), 0.95), Vector3.ZERO)
	_add(pivot, _cone(0.3, l.body[1] * 0.95, true), Color(1, 1, 0.9, 0.95), Vector3(0, 0, -l.body[0] * 0.5 - 0.1))
	var flame := _add(pivot, _streak(l.tail, l.body[1] * 1.6), Color(1.0, 0.6, 0.2, 0.7), Vector3(0, 0, l.body[0] * 0.5))
	_flicker(flame, 0.8, 1.25, 0.07)


## A tumbling canister: a ball with a bright band, spinning end over end as it arcs.
static func _canister(pivot: Node3D, c: Color, l: Dictionary) -> void:
	var spin := Node3D.new()
	pivot.add_child(spin)
	_add(spin, _ball(l.halo[1]), Color(c, 0.25), Vector3.ZERO)
	_add(spin, _ball(l.body[1]), Color(c.lightened(0.35), 0.95), Vector3.ZERO)
	var band := TorusMesh.new()
	band.inner_radius = l.body[1] * 1.05
	band.outer_radius = l.body[1] * 1.5
	band.rings = 16
	band.ring_segments = 6
	_add(spin, band, Color(1, 1, 0.85, 0.9), Vector3.ZERO)
	var t := spin.create_tween().set_loops()
	t.tween_property(spin, "rotation:x", TAU, 0.55).from(0.0)


## A ball of flame: an orange outer lick, an amber body, a pale-yellow core, all licking in size,
## with a short tail of heat behind it.
static func _flame(pivot: Node3D, c: Color, l: Dictionary) -> void:
	var outer := _add(pivot, _ball(l.halo[1]), Color(c, 0.3), Vector3.ZERO)
	var mid := _add(pivot, _ball(l.halo[1] * 0.65), Color(c.lightened(0.3), 0.6), Vector3.ZERO)
	_add(pivot, _ball(l.body[1]), Color(1.0, 0.95, 0.65, 0.95), Vector3.ZERO)
	_add(pivot, _streak(l.tail, l.halo[1] * 0.8), Color(c, 0.35), Vector3(0, 0, 0.2))
	_flicker(outer, 0.8, 1.3, 0.09)
	_flicker(mid, 0.85, 1.2, 0.07)


## Where a round lands: a flash, and a few sparks thrown back out the way it came.
static func _impact(parent: Node, at: Vector3, back: Vector3, c: Color, w: float) -> void:
	FinisherFx.flash(parent, at, c.lightened(0.4), 0.45 + 0.7 * w, 0.12)
	if w >= 0.45:
		FinisherFx.muzzle(parent, at, back, c, false)


## The muzzle flash of an ordinary pull (the specials draw their own, bigger one).
static func muzzle(parent: Node, at: Vector3, dir: Vector3, c: Color) -> void:
	if SpellFx.enabled:
		FinisherFx.muzzle(parent, at, dir, c, false)


# --- parts ------------------------------------------------------------------------------------------

static var _cache := {}


static func _mat(c: Color) -> StandardMaterial3D:
	return ShotFx._mat(c, c.a)


static func _add(parent: Node3D, mesh: Mesh, c: Color, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	parent.add_child(mi)
	return mi


## A capsule lying along Z (a Godot capsule stands along Y).
static func _capsule(length: float, radius: float) -> Mesh:
	var key := "cap:%.2f:%.2f" % [length, radius]
	if not _cache.has(key):
		var m := CapsuleMesh.new()
		m.radius = radius
		m.height = maxf(length, radius * 2.0)
		m.radial_segments = 10
		m.rings = 4
		_cache[key] = _along_z(m)
	return _cache[key]


## A cone along Z. `point_front`: the point faces -Z (a nose); otherwise it trails off toward +Z (a tail,
## its wide end at the node's origin).
static func _cone(length: float, radius: float, point_front: bool) -> Mesh:
	var key := "cone:%.2f:%.2f:%s" % [length, radius, point_front]
	if not _cache.has(key):
		var m := CylinderMesh.new()
		m.top_radius = radius if point_front else 0.0       # the +Y end becomes +Z
		m.bottom_radius = 0.0 if point_front else radius
		m.height = length
		m.radial_segments = 8
		_cache[key] = _along_z(m, 0.0 if point_front else length * 0.5)
	return _cache[key]


static func _streak(length: float, radius: float) -> Mesh:
	return _cone(length, radius, false)


static func _ball(radius: float) -> Mesh:
	var key := "ball:%.2f" % radius
	if not _cache.has(key):
		var m := SphereMesh.new()
		m.radius = radius
		m.height = radius * 2.0
		m.radial_segments = 10
		m.rings = 5
		_cache[key] = m
	return _cache[key]


## Lay a Y-axis mesh along Z (its +Y end toward +Z) and shift it by `offset` along Z, as an ArrayMesh.
static func _along_z(src: Mesh, offset: float = 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.create_from(src, 0)
	var basis := Basis(Vector3.RIGHT, PI * 0.5)    # +Y -> +Z
	var xf := Transform3D(basis, Vector3(0, 0, offset))
	var out := st.commit()
	var mdt := MeshDataTool.new()
	mdt.create_from_surface(out, 0)
	for i in mdt.get_vertex_count():
		mdt.set_vertex(i, xf * mdt.get_vertex(i))
		mdt.set_vertex_normal(i, basis * mdt.get_vertex_normal(i))
	var res := ArrayMesh.new()
	mdt.commit_to_surface(res)
	return res


## A looping size flicker, so flame never holds still.
static func _flicker(node: Node3D, lo: float, hi: float, period: float) -> void:
	var t := node.create_tween().set_loops()
	t.tween_property(node, "scale", Vector3.ONE * hi, period).from(Vector3.ONE * lo)
	t.tween_property(node, "scale", Vector3.ONE * lo, period * 1.3)
