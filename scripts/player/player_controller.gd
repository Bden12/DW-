class_name PlayerController
extends Combatant
## The player's creature (GDD 03/04/05/06): movement, melee combos, guns, charge attacks,
## relics, MP spells and tech gain. No dodge, no stamina: positioning is the skill.

signal weapon_hit(target: Combatant, result: Dictionary, tech_gained: float)
signal notify(text: String)

const BASE_MOVE_SPEED := 6.0
const GRAVITY := 20.0

var player_id: int = 0
var progress: PlayerProgress
var form: CreatureFormDef
var weapon: WeaponDef
var weapons: Array[WeaponDef] = []
var relic: RelicDef
var relics: Array[RelicDef] = []
var caster := SpellCaster.new()
var camera_rig: CameraRig
var rng := RandomNumberGenerator.new()

var _combo_index: int = 0
var _swing_cd: float = 0.0
var _combo_idle: float = 0.0
var _hold: float = 0.0
var _holding: bool = false
var _shots_fired: int = 0
var _cast_lock: float = 0.0
var _charge_ring: MeshInstance3D


func setup(p: PlayerProgress, f: CreatureFormDef, w: WeaponDef) -> void:
	progress = p
	form = f
	player_id = p.player_id
	team = 0
	PlayerInput.ensure(player_id)
	add_to_group("players")
	build_body(f.color, 0.5, 1.6)
	weapons = [w]
	weapon = w
	for id in f.spells:
		caster.slots.append(SliceContent.spell(id))
	recompute_stats(true)
	damaged.connect(func(_w, r): if not r.get("heal", false): caster.on_damaged())


## Form + level + Shardkeeper purchases. (Gear and chips come in step 6.)
func recompute_stats(refill: bool = false) -> void:
	level = progress.level
	set_stats(form.stats_at(progress.level).plus(progress.bought_stats), refill)
	caster.set_max_mp(stats.mp, refill)


func move_speed() -> float:
	return BASE_MOVE_SPEED * (1.0 + stats.speed / 1000.0)


# --- Loadout --------------------------------------------------------------------

func equip_weapon(w: WeaponDef) -> bool:
	if not progress.tech.can_equip(w.type, w.grade):
		notify.emit("%s needs %s tech %d (you have %d)" % [w.display_name(),
			Enums.WEAPON_TYPE_NAMES[w.type], w.tech_required(), progress.tech.display(w.type)])
		return false
	weapon = w
	_combo_index = 0
	_shots_fired = 0
	var r := " · relic %s active" % relic.display_name if relic and relic.active_for(w) else ""
	notify.emit("Equipped %s%s" % [w.display_name(), r])
	return true


## Cycles to the next weapon you have enough tech for.
func next_weapon() -> void:
	if weapons.is_empty():
		return
	var i := weapons.find(weapon)
	for step in range(1, weapons.size() + 1):
		var w: WeaponDef = weapons[(i + step) % weapons.size()]
		if progress.tech.can_equip(w.type, w.grade):
			equip_weapon(w)
			return


func next_relic() -> void:
	if relics.is_empty():
		return
	var i := relics.find(relic)
	relic = relics[(i + 1) % relics.size()]
	var state := "active" if relic.active_for(weapon) else "inactive with %s" % Enums.WEAPON_TYPE_NAMES[weapon.type]
	notify.emit("Relic: %s (%s weapons) - %s [%s]" % [relic.display_name,
		Enums.WEAPON_TYPE_NAMES[relic.weapon_type], relic.description, state])


func _relic_is(effect: RelicDef.Effect) -> bool:
	return relic != null and relic.effect == effect and relic.active_for(weapon)


