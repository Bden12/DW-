class_name TitleFilm
extends EvolutionStage
## A short film for the title screen left alone (step 551, GDD 15 "Title films"): the evolution films' stage with a cast and places of
## its own. A falling aether shard runs through all of them, and each ends white, as the logo comes back.
##   TitleDuel   Showdown: Cindrel and a Warcaller among standing stones, under a huge moon
##   TitleRun    The Long Run: one run through the four regions, a different form in each
##   TitleBelow  What Waits Below: a shard falls through the world, past its four sleeping masters
## The beats are consts, read by tools/audio/title_score.py: bake the sound track again after moving one.
## Bodies may travel: shots are written round `anchor`, which the film moves with whoever it follows.

const AQUA := Color(0.45, 0.9, 1.0)

var anchor := Vector3.ZERO
var _places := {}                  # name -> Node3D: only one is shown at a time


func _cast_forms(_from: CreatureFormDef, _to: CreatureFormDef, _coat: Color) -> void:
	name_at = INF
	flash_color = Color(0.86, 0.96, 1.0)
	stone.visible = false


func _place_camera(delta: float) -> void:
	super(delta)
	camera.position += anchor
	dome.position = Vector3(camera.position.x, 0.0, camera.position.z)


# --- The cast -----------------------------------------------------------------------------------------

## An enemy or boss in the flesh, `size` times its model.
func beast(kind: String, size := 1.0) -> Actor:
	var d := SliceContent.enemy_data(kind)
	var a := _enter(ModelLibrary.build(ModelLibrary.id_for(kind), d.color, d.element))
	a.scale = Vector3.ONE * size
	return a


func hero(form: CreatureFormDef, family := "") -> Actor:
	var a := cast(form, Color.WHITE)
	if family != "":
		var w := SliceContent.weapon(family)
		var held := ModelLibrary.weapon_shape(w)
		a.model.hold(held)
		a.set_meta(&"weapon", held)
		if MoveSets.of(family).get("dual", false):
			a.model.hold_off(ModelLibrary.weapon_shape(w))
	return a


## Puts a body somewhere, turned to look along `toward` (flat), moving at `speed` that way (legs follow).
func put(a: Actor, at: Vector3, toward: Vector3, speed := 0.0) -> void:
	a.position = at
	var f := Vector3(toward.x, 0.0, toward.z).normalized()
	a.rotation.y = atan2(-f.x, -f.z)
	a.velocity = f * speed


## A runner whose feet land `every` seconds at `speed`: with the footfalls of the score. Call it at a cut: a foot lands right then.
func in_step(a: Actor, speed: float, every: float) -> void:
	var m := a.model
	m.run_swing = maxf(m.run_swing, 0.5) if m.run_duty < 0.2 else m.run_swing
	var sweep := 2.0 * m.legs[0].position.y * a.scale.y * sin(m.run_swing)
	m.run_duty = clampf(sweep / (2.0 * speed * every), 0.12, 0.4)
	m.legs_run_on = true
	m.in_stride(speed)


## A hop from `a` to `b`, `high` at the top.
static func arc(a: Vector3, b: Vector3, high: float, u: float) -> Vector3:
	return a.lerp(b, u) + Vector3(0, 4.0 * high * u * (1.0 - u), 0)


## An aether shard: a long cut crystal with a light in it and a tail of motes. Meta "light" is its lamp.
func shard(size: float, energy: float, reach: float, tail := 90) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.35, 0.75, 0.95)
	m.roughness = 0.15
	m.emission_enabled = true
	m.emission = Color(0.3, 0.8, 1.0)
	m.emission_energy_multiplier = 1.3
	m.vertex_color_use_as_albedo = true
	var body := _mesh(_crystal(), m, Vector3.ZERO, n)
	body.scale = Vector3.ONE * size
	body.rotation.z = 0.3
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.set_meta(&"body", body)
	var lamp := OmniLight3D.new()
	lamp.light_color = AQUA
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.omni_attenuation = 1.2
	n.add_child(lamp)
	n.set_meta(&"light", lamp)
	if tail > 0:
		var p := GroundFx._particles(tail, 1.1, 0.16 * maxf(size, 0.5), true)
		var pm: ParticleProcessMaterial = p.process_material
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.18 * size
		pm.spread = 180.0
		pm.initial_velocity_min = 0.05
		pm.initial_velocity_max = 0.5
		pm.gravity = Vector3.ZERO
		pm.scale_min = 0.4
		pm.scale_max = 1.4
		pm.color_ramp = GroundFx._ramp([Color(0.9, 1.0, 1.0, 1.0), Color(AQUA, 0.8), Color(0.2, 0.5, 1.0, 0.0)])
		p.explosiveness = 0.0
		_add(p, Vector3.ZERO, n)
		p.emitting = true
	return n


static func _crystal() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var top := Vector3(0.05, 1.05, 0)
	var foot := Vector3(-0.04, -1.1, 0)
	var ring := []
	for i in 6:
		var a := TAU * i / 6.0
		ring.append(Vector3(cos(a) * 0.32, 0.22 + 0.1 * (i % 2), sin(a) * 0.3))
	for i in 6:
		var p: Vector3 = ring[i]
		var q: Vector3 = ring[(i + 1) % 6]
		var shade := 0.6 + 0.4 * absf(cos(i * 1.3))
		st.set_color(Color(shade, shade, shade))
		for v in [top, q, p, foot, p, q]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()


