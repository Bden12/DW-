class_name SpireLeviathan
extends Enemy
## Boss of the Drowned Spire (GDD 18): a drowned storm-serpent living in four flooded wells
## round a storm pylon. Its fight is a loop, not a timer:
##   submerged (out of reach; foam boils at the well it will use) → breach (a circle round that
##   well) → surfaced (the head hangs over the rim and throws a short string of moves) → lunge
##   (a held rear, a line toward you, the head crashes onto the floor) → STRANDED (the opening:
##   ×1.5 damage, the break gauge fills twice as fast, the crown is in reach) → back to its well.
## Break gauge: damage fills it; full, the Leviathan is TOPPLED for 5 s (×1.5 damage, no attacks).
## Crown: dark in the Tide (nothing hurts it), lit by the Storm's roar (step 604), then damaged only while it is stranded or toppled; broken, the storm grid leaves twice the
## safe tiles, chain lightning stops, and the kill pays a Prime Heart (the first kill always does, step 727) and an extra roll.
## Phases: Tide (100–65%), Storm (65–30%: crown lights, chain lightning, the grid every 18 s),
## Drowning (below 30%: the water rises along the walls, shorter dives, a double lunge).
## Every attack is telegraphed in red; the answer is where you stand (the snap can be blocked).

signal phase_changed(phase: int)
signal toppled_now
signal crown_shattered
## A telegraphed blow landed and missed the player it was aimed at, who stood inside it when the tell
## began: the balance run counts it for a player who doesn't dodge (GDD 09 Balance model), since the
## bot only slips these by walking on.
signal aimed_miss(player: Node, hit: Dictionary)

enum Stage { SUBMERGED, BREACH, SURFACED, REAR, LUNGE, STRANDED, RETREAT, TOPPLED, ROAR }

const ARENA_HALF := 15.0       # the arena is 30 × 30 round the pylon
const TILE := 6.0              # storm tiles: a 5 × 5 grid
const WELL_OFFSET := 6.0       # the four wells sit on the tile centres at (±6, ±6)
const WELL_RADIUS := 2.4
const HEAD_OUT := 3.2          # surfaced, the head hangs this far out from its well's centre
const HEAD_TURN := 1.2         # radians per second round the well
const LIFT_UP := 1.7           # how high the head rides over its ground point when surfaced
const LIFT_DOWN := -5.0        # under the water
const PHASE_HP := [1.0, 0.65, 0.3]
const PHASE_NAMES := ["", "Tide", "Storm", "Drowning"]
const ATTACK_GAP := [1.7, 1.5, 1.25]   # step 47: was 2.2 / 1.9 / 1.6; step 51: quicker still
const DIVE_TIME := [2.0, 1.7, 1.3]
const STRING_LEN := [2, 3, 3]
const BREACH_TELL := 0.85
const BREACH_RADIUS := 4.6     # step 51: was 3.3 (the zones were too easy to step out of)
const REAR_TELL := 1.15
const LUNGE_TIME := 0.35
const LUNGE_MAX := 14.0
const LUNGE_WIDTH := 4.4
const STRAND_TIME := [3.0, 3.0, 4.0]
const RETREAT_TIME := 0.9
const TOPPLE_TIME := 5.0
const ROAR_TIME := 1.6
const ROAR_PUSH := 6.0
const OPEN_MULT := 1.5         # damage taken while stranded or toppled
const BREAK_SHARE := 0.10      # of max HP fills the break gauge the first time...
const BREAK_GROWTH := 1.25     # ...and this much more each time after
const CROWN_SHARE := 0.12
const CROWN_DARK := Color(0.09, 0.13, 0.17)   # its crystals until the Storm lights them
## Step 604: held at a phase's end while toppled, it gets up this soon (a held boss takes nothing, so the rest would be dead air).
const HELD_RISE := 0.8
## Step 604: a move's warnings (they never shorten), and the quiet after its first blow before the next move may start.
const SNAP_TELL := 0.7
const SWEEP_TELL := 1.3        # was 1.1: from its mouth you couldn't walk out
const VOLLEY_TELL := 1.0
const VOLLEY_STEP := 0.28
const BOLT_TELL := 0.95
const BOLT_STEP := 0.4
const CHASE_TELL := 0.85
const CHASE_STEP := 0.26
const CROSS_TELL := 1.4
const CROSS_STEP := 0.35
const BLOW_SETTLE := 0.15
## The storm comes sooner and warns for less as the fight goes on (step 211): both ease from the
## first value at the Storm threshold to the second at 0 HP (storm_progress).
const STORM_CD := [16.0, 8.0]
const STORM_WARN := [3.2, 2.3]
## Each player always has a spared tile whose centre is this close (step 211: the warning shrinks,
## so the roll must stay winnable from anywhere).
const STORM_REACH := 9.0
const SAFE_TILES := 4
const SAFE_TILES_BROKEN := 8
const MIRE_LIFE := 9.0
const MAX_MIRES := 4
const FLOOD_DEPTH := 3.0
## P1: Very Hard combines more of the arena (GDD 18): two more mire patches at once (the quicker gaps: Tuning.BOSS_GAP).
const VERY_HARD_MIRES := 6
## Nightmare: eight patches.
const NIGHTMARE_MIRES := 8
## Step 51: a Spout Pup rises from an empty well each time the boss loses another 20% of its health.
const PUP_STEP := 0.2
const PUP_MAX := 4
## A pup's rest between volleys x this, by mode (step 604: its warnings shortened instead before, and warnings never do).
const PUP_REST := [1.0, 0.92, 0.86, 0.8]
const SNAP_RADIUS := 6.5
const SNAP_ANGLE := 90.0
const SWEEP_RADIUS := 11.5
const SWEEP_ANGLE := 150.0
const VOLLEY_RADIUS := 2.8
const BOLT_RADIUS := 2.6
const CHASE_VENTS := 7
const CHASE_RADIUS := 2.4
## Step 51: wall pipes blast a beam across the arena at set intervals (a line telegraph first).
const PIPE_FIRST := 7.0
const PIPE_CD := [9.0, 7.5, 6.0]
const PIPE_TELL := [1.7, 1.5, 1.35]
const PIPE_WIDTH := 3.4
const PIPE_SHOVE := 11.0
const PIPE_HURT := 0.5         # step 211: the beam hurts while it shows, not only on its first frame
## Each blow's damage on STR (GDD 09 Balance pass, step 47: the regular blows ×1.3; step 211: about
## ×1.25 again, the tide cross ×1.15 since both arms can land, the pipe beam ×1.55 and the tornado
## ×1.65; the storm is the arena check and stays, it comes faster instead).
## tools/boss_hits.gd prints them as a share of the player's max HP.
const BLOWS := {"snap": 2.65, "breach": 1.95, "volley": 2.2, "bolt": 2.4, "sweep": 2.95, "lunge": 3.55,
	"storm": 4.0, "chase": 2.1, "cross": 2.65, "pipe": 2.8, "tornado": 1.15}

## A Distorted run's boss twist (GDD 22, B13b): &"phase2" starts it in the Storm phase (the crown lit,
## the pylon awake); &"borrow" lets it use the Drowning's tide cross from the first phase. Set by
## `Distortion.empower` before its first frame.
var twist: StringName = &""

