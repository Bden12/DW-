class_name RootPillar
extends StaticBody3D
## A root-bound pillar of the Gloam Matriarch's arena (step 391; GDD 18): a leaning stone post strangled by thick roots. It
## stops her tongue and shots. When her tongue wraps one she hauls on it: it cracks (`strain`), then comes down on her
## (`fall_toward`) and is gone for the rest of the fight, a stump and rubble left behind. `stand` puts it back (a retry).
## Its origin is on the floor; the collision box is the one the plain pillars had (GloamMatriarch.PILLAR_SIZE).

const GROUP := &"gm_pillars"
const FALL_ANGLE := 1.3       # radians: short of flat, it lies on what it hit
const LIE_TIME := 2.2         # how long it lies there before the mud takes it
const SINK_TIME := 1.4

var index := 0
var standing := true
var size := Vector3(2.4, 5.0, 2.4)
var _hinge: Node3D            # everything that falls
var _shape: CollisionShape3D
var _tw: Tween


static func make(at: Vector3, p_size: Vector3, p_index: int, stone: Material, root_color: Color) -> RootPillar:
	var p := RootPillar.new()
	p.index = p_index
	p.size = p_size
	p.position = Vector3(at.x, 0.0, at.z)
	p._build(stone, root_color)
	return p


func _build(stone: Material, root_color: Color) -> void:
	add_to_group(GROUP)
	_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	_shape.shape = box
	_shape.position.y = size.y * 0.5
	add_child(_shape)
	_hinge = Node3D.new()
	add_child(_hinge)
	var rng := RandomNumberGenerator.new()
	rng.seed = 391 + index
	var r := size.x * 0.5
	# The post: an uneven column, waisted in the middle, broken off at the top.
	var post := SurfaceTool.new()
	post.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []
	var radii := []
	for i in 9:
		var k := i / 8.0
		pts.append(Vector3(sin(k * 3.0 + index) * 0.12, size.y * k, cos(k * 2.3 + index) * 0.12))
		radii.append(r * (0.92 - 0.2 * sin(k * PI) + rng.randf_range(-0.05, 0.05)))
	_tube(post, pts, radii, 10, true)
	_add(post, stone, _hinge)
	# The roots: splayed on the floor, winding up the post and over its top.
	var roots := SurfaceTool.new()
	roots.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in 5:
		var a0 := TAU * n / 5.0 + rng.randf_range(-0.25, 0.25)
		var turn := rng.randf_range(0.7, 1.5) * (1.0 if n % 2 == 0 else -1.0)
		var top := rng.randf_range(0.75, 1.08)
		var rp := []
		var rr := []
		for i in 15:
			var k := i / 14.0
			var out := r * (0.86 - 0.16 * sin(k * PI)) + 1.0 * pow(1.0 - k, 6.0)
			var a := a0 + turn * k * 2.2
			rp.append(Vector3(sin(a) * out, size.y * top * k, cos(a) * out))
			rr.append(lerpf(0.34, 0.1, k) * rng.randf_range(0.85, 1.15))
		_tube(roots, rp, rr, 6, true)
	_add(roots, EnvMaterials.bark(root_color), _hinge)
	# The stump that stays when the rest is gone.
	var stump := SurfaceTool.new()
	stump.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tube(stump, [Vector3(0, -0.2, 0), Vector3(0, 0.22, 0), Vector3(0.05, 0.34, 0.05)], [r * 1.02, r * 0.95, r * 0.6], 9, true)
	_add(stump, stone, self)


func _add(st: SurfaceTool, mat: Material, to: Node3D) -> void:
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	to.add_child(m)


## A tube along `pts` (y mostly up) with a ring of `sides` at each point.
static func _tube(st: SurfaceTool, pts: Array, radii: Array, sides: int, cap: bool) -> void:
	var rings := []
	for i in pts.size():
		var t: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var u := t.cross(Vector3.FORWARD if absf(t.z) < 0.9 else Vector3.RIGHT).normalized()
		var v := t.cross(u)
		var ring := []
		for s in sides:
			var a := TAU * s / sides
			ring.append(pts[i] + (u * cos(a) + v * sin(a)) * float(radii[i]))
		rings.append(ring)
	for i in rings.size() - 1:
		for s in sides:
			var s2 := (s + 1) % sides
			for p in [rings[i][s], rings[i + 1][s], rings[i + 1][s2], rings[i][s], rings[i + 1][s2], rings[i][s2]]:
				st.add_vertex(p)
	if cap:
		var last: Array = rings[-1]
		for s in sides:
			for p in [pts[-1], last[(s + 1) % sides], last[s]]:
				st.add_vertex(p)


## Her tongue is round it and she is pulling: it shudders and sheds chips for `seconds`.
func strain(toward: Vector3, seconds: float) -> void:
	if not is_inside_tree():
		return
	_stop()
	_tw = create_tween()
	_tw.tween_method(func(k: float):
		_lean(toward, 0.09 * k * k + 0.018 * sin(k * 60.0)), 0.0, 1.0, seconds)
	Sfx.play("roots_creak", global_position + Vector3(0, 2.0, 0), 4.0, 0.6)
	Sfx.play("slab_crack", global_position + Vector3(0, 1.0, 0), 0.0, 0.7)
	ImpactFx.burst(get_parent(), global_position + Vector3(0, 2.4, 0), toward - global_position, Color(0.5, 0.42, 0.3), 12)


## It comes down toward `at` over `seconds`, lies a moment, and the mud takes it. Its collision goes at once: what the
## fall hurts is the boss's business (her red lane).
func fall_toward(at: Vector3, seconds: float) -> void:
	standing = false
	_shape.set_deferred("disabled", true)
	if not is_inside_tree():
		_hinge.visible = false
		return
	_stop()
	# The tongue tears it off its stump: it comes down toward her and its top end lands on her back (her body holds it up).
	var gap := at - global_position
	gap.y = 0.0
	var drag := gap.normalized() * maxf(gap.length() - size.y * 0.8, 0.0)
	_tw = create_tween()
	_tw.tween_method(func(k: float):
		_lean(at, lerpf(0.09, FALL_ANGLE, k))
		_hinge.position = drag * k + Vector3(0, 1.7 * k, 0), 0.0, 1.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_interval(LIE_TIME)
	_tw.tween_property(_hinge, "position:y", -3.0, SINK_TIME).set_ease(Tween.EASE_IN)
	_tw.tween_callback(func(): _hinge.visible = false)


## Back up, whole (a retry starts with all four).
func stand() -> void:
	_stop()
	standing = true
	_shape.set_deferred("disabled", false)
	_hinge.transform = Transform3D.IDENTITY
	_hinge.visible = true


func _lean(toward: Vector3, angle: float) -> void:
	var d := toward - global_position
	d.y = 0.0
	if d.length() > 0.05:
		_hinge.basis = Basis(Vector3.UP.cross(d.normalized()).normalized(), angle)


func _stop() -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = null