# --- Places -------------------------------------------------------------------------------------------

func place(id: String) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.visible = false
	_places[id] = n
	return n


## Cuts to a place: it alone is shown, in its own light (`mood`).
func go_to(id: String, look: Dictionary) -> void:
	for k in _places:
		_places[k].visible = k == id
	mood(look)


## The light of a place. key / rim: [colour, comes from, energy]; sky: evolve_sky's own names; fog: [colour, density]; air: [colour, energy].
func mood(look: Dictionary) -> void:
	for k in look.get("sky", {}):
		sky.set_shader_parameter(StringName(k), look.sky[k])
	key.light_color = look.key[0]
	aim(key, look.key[1], look.key[2])
	rim.light_color = look.rim[0]
	aim(rim, look.rim[1], look.rim[2])
	env.fog_light_color = look.fog[0]
	env.fog_density = look.fog[1]
	env.ambient_light_color = look.air[0]
	env.ambient_light_energy = look.air[1]
	key.directional_shadow_max_distance = look.get("shadow", 45.0)


## Open ground in a region's own colours.
func ground_of(parent: Node3D, theme: Dictionary, size := Vector2(180, 180), path := 0.0) -> void:
	var p := PlaneMesh.new()
	p.size = size
	_mesh(p, EnvMaterials.ground(theme.grass, theme.dry, theme.earth, theme.sand, null, Rect2(), path, theme.get("wet", 0.0)), Vector3.ZERO, parent)


## Many copies of one mesh. `tints` (optional) are theme colours, one per copy.
func many(parent: Node3D, mesh: Mesh, mat: Material, xfs: Array, tints := [], shadow := true) -> void:
	if mesh == null or xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not tints.is_empty()
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		if not tints.is_empty():
			mm.set_instance_color(i, (tints[i % tints.size()] as Color).srgb_to_linear())
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(inst)


## `n` spots in a strip: x between `x0` and `x1` on both sides of the lane, z between `z0` and `z1`, scaled by `s0`..`s1`.
func strip(n: int, x0: float, x1: float, z0: float, z1: float, s0: float, s1: float) -> Array:
	var out := []
	for i in n:
		var x := _rng.randf_range(x0, x1) * (1.0 if _rng.randf() < 0.5 else -1.0)
		var s := _rng.randf_range(s0, s1)
		out.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.9, 1.15), s)),
			Vector3(x, 0.0, lerpf(z0, z1, (i + _rng.randf()) / n))))
	return out


func trees(parent: Node3D, theme: Dictionary, kinds: Array, spots: Array) -> void:
	for k in kinds.size():
		var mine := []
		for i in range(k, spots.size(), kinds.size()):
			mine.append(spots[i])
		many(parent, FieldKit.part(kinds[k], "bark"), EnvMaterials.bark(theme.bark), mine)
		many(parent, FieldKit.part(kinds[k], "leaf"), EnvMaterials.foliage(Color.WHITE, 0.03), mine, theme.leaves)


func grass(parent: Node3D, tint: Color, spots: Array) -> void:
	for k in FieldKit.TUFTS.size():
		var mine := []
		for i in range(k, spots.size(), FieldKit.TUFTS.size()):
			mine.append(spots[i])
		many(parent, FieldKit.part(FieldKit.TUFTS[k], "grass"), EnvMaterials.foliage(Color.WHITE, 0.14, 0.85), mine,
			[tint, tint.lightened(0.12), tint.darkened(0.12)], false)


# --- Blows --------------------------------------------------------------------------------------------

## A blade's path left on the air: a crescent that sweeps round `at` (facing `yaw`, tilted by `tilt`) and is gone.
func slash(at: Vector3, yaw: float, tilt: float, color: Color, r := 1.7, left := true) -> void:
	var m := FinisherFx._unshaded(Color(color, 0.0), true)
	var mi := _mesh(FinisherFx.arc_strip(r * 0.62, r, 62.0), m, at)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var side := 1.0 if left else -1.0
	over(0.3, func(u: float):
		mi.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt) * Basis(Vector3.UP, side * lerpf(-1.3, 0.9, 1.0 - pow(1.0 - u, 3.0)))
		m.albedo_color = Color(color, 0.9 * sin(minf(u * 2.6, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.35, 1.0, u)))
		if u >= 1.0:
			mi.queue_free())


## A shot: a bar of light from `a` to `b` that thins and is gone.
func bolt(a: Vector3, b: Vector3, color: Color, width := 0.07) -> void:
	var m := FinisherFx._unshaded(Color(color * 2.0, 0.95), true)
	var box := BoxMesh.new()
	box.size = Vector3(1, 1, a.distance_to(b))
	var mi := _mesh(box, m, (a + b) * 0.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.look_at_from_position((a + b) * 0.5, b, Vector3.UP)
	over(0.16, func(u: float):
		mi.scale = Vector3(width * (1.0 - u), width * (1.0 - u), 1.0)
		if u >= 1.0:
			mi.queue_free())


## A light that jumps up and dies away.
func glint(at: Vector3, color: Color, energy: float, reach := 9.0, secs := 0.45) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.omni_range = reach
	l.position = at
	add_child(l)
	over(secs, func(u: float):
		l.light_energy = energy * pow(1.0 - u, 2.0)
		if u >= 1.0:
			l.queue_free())