# --- Frame ------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if is_dead():
		return
	caster.tick(delta)
	_cast_lock = maxf(_cast_lock - delta, 0.0)
	var dir := Vector3.ZERO
	if camera_rig:
		dir = camera_rig.to_world(PlayerInput.move_vector(player_id))
	var slow := 0.35 if (_swing_cd > 0.0 or _cast_lock > 0.0) else (0.6 if _hold > 0.25 else 1.0)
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

	if PlayerInput.pressed(player_id, "weapon_next"):
		next_weapon()
	if PlayerInput.pressed(player_id, "relic_next"):
		next_relic()
	if PlayerInput.pressed(player_id, "spell_swap"):
		caster.swap()
		notify.emit("Spell: %s" % caster.active().display_name)
	if PlayerInput.pressed(player_id, "spell"):
		cast(caster.active())

	var attack := PlayerInput.action(player_id, "attack")
	if Input.is_action_just_pressed(attack):
		_holding = true
		_hold = 0.0
		if _swing_cd <= 0.0 and _cast_lock <= 0.0:
			attack_once()
	elif _holding and Input.is_action_pressed(attack):
		_hold += delta
	elif _holding:
		_holding = false
		if _hold >= Tuning.CHARGE_TIME:
			charge_attack()
		_hold = 0.0
	_update_charge_ring()


## A normal attack: a melee combo hit or a shot, depending on the weapon.
func attack_once() -> void:
	if weapon.ranged:
		shoot()
	else:
		swing()


# --- Melee -------------------------------------------------------------------------

func swing() -> void:
	var mult: float = weapon.combo[_combo_index]
	var finisher := _combo_index == weapon.combo.size() - 1
	_combo_index = (_combo_index + 1) % weapon.combo.size()
	_swing_cd = weapon.swing_time * (1.6 if finisher else 1.0) / (1.0 + stats.speed / 2000.0)
	_combo_idle = 0.0
	_show_arc(weapon.reach, weapon.color, 0.55 if finisher else 0.35)
	var any_hit := _melee_hits(mult, weapon.reach, weapon.arc_degrees)
	if finisher and _relic_is(RelicDef.Effect.ECHO_FINISHER):
		_echo(mult * relic.power)
	if any_hit:
		_hitstop(weapon.hitstop * (1.5 if finisher else 1.0))


func _melee_hits(mult: float, reach: float, arc: float, can_block: bool = true) -> bool:
	var any := false
	for e in get_tree().get_nodes_in_group("enemies"):
		var enemy := e as Combatant
		if enemy and not enemy.is_dead() and _in_arc(enemy, reach, arc):
			weapon_strike(enemy, mult, can_block)
			any = true
	return any


func _echo(mult: float) -> void:
	await get_tree().create_timer(0.15).timeout
	if is_dead() or not is_inside_tree():
		return
	_show_arc(weapon.reach, Color(0.7, 0.9, 1.0), 0.45)
	_melee_hits(mult, weapon.reach, weapon.arc_degrees)


## Resolves one weapon hit on an enemy: damage, crit, block, status, tech.
func weapon_strike(enemy: Combatant, mult: float, can_block: bool = true) -> Dictionary:
	var expected := DamageCalc.physical(weapon.atk(), stats.strength,
		progress.tech.get_tech(weapon.type), mult, enemy.stats.defense,
		enemy.stats.get_res(weapon.element))
	var result := DamageCalc.roll(rng, expected, can_block, enemy.stats.speed, stats.speed,
		Tuning.CRIT_CHANCE_BASE + weapon.crit_bonus)
	var gained := progress.tech.add_hit(weapon.type, weapon.type == form.specialty,
		progress.level, enemy.level, result.blocked)
	if weapon.status != Enums.Status.NONE and not result.blocked and rng.randf() < weapon.status_chance:
		enemy.statuses.apply_from_hit(weapon.status, result.damage)
	enemy.receive(result, self)
	weapon_hit.emit(enemy, result, gained)
	return result


