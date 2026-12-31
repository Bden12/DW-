class_name Lunarch
extends Enemy
## The Lunarch (step 330, plan row R4-18; GDD 18): the Moon Royal, a vast moon moth with crescent wings, over the Moonwell
## Sanctum's five isles. A loop, not a timer: Gravity Well and Tide Ring (kit moves, `BossMove`) and Mirror Phase (its own).
## The opening its own move makes: after a Tide Ring the wings fold and it sinks to the isle (x1.5 damage, break gauge x2),
## and only then does the moon-disk on its back hang within a hook's reach (a StarAnchor, live only while it is open).
## A broken disk ends Mirror Phase. Phase 2: the bridges fade sooner and it flies between isles (`_begin_travel` at a steady speed, never a cut);
## phase 3: low gravity over every isle, and two Tide Rings at once. No move pushes or drags a player off an isle: the
## host's `move_shove` stops at each isle's warn line. The room (step 679): the sea comes over the isle by itself, a low wave (MoonHazard TIDE) from beside the
## moth and across it, all fight and through its openings: jump it. It runs kit moves through `BossMoveSet`: it is the host they ask.

signal phase_changed(phase: int)
signal toppled_now
signal disk_shattered

enum Stage { IDLE, CAST, MIRROR, FLY, OPEN, TOPPLED }

const MODEL_SCALE := 3.2
const HOVER := 3.2               # body height over the isle while it flies
const SUNK := 0.7                # and sunk, wings folded
const DISK_ANCHOR_Y := 4.6       # the hook anchor over its back, from the floor (live while open)
const DISK_REACH_Y := 2.0        # a blow from at least this high (a hook flight, a hang) reaches the disk
const PHASE_HP := [1.0, 0.65, 0.3]
const PHASE_NAMES := ["", "Waxing", "Gibbous", "Full Moon"]
const MAX_PHASE := 3
const ATTACK_GAP := [1.8, 1.8, 1.5, 1.2]
const OPEN_MULT := 1.5
const BREAK_SHARE := 0.10
const BREAK_GROWTH := 1.25
const DISK_SHARE := 0.12
const TOPPLE_TIME := 5.0
const WARN_INSET := 1.4          # the line (from an isle's rim) no shove carries a player past
const SOLID_P2 := 0.6            # phase 2: bridges stay solid this share of their time
const FLY_TIME := 2.4
const CRY_TIME := 1.4
const CRY_PUSH := 7.0
const RING_GAP := 1.1            # phase 3: the second Tide Ring starts this long after the first
const MIRROR_TIME := 6.2
const MIRROR_VOLLEYS := [1.7, 4.0]
const ROTATION := [[], ["well", "ring", "well", "ring"], ["well", "mirror", "ring", "fly", "well", "ring"],
		["well", "mirror", "ring", "well", "fly", "ring"]]
const LOWGRAV_HANG := 1.8

var phase := 1
var stage: Stage = Stage.IDLE
var hold := false                 # tests and tools
var break_gauge := 0.0
var break_max := 1.0
var topples := 0
var disk_hp := 1.0
var disk_max := 1.0
var disk_broken := false
var open_hits := 0
var disk_hits := 0
var wells := 0
var rings := 0
var mirrors := 0
var flights := 0
var copy_strikes := 0
var shoves := 0
var shoves_stopped := 0
var isles: Array = []             # Rect2 (world x, z) of each isle
var spans: Array = []             # the arena's bridge hazards (MoonHazard)
var copies: Array = []
var moves := BossMoveSet.new()
var disk_anchor: StarAnchor
var shadow: MeshInstance3D
var lowgrav: Array = []
var tide: MoonHazard              # the room's wave now running, or null
var tides := 0
var _sea := RoomClock.new(Tuning.LU_SEA_FIRST)

