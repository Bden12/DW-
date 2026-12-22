class_name MoonHazard
extends Node3D
## Region 4's Moon set (GDD 14 "Moon / tide"; plan row R4-11; Water). Four hazards that share one clock and one
## rulebook: they warn before they hurt, hurt players only, and a Water resistance cuts what they take.
##   WELL     a violet swirl pulls you toward a red inner ring for 2 s (the warning), then pushes out; 8% of max HP at the centre.
##   BRIDGE   a moonlight span: solid, then a red flicker and a chime for 1.0 s, then gone for 2 s, on a phase cycle.
##            A fall lands you on the last safe ground (8% max HP, never the killing blow).
##   TIDE     a low wave (0.5 m) that expands from a point at 4.5 m/s: jump it (the low-beam sizing rule); 10% and Chill.
##   LOWGRAV  a zone where jumps hang about 1.6x as long and peak at the same height; no damage, courses are sized for it.
## Map shapes: "well" (a spiral), "moonbridge" (rungs), "tide" (waves), "lowgrav" (up chevrons). Colour is never the only signal.

signal hurt(player: PlayerController, amount: float)
signal fell(player: PlayerController)

enum Kind { WELL, BRIDGE, TIDE, LOWGRAV }

# Gravity well
const WELL_RADIUS := 6.0
const WELL_CORE := 1.4          # the red inner ring: the pull ends here and the push hurts here
const WELL_REST := 3.0
const WELL_PULL := 2.0          # the warning: a pull you can out-walk (3 m/s against a 6 m/s run)
const WELL_PUSH := 0.5
const WELL_PULL_SPEED := 3.0
const WELL_PUSH_SPEED := 9.0
const WELL_SHARE := 0.08
# Moonlight bridge
const BRIDGE_SOLID := 4.0
const BRIDGE_WARN := 1.0
const BRIDGE_GONE := 2.0
const BRIDGE_FADE := 0.3         # looks only: the slab sinking out of sight after it has gone
const BRIDGE_GATHER := 0.6      # looks only: a ghost of it before it holds again
const BRIDGE_FALL := 2.0        # metres below the span before you count as fallen
const FALL_SHARE := 0.08
const FLOOR_SAFE_HP := 0.15     # above this share of max HP a hazard never kills in one hit
# Tide ring
const TIDE_REST := 2.5
const TIDE_WARN := 0.9
const TIDE_SPEED := 4.5         # >= LaserHazard.MIN_CROSS_SPEED
const TIDE_REACH := 9.0
const TIDE_HEIGHT := 0.5        # LaserHazard.LOW_H: feet above it clear the wave
const TIDE_WIDTH := 0.15        # LaserHazard.BEAM_W
const TIDE_SHARE := 0.10
# Low gravity
const LOWGRAV_HANG := 1.6
const SHAKE_CD := 1.5

var kind: Kind = Kind.WELL
var mode: Enums.Mode = Enums.Mode.NORMAL
var overload := 0
var size := Vector2(5, 5)       # BRIDGE and LOWGRAV: the footprint (world x, z)
var phase_offset := 0.0
var rest_mult := 1.0
var active := true
var tag: StringName = &""
var hits := 0
var falls := 0
var hang := LOWGRAV_HANG
## The Lunarch's phase 2 (R4-18): a bridge stays solid for this share of its usual time; the warning and the gap never shorten.
var solid_scale := 1.0
## BRIDGE only (step 323): a span that is never there (the Moonwell's veil chasm): it still catches a fall.
var chasm := false

## BRIDGE only (step 386): seconds of warning still owed after a moon-phase plate moved its cycle on (`shift_phase`).
var _linger := 0.0
var _t := 0.0
var _hit := {}                  # player id -> the cycle number it was last hurt in
var _last := &"off"
var _safe := {}                 # BRIDGE: player id -> last safe ground
var _body: StaticBody3D
var _slab: MeshInstance3D
var _rim: MeshInstance3D
var _core: MeshInstance3D
var _swirl: MeshInstance3D
var _wall: WaveRing             # TIDE: the wave; WELL: the ring drawn in
var _foot: MeshInstance3D
var _motes: MultiMeshInstance3D
var _slab_mat: StandardMaterial3D
var _built := false
var _well_was := &""
var _beat := 0.0                # BRIDGE: the flicker's own clock (it quickens)