func _in_arc(target: Node3D, reach: float, arc: float) -> bool:
	var to := target.global_position - global_position
	to.y = 0.0
	if to.length() > reach + 0.5 * target.scale.x:
		return false
	if to.length() < 0.6 or arc >= 360.0:
		return true
	return rad_to_deg(forward().angle_to(to.normalized())) <= arc * 0.5


# --- Ranged ------------------------------------------------------------------------

func shoot(mult: float = 1.0, force_pierce: bool = false) -> void:
	_swing_cd = weapon.swing_time / (1.0 + stats.speed / 2000.0)
	_combo_idle = 0.0
	_shots_fired += 1
	var pellets := weapon.pellets
	var spread := weapon.spread_degrees
	if _relic_is(RelicDef.Effect.SPLIT_SHOT) and _shots_fired % relic.every_n == 0:
		pellets = maxi(pellets, 1) * 3
		spread = maxf(spread, 20.0)
	var aim := _aim_direction()
	var from := global_position + Vector3(0, 0.9, 0) + aim * 0.6
	for i in pellets:
		var ang := 0.0
		if pellets > 1:
			ang = deg_to_rad(lerpf(-spread * 0.5, spread * 0.5, i / float(pellets - 1)))
		var dir := aim.rotated(Vector3.UP, ang)
		Projectile.fire(get_parent(), from, dir, weapon.projectile_speed, weapon.reach,
			func(t: Combatant): weapon_strike(t, mult), weapon.color, weapon.pierce or force_pierce,
			0.12 if pellets > 1 else 0.18)


## Soft aim: snap to the nearest enemy within 25° of facing and in range.
func _aim_direction() -> Vector3:
	var best: Node3D = null
	var best_angle := deg_to_rad(25.0)
	for e in get_tree().get_nodes_in_group("enemies"):
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		if to.length() > weapon.reach:
			continue
		var a := forward().angle_to(to.normalized())
		if a < best_angle:
			best_angle = a
			best = e
	if best:
		var to := best.global_position - global_position
		to.y = 0.0
		return to.normalized()
	return forward()


# --- Charge attack -------------------------------------------------------------------

func charge_attack() -> void:
	_combo_index = 0
	_swing_cd = weapon.swing_time * 1.8
	var mult := Tuning.CHARGE_MULT
	if weapon.ranged:
		shoot(mult, true)
		return
	_show_arc(weapon.reach * 1.15, Color(1.0, 0.95, 0.6), 0.7)
	var any := _melee_hits(mult, weapon.reach * 1.15, minf(weapon.arc_degrees + 60.0, 360.0))
	if _relic_is(RelicDef.Effect.QUAKE_RING):
		_show_ring(relic.radius, Color(0.9, 0.7, 0.3))
		for e in get_tree().get_nodes_in_group("enemies"):
			var enemy := e as Combatant
			if enemy and not enemy.is_dead() and _in_arc(enemy, relic.radius, 360.0):
				weapon_strike(enemy, mult * relic.power, false)
				any = true
	if _relic_is(RelicDef.Effect.WIND_WAVE):
		Projectile.fire(get_parent(), global_position + Vector3(0, 0.9, 0), forward(), 18.0,
			relic.radius, func(t: Combatant): weapon_strike(t, mult * relic.power), Color(0.7, 1.0, 1.0),
			true, 0.45)
	if any:
		_hitstop(weapon.hitstop * 2.0)


func _update_charge_ring() -> void:
	var charging := _holding and _hold > 0.15
	if charging and _charge_ring == null:
		_charge_ring = _disc(0.9, Color(1, 1, 0.6, 0.25))
		add_child(_charge_ring)
		_charge_ring.position.y = 0.05
	elif not charging and _charge_ring:
		_charge_ring.queue_free()
		_charge_ring = null
	if _charge_ring:
		var ready := _hold >= Tuning.CHARGE_TIME
		(_charge_ring.material_override as StandardMaterial3D).albedo_color = \
			Color(1, 0.9, 0.3, 0.55) if ready else Color(1, 1, 0.6, 0.2 + 0.3 * _hold / Tuning.CHARGE_TIME)


