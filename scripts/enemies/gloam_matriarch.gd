class_name GloamMatriarch
extends Enemy
## Boss of Blightroot Hollow (step 156, plan row 137; GDD 18): a colossal toad queen in a flooded
## arena of lily islands, with a venom sac on her back. She never walks; she leaps. Her loop:
##   croak and swell (the held tell; a red shadow fills where you stand) → LEAP (airborne, out of
##   reach) → belly-flop (the circle: unblockable, a toxic pool left behind) → SUNK to the hips in
##   the mud (the opening her own move makes: x1.5 damage, break gauge x2, the sac in reach from
##   every side) → she heaves herself out.
## Second string: the tongue lash, a red lane toward you cut short by the first pillar or wall. It
## catches and drags you in; a miss lodges the tongue (LODGED, a short opening).
## Break gauge: damage fills it (x2 while sunk or lodged), full at BREAK_SHARE of max HP and
## BREAK_GROWTH more each time; full, she is TOPPLED for TOPPLE_TIME s (x1.5 damage, no attacks).
## Venom sac: Tuning.MATRIARCH_SAC_SHARE of max HP, damaged by hits from behind her or while she is
## open. Broken: no poison rain, her pools shrink (row 138 adds: the brood stops, a second core).
## Phases (PHASE_HP): Lily (learn leap, flop, tongue); Bloom (a roar, the mere rises a ring along
## the walls, spore blooms across the islands in waves, poison rain from the sac). Phase 3, the
## Rot Tide, the arena valves and the brood are row 138: `phase` stops at MAX_PHASE until then.
## The leap is her own stage (as the Leviathan's lunge), an arc from her spot to the telegraphed
## shadow: never a teleport, she is in the air the whole way.

signal phase_changed(phase: int)
signal toppled_now
signal sac_burst
## A telegraphed blow landed and missed the player it was aimed at (the balance run, GDD 09).
signal aimed_miss(player: Node, hit: Dictionary)

enum Stage { IDLE, CROAK, LEAP, SUNK, RISE, AIM, LASH, LODGED, RAIN, TOPPLED, ROAR }

const ARENA_HALF := 17.5        # room M: 7 x 7 cells of 5 m
const WALL_MARGIN := 4.0        # she lands at least this far from a wall
const PILLAR_OFFSET := 8.0      # four root pillars at (±8, ±8) round the middle
const PILLAR_SIZE := Vector3(2.4, 5.0, 2.4)
const MODEL_SCALE := 2.3        # the Gloomtoad's frame, colossal
const START := Vector3(0, 0, -6)   # where she waits, from the arena's centre (north, facing the way in)
const PHASE_HP := [1.0, 0.65, 0.3]
const PHASE_NAMES := ["", "Lily", "Bloom", "Rot Tide"]
const MAX_PHASE := 2            # row 138 adds the Rot Tide
const ATTACK_GAP := [1.8, 1.8, 1.5, 1.3]
const CROAK_TELL := 1.2
const LEAP_TIME := 0.8
const LEAP_HEIGHT := 6.0
const LEAP_MAX := 18.0
const FLOP_RADIUS := 4.4
const RISE_TIME := 0.8
const FLOP_ANIM := 0.6          # the flop's impact, then the held sink (gm_sunk)
const POOL_RADIUS := 3.2
const POOL_RADIUS_BROKEN := 2.0
const POOL_LIFE := 10.0
const POOL_MAX := 3
const TONGUE_TELL := 1.0
const TONGUE_MIN := 5.0         # closer than this she leaps instead
const TONGUE_LENGTH := 16.0
const TONGUE_WIDTH := 1.6
const PULL_TIME := 0.45
const PULL_SPEED := 13.0
const PULL_STOP := 3.4
const RAIN_TELL := 1.0
const RAIN_FALL := 1.3
const RAIN_DROPS := 5
const RAIN_SPREAD := 6.0
const RAIN_RADIUS := 2.2
const RAIN_POOL := 1.6
const RAIN_BEAT := 0.4          # share of the gap after a rain (its circles are still falling)
const TOPPLE_TIME := 5.0
const ROAR_TIME := 1.6
const ROAR_PUSH := 7.0
const OPEN_MULT := 1.5
const BREAK_SHARE := 0.10
const BREAK_GROWTH := 1.25
const SAC_ARC := 120.0          # the rear arc (degrees) the sac can be struck from
const MERE_EDGE := [0.0, 2.5, 5.5, 5.5]   # the wading band along the walls, by phase (the mere rises)
const SPORE_FIRST := 4.0
const SPORE_CD := 11.0
const SPORE_WARN := 1.6
const SPORE_RADIUS := 2.6
## Each blow's damage on STR (tools/boss_hits.gd style; row 139 balances them).
const BLOWS := {"flop": 2.7, "lash": 1.5, "rain": 1.3}
## The move rotation by phase; "rain" is skipped once the sac is broken.
const ROTATION := [[], ["leap", "tongue", "leap", "leap", "tongue"],
	["leap", "rain", "tongue", "leap", "tongue", "rain"], ["leap", "rain", "tongue"]]

