class_name DeathEffect
extends Node3D
## On-death effects (GDD 08 On-death effects; step 46): a few kinds change the fight when they die,
## so the player has to move. Started from Enemy._on_died for kinds with a `death` entry in
## EnemyProfiles.DATA; it outlives the enemy (which is freed at once) and works from the corpse.
##   1. settle: the corpse falls in its death animation.
##   2. fuse:   it holds its fuse pose (EnemyMoves HOLDS), blinking red, while a red AttackTelegraph
##              ring fills for `tell` s (never shortened: not by Hard, not by Elite traits).
##   3. pop:    its pop move plays; the contact frame lands as the ring fills: the blast.
##      burst  - players in the ring take `share` of max HP, cut by the element's resistance
##               (GDD 14 rules 1-3: warned first, players only, a share cut by resistance).
##      spores - the spore trap's poison cloud (FloorHazard.spore_cloud) where it died.
## Readable in a crowd (step 45 packs are bigger): blasts are spread at least BLAST_GAP s apart
## (a later fuse is held longer, never shorter), and one player is hurt by death blasts at most
## once per HIT_GUARD s.

const BLAST_GAP := 0.25
const HIT_GUARD := 0.4
## The pop move's length (its contact frame is EnemyMoves.CONTACT[pop] of this).
const POP_LEN := 0.6
const FLASH := Color(1.0, 0.12, 0.08)

var spec: Dictionary = {}
var kind: String = ""
var radius: float = 3.0
var element: Enums.Element = Enums.Element.NEUTRAL
var mode: Enums.Mode = Enums.Mode.NORMAL
var overload := 0
var tell: float = 1.0
var model: CreatureModel = null
var blasted := false
var _t := 0.0
var _stage := 0   # 0 settle, 1 fuse, 2 pop, 3 done
var _overlay: StandardMaterial3D

## Game-time clock (seconds) of the latest scheduled blast, for BLAST_GAP.
static var _last_blast := -100.0
static var _clock := 0.0
static var _clock_frame := -1


## Builds the effect for `e` (call before the enemy is freed). Null if its kind has none.
static func for_enemy(e: Enemy) -> DeathEffect:
	var s: Dictionary = e.profile.get("death", {})
	if s.is_empty():
		return null
	var d := DeathEffect.new()
	d.spec = s
	d.kind = e.kind
	d.radius = float(s.radius) * e.scale.x
	d.element = e._elem(s.get("element", e.element))
	d.mode = e.mode
	d.overload = e.overload
	d.tell = float(s.tell)
	d.name = "DeathEffect"
	return d


## Seconds from death to the blast.
func blast_time() -> float:
	return float(spec.settle) + tell


## Starts it at `at` in `parent`, working from `corpse` (Combatant.leave_corpse; may be null).
## Call before start(): spreads blasts that would go off together (BLAST_GAP). The fuse grows,
## the warning never shrinks.
func schedule() -> void:
	var when := _clock + blast_time()
	if when < _last_blast + BLAST_GAP:
		tell += _last_blast + BLAST_GAP - when
	_last_blast = _clock + blast_time()


func start(parent: Node, at: Vector3, corpse: Node3D) -> void:
	if corpse and corpse.has_meta("model"):
		model = corpse.get_meta("model") as CreatureModel
	parent.add_child(self)
	global_position = at


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # posed every rendered frame in _process: interpolating would smear it


func _process(delta: float) -> void:
	# The shared clock moves once a frame, however many effects are running.
	var f := Engine.get_process_frames()
	if f != _clock_frame:
		_clock_frame = f
		tick_clock(delta)
	advance(delta)


## Moves the shared game clock on (tests call it directly).
static func tick_clock(delta: float) -> void:
	_clock += delta


func advance(delta: float) -> void:
	_t += delta
	if _stage == 0 and _t >= float(spec.settle):
		_stage = 1
		_begin_fuse()
	if _stage == 1 and _t >= blast_time() - pop_contact():
		_stage = 2
		if is_instance_valid(model):
			model.trigger(String(spec.pop), POP_LEN)
	if _stage >= 1:
		_blink()
	if _stage == 2 and _t >= blast_time() + POP_LEN:
		_stage = 3
		queue_free()


## Seconds from the start of the pop move to its contact frame.
func pop_contact() -> float:
	return POP_LEN * float(EnemyMoves.CONTACT[spec.pop])


func _begin_fuse() -> void:
	if is_instance_valid(model):
		model.trigger(String(spec.fuse), tell - pop_contact())
		_overlay = StandardMaterial3D.new()
		_overlay.albedo_color = Color(FLASH, 0.0)
		_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = _overlay
	if is_inside_tree() and get_parent():
		var t := AttackTelegraph.circle(get_parent(), global_position, radius, tell)
		t.landed.connect(func(_c: Vector3, _r: float): blast())


## The red blink speeds up as the fuse runs down.
func _blink() -> void:
	if _overlay == null:
		return
	var k := clampf((_t - float(spec.settle)) / maxf(tell, 0.01), 0.0, 1.0)
	var w := 0.5 + 0.5 * sin(TAU * (2.0 + 6.0 * k) * (_t - float(spec.settle)))
	_overlay.albedo_color.a = (0.15 + 0.55 * w) if _stage == 1 else 0.8


## The contact frame: the blast. `players` for tests (default: the "players" group).
func blast(players = null) -> void:
	if blasted:
		return
	blasted = true
	var pool: Array = players if players != null else \
		(get_tree().get_nodes_in_group("players") if is_inside_tree() else [])
	var at := global_position if is_inside_tree() else position
	if is_inside_tree():
		Sfx.play(String(spec.sound), at + Vector3(0, 0.5, 0))
	match String(spec.effect):
		"burst":
			_burst_fx(at)
			for p in pool:
				var pc := p as PlayerController
				if pc and not pc.is_dead() and AttackTelegraph.point_in_circle(
						FloorHazard._pos(pc), at, radius, pc.telegraph_margin()):
					hurt(pc)
		"spores":
			if is_inside_tree() and get_parent():
				get_parent().add_child(FloorHazard.spore_cloud(at, radius, mode))


## One burst on `pc`: a share of max HP cut by resistance, at most once per HIT_GUARD s.
func hurt(pc: PlayerController) -> void:
	var now := _clock
	if now < float(pc.get_meta("death_blast_until", -1.0)):
		return
	pc.set_meta("death_blast_until", now + HIT_GUARD)
	var dmg := FloorHazard.damage_for(pc, float(spec.share) * FloorHazard.share_mult(mode, overload), element)
	pc.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false,
		"telegraphed": true, "hazard": true})
	if pc.has_method("shove"):
		var away: Vector3 = FloorHazard._pos(pc) - (global_position if is_inside_tree() else position)
		away.y = 0.0
		if away.length() > 0.01:
			pc.shove(away.normalized() * 7.0)


func _burst_fx(at: Vector3) -> void:
	if not is_inside_tree():
		return
	get_tree().call_group("camera_rig", "add_trauma", 0.3)
	var ball := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 1.0
	sph.height = 2.0
	ball.mesh = sph
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.35, 0.12, 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ball.material_override = m
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(ball)
	ball.global_position = at + Vector3(0, 0.4, 0)
	ball.scale = Vector3.ONE * 0.3
	var tw := ball.create_tween().set_parallel(true)
	tw.tween_property(ball, "scale", Vector3(radius, radius * 0.6, radius), 0.22) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.35)
	tw.chain().tween_callback(ball.queue_free)
