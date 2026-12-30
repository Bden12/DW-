class_name Sluiceguard
extends Enemy
## Mini-boss of the Drowned Spire (GDD 08/09): an armored gate-keeper. Walks you down and
## swings like a melee enemy, and rotates through three telegraphed specials:
##   Shield Charge — a long line toward you, then it barrels down it (a real run, it collides)
##   Floodgate     — a wide circle around itself (get out of melee range)
##   Sluice Jets   — four jets in a cross (or an X) from its body
## It drops the Spire Key.

const MOVES := ["charge", "floodgate", "jets"]

## Step 636 (plan row BL1): drawn this much bigger. Its capsule, hit radius and height in SliceContent are scaled
## to match (0.9, 0.95 and 2.1 before).
const MODEL_SCALE := 1.4
## The charge: the lane drawn on the floor, and the travel radius that makes its hit (radius + your body - 0.5,
## about half the lane) as wide as the bigger body.
const CHARGE_WIDTH := 3.2
const CHARGE_RADIUS := 1.7

var _move_index: int = 0
var _parried_t: float = 0.0        # seconds its armour stays open after a parry
var _aegis: MeshInstance3D
var _aegis_alpha: float = 0.0
var _guard_say_t: float = 0.0
var _jets_diagonal: bool = false
var _cue_shown: bool = false       # the parry cue has fired for this wind-up
var _cue_node: Node3D

## The saved flag (progress.quests_done) for the first-meeting tip: once per save.
const TIP_FLAG := &"tip_sluiceguard"
## The parry cue appears this long before the blow lands: the player's window (Tuning.PARRY_WINDOW)
## plus a reaction beat, so pressing block on the cue parries it.
const CUE_LEAD := 0.12


func setup(p_kind: String, p_level: int, p_variant: Enums.Variant, seed_value: int = 0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, p_affinity: int = 0) -> void:
	super(p_kind, p_level, p_variant, seed_value, p_mode, p_affinity)
	if model:
		model.scale = Vector3.ONE * MODEL_SCALE


## Armoured: it takes Tuning.SLUICEGUARD_GUARD_MULT of every hit unless it was parried in the
## last Tuning.SLUICEGUARD_OPEN seconds. A guarded hit says so (at most every 1.5 s) and ripples
## the aegis; a parry cracks the aegis open.
func guarded() -> bool:
	return _parried_t <= 0.0


func modify_incoming(damage: float, result: Dictionary) -> float:
	damage = super(damage, result)
	if result.get("dot", false) or result.get("heal", false) or not guarded():
		return damage
	if _guard_say_t <= 0.0 and is_inside_tree():
		_guard_say_t = 1.5
		popup_text("Guarded", Color(0.62, 0.72, 0.84))
	_aegis_alpha = 0.5
	return damage * Tuning.SLUICEGUARD_GUARD_MULT


func on_parried() -> void:
	var was := guarded()
	_parried_t = Tuning.SLUICEGUARD_OPEN
	if was and is_inside_tree():
		popup_text("Guard broken!", Color(1.0, 0.95, 0.6))
		Sfx.play("strike_metal", global_position + Vector3(0, 1.0 * MODEL_SCALE, 0), -2.0)
		ImpactFx.burst(get_parent(), global_position + Vector3(0, 1.1 * MODEL_SCALE, 0), Vector3.UP, Color(0.75, 0.88, 1.0), 14)
		_aegis_alpha = 1.0   # it flashes, then drains away


## The tip's words, with the player's real block button (the pad when one was used last).
static func tip_text() -> String:
	var device := "pad" if PlayerInput.using_pad() else "key"
	return "Sluiceguard: its shield blocks hits. Parry (%s) its strike to break its guard." % \
		PlayerInput.short_name("block", device)


## First meeting: tell the player once per save. Returns whether the tip was given.
func _meet_tip() -> bool:
	var pc := target as PlayerController
	if pc == null or pc.progress == null or pc.progress.quests_done.has(TIP_FLAG):
		return false
	pc.progress.quests_done[TIP_FLAG] = true
	pc.notify.emit(tip_text())
	return true


## True while the parry window of its strike is open or about to be (the cue is up).
func parry_cue_active() -> bool:
	return _cue_shown and _state == State.WINDUP


func _begin_windup() -> void:
	super()
	_cue_shown = false
	_meet_tip()


## A bright flash and a shield-and-bang icon over the mace (a shape, not only colour), with a
## chime, at the moment pressing block parries the blow.
func _parry_cue() -> void:
	_cue_shown = true
	Sfx.play("guard_up", global_position + Vector3(0, 1.6, 0), -2.0, 1.8)
	if not is_inside_tree():
		return
	ImpactFx.burst(get_parent(), global_position + Vector3(0, 1.8 * MODEL_SCALE, 0), Vector3.UP, Color(1.0, 1.0, 0.85), 10)
	if _cue_node == null:
		var l := Label3D.new()
		l.text = "◆ PARRY ◆"
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.fixed_size = false
		l.pixel_size = 0.012
		l.font_size = 56
		l.outline_size = 16
		l.modulate = Color(1.0, 1.0, 0.8)
		l.outline_modulate = Color(0.1, 0.12, 0.2)
		l.position = Vector3(0, body_top + 0.8, 0)
		add_child(l)
		_cue_node = l
	_cue_node.visible = true