var center := Vector3.ZERO
var phase: int = 1
var stage: Stage = Stage.IDLE
var break_gauge := 0.0
var break_max := 1.0
var topples := 0
var sac_hp := 1.0
var sac_max := 1.0
var sac_broken := false
## Tests and tools: the brain stands still while true.
var hold := false
## Counters (tests and the bot): leaps, flops that ended sunk, hits taken while sunk or lodged,
## tongue lashes that caught someone, lodged tongues, rains, spore waves.
var leaps := 0
var sinks := 0
var open_hits := 0
var lashes := 0
var lodges := 0
var rains := 0
var spore_waves := 0
## Where the current leap lands and the lane of the current tongue.
var land_point := Vector3.ZERO
var tongue_dir := Vector3.FORWARD
var tongue_len := TONGUE_LENGTH

var _anchored := false
var _stage_t := 0.0
var _attack_timer := 2.0
var _move_index := 0
var _leap_from := Vector3.ZERO
var _air := 0.0
var _body_y := 0.0
var _in_group := true
var _layer_saved := 1
var _venom: Array = []
var _mere: Array = []
var _spore_t := SPORE_FIRST
var _spore_set := 0
var _drag := {}
var _aim_at = null
var _sunk_len := 3.0


func setup(p_kind: String, p_level: int, p_variant: Enums.Variant, seed_value: int = 0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, _p_affinity: int = 0) -> void:
	super.setup(p_kind, p_level, Enums.Variant.NORMAL, seed_value, p_mode)
	stats.hp *= Tuning.MATRIARCH_HP_MULT
	set_stats(stats)
	if model:
		model.scale = Vector3.ONE * MODEL_SCALE
		_tint_sac()
	break_max = max_hp * BREAK_SHARE
	sac_max = max_hp * Tuning.MATRIARCH_SAC_SHARE
	sac_hp = sac_max


## The sac glows venom green, whatever her element's glow (Dark's is violet): its glowing surfaces
## take their own emissive material.
var sac_tinted := 0   # tests: surfaces the venom tint took


func _tint_sac() -> void:
	var venom := StandardMaterial3D.new()
	venom.albedo_color = Color(0.45, 0.75, 0.18)
	venom.emission_enabled = true
	venom.emission = Color(0.4, 0.85, 0.15)
	venom.emission_energy_multiplier = 1.2
	venom.roughness = 0.35
	for n in model.find_children("*sac*", "", true, false):
		for mi in [n] + n.find_children("*", "MeshInstance3D", true, false):
			if not (mi is MeshInstance3D) or (mi as MeshInstance3D).mesh == null:
				continue
			for i in (mi as MeshInstance3D).mesh.get_surface_count():
				var m := (mi as MeshInstance3D).get_active_material(i) as StandardMaterial3D
				if m and m.emission_enabled:
					(mi as MeshInstance3D).set_surface_override_material(i, venom)
					sac_tinted += 1


## The four root pillars round the arena's middle (they stop her tongue, and shots).
static func pillar_points(c: Vector3) -> Array:
	var out := []
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			out.append(c + Vector3(sx * PILLAR_OFFSET, 0, sz * PILLAR_OFFSET))
	return out


## Where spore blooms open in the Bloom (the lily islands): two sets of four that take turns.
static func spore_points(c: Vector3) -> Array:
	var out := []
	for i in 8:
		var a := TAU * i / 8.0 + PI / 8.0
		var r := 6.0 if i % 2 == 0 else 11.5
		out.append(c + Vector3(sin(a) * r, 0, cos(a) * r))
	return out


