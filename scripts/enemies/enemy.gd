class_name Enemy
extends Combatant
## An enemy (GDD 08, Behaviour). Each kind has its own profile (EnemyProfiles): how it notices
## you (sight cone, line of sight, hearing, a moment to notice), how far it chases (leash), how
## it moves between attacks (its pattern) and its attacks, each with a readable wind-up and a
## recovery to punish, animated with its own keyed moves (EnemyMoves):
##   Gristlehop   skirmish: darts in, bites, hops back out; leaps onto a circle
##   Rustcarapace brute: plods where it faces, turns slowly, horn jab; curls and rolls down a line
##   Mirebulb     caster: roots at mid range, spits, puffs you off up close; plants burst bulbs
##   Stormwing    orbit: circles you in the air, spits bolts; dives through along a line
##   Hexlantern   support: hides behind its allies, blinks away, wards them with a barrier
## Only a couple may wind up on one player at once (attack tokens); the rest circle and wait.
## Variants are bigger, tougher and carry elite traits; Super Elites summon adds.

signal summoned(add: Enemy)

enum State { MOVE, WINDUP, RECOVER, SPECIAL, TRAVEL, DAZED }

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
## The mode it was spawned for (scales HP and damage, Tuning.MODE_ENEMY_*); its summons share it.
var mode: Enums.Mode = Enums.Mode.NORMAL
var windup_mult: float = 1.0
var target: Combatant
## "" for regular enemies, "mini_boss" or "boss" (also the drop table key).
var boss_rank: String = ""
## Sentries (field packs, patrols) stay dormant until they see or hear a player (or are hit):
## this is how far they see (their profile's sight, scaled). 0 = awake (ambush rooms).
var aggro_range: float = 0.0
## This kind's behaviour (EnemyProfiles).
var profile: Dictionary = {}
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
## Seconds until a weapon can stun it again (counts down through the stun, then STUN_GUARD).
var _stun_guard: float = 0.0
var _attack_cd: float = 1.5
var _special_cd: float = 4.0
var _retarget: float = 0.0
var _strafe_sign: float = 1.0
var _strafe_timer: float = 0.0
var _frenzied: bool = false
var _summoned_once: bool = false
var _shield_mesh: MeshInstance3D
var _sentry_range := 0.0          # aggro_range to go back to after giving up a chase
var _notice_t := -1.0             # counting down while it notices you ("?")
var _returning := false           # gave up the chase, walking home
var _hp_at_give_up := 0.0
var _home_best := INF            # closest it has got to home on the way back
var _home_stuck := 0.0           # seconds without getting closer
var _orbit_sign := 1.0
var _bolt_cd := 1.0
var _puff_cd := 0.0
var _blink_cd := 0.0
var _travel := {}                 # a move along a line: dir, speed, left, radius, hit, on_hit
var _after_travel := State.RECOVER
var _after_time := 0.4
var _queued := Callable()         # what a special does when its tell ends
var _plate: Label3D
var _tell_hold := 0.0             # seconds left holding a telegraph-budget slot
var _marks: Node3D                # buff icons over its head, gold (GDD 17 §A)
var _marks_key := ""              # which buffs the marks show (rebuilt only when that changes)
var _buff_fx := {}                # Enums.Status -> the particles a buff shows
var _shell: MeshInstance3D        # Fortified's gold shell, flickering on hits


## kind is a key in SliceContent.ENEMIES. seed 0 = random.
func setup(p_kind: String, p_level: int, p_variant: Enums.Variant, seed_value: int = 0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL) -> void:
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
	mode = p_mode
	team = 1
	add_to_group("enemies")
	var s := StatBlock.make(d.stats[0], d.stats[1], d.stats[2], d.stats[3], d.stats[4], d.stats[5], d.stats[6])
	var g := StatBlock.make(d.growth[0], d.growth[1], d.growth[2], d.growth[3], d.growth[4], d.growth[5], d.growth[6])
	var at := StatBlock.at_level(s, g, level)
	var m := VariantRoller.mults(variant)
	at.hp *= m.hp * Difficulty.mode_hp_mult(mode)
	at.defense *= m.def
	at.spirit *= m.def
	dmg_mult = m.dmg * Difficulty.mode_dmg_mult(mode)
	reward_mult = m.reward * d.get("reward", 1.0)
	boss_rank = d.get("boss", "")
	move_speed = d.speed
	profile = EnemyProfiles.of(kind)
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
	# Where the model is wider than its capsule (a shell, wings), hits reach the model.
	hit_size = float(d.hit) * scale.x if d.has("hit") else 0.0
	_special_cd = rng.randf_range(profile.special_cd[0], profile.special_cd[1]) * 0.6
	_attack_cd = rng.randf_range(0.8, 2.0)
	_bolt_cd = rng.randf_range(0.8, 2.0)
	_orbit_sign = 1.0 if rng.randf() < 0.5 else -1.0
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
		_plate.font_size = 44
		_plate.font = UiStyle.font(0.35, 1)
		_plate.outline_size = 14
		_plate.outline_modulate = Color(0.02, 0.04, 0.07, 0.9)
		_plate.pixel_size = 0.0062   # same modest size as place names (GDD 16)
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
	if statuses.has(Enums.Status.FORTIFIED) and not result.get("dot", false):
		_flicker_shell()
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


