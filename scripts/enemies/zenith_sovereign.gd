class_name ZenithSovereign
extends Enemy
## The Zenith Sovereign (step 334, plan row R4-22; GDD 18, PLAN-region4 "The Zenith Sovereign"): the master of the Orrery
## Citadel, a deliberate wall (HP x Tuning.ZS_HP_MULT = 3x Specimen Zero's; blows x ZS_DMG_MULT, above every Royal). Part A: phase 1.
## THE ORRERY: three rings (gold Sun, silver Moon, white Star) turn round it at Tuning.ZS_RING_SPEED rad/s. Each carries an emblem
## of its own shape (a diamond, a hoop, a spike), a north line marks the meridian, and the ring whose emblem is nearest it is
## softly lit all the time: that is the ring it will borrow from. No dice anywhere in the choice.
## THE CYCLE: one own move (Zenith Lance, Orbit, Crown Pull) -> the aligned ring eases onto the meridian (ZS_ALIGN s, a long
## glow, that ring's chime) -> a signature move borrowed from that ring's Royal, as a kit move (BossMove, run with no opening of
## its own) -> the LOCK: the ring is tethered to it for ZS_LOCK s and the core is open (x ZS_OPEN_MULT, break gauge x
## ZS_OPEN_GAUGE). A ring alternates its Royal's two moves (Sun: Corona Beam, Sunfall Pounce; Moon: Gravity Well, Tide Ring;
## Star: Starfall, Constellation Lines), so the move is as readable as the ring.
## THE CROWN: three gems, one per Royal, each ZS_GEM_SHARE of its HP. A gem takes blows only in ITS ring's lock (a
## Starhook-pulled star takes ZS_STAR_GEM of the Star gem). Broken, it leaves that Royal's moves out of the rotation and its
## ring goes dark (stops, loses its glow). With all three dark the cycle is its own moves alone, each leaving the bare crown
## open for ZS_LOCK s (a lock on no ring: core x ZS_OPEN_MULT, no gem to hit); the break gauge (ZS_BREAK_SHARE of its HP,
## x ZS_BREAK_GROWTH each time) still topples it for ZS_TOPPLE s.
## Phases (1 / 0.65 / 0.3) change only the roar and the gap here. R4-23 (part B) hangs the Conjunction (two rings align
## at once: `_aligned_rings` returns two), the shattered isles and the echoes on `_on_phase_start`.

signal phase_changed(phase: int)
signal toppled_now
signal gem_broken(ring: int)
signal ring_aligned(ring: int)
signal locked(ring: int)

enum Stage { IDLE, OWN, ALIGN, BORROW, LOCK, RETURN, TOPPLED, RECOVER, ROAR }

const SUN := 0
const MOON := 1
const STAR := 2
const RING_NAMES := ["Sun", "Moon", "Star"]
const RING_COL := [Color(1.0, 0.78, 0.3), Color(0.8, 0.84, 0.95), Color(0.97, 0.97, 1.0)]
const CHIME_PITCH := [0.8, 1.0, 1.45]
const BORROWED := [["corona", "pounce"], ["well", "tide"], ["starfall", "lines"]]
const OWN_MOVES := ["lance", "orbit", "pull"]
const MERIDIAN := -PI * 0.5   # the north line (-Z)
const ARENA_RADIUS := OrreryCitadel.ARENA_RADIUS   # the citadel passes the real one through set_arena (a test may pass another)
const WALL_MARGIN := 2.0
const MODEL_SCALE := 2.4
const PHASE_HP := [1.0, 0.65, 0.3]
const PHASE_NAMES := ["", "Alignment", "Conjunction", "The Orrery Breaks"]
const MAX_PHASE := 3
const ROAR_TIME := 1.8
const RECOVER_TIME := 0.6
const RETURN_TIME := 1.0
const STAR_HP := 0.02
const ELEMENT_STATUS := {Enums.Element.FIRE: Enums.Status.BURN, Enums.Element.THUNDER: Enums.Status.SHOCK,
	Enums.Element.WATER: Enums.Status.CHILL}