func is_open() -> bool:
	return stage in [Stage.SUNK, Stage.LODGED, Stage.TOPPLED]


func is_airborne() -> bool:
	return stage == Stage.LEAP


func phase_name() -> String:
	return PHASE_NAMES[phase]


## Hard and above shorten the gaps, never the warnings (the Leviathan's scale).
func gap() -> float:
	return ATTACK_GAP[phase] * SpireLeviathan.gap_mult(mode)


func drop_point() -> Vector3:
	return _clamp_in_arena(global_position, 2.0)


# --- Damage: the openings, the break gauge and the sac ----------------------------------------

func hit_radius() -> float:
	return -1000.0 if is_airborne() else super()


func modify_incoming(damage: float, result: Dictionary) -> float:
	var d := super.modify_incoming(damage, result)
	return d * OPEN_MULT if is_open() and not result.get("dot", false) else d


## Whether a hit from `from` reaches the sac: from her back arc, or from anywhere while she is open.
func sac_exposed(from: Node) -> bool:
	if is_open():
		return true
	if not (from is Node3D):
		return false
	var to: Vector3 = (from as Node3D).global_position - global_position
	to.y = 0.0
	return to.length() > 0.05 and _facing_angle(to) >= 180.0 - SAC_ARC * 0.5


func receive(result: Dictionary, from: Node = null) -> void:
	if is_dead() or is_airborne():
		return
	var before := hp
	super.receive(result, from)
	var taken := before - hp
	if taken <= 0.0 or is_dead():
		return
	if (stage == Stage.SUNK or stage == Stage.LODGED) and not result.get("dot", false):
		open_hits += 1
	if not sac_broken and not result.get("dot", false) and sac_exposed(from):
		sac_hp -= taken
		if sac_hp <= 0.0:
			_burst_sac()
	if stage != Stage.TOPPLED and stage != Stage.ROAR:
		break_gauge += taken * (2.0 if stage == Stage.SUNK or stage == Stage.LODGED else 1.0)
		if break_gauge >= break_max:
			_topple()


## A parry or a stun weapon doesn't daze a boss; it only shakes the break gauge.
func stun(_seconds: float, _say: String = "Stunned!") -> void:
	if is_dead() or is_airborne() or stage == Stage.TOPPLED:
		return
	break_gauge += break_max * 0.15
	if break_gauge >= break_max:
		_topple()


func _topple() -> void:
	topples += 1
	break_gauge = 0.0
	break_max *= BREAK_GROWTH
	_drag = {}
	_enter(Stage.TOPPLED, TOPPLE_TIME)
	animate("gm_topple", TOPPLE_TIME)
	if is_inside_tree():
		popup_text("Toppled!", Color(0.55, 0.75, 1.0))
		get_tree().call_group("camera_rig", "add_trauma", 0.45)
		Sfx.play("toad_flop", global_position, 3.0, 0.55)
	toppled_now.emit()


func _burst_sac() -> void:
	sac_broken = true
	sac_hp = 0.0
	if model:
		for n in model.find_children("*sac*", "", true, false):
			(n as Node3D).visible = false
	if is_inside_tree():
		var top := global_position + Vector3(0, 2.6, 0) - forward() * 1.2
		for i in 4:
			ImpactFx.burst(get_parent(), top, Vector3(sin(i * 1.6), 0.6, cos(i * 1.6)), Color(0.55, 0.9, 0.25), 10)
		Sfx.play("toxic_bubble", top, 4.0, 0.5)
		get_tree().call_group("camera_rig", "add_trauma", 0.35)
		popup_text("The venom sac bursts!", Color(0.55, 0.9, 1.0))
	sac_burst.emit()