func _physics_process(delta: float) -> void:
	super(delta)
	if _state == State.WINDUP and not _cue_shown and _timer <= Tuning.PARRY_WINDOW + CUE_LEAD:
		_parry_cue()
	if _cue_node != null and _state != State.WINDUP:
		_cue_node.visible = false
	_parried_t = maxf(_parried_t - delta, 0.0)
	_guard_say_t = maxf(_guard_say_t - delta, 0.0)
	_update_aegis(delta)


## The armour you see: a thin steel-blue bubble while it is guarded (blue = safe for it, not a
## danger mark), cracked away by a parry; it flickers back for the last second of the window.
func _update_aegis(delta: float) -> void:
	if not is_inside_tree():
		return
	var rest := 0.0
	if guarded():
		rest = 0.16
	elif _parried_t < 1.0:
		rest = 0.1 * (1.0 - _parried_t) * (0.5 + 0.5 * sin(Sim.ms() * 0.03))   # re-forming
	_aegis_alpha = move_toward(_aegis_alpha, rest, delta * (1.6 if _aegis_alpha > rest else 0.6))
	if _aegis == null:
		if _aegis_alpha <= 0.001:
			return
		_aegis = MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 1.25 * MODEL_SCALE
		sp.height = 2.5 * MODEL_SCALE
		_aegis.mesh = sp
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.55, 0.75, 0.95, 0.0)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_aegis.material_override = mat
		_aegis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_aegis.position.y = 1.1 * MODEL_SCALE
		add_child(_aegis)
	(_aegis.material_override as StandardMaterial3D).albedo_color.a = _aegis_alpha
	_aegis.visible = _aegis_alpha > 0.005


func _special_range() -> float:
	return 14.0


func _start_special() -> void:
	_state = State.SPECIAL
	_special_cd = rng.randf_range(4.0, 6.0) * windup_mult
	var extra := hard_move_time()
	if extra > 0.0:
		_timer = extra
		return
	var move: String = MOVES[_move_index % MOVES.size()]
	_move_index += 1
	match move:
		"charge":
			# Shield up (the tell), then it barrels down the line: anyone in its way is hit once.
			var dir := target.global_position - global_position
			dir.y = 0.0
			dir = dir.normalized()
			var length := minf(global_position.distance_to(target.global_position) + 5.0, 16.0)
			var tell := 1.0 * windup_mult
			AttackTelegraph.line(get_parent(), global_position, dir, length, CHARGE_WIDTH, tell)
			animate("sg_shield", tell)
			face(dir, 1.0, 1000.0)
			_timer = tell
			_queued = func():
				_begin_travel(dir, length - 1.0, float(profile.charge_speed), "sg_charge", CHARGE_RADIUS,
					func(pc: Combatant): _deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * 1.8,
						pc.stats.spirit, pc.stats.get_res(Enums.Element.GROUND)), false),
					State.RECOVER, 0.5 * windup_mult)
		"floodgate":
			animate("special", 1.3 * windup_mult / CreatureModel.CONTACT["special"])
			_timer = 1.6 * windup_mult
			var t := AttackTelegraph.circle(get_parent(), global_position, 5.5, 1.3 * windup_mult)
			t.landed.connect(_floodgate_landed)
		"jets":
			animate("sg_brace", 1.1 * windup_mult)
			_timer = 1.3 * windup_mult
			var base := PI / 4.0 if _jets_diagonal else 0.0
			_jets_diagonal = not _jets_diagonal
			for i in 4:
				var a := base + i * PI / 2.0
				var dir := Vector3(sin(a), 0, cos(a))
				var start := global_position
				var t := AttackTelegraph.line(get_parent(), start, dir, 15.0, 2.2, 1.1 * windup_mult)
				t.landed.connect(func(_c, l): _jet_landed(start, dir, l))


func _floodgate_landed(center: Vector3, radius: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, center, radius, p.telegraph_margin())):
		_deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * 2.0, pc.stats.spirit,
			pc.stats.get_res(Enums.Element.WATER)), false)


func _jet_landed(start: Vector3, dir: Vector3, length: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	for pc in _players_where(func(p): return AttackTelegraph.point_in_line(p.global_position, start, dir, length, 2.2, p.telegraph_margin())):
		_deal(pc, DamageCalc.spell(30.0, stats.strength * dmg_mult, 0.0, pc.stats.spirit,
			pc.stats.get_res(Enums.Element.WATER)), false)
