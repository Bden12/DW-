class_name Enemy
extends Combatant
## Gray-box enemy (GDD 08). Four roles share one state machine:
##   melee   — chase, blockable swing, telegraphed leaping slam
##   caster  — keeps range, water bolts, plants burst bulbs (3 circles)
##   ranged  — keeps range and strafes, thunder bolts, telegraphed dash line
##   support — hangs back, shade bolts, wards nearby allies with a barrier
## Variants are bigger, tougher and carry elite traits; Super Elites summon adds.

signal summoned(add: Enemy)

enum State { MOVE, WINDUP, RECOVER, SPECIAL }

const GRAVITY := 20.0
const VARIANT_COLORS := [Color(), Color(0.35, 0.55, 1.0), Color(1.0, 0.8, 0.2), Color(0.5, 0.02, 0.1)]

var kind: String = ""
var role: String = "melee"
var element: Enums.Element = Enums.Element.NEUTRAL
var variant: Enums.Variant = Enums.Variant.NORMAL
var traits: Array = []
var shield: float = 0.0
var move_speed: float = 3.5
var reward_mult: float = 1.0
var dmg_mult: float = 1.0
var windup_mult: float = 1.0
var target: Combatant
## "" for regular enemies, "mini_boss" or "boss" (also the drop table key).
var boss_rank: String = ""
## Patrols stand idle until a player comes this close (or hits them). 0 = always awake.
var aggro_range: float = 0.0
## Field packs (step 15): while dormant, stroll within this many metres of where they were
## placed (0 = stand still). Waking one wakes its pack mates within PACK_LINK metres.
var wander_radius: float = 0.0
const PACK_LINK := 9.0
var _home := Vector3.INF
var _wander_to := Vector3.INF
var _wander_wait := 0.0
var rng := RandomNumberGenerator.new()

var _state: State = State.MOVE
var _timer: float = 0.0
var _attack_cd: float = 1.5
var _special_cd: float = 4.0
var _retarget: float = 0.0
var _strafe_sign: float = 1.0
var _strafe_timer: float = 0.0
var _frenzied: bool = false
var _summoned_once: bool = false
var _shield_mesh: MeshInstance3D
var _plate: Label3D


## kind is a key in SliceContent.ENEMIES. seed 0 = random.
func setup(p_kind: String, p_level: int, p_variant: Enums.Variant, seed_value: int = 0) -> void:
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	var d: Dictionary = SliceContent.enemy_data(p_kind)
	kind = p_kind
	role = d.role
	element = d.element
	level = p_level
	variant = p_variant
	team = 1
	add_to_group("enemies")
	var s := StatBlock.make(d.stats[0], d.stats[1], d.stats[2], d.stats[3], d.stats[4], d.stats[5], d.stats[6])
	var g := StatBlock.make(d.growth[0], d.growth[1], d.growth[2], d.growth[3], d.growth[4], d.growth[5], d.growth[6])
	var at := StatBlock.at_level(s, g, level)
	var m := VariantRoller.mults(variant)
	at.hp *= m.hp
	at.defense *= m.def
	at.spirit *= m.def
	dmg_mult = m.dmg
	reward_mult = m.reward * d.get("reward", 1.0)
	boss_rank = d.get("boss", "")
	move_speed = d.speed
	traits = EliteTraits.roll(rng, variant)
	if has_trait(EliteTraits.Trait.WARDED):
		for i in range(1, at.resistances.size()):
			at.resistances[i] += EliteTraits.WARDED_RES
	if has_trait(EliteTraits.Trait.HASTED):
		move_speed *= EliteTraits.HASTE_MULT
		windup_mult = 0.7
	set_stats(at)
	if has_trait(EliteTraits.Trait.SHIELDED):
		shield = max_hp * EliteTraits.SHIELD_HP_SHARE
	var col: Color = d.color if variant == Enums.Variant.NORMAL else d.color.lerp(VARIANT_COLORS[variant], 0.65)
	build_body(col, d.radius, 1.2 + d.radius)
	var model_id := ModelLibrary.id_for(kind)
	if ModelLibrary.has_recipe(model_id) or ModelLibrary.override_path(model_id) != "":
		attach_model(ModelLibrary.build(model_id, col, element), 1.2 + d.radius)
	if role == "ranged":
		body_mesh.position.y += 0.9   # flyer: hovers above its shadow
	scale = Vector3.ONE * Tuning.VARIANT_SIZE[variant]
	_special_cd = rng.randf_range(3.0, 6.0)
	_attack_cd = rng.randf_range(0.8, 2.0)
	_build_markers()


