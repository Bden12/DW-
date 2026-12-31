class_name Astrarch
extends Enemy
## Boss of the Starfall Sanctum (step 331, plan row R4-20; GDD 18, PLAN-region4 "The Royals"): the Star Royal, a stag whose
## body is a constellation, alone in the sanctum's star-map arena (6 star nodes round the rim). Thunder. Its moves are
## the Royal kit's (BossMove / BossMoveSet), so the Zenith Sovereign can borrow them:
##   STARFALL (kit): red rings close for 1.2 s, stars land, the craters are Starhook anchors for 6 s and burn (can be pulled)
##        for the first 3 s. It then KNEELS 2 s to draw the next volley: the opening (x1.5 damage, break gauge x2).
##   CONSTELLATION LINES (kit): lines between the nodes go live in sequence, 3 at a time (2 once the crown is broken); the
##        first group is low (jump it), the next tall, and so on. No opening of its own.
##   COMET CHARGE (kit, its own use): a red lane for 0.8 s, then it comet_runs on to the wall. A miss that ends in the wall PINS
##        its antlers for 1.6 s: the second opening (the crown can be struck from anywhere).
## Break gauge: damage fills it (x2 while open), full at AS_BREAK_SHARE of the base HP, 25% more each time; full (and
## no blow in hand) it is TOPPLED 5 s. Breakable part: the antler crown (AS_CROWN_SHARE of the base HP), hit while it is
## pinned or toppled, or by a star the Starhook pulled from a burning crater (the pull throws it at the crown: half of it).
## Broken: lines go live two at a time and the stag takes its Thunder from a plainer body.
## Phases (1 / 0.65 / 0.3): 2 the star nodes start moving round the rim (the lines follow where the nodes are when a group
## is warned); 3 Starfall never fully stops (a trickle of stars every AS_TRICKLE_CD s, even while it kneels).
## The room (step 666, AstrarchSky): stars along the walls fire lines across the floor on their own clock, from phase 1 and through every opening.
## Its HP is about 2x Specimen Zero's. Its biggest blow is no longer 1.3x Zero's below Very Hard (measured in step 666, GDD 18).

signal phase_changed(phase: int)
signal toppled_now
signal crown_shattered
signal nodes_moved(angle: float)
signal star_pulled

enum Stage { IDLE, MOVE, ROAR, TOPPLED, RECOVER }

const HALF := Vector2(22.5, 20.0)         # arena M: 9 x 8 cells of 5 m (x, z)
const WALL_MARGIN := 2.0
const START := Vector3(-4.0, 0, 0)        # from the arena's middle
const MODEL_SCALE := 2.6
const PHASE_HP := [1.0, 0.65, 0.3]
const PHASE_NAMES := ["", "Starfall", "The Turning", "Meteor Shower"]
const MAX_PHASE := 3
const ROTATION := [[], ["starfall", "lines", "comet", "starfall", "comet"], ["lines", "starfall", "comet", "lines", "starfall"],
	["comet", "lines", "starfall", "lines", "comet"]]
const STAR_COUNT := [0, 5, 6, 6]
const ROAR_TIME := 1.6
const ROAR_PUSH := 8.0
const RECOVER_TIME := 0.5
const RIM_STAR_HP := 0.01                  # a star pulled off the wall: less, there are many more of them
const STAR_HP := 0.03                      # a pulled star takes this share of max HP off the stag as well

var center := Vector3.ZERO
var phase := 1
var stage: Stage = Stage.IDLE
var break_gauge := 0.0
var break_max := 1.0
var crown_hp := 1.0
var crown_max := 1.0
var crown_broken := false
var topples := 0
var pins := 0
var kneels := 0
var starfalls := 0
var line_runs := 0
var comet_runs := 0
var stars_pulled := 0
var star_hits := 0
var open_hits := 0
var trickles := 0
var rim_pulled := 0
var rim_angle := 0.0
var hold := false
var twist: StringName = &""   # &"phase2": it starts in The Turning (an Aether Fault's Warden, step 426)
var moves := BossMoveSet.new()

var _cur: BossMove
var _pinned := false
var _anchored := false
var _stage_t := 0.0
var _attack_timer := 2.0
var pressure := RoyalPressure.new(self, ["Starmote", "Skyrake", "Starstag"], Enums.Element.THUNDER)   # step 360
var sky := AstrarchSky.new(self)            # step 666: the room
var _move_index := 0
var _trickle_t := 0.0
var _crown: Node3D


