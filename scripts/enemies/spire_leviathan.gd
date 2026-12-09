class_name SpireLeviathan
extends Enemy
## Boss of the Drowned Spire (GDD 09): a Water/Thunder serpent coiled around an aether
## obelisk in the middle of a square arena. Its head circles the obelisk to face you.
##   P1 (100–60%): tail sweep (cone), water jet (line), surfacing slam (circles that follow you)
##   P2 (60%):     the obelisk charges: lightning covers the arena except a few safe tiles
##   P3 (25%):     calls Stormwings, and jets fire down alternating lanes
## Every attack is telegraphed and unblockable: the answer is where you stand.

signal phase_changed(phase: int)

const HEAD_RING := 5.0        # head distance from the obelisk
const COIL_RADIUS := 2.6
const HEAD_TURN := 0.9        # radians per second
const ARENA_HALF := 15.0      # the arena is 30 × 30 around the obelisk
const TILE := 6.0             # lightning tiles: a 5 × 5 grid
const SAFE_TILES := 4
const LANES := 5
const PHASE_HP := [1.0, 0.6, 0.25]
const ATTACK_GAP := [2.6, 2.2, 1.9]   # seconds between attacks by phase
const MAX_ADDS := 2

var obelisk := Vector3.ZERO
var phase: int = 1
var adds: Array = []
## Last lightning: the safe tiles' centers (for tests and the HUD).
var safe_tiles: Array = []

var _anchored := false
var _angle := 0.0
var _attack_timer := 3.0
var _move_index := 0
var _lightning_cd := 0.0
var _summon_cd := 0.0
var _lanes_odd := false
var _coil: Node3D
var _neck: Array[Node3D] = []


func setup(p_kind: String, p_level: int, p_variant: Enums.Variant, seed_value: int = 0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL) -> void:
	super.setup(p_kind, p_level, Enums.Variant.NORMAL, seed_value, p_mode)
	hit_size = 1.6   # the head and neck reach past the capsule (tools/hitbox_audit.gd)
	if model:
		# The head model's origin is on the ground under the head.
		body_mesh.position.y = 1.4
		model.position.y = -1.4
	else:
		body_mesh.mesh = _sphere(1.3)
		body_mesh.position.y = 1.4


func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s


func _build_coil() -> void:
	_coil = Node3D.new()
	get_parent().add_child(_coil)
	_coil.global_position = obelisk
	var col := _base_color.darkened(0.15)
	for i in 14:
		var a := TAU * i / 14.0
		var seg := ModelLibrary.coil_segment(0.95 - 0.02 * i, col, element, i % 2 == 0)
		seg.position = Vector3(sin(a) * COIL_RADIUS, 0.9 + i * 0.18, cos(a) * COIL_RADIUS)
		seg.rotation.y = a + PI / 2.0
		_coil.add_child(seg)
	for i in 3:
		var n := ModelLibrary.coil_segment(0.9, col, element, true)
		_coil.add_child(n)
		_neck.append(n)


# --- Brain -----------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _anchored:
		_anchored = true
		obelisk = Vector3(global_position.x, 0.0, global_position.z)
		_build_coil()
	_retarget -= delta
	if _retarget <= 0.0 or not is_instance_valid(target) or target.is_dead():
		_retarget = 1.0
		target = _nearest_player()
	_turn_head(delta)
	if not is_instance_valid(target):
		return
	_check_phase()
	adds = adds.filter(func(a): return is_instance_valid(a) and not a.is_dead())
	_lightning_cd -= delta
	_summon_cd -= delta
	_attack_timer -= delta
	_tick_tell(delta)
	if phase == 3 and _summon_cd <= 0.0 and adds.size() < MAX_ADDS:
		_summon_stormwings()
	if _attack_timer <= 0.0:
		_next_attack()