func has_trait(t: EliteTraits.Trait) -> bool:
	return traits.has(t)


func _build_markers() -> void:
	if variant >= Enums.Variant.ELITE:
		_plate = Label3D.new()
		_plate.text = "%s %s" % [Enums.VARIANT_NAMES[variant], kind]
		if not traits.is_empty():
			_plate.text += "\n" + EliteTraits.describe(traits)
		_plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_plate.font_size = 40
		_plate.outline_size = 10
		_plate.pixel_size = 0.01
		_plate.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		_plate.position.y = 2.6 + (0.9 if role == "ranged" else 0.0)
		add_child(_plate)
		_plate.scale = Vector3.ONE / scale.x   # constant on-screen size
		_plate.modulate = VARIANT_COLORS[variant].lightened(0.35)
	if variant >= Enums.Variant.RARE:
		var aura := OmniLight3D.new()
		aura.light_color = VARIANT_COLORS[variant]
		aura.light_energy = 1.5 + variant
		aura.omni_range = 2.5
		aura.position.y = 1.0
		add_child(aura)
	if shield > 0.0:
		_shield_mesh = MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 1.0
		sp.height = 2.0
		_shield_mesh.mesh = sp
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.5, 0.8, 1.0, 0.25)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shield_mesh.material_override = mat
		_shield_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shield_mesh.position.y = body_mesh.position.y
		add_child(_shield_mesh)


# --- Damage in ---------------------------------------------------------------------

func modify_incoming(damage: float, result: Dictionary) -> float:
	if shield > 0.0 and not result.get("dot", false):
		var r := EliteTraits.shielded_hit(damage, shield)
		shield = r[1]
		if shield <= 0.0:
			popup_text("Shield broken!", Color(0.6, 0.85, 1.0))
			if _shield_mesh:
				_shield_mesh.queue_free()
				_shield_mesh = null
		return r[0]
	return damage


func _on_barrier_broken() -> void:
	popup_text("Ward broken", Color(0.6, 0.6, 1.0))


func _on_died() -> void:
	if has_trait(EliteTraits.Trait.VOLATILE) and is_inside_tree():
		_volatile_blast()
	leave_corpse()
	queue_free()


## Volatile: a telegraphed explosion where it died. Captures what it needs, since this enemy is freed.
func _volatile_blast() -> void:
	var tree := get_tree()
	var raw := stats.strength * dmg_mult * 2.0
	var elem := element
	var r := EliteTraits.VOLATILE_RADIUS * scale.x
	var t := AttackTelegraph.circle(get_parent(), global_position, r, EliteTraits.VOLATILE_DELAY)
	var hit_rng := RandomNumberGenerator.new()
	hit_rng.seed = rng.randi()
	t.landed.connect(func(center: Vector3, radius: float):
		for p in tree.get_nodes_in_group("players"):
			var pc := p as Combatant
			if pc and not pc.is_dead() and AttackTelegraph.point_in_circle(pc.global_position, center, radius, 0.3):
				pc.receive(DamageCalc.roll(hit_rng,
					DamageCalc.unblockable(raw, pc.stats.spirit, pc.stats.get_res(elem)), false)))