static func well(at: Vector3, offset: float = 0.0, p_mode: Enums.Mode = Enums.Mode.NORMAL, p_overload: int = 0) -> MoonHazard:
	return _make(Kind.WELL, at, Vector2.ONE * WELL_RADIUS * 2.0, offset, p_mode, p_overload)


## A bridge span `p_size` (world x by z) centred on `at`; `offset` shifts its phase (a phase cycle of bridges).
static func bridge(at: Vector3, p_size: Vector2, offset: float = 0.0, p_mode: Enums.Mode = Enums.Mode.NORMAL,
		p_overload: int = 0) -> MoonHazard:
	return _make(Kind.BRIDGE, at, p_size, offset, p_mode, p_overload)


static func tide(at: Vector3, offset: float = 0.0, p_mode: Enums.Mode = Enums.Mode.NORMAL, p_overload: int = 0) -> MoonHazard:
	return _make(Kind.TIDE, at, Vector2.ONE * TIDE_REACH * 2.0, offset, p_mode, p_overload)


static func low_gravity(at: Vector3, p_size: Vector2, p_hang: float = LOWGRAV_HANG) -> MoonHazard:
	var h := _make(Kind.LOWGRAV, at, p_size, 0.0, Enums.Mode.NORMAL, 0)
	h.hang = p_hang
	return h


static func _make(p_kind: Kind, at: Vector3, p_size: Vector2, offset: float, p_mode: Enums.Mode, p_overload: int) -> MoonHazard:
	var h := MoonHazard.new()
	h.kind = p_kind
	h.size = p_size
	h.phase_offset = offset
	h.mode = p_mode
	h.overload = p_overload
	h.position = Vector3(at.x, at.y, at.z)
	return h


func _ready() -> void:
	add_to_group("hazards")
	overload = maxi(overload, OverloadLadder.of(self))   # step 400
	if kind == Kind.BRIDGE:
		add_to_group(FallReturn.SPANS)
	_build()


func _physics_process(delta: float) -> void:
	advance(delta)


func _process(delta: float) -> void:
	_animate(delta)


# --- Timing -----------------------------------------------------------------------------------

func _dead() -> float:
	return FloorHazard.dead_mult(mode) * rest_mult   # only the quiet part shortens on Hard: warnings never do


func well_period() -> float:
	return WELL_REST * _dead() + WELL_PULL + WELL_PUSH


func _solid() -> float:
	return BRIDGE_SOLID * solid_scale


func bridge_period() -> float:
	return _solid() + BRIDGE_WARN + BRIDGE_GONE


func tide_travel() -> float:
	return TIDE_REACH / TIDE_SPEED


func tide_period() -> float:
	return TIDE_REST * _dead() + TIDE_WARN + tide_travel()


func period() -> float:
	match kind:
		Kind.WELL:
			return well_period()
		Kind.BRIDGE:
			return bridge_period()
		Kind.TIDE:
			return tide_period()
	return 1.0


## Where in the cycle we are: seconds into it, and the cycle's number (a hit counts once per cycle).
func _cycle() -> Dictionary:
	var per := period()
	var u := _t + phase_offset
	return {"u": fposmod(u, per), "n": int(floorf(u / per))}


## idle / warn / live; a bridge is "idle" while solid, "warn" while it flickers, "live" while gone.
func look() -> StringName:
	if not active:
		return &"off"
	if chasm and kind == Kind.BRIDGE:
		return &"live"
	var u: float = _cycle().u
	match kind:
		Kind.WELL:
			var rest := WELL_REST * _dead()
			if u < rest:
				return &"idle"
			return &"warn" if u < rest + WELL_PULL else &"live"
		Kind.BRIDGE:
			if _linger > 0.0:
				return &"warn"
			if u < _solid():
				return &"idle"
			return &"warn" if u < _solid() + BRIDGE_WARN else &"live"
		Kind.TIDE:
			var rest := TIDE_REST * _dead()
			if u < rest:
				return &"idle"
			return &"warn" if u < rest + TIDE_WARN else &"live"
	return &"idle"