## The pylon (the arena's centre).
var obelisk := Vector3.ZERO
var phase: int = 1
var stage: Stage = Stage.SURFACED   # until its first frame sends it under
## Break gauge (0..break_max) and how many times it has toppled.
var break_gauge := 0.0
var break_max := 1.0
var topples := 0
var crown_hp := 1.0
var crown_max := 1.0
var crown_broken := false
var crown_lit := false
## The rising water (Drowning).
var flooded := false
## Last storm: the safe tiles' centres (for tests and the HUD).
var safe_tiles: Array = []
## Tests and tools: the brain stands still (no dives, no attacks) while true.
var hold := false
## Which well it's in (0..3) and where the head rests on the ground.
var well := 0

var _anchored := false
var _stage_t := 0.0
var _attack_timer := 2.0
var _lightning_cd := 0.0
var _string_left := 0
var _lunges_left := 0
var _lunge_from := Vector3.ZERO
var _lunge_to := Vector3.ZERO
var _lunge_dir := Vector3.FORWARD
var _last_bait: Node = null
var _angle := 0.0
var _lift := LIFT_DOWN
var _lift_goal := LIFT_DOWN
var _move_index := 0
var _mires: Array = []
var _flood: Array = []
var _layer_saved := 1
var _in_group := true
var _roar_pending := false
var _body: SerpentBody
var pups: Array = []          # the living Spout Pups (one per well they hold)
var _pups_spawned := 0
var _pipe_t := PIPE_FIRST
var _tornado_due := false
## Live pipe beams: {s, dir, l, t, hit} (PIPE_HURT).
var _beams: Array = []
var tornado: WaterTornado
## Step 604: the later bosses' hold and topple rule (no guards, no circles). A phase owes RP_PHASE_MOVES moves and one of them is
## the lunge (`_count_move`), so no build burns past it.
var pressure := RoyalPressure.new(self, [], Enums.Element.WATER)
var _lunged := false          # it has lunged in this phase
var _blow_t := 0.0            # until the running move's first blow lands (then the move counts)
var _tail_t := 0.0            # until the last piece of it lands


func setup(p_kind: String, p_level: int, _p_variant: Enums.Variant, seed_value: int = 0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, _p_affinity: int = 0) -> void:
	super.setup(p_kind, p_level, Enums.Variant.NORMAL, seed_value, p_mode)
	stats.hp *= Tuning.LEVIATHAN_HP_MULT * Difficulty.early_boss_mult(p_kind, p_mode)
	stats.defense *= Tuning.LEVIATHAN_DEF_MULT
	set_stats(stats)
	dmg_mult *= Tuning.LEVIATHAN_MODE_DMG[int(p_mode)]
	hit_size = 1.6   # the head reaches past the capsule (tools/hitbox_audit.gd)
	if model:
		# The head model's origin is on the ground under the head.
		body_mesh.position.y = 1.4
		model.position.y = -1.4
	else:
		var s := SphereMesh.new()
		s.radius = 1.3
		s.height = 2.6
		body_mesh.mesh = s
		body_mesh.position.y = 1.4
	break_max = max_hp * BREAK_SHARE
	crown_max = max_hp * CROWN_SHARE
	crown_hp = crown_max
	_dim_crown(true)


## Centres of the four wells round the pylon (NE, NW, SW, SE).
static func well_centers(center: Vector3) -> Array:
	var o := WELL_OFFSET
	return [center + Vector3(o, 0, -o), center + Vector3(-o, 0, -o),
		center + Vector3(-o, 0, o), center + Vector3(o, 0, o)]


## The eight wall pipes (two on each wall): {pos on the wall, dir across the arena}. Their lanes
## run beside the wells, between the pylon and a well, or along the walls.
static func pipe_points(center: Vector3) -> Array:
	var h := ARENA_HALF
	var out: Array = []
	for spec in [[-10.0, 1], [-2.4, -1], [2.4, 1], [10.0, -1]]:
		var s: float = spec[1]
		out.append({"pos": center + Vector3(spec[0], 0, -h * s), "dir": Vector3(0, 0, s)})   # N/S walls
		out.append({"pos": center + Vector3(-h * s, 0, spec[0]), "dir": Vector3(s, 0, 0)})   # E/W walls
	return out


## Centres of the 5 × 5 storm tiles round the pylon (row by row).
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


## How far the fight is past the Storm threshold: 0 at PHASE_HP[1] of HP (or above), 1 at 0 HP.
static func storm_progress(hp_frac: float) -> float:
	return clampf(1.0 - hp_frac / PHASE_HP[1], 0.0, 1.0)


## `count` spared tiles from `choices`: first one within STORM_REACH of each player (the nearest
## if none is), then the rest at random.
static func pick_safe_tiles(choices: Array, count: int, players: Array, r: RandomNumberGenerator) -> Array:
	var left := choices.duplicate()
	var out: Array = []
	for p in players:
		if out.size() >= count or left.is_empty():
			break
		if out.any(func(c): return _flat_dist(c, p) <= STORM_REACH):
			continue
		var near := left.filter(func(c): return _flat_dist(c, p) <= STORM_REACH)
		var pick = near[r.randi() % near.size()] if not near.is_empty() else null
		if pick == null:
			pick = left[0]
			for c in left:
				if _flat_dist(c, p) < _flat_dist(pick, p):
					pick = c
		out.append(pick)
		left.erase(pick)
	while out.size() < count and not left.is_empty():
		out.append(left.pop_at(r.randi() % left.size()))
	return out


static func _flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Tiles the storm may spare: not the pylon's, not a well's.
static func spare_candidates(center: Vector3) -> Array:
	var wells := well_centers(center)
	return tile_centers(center).filter(func(t):
		if t.distance_to(center) < 1.0:
			return false
		for w in wells:
			if t.distance_to(w) < 1.0:
				return false
		return true)


func is_open() -> bool:
	return stage == Stage.STRANDED or stage == Stage.TOPPLED


func has_break_gauge() -> bool:
	return true


func break_fill() -> float:
	return 1.0 if stage == Stage.TOPPLED else clampf(break_gauge / maxf(break_max, 0.001), 0.0, 1.0)


func bar_phase_text() -> String:
	return phase_name()


func bar_state_text() -> String:
	var state := ""
	match stage:
		Stage.STRANDED: state = "STRANDED  ·  STRIKE NOW"
		Stage.TOPPLED: state = "TOPPLED  ·  STRIKE NOW"
		Stage.SUBMERGED, Stage.BREACH: state = "SUBMERGED"
	if crown_broken:
		state += ("   ·   " if state != "" else "") + "CROWN BROKEN"
	return state


func is_submerged() -> bool:
	return stage == Stage.SUBMERGED or stage == Stage.BREACH


func phase_name() -> String:
	return PHASE_NAMES[phase]


## Where its drops land: the floor in front of its well, never the water.
func drop_point() -> Vector3:
	var w: Vector3 = well_centers(obelisk)[well]
	var g := Vector3(global_position.x, 0, global_position.z)
	var out := g - w
	if out.length() < WELL_RADIUS + 1.2:
		out = (obelisk - w) if out.length() < 0.1 else out
		g = w + out.normalized() * (WELL_RADIUS + 1.6)
	return g


# --- Damage: the openings, the break gauge and the crown --------------------------------

func hit_radius() -> float:
	return -1000.0 if is_submerged() else super()


func hp_floor() -> float:
	return pressure.hp_floor()


func modify_incoming(damage: float, result: Dictionary) -> float:
	var d := super.modify_incoming(damage, result)
	return d * OPEN_MULT if is_open() and not result.get("dot", false) else d