var center := Vector3.ZERO
var radius := ARENA_RADIUS
var phase := 1
var stage: Stage = Stage.IDLE
var ring_angle: Array[float] = [0.0, 2.1, 4.2]
var chosen := -1          # the ring borrowed from this cycle (in a Conjunction, the lead: the one nearest the meridian)
var joined := -1          # R4-23: the Conjunction's second ring (-1 outside phase 2)
var locked_ring := -1     # the ring tethered to the core while it is open
var break_gauge := 0.0
var break_max := 1.0
var gem_max := 1.0
var gem_hp: Array[float] = [1.0, 1.0, 1.0]
var gem_dark: Array[bool] = [false, false, false]
var topples := 0
var cycles := 0
var lances := 0
var orbits := 0
var pulls := 0
var open_hits := 0
var gem_hits := 0
var stars_pulled := 0
var borrows: Array[int] = [0, 0, 0]
var conjunctions := 0
var enrage_t := 0.0       # seconds of phase 3 that count toward the soft enrage (not a topple, not behind the shield)
var conj_pairs := {}      # pair key ("sun_moon"...) -> casts
var hold := false
var moves := BossMoveSet.new()

var _cur: BossMove
var _anchored := false
var _arena_set := false
var _stage_t := 0.0
var _attack_timer := 2.0
var _own_i := 0
var _toggle: Array[int] = [0, 0, 0]
var _align_t := 0.0
var _align_from := 0.0
var _align_delta := 0.0
var _align_from2 := 0.0
var _align_delta2 := 0.0
var _cast: Array = []     # this cycle's borrowed moves (two in a Conjunction)
var _pending: BossMove    # a Conjunction's second move, waiting out its stagger
var _pending_t := 0.0
var _ret_from := Vector3.ZERO
var _ret_t := 0.0
var _pieces: Array = []
var _orrery: Node3D
var _ring_pivots: Array = []
var _ring_mats: Array = []
var _glows: Array = []
var _zs_tether: MeshInstance3D


func setup(p_kind: String, p_level: int, _p_variant: Enums.Variant, seed_value: int = 0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, _p_affinity: int = 0) -> void:
	super.setup(p_kind, p_level, Enums.Variant.NORMAL, seed_value, p_mode)
	stats.hp *= Tuning.ZS_HP_MULT
	stats.defense *= Tuning.ZS_DEF_MULT
	set_stats(stats)
	if model:
		model.scale = Vector3.ONE * MODEL_SCALE
	break_max = max_hp * Tuning.ZS_BREAK_SHARE   # shares of its own (3x) HP: a wall that long needs few, weighty openings
	gem_max = max_hp * Tuning.ZS_GEM_SHARE
	gem_hp = [gem_max, gem_max, gem_max]


## The arena the spawner gives it (the Orrery Citadel's ARENA_CENTER / ARENA_RADIUS, R4-21).
func set_arena(c: Vector3, r: float) -> void:
	center = Vector3(c.x, 0.0, c.z)
	radius = r
	_arena_set = true


## A combined cast is running (phase 2: two rings' moves at once).
func in_conjunction() -> bool:
	return stage == Stage.BORROW and joined >= 0


func is_open() -> bool:
	return stage == Stage.LOCK or stage == Stage.TOPPLED


func phase_name() -> String:
	return PHASE_NAMES[phase]


func gap() -> float:
	return Tuning.ZS_GAP[phase] * SpireLeviathan.gap_mult(mode) * (0.6 if live_rings().is_empty() else 1.0) / orrery_speed()


## The ALIGN glow is the borrowed move's first warning: like a tell, never shortened (not even by the enrage).
func align_time() -> float:
	return Tuning.ZS_ALIGN


## The soft enrage (plan D9): x1 until phase 3, then +ZS_ENRAGE_STEP every ZS_ENRAGE_EVERY s up to the mode's cap. It speeds the
## rings, the gap between moves and a move's attack and recovery (the kit never shortens a tell by `speed`); never the lock.
func orrery_speed() -> float:
	if phase < MAX_PHASE:
		return 1.0
	var steps := floorf(enrage_t / Tuning.ZS_ENRAGE_EVERY)
	return minf(1.0 + Tuning.ZS_ENRAGE_STEP * steps, Tuning.ZS_ENRAGE_CAP[clampi(mode, 0, Tuning.ZS_ENRAGE_CAP.size() - 1)])


func drop_point() -> Vector3:
	return _clamp_in_arena(global_position, 2.0)


func gems_broken() -> int:
	return gem_dark.count(true)


func live_rings() -> Array:
	var out: Array = []
	for i in 3:
		if not gem_dark[i]:
			out.append(i)
	return out


func ring_radius(i: int) -> float:
	return OrreryCitadel.RING_RADII[i] * radius / OrreryCitadel.ARENA_RADIUS   # the citadel's ring bands (a test arena of another radius scales them)