# --- Buffs (GDD 17 §A): gold marks over its head, and what each looks like -------------------

const BUFF_GOLD := Color(1.0, 0.8, 0.28)


func _on_status_changed(kind: Enums.Status, stacks: int) -> void:
	if not StatusEffects.is_buff(kind):
		return
	_refresh_marks()
	if kind in [Enums.Status.RALLIED, Enums.Status.HASTENED]:
		_buff_particles(kind, stacks > 0)


## A row of gold buff icons over its head (constant on-screen size).
func _refresh_marks() -> void:
	if body_mesh == null:
		return
	var buffs := statuses.kinds().filter(func(k): return StatusEffects.is_buff(k))
	var key := str(buffs)
	if key == _marks_key:
		return
	_marks_key = key
	if _marks == null:
		_marks = Node3D.new()
		_marks.name = "BuffMarks"
		add_child(_marks)
	for c in _marks.get_children():
		c.queue_free()
	_marks.position.y = 2.15 + body_mesh.position.y
	_marks.scale = Vector3.ONE / maxf(scale.x, 0.1)
	for i in buffs.size():
		var sp := Sprite3D.new()
		sp.texture = StatusIcons.texture(buffs[i])
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.pixel_size = 0.0065
		sp.no_depth_test = true
		sp.render_priority = 2
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.modulate = BUFF_GOLD.lightened(0.2)
		sp.position.x = (i - (buffs.size() - 1) * 0.5) * 0.48
		_marks.add_child(sp)


## Rallied: gold motes drifting up round it. Hastened: streaks blown back from its feet.
func _buff_particles(kind: Enums.Status, on: bool) -> void:
	if not on:
		if _buff_fx.has(kind) and is_instance_valid(_buff_fx[kind]):
			_buff_fx[kind].emitting = false
			var fx: Node = _buff_fx[kind]
			if is_inside_tree():
				get_tree().create_timer(1.0, false).timeout.connect(func(): if is_instance_valid(fx): fx.queue_free())
			else:
				fx.queue_free()
		_buff_fx.erase(kind)
		return
	if _buff_fx.has(kind) and is_instance_valid(_buff_fx[kind]):
		return
	var p := CPUParticles3D.new()
	var mesh := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mesh.material = mat
	p.mesh = mesh
	p.local_coords = false
	p.color = BUFF_GOLD
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.9))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = fade
	if kind == Enums.Status.RALLIED:
		mesh.size = Vector2(0.07, 0.07)
		p.amount = 14
		p.lifetime = 1.1
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.6
		p.direction = Vector3.UP
		p.spread = 15.0
		p.gravity = Vector3.ZERO
		p.initial_velocity_min = 0.5
		p.initial_velocity_max = 0.9
		p.position.y = 0.9
	else:
		mesh.size = Vector2(0.05, 0.3)
		p.color = Color(1.0, 0.92, 0.65)
		p.amount = 10
		p.lifetime = 0.35
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_axis = Vector3.UP
		p.emission_ring_radius = 0.45
		p.emission_ring_inner_radius = 0.2
		p.emission_ring_height = 0.05
		p.direction = Vector3(0, 0.15, 1)
		p.spread = 10.0
		p.gravity = Vector3.ZERO
		p.initial_velocity_min = 1.5
		p.initial_velocity_max = 2.5
		p.position.y = 0.12
	add_child(p)
	_buff_fx[kind] = p


## Fortified: a gold shell flickers round it as a blow lands (and takes a quarter off).
func _flicker_shell() -> void:
	if body_mesh == null or not is_inside_tree():
		return
	if _shell == null:
		_shell = MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.95
		sp.height = 1.9
		_shell.mesh = sp
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(BUFF_GOLD, 0.0)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_shell.material_override = mat
		_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shell.position.y = body_mesh.position.y
		add_child(_shell)
	var m := _shell.material_override as StandardMaterial3D
	m.albedo_color.a = 0.45
	var tw := _shell.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, 0.25)


func _on_barrier_broken() -> void:
	popup_text("Ward broken", Color(0.6, 0.6, 1.0))