func receive(result: Dictionary, from: Node = null) -> void:
	if is_dead() or is_submerged() or pressure.blocks(result):
		return
	var before := hp
	super.receive(result, from)
	var taken := before - hp
	if taken <= 0.0 or is_dead():
		return
	if is_open() and crown_lit and not crown_broken:
		crown_hp -= taken
		if crown_hp <= 0.0:
			_break_crown()
	if stage != Stage.TOPPLED and stage != Stage.ROAR and pressure.gauge_open():
		break_gauge += taken * (2.0 if stage == Stage.STRANDED else 1.0)
		if break_gauge >= break_max:
			_topple()


## A parry or a stun weapon doesn't daze a boss; it only shakes the break gauge.
func stun(_seconds: float, _say: String = "Stunned!") -> void:
	if is_dead() or is_submerged() or stage == Stage.TOPPLED or not pressure.gauge_open():
		return
	break_gauge += break_max * 0.15
	if break_gauge >= break_max:
		_topple()


func _topple() -> void:
	topples += 1
	break_gauge = 0.0
	break_max *= BREAK_GROWTH
	_lunges_left = 0
	_blow_t = 0.0   # the move it was in doesn't count
	pressure.toppled()
	# It collapses where it is: on the rim if it was up at its well.
	if stage in [Stage.SURFACED, Stage.REAR, Stage.ROAR]:
		_set_ground(_rim_point(_angle))
	_tornado_due = topples == 1 or Tuning.LEVIATHAN_TORNADO_EVERY_TOPPLE[int(mode)]
	_enter(Stage.TOPPLED, TOPPLE_TIME)
	_lift_goal = 0.0
	animate("lev_topple", TOPPLE_TIME)
	popup_text("Toppled!", Color(0.55, 0.75, 1.0))
	get_tree().call_group("camera_rig", "add_trauma", 0.45)
	Sfx.play("lev_crash", global_position, 2.0)
	toppled_now.emit()


## The crystals sit dark until the Storm (`dark`), then burn with their own light.
func _dim_crown(dark: bool) -> void:
	if model == null:
		return
	var mat: StandardMaterial3D = null
	if dark:
		mat = StandardMaterial3D.new()
		mat.albedo_color = CROWN_DARK
		mat.roughness = 0.35
	for n in model.find_children("*crown*", "", true, false):
		if n is MeshInstance3D:
			(n as MeshInstance3D).material_override = mat
		for m in n.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).material_override = mat


func _light_crown() -> void:
	if crown_lit:
		return
	crown_lit = true
	_dim_crown(false)
	if not crown_broken:
		popup_text("The crown lights!", Color(0.55, 0.9, 1.0))


func _break_crown() -> void:
	crown_broken = true
	crown_hp = 0.0
	if model:
		for n in model.find_children("*crown*", "", true, false):
			(n as Node3D).visible = false
	var top := global_position + Vector3(0, 2.4 + _lift, 0)
	for i in 4:
		ImpactFx.burst(get_parent(), top, Vector3(sin(i * 1.6), 0, cos(i * 1.6)), Color(0.55, 0.9, 1.0), 9)
	Sfx.play("crystal_shatter", top, 3.0)
	get_tree().call_group("camera_rig", "add_trauma", 0.35)
	popup_text("The crown shatters!", Color(0.55, 0.9, 1.0))
	crown_shattered.emit()


# --- The brain ------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _anchored:
		_anchored = true
		obelisk = Vector3(global_position.x, 0.0, global_position.z)
		well = 2   # the near-left well: you see it rise as you come in
		_set_ground(_rim_point(_well_angle_to(obelisk + Vector3(0, 0, ARENA_HALF))))
		_go_under()
		_enter(Stage.SUBMERGED, 2.2)
		_build_body()
		if twist == &"phase2":
			phase = 2
			_lightning_cd = 3.0
			_light_crown()
			phase_changed.emit(phase)   # the room's message and stinger: the arena is already changed
	if is_dead():
		if _dying:
			_tick_death(delta)
		return
	_lift = move_toward(_lift, _lift_goal, delta * (14.0 if _lift_goal < _lift else 9.0))
	body_mesh.position.y = 1.4 + _lift
	_tick_mires(delta)
	if hold:
		return
	_retarget -= delta
	if _retarget <= 0.0 or not is_instance_valid(target) or target.is_dead():
		_retarget = 1.0
		target = _nearest_player()
	if not is_instance_valid(target):
		return
	_check_phase()
	_check_pups()
	_tick_pipes(delta)
	_lightning_cd -= delta
	_stage_t -= delta
	pressure.tick(delta, true)
	_tail_t -= delta
	if _blow_t > 0.0:
		_blow_t -= delta
		if _blow_t <= 0.0:
			_count_move(false)
	match stage:
		Stage.SUBMERGED:
			if _stage_t <= BREACH_TELL and _stage_t + delta > BREACH_TELL:
				_breach_tell()
			if _stage_t <= 0.0:
				_come_out()
		Stage.SURFACED:
			_turn_head(delta)
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				_next_move()
		Stage.REAR:
			_aim_rear(delta)
			if _stage_t <= 0.0:
				_lunge()
		Stage.LUNGE:
			var k := clampf(1.0 - _stage_t / LUNGE_TIME, 0.0, 1.0)
			_set_ground(_lunge_from.lerp(_lunge_to, ease(k, 0.6)))
			if _stage_t <= 0.0:
				_crash()
		Stage.STRANDED, Stage.TOPPLED:
			if stage == Stage.TOPPLED and pressure.holding():
				_stage_t = minf(_stage_t, HELD_RISE)
			if _stage_t <= 0.0:
				if _lunges_left > 0:
					_rear(true)
				else:
					_retreat()
		Stage.RETREAT:
			var k := clampf(1.0 - _stage_t / RETREAT_TIME, 0.0, 1.0)
			_set_ground(_lunge_to.lerp(_rim_point(_angle), k * k))
			if _stage_t <= 0.0:
				_go_down()
		Stage.ROAR:
			if _stage_t <= 0.0:
				_enter(Stage.SURFACED, 0.0)
				_attack_timer = 0.6


func _enter(s: Stage, t: float) -> void:
	stage = s
	_stage_t = t


func _set_ground(p: Vector3) -> void:
	global_position = Vector3(p.x, 0.0, p.z)


## The point over the rim of the current well at `angle` (0 = +Z).
func _rim_point(angle: float) -> Vector3:
	var w: Vector3 = well_centers(obelisk)[well]
	return w + Vector3(sin(angle), 0, cos(angle)) * HEAD_OUT


func _well_angle_to(p: Vector3) -> float:
	var w: Vector3 = well_centers(obelisk)[well]
	var to := p - w
	return atan2(to.x, to.z)


func _face_point(p: Vector3) -> void:
	var to := p - global_position
	to.y = 0.0
	if to.length() > 0.05:
		rotation.y = atan2(-to.x, -to.z)


func _turn_head(delta: float) -> void:
	var want := _well_angle_to(target.global_position)
	var diff := wrapf(want - _angle, -PI, PI)
	_angle += clampf(diff, -HEAD_TURN * delta, HEAD_TURN * delta)
	_set_ground(_rim_point(_angle))
	_face_point(target.global_position)


## The mode's multiplier on every boss's gap, and on the dive and pipe cooldowns here (1.0 on Normal).
static func gap_mult(m: Enums.Mode) -> float:
	return Tuning.BOSS_GAP[m]


## A boss's quiet before its next move on mode `m`: never pushed under BOSS_GAP_MIN by the mode.
static func mode_gap(base: float, m: Enums.Mode) -> float:
	return maxf(base * gap_mult(m), minf(base, Tuning.BOSS_GAP_MIN))