func emblem_point(i: int) -> Vector3:
	var a: float = ring_angle[i]
	return center + Vector3(cos(a), 0.0, sin(a)) * ring_radius(i)


## Shortest signed turn (rad) that brings ring `i`'s emblem to the meridian.
func align_delta(i: int) -> float:
	return wrapf(MERIDIAN - ring_angle[i], -PI, PI)


## The rings that align this cycle, nearest the meridian first (ties go to the lower ring): one in phases 1 and 3, the two
## nearest in phase 2 (the Conjunction; the first is the lead, the ring that locks). No dice.
func _aligned_rings(ph: int) -> Array:
	var order := live_rings()
	order.sort_custom(func(a, b):
		var da := absf(align_delta(a))
		var db := absf(align_delta(b))
		return da < db - 0.0001 or (absf(da - db) <= 0.0001 and a < b))
	return order.slice(0, 2 if ph == 2 else 1)


func _clamp_in_arena(p: Vector3, margin: float) -> Vector3:
	var rel := Vector3(p.x - center.x, 0.0, p.z - center.z)
	var lim := maxf(radius - margin, 1.0)
	if rel.length() > lim:
		rel = rel.normalized() * lim
	return Vector3(center.x + rel.x, 0.0, center.z + rel.z)


# --- The kit's host methods (BossMove header) ---------------------------------------------------------

func move_origin() -> Vector3:
	return global_position


func move_parent() -> Node:
	return get_parent()


func move_players() -> Array:
	return get_tree().get_nodes_in_group("players").filter(func(p): return p is Combatant and not p.is_dead()) if is_inside_tree() else []


func move_deal(p: Combatant, mult: float, element: Enums.Element, can_block: bool) -> void:
	if p == null or not is_instance_valid(p) or p.is_dead():
		return
	var before := p.hp
	var res: float = p.stats.get_res(element)
	var conj := Tuning.ZS_CONJ_MULT if in_conjunction() else 1.0   # two borrowed blows landing together never one-shot
	_deal(p, DamageCalc.unblockable(stats.strength * dmg_mult * mult * Tuning.ZS_DMG_MULT * conj, p.stats.spirit, res), can_block)
	if p.hp < before and not p.is_dead() and ELEMENT_STATUS.has(element):
		p.apply_status(ELEMENT_STATUS[element], before - p.hp)


## What the animation plays for a kit move's beats: its own moves raise the crown, a borrowed one casts.
func move_beat(beat: String, seconds: float) -> void:
	var own: bool = _cur != null and _cur.id in ["zenith_lance", "orbit", "crown_pull"]
	match beat:
		"tell":
			animate("zv_raise" if own else "zv_cast", seconds)
		"strike":
			animate("zv_strike", maxf(seconds, 0.3))


func move_set_pos(p: Vector3) -> void:
	global_position = p


func move_clamp(p: Vector3) -> Vector3:
	return _clamp_in_arena(p, WALL_MARGIN)


## A shove stops at the arena's rim: nothing here throws a player off the floor.
func move_shove(p, v: Vector3) -> void:
	var ahead: Vector3 = p.global_position + v * 0.35 + v.normalized() * 0.4
	if Vector2(ahead.x - center.x, ahead.z - center.z).length() > radius - 1.0:
		return
	p.shove(v)


func move_add_piece(n: Node) -> void:
	if get_parent() == null:
		return
	_pieces.append(n)
	if n.get_parent() != null:
		return   # the move already hung it (a molten ring): only track it for the floor turn
	if Engine.is_in_physics_frame():
		get_parent().add_child.call_deferred(n)
	else:
		get_parent().add_child(n)


## Crown Pull's floor turn: the lingering hazards (molten rings, craters) are carried round the middle with the players.
func floor_turn(angle: float) -> void:
	for n in _pieces.duplicate():
		if not is_instance_valid(n):
			_pieces.erase(n)
		elif n is Node3D and n.is_inside_tree():
			var rel: Vector3 = (n as Node3D).global_position - center
			(n as Node3D).global_position = center + Vector3(rel.x, rel.y, rel.z).rotated(Vector3.UP, -angle)
	for i in 3:
		ring_angle[i] += angle   # the rings turn with the floor: the next borrowed move is not the one you were reading


# --- Damage: the lock, the break gauge and the gems ----------------------------------------------------

func modify_incoming(damage: float, result: Dictionary) -> float:
	var d := super.modify_incoming(damage, result)
	return d * Tuning.ZS_OPEN_MULT if is_open() and not result.get("dot", false) else d