var _anchored := false
var _stage_t := 0.0
var _attack_timer := 2.0
var pressure := RoyalPressure.new(self, ["Starmote", "Skyrake", "Tidemoth"], Enums.Element.WATER)   # step 360
var _move_index := 0
var _open_s := 0.0
var _ring2_in := -1.0
var _body_y := 0.0
var _hover_y := HOVER
var _fly_from := Vector3.ZERO
var _fly_to := Vector3.ZERO
var _fly_mask := 0
var _isle_i := 0
var _mirror_t := 0.0
var _volley := 0
var _bob := 0.0
var _beat_name := ""


func setup(p_kind: String, p_level: int, _p_variant: Enums.Variant, seed_value: int = 0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, _p_affinity: int = 0) -> void:
	super.setup(p_kind, p_level, Enums.Variant.NORMAL, seed_value, p_mode)
	stats.hp *= Tuning.LUNARCH_HP_MULT
	stats.defense *= Tuning.SZ_DEF_MULT
	set_stats(stats)
	if model:
		model.scale = Vector3.ONE * MODEL_SCALE
	var base := max_hp / Tuning.LUNARCH_HP_MULT   # shares of the base HP: the tankier body doesn't stretch topples
	break_max = base * BREAK_SHARE
	disk_max = base * DISK_SHARE
	disk_hp = disk_max


## The arena the sanctum gives it: the isles' rectangles and the bridges (MoonHazards) between them.
func set_arena(p_isles: Array, p_spans: Array = []) -> void:
	isles = p_isles
	spans = p_spans


func phase_name() -> String:
	return PHASE_NAMES[phase]


func is_open() -> bool:
	return stage == Stage.OPEN or stage == Stage.TOPPLED


func has_break_gauge() -> bool:
	return true


func break_fill() -> float:
	return 1.0 if stage == Stage.TOPPLED else clampf(break_gauge / maxf(break_max, 0.001), 0.0, 1.0)


func bar_phase_text() -> String:
	return phase_name()


func bar_state_text() -> String:
	match stage:
		Stage.OPEN: return "WINGS FOLDED  ·  STRIKE NOW"
		Stage.TOPPLED: return "TOPPLED  ·  STRIKE NOW"
	return ""


func gap() -> float:
	return SpireLeviathan.mode_gap(ATTACK_GAP[phase] * pressure.gap_share(), mode)


func drop_point() -> Vector3:
	return clamp_to_isles(global_position)


# --- Isles: where a player may be moved ------------------------------------------------------------

func _rects() -> Array:
	if isles.is_empty():
		var c := Vector3(global_position.x, 0, global_position.z)
		return [Rect2(c.x - 12.0, c.z - 12.0, 24.0, 24.0)]
	return isles


## The isle (index) this point stands on, or -1 (a bridge, or the sea).
func isle_at(p: Vector3, inset: float = 0.0) -> int:
	var r := _rects()
	for i in r.size():
		if (r[i] as Rect2).grow(-inset).has_point(Vector2(p.x, p.z)):
			return i
	return -1


## The nearest point of the isles to `p`, inside the warn line.
func clamp_to_isles(p: Vector3) -> Vector3:
	var best := p
	var best_d := INF
	for rc in _rects():
		var r: Rect2 = (rc as Rect2).grow(-WARN_INSET)
		var q := Vector3(clampf(p.x, r.position.x, r.end.x), p.y, clampf(p.z, r.position.y, r.end.y))
		var d := q.distance_to(p)
		if d < best_d:
			best_d = d
			best = q
	return best


# --- The kit's host (BossMove asks for these) --------------------------------------------------------

func move_origin() -> Vector3:
	return global_position


func move_parent() -> Node:
	return get_parent()


func move_players() -> Array:
	return get_tree().get_nodes_in_group("players").filter(func(p): return p is Combatant and not p.is_dead()) if is_inside_tree() else []


func move_deal(p, mult: float, p_element, can_block: bool) -> void:
	_deal(p, DamageCalc.unblockable(stats.strength * dmg_mult * mult * Tuning.LUNARCH_DMG_MULT, p.stats.spirit, p.stats.get_res(p_element)), can_block)