static func max_mires(m: Enums.Mode) -> int:
	if m == Enums.Mode.NIGHTMARE:
		return NIGHTMARE_MIRES
	return VERY_HARD_MIRES if m == Enums.Mode.VERY_HARD else MAX_MIRES


func _gap() -> float:
	return mode_gap(ATTACK_GAP[phase - 1] * pressure.gap_share(), mode)


# --- Under the water and back up ----------------------------------------------------------

func _go_under() -> void:
	_lift_goal = LIFT_DOWN
	if _in_group:
		_in_group = false
		remove_from_group("enemies")
		_layer_saved = collision_layer
		collision_layer = 0
	if model:
		model.visible = false


func _come_up() -> void:
	if not _in_group:
		_in_group = true
		add_to_group("enemies")
		collision_layer = _layer_saved
	if model:
		model.visible = true


func _go_down() -> void:
	animate("lev_dive", 0.6)
	_lift_goal = LIFT_DOWN
	Sfx.play("lev_breach", global_position, -2.0, 0.85)
	_splash(well_centers(obelisk)[well], 1.0)
	# Pick the next well: never the same one, the one nearest you most of the time.
	var wells := well_centers(obelisk)
	var order := range(4)
	order.erase(well)
	var free := order.filter(func(w): return _well_free(w))
	if not free.is_empty():
		order = free
	order.sort_custom(func(a, b): return wells[a].distance_to(target.global_position) < wells[b].distance_to(target.global_position))
	well = order[0] if (rng.randf() < 0.65 or order.size() < 2) else order[1 + rng.randi() % (order.size() - 1)]
	get_tree().create_timer(0.5, false).timeout.connect(func():
		if is_inside_tree() and not is_dead() and stage == Stage.SUBMERGED:
			_go_under())
	# Held, it wastes no time: the shortest dive, and (`_next_move`) no storm or extra attack before the lunge that ends the hold.
	_enter(Stage.SUBMERGED, DIVE_TIME[2 if pressure.holding() else phase - 1] * gap_mult(mode))
	if is_instance_valid(_body):
		_body.foam_at(wells[well], true)


## The tell for where: a red ring round the well it will burst from.
func _breach_tell() -> void:
	var w: Vector3 = well_centers(obelisk)[well]
	if is_instance_valid(_body):
		_body.foam_at(w, true)
	Sfx.play("burrow_rumble", w, -4.0, 0.7)
	var t := AttackTelegraph.circle(get_parent(), w, BREACH_RADIUS, BREACH_TELL)
	var aim = _aim()
	t.landed.connect(func(c, r): _hit_players(
		func(q, m): return AttackTelegraph.point_in_circle(q, c, r, m),
		_physical(BLOWS.breach, Enums.Element.WATER), aim))


func _come_out() -> void:
	_angle = _well_angle_to(target.global_position)
	_set_ground(_rim_point(_angle))
	snap_visual()   # comes out of another well: a jump
	_face_point(target.global_position)
	_come_up()
	_lift_goal = LIFT_UP
	_lift = LIFT_DOWN * 0.5
	animate("lev_rise", 0.9)
	Sfx.play("lev_breach", global_position, 2.0)
	_splash(well_centers(obelisk)[well], 1.6)
	get_tree().call_group("camera_rig", "add_trauma", 0.25)
	if is_instance_valid(_body):
		_body.foam_at(well_centers(obelisk)[well], false)
	_enter(Stage.SURFACED, 0.0)
	_attack_timer = 0.9
	_string_left = STRING_LEN[phase - 1]
	if _roar_pending:
		_roar_pending = false
		_roar()


## When a move's first and last blows land, from its start (step 604: the next move waits for the first, the extra one for the last).
static func blow_times(move: String, p_phase: int) -> Vector2:
	match move:
		"snap": return Vector2(SNAP_TELL, SNAP_TELL)
		"sweep": return Vector2(SWEEP_TELL, SWEEP_TELL)
		"volley": return Vector2(VOLLEY_TELL, VOLLEY_TELL + (VOLLEY_STEP * 2.0 if p_phase >= 2 else 0.0))
		"bolts": return Vector2(BOLT_TELL, BOLT_TELL + BOLT_STEP * (3 if p_phase >= 3 else 2))
		"chase": return Vector2(CHASE_TELL, CHASE_TELL + CHASE_STEP * (CHASE_VENTS - 1))
		"cross": return Vector2(CROSS_TELL, CROSS_TELL + CROSS_STEP)
	return Vector2.ZERO


## A move has begun: nothing else starts until its first blow has landed, however short the mode's gap.
func _begin_blow(times: Vector2) -> void:
	_blow_t = times.x
	_tail_t = times.y
	_attack_timer = maxf(_attack_timer, times.x + BLOW_SETTLE)


## A finished move, for the hold and the topple rule. The last one a phase owes is the lunge: other moves can't pay for it.
func _count_move(lunge: bool) -> void:
	if lunge:
		_lunged = true
	elif _lunge_owed():
		pressure.since_topple += 1
		return
	pressure.move_done()


func _lunge_owed() -> bool:
	return not _lunged and pressure.phase_moves >= pressure.hold_moves - 1


func _next_move() -> void:
	# Held at the phase's end with only the lunge to pay: it cuts its string short.
	if _string_left <= 0 or (pressure.holding() and _lunge_owed()):
		_lunges_left = 2 if phase == 3 else 1
		_rear(false)
		return
	var held := pressure.holding()
	if not held and hard_move_due() and _tail_t > 0.0:   # the extra attack never starts on top of another move
		_attack_timer = _tail_t + BLOW_SETTLE
		return
	var extra := 0.0 if held else hard_move_time()
	if extra > 0.0:
		_attack_timer = extra + _gap()
		return
	_string_left -= 1
	_attack_timer = _gap()
	if phase >= 2 and _lightning_cd <= 0.0 and not held:
		_lightning()
		return
	var head_dist := Vector3(target.global_position - global_position).length()
	var moves: Array = []
	if head_dist < 6.0:
		moves = ["snap", "sweep"]
	elif head_dist < 10.0:
		moves = ["sweep", "volley"]
	else:
		moves = ["volley"]
	if phase >= 2 and not crown_broken:
		moves.append("bolts")
	if phase >= 2:
		moves.append("chase")
	if phase >= 3 or (twist == &"borrow" and phase < 3):
		moves.append("cross")
	var move: String = moves[_move_index % moves.size()]
	_move_index += 1
	_begin_blow(blow_times(move, phase))
	match move:
		"snap": _snap()
		"sweep": _tide_sweep()
		"volley": _brine_volley()
		"bolts": _chain_lightning()
		"chase": _geyser_chase()
		"cross": _tide_cross()


## A mode's extra share is the Leviathan's own, not its pups' (step 621).
func summon_dmg() -> float:
	return super() / Tuning.LEVIATHAN_MODE_DMG[int(mode)]


func _check_phase() -> void:
	var next := phase
	if hp <= max_hp * PHASE_HP[2]:
		next = 3
	elif hp <= max_hp * PHASE_HP[1]:
		next = maxi(phase, 2)
	if next == phase:
		return
	phase = next
	_lunged = false
	_blow_t = 0.0
	pressure.phase_began()
	phase_changed.emit(phase)
	popup_text(PHASE_NAMES[phase], Color(0.6, 0.9, 1.0))
	if phase == 3:
		_rise_water()
	if stage == Stage.SURFACED:
		_roar()
	else:
		_roar_pending = true   # it roars when it next comes up
	if phase == 2:
		_lightning_cd = 3.0