# --- The brain ------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _anchored:
		_anchored = true
		center = Vector3(global_position.x, 0.0, global_position.z) - START
		_body_y = body_mesh.position.y
		_set_mere(1)
	if is_dead():
		return
	_tick_air(delta)
	if hold:
		return
	_retarget -= delta
	if _retarget <= 0.0 or not is_instance_valid(target) or target.is_dead():
		_retarget = 1.0
		target = _nearest_player()
	if not is_instance_valid(target):
		return
	_check_phase()
	_tick_spores(delta)
	_stage_t -= delta
	match stage:
		Stage.IDLE:
			_turn_to(target.global_position, delta, 1.6)
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				_next_move()
		Stage.CROAK:
			if _stage_t <= 0.0:
				_take_off()
		Stage.LEAP:
			var k := clampf(1.0 - _stage_t / LEAP_TIME, 0.0, 1.0)
			var g := _leap_from.lerp(land_point, k)
			global_position = Vector3(g.x, 0.0, g.z)
			_air = LEAP_HEIGHT * 4.0 * k * (1.0 - k)
			if _stage_t <= 0.0:
				_flop()
		Stage.SUNK:
			if _stage_t <= _sunk_len - FLOP_ANIM and _stage_t + delta > _sunk_len - FLOP_ANIM:
				animate("gm_sunk", _stage_t)
			if _stage_t <= 0.0:
				_enter(Stage.RISE, RISE_TIME)
				animate("gm_rise", RISE_TIME)
		Stage.RISE, Stage.LODGED, Stage.TOPPLED, Stage.ROAR, Stage.RAIN:
			if _stage_t <= 0.0:
				_idle(RAIN_BEAT if stage == Stage.RAIN else 1.0)
		Stage.AIM:
			if _stage_t <= 0.0:
				_gm_lash()
		Stage.LASH:
			_drag_step(delta)
			if _stage_t <= 0.0:
				_idle(1.0)


func _enter(s: Stage, t: float) -> void:
	stage = s
	_stage_t = t


## Back to waiting: the next move comes after `share` of the phase's gap (Hard and up shorten it).
func _idle(share: float) -> void:
	_enter(Stage.IDLE, 0.0)
	_attack_timer = gap() * share
	animate("gm_ready", -1.0)


func _turn_to(p: Vector3, delta: float, speed: float) -> void:
	var d := p - global_position
	d.y = 0.0
	if d.length() > 0.1:
		face(d.normalized(), delta, speed)


## The model rides the leap's arc (the body sits on the ground point; only the height changes).
func _tick_air(delta: float) -> void:
	if stage != Stage.LEAP:
		_air = move_toward(_air, 0.0, delta * 20.0)
	body_mesh.position.y = _body_y + _air


func _clamp_in_arena(p: Vector3, margin: float) -> Vector3:
	return Vector3(clampf(p.x, center.x - ARENA_HALF + margin, center.x + ARENA_HALF - margin), 0.0,
		clampf(p.z, center.z - ARENA_HALF + margin, center.z + ARENA_HALF - margin))


## A landing point: where you stand, inside the arena, no further than LEAP_MAX, off the pillars.
func leap_target(p: Vector3) -> Vector3:
	var from := Vector3(global_position.x, 0, global_position.z)
	var to := Vector3(p.x, 0, p.z) - from
	if to.length() > LEAP_MAX:
		to = to.normalized() * LEAP_MAX
	var land := _clamp_in_arena(from + to, WALL_MARGIN)
	for pp in pillar_points(center):
		var off: Vector3 = land - pp
		off.y = 0.0
		var need := PILLAR_SIZE.x * 0.75 + float(SliceContent.enemy_data(kind).radius)
		if off.length() < need:
			land = pp + (off.normalized() if off.length() > 0.05 else (center - pp).normalized()) * need
	return _clamp_in_arena(land, WALL_MARGIN)


func _next_move() -> void:
	var list: Array = ROTATION[phase]
	var move: String = list[_move_index % list.size()]
	_move_index += 1
	if move == "rain" and sac_broken:
		move = "leap"
	var dist := global_position.distance_to(target.global_position)
	if move == "tongue" and dist < TONGUE_MIN:
		move = "leap"
	match move:
		"leap": _croak()
		"tongue": _aim_tongue()
		"rain": _rain()


func _check_phase() -> void:
	if phase >= MAX_PHASE:
		return
	if hp / max_hp > PHASE_HP[phase]:
		return
	if stage in [Stage.LEAP, Stage.CROAK, Stage.AIM, Stage.LASH]:
		return   # finish the move in hand, then roar
	phase += 1
	_move_index = 0
	_set_mere(phase)
	_spore_t = SPORE_FIRST
	_roar()
	phase_changed.emit(phase)