func move_beat(beat_name: String, seconds: float) -> void:
	_beat_name = beat_name
	match beat_name:
		"tell":
			animate("td_pulse", seconds)
		"strike":
			animate("td_spit", maxf(seconds, 0.3))


func move_set_pos(p: Vector3) -> void:
	global_position = Vector3(p.x, global_position.y, p.z)


func move_clamp(p: Vector3) -> Vector3:
	return clamp_to_isles(p)


func move_add_piece(n: Node) -> void:
	if get_parent():
		get_parent().add_child(n)


## No move throws a player off an isle (the rule): a shove is carried only while the spot it leads to, and a little
## beyond, is still inside the warn line of the isle the player stands on. On a bridge it does nothing.
func move_shove(p, v: Vector3) -> void:
	shoves += 1
	var pos: Vector3 = p.global_position
	if isle_at(pos, WARN_INSET) < 0:
		shoves_stopped += 1
		return
	var ahead := pos + v * 0.35 + v.normalized() * 0.4
	if isle_at(ahead, WARN_INSET) != isle_at(pos, WARN_INSET):
		shoves_stopped += 1
		return
	p.shove(v)


# --- Damage: the openings, the break gauge and the moon-disk -------------------------------------

func modify_incoming(damage: float, result: Dictionary) -> float:
	var d := super.modify_incoming(damage, result)
	return d * OPEN_MULT if is_open() and not result.get("dot", false) else d


## The disk takes a blow only while it is open and the blow comes from over its back: a hook flight or a hang.
func disk_exposed(from: Node) -> bool:
	if disk_broken or not is_open() or not (from is Node3D):
		return false
	return (from as Node3D).global_position.y - global_position.y >= DISK_REACH_Y


func hp_floor() -> float:
	return pressure.hp_floor()


## Step 360: RoyalPressure's circles pause while this is false.
func strikes_ok() -> bool:
	return stage != Stage.MIRROR   # find the real one


func receive(result: Dictionary, from: Node = null) -> void:
	if is_dead():
		return
	if pressure.blocks(result):
		return
	var before := hp
	super.receive(result, from)
	var taken := before - hp
	if taken <= 0.0 or is_dead():
		return
	var dot: bool = result.get("dot", false)
	if is_open() and not dot:
		open_hits += 1
	if not disk_broken and not dot and disk_exposed(from):
		disk_hits += 1
		disk_hp -= taken
		if disk_hp <= 0.0:
			_break_disk()
	if stage != Stage.TOPPLED and pressure.gauge_open():
		break_gauge += taken * (2.0 if stage == Stage.OPEN else 1.0)


## A parry or a stun weapon doesn't daze a boss; it only shakes the break gauge.
func stun(_seconds: float, _say: String = "Stunned!") -> void:
	if is_dead() or stage == Stage.TOPPLED:
		return
	if pressure.gauge_open():
		break_gauge += break_max * 0.15


func _topple() -> void:
	topples += 1
	pressure.toppled()
	break_gauge = 0.0
	break_max *= BREAK_GROWTH
	moves.cancel_all()
	_ring2_in = -1.0
	_clear_copies()
	_enter(Stage.TOPPLED, TOPPLE_TIME)
	_set_disk_live(true)
	animate("lu_fold", TOPPLE_TIME)
	if is_inside_tree():
		popup_text("Toppled!", Color(0.55, 0.75, 1.0))
		get_tree().call_group("camera_rig", "add_trauma", 0.45)
		Sfx.play("moon_gone", global_position, 3.0, 0.6)
	toppled_now.emit()


