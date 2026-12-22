class_name WagerCrown
extends WagerEffect
## The crown (GDD 23): one enemy is crowned and every other enemy inside its gold ring takes half
## damage. When it falls the crown passes to the nearest one left. Gold is the game's enemy-buff colour;
## the crown's shape and the shell that flickers on a warded hit say it without colour.

var king: Enemy
var _wait := 0.0
var _last_at := Vector3.INF
var _crown: Node3D
var _ring: MeshInstance3D
var _ring_mesh: TorusMesh


func reach() -> float:
	return minf(Tuning.WAGER_CROWN_REACH + Tuning.WAGER_CROWN_RANK * (rank - 1), Tuning.WAGER_CROWN_MAX)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # posed each frame in _process
	var gold := EnvMaterials.flat(Enemy.BUFF_GOLD, Enemy.BUFF_GOLD, 1.4)
	_crown = Node3D.new()
	var band := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.26
	tor.outer_radius = 0.36
	band.mesh = tor
	band.material_override = gold
	_crown.add_child(band)
	for i in 5:
		var spike := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.09
		cone.height = 0.3
		spike.mesh = cone
		spike.material_override = gold
		spike.position = Vector3(0.31, 0.16, 0).rotated(Vector3.UP, TAU * i / 5.0)
		_crown.add_child(spike)
	add_child(_crown)
	_ring = MeshInstance3D.new()
	_ring_mesh = TorusMesh.new()
	_ring.mesh = _ring_mesh
	_ring.material_override = gold
	_ring.scale.y = 0.05
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_show(false)


func _show(on_now: bool) -> void:
	_crown.visible = on_now
	_ring.visible = on_now


func _begin() -> void:
	king = null
	_wait = 0.0
	_last_at = Vector3.INF
	_ring_mesh.outer_radius = reach()
	_ring_mesh.inner_radius = reach() - 0.14


func _tick(delta: float) -> void:
	if not is_instance_valid(king) or king.is_dead():
		king = null
		_show(false)
		_wait -= delta
		if _wait <= 0.0:
			_crown_one()
	for e in arena.living():
		e.ward_mult = Tuning.WAGER_CROWN_WARD if warded(e) else 1.0


func warded(e: Enemy) -> bool:
	if king == null or e == king:
		return false
	var d := e.global_position - king.global_position
	return Vector2(d.x, d.z).length() <= reach()


## The sturdiest takes the first crown; after that it passes to whoever stands nearest.
func _crown_one() -> void:
	var best: Enemy = null
	var best_v := -INF
	for e in arena.living():
		if e is WagerThief:
			continue
		var v := e.max_hp if _last_at == Vector3.INF else -e.global_position.distance_to(_last_at)
		if v > best_v:
			best_v = v
			best = e
	if best == null:
		return
	king = best
	king.ward_mult = 1.0
	king.popup_text("Crowned!", Enemy.BUFF_GOLD)
	Sfx.play("buff_on", king.global_position, 0.0)
	_show(true)


func enemy_died(e: Enemy) -> void:
	if e == king:
		_last_at = e.global_position
		_wait = 1.0
		king = null
		_show(false)


func _process(delta: float) -> void:
	if not is_instance_valid(king) or king.is_dead():
		return
	var spot := king.visual_position()
	_crown.global_position = spot + Vector3(0, king.body_top * king.scale.y + 0.45, 0)
	_crown.rotation.y += delta * 1.5
	_ring.global_position = Vector3(spot.x, arena.global_position.y + 0.05, spot.z)


func _end() -> void:
	king = null
	_show(false)