func setup(p_kind: String, p_level: int, _p_variant: Enums.Variant, seed_value: int = 0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, _p_affinity: int = 0) -> void:
	super.setup(p_kind, p_level, Enums.Variant.NORMAL, seed_value, p_mode)
	stats.hp *= Tuning.AS_HP_MULT
	stats.defense *= Tuning.AS_DEF_MULT
	set_stats(stats)
	if model:
		model.scale = Vector3.ONE * MODEL_SCALE
	break_max = max_hp / Tuning.AS_HP_MULT * Tuning.AS_BREAK_SHARE   # shares of the base HP: the tankier body doesn't stretch topples
	crown_max = max_hp / Tuning.AS_HP_MULT * Tuning.AS_CROWN_SHARE
	crown_hp = crown_max


func is_open() -> bool:
	return moves.is_open() or stage == Stage.TOPPLED


func has_break_gauge() -> bool:
	return true


func break_fill() -> float:
	return 1.0 if stage == Stage.TOPPLED else clampf(break_gauge / maxf(break_max, 0.001), 0.0, 1.0)


func bar_phase_text() -> String:
	return phase_name()


func bar_state_text() -> String:
	if stage == Stage.TOPPLED:
		return "TOPPLED  ·  STRIKE NOW"
	for m in moves.running:
		if m.is_open():
			match m.id:
				"starfall": return "KNEELING  ·  STRIKE NOW"
				"comet_charge": return "ANTLERS PINNED  ·  STRIKE NOW"
	return "OPEN  ·  STRIKE NOW" if is_open() else ""


func phase_name() -> String:
	return PHASE_NAMES[phase]


func gap() -> float:
	return SpireLeviathan.mode_gap(Tuning.AS_GAP[phase] * pressure.gap_share(), mode)


func drop_point() -> Vector3:
	return _clamp_in_arena(global_position, 2.0)


## The star nodes now (the arena's six, turned by the rim's angle).
func node_points() -> Array[Vector3]:
	return StarfallSanctum.arena_node_points(center, rim_angle)


func _clamp_in_arena(p: Vector3, margin: float) -> Vector3:
	return Vector3(clampf(p.x, center.x - HALF.x + margin, center.x + HALF.x - margin), 0.0,
		clampf(p.z, center.z - HALF.y + margin, center.z + HALF.y - margin))


## Whether a blow now reaches the crown: while its antlers are pinned in the wall, or it is toppled.
func crown_exposed() -> bool:
	return _pinned or stage == Stage.TOPPLED


# --- The kit's host methods (BossMove header) ---------------------------------------------------------

func move_origin() -> Vector3:
	return global_position


func move_parent() -> Node:
	return get_parent()


func move_players() -> Array:
	return get_tree().get_nodes_in_group("players").filter(func(p): return p is Combatant and not p.is_dead()) if is_inside_tree() else []


func move_deal(p: Combatant, mult: float, p_element: Enums.Element, can_block: bool) -> void:
	var before := p.hp
	_deal(p, _physical(mult, p_element).call(p), can_block)
	if p_element == Enums.Element.THUNDER and p.hp < before and not p.is_dead():
		p.apply_status(Enums.Status.SHOCK, before - p.hp)


## The animation a kit move's beats play, by which move it is (a trickle stays silent: it must not pull the pose).
func move_beat(beat: String, seconds: float) -> void:
	var id := _cur.id if _cur != null else ""
	var key := ""
	match [id, beat]:
		["starfall", "tell"]: key = "as_starfall"
		["starfall", "strike"]: key = "as_stamp"
		["starfall", "recover"]: key = "as_kneel"
		["constellation_lines", "tell"], ["constellation_lines", "strike"]: key = "as_lines"
		["constellation_lines", "recover"]: key = "as_recover"
		["comet_charge", "tell"]: key = "as_coil"
		["comet_charge", "strike"]: key = "as_dash"
		["comet_charge", "recover"]: key = "as_pinned"
	if key != "":
		animate(key, seconds)


func move_set_pos(p: Vector3) -> void:
	global_position = Vector3(p.x, global_position.y, p.z)


func move_clamp(p: Vector3) -> Vector3:
	return _clamp_in_arena(p, WALL_MARGIN)


func move_add_piece(n: Node) -> void:
	if get_parent() == null:
		return
	if Engine.is_in_physics_frame():
		get_parent().add_child.call_deferred(n)
	else:
		get_parent().add_child(n)


## What a blow costs: a share of the boss's strength times Tuning.AS_DMG_MULT, cut by the element's resistance.
func _physical(mult: float, p_element: Enums.Element = Enums.Element.THUNDER) -> Callable:
	return func(pc): return DamageCalc.unblockable(stats.strength * dmg_mult * mult * Tuning.AS_DMG_MULT, pc.stats.spirit,
		pc.stats.get_res(p_element))