func _break_disk() -> void:
	disk_broken = true
	disk_hp = 0.0
	_clear_copies()
	_set_disk_live(false)
	if model:
		for n in model.find_children("*disk*", "", true, false):
			(n as Node3D).visible = false
	if is_inside_tree():
		var top := global_position + Vector3(0, SUNK + 2.4, 0)
		for i in 4:
			ImpactFx.burst(get_parent(), top, Vector3(sin(i * 1.6), 0.6, cos(i * 1.6)), Color(0.75, 0.85, 1.0), 10)
		Sfx.play("moon_chime", top, 4.0, 0.5)
		get_tree().call_group("camera_rig", "add_trauma", 0.35)
		popup_text("The moon-disk shatters!", Color(0.55, 0.9, 1.0))
	disk_shattered.emit()


# --- The brain ---------------------------------------------------------------------------------------

func _enter(s: Stage, t: float = 0.0) -> void:
	if stage == Stage.FLY and s != Stage.FLY:
		collision_mask = _fly_mask   # the flight passes over the sea; the walls over it must not catch it
	stage = s
	_stage_t = t


func _physics_process(delta: float) -> void:
	if not _anchored:
		_anchored = true
		_find_arena()
		if body_mesh:
			_body_y = body_mesh.position.y
		_make_disk()
		_isle_i = maxi(isle_at(global_position), 0)
	if is_dead():
		return
	_hover(delta)
	if hold:
		return
	_retarget -= delta
	if _retarget <= 0.0 or not is_instance_valid(target) or target.is_dead():
		_retarget = 1.0
		target = _nearest_player()
	if not is_instance_valid(target):
		return
	_check_phase()
	moves.tick(delta)
	pressure.tick(delta, stage == Stage.TOPPLED)
	_tick_sea(delta)
	for c in copies:
		if is_instance_valid(c):
			(c as MoonCopy).hover = _body_y + _hover_y + 0.18 * sin(_bob * 1.6)   # they breathe with it: only the shadow tells
			(c as MoonCopy).tick(delta)
	if break_gauge >= break_max and stage != Stage.TOPPLED and not moves.committed():
		_topple()
	_stage_t -= delta
	match stage:
		Stage.IDLE:
			if _roar_due:
				_moon_cry()
			_turn_to(target.global_position, delta, 1.6)
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				_next_move()
		Stage.CAST:
			_cast(delta)
		Stage.MIRROR:
			_tick_mirror(delta)
		Stage.FLY:
			var k := clampf(1.0 - _stage_t / FLY_TIME, 0.0, 1.0)
			_travel_step(delta)   # the pace and the lean; the path is eased (step 386: it set off and stopped dead at full speed)
			var e := k * k * (3.0 - 2.0 * k)
			move_set_pos(_fly_from.lerp(_fly_to, e))
			_hover_y = HOVER + 1.2 * 4.0 * k * (1.0 - k)
			if _stage_t <= 0.0:
				_hover_y = HOVER
				_stop()
				pressure.move_done()
				global_position = Vector3(_fly_to.x, global_position.y, _fly_to.z)
				_to_idle()
		Stage.OPEN, Stage.TOPPLED:
			if _stage_t <= 0.0:
				_rise()


func _hover(delta: float) -> void:
	_bob += delta
	if body_mesh == null:
		return
	var want := SUNK if is_open() else _hover_y + 0.18 * sin(_bob * 1.6)
	body_mesh.position.y = move_toward(body_mesh.position.y, _body_y + want, delta * (6.0 if is_open() else 3.0))


func _turn_to(p: Vector3, delta: float, speed: float) -> void:
	var d := p - global_position
	d.y = 0.0
	if d.length() > 0.1:
		face(d.normalized(), delta, speed)


func _to_idle() -> void:
	_attack_timer = gap()
	_enter(Stage.IDLE)


func _rise() -> void:
	_set_disk_live(false)
	_to_idle()


func _next_move() -> void:
	var extra := hard_move_time()
	if extra > 0.0:
		_attack_timer = extra + gap()
		return
	var seq: Array = ROTATION[phase]
	var m: String = seq[_move_index % seq.size()]
	_move_index += 1
	if m == "mirror" and disk_broken:
		m = "well"
	if m == "fly" and isles.size() < 2:
		m = "ring"
	match m:
		"well":
			_cast_well()
		"ring":
			_cast_ring()
		"mirror":
			_start_mirror()
		"fly":
			_start_fly()