## Whether no pup holds well `w`.
func _well_free(w: int) -> bool:
	pups = pups.filter(func(p): return is_instance_valid(p) and not p.is_dead())
	for p in pups:
		if p.well_index == w:
			return false
	return true


## Every 20% of its health gone, a Spout Pup rises from a well the boss is not using.
func _check_pups() -> void:
	while _pups_spawned < PUP_MAX and hp <= max_hp * (1.0 - PUP_STEP * (_pups_spawned + 1)):
		var open: Array = []
		for w in 4:
			if w != well and _well_free(w):
				open.append(w)
		if open.is_empty():
			return   # every well is taken: the next pup comes when one is freed
		var w: int = open[rng.randi() % open.size()]
		var pup := SliceContent.make_enemy("Spout Pup") as SpoutPup
		pup.overload = overload
		pup.setup("Spout Pup", level, Enums.Variant.NORMAL, rng.randi() | 1, mode)
		pup.dmg_mult *= summon_dmg()
		pup.rest_mult = PUP_REST[mode]
		get_parent().add_child(pup)
		pup.rise_at(well_centers(obelisk)[w], w)
		pups.append(pup)
		_pups_spawned += 1
		popup_text("A spout rises!", Color(0.6, 0.9, 1.0))
		Sfx.play("lev_breach", pup.global_position, 0.0, 1.3)
		_splash(pup.global_position, 1.0)
		summoned.emit(pup)


## Every PIPE_CD a pipe (two in the Drowning, one from each axis) charges and fires.
func _tick_pipes(delta: float) -> void:
	_tick_beams(delta)
	_pipe_t -= delta
	if _pipe_t > 0.0:
		return
	_pipe_t = PIPE_CD[phase - 1] * gap_mult(mode)
	var pts := pipe_points(obelisk)
	var picks: Array = []
	var first := rng.randi() % pts.size()
	picks.append(first)
	if phase >= 3:
		# The second one is on the other axis, so the lanes cross.
		var other: Array = []
		for i in pts.size():
			if absf(pts[i].dir.x) != absf(pts[first].dir.x):
				other.append(i)
		picks.append(other[rng.randi() % other.size()])
	for i in picks:
		_pipe_beam(i, pts[i])


func _pipe_beam(i: int, pp: Dictionary) -> void:
	var tell: float = PIPE_TELL[phase - 1]
	var dir: Vector3 = pp.dir
	var start: Vector3 = pp.pos + dir * 0.6
	var length := ARENA_HALF * 2.0 - 0.6
	get_tree().call_group("crown_chamber", "pipe_charge", i, tell)
	Sfx.play("pipe_charge", start + dir * 2.0, 2.0)
	var aim_at = _aim()
	var t := AttackTelegraph.line(get_parent(), start, dir, length, PIPE_WIDTH, tell)
	t.landed.connect(func(s, l):
		if not is_inside_tree() or is_dead():
			return
		Sfx.play("pipe_beam", s + dir * 2.0, 4.0)
		Sfx.play("pipe_beam", s + dir * l * 0.8, 0.0, 1.1)   # and the far end, where it lands
		get_tree().call_group("camera_rig", "add_trauma", 0.3)
		_beam_fx(s, dir, l)
		var beam := {"s": s, "dir": dir, "l": l, "t": PIPE_HURT, "hit": {}}
		_beams.append(beam)
		_beam_hits(beam)
		if aim_at != null and not beam.hit.has(target) and AttackTelegraph.point_in_line(aim_at, s, dir, l, PIPE_WIDTH, 0.0):
			_report_miss(_physical(BLOWS.pipe, Enums.Element.WATER).call(target), true, false))


## Hits whoever is in a live beam and wasn't hit by it yet (once per beam).
func _beam_hits(beam: Dictionary) -> void:
	var s: Vector3 = beam.s
	var dir: Vector3 = beam.dir
	var l: float = beam.l
	var inside := func(q):
		return not beam.hit.has(q) and AttackTelegraph.point_in_line(q.global_position, s, dir, l,
			PIPE_WIDTH, q.telegraph_margin())
	for pc in _players_where(inside):
		beam.hit[pc] = true
		_deal(pc, _physical(BLOWS.pipe, Enums.Element.WATER).call(pc), false)
		if pc.has_method("shove"):
			pc.shove(dir * PIPE_SHOVE)


func _tick_beams(delta: float) -> void:
	for beam in _beams.duplicate():
		beam.t -= delta
		if beam.t <= 0.0:
			_beams.erase(beam)
		else:
			_beam_hits(beam)


## The beam: a rounded column of streaking water with spray along it (WaterBeam).
func _beam_fx(s: Vector3, dir: Vector3, l: float) -> void:
	WaterBeam.spawn(get_parent(), s, dir, l, PIPE_WIDTH, 0.6)


## After the first topple (from Very Hard up, every one) it calls a water tornado that hunts the nearest player for 20 s. Never two at once.
func _summon_tornado() -> void:
	if is_instance_valid(tornado):
		return
	tornado = WaterTornado.new()
	tornado.arena_center = obelisk
	tornado.arena_half = ARENA_HALF
	tornado.hit = func(players: Array):
		for pc in players:
			_deal(pc, _physical(BLOWS.tornado, Enums.Element.WATER).call(pc), false)
	get_parent().add_child(tornado)
	tornado.global_position = Vector3(global_position.x, 0.0, global_position.z)
	popup_text("A water tornado!", Color(0.6, 0.9, 1.0))
	Sfx.play("lev_roar", global_position, 2.0, 1.2)
	get_tree().call_group("camera_rig", "add_trauma", 0.4)


func _roar() -> void:
	_enter(Stage.ROAR, ROAR_TIME)
	animate("lev_roar", ROAR_TIME)
	if phase >= 2:
		_light_crown()
	Sfx.play("lev_roar", global_position, 4.0)
	get_tree().call_group("camera_rig", "add_trauma", 0.5)
	# The shout throws anyone close back (no damage).
	for p in _players_where(func(p): return p.global_position.distance_to(global_position) < ROAR_PUSH):
		var away: Vector3 = p.global_position - global_position
		away.y = 0.0
		if p.has_method("shove"):
			p.shove(away.normalized() * 9.0)


# --- Moves ----------------------------------------------------------------------------------

## pred(position, margin) says whether a point is inside the blow. aim: where the target stood when
## the tell began (see aimed_miss); null for none.
func _hit_players(pred: Callable, expected_for: Callable, aim = null) -> void:
	if not is_inside_tree() or is_dead():
		return
	var hit := _players_where(func(p): return pred.call(p.global_position, p.telegraph_margin()))
	for pc in hit:
		_deal(pc, expected_for.call(pc), false)
	if aim != null and not hit.has(target) and pred.call(aim, 0.0):
		_report_miss(expected_for.call(target), true, false)


## The target's position now, if it is a living player (for aimed_miss).
func _aim():
	if is_instance_valid(target) and target.is_in_group("players") and not target.is_dead():
		return target.global_position
	return null


func _report_miss(expected: float, telegraphed: bool, guardable: bool) -> void:
	if aimed_miss.get_connections().is_empty() or not is_instance_valid(target):
		return
	aimed_miss.emit(target, {"damage": expected,
		"telegraphed": telegraphed, "guardable": guardable, "blocked": false})


func _physical(mult: float, elem: Enums.Element) -> Callable:
	return func(pc): return DamageCalc.unblockable(stats.strength * dmg_mult * mult, pc.stats.spirit,
		pc.stats.get_res(elem))