# --- Brain --------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	_retarget -= delta
	if _retarget <= 0.0 or not is_instance_valid(target) or target.is_dead():
		_retarget = 1.0
		target = _nearest_player()
	if not is_instance_valid(target) or _dormant():
		velocity.x = 0.0
		velocity.z = 0.0
		if wander_radius > 0.0 and aggro_range > 0.0:
			_wander(delta)
		move_and_slide()
		return
	_check_frenzy()
	_check_summon()
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	_special_cd -= delta
	_attack_cd -= delta
	_timer -= delta
	match _state:
		State.MOVE:
			face(to, delta, 8.0)
			if _special_cd <= 0.0 and dist < _special_range():
				_start_special()
			elif role == "melee":
				if dist < 1.6 + scale.x * 0.4:
					_state = State.WINDUP
					_timer = 0.55 * windup_mult
					animate("windup", _timer)
					_stop()
				else:
					_move_dir(to.normalized(), 1.0)
			else:
				_keep_range(to, dist, delta)
				if _attack_cd <= 0.0 and dist < 13.0:
					_ranged_attack()
		State.WINDUP:
			_stop()
			if _timer <= 0.0:
				_melee()
				_state = State.RECOVER
				_timer = 0.7 * windup_mult
		State.RECOVER, State.SPECIAL:
			_stop()
			if _timer <= 0.0:
				_state = State.MOVE
	move_and_slide()


func _dormant() -> bool:
	if aggro_range <= 0.0:
		return false
	if global_position.distance_to(target.global_position) <= aggro_range or hp < max_hp:
		wake()
		return false
	return true


## Wakes this enemy, and any dormant pack mates close by (they fight as a pack).
func wake() -> void:
	if aggro_range <= 0.0:
		return
	aggro_range = 0.0
	popup_text("!", Color(1.0, 0.85, 0.3))
	if not is_inside_tree():
		return
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != self and e is Enemy and e.aggro_range > 0.0 and e.global_position.distance_to(global_position) <= PACK_LINK:
			e.wake()


## A slow amble between random spots near home, with pauses.
func _wander(delta: float) -> void:
	if _home == Vector3.INF:
		_home = global_position
	_wander_wait -= delta
	if _wander_to == Vector3.INF or _wander_wait > 0.0:
		if _wander_wait <= 0.0:
			var a := rng.randf() * TAU
			_wander_to = _home + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.3, 1.0) * wander_radius
		return
	var to := _wander_to - global_position
	to.y = 0.0
	if to.length() < 0.4:
		_wander_to = Vector3.INF
		_wander_wait = rng.randf_range(1.5, 4.0)
		return
	face(to, delta, 4.0)
	_move_dir(to.normalized(), 0.35)


func _nearest_player() -> Combatant:
	var best: Combatant = null
	for p in get_tree().get_nodes_in_group("players"):
		var pc := p as Combatant
		if pc and not pc.is_dead() and (best == null or
				pc.global_position.distance_to(global_position) < best.global_position.distance_to(global_position)):
			best = pc
	return best


func _speed() -> float:
	return move_speed * (EliteTraits.FRENZY_SPEED if _frenzied else 1.0)


func _move_dir(dir: Vector3, mult: float) -> void:
	velocity.x = dir.x * _speed() * mult
	velocity.z = dir.z * _speed() * mult


func _stop() -> void:
	velocity.x = 0.0
	velocity.z = 0.0


## Ranged roles hold a distance band and strafe inside it.
func _keep_range(to: Vector3, dist: float, delta: float) -> void:
	var band: Array = {"caster": [5.5, 9.0], "ranged": [6.5, 10.0], "support": [8.0, 11.5]}[role]
	var dir := to.normalized()
	_strafe_timer -= delta
	if _strafe_timer <= 0.0:
		_strafe_timer = rng.randf_range(1.5, 3.0)
		_strafe_sign = -_strafe_sign
	if dist > band[1]:
		_move_dir(dir, 1.0)
	elif dist < band[0]:
		_move_dir(-dir, 0.9)
	elif role == "ranged":
		_move_dir(dir.cross(Vector3.UP) * _strafe_sign, 0.7)
	else:
		_stop()


