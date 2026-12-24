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
	"Handcannon": {"body": [0.5, 0.13], "halo": [0.85, 0.24], "tail": 1.5, "weight": 0.6, "trail": 6},
	"Rifle": {"body": [1.7, 0.05], "halo": [2.1, 0.13], "tail": 3.2, "weight": 0.5, "trail": 6},
	"Scattergun": {"body": [0.3, 0.07], "halo": [0.5, 0.13], "tail": 0.55, "weight": 0.3, "trail": 0},
	"Launcher": {"body": [0.85, 0.14], "halo": [1.2, 0.3], "tail": 1.4, "weight": 0.9, "trail": 10},
	"Lobber": {"body": [0.0, 0.2], "halo": [0.0, 0.36], "tail": 0.0, "weight": 0.9, "trail": 8},
	"Wand": {"body": [0.0, 0.2], "halo": [0.0, 0.24], "tail": 0.9, "weight": 0.4, "trail": 4},   # a star, not a bullet (step 535)
	"Burner": {"body": [0.0, 0.14], "halo": [0.0, 0.34], "tail": 0.8, "weight": 0.4, "trail": 5},
}


static func has(family: String) -> bool:
	return LOOKS.has(family)


## Dress `shot` (just fired along `dir`) in its family's round. Does nothing for an unknown family.
static func attach(shot: Projectile, dir: Vector3, family: String, big: float = 1.0) -> void:
	if not SpellFx.enabled or not FinisherFx.enabled or shot == null or not LOOKS.has(family):
		return
	var l: Dictionary = LOOKS[family]
	var c := SignalPalette.shot(shot.color)
	FinisherFx._hide_orb(shot)
	var pivot := Node3D.new()
	pivot.rotation.y = atan2(-dir.x, -dir.z)    # local -Z is the flight direction
	pivot.scale = Vector3.ONE * big
	DrawnFrame.of(shot).add_child(pivot)
	match family:
		"Lobber":
			_canister(pivot, c, l)
		"Burner":
			_flame(pivot, c, l)
		"Wand":
			_star(pivot, c, l)
		"Launcher":
			_rocket(shot, pivot, c, l)
		"Handcannon":
			_slug(pivot, c, l)
		_:
			_tracer(pivot, c, l, family == "Rifle")
	if l.trail > 0:
		FinisherFx._trail_sparks(shot, c, l.trail)
	if not shot.on_burst.is_valid():      # a blast round bursts in _blast instead
		var parent := shot.get_parent()
		var w: float = l.weight * big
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


## The Handcannon's heavy slug (step 238): a solid brass slug, lit by the scene like a real object, a
## glowing drive band round its base, a faint shock front pushed ahead of the nose, a soft halo so it
## still reads against grass, and a streak that fades out behind it (brighter thin core inside).
static func _slug(pivot: Node3D, c: Color, l: Dictionary) -> void:
	_add(pivot, _capsule(l.halo[0], l.halo[1]), Color(c, 0.16), Vector3.ZERO)
	_add_lit(pivot, _capsule(l.body[0], l.body[1]), _lit(Color(0.8, 0.62, 0.34), 0.85, 0.3), Vector3.ZERO)
	_add(pivot, _cone(l.body[0] * 0.8, l.body[1] * 1.9, true), Color(c.lightened(0.5), 0.22),
		Vector3(0, 0, -l.body[0] * 0.15))
	_add(pivot, _ring(l.body[1] * 1.0, l.body[1] * 1.25), Color(c.lightened(0.3), 0.95),
		Vector3(0, 0, l.body[0] * 0.3))
	_add(pivot, _fade_streak(l.tail, l.halo[1] * 0.85), Color(c, 0.7), Vector3(0, 0, l.body[0] * 0.4))
	_add(pivot, _fade_streak(l.tail * 0.6, l.body[1] * 0.45), Color(c.lightened(0.7), 0.9),
		Vector3(0, 0, l.body[0] * 0.4))