# --- Damage: the openings, the break gauge and the crown -----------------------------------------------

func modify_incoming(damage: float, result: Dictionary) -> float:
	var d := super.modify_incoming(damage, result)
	return d * Tuning.AS_OPEN_MULT if is_open() and not result.get("dot", false) else d


func hp_floor() -> float:
	return pressure.hp_floor()


## RoyalPressure's circles (step 360) pause while this is false.
func strikes_ok() -> bool:
	return sky.has_room(AstrarchSky.NEAR)   # step 666: never a third red shape on you


func receive(result: Dictionary, from: Node = null) -> void:
	if is_dead():
		return
	if pressure.holding() and result.get("star", false):
		_crown_damage(crown_max * float(result.get("crown", Tuning.AS_STAR_CROWN)))   # a pulled star still cracks the crown of a held stag
		return
	if pressure.blocks(result):
		return
	var before := hp
	super.receive(result, from)
	var taken := before - hp
	if taken <= 0.0 or is_dead():
		return
	var dot: bool = result.get("dot", false)
	if is_open() and stage != Stage.TOPPLED and not dot:
		open_hits += 1
	if result.get("star", false):
		_crown_damage(crown_max * float(result.get("crown", Tuning.AS_STAR_CROWN)))
		return
	if not crown_broken and not dot and crown_exposed():
		_crown_damage(taken)
	if stage not in [Stage.TOPPLED, Stage.ROAR] and not dot:
		if pressure.gauge_open():
			break_gauge += taken * (Tuning.AS_OPEN_GAUGE if is_open() else 1.0)


## A parry or a stun weapon doesn't daze a boss; it only shakes the break gauge.
func stun(_seconds: float, _say: String = "Stunned!") -> void:
	if is_dead() or stage in [Stage.TOPPLED, Stage.ROAR] or moves.committed():
		return
	if pressure.gauge_open():
		break_gauge += break_max * 0.15


func _crown_damage(amount: float) -> void:
	if crown_broken:
		return
	crown_hp -= amount
	if crown_hp <= 0.0:
		_break_crown()


func _break_crown() -> void:
	crown_broken = true
	crown_hp = 0.0
	if _crown != null and is_instance_valid(_crown):
		_crown.visible = false
	if model:
		for n in model.find_children("*crown*", "", true, false):
			(n as Node3D).visible = false
	if is_inside_tree():
		var top := _crown_point()
		for i in 5:
			ImpactFx.burst(get_parent(), top, Vector3(sin(i * 1.3), 0.7, cos(i * 1.3)), Color(1.0, 0.85, 0.45), 10)
		Sfx.play("crystal_shatter", top, 4.0, 0.8)
		get_tree().call_group("camera_rig", "add_trauma", 0.4)
		popup_text("The crown shatters!", Color(1.0, 0.9, 0.55))
	crown_shattered.emit()


func _crown_point() -> Vector3:
	if model != null and model.head != null and model.head.is_inside_tree():
		return model.head.global_position
	return global_position + Vector3(0, 4.6, 0)


## A burning star the Starhook pulled: it flies to the crown and strikes it (the hook-pulled payoff).
func _on_star_pulled(_p: Node3D, pos: Vector3) -> void:
	stars_pulled += 1
	star_pulled.emit()
	if not is_inside_tree():
		star_hit()
		return
	_throw_star(pos, &"star_hit")


## A lit star off the wall (step 666): its line is out, and it comes down on the stag.
func rim_star_pulled(_p: Node3D, pos: Vector3) -> void:
	rim_pulled += 1
	star_pulled.emit()
	_throw_star(pos, &"rim_star_hit")


func _throw_star(pos: Vector3, lands: StringName) -> void:
	var bolt := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.4
	sm.height = 0.8
	bolt.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.85, 0.5)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.7, 0.3)
	mat.emission_energy_multiplier = 3.0
	bolt.material_override = mat
	get_parent().add_child(bolt)
	bolt.global_position = pos
	var dest := _crown_point()
	var tw := bolt.create_tween()
	tw.tween_property(bolt, "global_position", dest, clampf(pos.distance_to(dest) / 16.0, 0.3, 1.2))
	tw.tween_callback(landing(bolt, self, lands))
	Sfx.play("whoosh", pos, 0.0, 1.2)


## The star lands on the crown: a share of the crown and of the stag's HP.
func star_hit() -> void:
	star_hits += 1
	_star_lands(STAR_HP, Tuning.AS_STAR_CROWN)


