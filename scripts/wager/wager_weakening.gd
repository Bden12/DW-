class_name WagerWeakening
extends WagerEffect
## Weakening kills (GDD 23, the owner's): each kill cuts the damage you deal, to half at worst; no disk
## clears it. Stepping into the blue well does, and the well then moves. Each wave starts clean.

var kills := 0
var well := Vector3.ZERO      # world
var _node: Node3D
var _beam: MeshInstance3D


func per_kill() -> float:
	return Tuning.WAGER_WEAKEN + Tuning.WAGER_WEAKEN_RANK * (rank - 1)


func mult() -> float:
	return maxf(1.0 - per_kill() * kills, Tuning.WAGER_WEAKEN_FLOOR)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # it jumps from spot to spot
	_node = Node3D.new()
	add_child(_node)
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.outer_radius = Tuning.WAGER_WELL_RADIUS
	tor.inner_radius = Tuning.WAGER_WELL_RADIUS - 0.2
	ring.mesh = tor
	ring.scale.y = 0.2
	ring.position.y = 0.05
	ring.material_override = EnvMaterials.flat(UiStyle.AQUA, UiStyle.AQUA, 1.6)
	_node.add_child(ring)
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(UiStyle.AQUA, 0.16)
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam = MeshInstance3D.new()   # a column of light: seen over the crowd, and a shape besides the colour
	var c := CylinderMesh.new()
	c.top_radius = Tuning.WAGER_WELL_RADIUS * 0.8
	c.bottom_radius = Tuning.WAGER_WELL_RADIUS * 0.95
	c.height = 5.0
	c.cap_top = false
	_beam.mesh = c
	_beam.material_override = glass
	_beam.position.y = 2.5
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_node.add_child(_beam)
	_node.visible = false


func _begin() -> void:
	_set_kills(0)
	_move_well()
	_node.visible = true


func _move_well() -> void:
	well = arena.free_spot(8.0, 3.0)
	_node.global_position = Vector3(well.x, arena.global_position.y, well.z)


func _set_kills(n: int) -> void:
	kills = n
	if player() != null:
		player().statuses.run_weaken = mult()


func enemy_died(_e: Enemy) -> void:
	var before := mult()
	_set_kills(kills + 1)
	if mult() < before and player() != null:
		player().popup_text("Weakened  -%d%%" % roundi((1.0 - mult()) * 100.0), Color(0.85, 0.6, 0.9))
		Sfx.play("status_weaken", player().global_position, -4.0)


func _tick(_delta: float) -> void:
	var p := player()
	if p == null or p.is_dead() or kills == 0:
		return
	var d := p.global_position - well
	if Vector2(d.x, d.z).length() <= Tuning.WAGER_WELL_RADIUS:
		_set_kills(0)
		p.popup_text("Cleansed", UiStyle.AQUA)
		Sfx.play("cleanse", p.global_position, 0.0)
		_move_well()


func _process(_delta: float) -> void:
	_beam.transparency = 0.0 if kills > 0 else 0.6   # it brightens when there is something to wash off


func _end() -> void:
	_set_kills(0)
	_node.visible = false


func status() -> String:
	return "-%d%%" % roundi((1.0 - mult()) * 100.0) if on and kills > 0 else ""