func receive(result: Dictionary, from: Node = null) -> void:
	if is_dead():
		return
	var before := hp
	super.receive(result, from)
	var taken := before - hp
	if taken <= 0.0 or is_dead():
		return
	var dot: bool = result.get("dot", false)
	if is_open() and stage != Stage.TOPPLED and not dot:
		open_hits += 1
	if result.get("star", false):   # a hook-pulled star: the Star gem's tool, only in the Star ring's lock
		if stage == Stage.LOCK and locked_ring == STAR:
			_gem_damage(STAR, gem_max * Tuning.ZS_STAR_GEM)
		return
	if stage == Stage.LOCK and locked_ring >= 0 and not dot:
		_gem_damage(locked_ring, taken)   # the gem of the locked ring only, never on a topple
	if stage not in [Stage.TOPPLED, Stage.ROAR] and not dot:
		break_gauge += taken * (Tuning.ZS_OPEN_GAUGE if is_open() else 1.0)


## A parry or a stun weapon doesn't daze a boss; it only shakes the break gauge.
func stun(_seconds: float, _say: String = "Stunned!") -> void:
	if is_dead() or stage in [Stage.TOPPLED, Stage.ROAR] or moves.committed():
		return
	break_gauge += break_max * 0.15


func _gem_damage(ring: int, amount: float) -> void:
	if gem_dark[ring]:
		return
	gem_hits += 1
	gem_hp[ring] -= amount
	if gem_hp[ring] <= 0.0:
		_break_gem(ring)


func _break_gem(ring: int) -> void:
	gem_hp[ring] = 0.0
	gem_dark[ring] = true
	if model:
		for n in model.find_children("*gem_%s*" % RING_NAMES[ring].to_lower(), "", true, false):
			(n as Node3D).visible = false
	if ring == chosen and stage in [Stage.ALIGN]:
		chosen = -1
	if ring == joined and stage in [Stage.ALIGN]:
		joined = -1
	if is_inside_tree():
		var at := _crown_point()
		for k in 5:
			ImpactFx.burst(get_parent(), at, Vector3(sin(k * 1.3), 0.7, cos(k * 1.3)), RING_COL[ring], 10)
		Sfx.play("crystal_shatter", at, 4.0, 0.8)
		Sfx.play("moon_chime", at, 3.0, CHIME_PITCH[ring] * 0.5)
		get_tree().call_group("camera_rig", "add_trauma", 0.4)
		popup_text("The %s gem shatters!" % RING_NAMES[ring], RING_COL[ring])
	gem_broken.emit(ring)


func _crown_point() -> Vector3:
	if model != null and model.head != null and model.head.is_inside_tree():
		return model.head.global_position
	return global_position + Vector3(0, 5.2, 0)


## A burning star the Starhook pulled: it flies to the gem and strikes it (the Star gem's tool).
func _on_star_pulled(_p: Node3D, pos: Vector3) -> void:
	stars_pulled += 1
	if not is_inside_tree():
		star_hit()
		return
	var bolt := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.4
	sm.height = 0.8
	bolt.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.95, 0.8)
	mat.emission_enabled = true
	mat.emission = Color(0.9, 0.9, 1.0)
	mat.emission_energy_multiplier = 3.0
	bolt.material_override = mat
	get_parent().add_child(bolt)
	bolt.global_position = pos
	var dest := _crown_point()
	var tw := bolt.create_tween()
	tw.tween_property(bolt, "global_position", dest, clampf(pos.distance_to(dest) / 16.0, 0.3, 1.2))
	tw.tween_callback(func():
		bolt.queue_free()
		if is_instance_valid(self) and not is_dead():
			star_hit())
	Sfx.play("whoosh", pos, 0.0, 1.2)


func star_hit() -> void:
	if is_dead():
		return
	if is_inside_tree():
		ImpactFx.burst(get_parent(), _crown_point(), Vector3.UP, RING_COL[STAR], 14)
		Sfx.play("shock_zap", _crown_point(), 3.0, 0.9)
	receive({"damage": maxi(1, roundi(max_hp * STAR_HP)), "crit": false, "blocked": false, "hazard": true, "star": true}, null)