func rim_star_hit() -> void:
	_star_lands(RIM_STAR_HP, Tuning.AS_RIM_STAR_CROWN)
	if stage not in [Stage.TOPPLED, Stage.ROAR] and pressure.gauge_open():
		break_gauge += break_max * Tuning.AS_RIM_STAR_GAUGE


func _star_lands(hp_share: float, crown_share: float) -> void:
	if is_dead():
		return
	if is_inside_tree():
		ImpactFx.burst(get_parent(), _crown_point(), Vector3.UP, Color(1.0, 0.8, 0.45), 14)
		Sfx.play("shock_zap", _crown_point(), 3.0, 0.9)
	receive({"damage": maxi(1, roundi(max_hp * hp_share)), "crit": false, "blocked": false, "hazard": true, "star": true, "crown": crown_share}, null)


func _topple() -> void:
	topples += 1
	pressure.toppled()
	break_gauge = 0.0
	break_max *= Tuning.AS_BREAK_GROWTH
	moves.cancel_all()
	_pinned = false
	_enter(Stage.TOPPLED, Tuning.AS_TOPPLE)
	animate("as_topple", Tuning.AS_TOPPLE)
	if is_inside_tree():
		popup_text("Toppled!", Color(1.0, 0.9, 0.55))
		get_tree().call_group("camera_rig", "add_trauma", 0.45)
		Sfx.play("bulwark_clank", global_position, 3.0, 0.6)
	toppled_now.emit()


# --- The brain -----------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _anchored:
		_anchored = true
		center = Vector3(global_position.x, 0.0, global_position.z) - START
		_ensure_crown()
		if twist == &"phase2" and phase == 1:
			phase = 2
			phase_changed.emit(phase)
	if is_dead():
		return
	if hold:
		return
	_retarget -= delta
	if _retarget <= 0.0 or not is_instance_valid(target) or target.is_dead():
		_retarget = 1.0
		target = _nearest_player()
	if not is_instance_valid(target):
		return
	moves.tick(delta)
	sky.tick(delta)
	pressure.tick(delta, stage in [Stage.TOPPLED, Stage.ROAR])
	_tick_rim(delta)
	_tick_trickle(delta)
	if stage not in [Stage.TOPPLED, Stage.ROAR] and break_gauge >= break_max and not moves.committed():
		_topple()
		return
	_stage_t -= delta
	match stage:
		Stage.IDLE:
			_turn_to(target.global_position, delta, 2.4)
			_attack_timer -= delta
			if _attack_timer <= 0.0 and sky.has_room():
				_next_move()
		Stage.MOVE:
			if _cur != null and _cur.id == "comet_charge" and _cur.beat == BossMove.Beat.TELL:
				_turn_to(global_position + (_cur as CometCharge).dir * 4.0, delta, 8.0)
			elif _cur != null and _cur.beat == BossMove.Beat.TELL:
				_turn_to(target.global_position, delta, 3.0)
			if _cur == null or _cur.is_done():
				pressure.move_done()
				_pinned = false
				_idle(1.0)
		Stage.TOPPLED:
			if _stage_t <= 0.0:
				_enter(Stage.RECOVER, RECOVER_TIME)
				animate("as_recover", RECOVER_TIME)
		Stage.RECOVER, Stage.ROAR:
			if _stage_t <= 0.0:
				_idle(1.0)


static func _flat(p: Vector3) -> Vector3:
	return Vector3(p.x, 0, p.z)


func _enter(s: Stage, t: float) -> void:
	stage = s
	_stage_t = t


func _idle(share: float) -> void:
	_cur = null
	_enter(Stage.IDLE, 0.0)
	_attack_timer = gap() * share
	animate("as_ready", -1.0)


func _turn_to(p: Vector3, delta: float, speed: float) -> void:
	var d := p - global_position
	d.y = 0.0
	if d.length() > 0.1:
		face(d.normalized(), delta, speed)


func _next_move() -> void:
	if phase < MAX_PHASE and hp / max_hp <= PHASE_HP[phase]:
		_advance_phase()
		return
	var extra := hard_move_time()
	if extra > 0.0:
		_attack_timer = extra + gap()
		return
	var list: Array = ROTATION[phase]
	var which: String = list[_move_index % list.size()]
	_move_index += 1
	_start_move(which)