## A quick bite at whoever is close: a short cone, and the one blow a shield can take.
func _snap() -> void:
	animate("lev_snap", SNAP_TELL / EnemyMoves.CONTACT["lev_snap"])
	var dir := target.global_position - global_position
	var apex := global_position
	var t := AttackTelegraph.cone(get_parent(), apex, dir, SNAP_RADIUS, SNAP_ANGLE, SNAP_TELL)
	var aim = _aim()
	t.landed.connect(func(a, r):
		if not is_inside_tree() or is_dead():
			return
		Sfx.play("jaw_snap", a, -2.0)
		var bite := func(pc): return DamageCalc.physical(0.0, stats.strength * dmg_mult * BLOWS.snap, 0.0, 1.0,
			pc.stats.defense, pc.stats.get_res(Enums.Element.WATER))
		var hit := _players_where(func(p): return AttackTelegraph.point_in_cone(p.global_position, a, dir, r, SNAP_ANGLE, p.telegraph_margin()))
		for pc in hit:
			_deal(pc, bite.call(pc), true)
		if aim != null and not hit.has(target) and AttackTelegraph.point_in_cone(aim, a, dir, r, SNAP_ANGLE, 0.0):
			_report_miss(bite.call(target), false, true))


## The neck heaves round in a wide arc from the well.
func _tide_sweep() -> void:
	animate("lev_sweep", SWEEP_TELL / EnemyMoves.CONTACT["lev_sweep"])
	var apex: Vector3 = well_centers(obelisk)[well]
	var dir := target.global_position - apex
	var t := AttackTelegraph.cone(get_parent(), apex, dir, SWEEP_RADIUS, SWEEP_ANGLE, SWEEP_TELL)
	var aim = _aim()
	t.landed.connect(func(a, r):
		Sfx.play("whoosh_heavy", global_position, 2.0, 0.6)
		_hit_players(
			func(q, m): return AttackTelegraph.point_in_cone(q, a, dir, r, SWEEP_ANGLE, m),
			_physical(BLOWS.sweep, Enums.Element.WATER), aim))


## Gobs of brine lobbed at you and either side (five from the Storm on, landing in a ripple from
## the middle out); each leaves a mire puddle.
func _brine_volley() -> void:
	animate("lev_spit", 1.1 / EnemyMoves.CONTACT["lev_spit"])
	Sfx.play("water_jet", global_position, 0.0, 0.7)
	var aim := target.global_position
	var aim_at = _aim()
	var side := (aim - global_position).cross(Vector3.UP).normalized()
	var offs: Array = [0.0, 3.6, -3.6]
	if phase >= 2:
		offs.append_array([7.2, -7.2])
	var i := 0
	for off in offs:
		var at: Vector3 = _clamp_in_arena(aim + side * off, 2.0)
		@warning_ignore("integer_division")
		var delay := VOLLEY_STEP * (i / 2 if phase >= 2 else 0)
		i += 1
		get_tree().create_timer(delay, false).timeout.connect(func():
			if not is_inside_tree() or is_dead():
				return
			var t := AttackTelegraph.circle(get_parent(), at, VOLLEY_RADIUS, VOLLEY_TELL)
			t.landed.connect(func(c, r):
				if not is_inside_tree() or is_dead():
					return
				Sfx.play("flask_smash", c, -2.0, 0.6)
				_splash(c, 0.7)
				_hit_players(func(q, m): return AttackTelegraph.point_in_circle(q, c, r, m),
					_physical(BLOWS.volley, Enums.Element.WATER), aim_at)
				_mire(c)))


## Geyser chase (Storm+): vents burst one after another along a line that runs at you and
## then bends toward where you step to, so standing still or running straight both fail.
func _geyser_chase() -> void:
	animate("lev_spit", 1.1 / EnemyMoves.CONTACT["lev_spit"])
	Sfx.play("water_jet", global_position, 2.0, 0.55)
	var from: Vector3 = well_centers(obelisk)[well]
	var dir: Vector3 = target.global_position - from
	dir.y = 0.0
	dir = dir.normalized()
	var aim_at = _aim()
	var st := {"pos": from, "dir": dir}   # lambdas copy locals: the chase's state lives in this
	var step: float = clampf((target.global_position - from).length() / float(CHASE_VENTS - 2), 2.4, 4.0)
	for i in CHASE_VENTS:
		# From the 4th vent it turns toward the player's current position.
		get_tree().create_timer(CHASE_STEP * i, false).timeout.connect(func():
			if not is_inside_tree() or is_dead() or not is_instance_valid(target):
				return
			if i >= 3:
				var want: Vector3 = target.global_position - st.pos
				want.y = 0.0
				if want.length() > 0.1:
					st.dir = (st.dir as Vector3).slerp(want.normalized(), 0.55).normalized()
			st.pos = _clamp_in_arena(st.pos + st.dir * step, 1.2)
			var at: Vector3 = st.pos
			var t := AttackTelegraph.circle(get_parent(), at, CHASE_RADIUS, CHASE_TELL)
			t.landed.connect(func(c, r):
				if not is_inside_tree() or is_dead():
					return
				Sfx.play("water_jet", c, -2.0, 0.9)
				_splash(c, 0.9)
				_hit_players(func(q, m): return AttackTelegraph.point_in_circle(q, c, r, m),
					_physical(BLOWS.chase, Enums.Element.WATER), aim_at)))


## Tide cross (Drowning): two long lines cross over the pylon, one through you; the four
## corners between the arms are safe. The second arm lands a beat after the first.
func _tide_cross() -> void:
	animate("lev_call", 1.6)
	Sfx.play("burrow_rumble", obelisk, 4.0, 0.6)
	var a := target.global_position - obelisk
	a.y = 0.0
	if a.length() < 0.5:
		a = Vector3.RIGHT
	a = a.normalized()
	var aim_at = _aim()
	var half := ARENA_HALF * 1.45
	var width := 4.2
	var k := 0
	for dir in [a, a.cross(Vector3.UP).normalized()]:
		var d: Vector3 = dir
		var delay := CROSS_STEP * k
		k += 1
		get_tree().create_timer(delay, false).timeout.connect(func():
			if not is_inside_tree() or is_dead():
				return
			var start := obelisk - d * half
			var t := AttackTelegraph.line(get_parent(), start, d, half * 2.0, width, CROSS_TELL)
			t.landed.connect(func(s, l):
				if not is_inside_tree() or is_dead():
					return
				Sfx.play("lev_crash", obelisk, 0.0, 0.8)
				get_tree().call_group("camera_rig", "add_trauma", 0.3)
				_hit_players(func(q, m): return AttackTelegraph.point_in_line(q, s, d, l, width, m),
					_physical(BLOWS.cross, Enums.Element.WATER), aim_at)))


## Three strikes from the crown, one after another where you stand.
func _chain_lightning() -> void:
	animate("lev_call", 1.4)
	for i in (4 if phase >= 3 else 3):
		get_tree().create_timer(BOLT_STEP * i, false).timeout.connect(func():
			if not is_inside_tree() or is_dead() or not is_instance_valid(target) or crown_broken:
				return
			var t := AttackTelegraph.circle(get_parent(), target.global_position, BOLT_RADIUS, BOLT_TELL)
			var aim = _aim()
			t.landed.connect(func(c, r):
				if not is_inside_tree() or is_dead():
					return
				Sfx.play("status_shock", c, 2.0, 0.7)
				ImpactFx.burst(get_parent(), c + Vector3(0, 0.2, 0), Vector3.UP, Color(0.7, 0.85, 1.0), 8)
				_hit_players(func(q, m): return AttackTelegraph.point_in_circle(q, c, r, m),
					_physical(BLOWS.bolt, Enums.Element.THUNDER), aim)))


