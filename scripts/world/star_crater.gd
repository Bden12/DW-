class_name StarCrater
extends Node3D
## The crater a Starfall star leaves (step 331, plan row R4-20; GDD 03 "Tools"): a Starhook anchor for `life` s, and a
## burning star (a light object the pull takes, group `hook_light`) for the first `burn` s of it. The pull takes each star
## once and calls `on_pulled(player, star_position)`; after that, or once it cools, the crater is an anchor only, so the
## press that pulls is never the press that zips (the pull wins when a star is in the cone, see PlayerController._try_pull).
## Built by the kit's StarfallMove; what a pulled star does is the host's business (the Astrarch throws it at its crown).

var life := 6.0
var burn := 3.0
var on_pulled := Callable()
var pulled := false
var anchor: StarAnchor
var _age := 0.0
var _star: MeshInstance3D
var _glow: MeshInstance3D


func _ready() -> void:
	anchor = StarAnchor.new()
	anchor.position = Vector3(0, 2.2, 0)
	add_child(anchor)
	_glow = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.5
	cm.bottom_radius = 1.5
	cm.height = 0.04
	_glow.mesh = cm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.14, 0.12, 0.2)
	gm.emission_enabled = true
	gm.emission = Color(0.55, 0.7, 1.0)
	gm.emission_energy_multiplier = 0.7
	_glow.material_override = gm
	_glow.position.y = 0.03
	add_child(_glow)
	_star = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.4
	s.height = 0.8
	_star.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.85, 0.5)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.7, 0.3)
	m.emission_energy_multiplier = 2.2
	_star.material_override = m
	_star.position.y = 0.7
	add_child(_star)
	add_to_group(ShellPlate.GROUP)


func _process(delta: float) -> void:
	_age += delta
	if _star and _star.visible:
		_star.position.y = 0.7 + 0.1 * sin(_age * 3.0)
		_star.rotation.y += delta * 2.0
	if _star and _star.visible and not can_hook_pull():
		_cool()
	if _age >= life:
		queue_free()


## A burning star can be pulled once, while it is still hot.
func can_hook_pull() -> bool:
	return not pulled and _age < burn


func hook_pulled(p: Node3D) -> bool:
	if not can_hook_pull():
		return false
	pulled = true
	_cool()
	if on_pulled.is_valid():
		on_pulled.call(p, global_position + Vector3(0, 0.7, 0))
	return true


func _cool() -> void:
	remove_from_group(ShellPlate.GROUP)
	if _star:
		_star.visible = false
	if _glow:
		(_glow.material_override as StandardMaterial3D).emission = Color(0.4, 0.55, 0.8)