func _turn_head(delta: float) -> void:
	if is_instance_valid(target):
		var to := target.global_position - obelisk
		var want := atan2(to.x, to.z)
		var diff := wrapf(want - _angle, -PI, PI)
		_angle += clampf(diff, -HEAD_TURN * delta, HEAD_TURN * delta)
	global_position = obelisk + Vector3(sin(_angle), 0.0, cos(_angle)) * HEAD_RING
	rotation.y = _angle + PI
	for i in _neck.size():
		var k := (i + 1) / float(_neck.size() + 1)
		var r := lerpf(COIL_RADIUS, HEAD_RING, k)
		_neck[i].position = Vector3(sin(_angle) * r, lerpf(3.0, 1.4, k), cos(_angle) * r)
		_neck[i].rotation.y = _angle


func _check_phase() -> void:
	var next := phase
	if hp <= max_hp * PHASE_HP[2]:
		next = 3
	elif hp <= max_hp * PHASE_HP[1]:
		next = maxi(phase, 2)
	if next == phase:
		return
	phase = next
	phase_changed.emit(phase)
	popup_text("Phase %d" % phase, Color(0.6, 0.9, 1.0))
	if phase == 2:
		_lightning()
	elif phase == 3:
		_summon_stormwings()
		_attack_timer = 2.0


## Picks the next attack for the current phase.
func _next_attack() -> void:
	if phase >= 2 and _lightning_cd <= 0.0:
		_lightning()
		return
	var moves: Array = ["sweep", "jet", "slam"]
	if phase == 3:
		moves = ["lanes", "sweep", "jet", "lanes", "slam"]
	var move: String = moves[_move_index % moves.size()]
	_move_index += 1
	_attack_timer = ATTACK_GAP[phase - 1]
	claim_tell(1.2)   # its own tells always go ahead; adds aiming specials at you wait
	if move == "sweep":
		# The tail comes round as the cone lands.
		animate("lev_sweep", 1.2 / EnemyMoves.CONTACT["lev_sweep"])
	else:
		animate("special")
	match move:
		"sweep": _tail_sweep()
		"jet": _water_jet()
		"slam": _surfacing_slam()
		"lanes": _lane_jets()


# --- Attacks ---------------------------------------------------------------------------

func _hit_players(pred: Callable, expected_for: Callable) -> void:
	if not is_inside_tree() or is_dead():
		return
	for pc in _players_where(pred):
		_deal(pc, expected_for.call(pc), false)


func _physical(mult: float, elem: Enums.Element) -> Callable:
	return func(pc): return DamageCalc.unblockable(stats.strength * dmg_mult * mult, pc.stats.spirit,
		pc.stats.get_res(elem))


func _tail_sweep() -> void:
	var dir := target.global_position - obelisk
	var t := AttackTelegraph.cone(get_parent(), obelisk, dir, 12.0, 100.0, 1.2)
	t.landed.connect(func(apex, r): _hit_players(
		func(p): return AttackTelegraph.point_in_cone(p.global_position, apex, dir, r, 100.0, p.telegraph_margin()),
		_physical(1.8, Enums.Element.WATER)))


func _water_jet() -> void:
	var start := global_position
	var dir := target.global_position - start
	var t := AttackTelegraph.line(get_parent(), start, dir, 30.0, 2.8, 1.0)
	t.landed.connect(func(s, l): _hit_players(
		func(p): return AttackTelegraph.point_in_line(p.global_position, s, dir, l, 2.8, p.telegraph_margin()),
		_physical(1.6, Enums.Element.WATER)))


## Three circles at your feet, half a second apart: keep moving.
func _surfacing_slam() -> void:
	for i in 3:
		get_tree().create_timer(0.55 * i, false).timeout.connect(func():
			if not is_inside_tree() or is_dead() or not is_instance_valid(target):
				return
			var t := AttackTelegraph.circle(get_parent(), target.global_position, 2.4, 1.0)
			t.landed.connect(func(c, r): _hit_players(
				func(p): return AttackTelegraph.point_in_circle(p.global_position, c, r, p.telegraph_margin()),
				_physical(1.5, Enums.Element.WATER))))