func _run(m: BossMove) -> void:
	m.finished.connect(_on_move_finished)
	moves.start(m, self, target, 1.0, false)


func _on_move_finished(_hit: bool, open_s: float) -> void:
	_open_s = maxf(_open_s, open_s)


func _cast_well() -> void:
	wells += 1
	_open_s = 0.0
	_run(GravityWell.new())
	_enter(Stage.CAST)


func _cast_ring() -> void:
	rings += 1
	_open_s = 0.0
	_run(TideRing.new())
	_ring2_in = RING_GAP if phase >= 3 else -1.0
	_enter(Stage.CAST)


func _cast(delta: float) -> void:
	if _ring2_in > 0.0:
		_ring2_in -= delta
		if _ring2_in <= 0.0:
			rings += 1
			_run(TideRing.new())
			_ring2_in = -1.0
	if moves.running.is_empty() and _ring2_in <= 0.0:
		pressure.move_done()
		if _open_s > 0.0:
			_open(_open_s)
		else:
			_to_idle()


func _open(seconds: float) -> void:
	_open_s = 0.0
	_enter(Stage.OPEN, seconds)
	_set_disk_live(true)
	animate("lu_fold", seconds)


func _start_fly() -> void:
	flights += 1
	var n := isles.size()
	_isle_i = (_isle_i + 1 + int(rng.randi() % maxi(n - 1, 1))) % n
	_fly_from = Vector3(global_position.x, 0, global_position.z)
	var rc: Rect2 = isles[_isle_i]
	_fly_to = Vector3(rc.get_center().x, 0, rc.get_center().y)
	var to := _fly_to - _fly_from
	_fly_mask = collision_mask
	collision_mask = 0
	_begin_travel(to, maxf(to.length(), 0.1), maxf(to.length(), 0.1) / FLY_TIME, "td_pulse", 0.0, Callable(),
			State.MOVE, 0.0)
	_enter(Stage.FLY, FLY_TIME)


# --- Mirror Phase: two copies that hit and take nothing; the real one casts a shadow --------------

func _start_mirror() -> void:
	mirrors += 1
	_mirror_t = 0.0
	_volley = 0
	_clear_copies()
	if is_inside_tree() and get_parent():
		for i in 2:
			var c := MoonCopy.new()
			c.overload = overload
			c.setup("Lunarch", level, Enums.Variant.NORMAL, rng.randi() | 1, mode)
			c.boss_rank = ""
			c.reward_mult = 0.0
			c.boss = self
			get_parent().add_child(c)
			c.set_physics_process(false)   # after entering the tree: ready turns it back on
			var a := (1.0 + i * 2.0) * PI * 0.5 + rng.randf() * 0.4
			c.global_position = clamp_to_isles(global_position + Vector3(sin(a), 0, cos(a)) * 6.0)
			c.hover = _body_y + HOVER
			if c.model:
				c.model.scale = Vector3.ONE * MODEL_SCALE
			if c.has_method("snap_visual"):
				c.snap_visual()
			c.ghost(_sees_through())
			copies.append(c)
			ImpactFx.burst(get_parent(), c.global_position + Vector3(0, HOVER, 0), Vector3.UP, Color(0.8, 0.85, 1.0), 14)
		ImpactFx.burst(get_parent(), global_position + Vector3(0, HOVER, 0), Vector3.UP, Color(0.8, 0.85, 1.0), 14)   # all three: no tell
		_show_shadow(true)
		popup_text("Mirror Phase!", Color(0.8, 0.85, 1.0))
		Sfx.play("moon_chime", global_position + Vector3(0, 3, 0), 2.0, 1.2)
	animate("td_pulse", 1.0)
	_enter(Stage.MIRROR)


## With the Sunlens in the player's bag the copies show for what they are the moment they appear.
func _sees_through() -> bool:
	var p = target
	return p != null and is_instance_valid(p) and "progress" in p and p.progress != null and p.progress.owns_tool(ToolItem.SUNLENS)