func _roar() -> void:
	_drag = {}
	_enter(Stage.ROAR, ROAR_TIME)
	animate("gm_roar", ROAR_TIME)
	if not is_inside_tree():
		return
	Sfx.play("toad_croak", global_position + Vector3(0, 2.0, 0), 6.0, 0.45)
	get_tree().call_group("camera_rig", "add_trauma", 0.5)
	for p in _players_where(func(p): return p.global_position.distance_to(global_position) < ROAR_PUSH):
		var away: Vector3 = p.global_position - global_position
		away.y = 0.0
		if p.has_method("shove"):
			p.shove(away.normalized() * 9.0)


# --- The leap and the flop -----------------------------------------------------------------

## Croak and swell (the held tell) while a red shadow fills where you stand; the circle fills as
## she lands, so the whole warning is CROAK_TELL + LEAP_TIME.
func _croak() -> void:
	land_point = leap_target(target.global_position)
	_aim_at = _aim()
	var d := land_point - global_position
	d.y = 0.0
	if d.length() > 0.1:
		face(d.normalized(), 1.0, 1000.0)
	_enter(Stage.CROAK, CROAK_TELL)
	animate("gm_swell", CROAK_TELL)
	if is_inside_tree():
		AttackTelegraph.circle(get_parent(), land_point, FLOP_RADIUS, CROAK_TELL + LEAP_TIME)
		Sfx.play("toad_croak", global_position + Vector3(0, 2.0, 0), 2.0, 0.6)


func _take_off() -> void:
	leaps += 1
	_leap_from = Vector3(global_position.x, 0, global_position.z)
	_enter(Stage.LEAP, LEAP_TIME)
	animate("gm_leap", LEAP_TIME)
	if _in_group:
		remove_from_group("enemies")
		_in_group = false
	_layer_saved = collision_layer
	collision_layer = 0
	if is_inside_tree():
		Sfx.play("toad_flop", global_position, 0.0, 0.8)


## The belly-flop: everyone in the shadow is hit (unblockable), whoever is under her is pushed
## clear, a toxic pool spreads, and she sinks to the hips: the opening.
func _flop() -> void:
	global_position = Vector3(land_point.x, 0.0, land_point.z)
	_air = 0.0
	collision_layer = _layer_saved
	if not _in_group:
		add_to_group("enemies")
		_in_group = true
	var sunk: float = Tuning.MATRIARCH_SUNK[phase]
	_sunk_len = sunk
	_enter(Stage.SUNK, sunk)
	sinks += 1
	animate("gm_flop", FLOP_ANIM)
	if not is_inside_tree():
		return
	var c := land_point
	_hit_players(func(p, m): return AttackTelegraph.point_in_circle(p, c, FLOP_RADIUS, m),
		_physical(BLOWS.flop), _aim_at)
	var body := float(SliceContent.enemy_data(kind).radius) + 0.6
	for pc in _players_where(func(p): return p.global_position.distance_to(c) < body):
		var away: Vector3 = pc.global_position - c
		away.y = 0.0
		if pc.has_method("shove"):
			pc.shove((away.normalized() if away.length() > 0.05 else Vector3.BACK) * 10.0)
	get_tree().call_group("camera_rig", "add_trauma", 0.55)
	Sfx.play("toad_flop", c + Vector3(0, 0.3, 0), 4.0, 0.6)
	ImpactFx.burst(get_parent(), c + Vector3(0, 0.2, 0), Vector3.UP, Color(0.35, 0.5, 0.15), 18)
	_gm_pool(c, POOL_RADIUS_BROKEN if sac_broken else POOL_RADIUS)
	popup_text("Sunk!", Color(0.55, 0.75, 1.0))


func _gm_pool(at: Vector3, radius: float) -> void:
	_venom = _venom.filter(func(h): return is_instance_valid(h))
	while _venom.size() >= POOL_MAX:
		var old: FloorHazard = _venom.pop_front()
		old.queue_free()
	var h := FloorHazard.toxic_pool(at, radius, POOL_LIFE, mode)
	get_parent().add_child(h)
	_venom.append(h)


# --- The tongue -----------------------------------------------------------------------------

## How far the tongue reaches toward `dir`: TONGUE_LENGTH, cut short by the first pillar or wall.
func tongue_reach(dir: Vector3) -> float:
	var from := global_position + Vector3(0, 1.0, 0)
	var wall := _wall_ahead(from, dir, TONGUE_LENGTH) if is_inside_tree() else {}
	if wall.is_empty():
		return TONGUE_LENGTH
	var w: Vector3 = wall.position
	return maxf(Vector2(w.x - from.x, w.z - from.z).length() - 0.2, 1.0)