## The arena's tiles light up; only SAFE_TILES (never the obelisk's) are spared.
func _lightning() -> void:
	animate("cast")
	_lightning_cd = 14.0 if phase == 2 else 16.0
	_attack_timer = 4.5
	var tiles := tile_centers(obelisk)
	var center_tile := tiles.size() / 2
	var choices := range(tiles.size()).filter(func(i): return i != center_tile)
	safe_tiles.clear()
	for i in SAFE_TILES:
		var pick: int = choices.pop_at(rng.randi() % choices.size())
		safe_tiles.append(tiles[pick])
	var duration := 3.4
	for c in tiles:
		var safe := safe_tiles.has(c)
		AttackTelegraph.line(get_parent(), c + Vector3(0, 0, TILE * 0.5 - 0.1), Vector3.FORWARD, TILE - 0.2,
			TILE - 0.2, duration, AttackTelegraph.BUFF if safe else AttackTelegraph.DANGER)
	popup_text("The obelisk charges!", Color(0.7, 0.85, 1.0))
	var safe_now := safe_tiles.duplicate()
	get_tree().create_timer(duration, false).timeout.connect(func(): _hit_players(
		func(p): return not on_safe_tile(p.global_position, safe_now),
		_physical(4.0, Enums.Element.THUNDER)))


## Centers of the 5 × 5 lightning tiles around the obelisk (row by row).
static func tile_centers(center: Vector3) -> Array:
	var out: Array = []
	var n := int(ARENA_HALF * 2.0 / TILE)
	for row in n:
		for col in n:
			out.append(Vector3(center.x - ARENA_HALF + TILE * (col + 0.5), 0.0,
				center.z - ARENA_HALF + TILE * (row + 0.5)))
	return out


static func on_safe_tile(p: Vector3, safe: Array) -> bool:
	for c in safe:
		if absf(p.x - c.x) <= TILE * 0.5 and absf(p.z - c.z) <= TILE * 0.5:
			return true
	return false


## Jets down every other lane of the arena (alternating each time).
func _lane_jets() -> void:
	var lane_w := ARENA_HALF * 2.0 / LANES
	var first := 1 if _lanes_odd else 0
	_lanes_odd = not _lanes_odd
	for i in range(first, LANES, 2):
		var x := obelisk.x - ARENA_HALF + lane_w * (i + 0.5)
		var start := Vector3(x, 0.0, obelisk.z + ARENA_HALF)
		var t := AttackTelegraph.line(get_parent(), start, Vector3.FORWARD, ARENA_HALF * 2.0, lane_w - 0.4, 1.3)
		t.landed.connect(func(s, l): _hit_players(
			func(p): return AttackTelegraph.point_in_line(p.global_position, s, Vector3.FORWARD, l, lane_w - 0.4, p.telegraph_margin() - 0.1),
			_physical(1.7, Enums.Element.WATER)))


func _summon_stormwings() -> void:
	_summon_cd = 18.0
	popup_text("Stormwings answer!", Color(1.0, 0.95, 0.6))
	for i in MAX_ADDS - adds.size():
		var add := Enemy.new()
		add.setup("Stormwing", level, Enums.Variant.NORMAL, rng.randi() | 1, mode)
		for g in get_groups():
			if String(g).begins_with("room_"):
				add.add_to_group(g)
		get_parent().add_child(add)
		var a := rng.randf() * TAU
		add.global_position = obelisk + Vector3(sin(a), 0, cos(a)) * 10.0
		adds.append(add)
		summoned.emit(add)


func _on_died() -> void:
	for a in adds:
		if is_instance_valid(a) and not a.is_dead():
			a.receive({"damage": int(a.max_hp * 10), "crit": false, "blocked": false})
	if is_instance_valid(_coil):
		_coil.queue_free()
	super._on_died()
