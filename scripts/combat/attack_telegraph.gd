class_name AttackTelegraph
extends Node3D
## A ground decal that fills up, then fires `landed` (GDD 03: telegraphed = unblockable, move out, or parry).
## Shapes: circle (center + radius), line (start + direction + length + width) and cone
## (apex + direction + radius + angle).

signal landed(center: Vector3, radius: float)

enum Shape { CIRCLE, LINE, CONE }

const DANGER := Color(1, 0.08, 0.05)
const BUFF := Color(0.35, 0.55, 1.0)
const SPAWN := Color(0.6, 0.3, 1.0)

var shape: Shape = Shape.CIRCLE
var radius: float = 2.0
var length: float = 10.0
var width: float = 1.6
var direction: Vector3 = Vector3.FORWARD
var duration: float = 1.0
var color: Color = DANGER
var angle_degrees: float = 90.0
var _t: float = 0.0
var _fill: MeshInstance3D
var _rim: MeshInstance3D
## Readability (GDD 21 R2). Each telegraph's fill is drawn at its own height and draw order with
## depth writing on, so where fills overlap only the first shows (one fill's strength, never a
## solid red patch). Its rim and bright front are a second layer above all fills, so every one
## keeps its own outline, and the rim flashes brighter for the last FLASH_TIME before it lands.
const FLASH_TIME := 0.25
const LAYERS := 64
static var _serial := 0
## Step 563, "parry now": while a red circle covers a player, its last CUE_TIME closes a white ring on their feet, with a tick (circles
## landing together tick once). Step 651: 0.45 s (was 0.25, no time to answer it): press as you hear it; the four arrowheads
## come in once a press catches the blow (Tuning.PARRY_WINDOW). Never on a hazard:
## a circle whose hit no parry answers has `parry_cue` false (or the meta `no_parry`), and one a scene node other than an
## enemy waits on (a hazard, a death blast) is left out by itself (`parryable`).
const CUE_TIME := 0.45
const CUE_FROM := 2.0      # the ring's radius as it appears
const CUE_TO := 0.85       # and as the hit lands
var parry_cue := true
var _red_circle := false
var _cues := {}            # player -> its closing ring
var _ticked := false
static var _last_tick := -1000.0
const GROUP := &"telegraphs"


static func circle(parent: Node, center: Vector3, p_radius: float, p_duration: float,
		p_color: Color = DANGER) -> AttackTelegraph:
	var t := AttackTelegraph.new()
	t.radius = p_radius
	t.duration = p_duration
	t.color = p_color
	parent.add_child(t)
	WorldPos.place(t, Vector3(center.x, 0.03, center.z))
	return t


## A rectangle from `start` along `dir`. `landed` reports the start point and the length.
static func line(parent: Node, start: Vector3, dir: Vector3, p_length: float, p_width: float,
		p_duration: float, p_color: Color = DANGER) -> AttackTelegraph:
	var t := AttackTelegraph.new()
	t.shape = Shape.LINE
	t.length = p_length
	t.width = p_width
	t.direction = Vector3(dir.x, 0, dir.z).normalized()
	t.duration = p_duration
	t.color = p_color
	parent.add_child(t)
	WorldPos.place(t, Vector3(start.x, 0.03, start.z))
	t.rotation.y = atan2(-t.direction.x, -t.direction.z)
	return t


## A wedge from `apex` toward `dir`. `landed` reports the apex and the radius.
static func cone(parent: Node, apex: Vector3, dir: Vector3, p_radius: float, p_angle_degrees: float,
		p_duration: float, p_color: Color = DANGER) -> AttackTelegraph:
	var t := AttackTelegraph.new()
	t.shape = Shape.CONE
	t.radius = p_radius
	t.angle_degrees = p_angle_degrees
	t.direction = Vector3(dir.x, 0, dir.z).normalized()
	t.duration = p_duration
	t.color = p_color
	parent.add_child(t)
	WorldPos.place(t, Vector3(apex.x, 0.03, apex.z))
	t.rotation.y = atan2(-t.direction.x, -t.direction.z)
	return t


## 0 until the last FLASH_TIME before landing, then rising to 1.
static func flash_amount(remaining: float) -> float:
	return clampf(1.0 - remaining / FLASH_TIME, 0.0, 1.0)