func _on_died() -> void:
	EnemyProfiles.drop_token(self)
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
			if pc and not pc.is_dead() and AttackTelegraph.point_in_circle(pc.global_position, center, radius, pc.telegraph_margin()):
				pc.receive(DamageCalc.roll(hit_rng,
					DamageCalc.unblockable(raw, pc.stats.spirit, pc.stats.get_res(elem)), false)))


# --- Brain --------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_stun_guard = maxf(_stun_guard - delta, 0.0)
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	_retarget -= delta
	if _retarget <= 0.0 or not is_instance_valid(target) or target.is_dead():
		_retarget = 1.0
		target = _nearest_player()
	if not is_instance_valid(target):
		_stop()
		move_and_slide()
		return
	if _home == Vector3.INF:
		_home = global_position
	if _returning:
		_return_home(delta)
		move_and_slide()
		return
	if aggro_range > 0.0:
		_sentry(delta)
		move_and_slide()
		return
	if _state in [State.MOVE, State.WINDUP] and EnemyProfiles.past_leash(profile, _home, global_position, target.global_position):
		_give_up()
		move_and_slide()
		return
	_check_frenzy()
	_check_summon()
	_tick_tell(delta)
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	_special_cd -= delta
	_attack_cd -= delta
	_bolt_cd -= delta
	_puff_cd -= delta
	_blink_cd -= delta
	_timer -= delta
	match _state:
		State.MOVE:
			if _special_cd <= 0.0 and dist < _special_range() and dist >= profile.special_range[0] \
					and _special_ready(to) and claim_tell(float(profile.tell) * windup_mult):
				_start_special()
			else:
				_pattern(to, dist, delta)
		State.WINDUP:
			_stop()
			face(to, delta, _turn() * 0.25)    # it tracks you a little while it winds up
			if _timer <= 0.0:
				_melee()
		State.RECOVER, State.DAZED:
			_stop()
			if _timer <= 0.0:
				_state = State.MOVE
				EnemyProfiles.drop_token(self, "melee")
		State.SPECIAL:
			_stop()
			if _timer <= 0.0:
				if _queued.is_valid():
					var q := _queued
					_queued = Callable()
					q.call()
				else:
					_state = State.MOVE
		State.TRAVEL:
			_travel_step(delta)
	move_and_slide()


func _turn() -> float:
	return profile.get("turn", 8.0)


func _pattern(to: Vector3, dist: float, delta: float) -> void:
	match profile.pattern:
		"skirmish": _pattern_skirmish(to, dist, delta)
		"brute": _pattern_brute(to, dist, delta)
		"caster": _pattern_caster(to, dist, delta)
		"orbit": _pattern_orbit(to, dist, delta)
		"support": _pattern_support(to, dist, delta)


## How close it has to be to start a blow (bigger variants reach further).
func _reach() -> float:
	return profile.get("reach", 1.7) + scale.x * 0.4


## Darts in (zig-zagging), bites, hops back out; without an attack slot it circles at a distance.
func _pattern_skirmish(to: Vector3, dist: float, delta: float) -> void:
	face(to, delta, _turn())
	var dir := to.normalized()
	if dist < float(profile.ring) + 1.0 and not _token("melee"):
		_circle(to, dist, float(profile.ring), 0.8)
		return
	if dist < _reach():
		_begin_windup()
		return
	var zig := dir.rotated(Vector3.UP, 0.45 * sin(Time.get_ticks_msec() * 0.006 + get_instance_id()))
	_move_dir(zig if dist > 2.5 else dir, 1.0)


## Walks where it faces and turns slowly, so you can get round its side.
func _pattern_brute(to: Vector3, dist: float, delta: float) -> void:
	face(to, delta, _turn())
	var facing := _facing_angle(to)
	if dist < _reach() and facing < 40.0:
		if _token("melee"):
			_begin_windup()
			return
	if dist < float(profile.ring) and not _token("melee"):
		_stop()
		return
	if dist < _reach() * 0.8:
		_stop()
		return
	var fwd := forward()
	fwd.y = 0.0
	_move_dir(fwd.normalized(), clampf(1.0 - facing / 120.0, 0.2, 1.0))


## Roots itself at mid range; backs off if you come close and puffs you away if you get in.
func _pattern_caster(to: Vector3, dist: float, delta: float) -> void:
	face(to, delta, _turn())
	var band: Array = profile.band
	if dist < float(profile.puff_range) and _puff_cd <= 0.0 \
			and claim_tell(float(profile.puff_tell) * windup_mult):
		_puff()
		return
	if dist > band[1]:
		_move_dir(to.normalized(), 1.0)
	elif dist < band[0]:
		_move_dir(-to.normalized(), 0.7)
	else:
		_stop()
	_try_bolt(dist)