## Start one of the kit's moves as this boss's own (with its own opening).
func _start_move(p_kind: String) -> BossMove:
	var m: BossMove
	match p_kind:
		"starfall":
			var s := StarfallMove.new()
			s.count = STAR_COUNT[phase]
			s.on_star_pulled = _on_star_pulled
			m = s
			starfalls += 1
		"lines":
			var l := ConstellationLines.new()
			l.node_points = node_points
			l.at_once = Tuning.AS_LINES_BROKEN if crown_broken else Tuning.AS_LINES_AT_ONCE
			m = l
			line_runs += 1
		_:
			var c := CometCharge.new()
			c.to_wall = true
			c.pin_needs_wall = true
			m = c
			comet_runs += 1
	_cur = m
	m.finished.connect(_on_move_finished.bind(m))
	_enter(Stage.MOVE, 0.0)
	if not moves.start(m, self, target, 1.0, true):
		_idle(1.0)
	return m


func _on_move_finished(hit: bool, opening: float, m: BossMove) -> void:
	if m is CometCharge and opening > 0.0 and not hit:
		pins += 1
		_pinned = true
		if is_inside_tree():
			popup_text("Pinned!", Color(1.0, 0.9, 0.55))
			get_tree().call_group("camera_rig", "add_trauma", 0.5)
			Sfx.play("bulwark_clank", global_position + Vector3(0, 0.3, 0), 4.0, 0.6)
	elif m is StarfallMove and opening > 0.0:
		kneels += 1


func _tick_rim(delta: float) -> void:
	if phase < 2:
		return
	rim_angle = fposmod(rim_angle + Tuning.AS_RIM_SPEED * delta, TAU)
	nodes_moved.emit(rim_angle)


## Phase 3: a trickle of stars that never kneels, even while the stag does.
func _tick_trickle(delta: float) -> void:
	if phase < 3 or stage == Stage.ROAR:
		return
	_trickle_t -= delta
	if _trickle_t > 0.0 or not sky.has_room(AstrarchSky.NEAR):
		return
	_trickle_t = Tuning.AS_TRICKLE_CD
	var t := StarfallMove.new()
	t.id = "trickle"
	t.silent = true   # step 386: its beats restarted whatever clip the stag was in, so it jerked up out of its kneel
	t.count = Tuning.AS_TRICKLE_COUNT
	t.kneel = 0.0
	t.on_star_pulled = _on_star_pulled
	if moves.start(t, self, target, 1.0, false):
		trickles += 1


func _advance_phase() -> void:
	phase += 1
	pressure.phase_began()
	_move_index = 0
	_enter(Stage.ROAR, ROAR_TIME)
	animate("as_roar", ROAR_TIME)
	if phase == 3:
		_trickle_t = ROAR_TIME + 1.0
	if is_inside_tree():
		Sfx.play("lev_roar", global_position + Vector3(0, 2.0, 0), 4.0, 1.3)
		WaveRing.pulse(get_parent(), global_position, 1.0, ROAR_PUSH, 0.5, Color(0.75, 0.8, 1.0), 0.8)
		get_tree().call_group("camera_rig", "add_trauma", 0.5)
		for p in _players_where(func(p): return _flat(p.global_position).distance_to(_flat(global_position)) < ROAR_PUSH):
			var away: Vector3 = p.global_position - global_position
			away.y = 0.0
			if p.has_method("shove"):
				p.shove(away.normalized() * 9.0)
	phase_changed.emit(phase)


# --- Look: the crown ------------------------------------------------------------------------------------

## A ring of star-points over the head (named "crown": hidden when it breaks).
func _ensure_crown() -> void:
	if _crown != null or model == null or model.head == null or not model.find_children("*crown*", "", true, false).is_empty():
		return   # the mesh brings its own crown
	_crown = Node3D.new()
	_crown.name = "crown"
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.9, 0.55)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.8, 0.4)
	mat.emission_energy_multiplier = 2.2
	for k in 7:
		var a := TAU * k / 7.0
		var m := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.05
		cm.height = 0.5 if k % 2 == 0 else 0.34
		m.mesh = cm
		m.material_override = mat
		m.position = Vector3(cos(a) * 0.3, 1.1 + cm.height * 0.5, sin(a) * 0.3)
		_crown.add_child(m)
	model.head.add_child(_crown)


# --- Death and retries ----------------------------------------------------------------------------------

func clear_arena() -> void:
	moves.cancel_all()
	sky.clear()
	pressure.clear()
	if _crown != null and is_instance_valid(_crown):
		_crown.queue_free()
	_crown = null


func _exit_tree() -> void:
	if not is_dead() and hp > 0.0:
		clear_arena()


func _on_died() -> void:
	clear_arena()
	if is_inside_tree():
		popup_text("The Astrarch falls!", Color(1.0, 0.9, 0.55))
		get_tree().call_group("camera_rig", "add_trauma", 0.6)
		Sfx.play("bulwark_clank", global_position + Vector3(0, 2.0, 0), 6.0, 0.4)
	super._on_died()