func _tick_mirror(delta: float) -> void:
	_mirror_t += delta
	_turn_to(target.global_position, delta, 1.6)
	for c in copies:
		if is_instance_valid(c) and not (c as MoonCopy).is_striking():
			(c as MoonCopy).look_to(target.global_position, delta)
	if _volley < MIRROR_VOLLEYS.size() and _mirror_t >= MIRROR_VOLLEYS[_volley] - MoonCopy.TELL:
		_volley += 1
		for c in copies:
			if is_instance_valid(c):
				(c as MoonCopy).begin_strike(target.global_position)
				copy_strikes += 1
	if _mirror_t >= MIRROR_TIME and not copies.any(func(c): return is_instance_valid(c) and (c as MoonCopy).is_striking()):
		pressure.move_done()
		_clear_copies()
		_to_idle()


func copy_hit(p) -> void:
	move_deal(p, 1.5, Enums.Element.WATER, false)


func _clear_copies() -> void:
	for c in copies:
		if is_instance_valid(c):
			(c as MoonCopy).vanish()
	copies.clear()
	_show_shadow(false)


func _show_shadow(on: bool) -> void:
	if shadow:
		shadow.visible = on


# --- The moon-disk's anchor, the shadow ---------------------------------------------------------

func _make_disk() -> void:
	disk_anchor = StarAnchor.new()
	disk_anchor.position = Vector3(0, DISK_ANCHOR_Y, 0)
	disk_anchor.active = false
	add_child(disk_anchor)
	shadow = MeshInstance3D.new()
	var d := CylinderMesh.new()
	d.top_radius = 2.6
	d.bottom_radius = 2.6
	d.height = 0.02
	shadow.mesh = d
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.04, 0.03, 0.1, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.material_override = m
	shadow.position = Vector3(0, 0.06, 0)
	shadow.visible = false
	shadow.top_level = false
	add_child(shadow)


func _set_disk_live(on: bool) -> void:
	if disk_anchor:
		disk_anchor.active = on and not disk_broken


# --- Phases --------------------------------------------------------------------------------------

func _check_phase() -> void:
	if phase >= MAX_PHASE or moves.committed():
		return
	if hp <= max_hp * PHASE_HP[phase]:
		phase += 1
		pressure.phase_began()
		_roar_due = true
		_move_index = 0   # each phase from its own first move, as the other Royals: Mirror Phase could be missed by where the count stood
		_apply_phase()
		phase_changed.emit(phase)


var _roar_due := false


func _apply_phase() -> void:
	for s in spans:
		if is_instance_valid(s):
			(s as MoonHazard).solid_scale = SOLID_P2
	if phase >= 3 and lowgrav.is_empty() and is_inside_tree() and get_parent():
		for rc in _rects():
			var r: Rect2 = rc
			var h := MoonHazard.low_gravity(Vector3(r.get_center().x, 0.0, r.get_center().y), r.size, LOWGRAV_HANG)
			get_parent().add_child(h)
			lowgrav.append(h)
	if is_inside_tree():
		popup_text(PHASE_NAMES[phase], Color(0.75, 0.85, 1.0))
		get_tree().call_group("camera_rig", "add_trauma", 0.5)
		Sfx.play("moon_gone", global_position, 3.0, 0.5)


## A new phase is announced in the body too (step 386: only a word came up): the moment it is free it beats its wings wide, a ring
## of moonlight rolls out and pushes you back (never off an isle: `move_shove`), and it waits CRY_TIME before its next move.
func _moon_cry() -> void:
	_roar_due = false
	_attack_timer = maxf(_attack_timer, CRY_TIME)
	animate("td_pulse", CRY_TIME)
	if not is_inside_tree():
		return
	Sfx.play("moon_tide", global_position + Vector3(0, 2, 0), 4.0, 0.6)
	WaveRing.pulse(get_parent(), global_position, 1.0, CRY_PUSH, 0.6, Color(0.8, 0.85, 1.0), 0.8)
	get_tree().call_group("camera_rig", "add_trauma", 0.4)
	for p in move_players():
		var away: Vector3 = p.global_position - global_position
		away.y = 0.0
		if away.length() < CRY_PUSH and away.length() > 0.05:
			move_shove(p, away.normalized() * 8.0)


