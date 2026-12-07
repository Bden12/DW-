class_name PlayerController
extends Combatant
## The player's creature: movement, weapon combos, tech gain (GDD 03/04). No dodge, no stamina.

signal weapon_hit(target: Combatant, result: Dictionary, tech_gained: float)

const BASE_MOVE_SPEED := 6.0
const GRAVITY := 20.0

var player_id: int = 0
var progress: PlayerProgress
var form: CreatureFormDef
var weapon: WeaponDef
var camera_rig: CameraRig
var rng := RandomNumberGenerator.new()

var _combo_index: int = 0
var _swing_cd: float = 0.0
var _combo_idle: float = 0.0


func setup(p: PlayerProgress, f: CreatureFormDef, w: WeaponDef) -> void:
	progress = p
	form = f
	weapon = w
	player_id = p.player_id
	team = 0
	PlayerInput.ensure(player_id)
	add_to_group("players")
	build_body(f.color, 0.5, 1.6)
	recompute_stats(true)


## Form + level + Shardkeeper purchases. (Gear and chips are added in a later step.)
func recompute_stats(refill: bool = false) -> void:
	level = progress.level
	set_stats(form.stats_at(progress.level).plus(progress.bought_stats), refill)


func move_speed() -> float:
	return BASE_MOVE_SPEED * (1.0 + stats.speed / 1000.0)


func _physics_process(delta: float) -> void:
	if is_dead():
		return
	var dir := Vector3.ZERO
	var input := PlayerInput.move_vector(player_id)
	if camera_rig:
		dir = camera_rig.to_world(input)
	# Slow down while swinging so positioning still matters.
	var slow := 0.35 if _swing_cd > 0.0 else 1.0
	velocity.x = dir.x * move_speed() * slow
	velocity.z = dir.z * move_speed() * slow
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	if dir.length() > 0.1:
		face(dir, delta)
	move_and_slide()

	_swing_cd = maxf(_swing_cd - delta, 0.0)
	_combo_idle += delta
	if _combo_idle > weapon.combo_reset:
		_combo_index = 0
	if PlayerInput.pressed(player_id, "attack") and _swing_cd <= 0.0:
		swing()


func swing() -> void:
	var mult: float = weapon.combo[_combo_index]
	var finisher := _combo_index == weapon.combo.size() - 1
	_combo_index = (_combo_index + 1) % weapon.combo.size()
	_swing_cd = weapon.swing_time * (1.6 if finisher else 1.0) / (1.0 + stats.speed / 2000.0)
	_combo_idle = 0.0
	_show_swing(finisher)
	var any_hit := false
	for e in get_tree().get_nodes_in_group("enemies"):
		var enemy := e as Combatant
		if enemy == null or enemy.is_dead() or not _in_arc(enemy):
			continue
		var expected := DamageCalc.physical(weapon.atk(), stats.strength,
			progress.tech.get_tech(weapon.type), mult, enemy.stats.defense,
			enemy.stats.get_res(weapon.element))
		var result := DamageCalc.roll(rng, expected, true, enemy.stats.speed, stats.speed)
		var gained := progress.tech.add_hit(weapon.type, weapon.type == form.specialty,
			progress.level, enemy.level, result.blocked)
		enemy.receive(result, self)
		weapon_hit.emit(enemy, result, gained)
		any_hit = true
	if any_hit:
		_hitstop(weapon.hitstop * (1.5 if finisher else 1.0))


func _in_arc(target: Node3D) -> bool:
	var to := target.global_position - global_position
	to.y = 0.0
	if to.length() > weapon.reach + 0.5:
		return false
	if to.length() < 0.6:
		return true
	return rad_to_deg(forward().angle_to(to.normalized())) <= weapon.arc_degrees * 0.5


func _hitstop(seconds: float) -> void:
	Engine.time_scale = 0.05
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0


func _show_swing(finisher: bool) -> void:
	var arc := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = weapon.reach
	c.bottom_radius = weapon.reach
	c.height = 0.02
	c.radial_segments = 24
	arc.mesh = c
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(weapon.color, 0.35 if not finisher else 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	arc.material_override = mat
	arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(arc)
	arc.position = Vector3(0, 0.9, 0)
	# A flattened disc in front reads as a swing in gray-box.
	arc.scale = Vector3(1, 1, 0.6)
	arc.position += Vector3(0, 0, -weapon.reach * 0.35)
	var tw := arc.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.15)
	tw.tween_callback(arc.queue_free)


func _on_died() -> void:
	# Knock-out: the arena decides what happens (shard loss, return to town).
	body_mesh.rotation.z = PI / 2.0