## Moves a bridge's cycle on by `by` s (the moon-phase plate). The rule that everything warns first holds here too: a span you
## could stand on gives its whole red second before it goes, wherever the shift lands it. One that was gone simply comes back.
func shift_phase(by: float) -> void:
	var stood := active and is_solid()
	phase_offset += by
	if not stood or kind != Kind.BRIDGE:
		return
	var u: float = _cycle().u
	if u > _solid():
		_linger = BRIDGE_WARN


## 0..1 through the flicker, whichever warning is running.
func _warn_progress() -> float:
	if _linger > 0.0:
		return 1.0 - _linger / BRIDGE_WARN
	return clampf((_cycle().u - _solid()) / BRIDGE_WARN, 0.0, 1.0)


func is_solid() -> bool:
	return kind == Kind.BRIDGE and look() != &"live"


## The wave's radius now (TIDE), or -1 outside its travel.
func wave_radius() -> float:
	if kind != Kind.TIDE or look() != &"live":
		return -1.0
	var u: float = _cycle().u
	return (u - TIDE_REST * _dead() - TIDE_WARN) * TIDE_SPEED


## Seconds a body stays inside a wave crossing at TIDE_SPEED: the low-beam rule (LaserHazard.overlap_seconds).
static func wave_overlap_seconds() -> float:
	return LaserHazard.overlap_seconds(TIDE_SPEED)


# --- Play -------------------------------------------------------------------------------------

func set_active(on: bool) -> void:
	active = on
	if not on:
		_apply_body(true)


func advance(delta: float, players = null) -> void:
	if not active:
		return
	_t += delta
	_linger = maxf(_linger - delta, 0.0)
	_sound_phase()
	_apply_body()
	var pool: Array = players if players != null else \
		(get_tree().get_nodes_in_group("players") if is_inside_tree() else [])
	for p in pool:
		if not (p is PlayerController) or p.is_dead():
			continue
		var feet: Vector3 = p.global_position if p.is_inside_tree() else p.position
		var mid: Vector3 = global_position if is_inside_tree() else position
		match kind:
			Kind.WELL:
				_well_on(p, feet - mid)
			Kind.BRIDGE:
				_bridge_on(p, feet, mid, delta)
			Kind.TIDE:
				_tide_on(p, feet - mid)
			Kind.LOWGRAV:
				if _inside(feet, mid):
					p.set_low_gravity(hang)


func _inside(feet: Vector3, mid: Vector3, pad: float = 0.0) -> bool:
	return absf(feet.x - mid.x) <= size.x * 0.5 + pad and absf(feet.z - mid.z) <= size.y * 0.5 + pad \
		and absf(feet.y - mid.y) < 6.0


func _graced(p: PlayerController) -> bool:
	return p.is_jolted() or p.statuses.rooted()   # they cannot jump: a wave or a push skips them (as lasers do)


## Pull toward the middle while the ring shows (the warning), a throw outwards when it lets go.
func _well_on(p: PlayerController, rel: Vector3) -> void:
	var flat := Vector3(rel.x, 0, rel.z)
	var d := flat.length()
	if d > WELL_RADIUS:
		return
	var l := look()
	if l == &"warn":
		var toward := -flat.normalized() if d > 0.05 else Vector3.ZERO
		p.shove(toward * minf(WELL_PULL_SPEED, d * 4.0))
	elif l == &"live":
		var out := flat.normalized() if d > 0.05 else Vector3.RIGHT
		p.shove(out * WELL_PUSH_SPEED * clampf(1.2 - d / WELL_RADIUS, 0.3, 1.0))
		var id := p.get_instance_id()
		var n: int = _cycle().n
		if d <= WELL_CORE and _hit.get(id, -1) != n:
			_hit[id] = n
			_hurt(p, WELL_SHARE, false)


func _bridge_on(p: PlayerController, feet: Vector3, mid: Vector3, _delta: float) -> void:
	var id := p.get_instance_id()
	if p.is_on_floor() and not _inside(feet, mid, 0.2):   # never the span itself, nor a neighbour: ground that stays (FallReturn)
		if _inside(feet, mid, 3.0) and FallReturn.stays(get_tree() if is_inside_tree() else null, feet):
			_safe[id] = feet
	elif feet.y < mid.y - BRIDGE_FALL and _inside(feet, mid, 1.5):
		_fall(p, id, mid)