static func point_in_cone(p: Vector3, apex: Vector3, dir: Vector3, r: float, p_angle_degrees: float,
		margin: float = 0.0) -> bool:
	var rel := Vector3(p.x - apex.x, 0, p.z - apex.z)
	if rel.length() > r + margin:
		return false
	if rel.length() < 0.5:
		return true
	var d := Vector3(dir.x, 0, dir.z).normalized()
	return rad_to_deg(d.angle_to(rel.normalized())) <= p_angle_degrees * 0.5


## True if `p` is inside a line telegraph (ignores height). Used for hit checks.
static func point_in_line(p: Vector3, start: Vector3, dir: Vector3, p_length: float, p_width: float,
		margin: float = 0.0) -> bool:
	var d := Vector3(dir.x, 0, dir.z).normalized()
	var rel := Vector3(p.x - start.x, 0, p.z - start.z)
	var along := rel.dot(d)
	if along < -margin or along > p_length + margin:
		return false
	var side := (rel - d * along).length()
	return side <= p_width * 0.5 + margin


static func point_in_circle(p: Vector3, center: Vector3, r: float, margin: float = 0.0) -> bool:
	return Vector2(p.x - center.x, p.z - center.z).length() <= r + margin


## Is this a red mark (not a friendly or a neutral one)?
func is_danger() -> bool:
	return color.is_equal_approx(SignalPalette.map_signal(DANGER))


## Its shape, kept apart from the node: a beam outlives the mark that warned of it.
func outline() -> Dictionary:
	return {"shape": shape, "o": global_position, "dir": direction, "len": length, "w": width, "r": radius, "ang": angle_degrees}


## Is `at` inside an `outline`, `margin` more than its edge?
static func inside(g: Dictionary, at: Vector3, margin: float) -> bool:
	var o: Vector3 = g.o
	match g.shape:
		Shape.LINE:
			return point_in_line(at, o, g.dir, g.len, g.w, margin)
		Shape.CONE:
			if point_in_cone(at, o, g.dir, g.r, g.ang, margin):
				return true
			var rel := Vector3(at.x - o.x, 0, at.z - o.z)
			if rel.length() > g.r + margin or rel.length() < 0.01:
				return false
			var over: float = (g.dir as Vector3).angle_to(rel.normalized()) - deg_to_rad(g.ang * 0.5)
			return over < PI * 0.5 and sin(maxf(over, 0.0)) * rel.length() < margin   # beside the wedge's edge
	return point_in_circle(at, o, g.r, margin)


func _ready() -> void:
	add_to_group(GROUP)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # posed every rendered frame in _process: interpolating would smear it
	# One flat shape (GroundFx): a faint base, a fill growing from the centre (a line: from its
	# start) with a bright front, and a held rim. The hit lands when the fill touches the rim.
	_red_circle = shape == Shape.CIRCLE and color.is_equal_approx(DANGER)
	color = SignalPalette.map_signal(color)   # the Colorblind palette's danger and safe
	var fill := Color(color.lightened(0.1), 0.32)
	var gshape := GroundFx.Shape.CIRCLE
	var size := Vector2(radius, radius)
	match shape:
		Shape.LINE:
			gshape = GroundFx.Shape.LINE
			size = Vector2(width * 0.5, length)
		Shape.CONE:
			gshape = GroundFx.Shape.WEDGE
	var k := _serial % LAYERS
	_serial += 1
	_fill = _layer(gshape, size, fill, 0, -k * 0.0002, k - LAYERS)
	_fill.material_override.shader = GroundFx.fill_shader()
	_rim = _layer(gshape, size, fill, 1, 0.02, 100)


func _layer(gshape: GroundFx.Shape, size: Vector2, fill: Color, layer: int, lift: float, priority: int) -> MeshInstance3D:
	var m := GroundFx.decal(gshape, GroundFx.Mode.FILL, size, color, fill, 0.1, lift)
	GroundFx.set_param(m, &"layer", layer)
	(m.material_override as ShaderMaterial).render_priority = priority
	if shape == Shape.CONE:
		GroundFx.set_param(m, &"angle", deg_to_rad(angle_degrees) * 0.5)
	add_child(m)
	return m


func _process(delta: float) -> void:
	_t += delta
	var p := clampf(_t / duration, 0.0, 1.0)
	GroundFx.set_param(_fill, &"progress", p)
	GroundFx.set_param(_rim, &"progress", p)
	GroundFx.set_param(_rim, &"flash", flash_amount(duration - _t))
	_update_cue(duration - _t)
	if _t >= duration:
		landed.emit(global_position, length if shape == Shape.LINE else radius)
		queue_free()