func _topple() -> void:
	topples += 1
	break_gauge = 0.0
	break_max *= Tuning.ZS_BREAK_GROWTH
	moves.cancel_all()
	_cur = null
	_cast.clear()
	_pending = null
	locked_ring = -1
	chosen = -1
	joined = -1
	_enter(Stage.TOPPLED, Tuning.ZS_TOPPLE)
	animate("zv_topple", Tuning.ZS_TOPPLE)
	if is_inside_tree():
		popup_text("Toppled!", Color(1.0, 0.9, 0.55))
		get_tree().call_group("camera_rig", "add_trauma", 0.45)
		Sfx.play("bulwark_clank", global_position, 3.0, 0.6)
	toppled_now.emit()


# --- The brain -----------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _anchored:
		_anchored = true
		if not _arena_set:
			center = Vector3(global_position.x, 0.0, global_position.z)
		_ensure_orrery()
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
	if phase >= MAX_PHASE and stage not in [Stage.TOPPLED, Stage.ROAR]:
		enrage_t += delta
	_tick_rings(delta)
	_tick_visuals()
	if stage not in [Stage.TOPPLED, Stage.ROAR, Stage.RECOVER] and break_gauge >= break_max and not moves.committed():
		_topple()
		return
	_stage_t -= delta
	match stage:
		Stage.IDLE:
			_turn_to(target.global_position, delta, 2.4)
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				_next_cycle()
		Stage.OWN:
			if _cur != null and _cur.beat == BossMove.Beat.TELL:
				_turn_to(target.global_position, delta, 3.0)
			if _cur == null or _cur.is_done():
				_begin_align()
		Stage.ALIGN:
			_tick_align(delta)
		Stage.BORROW:
			if _cur is CoronaBeam and _cur.beat == BossMove.Beat.ACTIVE:
				_turn_to(global_position + Vector3(cos((_cur as CoronaBeam).angle), 0, sin((_cur as CoronaBeam).angle)) * 4.0, delta, 6.0)
			elif _cur != null and _cur.beat == BossMove.Beat.TELL:
				_turn_to(target.global_position, delta, 3.0)
			if _pending != null:
				_pending_t -= delta
				if _pending_t <= 0.0:
					_start_pending()
			if _pending == null and _cast.all(func(m: BossMove): return m.is_done()):
				_enter_lock()
		Stage.LOCK:
			if _stage_t <= 0.0:
				_end_lock()
		Stage.RETURN:
			_ret_t += delta
			var k := clampf(_ret_t / RETURN_TIME, 0.0, 1.0)
			move_set_pos(_ret_from.lerp(center, k * k * (3.0 - 2.0 * k)))
			if k >= 1.0:
				_idle(1.0)
		Stage.TOPPLED:
			if _stage_t <= 0.0:
				_enter(Stage.RECOVER, RECOVER_TIME)
				animate("zv_recover", RECOVER_TIME)
		Stage.RECOVER, Stage.ROAR:
			if _stage_t <= 0.0:
				_idle(1.0)


func _enter(s: Stage, t: float) -> void:
	stage = s
	_stage_t = t


func _idle(share: float) -> void:
	_cur = null
	_enter(Stage.IDLE, 0.0)
	_attack_timer = gap() * share
	animate("zv_ready", -1.0)


func _turn_to(p: Vector3, delta: float, speed: float) -> void:
	var d := p - global_position
	d.y = 0.0
	if d.length() > 0.1:
		face(d.normalized(), delta, speed)


func _tick_rings(delta: float) -> void:
	for i in 3:
		if gem_dark[i]:
			continue   # a dark ring stands still
		if i == chosen and stage in [Stage.ALIGN, Stage.BORROW, Stage.LOCK]:
			continue   # held on the meridian
		if i == joined and stage in [Stage.ALIGN, Stage.BORROW]:
			continue   # the Conjunction's second ring, held beside it until the cast ends
		ring_angle[i] = fposmod(ring_angle[i] + Tuning.ZS_RING_SPEED[i] * orrery_speed() * delta, TAU)


func _next_cycle() -> void:
	if phase < MAX_PHASE and hp / max_hp <= PHASE_HP[phase]:
		_advance_phase()
		return
	cycles += 1
	_start_own(OWN_MOVES[_own_i % OWN_MOVES.size()])
	_own_i += 1


func _start_own(kind: String) -> void:
	var m: BossMove
	match kind:
		"lance":
			m = ZenithLance.new()
			lances += 1
		"orbit":
			m = OrbitMove.new()
			orbits += 1
		_:
			m = CrownPull.new()
			pulls += 1
	_cur = m
	_enter(Stage.OWN, 0.0)
	if not moves.start(m, self, target, orrery_speed(), true):
		_idle(1.0)