## The storm: the arena's tiles light up from the pylon; only the safe ones (blue) are spared.
## The crown drinks the storm: while it stands only SAFE_TILES are spared, broken twice as many.
func _lightning() -> void:
	var f := storm_progress(hp / max_hp)
	var warn: float = lerpf(STORM_WARN[0], STORM_WARN[1], f)
	animate("lev_call", warn)
	_lightning_cd = lerpf(STORM_CD[0], STORM_CD[1], f)
	_attack_timer = warn + 0.8
	_begin_blow(Vector2(warn, warn))
	var players: Array = _players_where(func(_q): return true).map(func(q): return q.global_position)
	safe_tiles = pick_safe_tiles(spare_candidates(obelisk), SAFE_TILES_BROKEN if crown_broken else SAFE_TILES,
		players, rng)
	for c in tile_centers(obelisk):
		var safe := safe_tiles.has(c)
		AttackTelegraph.line(get_parent(), c + Vector3(0, 0, TILE * 0.5 - 0.1), Vector3.FORWARD, TILE - 0.2,
			TILE - 0.2, warn, AttackTelegraph.BUFF if safe else AttackTelegraph.DANGER)
	popup_text("The crown drinks the storm!", Color(0.7, 0.85, 1.0))
	get_tree().call_group("storm_pylon", "charge", warn)
	var safe_now := safe_tiles.duplicate()
	var aim = _aim()
	get_tree().create_timer(warn, false).timeout.connect(func():
		if not is_inside_tree() or is_dead():
			return
		Sfx.play("status_shock", obelisk, 6.0, 0.5)
		get_tree().call_group("camera_rig", "add_trauma", 0.4)
		_hit_players(func(q, _m): return not on_safe_tile(q, safe_now),
			_physical(BLOWS.storm, Enums.Element.THUNDER), aim))


## The lunge: rear back (held tell, a line toward the bait), throw the head along it, crash.
func _rear(again: bool) -> void:
	# In co-op each lunge goes at the player it didn't lunge at last.
	var players := get_tree().get_nodes_in_group("players").filter(func(p): return p is Combatant and not p.is_dead())
	var bait: Node3D = target
	if players.size() > 1:
		for p in players:
			if p != _last_bait:
				bait = p
				break
	_last_bait = bait
	_lunges_left -= 1
	_lunge_from = Vector3(global_position.x, 0, global_position.z)
	var dir := bait.global_position - _lunge_from
	dir.y = 0.0
	_lunge_dir = dir.normalized() if dir.length() > 0.1 else -global_transform.basis.z
	var length := clampf(dir.length() + 2.0, 6.0, LUNGE_MAX)
	_lunge_to = _lunge_end(_lunge_from, _lunge_dir, length)
	_face_point(_lunge_from + _lunge_dir)
	var tell := REAR_TELL * (0.8 if again else 1.0)
	_enter(Stage.REAR, tell)
	_lift_goal = LIFT_UP + 0.6 if not again else 0.8
	animate("lev_rear", tell)
	Sfx.play("lev_roar", global_position, -6.0, 1.3)
	var span := _lunge_from.distance_to(_lunge_to) + 1.6
	var t := AttackTelegraph.line(get_parent(), _lunge_from - _lunge_dir * 0.8, _lunge_dir, span, LUNGE_WIDTH, tell + LUNGE_TIME)
	var d := _lunge_dir
	var aim: Variant = null
	if bait == target:
		aim = bait.global_position
	t.landed.connect(func(s, l): _hit_players(
		func(q, m): return AttackTelegraph.point_in_line(q, s, d, l, LUNGE_WIDTH, m),
		_physical(BLOWS.lunge, Enums.Element.WATER), aim))


## Held: the line is fixed, the head only shivers back.
func _aim_rear(_delta: float) -> void:
	_face_point(_lunge_from + _lunge_dir)


## Where a lunge stops: inside the walls, short of the pylon.
func _lunge_end(from: Vector3, dir: Vector3, length: float) -> Vector3:
	var step := 0.25
	var d := 0.0
	var last := from
	while d < length:
		d += step
		var p := from + dir * d
		if absf(p.x - obelisk.x) > ARENA_HALF - 1.6 or absf(p.z - obelisk.z) > ARENA_HALF - 1.6:
			break
		if Vector2(p.x - obelisk.x, p.z - obelisk.z).length() < 2.6:
			break
		var wet := false
		for i in 4:
			if i != well and Vector2(p.x - well_centers(obelisk)[i].x, p.z - well_centers(obelisk)[i].z).length() < WELL_RADIUS + 1.4:
				wet = true
		if wet:
			break
		last = p
	return last


func _lunge() -> void:
	_enter(Stage.LUNGE, LUNGE_TIME)
	_lift_goal = 0.0
	animate("lev_lunge", LUNGE_TIME / EnemyMoves.CONTACT["lev_lunge"])
	Sfx.play("whoosh_heavy", global_position, 4.0, 0.5)


func _crash() -> void:
	_set_ground(_lunge_to)
	snap_visual()
	Sfx.play("lev_crash", _lunge_to, 3.0)
	_splash(_lunge_to, 1.0)
	get_tree().call_group("camera_rig", "add_trauma", 0.5)
	var strand: float = STRAND_TIME[phase - 1] if _lunges_left <= 0 else 1.1
	_enter(Stage.STRANDED, strand)
	_lift_goal = 0.0
	animate("lev_stranded", strand)
	if not _lunged or _lunges_left <= 0:
		_count_move(true)   # the first crash pays: a double lunge's short strand is already an opening
	if _lunges_left <= 0:
		popup_text("Stranded!", Color(0.55, 0.75, 1.0))


func _retreat() -> void:
	if _tornado_due:
		_tornado_due = false
		_summon_tornado()
	_lunge_to = Vector3(global_position.x, 0, global_position.z)
	_angle = _well_angle_to(_lunge_to)
	_enter(Stage.RETREAT, RETREAT_TIME)
	_lift_goal = 0.6
	animate("lev_retreat", RETREAT_TIME)


# --- The arena: mire puddles and the rising water ------------------------------------------

func _clamp_in_arena(p: Vector3, margin: float) -> Vector3:
	return Vector3(clampf(p.x, obelisk.x - ARENA_HALF + margin, obelisk.x + ARENA_HALF - margin), 0.0,
		clampf(p.z, obelisk.z - ARENA_HALF + margin, obelisk.z + ARENA_HALF - margin))


func _mire(at: Vector3) -> void:
	if _mires.size() >= max_mires(mode):
		var old = _mires.pop_front()
		if is_instance_valid(old[0]):
			old[0].queue_free()
	var h := FloorHazard.make(FloorHazard.Kind.MIRE, at, Vector2(3.2, 3.2), 0.0, mode)
	get_parent().add_child(h)
	_mires.append([h, MIRE_LIFE])


func _tick_mires(delta: float) -> void:
	for m in _mires:
		m[1] -= delta
	while not _mires.is_empty() and _mires[0][1] <= 0.0:
		var old = _mires.pop_front()
		if is_instance_valid(old[0]):
			old[0].queue_free()


