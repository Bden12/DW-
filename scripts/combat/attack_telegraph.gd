class_name AttackTelegraph
extends Node3D
## A ground decal that fills up, then fires `landed` (GDD 03: telegraphed = unblockable, move out).

signal landed(center: Vector3, radius: float)

var radius: float = 2.0
var duration: float = 1.0
var _t: float = 0.0
var _fill: MeshInstance3D


static func circle(parent: Node, center: Vector3, p_radius: float, p_duration: float) -> AttackTelegraph:
	var t := AttackTelegraph.new()
	t.radius = p_radius
	t.duration = p_duration
	parent.add_child(t)
	t.global_position = Vector3(center.x, 0.03, center.z)
	return t


func _ready() -> void:
	add_child(_disc(radius, Color(1, 0.08, 0.05, 0.38), 0.0))
	_fill = _disc(radius, Color(1, 0.2, 0.05, 0.75), 0.01)
	_fill.scale = Vector3(0.01, 1, 0.01)
	add_child(_fill)


func _process(delta: float) -> void:
	_t += delta
	var k := clampf(_t / duration, 0.01, 1.0)
	_fill.scale = Vector3(k, 1, k)
	if _t >= duration:
		landed.emit(global_position, radius)
		queue_free()


func _disc(r: float, color: Color, y: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = 0.02
	m.mesh = c
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	m.position.y = y
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m