## The own move is over: pick the ring and ease it onto the meridian (a long glow and its chime come before the move's tell).
func _begin_align() -> void:
	var list := _aligned_rings(phase)
	if list.is_empty():
		chosen = -1   # all three gems are broken: its own moves alone, and each leaves the bare crown open (no gem to hit)
		_enter_lock()
		return
	chosen = list[0]
	joined = list[1] if list.size() > 1 else -1
	_align_t = 0.0
	_align_from = ring_angle[chosen]
	_align_delta = align_delta(chosen)
	if joined >= 0:
		_align_from2 = ring_angle[joined]
		_align_delta2 = align_delta(joined)
	_cur = null
	_enter(Stage.ALIGN, align_time())
	animate("zv_cast", align_time())
	_chime(chosen)
	ring_aligned.emit(chosen)
	if joined >= 0:
		_chime(joined)
		ring_aligned.emit(joined)


func _tick_align(delta: float) -> void:
	if chosen < 0 or gem_dark[chosen]:
		_begin_align()   # the chosen ring went dark mid-cycle: choose again
		return
	if joined >= 0 and gem_dark[joined]:
		joined = -1
	_align_t += delta
	var k := clampf(_align_t / align_time(), 0.0, 1.0)
	var e := k * k * (3.0 - 2.0 * k)
	ring_angle[chosen] = fposmod(_align_from + _align_delta * e, TAU)
	if joined >= 0:
		ring_angle[joined] = fposmod(_align_from2 + _align_delta2 * e, TAU)
	_turn_to(target.global_position, delta, 3.0)
	if k >= 1.0:
		if joined >= 0:
			_conjoin(chosen, joined)
		else:
			_borrow(chosen)


func _chime(ring: int) -> void:
	if is_inside_tree():
		Sfx.play("moon_chime", emblem_point(ring) + Vector3(0, 2.0, 0), 3.0, CHIME_PITCH[ring])


## Borrow the next move of ring `ring`'s Royal (one kit unit, its own numbers, no opening of its own).
func _borrow(ring: int) -> void:
	var kind: String = BORROWED[ring][_toggle[ring] % 2]
	_toggle[ring] += 1
	borrows[ring] += 1
	var m := _make_move(kind)
	_cur = m
	_cast = [m]
	_pending = null
	_enter(Stage.BORROW, 0.0)
	if not moves.start(m, self, target, orrery_speed(), false):
		_enter_lock()


## A borrowed kit move by name (its Royal's own numbers; the Sovereign runs it with no opening of its own).
func _make_move(kind: String) -> BossMove:
	match kind:
		"corona":
			var c := CoronaBeam.new()
			c.mirrors = []   # the plain beam: the Sovereign's own sunlight never bounces off the shield's mirrors
			return c
		"pounce":
			return SunfallPounce.new()
		"well":
			return GravityWell.new()
		"tide":
			return TideRing.new()
		"starfall":
			var s := StarfallMove.new()
			s.on_star_pulled = _on_star_pulled
			return s
		"comet":
			return CometCharge.new()
		_:
			var l := ConstellationLines.new()
			l.node_points = _star_points
			return l


## The Conjunction's table (R4-23; plan "Conjunction"), one combination per pair of rings, whichever leads: the first move
## starts at once, the second after its stagger (s). At most one moves the body (BossMoveSet refuses a second).
##   Sun + Moon:  a Gravity Well under you, then a Corona Beam aimed once the pull is live (the drag leads into the sweep)
##   Moon + Star: Starfall over a Tide Ring (the stars land as the wave runs: jump the wave, leave the rings)
##   Sun + Star:  Constellation Lines, then a Comet Charge through them once the first group is warned
const CONJUNCTIONS := {
	"sun_moon": ["well", "corona", Tuning.RK_WELL_TELL],
	"moon_star": ["tide", "starfall", 0.0],
	"sun_star": ["lines", "comet", Tuning.RK_LINES_WARN],
}


static func pair_key(a: int, b: int) -> String:
	return "%s_%s" % [RING_NAMES[mini(a, b)].to_lower(), RING_NAMES[maxi(a, b)].to_lower()]