func _check_frenzy() -> void:
	if has_trait(EliteTraits.Trait.FRENZIED) and not _frenzied and hp < max_hp * EliteTraits.FRENZY_HP:
		_frenzied = true
		dmg_mult *= EliteTraits.FRENZY_DMG
		popup_text("FRENZY!", Color(1.0, 0.3, 0.2))


func _check_summon() -> void:
	if variant != Enums.Variant.SUPER_ELITE or _summoned_once or hp > max_hp * EliteTraits.SUPER_SUMMON_HP:
		return
	_summoned_once = true
	popup_text("Calls for help!", Color(1.0, 0.5, 0.5))
	for i in EliteTraits.SUPER_SUMMON_COUNT:
		var add := Enemy.new()
		add.setup(kind, level, Enums.Variant.NORMAL, rng.randi() | 1)
		for g in get_groups():
			if String(g).begins_with("room_"):
				add.add_to_group(g)
		get_parent().add_child(add)
		var ang := TAU * i / EliteTraits.SUPER_SUMMON_COUNT
		add.global_position = global_position + Vector3(cos(ang), 0, sin(ang)) * 2.5 * scale.x
		summoned.emit(add)


# --- Attacks ------------------------------------------------------------------------

func _special_range() -> float:
	return {"melee": 7.0, "caster": 11.0, "ranged": 12.0, "support": 20.0}[role]


func _deal(target_c: Combatant, expected: float, can_block: bool) -> void:
	var result := DamageCalc.roll(rng, expected, can_block, target_c.stats.speed, stats.speed)
	# Unblockable hits are the telegraphed specials: a player can step out of them.
	result["telegraphed"] = not can_block
	target_c.receive(result, self)
	if has_trait(EliteTraits.Trait.VAMPIRIC) and not is_dead():
		hp = minf(hp + result.damage * EliteTraits.VAMPIRIC_SHARE, max_hp)


func _players_where(pred: Callable) -> Array:
	return get_tree().get_nodes_in_group("players").filter(
		func(p): return p is Combatant and not p.is_dead() and pred.call(p))


func _melee() -> void:
	if not is_instance_valid(target):
		return
	var to := target.global_position - global_position
	to.y = 0.0
	animate("strike", 0.4)
	Sfx.play("whoosh", global_position + Vector3(0, 1, 0), -13.0, 0.8 * size_pitch())
	if to.length() > 2.2 * scale.x:
		return
	_deal(target, DamageCalc.physical(0.0, stats.strength * dmg_mult, 0.0, 1.0,
		target.stats.defense, target.stats.get_res(element)), true)


## Basic ranged attack: physical bolts (ranged) are blockable; spell bolts (caster/support) aren't.
func _ranged_attack() -> void:
	_attack_cd = {"caster": 2.4, "ranged": 1.6, "support": 3.0}[role] * windup_mult
	var aim := target.global_position - global_position
	aim.y = 0.0
	var color: Color = {"caster": Color(0.3, 0.7, 1.0), "ranged": Color(1.0, 1.0, 0.5),
		"support": Color(0.6, 0.3, 0.9)}[role]
	var spell_like := role != "ranged"
	animate("cast" if spell_like else "shoot")
	var p := Projectile.fire(get_parent(), global_position + Vector3(0, 1.0 + body_mesh.position.y * 0.5, 0),
		aim, 16.0 if spell_like else 22.0, 16.0, func(t: Combatant): _bolt_hit(t, spell_like),
		color, false, 0.2)
	p.target_group = &"players"