## The Launcher's rocket (step 238): a lit alloy body with a nose painted in the weapon's colour, a
## glowing band, four fins and a nozzle, rolling as it flies; a two-layer exhaust (pale core, flickering
## flame) and a grey smoke trail left in the world behind it, which swells and thins after it has gone.
static func _rocket(shot: Projectile, pivot: Node3D, c: Color, l: Dictionary) -> void:
	var blen: float = l.body[0]
	var r: float = l.body[1]
	var roll := Node3D.new()
	pivot.add_child(roll)
	_add(pivot, _capsule(l.halo[0], l.halo[1]), Color(c, 0.12), Vector3.ZERO)   # reads against grass
	var alloy := _lit(Color(0.58, 0.6, 0.64), 0.6, 0.35)
	_add_lit(roll, _cylinder(blen, r), alloy, Vector3.ZERO)
	_add_lit(roll, _cone(blen * 0.45, r, true), _lit(c.darkened(0.15), 0.3, 0.45), Vector3(0, 0, -blen * 0.5))
	_add(roll, _ring(r * 1.0, r * 1.35), Color(c.lightened(0.3), 0.95), Vector3(0, 0, -blen * 0.18))
	_add_lit(roll, _cylinder(blen * 0.12, r * 0.7), _lit(Color(0.16, 0.16, 0.18), 0.8, 0.5),
		Vector3(0, 0, blen * 0.55))
	for k in 4:
		var arm := Node3D.new()
		arm.rotation.z = k * PI * 0.5 + PI * 0.25
		roll.add_child(arm)
		var fin := BoxMesh.new()
		fin.size = Vector3(0.025, r * 1.4, blen * 0.38)
		_add_lit(arm, fin, alloy, Vector3(0, r + r * 0.6, blen * 0.32))
	var t := roll.create_tween().set_loops()
	t.tween_property(roll, "rotation:z", TAU, 0.6).from(0.0)
	var back := Vector3(0, 0, blen * 0.6)
	var flame := _add(pivot, _fade_streak(l.tail, r * 1.7), Color(1.0, 0.55, 0.2, 0.75), back)
	_flicker(flame, 0.8, 1.2, 0.06)
	_add(pivot, _fade_streak(l.tail * 0.45, r * 0.8), Color(1.0, 0.95, 0.75, 0.95), back)
	_smoke_trail(shot, pivot)


## Grey puffs dropped every SMOKE_STEP metres the rocket travels, into the world (they stay where they
## were left), each swelling, rising a little and thinning out. Lit, so the sun shades them.
const SMOKE_STEP := 0.35
const SMOKE_LIFE := 0.7

static func _smoke_trail(shot: Projectile, pivot: Node3D) -> void:
	var parent := shot.get_parent()
	if parent == null:
		return
	var last := [shot.global_position]
	var timer := Timer.new()
	timer.wait_time = 0.016
	timer.process_callback = Timer.TIMER_PROCESS_PHYSICS
	shot.add_child(timer)
	var parent_ref: WeakRef = weakref(parent)
	var pivot_ref: WeakRef = weakref(pivot)
	timer.timeout.connect(func():
		var par = parent_ref.get_ref()
		var pv = pivot_ref.get_ref()
		if par == null or pv == null:
			return
		var tail: Vector3 = pv.global_transform * Vector3(0, 0, 0.5)
		var from: Vector3 = last[0]
		var gap := from.distance_to(tail)
		var n := mini(int(gap / SMOKE_STEP), 6)
		for i in n:
			_puff(par, from.lerp(tail, float(i + 1) / n))
		if n > 0:
			last[0] = tail)
	timer.start()


static func _puff(parent: Node, at: Vector3) -> void:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	m.albedo_color = Color(0.72, 0.7, 0.68, 0.32)
	var mi := MeshInstance3D.new()
	mi.mesh = _ball(0.1)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = at
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3.ONE * 2.8, SMOKE_LIFE).from(Vector3.ONE * 0.6) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mi, "position:y", at.y + 0.35, SMOKE_LIFE)
	tw.tween_property(m, "albedo_color:a", 0.0, SMOKE_LIFE).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)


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


## The wand's bolt: a four-pointed star lying flat to the game camera, turning as it flies, with a solid pale heart, a soft
## halo and a short tail that fades.
static func _star(pivot: Node3D, c: Color, l: Dictionary) -> void:
	_add(pivot, _fade_streak(l.tail, l.body[1] * 0.45), Color(c, 0.6), Vector3.ZERO)
	_add(pivot, _ball(l.halo[1]), Color(c, 0.28), Vector3.ZERO)
	var spin := Node3D.new()
	pivot.add_child(spin)
	_add(spin, _star_mesh(l.body[1] * 1.7, 0.3, 0.1), Color(c, 0.95), Vector3.ZERO)
	_add(spin, _star_mesh(l.body[1] * 0.95, 0.42, 0.14), Color(c.lightened(0.8), 1.0), Vector3(0, 0.02, 0))
	var t := spin.create_tween().set_loops()
	t.tween_property(spin, "rotation:y", TAU, 0.5).from(0.0)