## Circles you in the air at its orbit radius, now and then turning back the other way.
func _pattern_orbit(to: Vector3, dist: float, delta: float) -> void:
	face(to, delta, _turn())
	_strafe_timer -= delta
	if _strafe_timer <= 0.0:
		_strafe_timer = rng.randf_range(2.5, 4.0)
		_orbit_sign = -_orbit_sign
	var dir := to.normalized()
	var tangent := dir.cross(Vector3.UP) * _orbit_sign
	var radial := dir * clampf((dist - float(profile.orbit)) / 2.0, -1.0, 1.0)
	_move_dir((tangent + radial).normalized(), 1.0)
	_try_bolt(dist)


## Keeps its allies between itself and you; blinks away when you reach it.
func _pattern_support(to: Vector3, dist: float, delta: float) -> void:
	face(to, delta, _turn())
	if dist < float(profile.blink_range) and _blink_cd <= 0.0:
		_blink()
		return
	var hide := hide_spot(global_position, target.global_position, _ally_positions())
	if hide != Vector3.INF:
		var go := hide - global_position
		go.y = 0.0
		if go.length() > 0.8:
			_move_dir(go.normalized(), 1.0)
		else:
			_stop()
	else:
		var band: Array = profile.band
		if dist > band[1]:
			_move_dir(to.normalized(), 1.0)
		elif dist < band[0]:
			_move_dir(-to.normalized(), 0.9)
		else:
			_stop()
	_try_bolt(dist)


## Where a support hides: behind its allies' middle, as seen from the player (INF = no allies).
static func hide_spot(me: Vector3, player: Vector3, allies: Array) -> Vector3:
	if allies.is_empty():
		return Vector3.INF
	var mid := Vector3.ZERO
	for a in allies:
		mid += a
	mid /= allies.size()
	var away := mid - player
	away.y = 0.0
	if away.length() < 0.1:
		away = me - player
		away.y = 0.0
	return mid + away.normalized() * 3.0


func _ally_positions() -> Array:
	var out := []
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != self and e is Enemy and not e.is_dead() and e.aggro_range <= 0.0 \
				and e.global_position.distance_to(global_position) < 15.0:
			out.append(e.global_position)
	return out


## Holds a ring round you, sidestepping, while it waits for a turn to attack.
func _circle(to: Vector3, dist: float, ring: float, speed: float) -> void:
	var dir := to.normalized()
	_strafe_timer -= get_physics_process_delta_time()
	if _strafe_timer <= 0.0:
		_strafe_timer = rng.randf_range(1.2, 2.4)
		_strafe_sign = -_strafe_sign
	if dist > ring + 0.8:
		_move_dir(dir, speed)
	elif dist < ring - 0.8:
		_move_dir(-dir, speed)
	else:
		_move_dir(dir.cross(Vector3.UP) * _strafe_sign, speed * 0.7)


func _facing_angle(to: Vector3) -> float:
	var f := forward()
	f.y = 0.0
	return rad_to_deg(f.normalized().angle_to(to.normalized())) if to.length() > 0.01 else 0.0


func _token(kind: String) -> bool:
	return boss_rank != "" or EnemyProfiles.take_token(target, self, kind)


## The telegraph budget (GDD 17 §A): takes a "special" slot on its target for the tell's length.
## False if two others are already winding up on that player: this one waits. Bosses always
## get theirs (so their adds wait instead).
func claim_tell(seconds: float, force: bool = false) -> bool:
	if not is_instance_valid(target):
		return true
	if not EnemyProfiles.take_token(target, self, "special", force or boss_rank != ""):
		return false
	_tell_hold = maxf(_tell_hold, seconds)
	return true


## Gives the telegraph slot back once the tell has played out.
func _tick_tell(delta: float) -> void:
	if _tell_hold > 0.0:
		_tell_hold -= delta
		if _tell_hold <= 0.0:
			EnemyProfiles.drop_token(self, "special")


# --- Perception, leash --------------------------------------------------------------

## A dormant sentry: ambles about until it sees or hears you, takes a moment to notice ("?"),
## then commits ("!") and wakes its pack.
func _sentry(delta: float) -> void:
	if _home == Vector3.INF:
		_home = global_position
	_stop()
	if hp < max_hp:
		wake()
		return
	var p := target.global_position
	var mult := aggro_range / maxf(float(profile.sight), 0.1)
	var sees := EnemyProfiles.perceives(profile, global_position, forward(), p,
		Vector2(target.velocity.x, target.velocity.z).length(), _clear_line(target), mult)
	if _notice_t >= 0.0:
		var to := p - global_position
		to.y = 0.0
		face(to, delta, _turn())
		_notice_t -= delta
		if _notice_t <= 0.0:
			_notice_t = -1.0
			if sees or global_position.distance_to(p) <= aggro_range * 1.25:
				wake()
		return
	if sees:
		_notice_t = float(profile.notice) * windup_mult
		popup_text("?", Color(1.0, 0.95, 0.6))
		return
	if wander_radius > 0.0:
		_wander(delta)