func _fall(p: PlayerController, id: int, mid: Vector3) -> void:
	var hole := Rect2(Vector2(mid.x, mid.z) - size * 0.5, size)
	var back: Vector3 = FallReturn.inward(_safe[id], hole) if _safe.has(id) \
		else FallReturn.span_end(hole, p.global_position if p.is_inside_tree() else p.position, mid.y)
	falls += 1
	FallReturn.put(p, back)
	_hurt(p, FALL_SHARE, false)
	fell.emit(p)
	_sound("moon_gone", -3.0)


func _tide_on(p: PlayerController, rel: Vector3) -> void:
	var r := wave_radius()
	if r < 0.0 or r > TIDE_REACH:
		return
	var id := p.get_instance_id()
	var n: int = _cycle().n
	if _hit.get(id, -1) == n or _graced(p):
		return
	if rel.y >= TIDE_HEIGHT:
		return
	var reach := TIDE_WIDTH * 0.5 + LaserHazard.BODY_R
	if absf(Vector2(rel.x, rel.z).length() - r) <= reach:
		_hit[id] = n
		_hurt(p, TIDE_SHARE, true)


## A share of max HP cut by Water resistance; never the killing blow from above FLOOR_SAFE_HP.
func _hurt(p: PlayerController, share: float, chill: bool) -> void:
	var dmg := FloorHazard.damage_for(p, share * FloorHazard.share_mult(mode, overload), Enums.Element.WATER)
	if p.hp > p.max_hp * FLOOR_SAFE_HP:
		dmg = minf(dmg, p.hp - 1.0)
	p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false,
		"telegraphed": true, "hazard": true})
	if chill:
		p.apply_status(Enums.Status.CHILL, dmg)
	hits += 1
	hurt.emit(p, dmg)


## Is the world point `p` (x, z) on this bridge or inside this hazard's reach? (Bots, the host's fall logic.)
func covers(p: Vector3) -> bool:
	var mid: Vector3 = global_position if is_inside_tree() else position
	if kind == Kind.WELL or kind == Kind.TIDE:
		return Vector2(p.x - mid.x, p.z - mid.z).length() <= (WELL_RADIUS if kind == Kind.WELL else TIDE_REACH)
	return _inside(p, mid)


## Where the next live moment is within `seconds` (a bridge about to go, a well about to push): the host's bots wait.
func seconds_until_live() -> float:
	var u: float = _cycle().u
	var start := 0.0
	match kind:
		Kind.WELL:
			start = WELL_REST * _dead() + WELL_PULL
		Kind.BRIDGE:
			if _linger > 0.0:
				return _linger
			start = _solid() + BRIDGE_WARN
		Kind.TIDE:
			start = TIDE_REST * _dead() + TIDE_WARN
		_:
			return INF
	return fposmod(start - u, period())


func _sound_phase() -> void:
	var l := look()
	if l == _last:
		return
	_last = l
	match kind:
		Kind.WELL:
			if l == &"warn":
				_sound("moon_well", -2.0)
			elif l == &"live":
				_sound("geyser_burst", -4.0)
		Kind.BRIDGE:
			if l == &"warn":
				_sound("moon_chime", -2.0)
			elif l == &"live":
				_sound("moon_gone", -5.0)
		Kind.TIDE:
			if l == &"warn":
				_sound("moon_chime", -6.0)
			elif l == &"live":
				_sound("moon_tide", -2.0)


func _sound(sound: String, db: float) -> void:
	if is_inside_tree():
		Sfx.play(sound, global_position + Vector3(0, 0.4, 0), db)


## Minimap shape kind.
func map_kind() -> String:
	return ["well", "moonbridge", "tide", "lowgrav"][kind]


## The floor rectangle on the map.
func footprint() -> Rect2:
	var c := Vector2(position.x, position.z)
	if is_inside_tree():
		c = Vector2(global_position.x, global_position.z)
	match kind:
		Kind.WELL:
			return Rect2(c - Vector2.ONE * WELL_RADIUS, Vector2.ONE * WELL_RADIUS * 2.0)
		Kind.TIDE:
			return Rect2(c - Vector2.ONE * TIDE_REACH, Vector2.ONE * TIDE_REACH * 2.0)
	return Rect2(c - size * 0.5, size)