## Can a parry answer the blow this circle warns of?
func parryable() -> bool:
	if not _red_circle or not parry_cue or has_meta(&"no_parry"):
		return false
	for c in landed.get_connections():
		var owner_of: Object = (c.callable as Callable).get_object()
		if owner_of is Node and not owner_of is Enemy:
			return false
	return true


## Does the cue show for `pc` with `remaining` seconds to the hit?
func cue_for(pc: PlayerController, remaining: float) -> bool:
	if remaining <= 0.0 or remaining > CUE_TIME or pc == null or pc.is_dead() or not parryable():
		return false
	var at := pc.global_position
	return absf(at.y - global_position.y) < 4.0 and point_in_circle(at, global_position, radius, pc.telegraph_margin())


func _update_cue(remaining: float) -> void:
	if not _red_circle or remaining > CUE_TIME or not is_inside_tree():
		return
	for p in get_tree().get_nodes_in_group("players"):
		var pc := p as PlayerController
		if pc == null:
			continue
		var ring := _cues.get(pc) as Node3D
		if not cue_for(pc, remaining):
			if ring:
				ring.hide()
			continue
		if ring == null:
			ring = _make_cue()
			_cues[pc] = ring
			_tick(pc)
		ring.show()
		ring.global_position = pc.global_position + Vector3(0, 0.09, 0)
		var k := lerpf(CUE_TO, CUE_FROM, clampf(remaining / CUE_TIME, 0.0, 1.0))
		ring.scale = Vector3(k, 1.0, k)
		(ring.get_node("Now") as Node3D).visible = remaining <= Tuning.PARRY_WINDOW


func _tick(pc: PlayerController) -> void:
	var now := Sim.ms() / 1000.0
	if _ticked or now - _last_tick < Tuning.PARRY_CUE_GAP:
		return
	_ticked = true
	_last_tick = now
	Sfx.play("guard_up", pc.global_position + Vector3(0, 1.0, 0), -3.0, Tuning.PARRY_CUE_PITCH, true)


## A unit ring (radius 1) with four arrowheads pointing in: a shape of its own, white edged in red.
func _make_cue() -> Node3D:
	var root := Node3D.new()
	root.name = "ParryNow"
	root.top_level = true
	root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var white := _cue_paint(Color(1.0, 0.97, 0.92), 0.0)
	var edge := _cue_paint(color.darkened(0.15), -0.012)
	for layer in [[edge[0], 0.2, edge[1]], [white[0], 0.1, white[1]]]:
		var torus := TorusMesh.new()
		torus.inner_radius = 1.0 - layer[1] * 0.5
		torus.outer_radius = 1.0 + layer[1] * 0.5
		torus.rings = 48
		torus.ring_segments = 3
		var m := _cue_mesh(torus, layer[0])
		m.scale.y = 0.1
		m.position.y = layer[2]
		root.add_child(m)
	var now := Node3D.new()
	now.name = "Now"
	root.add_child(now)
	for i in 4:
		var turn := Basis(Vector3.UP, TAU * (i + 0.5) / 4.0)
		for layer in [[edge[0], 1.05, edge[1]], [white[0], 0.76, white[1]]]:
			var tri := _cue_mesh(_arrow(layer[1]), layer[0])
			tri.basis = turn
			tri.position = turn * Vector3(0, 0, 1.42) + Vector3(0, layer[2] + 0.004, 0)
			now.add_child(tri)
	add_child(root)
	return root


## One paint a colour, kept for good (step 577): made anew each time, its shader was compiled again on the very frame you parry (60 ms).
static var _paints := {}


static func _cue_paint(c: Color, lift: float) -> Array:
	if _paints.has(c):
		return [_paints[c], lift]
	var mat := StandardMaterial3D.new()
	_paints[c] = mat
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = c
	mat.disable_receive_shadows = true
	return [mat, lift]


static func _cue_mesh(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## A flat arrowhead about its own centre, pointing at -Z (toward the ring's middle).
static func _arrow(size: float) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0, -0.34) * size, Vector3(0.3, 0, 0.18) * size,
		Vector3(-0.3, 0, 0.18) * size])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
