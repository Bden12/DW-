class_name AlarmBox
extends Node3D
## The alarm box (step 227, plan row R3-09): a small breakable panel on a post. Any blow (melee, a round, a spell, a
## relic blast: the ShotBreak rule) breaks it, which ends a lockdown early and silences it for the rest of the trip.
signal broken_box(box: AlarmBox)

var broken := false
var _body: MeshInstance3D
var _mat: StandardMaterial3D


func _ready() -> void:
	add_to_group("breakables")
	add_to_group(ShotBreak.GROUP)
	LevelGeometry.box(self, Vector3(0, 0.6, 0), Vector3(0.3, 1.2, 0.3), Color(0.3, 0.34, 0.32))
	_body = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.8, 0.6, 0.4)
	_body.mesh = bm
	_body.position.y = 1.5
	_mat = StandardMaterial3D.new()
	_mat.emission_enabled = true
	_body.material_override = _mat
	add_child(_body)
	Interactable.label(self, "Alarm box", Color(1.0, 0.75, 0.4), 2.4, 34)
	_paint()


func _pos() -> Vector3:
	return global_position if is_inside_tree() else position


func _paint() -> void:
	var c := Color(0.35, 0.4, 0.4) if broken else Color(1.0, 0.7, 0.25)
	_mat.albedo_color = c.darkened(0.4)
	_mat.emission = c
	_mat.emission_energy_multiplier = 0.1 if broken else 1.3


func surface_distance(p: Vector3) -> float:
	var d := p - _pos()
	return maxf(Vector2(d.x, d.z).length() - 0.45, 0.0)


func hit_by_segment(from: Vector3, to: Vector3, pad: float) -> bool:
	if broken:
		return false
	var c := _pos()
	var seg := Vector2(to.x - from.x, to.z - from.z)
	var rel := Vector2(c.x - from.x, c.z - from.z)
	var t := clampf(rel.dot(seg) / maxf(seg.length_squared(), 0.0001), 0.0, 1.0)
	var y := lerpf(from.y, to.y, t) - c.y
	return (rel - seg * t).length() <= 0.45 + pad and y > -0.2 and y < 2.0


## A saved run laid back (step 411): smashed already, without the noise.
func restore_broken() -> void:
	broken = true
	if _mat != null:
		_paint()


## A blow. Returns true when this broke it.
func strike() -> bool:
	if broken:
		return false
	broken = true
	_paint()
	Sfx.play("shock_crackle", _pos(), -2.0)
	broken_box.emit(self)
	return true