## A clear line from its eyes to the target (walls and terrain block; other creatures don't).
func _clear_line(t: Node3D) -> bool:
	if not is_inside_tree():
		return true
	var space := get_world_3d().direct_space_state
	if space == null:
		return true
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.0, 0), t.global_position + Vector3(0, 1.0, 0))
	q.exclude = [get_rid(), (t as CollisionObject3D).get_rid()] if t is CollisionObject3D else [get_rid()]
	var hit := space.intersect_ray(q)
	return hit.is_empty() or hit.collider is Combatant


## Makes this a dormant sentry with its kind's senses (range_mult scales them), ambling within
## `wander` metres of where it stands.
func make_sentry(wander: float = 0.0, range_mult: float = 1.0) -> void:
	aggro_range = float(profile.sight) * range_mult
	_sentry_range = aggro_range
	wander_radius = wander


## Too far from home: stop, walk back and heal up, and go back to watching.
func _give_up() -> void:
	_returning = true
	_hp_at_give_up = hp
	_home_best = INF
	_home_stuck = 0.0
	_state = State.MOVE
	EnemyProfiles.drop_token(self)
	popup_text("...", Color(0.8, 0.8, 0.8))


func _return_home(delta: float) -> void:
	# Hit on the way back by someone near home: it turns and fights again.
	if hp < _hp_at_give_up and target.global_position.distance_to(_home) <= float(profile.leash) * 1.2:
		_returning = false
		return
	_hp_at_give_up = hp
	var to := _home - global_position
	to.y = 0.0
	# Blocked on the way (a ledge, a rock): wherever it got to becomes home.
	if to.length() < _home_best - 0.1:
		_home_best = to.length()
		_home_stuck = 0.0
	else:
		_home_stuck += delta
	if _home_stuck > 1.5:
		_home = global_position
		to = Vector3.ZERO
	if to.length() < 0.6:
		_returning = false
		hp = max_hp
		aggro_range = _sentry_range if _sentry_range > 0.0 else float(profile.sight)
		_notice_t = -1.0
		_stop()
		return
	face(to, delta, _turn())
	_move_dir(to.normalized(), 1.2)


func _dormant() -> bool:
	return aggro_range > 0.0


## Wakes this enemy, and any dormant pack mates close by (they fight as a pack). A Hexlantern
## calls out to everything within its call range.
func wake() -> void:
	if aggro_range <= 0.0:
		return
	if _sentry_range <= 0.0:
		_sentry_range = aggro_range
	aggro_range = 0.0
	_notice_t = -1.0
	popup_text("!", Color(1.0, 0.85, 0.3))
	if not is_inside_tree():
		return
	var link: float = profile.get("call", PACK_LINK)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != self and e is Enemy and e.aggro_range > 0.0 and e.global_position.distance_to(global_position) <= link:
			e.wake()


## A slow amble between random spots near home, with pauses.
func _wander(delta: float) -> void:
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
	return move_speed * (EliteTraits.FRENZY_SPEED if _frenzied else 1.0) * statuses.move_mult()


## How long a recovery lasts: Rallied enemies recover faster (never a shorter tell).
func _recovery(seconds: float) -> float:
	return seconds / statuses.attack_speed_mult()


func _move_dir(dir: Vector3, mult: float) -> void:
	velocity.x = dir.x * _speed() * mult
	velocity.z = dir.z * _speed() * mult


func _stop() -> void:
	velocity.x = 0.0
	velocity.z = 0.0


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
		add.setup(kind, level, Enums.Variant.NORMAL, rng.randi() | 1, mode)
		for g in get_groups():
			if String(g).begins_with("room_"):
				add.add_to_group(g)
		get_parent().add_child(add)
		var ang := TAU * i / EliteTraits.SUPER_SUMMON_COUNT
		add.global_position = global_position + Vector3(cos(ang), 0, sin(ang)) * 2.5 * scale.x
		summoned.emit(add)


# --- Attacks ------------------------------------------------------------------------

func _special_range() -> float:
	return float(profile.special_range[1])


## Some specials need lining up first: the beetle only rolls where it's already facing.
func _special_ready(to: Vector3) -> bool:
	if profile.special == "roll":
		return _facing_angle(to) < 25.0
	if profile.special == "ward":
		return not _ally_positions().is_empty() or hp < max_hp
	return true