# --- Look -------------------------------------------------------------------------------------

const MOON := Color(0.72, 0.82, 1.0)       # moonlight: pale, cool, never red
const TIDE_COL := Color(0.45, 0.85, 0.95)
const WELL_COL := Color(0.62, 0.4, 0.95)


func _build() -> void:
	if _built:
		return
	_built = true
	match kind:
		Kind.WELL:
			_swirl = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CRAWL, Vector2(WELL_RADIUS, 0), WELL_COL,
				Color(WELL_COL, 0.14), 0.16)
			add_child(_swirl)
			add_child(GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.STAIN, Vector2(WELL_CORE * 1.6, 0),
				Color(0.1, 0.05, 0.2, 0.9), Color(0.08, 0.03, 0.16, 0.8), 0.1, 0.03))
			_core = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CLOSING, Vector2(WELL_CORE, 0), GroundFx.DANGER,
				Color(GroundFx.DANGER, 0.0), 0.14, 0.05)
			_core.visible = false
			add_child(_core)
			_wall = WaveRing.make(WELL_COL, WELL_COL, 0.28, 0.25)
			_wall.position.y = 0.05
			add_child(_wall)
		Kind.BRIDGE:
			_slab_mat = StandardMaterial3D.new()
			_slab_mat.albedo_color = Color(0.78, 0.86, 1.0, 0.92)
			_slab_mat.emission_enabled = true
			_slab_mat.emission = MOON
			_slab_mat.emission_energy_multiplier = 0.5
			_slab_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_slab = MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(size.x, 0.3, size.y)
			_slab.mesh = bm
			_slab.material_override = _slab_mat
			_slab.position.y = -0.15
			add_child(_slab)
			_foot = GroundFx.decal(GroundFx.Shape.RECT, GroundFx.Mode.CRAWL, size * 0.5, MOON, Color(MOON, 0.0), 0.1, 0.02)
			add_child(_foot)
			_rim = GroundFx.decal(GroundFx.Shape.RECT, GroundFx.Mode.CLOSING, size * 0.5, GroundFx.DANGER,
				Color(GroundFx.DANGER, 0.0), 0.14, 0.04)
			_rim.visible = false
			add_child(_rim)
			_body = StaticBody3D.new()
			_body.collision_layer = 1
			_body.collision_mask = 0
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(size.x, 0.3, size.y)
			cs.shape = bs
			cs.position.y = -0.15
			_body.add_child(cs)
			add_child(_body)
		Kind.TIDE:
			_wall = WaveRing.make(TIDE_COL, GroundFx.DANGER, LaserHazard.BODY_R, TIDE_HEIGHT)   # a wave as tall as it must be jumped
			_wall.position.y = 0.04
			add_child(_wall)
			_core = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CLOSING, Vector2(TIDE_REACH, 0), GroundFx.DANGER,
				Color(GroundFx.DANGER, 0.0), 0.14, 0.04)
			_core.visible = false
			add_child(_core)
			_rim = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CRAWL, Vector2(TIDE_REACH, 0), TIDE_COL,
				Color(TIDE_COL, 0.0), 0.1, 0.02)
			add_child(_rim)   # the wave's reach, faint and always there: learnable before it rolls
		Kind.LOWGRAV:
			add_child(GroundFx.decal(GroundFx.Shape.RECT, GroundFx.Mode.CRAWL, size * 0.5, MOON, Color(MOON, 0.06), 0.1, 0.02))
			_motes = MultiMeshInstance3D.new()
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			var sm := SphereMesh.new()
			sm.radius = 0.09
			sm.height = 0.18
			sm.radial_segments = 6
			sm.rings = 3
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color(MOON, 0.7)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			sm.material = mat
			mm.mesh = sm
			mm.instance_count = clampi(int(size.x * size.y / 6.0), 6, 28)
			_motes.multimesh = mm
			add_child(_motes)
	_apply_body()
	_animate(0.0)


func _apply_body(force_open: bool = false) -> void:
	if _body == null:
		return
	var on := is_solid() and not force_open
	_body.collision_layer = 1 if on else 0