## She rears and gapes (the held tell) while a red lane fills toward you.
func _aim_tongue() -> void:
	var d := target.global_position - global_position
	d.y = 0.0
	tongue_dir = d.normalized() if d.length() > 0.01 else forward()
	face(tongue_dir, 1.0, 1000.0)
	tongue_len = tongue_reach(tongue_dir)
	_aim_at = _aim()
	_enter(Stage.AIM, TONGUE_TELL)
	animate("gm_aim", TONGUE_TELL)
	if is_inside_tree():
		AttackTelegraph.line(get_parent(), global_position, tongue_dir, tongue_len, TONGUE_WIDTH, TONGUE_TELL)
		Sfx.play("toad_croak", global_position + Vector3(0, 2.0, 0), 0.0, 0.75)


## The lash: whoever is in the lane is hit and dragged in; nobody, and the tongue lodges.
func _gm_lash() -> void:
	var start := global_position
	var dir := tongue_dir
	var length := tongue_len
	var caught := _players_where(func(p): return AttackTelegraph.point_in_line(p.global_position, start, dir, length,
		TONGUE_WIDTH, p.telegraph_margin()))
	if is_inside_tree():
		Sfx.play("toad_tongue", start + Vector3(0, 1.5, 0), 2.0, 0.7)
	if caught.is_empty():
		lodges += 1
		_enter(Stage.LODGED, Tuning.MATRIARCH_LODGED)
		animate("gm_lodged", Tuning.MATRIARCH_LODGED)
		if _aim_at != null and AttackTelegraph.point_in_line(_aim_at, start, dir, length, TONGUE_WIDTH, 0.0):
			_report_miss(_physical(BLOWS.lash).call(target), true, false)
		if is_inside_tree():
			popup_text("Tongue stuck!", Color(0.55, 0.75, 1.0))
		return
	lashes += 1
	for pc in caught:
		_deal(pc, _physical(BLOWS.lash).call(pc), false)
	_enter(Stage.LASH, PULL_TIME)
	animate("gm_lash", PULL_TIME / EnemyMoves.CONTACT["gm_lash"] * 0.5)
	_drag = {"who": caught, "left": PULL_TIME}


func _drag_step(delta: float) -> void:
	if _drag.is_empty():
		return
	_drag.left -= delta
	for pc in _drag.who:
		if not is_instance_valid(pc) or pc.is_dead() or not pc.has_method("shove"):
			continue
		var d: Vector3 = global_position - pc.global_position
		d.y = 0.0
		if d.length() > PULL_STOP:
			pc.shove(d.normalized() * PULL_SPEED)
	if _drag.left <= 0.0:
		_drag = {}


# --- The Bloom: poison rain and the spore waves ------------------------------------------------

## The sac pulses (the held tell), then globs of venom fall on red circles round you; each leaves a
## small pool. Only while the sac is whole.
func _rain() -> void:
	rains += 1
	_enter(Stage.RAIN, RAIN_TELL + 0.4)
	animate("gm_rain", RAIN_TELL + 0.4)
	if not is_inside_tree():
		return
	Sfx.play("toxic_bubble", global_position + Vector3(0, 2.6, 0), 3.0, 0.6)
	var aim = _aim()
	var at: Vector3 = target.global_position
	for i in RAIN_DROPS:
		var p := at
		if i > 0:
			var a := TAU * (i - 1) / float(RAIN_DROPS - 1) + rng.randf_range(-0.4, 0.4)
			p = at + Vector3(sin(a), 0, cos(a)) * rng.randf_range(RAIN_SPREAD * 0.5, RAIN_SPREAD)
		p = _clamp_in_arena(p, 1.5)
		var t := AttackTelegraph.circle(get_parent(), p, RAIN_RADIUS, RAIN_TELL + RAIN_FALL)
		var first := i == 0
		t.landed.connect(func(c, r):
			if not is_inside_tree() or is_dead():
				return
			Sfx.play("toxic_bubble", c, 0.0, 0.9)
			ImpactFx.burst(get_parent(), c + Vector3(0, 0.2, 0), Vector3.UP, Color(0.5, 0.85, 0.2), 6)
			_hit_players(func(q, m): return AttackTelegraph.point_in_circle(q, c, r, m), _physical(BLOWS.rain),
				aim if first else null)
			var h := FloorHazard.toxic_pool(c, RAIN_POOL, POOL_LIFE * 0.6, mode)
			get_parent().add_child(h)
			_venom.append(h))


