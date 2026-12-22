class_name AttackTelegraph
extends Node3D
## A ground decal that fills up, then fires `landed` (GDD 03: telegraphed = unblockable, move out).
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


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # posed every rendered frame in _process: interpolating would smear it
	# One flat shape (GroundFx): a faint base, a fill growing from the centre (a line: from its
	# start) with a bright front, and a held rim. The hit lands when the fill touches the rim.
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
	if _t >= duration:
		landed.emit(global_position, length if shape == Shape.LINE else radius)
		queue_free()