# --- The room: the sea over the isle (step 679) -----------------------------------------------------

## One wave at a time, never over its own rings, the mirrors, a flight between isles or Hard's extra attack.
func _tick_sea(delta: float) -> void:
	if is_instance_valid(tide):
		tide.advance(delta)
		if tide._t >= MoonHazard.TIDE_WARN + tide.tide_travel():
			tide.queue_free()
			tide = null
	var held := is_instance_valid(tide) or stage in [Stage.MIRROR, Stage.FLY] or _ring2_in > 0.0 or (stage == Stage.CAST and _open_s > 0.0) or (hard != null and hard.running()) \
		or moves.running.any(func(m): return m is TideRing) or not RoomClock.has_room(self)
	if not _sea.due(delta, is_open(), Tuning.BOSS_TOPPLE_PACE if stage == Stage.TOPPLED else 1.0, held):
		return
	tides += 1
	tide = MoonHazard.tide(_sea_from(), 0.0, mode, overload)
	_sea.left = MoonHazard.TIDE_WARN + tide.tide_travel() + SpireLeviathan.mode_gap(Tuning.LU_SEA_REST[phase], mode)
	tide.phase_offset = MoonHazard.TIDE_REST * tide._dead()   # its warning begins at once
	tide.ready.connect(tide.set_physics_process.bind(false))   # driven here
	move_add_piece(tide)


## Where it rises: LU_SEA_FROM m from the moth and on its isle, a little past a right angle from you, so it crosses you both.
func _sea_from() -> Vector3:
	var me := Vector3(global_position.x, 0, global_position.z)
	var d := target.global_position - me
	var a := atan2(d.x, d.z)
	var best := me
	var least := INF
	for i in 12:
		var turn := wrapf(TAU * i / 12.0, -PI, PI)
		var at := me + Vector3(sin(a + turn), 0, cos(a + turn)) * Tuning.LU_SEA_FROM
		var cost := absf(absf(turn) - 1.4) + (0.0 if isle_at(at, 0.8) >= 0 else 10.0) + rng.randf() * 0.05
		if cost < least:
			least = cost
			best = at
	return best


## The sanctum that holds this fight (the nearest ancestor that knows its arena) tells it the isles and bridges.
func _find_arena() -> void:
	if not isles.is_empty():
		return
	var n := get_parent()
	while n != null:
		if n.has_method("lunarch_arena"):
			var a: Dictionary = n.lunarch_arena()
			set_arena(a.isles, a.spans)
			return
		n = n.get_parent()


## Takes down everything this fight put in the arena so a retry starts clean.
func clear_arena() -> void:
	moves.cancel_all()
	pressure.clear()
	_clear_copies()
	if is_instance_valid(tide):
		tide.queue_free()
	tide = null
	_sea.restart(Tuning.LU_SEA_FIRST)
	for h in lowgrav:
		if is_instance_valid(h):
			h.queue_free()
	lowgrav.clear()
	for s in spans:
		if is_instance_valid(s):
			(s as MoonHazard).solid_scale = 1.0


func _exit_tree() -> void:
	if not is_dead() and hp > 0.0:
		clear_arena()


func _on_died() -> void:
	clear_arena()
	_set_disk_live(false)
	if is_inside_tree():
		popup_text("The Lunarch falls!", Color(0.7, 0.9, 1.0))
		get_tree().call_group("camera_rig", "add_trauma", 0.6)
		Sfx.play("moon_gone", global_position + Vector3(0, 2.0, 0), 6.0, 0.4)
	super._on_died()
