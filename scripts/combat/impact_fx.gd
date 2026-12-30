class_name ImpactFx
extends RefCounted
## Hit sparks (docs/art/README.md §7): a burst of short streaks at the point of contact, flying
## out along the blow and fading fast. They're plain unshaded quads (no glow: that's for aether),
## and they freeze with everything else during hitstop. A burst's streaks are one MultiMesh (step 613):
## two draws a burst, however many streaks.
##   burst(...)          anything that breaks, lands or pops
##   contact(...)        a weapon's blow on a body: on the near surface, already open when the pause holds it

const LIFE := 0.16
const FLASH_LIFE := 0.1
const OPEN := 0.4          # a contact burst starts this far through its flight, so the pause shows it spread
const CONTACT_SPREAD := 1.6   # rad to each side of the way back: off the surface and out along it
const SKIN := 0.05         # m: how far off the surface a contact burst sits
const NOSE := 0.35         # m: and never nearer the attacker than this (a boss's reach can take you in)
const STAR := 1.15         # m across, for a blow of size 1
const CHEST := 0.9         # m up a body of scale 1
const CHEST_MAX := 1.3     # m: a big body is struck at the height the weapon swings, not at its own chest

static var _mat: StandardMaterial3D
static var _streak: BoxMesh
static var _ball: SphereMesh
static var _star: QuadMesh
static var _star_mat: StandardMaterial3D


static func burst(parent: Node, at: Vector3, dir: Vector3, color: Color, count: int = 6) -> void:
	_make(parent, at, dir, color, count, 1.0, 1.1, 0.0)


## A blow from `from` landing on a body at `body` (its feet) with this hit radius and scale. `size` follows the weapon's weight
## (PlayerController.blow_size). The streaks fly back off the surface and out to the sides, never into the body.
static func contact(parent: Node, from: Vector3, body: Vector3, radius: float, tall: float, color: Color, count: int, size: float) -> void:
	var back := from - body
	back.y = 0.0
	_make(parent, contact_point(from, body, radius, tall), back, color, count, size, CONTACT_SPREAD, OPEN)


## Where a blow from `from` meets that body: the side facing the attacker, and always between the two.
static func contact_point(from: Vector3, body: Vector3, radius: float, tall: float) -> Vector3:
	var back := from - body
	back.y = 0.0
	var gap := back.length()
	var out := clampf(radius + SKIN, 0.0, maxf(gap - NOSE, 0.0))
	return body + (back / gap * out if gap > 0.01 else Vector3.ZERO) + Vector3(0, minf(CHEST * tall, CHEST_MAX), 0)


## `spread`: how far to each side of `dir` the streaks fan (rad); `open`: how far through its flight it starts (0..1).
static func _make(parent: Node, at: Vector3, dir: Vector3, color: Color, count: int, size: float, spread: float, open: float) -> void:
	if parent == null or not parent.is_inside_tree() or count <= 0:
		return
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.vertex_color_use_as_albedo = true
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_streak = BoxMesh.new()
		_streak.size = Vector3(0.07, 0.07, 0.55)
		_ball = SphereMesh.new()
		_ball.radius = 0.5
		_ball.height = 1.0
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = at
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _streak
	mm.instance_count = count
	var outs := ways(dir, count, size, spread)
	var streaks := MultiMeshInstance3D.new()
	streaks.multimesh = mm
	streaks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	streaks.custom_aabb = AABB(Vector3.ONE * -1.6 * size, Vector3.ONE * 3.2 * size)
	var m := _mat.duplicate() as StandardMaterial3D
	m.albedo_color = color
	streaks.material_override = m
	root.add_child(streaks)
	var fly := func(u: float) -> void: _pose(mm, outs, size, u)
	fly.call(open)
	var tw := root.create_tween().set_parallel(true)
	tw.tween_method(fly, open, 1.0, LIFE * (1.0 - open))
	tw.tween_property(m, "albedo_color:a", 0.0, LIFE * (1.0 - open))
	# A flash at the point of contact: a ball for a burst, a sharp star for a weapon's blow (step 618).
	var f := MeshInstance3D.new()
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fm: StandardMaterial3D
	if open > 0.0:
		f.mesh = _star_quad()
		fm = _star_mat.duplicate() as StandardMaterial3D
		fm.albedo_color = Color(color.lerp(Color.WHITE, 0.6), 1.0)
		f.scale = Vector3.ONE * STAR * size
		tw.tween_property(f, "scale", Vector3.ONE * STAR * 0.5 * size, FLASH_LIFE).set_ease(Tween.EASE_IN)
	else:
		f.mesh = _ball
		fm = _mat.duplicate() as StandardMaterial3D
		fm.albedo_color = Color(1, 1, 1, 0.8)
		f.scale = Vector3.ONE * 0.25 * size
		tw.tween_property(f, "scale", Vector3.ONE * 0.7 * size, FLASH_LIFE).set_ease(Tween.EASE_OUT)
	f.material_override = fm
	root.add_child(f)
	tw.tween_property(fm, "albedo_color:a", 0.0, FLASH_LIFE)
	var done := root.create_tween()
	done.tween_interval(0.25)
	done.tween_callback(root.queue_free)


## The star: a quad that faces the camera, with four thin points painted once.
static func _star_quad() -> QuadMesh:
	if _star == null:
		_star = QuadMesh.new()
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				img.set_pixel(x, y, Color(1, 1, 1, star_alpha(Vector2(x - 31.5, y - 31.5) / 32.0)))
		_star_mat = StandardMaterial3D.new()
		_star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_star_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_star_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_star_mat.billboard_keep_scale = true
		_star_mat.albedo_texture = ImageTexture.create_from_image(img)
	return _star


## How solid the star is at `p` (-1..1 from its middle): four points along the diagonals, nothing at the corners of its quad.
static func star_alpha(p: Vector2) -> float:
	var q := p.rotated(PI * 0.25).abs()
	var edge := sqrt(q.x) + sqrt(q.y)          # an astroid: its points are thin and its sides hollow
	return 1.0 - smoothstep(0.82, 0.98, edge)


## Each streak's way out and how far it flies: fanned round the blow's direction, mostly sideways and up.
static func ways(dir: Vector3, count: int, size: float, spread: float) -> Array[Vector3]:
	var outs: Array[Vector3] = []
	for i in count:
		var a := (float(i) / maxf(count - 1, 1) - 0.5) * 2.0 * spread + randf_range(-0.2, 0.2)
		var out := dir.rotated(Vector3.UP, a) + Vector3(0, randf_range(0.1, 0.8), 0)
		outs.append(out.normalized() * randf_range(0.6, 1.1) * size)
	return outs


static func _pose(mm: MultiMesh, outs: Array[Vector3], size: float, u: float) -> void:
	for i in outs.size():
		mm.set_instance_transform(i, streak_at(outs[i], size, u))


## A streak at `u` (0..1) of its flight: out fast then slowing, thinning and shortening as it goes.
static func streak_at(out: Vector3, size: float, u: float) -> Transform3D:
	var way := out.normalized()
	var s := Vector3.ONE.lerp(Vector3(0.3, 0.3, 0.05), u) * size
	var b := Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT)
	return Transform3D(b * Basis.from_scale(s), out * (1.0 - pow(1.0 - u, 3.0)))
