class_name Combatant
extends CharacterBody3D
## Anything that has stats and HP and can be hit: players and enemies.

signal died(who: Combatant)
signal damaged(who: Combatant, result: Dictionary)

var stats: StatBlock = StatBlock.new()
var level: int = 1
var hp: float = 1.0
var max_hp: float = 1.0
var team: int = 0
var body_mesh: MeshInstance3D
var _flash_timer: float = 0.0
var _base_color: Color = Color.WHITE


func set_stats(s: StatBlock, refill: bool = true) -> void:
	var ratio := hp / max_hp if max_hp > 0.0 else 1.0
	stats = s
	max_hp = maxf(s.hp, 1.0)
	hp = max_hp if refill else max_hp * ratio


func is_dead() -> bool:
	return hp <= 0.0


## result is a DamageCalc.roll() dictionary.
func receive(result: Dictionary, _from: Node = null) -> void:
	if is_dead():
		return
	hp = maxf(hp - result.damage, 0.0)
	var txt := str(result.damage)
	var col := Color(1, 1, 1)
	if result.get("blocked", false):
		txt = "Block " + txt
		col = Color(0.6, 0.8, 1.0)
	elif result.get("crit", false):
		txt += "!"
		col = Color(1.0, 0.85, 0.2)
	if team == 0:
		col = Color(1.0, 0.4, 0.4)
	popup_text(txt, col)
	_flash_timer = 0.08
	damaged.emit(self, result)
	if hp <= 0.0:
		died.emit(self)
		_on_died()


func _on_died() -> void:
	queue_free()


func _process(delta: float) -> void:
	if body_mesh and _flash_timer > 0.0:
		_flash_timer -= delta
		var mat := body_mesh.material_override as StandardMaterial3D
		if mat:
			mat.albedo_color = Color.WHITE if _flash_timer > 0.0 else _base_color


func popup_text(text: String, color: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = 56
	l.outline_size = 12
	l.pixel_size = 0.01
	get_parent().add_child(l)
	l.global_position = global_position + Vector3(randf_range(-0.3, 0.3), 2.2, 0)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "global_position:y", l.global_position.y + 1.2, 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)


## Gray-box body: a capsule with a "nose" so facing is readable.
func build_body(color: Color, radius: float, height: float) -> void:
	_base_color = color
	var cap := CapsuleMesh.new()
	cap.radius = radius
	cap.height = height
	body_mesh = MeshInstance3D.new()
	body_mesh.mesh = cap
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	body_mesh.material_override = mat
	body_mesh.position.y = height * 0.5
	add_child(body_mesh)
	var nose := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(radius * 0.6, radius * 0.4, radius * 0.9)
	nose.mesh = box
	var nm := StandardMaterial3D.new()
	nm.albedo_color = color.darkened(0.4)
	nose.material_override = nm
	nose.position = Vector3(0, height * 0.65, -radius)
	add_child(nose)
	var shape := CollisionShape3D.new()
	var cs := CapsuleShape3D.new()
	cs.radius = radius
	cs.height = height
	shape.shape = cs
	shape.position.y = height * 0.5
	add_child(shape)


## -Z is forward for every combatant.
func forward() -> Vector3:
	return -global_transform.basis.z


func face(dir: Vector3, delta: float, turn_speed: float = 14.0) -> void:
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		return
	var target_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(turn_speed * delta, 0.0, 1.0))