## Phase 2: both rings' Royals at once. The lead ring (`lead`, nearest the meridian) is the one that locks after.
func _conjoin(lead: int, join: int) -> void:
	var key := pair_key(lead, join)
	var row: Array = CONJUNCTIONS[key]
	conjunctions += 1
	conj_pairs[key] = int(conj_pairs.get(key, 0)) + 1
	borrows[lead] += 1
	borrows[join] += 1
	var first := _make_move(row[0])
	_pending = _make_move(row[1])
	_pending_t = float(row[2])
	_cur = first
	_cast = [first, _pending]
	_enter(Stage.BORROW, 0.0)
	if not moves.start(first, self, target, orrery_speed(), false):
		_cast.erase(first)
	if _pending_t <= 0.0:
		_start_pending()


func _start_pending() -> void:
	var m := _pending
	_pending = null
	if m == null:
		return
	if not is_instance_valid(target) or not moves.start(m, self, target, orrery_speed(), false):
		_cast.erase(m)
		return
	if _cur == null or not _cur.moves_body or _cur.is_done():
		_cur = m   # the body follows the newer move unless the first is still carrying it (Stage.BORROW turns to it)


## Six points round the Star ring, turning with it (Constellation Lines' nodes).
func _star_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k in 6:
		var a: float = ring_angle[STAR] + TAU * k / 6.0
		out.append(center + Vector3(cos(a), 0.0, sin(a)) * ring_radius(STAR))
	return out


## The borrowed move is over: the ring locks to it and the core is open.
func _enter_lock() -> void:
	locked_ring = chosen
	joined = -1   # only the lead ring locks: its gem is the one open (the tether's colour says which)
	_cur = null
	_cast.clear()
	_pending = null
	_enter(Stage.LOCK, Tuning.ZS_LOCK)
	animate("zv_lock", Tuning.ZS_LOCK)
	locked.emit(locked_ring)


func _end_lock() -> void:
	locked_ring = -1
	chosen = -1
	if Vector2(global_position.x - center.x, global_position.z - center.z).length() > 1.5:
		_ret_from = global_position
		_ret_t = 0.0
		_enter(Stage.RETURN, 0.0)   # the pounce left it off the dais: it walks back, never a teleport
	else:
		_idle(1.0)


func _advance_phase() -> void:
	phase += 1
	_enter(Stage.ROAR, ROAR_TIME)
	animate("zv_roar", ROAR_TIME)
	if is_inside_tree():
		Sfx.play("lev_roar", global_position + Vector3(0, 2.0, 0), 4.0, 1.1)
		get_tree().call_group("camera_rig", "add_trauma", 0.5)
	_on_phase_start(phase)
	phase_changed.emit(phase)


## R4-23 (part B) hooks here: phase 2's Conjunction (two rings align), phase 3's shattered isles, the echoes, the soft enrage.
func _on_phase_start(_ph: int) -> void:
	pass


# --- Look: the orrery ------------------------------------------------------------------------------------