## A hit on a player. `guardable`: a raised shield blocks it (blows and shots; the telegraphed
## specials go through a guard, and only a parry or stepping out stops them).
func _deal(target_c: Combatant, expected: float, can_block: bool, guardable: bool = can_block) -> void:
	var result := DamageCalc.roll(rng, expected * statuses.damage_out_mult(), can_block,
		target_c.stats.speed, stats.speed)
	# Unblockable hits are the telegraphed specials: a player can step out of them.
	result["telegraphed"] = not can_block
	result["guardable"] = guardable
	target_c.receive(result, self)
	if has_trait(EliteTraits.Trait.VAMPIRIC) and not is_dead():
		hp = minf(hp + result.damage * EliteTraits.VAMPIRIC_SHARE, max_hp)


func _players_where(pred: Callable) -> Array:
	return get_tree().get_nodes_in_group("players").filter(
		func(p): return p is Combatant and not p.is_dead() and pred.call(p))


func _begin_windup() -> void:
	_state = State.WINDUP
	_timer = float(profile.get("windup", 0.55)) * windup_mult
	animate(EnemyMoves.basic(kind, "windup", "windup"), _timer + 0.1)
	_stop()


## The basic blow at the end of the wind-up (blockable).
func _melee() -> void:
	_state = State.RECOVER
	_timer = _recovery(float(profile.get("recover", 0.7)) * windup_mult)
	if not is_instance_valid(target):
		return
	var to := target.global_position - global_position
	to.y = 0.0
	animate(EnemyMoves.basic(kind, "strike", "strike"), 0.4)
	Sfx.play("whoosh", global_position + Vector3(0, 1, 0), -13.0, 0.8 * size_pitch())
	if to.length() <= _reach() + target.hit_radius() and _facing_angle(to) < 70.0:
		_deal(target, DamageCalc.physical(0.0, stats.strength * dmg_mult, 0.0, 1.0,
			target.stats.defense, target.stats.get_res(element)), true)
	if _state == State.DAZED:   # parried
		return
	if profile.pattern == "skirmish":
		# Bite and get out: a hop straight back.
		var back := -to.normalized() if to.length() > 0.01 else -forward()
		_begin_travel(back, float(profile.hop_back), float(profile.hop_back) / 0.4, "gh_hop_back",
			0.0, Callable(), State.RECOVER, _timer)


## A shot from range when its cooldown is up and it has a slot.
func _try_bolt(dist: float) -> void:
	if _bolt_cd > 0.0 or dist > 13.0 or not _clear_line(target):
		return
	if not _token("ranged"):
		return
	_bolt_cd = _recovery(float(profile.bolt_cd) * windup_mult)
	var shot := EnemyMoves.basic(kind, "shot", "shoot")
	var len := 0.5
	animate(shot, len)
	var delay := CreatureModel.contact_time(shot, len)
	if is_inside_tree() and delay > 0.0:
		get_tree().create_timer(delay, false).timeout.connect(_fire_bolt)
	else:
		_fire_bolt()


func _fire_bolt() -> void:
	EnemyProfiles.drop_token(self, "ranged")
	if not is_inside_tree() or is_dead() or not is_instance_valid(target):
		return
	var aim := target.global_position - global_position
	aim.y = 0.0
	var color: Color = {"caster": Color(0.3, 0.7, 1.0), "ranged": Color(1.0, 1.0, 0.5),
		"support": Color(0.6, 0.3, 0.9)}.get(role, Color.WHITE)
	var spell_like := role != "ranged"
	var p := Projectile.fire(get_parent(), global_position + Vector3(0, 1.0 + body_mesh.position.y * 0.5, 0),
		aim, 16.0 if spell_like else 22.0, 16.0, func(t: Combatant): _bolt_hit(t, spell_like),
		color, false, 0.2)
	p.target_group = &"players"


func _bolt_hit(t: Combatant, spell_like: bool) -> void:
	if spell_like:
		_deal(t, DamageCalc.spell(14.0, stats.wisdom * dmg_mult, 0.0, t.stats.spirit, t.stats.get_res(element)), false, true)
	else:
		_deal(t, DamageCalc.physical(0.0, stats.strength * dmg_mult * 0.8, 0.0, 1.0,
			t.stats.defense, t.stats.get_res(element)), true)


## The kind's telegraphed special (GDD 08 roster).
func _start_special() -> void:
	_state = State.SPECIAL
	_special_cd = rng.randf_range(profile.special_cd[0], profile.special_cd[1])
	var tell: float = float(profile.tell) * windup_mult
	match profile.special:
		"pounce": _pounce(tell)
		"roll": _roll(tell)
		"bulbs": _bulbs(tell)
		"dive": _dive(tell)
		"ward": _ward(tell)
		_:
			_timer = 0.5


