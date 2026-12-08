class_name AttackTelegraph
extends Node3D
## A ground decal that fills up, then fires `landed` (GDD 03: telegraphed = unblockable, move out).
## Shapes: circle (center + radius) and line (start + direction + length + width).

signal landed(center: Vector3, radius: float)

enum Shape { CIRCLE, LINE }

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
var _t: float = 0.0
var _fill: MeshInstance3D


static func circle(parent: Node, center: Vector3, p_radius: float, p_duration: float,
		p_color: Color = DANGER) -> AttackTelegraph:
	var t := AttackTelegraph.new()
	t.radius = p_radius
	t.duration = p_duration
	t.color = p_color
	parent.add_child(t)
	t.global_position = Vector3(center.x, 0.03, center.z)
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
	t.global_position = Vector3(start.x, 0.03, start.z)
	t.rotation.y = atan2(-t.direction.x, -t.direction.z)
	return t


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
	if shape == Shape.CIRCLE:
		add_child(_disc(radius, Color(color, 0.38), 0.0))
		_fill = _disc(radius, Color(color.lightened(0.15), 0.75), 0.01)
		_fill.scale = Vector3(0.01, 1, 0.01)
	else:
		add_child(_strip(1.0, Color(color, 0.38), 0.0))
		_fill = _strip(1.0, Color(color.lightened(0.15), 0.75), 0.01)
		_fill.scale = Vector3(1, 1, 0.01)
	add_child(_fill)


func _process(delta: float) -> void:
	_t += delta
	var k := clampf(_t / duration, 0.01, 1.0)
	_fill.scale = Vector3(k, 1, k) if shape == Shape.CIRCLE else Vector3(1, 1, k)
	if _t >= duration:
		landed.emit(global_position, radius if shape == Shape.CIRCLE else length)
		queue_free()


func _material(c: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat


func _disc(r: float, c: Color, y: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = r
	cyl.bottom_radius = r
	cyl.height = 0.02
	m.mesh = cyl
	m.material_override = _material(c)
	m.position.y = y
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## A strip that grows from the start point (local -Z is forward).
func _strip(_k: float, c: Color, y: float) -> MeshInstance3D:
	var pivot := MeshInstance3D.new()   # scaled along Z from the start point
	var inner := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(width, 0.02, length)
	inner.mesh = box
	inner.material_override = _material(c)
	inner.position = Vector3(0, y, -length * 0.5)
	inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(inner)
	return pivot