## Drowning: a band of mire along all four walls, so the fight is pushed into the middle.
func _rise_water() -> void:
	if flooded:
		return
	flooded = true
	popup_text("The water rises!", Color(0.6, 0.85, 1.0))
	var span := ARENA_HALF * 2.0
	var edge := ARENA_HALF - FLOOD_DEPTH * 0.5
	for spec in [[Vector3(0, 0, -edge), Vector2(span, FLOOD_DEPTH)], [Vector3(0, 0, edge), Vector2(span, FLOOD_DEPTH)],
			[Vector3(-edge, 0, 0), Vector2(FLOOD_DEPTH, span - FLOOD_DEPTH * 2.0)],
			[Vector3(edge, 0, 0), Vector2(FLOOD_DEPTH, span - FLOOD_DEPTH * 2.0)]]:
		var h := FloorHazard.make(FloorHazard.Kind.MIRE, obelisk + spec[0], spec[1], 0.0, mode)
		get_parent().add_child(h)
		_flood.append(h)
	get_tree().call_group("crown_chamber", "flood", obelisk)


## Takes down everything this fight put in the arena (mires, the rising water, pups, the tornado,
## the pylon's charge) so a retry starts clean. Runs when a knock-out frees a living Leviathan.
func clear_arena() -> void:
	pressure.clear()
	for m in _mires:
		if is_instance_valid(m[0]):
			m[0].queue_free()
	_mires.clear()
	for h in _flood:
		if is_instance_valid(h):
			h.queue_free()
	_flood.clear()
	flooded = false
	for p in pups:
		if is_instance_valid(p):
			p.remove_from_group("enemies")
			p.queue_free()
	pups.clear()
	if is_instance_valid(tornado):
		tornado.queue_free()
	tornado = null
	safe_tiles.clear()
	_beams.clear()
	if is_inside_tree():
		get_tree().call_group("crown_chamber", "reset")


func _exit_tree() -> void:
	if not is_dead() and hp > 0.0:
		clear_arena()


func _splash(at: Vector3, size: float) -> void:
	if is_instance_valid(_body):
		_body.splash(at, size)


# --- The body ------------------------------------------------------------------------------

func _build_body() -> void:
	if get_parent() == null:
		return
	_body = SerpentBody.new()
	_body.head = self
	_body.color = _base_color
	get_parent().add_child(_body)


## Where the body leaves the water (the current well) and how far up the neck rides.
func body_anchor() -> Vector3:
	return well_centers(obelisk)[well]


func head_lift() -> float:
	return _lift


## The death (step 51): it is not removed at once. It rears and thrashes in its well, aether
## crackling out of the crown and the pylon flaring, the crown shatters, then it crashes onto the
## stones, lies still a moment, and drags itself down into the water. About 5.6 s in all; the
## loot and the portal come at the first blow (the arena's `died` handler), the node is freed last.
const DEATH_THRASH := 2.8
const DEATH_CRASH := 3.9
const DEATH_SINK := 5.0
const DEATH_END := 6.2
var _dying := false
var _death_t := 0.0
var _death_fx := 0.0
var _death_step := 0


func _on_died() -> void:
	if is_instance_valid(tornado):
		tornado.dismiss()
	for p in pups:
		if is_instance_valid(p):
			p.dismiss()
	pups.clear()
	for m in _mires:
		if is_instance_valid(m[0]):
			m[0].queue_free()
	_mires.clear()
	EnemyProfiles.drop_token(self)
	_come_up()   # in case it died under the water
	if is_submerged():
		_set_ground(_rim_point(_angle))
	if _in_group:
		remove_from_group("enemies")
		_in_group = false
	collision_layer = 0
	_dying = true
	_death_t = 0.0
	_lunges_left = 0
	if stage in [Stage.SURFACED, Stage.REAR, Stage.ROAR, Stage.SUBMERGED, Stage.BREACH]:
		_set_ground(_rim_point(_angle))
		_lift_goal = LIFT_UP
	animate("lev_roar", DEATH_THRASH)
	Sfx.play("lev_roar", global_position, 6.0, 0.62)
	get_tree().call_group("camera_rig", "add_trauma", 0.6)
	popup_text("The Leviathan falls!", Color(0.7, 0.9, 1.0))
	get_tree().call_group("storm_pylon", "charge", DEATH_THRASH)


func _tick_death(delta: float) -> void:
	_death_t += delta
	var t := _death_t
	var head := global_position + Vector3(0, 1.6 + _lift, 0)
	_lift = move_toward(_lift, _lift_goal, delta * (14.0 if _lift_goal < _lift else 9.0))
	body_mesh.position.y = 1.4 + _lift
	var well_c: Vector3 = well_centers(obelisk)[well]
	if t < DEATH_THRASH:
		# Thrashing: the head tosses on the end of the neck, the whole body shuddering.
		var k := t / DEATH_THRASH
		rotation.z = sin(t * 31.0) * 0.07 * (1.0 - k * 0.5)
		_lift_goal = LIFT_UP + 0.9 * sin(t * 4.3) + 0.6 * k
		if stage in [Stage.SURFACED, Stage.REAR, Stage.ROAR, Stage.SUBMERGED, Stage.BREACH]:
			_angle += sin(t * 5.7) * delta * 2.2
			_set_ground(_rim_point(_angle))
		_death_fx -= delta
		if _death_fx <= 0.0:
			_death_fx = 0.17
			var off := Vector3(rng.randf_range(-1.2, 1.2), rng.randf_range(0.0, 1.8), rng.randf_range(-1.2, 1.2))
			ImpactFx.burst(get_parent(), head + off, off.normalized(), Color(0.6, 0.9, 1.0), 9)
			Sfx.play("status_shock", head + off, 1.0, rng.randf_range(0.6, 0.9))
			get_tree().call_group("camera_rig", "add_trauma", 0.18)
			if rng.randf() < 0.5:
				_splash(well_c + Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2)), 0.8)
		if t > 1.1 and not crown_broken:
			_break_crown()
		if _death_step == 0 and t > 1.5:
			_death_step = 1
			Sfx.play("lev_roar", global_position, 4.0, 0.5)   # the last cry
			animate("lev_roar", 1.2)
	elif _death_step < 2 and t >= DEATH_THRASH:
		# The crash: the head comes down on the stones.
		_death_step = 2
		rotation.z = 0.0
		_lift_goal = 0.0
		animate("lev_topple", 1.8)
		Sfx.play("lev_crash", global_position, 6.0, 0.8)
		get_tree().call_group("camera_rig", "add_trauma", 0.8)
		_splash(global_position, 1.8)
		WaterSplash.splash(get_parent(), global_position, 4.0)
		for i in 6:
			var a := TAU * i / 6.0
			ImpactFx.burst(get_parent(), global_position + Vector3(cos(a) * 1.6, 0.3, sin(a) * 1.6),
				Vector3(cos(a), 0.4, sin(a)), Color(0.75, 0.92, 1.0), 8)
	if _death_step == 2 and t >= DEATH_CRASH:
		# It drags itself down; the arena's storm goes out as it goes.
		_death_step = 3
		_lift_goal = LIFT_DOWN
		Sfx.play("lev_breach", global_position, 3.0, 0.6)
		_splash(global_position, 1.4)
		if is_instance_valid(_body):
			_body.sink()
		get_tree().call_group("crown_chamber", "calm")
	if _death_step == 3 and t >= DEATH_SINK:
		_death_step = 4
		if model:
			model.visible = false
		WaterSplash.splash(get_parent(), well_c, 3.0)
		_splash(well_c, 2.0)
		Sfx.play("lev_crash", well_c, 0.0, 1.3)
		get_tree().call_group("camera_rig", "add_trauma", 0.4)
		for h in _flood:
			if is_instance_valid(h):
				h.queue_free()
		_flood.clear()
	if t >= DEATH_END:
		queue_free()