func _animate(_delta: float) -> void:
	if not _built:
		return
	var l := look()
	var tick := Time.get_ticks_msec() * 0.001
	match kind:
		Kind.WELL:
			_swirl.rotation.y = -tick * (1.6 if l == &"warn" else 0.5)
			_core.visible = l == &"warn"
			if l == &"warn":
				var u: float = _cycle().u - WELL_REST * _dead()
				GroundFx.set_param(_core, &"progress", clampf(u / WELL_PULL, 0.0, 1.0))
				var draw := fposmod(u * 1.4, 1.0)   # rings run inward: which way it takes you
				_wall.pose(WELL_RADIUS * (1.0 - draw * draw), sin(draw * PI))
			else:
				_wall.pose(0.0, 0.0)
			if l == &"live" and _well_was != &"live":
				WaveRing.pulse(self, global_position if is_inside_tree() else position, WELL_CORE * 0.5, WELL_RADIUS, 0.45, WELL_COL, 0.8)
			_well_was = l
		Kind.BRIDGE:
			# Step 386: it beats faster and thinner as it goes, sinks away, and gathers again out of the outline before it holds.
			# What you can stand on is never drawn as less than a clear slab, and a gathering one is plainly a ghost.
			var u: float = _cycle().u
			var a := 0.92
			var sink := 0.0
			match l:
				&"warn":
					var k := _warn_progress()
					_beat += _delta * lerpf(7.0, 24.0, k)
					a = lerpf(0.92, 0.62, k) - 0.22 * (0.5 + 0.5 * sin(_beat))
					GroundFx.set_param(_rim, &"progress", k)
				&"live":
					var gone := u - _solid() - BRIDGE_WARN
					var out := clampf(gone / BRIDGE_FADE, 0.0, 1.0)
					var back := clampf((gone - BRIDGE_GONE + BRIDGE_GATHER) / BRIDGE_GATHER, 0.0, 1.0)
					a = maxf(0.5 * (1.0 - out), 0.28 * back * back)
					sink = -0.5 * out * (1.0 - back)
				_:
					_beat = 0.0
			if chasm:
				a = 0.0
			_slab.visible = a > 0.01
			_slab.position.y = -0.15 + sink
			_slab_mat.albedo_color.a = a
			_slab_mat.emission = Color(1.0, 0.25, 0.2) if l == &"warn" else MOON
			_slab_mat.emission_energy_multiplier = 1.2 if l == &"warn" else 0.5
			_rim.visible = l == &"warn"
			_foot.visible = l != &"idle"   # where it comes back to: a pale dashed outline, in the gap
		Kind.TIDE:
			var r := wave_radius()
			_wall.pose(maxf(r, 0.0), 1.0 if r > 0.0 else 0.0)   # as plain at its last metre as at its first: it hurts the same
			_core.visible = l == &"warn"
			if l == &"warn":
				var u: float = _cycle().u - TIDE_REST * _dead()
				GroundFx.set_param(_core, &"progress", clampf(u / TIDE_WARN, 0.0, 1.0))
		Kind.LOWGRAV:
			var mm := _motes.multimesh
			for i in mm.instance_count:
				var k := float(i) / float(mm.instance_count)
				var gx := fposmod(k * 7.31, 1.0) - 0.5
				var gz := fposmod(k * 3.77 + 0.3, 1.0) - 0.5
				var rise := fposmod(tick * 0.25 + k * 1.7, 1.0)   # slow upward drift: low gravity, at a glance
				mm.set_instance_transform(i, Transform3D(Basis(), Vector3(gx * size.x, 0.2 + rise * 1.8, gz * size.y)))


## A gallery pose: freeze at look `state` ("idle", "warn", "live").
func pose(state: String) -> void:
	set_physics_process(false)
	match kind:
		Kind.WELL:
			_t = {"idle": 1.0, "warn": WELL_REST + WELL_PULL * 0.6, "live": WELL_REST + WELL_PULL + 0.1}.get(state, 1.0)
		Kind.BRIDGE:
			_t = {"idle": 1.0, "warn": _solid() + BRIDGE_WARN * 0.5, "live": _solid() + BRIDGE_WARN + 0.5}.get(state, 1.0)
		Kind.TIDE:
			_t = {"idle": 0.5, "warn": TIDE_REST + TIDE_WARN * 0.6, "live": TIDE_REST + TIDE_WARN + 0.8}.get(state, 0.5)
	_apply_body()
	_animate(0.0)