func _bolt_hit(t: Combatant, spell_like: bool) -> void:
	if spell_like:
		_deal(t, DamageCalc.spell(14.0, stats.wisdom * dmg_mult, 0.0, t.stats.spirit, t.stats.get_res(element)), false)
	else:
		_deal(t, DamageCalc.physical(0.0, stats.strength * dmg_mult * 0.8, 0.0, 1.0,
			t.stats.defense, t.stats.get_res(element)), true)


func _start_special() -> void:
	_state = State.SPECIAL
	match role:
		"melee":
			# Rear up slowly (it reads as the warning) and slam down as the circle lands.
			animate("special", 1.1 * windup_mult / CreatureModel.CONTACT["special"])
			_timer = 1.6
			_special_cd = rng.randf_range(6.0, 9.0)
			var t := AttackTelegraph.circle(get_parent(), target.global_position, 2.2 * scale.x, 1.1 * windup_mult)
			t.landed.connect(_on_slam_landed)
		"caster":
			animate("cast", 0.9)
			_timer = 1.0
			_special_cd = rng.randf_range(7.0, 9.0)
			for i in 3:
				var off := Vector3(rng.randf_range(-2.5, 2.5), 0, rng.randf_range(-2.5, 2.5)) if i > 0 else Vector3.ZERO
				var t := AttackTelegraph.circle(get_parent(), target.global_position + off, 1.6 * scale.x, 1.4 * windup_mult)
				t.landed.connect(_on_bulb_burst)
		"ranged":
			animate("windup", 1.0 * windup_mult)
			_special_cd = rng.randf_range(6.0, 8.0)
			var dir := target.global_position - global_position
			dir.y = 0.0
			var length := minf(dir.length() + 4.0, 14.0)
			_timer = 1.0 * windup_mult + 0.2
			var t := AttackTelegraph.line(get_parent(), global_position, dir, length, 1.6 * scale.x, 1.0 * windup_mult)
			var start := global_position
			t.landed.connect(func(_c, l): _on_dash_landed(start, dir, l))
		"support":
			animate("special")
			_timer = 1.0
			_special_cd = rng.randf_range(7.0, 9.0)
			var t := AttackTelegraph.circle(get_parent(), global_position, 7.0, 0.8, AttackTelegraph.BUFF)
			t.landed.connect(_on_ward_landed)


func _on_slam_landed(center: Vector3, radius: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	global_position = Vector3(center.x, global_position.y, center.z)
	get_tree().call_group("camera_rig", "add_trauma", 0.35)
	Sfx.play("hit_blunt", center, 0.0, 0.6)
	for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, center, radius, 0.3)):
		_deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * 1.8, pc.stats.spirit,
			pc.stats.get_res(Enums.Element.GROUND)), false)


func _on_bulb_burst(center: Vector3, radius: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, center, radius, 0.3)):
		_deal(pc, DamageCalc.spell(30.0, stats.wisdom * dmg_mult, 0.0, pc.stats.spirit,
			pc.stats.get_res(Enums.Element.WATER)), false)


func _on_dash_landed(start: Vector3, dir: Vector3, length: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	var d := Vector3(dir.x, 0, dir.z).normalized()
	for pc in _players_where(func(p): return AttackTelegraph.point_in_line(p.global_position, start, d, length, 1.6 * scale.x, 0.3)):
		_deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * 1.6, pc.stats.spirit,
			pc.stats.get_res(Enums.Element.THUNDER)), false)
	# The flyer dashes through to the end of the line.
	var end := start + d * length
	global_position = Vector3(end.x, global_position.y, end.z)


## Hexlantern ward: a barrier worth 25% of max HP on every ally in range (itself included).
func _on_ward_landed(center: Vector3, radius: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	for e in get_tree().get_nodes_in_group("enemies"):
		var ally := e as Combatant
		if ally and not ally.is_dead() and AttackTelegraph.point_in_circle(ally.global_position, center, radius):
			ally.barrier = maxf(ally.barrier, ally.max_hp * 0.25)
			ally.popup_text("Warded", Color(0.6, 0.6, 1.0))