## The Bloom's spore blooms: every SPORE_CD s one set of four island points shows a red circle for
## SPORE_WARN s, then bursts into a spore cloud (poison). The sets take turns.
func _tick_spores(delta: float) -> void:
	if phase < 2 or not is_inside_tree():
		return
	_spore_t -= delta
	if _spore_t > 0.0:
		return
	_spore_t = SPORE_CD
	spore_waves += 1
	var pts := spore_points(center)
	for i in range(_spore_set, pts.size(), 2):
		var t := AttackTelegraph.circle(get_parent(), pts[i], SPORE_RADIUS, SPORE_WARN)
		t.landed.connect(func(c, r):
			if not is_inside_tree() or is_dead():
				return
			var h := FloorHazard.spore_cloud(c, r, mode)
			get_parent().add_child(h)
			_venom.append(h))
	_spore_set = 1 - _spore_set


## The mere: a band of wading water (mire) along the walls, wider in the Bloom (it rises a ring).
func _set_mere(p: int) -> void:
	for h in _mere:
		if is_instance_valid(h):
			h.queue_free()
	_mere.clear()
	var depth: float = MERE_EDGE[p]
	if depth <= 0.0 or get_parent() == null:
		return
	var span := ARENA_HALF * 2.0
	var edge := ARENA_HALF - depth * 0.5
	for spec in [[Vector3(0, 0, -edge), Vector2(span, depth)], [Vector3(0, 0, edge), Vector2(span, depth)],
			[Vector3(-edge, 0, 0), Vector2(depth, span - depth * 2.0)],
			[Vector3(edge, 0, 0), Vector2(depth, span - depth * 2.0)]]:
		var h := FloorHazard.make(FloorHazard.Kind.MIRE, center + spec[0], spec[1], 0.0, mode)
		get_parent().add_child.call_deferred(h)
		_mere.append(h)
	if p > 1 and is_inside_tree():
		popup_text("The mere rises!", Color(0.6, 0.85, 1.0))


# --- Shared helpers -------------------------------------------------------------------------

## pred(position, margin) says whether a point is inside the blow. aim: where the target stood when
## the tell began (aimed_miss); null for none.
func _hit_players(pred: Callable, expected_for: Callable, aim = null) -> void:
	if not is_inside_tree() or is_dead():
		return
	var hit := _players_where(func(p): return pred.call(p.global_position, p.telegraph_margin()))
	for pc in hit:
		_deal(pc, expected_for.call(pc), false)
	if aim != null and is_instance_valid(target) and not hit.has(target) and pred.call(aim, 0.0):
		_report_miss(expected_for.call(target), true, false)


func _aim():
	if is_instance_valid(target) and target.is_in_group("players") and not target.is_dead():
		return target.global_position
	return null


func _report_miss(expected: float, telegraphed: bool, guardable: bool) -> void:
	if aimed_miss.get_connections().is_empty() or not is_instance_valid(target):
		return
	aimed_miss.emit(target, {"damage": expected, "telegraphed": telegraphed, "guardable": guardable, "blocked": false})


func _physical(mult: float) -> Callable:
	return func(pc): return DamageCalc.unblockable(stats.strength * dmg_mult * mult, pc.stats.spirit,
		pc.stats.get_res(Enums.Element.DARK))


## Takes down everything this fight put in the arena so a retry starts clean.
func clear_arena() -> void:
	for h in _venom + _mere:
		if is_instance_valid(h):
			h.queue_free()
	_venom.clear()
	_mere.clear()


func _exit_tree() -> void:
	if not is_dead() and hp > 0.0:
		clear_arena()


func _on_died() -> void:
	clear_arena()
	_drag = {}
	if not _in_group:
		add_to_group("enemies")
		_in_group = true
	_air = 0.0
	if is_inside_tree():
		popup_text("The Matriarch falls!", Color(0.7, 0.9, 1.0))
		get_tree().call_group("camera_rig", "add_trauma", 0.6)
		Sfx.play("toad_croak", global_position + Vector3(0, 2.0, 0), 6.0, 0.4)
	super._on_died()