## Gristlehop: crouches, then leaps through the air onto the circle as it lands.
func _pounce(tell: float) -> void:
	var at := target.global_position
	var t := AttackTelegraph.circle(get_parent(), at, 2.2 * scale.x, tell)
	t.landed.connect(_on_slam_landed)
	var flight := 0.35
	animate(EnemyMoves.basic(kind, "windup", "gh_coil"), tell - flight)
	_timer = maxf(tell - flight, 0.05)
	_queued = func():
		var to := at - global_position
		to.y = 0.0
		_begin_travel(to.normalized() if to.length() > 0.01 else forward(), to.length(), to.length() / flight,
			"gh_leap", 0.0, Callable(), State.RECOVER, 0.6 * windup_mult)


## Rustcarapace: curls up (the tell), then rolls down the line; anything in its way is hit once.
## It comes up dazed at the end: the time to punish it.
func _roll(tell: float) -> void:
	var dir := forward()
	dir.y = 0.0
	dir = dir.normalized()
	var length := minf(global_position.distance_to(target.global_position) + 4.0, 11.0)
	var width := 1.6 * scale.x
	AttackTelegraph.line(get_parent(), global_position, dir, length, width, tell)
	animate("rc_curl", tell)
	_timer = tell
	_queued = func():
		_begin_travel(dir, length, float(profile.roll_speed), "rc_roll", width * 0.5 + 0.3,
			func(pc: Combatant): _deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * 1.6,
				pc.stats.spirit, pc.stats.get_res(Enums.Element.GROUND)), false),
			State.DAZED, float(profile.dazed) * windup_mult, "rc_dazed")


## Mirebulb: sinks and plants three bulbs that burst (circles), one under you.
func _bulbs(tell: float) -> void:
	animate("mb_plant", 0.9)
	_timer = 1.0
	for i in 3:
		var off := Vector3(rng.randf_range(-2.5, 2.5), 0, rng.randf_range(-2.5, 2.5)) if i > 0 else Vector3.ZERO
		var t := AttackTelegraph.circle(get_parent(), target.global_position + off, 1.6 * scale.x, tell)
		t.landed.connect(_on_bulb_burst)


## Mirebulb up close: a quick squash-and-burst around itself that pushes you away.
func _puff() -> void:
	_state = State.SPECIAL
	_puff_cd = float(profile.puff_cd)
	var tell: float = float(profile.puff_tell) * windup_mult
	var r: float = float(profile.puff_radius) * scale.x
	animate("mb_puff", tell / EnemyMoves.CONTACT["mb_puff"])
	_timer = tell + 0.3
	var t := AttackTelegraph.circle(get_parent(), global_position, r, tell)
	t.landed.connect(func(center: Vector3, radius: float):
		if not is_inside_tree() or is_dead():
			return
		for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, center, radius, p.telegraph_margin())):
			_deal(pc, DamageCalc.spell(10.0, stats.wisdom * dmg_mult * 0.6, 0.0, pc.stats.spirit,
				pc.stats.get_res(Enums.Element.WATER)), false)
			var away: Vector3 = pc.global_position - center
			away.y = 0.0
			if pc.has_method("shove"):
				pc.shove(away.normalized() * 9.0))


## Stormwing: rears up wings flared (the tell), then dives along the line and out the far end.
func _dive(tell: float) -> void:
	var dir := target.global_position - global_position
	dir.y = 0.0
	dir = dir.normalized()
	var length := minf(global_position.distance_to(target.global_position) + 4.0, 14.0)
	var width := 1.6 * scale.x
	AttackTelegraph.line(get_parent(), global_position, dir, length, width, tell)
	animate("sw_rear", tell)
	_timer = tell
	_queued = func():
		_begin_travel(dir, length, float(profile.dive_speed), "sw_dive", width * 0.5 + 0.3,
			func(pc: Combatant): _deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * 1.6,
				pc.stats.spirit, pc.stats.get_res(Enums.Element.THUNDER)), false),
			State.RECOVER, 0.5 * windup_mult)


## Hexlantern: lifts its arms and wards every ally in range with a barrier.
func _ward(tell: float) -> void:
	animate("hx_ward", tell / EnemyMoves.CONTACT["hx_ward"])
	_timer = tell + 0.2
	var t := AttackTelegraph.circle(get_parent(), global_position, 7.0, tell, AttackTelegraph.BUFF)
	t.landed.connect(_on_ward_landed)