## Step 536: a big star dropping out of the sky onto `target` (or `at`, with nobody there) in `secs`, turning, its tail up behind it.
static func falling_star(parent: Node, at: Vector3, target: Node3D, c: Color, secs: float) -> void:
	if not SpellFx.enabled or parent == null:
		return
	var slant := Vector3(1.2, 7.0, 0.6)
	var fall := Node3D.new()
	parent.add_child(fall)
	fall.global_position = at + slant
	var tail := Node3D.new()   # _fade_streak runs along +Z behind a bolt; here that is back up the way it fell
	fall.add_child(tail)
	tail.look_at(at, Vector3.UP)
	_add(tail, _fade_streak(3.2, 0.3), Color(c, 0.6), Vector3.ZERO)
	_add(fall, _ball(0.55), Color(c, 0.28), Vector3.ZERO)
	_add(fall, _star_mesh(0.95, 0.3, 0.14), Color(c, 0.95), Vector3.ZERO)
	_add(fall, _star_mesh(0.55, 0.42, 0.2), Color(c.lightened(0.8), 1.0), Vector3(0, 0.03, 0))
	var ref: WeakRef = weakref(target) if target != null else null
	var place := func(k: float) -> void:
		var to = ref.get_ref() if ref != null else null
		fall.global_position = (to.global_position if to != null else at) + Vector3(0, 0.4, 0) + slant * (1.0 - k)
		fall.rotation.y = k * PI
	var t := fall.create_tween()
	t.tween_method(place, 0.0, 1.0, secs).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(fall.queue_free)


## A flat four-pointed star in the XZ plane, thick in the middle: points at `r`, waists at `r` x `waist`, `h` high.
static func _star_mesh(r: float, waist: float, h: float) -> Mesh:
	var key := "star:%.2f:%.2f:%.2f" % [r, waist, h]
	if not _cache.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 8:
			var a := Vector3(sin(TAU * i / 8), 0, cos(TAU * i / 8)) * r * (1.0 if i % 2 == 0 else waist)
			var b := Vector3(sin(TAU * (i + 1) / 8), 0, cos(TAU * (i + 1) / 8)) * r * (waist if i % 2 == 0 else 1.0)
			for v in [a, Vector3(0, h, 0), b, a, b, Vector3(0, -h, 0)]:
				st.add_vertex(v)
		st.generate_normals()
		_cache[key] = st.commit()
	return _cache[key]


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


## A shaded material, so a solid part (a slug, a rocket's body) catches the sun like the world does.
static func _lit(c: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	return m


static func _add_lit(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	parent.add_child(mi)
	return mi


## A cylinder lying along Z, centred.
static func _cylinder(length: float, radius: float) -> Mesh:
	var key := "cyl:%.2f:%.2f" % [length, radius]
	if not _cache.has(key):
		var m := CylinderMesh.new()
		m.top_radius = radius
		m.bottom_radius = radius
		m.height = length
		m.radial_segments = 10
		m.rings = 1
		_cache[key] = _along_z(m)
	return _cache[key]


## A thin flat ring round the Z axis (a glowing band), facing along the flight.
static func _ring(r_in: float, r_out: float) -> Mesh:
	var key := "ring:%.2f:%.2f" % [r_in, r_out]
	if not _cache.has(key):
		var m := TorusMesh.new()
		m.inner_radius = r_in
		m.outer_radius = r_out
		m.rings = 16
		m.ring_segments = 6
		_cache[key] = _along_z(m)
	return _cache[key]


## A cone trailing toward +Z whose alpha runs from full at its wide end (the node's origin) to nothing
## at the tip, so a streak fades out instead of ending in a hard point.
static func _fade_streak(length: float, radius: float) -> Mesh:
	var key := "fade:%.2f:%.2f" % [length, radius]
	if not _cache.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var seg := 10
		var tip := Vector3(0, 0, length)
		for i in seg:
			var a0 := TAU * i / seg
			var a1 := TAU * (i + 1) / seg
			for v in [Vector3(cos(a0) * radius, sin(a0) * radius, 0), Vector3(cos(a1) * radius, sin(a1) * radius, 0)]:
				st.set_color(Color(1, 1, 1, 1))
				st.add_vertex(v)
			st.set_color(Color(1, 1, 1, 0))
			st.add_vertex(tip)
		var m := st.commit()
		m.set_meta(&"fade", true)
		_cache[key] = m
	return _cache[key]


static func _mat(c: Color) -> StandardMaterial3D:
	return ShotFx._mat(c, c.a)


static func _add(parent: Node3D, mesh: Mesh, c: Color, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c)
	if mesh.has_meta(&"fade"):   # a fading streak carries its alpha in its vertices
		(mi.material_override as StandardMaterial3D).vertex_color_use_as_albedo = true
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