func _ensure_orrery() -> void:
	if _orrery != null or not is_inside_tree() or get_parent() == null:
		return
	_orrery = Node3D.new()
	_orrery.name = "orrery"
	get_parent().add_child(_orrery)
	_orrery.global_position = Vector3(center.x, 0.08, center.z)
	var mer := MeshInstance3D.new()   # the north line: a pale strip from the dais to the rim
	var bm := BoxMesh.new()
	bm.size = Vector3(0.18, 0.04, radius * 0.9)
	mer.mesh = bm
	mer.material_override = _glow_mat(Color(1, 1, 1), 0.8, 0.5)
	mer.position = Vector3(0, 0.02, -radius * 0.45)
	_orrery.add_child(mer)
	for i in 3:
		var r := ring_radius(i)
		var mat := _glow_mat(RING_COL[i], 0.6)
		_ring_mats.append(mat)
		var pv := Node3D.new()
		_orrery.add_child(pv)
		_ring_pivots.append(pv)
		var half_w := OrreryCitadel.RING_WIDTH * 0.5 * radius / OrreryCitadel.ARENA_RADIUS
		for edge in [-1.0, 1.0]:   # a glowing rim along each edge of the citadel's floor band
			var tm := TorusMesh.new()
			tm.inner_radius = r + edge * half_w - 0.14
			tm.outer_radius = r + edge * half_w + 0.14
			tm.rings = 96
			tm.ring_segments = 8
			var band := MeshInstance3D.new()
			band.mesh = tm
			band.material_override = mat
			band.scale = Vector3(1, 0.3, 1)
			_orrery.add_child(band)
		for k in range(1, 8):   # tick marks, so the turning is readable between emblems
			var tick := MeshInstance3D.new()
			var tb := BoxMesh.new()
			tb.size = Vector3(0.5, 0.12, 0.5)
			tick.mesh = tb
			tick.material_override = mat
			var ta := TAU * k / 8.0
			tick.position = Vector3(cos(ta) * r, 0.1, sin(ta) * r)
			pv.add_child(tick)
		var emb := MeshInstance3D.new()   # the emblem: a diamond, a hoop, a spike (shape, not only colour)
		match i:
			SUN:
				var b := BoxMesh.new()
				b.size = Vector3(1.5, 1.5, 1.5)
				emb.mesh = b
				emb.rotation = Vector3(deg_to_rad(45), deg_to_rad(45), 0)
			MOON:
				var t := TorusMesh.new()
				t.inner_radius = 0.5
				t.outer_radius = 0.95
				emb.mesh = t
				emb.rotation = Vector3(deg_to_rad(90), 0, 0)
			_:
				var c := CylinderMesh.new()
				c.top_radius = 0.0
				c.bottom_radius = 0.7
				c.height = 2.4
				emb.mesh = c
		emb.material_override = mat
		emb.position = Vector3(r, 1.0, 0)
		pv.add_child(emb)
		var gl := MeshInstance3D.new()   # the long glow: a column of light over the aligned emblem
		var gc := CylinderMesh.new()
		gc.top_radius = 0.25
		gc.bottom_radius = 0.6
		gc.height = 14.0
		gl.mesh = gc
		gl.material_override = _glow_mat(RING_COL[i], 2.5, 0.35)
		gl.position = Vector3(r, 7.0, 0)
		gl.visible = false
		pv.add_child(gl)
		_glows.append(gl)
	_zs_tether = MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = 0.1
	tc.bottom_radius = 0.1
	tc.height = 1.0
	_zs_tether.mesh = tc
	_zs_tether.visible = false
	_orrery.add_child(_zs_tether)
	_tick_visuals()


static func _glow_mat(c: Color, energy: float, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c, alpha)
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


func _tick_visuals() -> void:
	if _orrery == null or not is_instance_valid(_orrery):
		return
	var preview: Array = _aligned_rings(phase) if stage in [Stage.IDLE, Stage.OWN] else []
	for i in 3:
		(_ring_pivots[i] as Node3D).rotation.y = -ring_angle[i]
		var mat: StandardMaterial3D = _ring_mats[i]
		var lit := (i == chosen and stage in [Stage.ALIGN, Stage.BORROW, Stage.LOCK]) or (i == joined and stage in [Stage.ALIGN, Stage.BORROW])
		if gem_dark[i]:
			mat.emission_energy_multiplier = 0.0
			mat.albedo_color = Color(0.18, 0.18, 0.2)
		elif lit:
			mat.emission_energy_multiplier = 4.0
		else:
			mat.emission_energy_multiplier = 1.4 if i in preview else 0.5   # the next ring glows softly all the time
		(_glows[i] as Node3D).visible = lit
	var tether_on := stage == Stage.LOCK and locked_ring >= 0
	_zs_tether.visible = tether_on
	if tether_on:
		var a := emblem_point(locked_ring) + Vector3(0, 1.0, 0)
		var b := global_position + Vector3(0, 2.5, 0)
		_zs_tether.material_override = _glow_mat(RING_COL[locked_ring], 3.0)
		_zs_tether.global_position = (a + b) * 0.5
		_zs_tether.scale = Vector3(1, maxf(a.distance_to(b), 0.1), 1)
		if a.distance_to(b) > 0.2:
			_zs_tether.look_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.9 else Vector3.RIGHT)
			_zs_tether.rotate_object_local(Vector3.RIGHT, PI * 0.5)


# --- Death and retries ----------------------------------------------------------------------------------

func clear_arena() -> void:
	moves.cancel_all()
	if _orrery != null and is_instance_valid(_orrery):
		_orrery.queue_free()
	_orrery = null
	_ring_pivots.clear()
	_ring_mats.clear()
	_glows.clear()
	_pieces.clear()


func _exit_tree() -> void:
	if not is_dead() and hp > 0.0:
		clear_arena()


func _on_died() -> void:
	clear_arena()
	if is_inside_tree():
		popup_text("The Zenith Sovereign falls!", Color(1.0, 0.92, 0.6))
		get_tree().call_group("camera_rig", "add_trauma", 0.7)
		Sfx.play("bulwark_clank", global_position + Vector3(0, 2.0, 0), 6.0, 0.4)
	super._on_died()