# --- Spells -----------------------------------------------------------------------

func cast(s: SpellDef) -> bool:
	if s == null or _cast_lock > 0.0:
		return false
	if not caster.begin_cast(s):
		if s and caster.mp < s.mp_cost:
			notify.emit("Not enough MP for %s" % s.display_name)
		return false
	_cast_lock = s.cast_time
	var cast_tech := progress.tech.get_tech(Enums.WeaponType.CAST)
	var matches := s.element == form.element and s.element != Enums.Element.NEUTRAL
	match s.shape:
		SpellDef.Shape.HEAL:
			heal(SpellCaster.heal_amount(s, stats.wisdom, cast_tech))
			progress.tech.add_hit(Enums.WeaponType.CAST, matches, progress.level, progress.level)
			_show_ring(1.2, s.color)
		SpellDef.Shape.PROJECTILE:
			var dir := _aim_direction()
			Projectile.fire(get_parent(), global_position + Vector3(0, 1.0, 0) + dir * 0.6, dir,
				s.projectile_speed, s.range, func(t: Combatant): spell_strike(t, s), s.color, false, 0.25)
		SpellDef.Shape.BURST:
			var center := global_position + forward() * minf(s.range, 5.0)
			_show_ring_at(center, s.radius, s.color)
			for e in get_tree().get_nodes_in_group("enemies"):
				var enemy := e as Combatant
				var to := enemy.global_position - center
				to.y = 0.0
				if enemy and not enemy.is_dead() and to.length() <= s.radius:
					spell_strike(enemy, s)
	return true


func spell_strike(enemy: Combatant, s: SpellDef) -> void:
	var expected := DamageCalc.spell(s.power, stats.wisdom,
		progress.tech.get_tech(Enums.WeaponType.CAST), enemy.stats.spirit, enemy.stats.get_res(s.element))
	var result := DamageCalc.roll(rng, expected, false)
	var matches := s.element == form.element and s.element != Enums.Element.NEUTRAL
	var gained := progress.tech.add_hit(Enums.WeaponType.CAST, matches, progress.level, enemy.level)
	if s.status != Enums.Status.NONE and rng.randf() < s.status_chance:
		enemy.statuses.apply_from_hit(s.status, result.damage)
	enemy.receive(result, self)
	weapon_hit.emit(enemy, result, gained)


# --- Feedback ---------------------------------------------------------------------

func _hitstop(seconds: float) -> void:
	Engine.time_scale = 0.05
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0


func _disc(radius: float, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = 0.02
	c.radial_segments = 32
	m.mesh = c
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _show_arc(reach: float, color: Color, alpha: float) -> void:
	var arc := _disc(reach, Color(color, minf(alpha + 0.3, 0.9)))
	add_child(arc)
	if weapon.arc_degrees >= 360.0:
		arc.position = Vector3(0, 0.9, 0)
	else:
		arc.scale = Vector3(1, 1, 0.6)
		arc.position = Vector3(0, 0.9, -reach * 0.35)
	var mat := arc.material_override as StandardMaterial3D
	var tw := arc.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tw.tween_callback(arc.queue_free)


func _show_ring(radius: float, color: Color) -> void:
	_show_ring_at(global_position, radius, color)


func _show_ring_at(center: Vector3, radius: float, color: Color) -> void:
	var ring := _disc(radius, Color(color, 0.85))
	get_parent().add_child(ring)
	ring.global_position = Vector3(center.x, 0.06, center.z)
	ring.scale = Vector3(0.2, 1, 0.2)
	var mat := ring.material_override as StandardMaterial3D
	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3.ONE, 0.2)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.45)
	tw.chain().tween_callback(ring.queue_free)


func _on_died() -> void:
	# Knock-out: the arena decides what happens (shard loss, return to town).
	body_mesh.rotation.z = PI / 2.0