## Hexlantern: folds away to nothing and reappears out of reach, toward its allies.
func _blink() -> void:
	_state = State.SPECIAL
	_blink_cd = float(profile.blink_cd)
	var away := global_position - target.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else -forward()
	var hide := hide_spot(global_position, target.global_position, _ally_positions())
	var dir := away
	if hide != Vector3.INF:
		var h := hide - global_position
		h.y = 0.0
		if h.length() > 1.0 and h.normalized().dot(away) > -0.3:
			dir = h.normalized()
	animate("hx_blink", 0.6)
	_timer = 0.27
	_queued = func(): _begin_travel(dir, 7.0, 7.0 / 0.08, "", 0.0, Callable(), State.RECOVER, 0.3)


## Moves along a line at `speed` for `length` metres (it collides on the way), playing `action`
## over the trip; players within `radius` of it are hit once each by `on_hit`. Then `after`.
func _begin_travel(dir: Vector3, length: float, speed: float, action: String, radius: float,
		on_hit: Callable, after: State, after_time: float, after_action: String = "") -> void:
	var d := Vector3(dir.x, 0, dir.z).normalized()
	var duration := length / maxf(speed, 0.01)
	_travel = {"dir": d, "speed": speed, "left": duration, "radius": radius, "hit": [], "on_hit": on_hit,
		"after_action": after_action}
	_after_travel = after
	_after_time = _recovery(after_time) if after == State.RECOVER else after_time
	_state = State.TRAVEL
	face(d, 1.0, 1000.0)
	if action != "":
		animate(action, duration)


func _travel_step(delta: float) -> void:
	velocity.x = _travel.dir.x * _travel.speed
	velocity.z = _travel.dir.z * _travel.speed
	if _travel.radius > 0.0 and _travel.on_hit.is_valid():
		for pc in _players_where(func(p): return Vector2(p.global_position.x - global_position.x,
				p.global_position.z - global_position.z).length() <= _travel.radius + p.hit_radius() - 0.5):
			if not (pc in _travel.hit):
				_travel.hit.append(pc)
				_travel.on_hit.call(pc)
				if _state != State.TRAVEL:   # parried mid-run
					return
	_travel.left -= delta
	if _travel.left <= 0.0:
		_stop()
		_state = _after_travel
		_timer = _after_time
		if _travel.after_action != "":
			animate(_travel.after_action, _after_time)


## Weapon stuns (not parries) need it not to be a boss and not freshly stunned.
func can_be_stunned() -> bool:
	return boss_rank == "" and _stun_guard <= 0.0


## Parried: it reels, open to punishment, and whatever it was about to do is dropped.
func stun(seconds: float) -> void:
	if is_dead():
		return
	_stun_guard = seconds + Tuning.STUN_GUARD
	_queued = Callable()
	_travel = {}
	_state = State.DAZED
	_timer = seconds
	_tell_hold = 0.0
	_stop()
	EnemyProfiles.drop_token(self)
	animate("stunned", seconds)
	popup_text("Stunned!", Color(1.0, 0.95, 0.6))
	_stars(seconds)


## A little ring of stars over its head while it's stunned.
func _stars(seconds: float) -> void:
	if not is_inside_tree():
		return
	var ring := Node3D.new()
	ring.name = "StunStars"
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.92, 0.45)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 3:
		var m := MeshInstance3D.new()
		var p := PrismMesh.new()
		p.size = Vector3(0.16, 0.16, 0.05)
		m.mesh = p
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := TAU * i / 3.0
		m.position = Vector3(cos(a), 0, sin(a)) * 0.45
		ring.add_child(m)
	add_child(ring)
	var top := 1.3 + body_mesh.position.y
	ring.position = Vector3(0, top, 0)
	var tw := ring.create_tween()
	tw.tween_property(ring, "rotation:y", TAU * seconds * 1.2, seconds)
	tw.tween_callback(ring.queue_free)


func _on_slam_landed(center: Vector3, radius: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	get_tree().call_group("camera_rig", "add_trauma", 0.35)
	Sfx.play("hit_blunt", center, 0.0, 0.6)
	for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, center, radius, p.telegraph_margin())):
		_deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * 1.8, pc.stats.spirit,
			pc.stats.get_res(Enums.Element.GROUND)), false)


func _on_bulb_burst(center: Vector3, radius: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, center, radius, p.telegraph_margin())):
		_deal(pc, DamageCalc.spell(30.0, stats.wisdom * dmg_mult, 0.0, pc.stats.spirit,
			pc.stats.get_res(Enums.Element.WATER)), false)


## Hexlantern ward: a barrier worth 25% of max HP on every ally in range (itself included).
func _on_ward_landed(center: Vector3, radius: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	for e in get_tree().get_nodes_in_group("enemies"):
		var ally := e as Combatant
		if ally and not ally.is_dead() and AttackTelegraph.point_in_circle(ally.global_position, center, radius):
			ally.barrier = maxf(ally.barrier, ally.max_hp * 0.25)
			ally.popup_text("Warded", Color(0.6, 0.6, 1.0))
