class_name Enemy
extends Combatant
## Gray-box enemy: chase, blockable melee, and a telegraphed unblockable slam (GDD 08).

enum State { CHASE, WINDUP, RECOVER, SPECIAL }

const GRAVITY := 20.0
const VARIANT_COLORS := [Color(), Color(0.35, 0.55, 1.0), Color(1.0, 0.8, 0.2), Color(0.5, 0.02, 0.1)]

var enemy_name: String = ""
var variant: Enums.Variant = Enums.Variant.NORMAL
var move_speed: float = 3.5
var reward_mult: float = 1.0
var dmg_mult: float = 1.0
var target: Combatant
var rng := RandomNumberGenerator.new()

var _state: State = State.CHASE
var _timer: float = 0.0
var _special_cd: float = 0.0


## kind is a key in SliceContent.ENEMIES.
func setup(kind: String, p_level: int, p_variant: Enums.Variant) -> void:
	var d: Dictionary = SliceContent.ENEMIES[kind]
	enemy_name = kind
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
	reward_mult = m.reward
	move_speed = d.speed
	set_stats(at)
	var col: Color = d.color if variant == Enums.Variant.NORMAL else d.color.lerp(VARIANT_COLORS[variant], 0.65)
	build_body(col, d.radius, 1.2 + d.radius)
	scale = Vector3.ONE * Tuning.VARIANT_SIZE[variant]
	_special_cd = rng.randf_range(3.0, 7.0)
	if variant >= Enums.Variant.ELITE:
		var plate := Label3D.new()
		plate.text = "%s %s" % [Enums.VARIANT_NAMES[variant], kind]
		plate.modulate = VARIANT_COLORS[variant]
		plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		plate.font_size = 40
		plate.outline_size = 10
		plate.pixel_size = 0.01
		plate.position.y = 2.4
		add_child(plate)
		# Keep the name plate the same size on screen whatever the body size.
		plate.scale = Vector3.ONE / scale.x
		plate.modulate = VARIANT_COLORS[variant].lightened(0.35)
	if variant >= Enums.Variant.RARE:
		var aura := OmniLight3D.new()
		aura.light_color = VARIANT_COLORS[variant]
		aura.light_energy = 1.5 + variant
		aura.omni_range = 2.5
		aura.position.y = 1.0
		add_child(aura)


func _physics_process(delta: float) -> void:
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	if not is_instance_valid(target) or target.is_dead():
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	_special_cd -= delta
	_timer -= delta
	match _state:
		State.CHASE:
			face(to, delta, 8.0)
			if _special_cd <= 0.0 and dist < 7.0:
				_start_special()
			elif dist < 1.6 + scale.x * 0.4:
				_state = State.WINDUP
				_timer = 0.55
				velocity.x = 0.0
				velocity.z = 0.0
			else:
				var dir := to.normalized()
				velocity.x = dir.x * move_speed
				velocity.z = dir.z * move_speed
		State.WINDUP:
			velocity.x = 0.0
			velocity.z = 0.0
			if _timer <= 0.0:
				_melee()
				_state = State.RECOVER
				_timer = 0.7
		State.RECOVER, State.SPECIAL:
			velocity.x = 0.0
			velocity.z = 0.0
			if _timer <= 0.0:
				_state = State.CHASE
	move_and_slide()


func _melee() -> void:
	var to := target.global_position - global_position
	to.y = 0.0
	if to.length() > 2.2 * scale.x:
		return
	var expected := DamageCalc.physical(0.0, stats.strength * dmg_mult, 0.0, 1.0,
		target.stats.defense, 0.0)
	target.receive(DamageCalc.roll(rng, expected, true, target.stats.speed, stats.speed), self)


## Leaping slam: a circle on the player's position. Unblockable; reduced by Spirit.
func _start_special() -> void:
	_state = State.SPECIAL
	_timer = 1.6
	_special_cd = rng.randf_range(6.0, 9.0)
	var radius := 2.2 * scale.x
	var t := AttackTelegraph.circle(get_parent(), target.global_position, radius, 1.1)
	t.landed.connect(_on_slam_landed)


func _on_slam_landed(center: Vector3, radius: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	global_position = Vector3(center.x, global_position.y, center.z)
	for p in get_tree().get_nodes_in_group("players"):
		var pc := p as Combatant
		var to := pc.global_position - center
		to.y = 0.0
		if to.length() <= radius + 0.3:
			var expected := DamageCalc.unblockable(stats.strength * dmg_mult * 1.8,
				pc.stats.spirit, pc.stats.get_res(Enums.Element.GROUND))
			pc.receive(DamageCalc.roll(rng, expected, false), self)
