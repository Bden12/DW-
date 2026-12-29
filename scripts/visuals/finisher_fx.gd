class_name FinisherFx
extends RefCounted
## Looks for combo finishers and special rounds (art README §7 "Finisher effects"). Built from the
## house parts (GroundFx particles, RewardFx rings and bursts) plus three shapes of their own:
## jagged ground cracks, a crescent, and a streak. Each effect is layered so the eye reads
## "contact -> spread -> settle": a bright flash first, a ring and the main shape next, dust,
## debris and embers last. Player effects stay warm-white, gold, tan or pale blue (never red,
## which means danger) and everything frees itself. EVOSHARD_NO_SPELLFX turns them off, like
## SpellFx, for before/after renders and benchmarks.

const DUST := Color(0.78, 0.66, 0.5)
const GOLD := Color(1.0, 0.82, 0.45)
const PALE := Color(0.55, 0.8, 1.0)
const FLAME := Color(1.0, 0.62, 0.18)

static var _flame_tex: ImageTexture
static var enabled := not OS.has_environment("EVOSHARD_NO_SPELLFX")


# --- Shared helpers -------------------------------------------------------------------------------

static func _unshaded(color: Color, add: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.vertex_color_use_as_albedo = true
	m.albedo_color = color
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	return m


static func _put(parent: Node, mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = at
	return mi


## Fades a material's alpha to 0 over `life`, then frees the node.
static func _fade_out(node: Node3D, mat: StandardMaterial3D, life: float, delay: float = 0.0) -> Tween:
	var t := node.create_tween()
	if delay > 0.0:
		t.tween_interval(delay)
	t.tween_property(mat, "albedo_color:a", 0.0, life).set_ease(Tween.EASE_IN)
	t.tween_callback(node.queue_free)
	return t


## A bright round flash that pops and shrinks: the contact frame of any effect.
static func flash(parent: Node, at: Vector3, color: Color, size: float, life: float = 0.14) -> void:
	if not enabled or parent == null:
		return
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	var mat := _unshaded(Color(color.lightened(0.5), 0.95), true)
	var mi := _put(parent, s, mat, at)
	mi.scale = Vector3.ONE * size * 0.4
	var t := mi.create_tween().set_parallel(true)
	t.tween_property(mi, "scale", Vector3.ONE * size, life * 0.5).set_ease(Tween.EASE_OUT)
	t.tween_property(mat, "albedo_color:a", 0.0, life).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(mi.queue_free)


## A thin bright line from `a` to `b` that narrows and fades: a tracer or a glancing streak.
static func streak(parent: Node, a: Vector3, b: Vector3, color: Color, width: float, life: float) -> void:
	if not enabled or parent == null or a.distance_to(b) < 0.05:
		return
	var bm := BoxMesh.new()
	bm.size = Vector3(1.0, 1.0, 1.0)
	var mat := _unshaded(Color(color, 0.9), true)
	var mi := _put(parent, bm, mat, (a + b) * 0.5)
	var span := a.distance_to(b)
	if absf(b.x - a.x) + absf(b.z - a.z) > 0.001:
		mi.look_at(b, Vector3.UP)
	mi.scale = Vector3(width, width, span)
	var t := mi.create_tween().set_parallel(true)
	t.tween_property(mi, "scale", Vector3(width * 0.15, width * 0.15, span), life).set_ease(Tween.EASE_IN)
	t.tween_property(mat, "albedo_color:a", 0.0, life).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(mi.queue_free)


## A flat arc strip in the XZ plane (opening toward -Z at angle 0): inner/outer radius, half angle.
## `taper`: the strip narrows toward both ends, so a crescent has points.
static func arc_strip(r_in: float, r_out: float, half_deg: float, steps: int = 20, taper: bool = true) -> ArrayMesh:
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in steps + 1:
		var u := float(i) / steps
		var a := deg_to_rad(lerpf(-half_deg, half_deg, u))
		var k := sin(u * PI) if taper else 1.0
		var mid := (r_in + r_out) * 0.5
		var hw := (r_out - r_in) * 0.5 * k
		var dir := Vector3(sin(a), 0.0, -cos(a))
		verts.append(dir * (mid - hw))
		verts.append(dir * (mid + hw))
		cols.append(Color(1, 1, 1, 0.15 + 0.5 * k))     # inner edge, soft
		cols.append(Color(1, 1, 1, 0.95 * k + 0.05))    # outer edge, the bright leading side
		if i > 0:
			var o := (i - 1) * 2
			idx.append_array([o, o + 1, o + 2, o + 1, o + 3, o + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


# --- Blunt and Crush: the ground quake --------------------------------------------------------------

## Layers, in the order they land: a flash at the point of impact (0 s); a bright ring that
## races out and cracks that race along the ground (0-0.2 s); a ring of dust rolling out and a
## cloud boiling up (0.05-0.9 s); rock chunks thrown up that tumble and fall (0.8 s); the cracks
## lingering dark, then fading (1.2 s).
static func quake(parent: Node, at: Vector3, radius: float) -> void:
	if not enabled or parent == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	flash(parent, at + Vector3(0, 0.3, 0), GOLD, radius * 0.45, 0.18)
	RewardFx.ring(parent, at, Color(1.0, 0.9, 0.7), radius, 0.35)
	RewardFx.ring(parent, at, Color(1.0, 0.78, 0.45), radius * 0.62, 0.25)
	_cracks(parent, at, radius, rng)
	_dust_ring(parent, at, radius)
	_dust_cloud(parent, at, radius)
	_debris(parent, at, radius, rng)
	_remains(parent, at, radius)


## The aftermath (Rossell): a few motes that rise, slow to a stop and hang a while, so the spot
## still says "something big happened here" after the dust has gone.
static func _remains(parent: Node, at: Vector3, radius: float, color: Color = GOLD) -> void:
	var p := GroundFx._particles(14, 1.6, 0.1, true)
	p.one_shot = true
	p.explosiveness = 0.6
	p.local_coords = false
	var pm: ParticleProcessMaterial = p.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius * 0.5
	pm.direction = Vector3.UP
	pm.spread = 25.0
	pm.initial_velocity_min = 1.5
	pm.initial_velocity_max = 3.0
	pm.damping_min = 2.5
	pm.damping_max = 3.5
	pm.gravity = Vector3.ZERO
	pm.color_ramp = GroundFx._ramp([Color(color, 0.0), Color(color, 0.8), Color(color, 0.7), Color(color, 0.0)])
	parent.add_child(p)
	p.global_position = at + Vector3(0, 0.2, 0)
	p.emitting = true
	p.finished.connect(p.queue_free)


## Jagged cracks running out from the point of impact: each a zig-zag strip that tapers, drawn
## flat just above the ground in dark earth with a thin warm edge, then faded.
static func _cracks(parent: Node, at: Vector3, radius: float, rng: RandomNumberGenerator) -> void:
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var n := 9
	var base := rng.randf() * TAU
	for c in n:
		var ang := base + TAU * c / n + rng.randf_range(-0.2, 0.2)
		var length := radius * rng.randf_range(0.65, 1.05)
		var steps := 7
		var pos := Vector3.ZERO
		var heading := ang
		var start := verts.size()
		for s in steps + 1:
			var u := float(s) / steps
			var w := lerpf(0.3, 0.03, u)
			var dir := Vector3(cos(heading), 0, sin(heading))
			var side := Vector3(-dir.z, 0, dir.x)
			verts.append(pos - side * w)
			verts.append(pos + side * w)
			# Dark, with a warm tint in the middle of the crack, fading at the tip.
			var a := 0.9 * (1.0 - u * 0.5)
			cols.append(Color(0.1, 0.07, 0.05, a))
			cols.append(Color(0.1, 0.07, 0.05, a))
			if s > 0:
				var o := start + (s - 1) * 2
				idx.append_array([o, o + 1, o + 2, o + 1, o + 3, o + 2])
			heading += rng.randf_range(-0.45, 0.45)
			pos += dir * (length / steps)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := _unshaded(Color(1, 1, 1, 1), false)
	var mi := _put(parent, mesh, mat, Vector3(at.x, at.y + 0.04, at.z))
	# The cracks run out fast: scale from a quarter to full in 0.15 s, hold, then fade.
	mi.scale = Vector3(0.25, 1, 0.25)
	var t := mi.create_tween()
	# An overshoot, then settle (CrocoWarrior: the impact is animated with an overshoot).
	t.tween_property(mi, "scale", Vector3(1.1, 1, 1.1), 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(mi, "scale", Vector3.ONE, 0.08)
	t.tween_interval(0.7)
	t.tween_property(mat, "albedo_color:a", 0.0, 0.6)
	t.tween_callback(mi.queue_free)


## Dust thrown outward in a ring along the ground, thickening as it goes and thinning out.
static func _dust_ring(parent: Node, at: Vector3, radius: float) -> void:
	var p := GroundFx._particles(30, 0.9, 0.9, false)
	p.one_shot = true
	p.explosiveness = 0.9
	var pm: ParticleProcessMaterial = p.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = radius * 0.25
	pm.emission_ring_inner_radius = radius * 0.2
	pm.emission_ring_height = 0.1
	pm.direction = Vector3.UP
	pm.spread = 8.0
	pm.initial_velocity_min = 0.2
	pm.initial_velocity_max = 0.8
	pm.radial_velocity_min = radius * 1.4
	pm.radial_velocity_max = radius * 2.1
	pm.gravity = Vector3(0, 0.6, 0)
	pm.damping_min = 2.5
	pm.damping_max = 3.5
	pm.scale_min = 0.7
	pm.scale_max = 1.5
	pm.color_ramp = GroundFx._ramp([Color(DUST, 0.0), Color(DUST, 0.5), Color(DUST.darkened(0.15), 0.0)])
	parent.add_child(p)
	p.global_position = at + Vector3(0, 0.2, 0)
	p.emitting = true
	p.finished.connect(p.queue_free)


## A heap of dust boiling up where the blow landed, rising and spreading.
static func _dust_cloud(parent: Node, at: Vector3, radius: float) -> void:
	var p := GroundFx._particles(18, 1.0, 1.4, false)
	p.one_shot = true
	p.explosiveness = 0.85
	var pm: ParticleProcessMaterial = p.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius * 0.2
	pm.direction = Vector3.UP
	pm.spread = 50.0
	pm.initial_velocity_min = 1.2
	pm.initial_velocity_max = 2.6
	pm.gravity = Vector3(0, -0.5, 0)
	pm.damping_min = 1.5
	pm.damping_max = 2.5
	pm.scale_min = 0.8
	pm.scale_max = 1.6
	pm.color_ramp = GroundFx._ramp([Color(DUST.lightened(0.1), 0.55), Color(DUST, 0.35), Color(DUST.darkened(0.2), 0.0)])
	parent.add_child(p)
	p.global_position = at + Vector3(0, 0.3, 0)
	p.emitting = true
	p.finished.connect(p.queue_free)


## Rock chunks thrown up and out along a parabola, tumbling, then shrinking away where they land.
static func _debris(parent: Node, at: Vector3, radius: float, rng: RandomNumberGenerator) -> void:
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.32, 0.27, 0.22)
	rock_mat.roughness = 0.95
	for i in 12:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var sz := rng.randf_range(0.16, 0.34)
		bm.size = Vector3(sz, sz * rng.randf_range(0.6, 1.0), sz * rng.randf_range(0.7, 1.2))
		mi.mesh = bm
		mi.material_override = rock_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		var start := at + Vector3(0, 0.15, 0)
		mi.global_position = start
		var ang := rng.randf() * TAU
		var dist := rng.randf_range(0.35, 0.95) * radius
		var land := at + Vector3(cos(ang), 0.0, sin(ang)) * dist + Vector3(0, sz * 0.4, 0)
		var peak := rng.randf_range(1.0, 2.2)
		var life := rng.randf_range(0.55, 0.85)
		var spin := Vector3(rng.randf_range(-9, 9), rng.randf_range(-9, 9), rng.randf_range(-9, 9))
		var t := mi.create_tween().set_parallel(true)
		var mi_ref: WeakRef = weakref(mi)
		t.tween_method(func(u: float):
			var mn = mi_ref.get_ref()
			if mn != null:
				mn.global_position = start.lerp(land, u) + Vector3(0, 4.0 * peak * u * (1.0 - u), 0),
			0.0, 1.0, life)
		t.tween_property(mi, "rotation", spin * life, life)
		t.chain().tween_property(mi, "scale", Vector3.ZERO, 0.35).set_delay(0.25)
		t.chain().tween_callback(mi.queue_free)


# --- Slash: the crescent wave -----------------------------------------------------------------------

## The look of a thrown wave: a bright crescent with a soft halo, tilted flat, riding the shot, and
## a thin stream of sparks left behind it. `shot` is the Projectile; its orb is hidden.
static func crescent_wave(shot: Node3D, dir: Vector3, color: Color = GOLD, s: float = 1.0) -> void:
	if not enabled or shot == null:
		return
	_hide_orb(shot)
	var halo := _put(DrawnFrame.of(shot), arc_strip(0.7, 1.35, 62.0, 24), _unshaded(Color(color, 0.35), true), shot.global_position)
	var core := _put(DrawnFrame.of(shot), arc_strip(0.95, 1.2, 58.0, 24), _unshaded(Color(color.lightened(0.6), 0.95), true), shot.global_position)
	var yaw := atan2(-dir.x, -dir.z)
	for m in [halo, core]:
		m.global_position = shot.global_position
		m.rotation = Vector3(0, yaw, 0)
		m.scale = Vector3(1.0, 1.0, 1.0) * 0.9 * s
	# The wave stretches as it flies and thins out toward the end.
	var t := core.create_tween().set_parallel(true)
	t.tween_property(core, "scale", Vector3(1.5, 1.0, 1.5) * s, 0.45)
	t.tween_property(halo, "scale", Vector3(1.7, 1.0, 1.7) * s, 0.45)
	# It thins out toward the end of its range instead of vanishing.
	for m in [core, halo]:
		var mat: StandardMaterial3D = m.material_override
		var a0 := mat.albedo_color.a
		t.tween_property(mat, "albedo_color:a", 0.0, 0.2).set_delay(0.22).from(a0)
	_trail_sparks(shot, color, 10)


## A stream of little glowing motes left behind a moving shot (world space, so they hang in the air).
static func _trail_sparks(shot: Node3D, color: Color, amount: int) -> void:
	var p := GroundFx._particles(amount * 3, 0.35, 0.12, true)
	p.local_coords = false
	var pm: ParticleProcessMaterial = p.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.3
	pm.direction = Vector3.ZERO
	pm.spread = 180.0
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.6
	pm.gravity = Vector3(0, -0.5, 0)
	pm.color_ramp = GroundFx._ramp([Color(color.lightened(0.5), 0.9), Color(color, 0.5), Color(color, 0.0)])
	DrawnFrame.of(shot).add_child(p)
	p.emitting = true


static func _hide_orb(shot: Node3D) -> void:
	var on := DrawnFrame.of(shot)
	if on.get_child_count() > 0 and on.get_child(0) is MeshInstance3D:
		(on.get_child(0) as MeshInstance3D).visible = false


# --- Pierce: the aether needle ----------------------------------------------------------------------

## A long, thin needle pointing along its flight with a bright tip and a fine spark trail.
static func needle(shot: Node3D, dir: Vector3, color: Color = PALE, s: float = 1.0) -> void:
	if not enabled or shot == null:
		return
	_hide_orb(shot)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 0.07
	cm.height = 1.5
	cm.radial_segments = 6
	var core := _put(DrawnFrame.of(shot), cm, _unshaded(Color(color.lightened(0.6), 0.95), true), shot.global_position)
	var halo_mesh := CylinderMesh.new()
	halo_mesh.top_radius = 0.0
	halo_mesh.bottom_radius = 0.2
	halo_mesh.height = 1.8
	halo_mesh.radial_segments = 6
	var halo := _put(DrawnFrame.of(shot), halo_mesh, _unshaded(Color(color, 0.28), true), shot.global_position)
	# A cylinder's axis is +Y with the point at +Y: turn it to lie along the flight, point forward.
	var orient := Basis.looking_at(dir.normalized(), Vector3.UP) * Basis(Vector3.RIGHT, -PI * 0.5)
	for m in [core, halo]:
		m.global_basis = orient.scaled(Vector3.ONE * s)
		m.global_position = shot.global_position - dir.normalized() * 0.7 * s
	_trail_sparks(shot, color, 8)


# --- Force: the pressure cone -----------------------------------------------------------------------

## Three crescents of pressure rolling out in front, each wider and fainter than the last.
static func pressure_cone(parent: Node, at: Vector3, dir: Vector3, reach: float, color: Color = PALE) -> void:
	if not enabled or parent == null:
		return
	var yaw := atan2(-dir.x, -dir.z)
	for i in 3:
		var mat := _unshaded(Color(color, 0.8 - i * 0.2), true)
		var mi := _put(parent, arc_strip(0.85, 1.0, 38.0 + i * 8.0, 20, false), mat, Vector3(at.x, at.y + 0.9, at.z))
		mi.rotation = Vector3(0, yaw, 0)
		mi.scale = Vector3.ONE * 0.5
		var t := mi.create_tween().set_parallel(true)
		t.tween_property(mi, "scale", Vector3.ONE * reach, 0.28).set_delay(i * 0.06).set_ease(Tween.EASE_OUT)
		t.tween_property(mat, "albedo_color:a", 0.0, 0.3).set_delay(i * 0.06 + 0.1)
		t.chain().tween_callback(mi.queue_free)
	flash(parent, at + Vector3(0, 0.9, 0) + dir * 0.7, color, 0.9, 0.12)


## The staff planted (step 528): a flash at its foot, two rings racing out, and shards of aether standing up out of the ground
## in a crown that sink again; then the motes that hang.
static func aether_burst(parent: Node, at: Vector3, radius: float) -> void:
	if not enabled or parent == null:
		return
	flash(parent, at + Vector3(0, 0.3, 0), PALE, radius * 0.4, 0.16)
	RewardFx.ring(parent, at, PALE, radius, 0.32)
	var spike := CylinderMesh.new()   # four-sided, so its lit faces read as crystal
	spike.top_radius = 0.0
	spike.bottom_radius = 0.5
	spike.height = 1.0
	spike.radial_segments = 4
	spike.rings = 1
	var crystal := StandardMaterial3D.new()
	crystal.albedo_color = Color(0.2, 0.55, 1.0)
	crystal.roughness = 0.3
	crystal.emission_enabled = true
	crystal.emission = Color(0.1, 0.48, 1.0)
	crystal.emission_energy_multiplier = 0.7
	var n := 12
	for i in n:
		var a := TAU * (i + 0.5 * (i % 2)) / n
		var r := radius * (0.62 if i % 2 == 0 else 0.84)
		var mi := _put(parent, spike, crystal, at + Vector3(sin(a) * r, 0.0, -cos(a) * r))
		var h := 1.5 if i % 2 == 0 else 1.0
		mi.rotation = Vector3(-0.15 * cos(a), a, -0.15 * sin(a))   # each leans outward a little, turned its own way
		mi.scale = Vector3(0.16, 0.02, 0.16)
		var t := mi.create_tween()
		t.tween_property(mi, "scale", Vector3(0.5, h, 0.5), 0.08).set_delay(0.05 * r / radius).set_ease(Tween.EASE_OUT)
		t.tween_property(mi, "scale", Vector3(0.2, 0.02, 0.2), 0.3).set_delay(0.06).set_ease(Tween.EASE_IN)
		t.tween_callback(mi.queue_free)
	_remains(parent, at, radius, PALE)


# --- Guns ------------------------------------------------------------------------------------------

## Sparks stretched along their flight (thin bars aligned to velocity): fast and long at first, they
## shrink to dots as they slow (Rossell: "elongated, then a dot" says speed and power). Bars, not
## flat quads, so they read from the steep game camera.
static func _spark_bars(amount: int, life: float, length: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 1.0
	p.emitting = false
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY
	var bm := BoxMesh.new()
	bm.size = Vector3(0.035, length, 0.035)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	bm.material = mat
	p.draw_pass_1 = bm
	p.process_material = ParticleProcessMaterial.new()
	var pm: ParticleProcessMaterial = p.process_material
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1.0))
	shrink.add_point(Vector2(0.5, 0.55))
	shrink.add_point(Vector2(1, 0.12))
	var ct := CurveTexture.new()
	ct.curve = shrink
	pm.scale_curve = ct
	pm.damping_min = 4.0
	pm.damping_max = 7.0
	return p


## A muzzle flash: a bright core and a cone of sparks thrown along the shot.
static func muzzle(parent: Node, at: Vector3, dir: Vector3, color: Color, big: bool = true) -> void:
	if not enabled or parent == null:
		return
	flash(parent, at, color, 0.9 if big else 0.55, 0.1)
	var p := _spark_bars(14 if big else 9, 0.32, 0.34 if big else 0.26)
	var pm: ParticleProcessMaterial = p.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINT
	pm.direction = dir.normalized()
	pm.spread = (22.0 if big else 30.0) * randf_range(0.8, 1.25)   # a different fan each time
	pm.initial_velocity_min = 5.0
	pm.initial_velocity_max = 12.0 * randf_range(0.85, 1.15)
	pm.gravity = Vector3(0, -3.0, 0)
	pm.color_ramp = GroundFx._ramp([Color(1, 1, 0.9, 1), Color(color, 0.8), Color(color, 0.0)])
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)


## Where a ricochet strikes: a flash, a fan of sparks thrown along the way it leaves, and a ring.
static func ricochet_spark(parent: Node, at: Vector3, leave_dir: Vector3) -> void:
	if not enabled or parent == null:
		return
	flash(parent, at, Color(1.0, 0.95, 0.7), 0.7, 0.1)
	muzzle(parent, at, leave_dir, Color(1.0, 0.85, 0.45), false)
	RewardFx.ring(parent, Vector3(at.x, at.y - 0.85, at.z), GOLD, 0.8, 0.2)


# --- Blast specials --------------------------------------------------------------------------------

## A bomblet burst: a flash, a few sparks and a small puff of smoke.
static func bomblet(parent: Node, at: Vector3, radius: float) -> void:
	if not enabled or parent == null:
		return
	flash(parent, at + Vector3(0, 0.3, 0), GOLD, radius * 0.9, 0.12)
	RewardFx.ring(parent, at, GOLD, radius * 1.3, 0.25)
	RewardFx.burst(parent, at + Vector3(0, 0.2, 0), GOLD, 8, 4.0, 0.5)


## The second burst: a taller column of light and a wide shock ring (the first burst is the weapon's own).
static func afterburst(parent: Node, at: Vector3, radius: float, color: Color) -> void:
	if not enabled or parent == null:
		return
	flash(parent, at + Vector3(0, 0.4, 0), color, radius * 0.6, 0.2)
	RewardFx.column(parent, at, color, 2.6, radius * 0.35, 0.4)
	RewardFx.ring(parent, at, color.lightened(0.3), radius * 1.15, 0.35)
	RewardFx.burst(parent, at + Vector3(0, 0.2, 0), color, 14, 5.5, 0.7)


## A hard-edged teardrop (tip up) with a lighter core: a stylised flame tongue, not a soft blob.
static func flame_texture() -> ImageTexture:
	if _flame_tex == null:
		var w := 48
		var h := 72
		var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
		for y in h:
			var v := float(y) / (h - 1)            # 0 at the tip, 1 at the base
			var half := 0.46 * pow(sin(minf(v * 1.15, 1.0) * PI * 0.5), 0.9) * (1.0 - 0.18 * v)
			if v > 0.88:
				half *= sqrt(maxf(1.0 - (v - 0.88) / 0.12, 0.0))   # a round base
			for x in w:
				var u := (float(x) + 0.5) / w - 0.5
				var d := absf(u)
				var a := clampf((half - d) * w * 0.5, 0.0, 1.0)     # about a pixel of edge
				var core := clampf(1.0 - d / maxf(half, 0.001), 0.0, 1.0)
				var shade := lerpf(0.55, 1.0, core)                  # darker at the rim, bright at the core
				img.set_pixel(x, y, Color(shade, shade, shade, a))
		_flame_tex = ImageTexture.create_from_image(img)
	return _flame_tex


## Its tongues of flame alone, `amount` of them over a circle (the gloom keeps a few and lights them again and again).
static func flames(radius: float, amount: int) -> GPUParticles3D:
	var out := GroundFx._particles(amount, 0.65, 0.5, false)
	out.local_coords = false
	((out.draw_pass_1 as QuadMesh).material as StandardMaterial3D).albedo_texture = flame_texture()
	var pm: ParticleProcessMaterial = out.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius * 0.7
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 2.4
	pm.gravity = Vector3(0, 1.2, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	pm.angle_min = -14.0
	pm.angle_max = 14.0
	# Posterised: hard colour bands (core yellow, body orange, tip ember) read as stylised fire.
	var bands := Gradient.new()
	bands.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	bands.offsets = PackedFloat32Array([0.0, 0.25, 0.55, 0.85])
	bands.colors = PackedColorArray([Color(1.0, 0.68, 0.12, 0.95), Color(1.0, 0.4, 0.05, 0.9),
		Color(0.8, 0.22, 0.04, 0.75), Color(0.3, 0.12, 0.05, 0.4)])
	var band_tex := GradientTexture1D.new()
	band_tex.gradient = bands
	pm.color_ramp = band_tex
	var taper := Curve.new()
	taper.add_point(Vector2(0, 0.8))
	taper.add_point(Vector2(0.3, 1.0))
	taper.add_point(Vector2(1, 0.15))
	var tex := CurveTexture.new()
	tex.curve = taper
	pm.scale_curve = tex
	return out


## Ground fire: a flickering glow on the ground, tongues of flame that rise and curl, embers floating
## up. `life` is how long it burns (the pulses of the Burner's special). Warm orange, never red.
static func ground_fire(parent: Node, at: Vector3, radius: float, life: float) -> void:
	if not enabled or parent == null:
		return
	var glow_mat := _unshaded(Color(FLAME, 0.0), true)
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE * radius * 2.0
	var glow := _put(parent, disc, glow_mat, Vector3(at.x, at.y + 0.05, at.z))
	glow_mat.albedo_texture = GroundFx.soft_texture()
	var t := glow.create_tween()
	t.tween_property(glow_mat, "albedo_color:a", 0.5, 0.12)
	for k in 4:
		t.tween_property(glow_mat, "albedo_color:a", 0.25 + 0.2 * (k % 2), life / 5.0)
	t.tween_property(glow_mat, "albedo_color:a", 0.0, life * 0.25)
	t.tween_callback(glow.queue_free)
	var tongues := flames(radius, int(16 * life))
	parent.add_child(tongues)
	tongues.global_position = Vector3(at.x, at.y + 0.1, at.z)
	tongues.emitting = true
	# Smoke: a few dim grey puffs drifting up above the flames.
	var smoke := GroundFx._particles(int(5 * life), 1.2, 0.8, false)
	smoke.local_coords = false
	var sm: ParticleProcessMaterial = smoke.process_material
	sm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	sm.emission_sphere_radius = radius * 0.5
	sm.direction = Vector3.UP
	sm.spread = 15.0
	sm.initial_velocity_min = 0.8
	sm.initial_velocity_max = 1.6
	sm.scale_min = 0.8
	sm.scale_max = 1.5
	sm.color_ramp = GroundFx._ramp([Color(0.25, 0.22, 0.2, 0.0), Color(0.3, 0.27, 0.24, 0.3), Color(0.3, 0.27, 0.24, 0.0)])
	parent.add_child(smoke)
	smoke.global_position = Vector3(at.x, at.y + 0.5, at.z)
	smoke.emitting = true
	var embers := GroundFx.sparks(Vector3(radius * 0.6, 0.1, radius * 0.6), int(8 * life))
	embers.local_coords = false
	parent.add_child(embers)
	embers.global_position = Vector3(at.x, at.y + 0.2, at.z)
	embers.emitting = true
	# Stop making flames after `life`; free them once the last has died.
	var timer := tongues.get_tree().create_timer(life)
	var flames_ref: WeakRef = weakref(tongues)
	var smoke_ref: WeakRef = weakref(smoke)
	var embers_ref: WeakRef = weakref(embers)
	timer.timeout.connect(func():
		var fl_n = flames_ref.get_ref()
		if fl_n != null:
			fl_n.emitting = false
			fl_n.get_tree().create_timer(1.0).timeout.connect(fl_n.queue_free)
		var sm_n = smoke_ref.get_ref()
		if sm_n != null:
			sm_n.emitting = false
			sm_n.get_tree().create_timer(1.5).timeout.connect(sm_n.queue_free)
		var em_n = embers_ref.get_ref()
		if em_n != null:
			em_n.emitting = false
			em_n.get_tree().create_timer(1.0).timeout.connect(em_n.queue_free))
