class_name LaserHazard
extends Node3D
## Region 3's lab hazards (GDD 14 "Lab / security"; plan row R3-02): the first *line sweep*.
## A beam is a segment (or a ring) at a height: TALL beams stop anyone, LOW beams (0.5 m) are jumped.
## Every kind warns before it hurts (a red dashed line on the floor where the beam will be 0.7 s
## from now, lit rails, a hum), costs a share of max HP cut by Fire resistance plus Burn, never
## hurts enemies, and skips a player who is jolted or Bound (they cannot jump: a short grace).
##   GATE      a beam across a corridor: dead 1.6 s, warn 0.7 s, live 1.0 s (tall).
##   SWEEPER   an emitter whose beam turns like a clock hand (full or half circle), tall or low.
##   TRIPWIRE  an amber line, no damage: crossing it raises the alarm (`tripped`); a jump clears it.
##   Security sweeps (ambush rooms, started by `set_active(true)` when the doors slam; `size` is
##   the room): SCAN one bar wall to wall, TWIN two bars passing, CROSS a bar on each axis,
##   RING a ring pulsing out of the room's middle, ROTOR a beam turning round the middle,
##   ROTOR_BAR both. Cycle: rails light (WARN) → the beam travels → a quiet gap, so one beam
##   reaches you at a time and at least SWEEP_REST s lie between beams.

signal hurt(player: PlayerController, amount: float)
signal tripped(player: PlayerController)
signal toggled(on: bool)

## PAIR (E5, Specimen Zero's last phases): two diameters at right angles turning together. BOX: four bars close in from
## the walls to an inner square (BOX_INNER m from the middle) and stay on that pass only; run in or jump them.
enum Kind { GATE, SWEEPER, TRIPWIRE, SCAN, TWIN, CROSS, RING, ROTOR, ROTOR_BAR, PAIR, BOX }

const GATE_DEAD := 1.6
const GATE_WARN := 0.7
const GATE_LIVE := 1.0
const GATE_SHARE := 0.12
const SWEEP_SHARE := 0.10
const BEAM_W := 0.15            # beam thickness in metres
const BODY_R := 0.4             # the player's half width: the body is 0.8 m across
const LOW_H := 0.5              # a low beam's height; feet above it clear it
const TALL_H := 2.4             # a tall beam stops everyone below this
const RUSH_TIME := 0.25         # the last stretch of a tell, when the floor line pulses fast
const AHEAD := 0.7              # the floor line shows the beam this far ahead (s)
const SWEEP_SPEED := 5.0        # a travelling bar, m/s
const SWEEP_WARN := 1.2         # the rails light this long before a pass
const SWEEP_REST := 4.0         # beam end → next beam start, Normal (s)
const SWEEP_REST_HARD := 3.0
const MIN_CROSS_SPEED := 4.0    # where a low beam crosses the route it moves at least this fast
const ROTOR_RATE := 1.1         # rad/s of a room rotor
const HIT_AGAIN := 1.5          # a player is not hit twice by one pass
const FLOOR_SAFE_HP := 0.15     # above this share of max HP, a laser never kills in one hit
const ARM_DEFAULT := 6.0
const BOX_INNER := 3.0          # a closing box stops this far from the middle

var kind: Kind = Kind.GATE
var mode: Enums.Mode = Enums.Mode.NORMAL
var overload: int = 0
## GATE and TRIPWIRE: the line from this node's position along `heading` (radians, 0 = +x) for `length`.
var heading := 0.0
var length := 5.0
## SWEEPER: arm length, turn speed at the tip (m/s), half circle (turns back) or full, start angle, low or tall.
var arm := ARM_DEFAULT
var tip_speed := 4.5
var half := false
var start_angle := 0.0
var low := false
## Sweeps and room patterns: the room's footprint (x, z). `speed_mult` grows a sweep (Hard's last wave).
var size := Vector2(10, 10)
var speed_mult := 1.0
## E5: a boss's arena shortens the quiet gap between passes (the rails' warning never shortens: SWEEP_WARN).
var rest_mult := 1.0
var phase_offset := 0.0
## Above 0, one hit is this share of max HP and nothing else (step 572: the Cold Core asks the same of every build and level).
var flat_share := 0.0
var active := true
var tag: StringName = &""
var hits := 0
var trips := 0
var broken := false             # a tripwire whose emitter was broken: silent

var _t := 0.0
var _hit_cd := {}
var _beams: Array = []          # live beams now: {"a": Vector2, "b": Vector2} or {"c": Vector2, "r": float}
var _ghosts: Array = []         # where the beams will be in AHEAD seconds
var _last := &"off"
var _beam_nodes: Array = []
var _ghost_nodes: Array = []
var _rails: Array = []
var _rail_mat: StandardMaterial3D
var _beam_mat: StandardMaterial3D
var _core_mat: StandardMaterial3D
var _ghost_mat: ShaderMaterial
var _built := false

const GHOST_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec4 col : source_color = vec4(1.0, 0.08, 0.05, 0.85);
uniform float dash = 1.0;
uniform float amount = 1.0;
uniform float fill = 1.0;     // 0..1: dashes fill in solid from the emitter end (UV.x = 1: the quad faces away from it) toward the far end
uniform float rush = 0.0;     // 1 in the last moments of the tell: the whole line pulses fast
void fragment() {
	float dashed = step(0.5, fract(UV.x * dash));
	float solid = step(1.0 - UV.x, fill);
	float d = max(dashed * 0.55, solid);
	float pulse = mix(1.0, 0.55 + 0.45 * step(0.0, sin(TIME * 60.0)), rush);
	vec3 c = mix(col.rgb, vec3(1.0, 0.55, 0.3), solid * 0.6);
	ALBEDO = c;
	ALPHA = col.a * d * amount * pulse;
}
"""


static func gate(at: Vector3, p_heading: float, p_length: float, offset: float = 0.0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, p_overload: int = 0) -> LaserHazard:
	var h := _make(Kind.GATE, at, p_mode, p_overload)
	h.heading = p_heading
	h.length = p_length
	h.phase_offset = offset
	return h


static func sweeper(at: Vector3, p_low: bool, p_half: bool = false, p_start: float = 0.0,
		p_arm: float = ARM_DEFAULT, p_mode: Enums.Mode = Enums.Mode.NORMAL, p_overload: int = 0) -> LaserHazard:
	var h := _make(Kind.SWEEPER, at, p_mode, p_overload)
	h.low = p_low
	h.half = p_half
	h.start_angle = p_start
	h.arm = p_arm
	return h


static func tripwire(at: Vector3, p_heading: float, p_length: float) -> LaserHazard:
	var h := _make(Kind.TRIPWIRE, at)
	h.heading = p_heading
	h.length = p_length
	return h


## A security sweep for an ambush room centred on `at` (idle until `set_active(true)`).
static func security(p_kind: Kind, at: Vector3, room: Vector2, p_mode: Enums.Mode = Enums.Mode.NORMAL,
		p_overload: int = 0) -> LaserHazard:
	var h := _make(p_kind, at, p_mode, p_overload)
	h.size = room
	h.active = false
	return h


static func _make(p_kind: Kind, at: Vector3, p_mode: Enums.Mode = Enums.Mode.NORMAL, p_overload: int = 0) -> LaserHazard:
	var h := LaserHazard.new()
	h.kind = p_kind
	h.mode = p_mode
	h.overload = p_overload
	h.position = Vector3(at.x, 0, at.z)
	return h


func is_sweep() -> bool:
	return kind >= Kind.SCAN


func _ready() -> void:
	add_to_group("hazards")
	overload = maxi(overload, OverloadLadder.of(self))   # step 400
	_build()


func _physics_process(delta: float) -> void:
	advance(delta)


func _process(delta: float) -> void:
	_animate(delta)


# --- Timing -----------------------------------------------------------------------------------

## The quiet gap before a sweep's next rails light (so beams are at least SWEEP_REST apart).
func sweep_rest() -> float:
	return (SWEEP_REST_HARD if mode >= Enums.Mode.HARD else SWEEP_REST) * rest_mult


## Seconds a sweep's beam spends travelling.
func travel_time() -> float:
	match kind:
		Kind.SCAN, Kind.TWIN:
			return size.y / (SWEEP_SPEED * speed_mult)
		Kind.CROSS:
			return maxf(size.x, size.y) / (SWEEP_SPEED * speed_mult)
		Kind.RING:
			return ring_reach() / (SWEEP_SPEED * speed_mult)
		Kind.BOX:
			return maxf(minf(size.x, size.y) * 0.5 - BOX_INNER, 1.0) / (SWEEP_SPEED * speed_mult)
		_:
			return PI / (ROTOR_RATE * speed_mult)


func ring_reach() -> float:
	return size.length() * 0.5


## One full cycle of a sweep: rails, pass, gap (the gap is chosen so beam end → next beam start = rest).
func sweep_period() -> float:
	return SWEEP_WARN + travel_time() + maxf(sweep_rest() - SWEEP_WARN, 0.0)


func gate_dead() -> float:
	return GATE_DEAD * FloorHazard.dead_mult(mode)


func gate_period() -> float:
	return gate_dead() + GATE_WARN + GATE_LIVE


## "off", "warn", "live" or "idle" (tests, looks).
func look() -> StringName:
	if not active:
		return &"off"
	match kind:
		Kind.TRIPWIRE:
			return &"idle"
		Kind.GATE:
			var c := fmod(_t + phase_offset, gate_period())
			if c < gate_dead():
				return &"idle"
			return &"warn" if c < gate_dead() + GATE_WARN else &"live"
		Kind.SWEEPER:
			return &"live"
		_:
			var c2 := fmod(_t + phase_offset, sweep_period())
			if c2 < SWEEP_WARN:
				return &"warn"
			return &"live" if c2 < SWEEP_WARN + travel_time() else &"idle"


## The tell of the next pass: {"fill": 0..1 how far the floor line has filled in, "left": seconds until the
## beam fires}. A gate or a sweep's rails count down their warn; a beam already travelling is firing (fill 1).
func tell() -> Dictionary:
	if not active:
		return {"fill": 0.0, "left": 99.0}
	match kind:
		Kind.GATE:
			var c := fmod(_t + phase_offset, gate_period()) - gate_dead()
			if c >= 0.0 and c < GATE_WARN:
				return {"fill": c / GATE_WARN, "left": GATE_WARN - c}
		Kind.SWEEPER, Kind.TRIPWIRE:
			pass
		_:
			var c2 := fmod(_t + phase_offset, sweep_period())
			if c2 < SWEEP_WARN:
				return {"fill": c2 / SWEEP_WARN, "left": SWEEP_WARN - c2}
	return {"fill": 1.0, "left": 0.0}


func set_active(on: bool) -> void:
	if on == active:
		return
	active = on
	_t = 0.0
	_hit_cd.clear()
	_beams.clear()
	_ghosts.clear()
	_last = &"off"
	toggled.emit(on)


## Starts a gate's cycle at the top of its quiet gap, whatever its offset (step 411: a lockdown wakes gates near you).
func start_quiet() -> void:
	_t = gate_period() - phase_offset


## Switches every laser in `tree` carrying `tag`. Returns how many changed.
static func set_group_active(tree: SceneTree, p_tag: StringName, on: bool) -> int:
	var n := 0
	for h in tree.get_nodes_in_group("hazards"):
		if h is LaserHazard and h.tag == p_tag and h.active != on:
			h.set_active(on)
			n += 1
	return n


# --- Beams ------------------------------------------------------------------------------------

func _origin() -> Vector2:
	var p := global_position if is_inside_tree() else position
	return Vector2(p.x, p.z)


## The beams for a sweep at local time `t`: [{"a","b"} or {"c","r"}] (world x/z), live or not
## (a pass that has not started shows its start line). `live` reports whether `t` is in the pass.
func pose_at(t: float) -> Dictionary:
	var o := _origin()
	match kind:
		Kind.GATE:
			var c := fmod(t + phase_offset, gate_period())
			var dir := Vector2.from_angle(heading)
			return {"beams": [{"a": o, "b": o + dir * length}], "live": c >= gate_dead() + GATE_WARN}
		Kind.TRIPWIRE:
			var d := Vector2.from_angle(heading)
			return {"beams": [{"a": o, "b": o + d * length}], "live": true}
		Kind.SWEEPER:
			var ang := _sweeper_angle(t)
			return {"beams": [{"a": o, "b": o + Vector2.from_angle(ang) * arm}], "live": true}
	var period := sweep_period()
	var tt := t + phase_offset
	var c2 := fmod(tt, period)
	var n := int(floor(tt / period))
	var u := clampf((c2 - SWEEP_WARN) / travel_time(), 0.0, 1.0)
	var live := c2 >= SWEEP_WARN and c2 < SWEEP_WARN + travel_time()
	if n % 2 == 1 and kind != Kind.BOX:
		u = 1.0 - u   # a box only ever closes
	return {"beams": _sweep_beams(u), "live": live, "u": u, "pass": n}


func _sweeper_angle(t: float) -> float:
	var w := tip_speed * speed_mult / arm
	if half:
		# Half circle out and back at the same speed (a triangle wave over PI).
		var ph := fmod(t * w, 2.0 * PI)
		return start_angle + (ph if ph <= PI else 2.0 * PI - ph)
	return start_angle + t * w


## The beams of a sweep at travel fraction `u` (0..1): bars along z or x, a ring, a rotor.
func _sweep_beams(u: float) -> Array:
	var o := _origin()
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	var out: Array = []
	var z := o.y - hz + size.y * u
	var x := o.x - hx + size.x * u
	match kind:
		Kind.SCAN:
			out.append({"a": Vector2(o.x - hx, z), "b": Vector2(o.x + hx, z)})
		Kind.TWIN:
			var z2 := o.y + hz - size.y * u
			out.append({"a": Vector2(o.x - hx, z), "b": Vector2(o.x + hx, z)})
			out.append({"a": Vector2(o.x - hx, z2), "b": Vector2(o.x + hx, z2)})
		Kind.CROSS:
			out.append({"a": Vector2(o.x - hx, z), "b": Vector2(o.x + hx, z)})
			out.append({"a": Vector2(x, o.y - hz), "b": Vector2(x, o.y + hz)})
		Kind.RING:
			out.append({"c": o, "r": ring_reach() * u})
		Kind.ROTOR:
			out.append(_rotor_beam(u))
		Kind.ROTOR_BAR:
			out.append(_rotor_beam(u))
			out.append({"a": Vector2(o.x - hx, z), "b": Vector2(o.x + hx, z)})
		Kind.PAIR:
			out.append(_rotor_beam(u))
			out.append(_rotor_beam(u, PI * 0.5))
		Kind.BOX:
			var ex := hx - (hx - BOX_INNER) * u
			var ez := hz - (hz - BOX_INNER) * u
			out.append({"a": Vector2(o.x - ex, o.y - ez), "b": Vector2(o.x + ex, o.y - ez)})
			out.append({"a": Vector2(o.x - ex, o.y + ez), "b": Vector2(o.x + ex, o.y + ez)})
			out.append({"a": Vector2(o.x - ex, o.y - ez), "b": Vector2(o.x - ex, o.y + ez)})
			out.append({"a": Vector2(o.x + ex, o.y - ez), "b": Vector2(o.x + ex, o.y + ez)})
	return out


func _rotor_beam(u: float, extra := 0.0) -> Dictionary:
	var o := _origin()
	var ang := PI * u + extra
	var reach := ring_reach()
	var d := Vector2.from_angle(ang)
	return {"a": o - d * reach, "b": o + d * reach}


func _sample(t: float) -> Array:
	var pose := pose_at(t)
	return pose["beams"] if pose["live"] else []


## Is `feet` (a player's feet position) in a beam right now? The beam's thickness plus the body's
## half width must overlap, and a low beam only counts while the feet are below its height.
func beam_hits(beam: Dictionary, feet: Vector3) -> bool:
	var top := LOW_H if (low or (is_sweep() and kind != Kind.GATE) or kind == Kind.TRIPWIRE) else TALL_H
	if kind == Kind.GATE or (kind == Kind.SWEEPER and not low):
		top = TALL_H
	if feet.y >= top:
		return false
	var pt := Vector2(feet.x, feet.z)
	var reach := BEAM_W * 0.5 + BODY_R
	if beam.has("r"):
		return absf(pt.distance_to(beam["c"]) - float(beam["r"])) <= reach
	return _seg_dist(pt, beam["a"], beam["b"]) <= reach


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.0001:
		return p.distance_to(a)
	var k := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * k)


## How long a body is inside a bar moving at `speed`: (thickness + body width) / speed.
static func overlap_seconds(speed: float) -> float:
	return (BEAM_W + 2.0 * BODY_R) / speed


## A low beam's turn speed at distance `r` from its emitter (m/s).
func crossing_speed(r: float) -> float:
	return tip_speed * speed_mult / arm * r


## The nearest an arm may cross the route and still keep MIN_CROSS_SPEED.
func min_route_radius() -> float:
	return MIN_CROSS_SPEED / (tip_speed * speed_mult / arm)


# --- Play -------------------------------------------------------------------------------------

func advance(delta: float, players = null) -> void:
	if not active:
		return
	_t += delta
	for id in _hit_cd.keys():
		_hit_cd[id] = _hit_cd[id] - delta
	var pose := pose_at(_t)
	_beams = pose["beams"] if pose["live"] else []
	var warm: bool = kind != Kind.TRIPWIRE and (pose["live"] or look() == &"warn")
	var soon := pose_at(_t + AHEAD)
	_ghosts = soon["beams"] if warm and (soon["live"] or look() == &"warn") else []
	_sound_phase()
	var pool: Array = players if players != null else \
		(get_tree().get_nodes_in_group("players") if is_inside_tree() else [])
	for p in pool:
		if not (p is PlayerController) or p.is_dead():
			continue
		var feet: Vector3 = p.global_position if p.is_inside_tree() else p.position
		var id: int = p.get_instance_id()
		if _hit_cd.get(id, 0.0) > 0.0:
			continue
		for b in _beams:
			if beam_hits(b, feet):
				if kind == Kind.TRIPWIRE:
					_trip(p, id)
				elif _graced(p):
					pass
				else:
					_hit_cd[id] = HIT_AGAIN
					_hurt(p)
				break


## Step 222: is the point `p` (world x/z) within `pad` m of a beam that is live, or will be within ~1.4 s
## (a gate's warn line, a sweep about to pass)? The Cablestalker's drag stops short of such a spot, so a
## cable never leaves you inside a live laser.
func danger_near(p: Vector2, pad: float) -> bool:
	if not active or kind == Kind.TRIPWIRE:
		return false
	var warn := look() == &"warn"
	for dt in [0.0, AHEAD, 1.4]:
		var pose := pose_at(_t + dt)
		if not (pose["live"] or warn):
			continue
		for b in pose["beams"]:
			var d: float = absf(p.distance_to(b["c"]) - float(b["r"])) if b.has("r") else _seg_dist(p, b["a"], b["b"])
			if d <= pad + BEAM_W * 0.5:
				return true
	return false


## Where on `p`'s nearest beam line a cable could drag toward: the closest point of the beams `pose_at(_t)`
## shows (live or not); Vector2.INF when the hazard has none or is off.
func nearest_beam_point(p: Vector2) -> Vector2:
	if not active or kind == Kind.TRIPWIRE:
		return Vector2.INF
	var best := Vector2.INF
	var bd := INF
	for b in pose_at(_t)["beams"]:
		var q: Vector2
		if b.has("r"):
			var d: Vector2 = p - b["c"]
			q = b["c"] + (d.normalized() if d.length() > 0.01 else Vector2.RIGHT) * float(b["r"])
		else:
			var ab: Vector2 = b["b"] - b["a"]
			var k := clampf((p - b["a"]).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
			q = b["a"] + ab * k
		if p.distance_to(q) < bd:
			bd = p.distance_to(q)
			best = q
	return best


## Jolted or Bound players cannot jump, so a beam skips them (rooted by a Bind, staggered by Shock).
static func _graced(p: PlayerController) -> bool:
	return p.is_jolted() or p.statuses.rooted()


func _trip(p: PlayerController, id: int) -> void:
	if broken:
		return
	_hit_cd[id] = 3.0
	trips += 1
	tripped.emit(p)
	_sound("shock_crackle", -4.0)


func share() -> float:
	return GATE_SHARE if kind in [Kind.GATE, Kind.SWEEPER] else SWEEP_SHARE


## One hit: a share of max HP cut by Fire resistance, never lethal from above FLOOR_SAFE_HP, plus Burn.
func _hurt(p: PlayerController) -> void:
	if flat_share > 0.0:
		p.receive({"damage": p.max_hp * flat_share, "crit": false, "blocked": false, "dot": false, "telegraphed": true, "hazard": true})
		hits += 1
		hurt.emit(p, p.max_hp * flat_share)
		_sound("shock_zap", -2.0)
		return
	var dmg := FloorHazard.damage_for(p, share() * FloorHazard.share_mult(mode, overload), Enums.Element.FIRE)
	dmg *= p.laser_taken_mult()   # step 223: the Insulated perk halves the first hit every 8 s
	if p.hp > p.max_hp * FLOOR_SAFE_HP:
		dmg = minf(dmg, p.hp - 1.0)
	p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false,
		"telegraphed": true, "hazard": true})
	p.apply_status(Enums.Status.BURN, dmg)
	hits += 1
	hurt.emit(p, dmg)
	_sound("shock_zap", -2.0)


func _sound_phase() -> void:
	var l := look()
	if l == _last:
		return
	_last = l
	match l:
		&"warn":
			_sound("laser_charge", -3.0)
		&"live":
			if kind == Kind.GATE:
				_sound("shock_zap", -3.0)


func _sound(sound: String, db: float) -> void:
	if is_inside_tree():
		Sfx.play(sound, global_position + Vector3(0, 0.5, 0), db)


## Minimap shape kind.
func map_kind() -> String:
	return "tripwire" if kind == Kind.TRIPWIRE else "laser"


## The floor rectangle the hazard occupies on the map: (centre, size).
func footprint() -> Rect2:
	var o := _origin()
	match kind:
		Kind.GATE, Kind.TRIPWIRE:
			var e := o + Vector2.from_angle(heading) * length
			var r := Rect2(o, Vector2.ZERO).expand(e)
			return r.grow(1.0)
		Kind.SWEEPER:
			return Rect2(o - Vector2(arm, arm), Vector2(arm, arm) * 2.0)
		_:
			return Rect2(o - size * 0.5, size)


# --- Look -------------------------------------------------------------------------------------

func _build() -> void:
	if _built:
		return
	_built = true
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.albedo_color = Color(1.0, 0.25, 0.12)
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_core_mat = StandardMaterial3D.new()
	_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_core_mat.albedo_color = Color(1.0, 0.95, 0.85)
	_core_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var sh := Shader.new()
	sh.code = GHOST_SHADER
	_ghost_mat = ShaderMaterial.new()
	_ghost_mat.shader = sh
	_rail_mat = StandardMaterial3D.new()
	_rail_mat.albedo_color = Color(0.25, 0.27, 0.3)
	_rail_mat.emission_enabled = true
	_rail_mat.emission = Color(1.0, 0.1, 0.05)
	_rail_mat.emission_energy_multiplier = 0.0
	_build_posts()
	_animate(0.0)


func _post(at: Vector3, p_size: Vector3 = Vector3(0.35, 1.2, 0.35)) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = p_size
	m.mesh = b
	m.material_override = _rail_mat
	m.position = at + Vector3(0, p_size.y * 0.5, 0)
	add_child(m)
	_rails.append(m)


## Emitter posts and rails: lit by the warning (a shape you can see: posts and a strip, never only colour).
func _build_posts() -> void:
	var o := Vector3.ZERO
	match kind:
		Kind.GATE, Kind.TRIPWIRE:
			var d := Vector2.from_angle(heading) * length
			_post(o)
			_post(Vector3(d.x, 0, d.y))
		Kind.SWEEPER:
			_post(o, Vector3(0.6, 0.9, 0.6))
		_:
			var hx := size.x * 0.5
			var hz := size.y * 0.5
			# Rails along the walls the beams ride on, and a hub for rings and rotors.
			for s in [-1.0, 1.0]:
				_post(Vector3(s * hx, 0, 0), Vector3(0.25, 0.3, size.y))
				if kind in [Kind.CROSS, Kind.TWIN, Kind.SCAN, Kind.ROTOR_BAR, Kind.BOX]:
					_post(Vector3(0, 0, s * hz), Vector3(size.x, 0.3, 0.25))
			if kind in [Kind.RING, Kind.ROTOR, Kind.ROTOR_BAR, Kind.PAIR]:
				_post(o, Vector3(0.7, 0.6, 0.7))


func _place_seg(m: MeshInstance3D, beam: Dictionary, y: float, thick: float, ghost: bool) -> void:
	var a: Vector2 = beam["a"] if beam.has("a") else Vector2.ZERO
	var b: Vector2 = beam["b"] if beam.has("b") else Vector2.ZERO
	var mid := (a + b) * 0.5
	var l := maxf(a.distance_to(b), 0.01)
	var origin := _origin()
	m.visible = true
	m.position = Vector3(mid.x - origin.x, y, mid.y - origin.y)
	m.rotation = Vector3(0, -(b - a).angle(), 0)
	if ghost:
		(m.mesh as QuadMesh).size = Vector2(l, 0.22)
		(_ghost_mat).set_shader_parameter("dash", l * 1.4)
		m.position.y = 0.04
	else:
		(m.mesh as BoxMesh).size = Vector3(l, thick, thick)
		if m.get_child_count() > 0:
			var core := m.get_child(0) as MeshInstance3D
			(core.mesh as BoxMesh).size = Vector3(l, minf(thick * 0.35, 0.07), minf(thick * 0.35, 0.07))


func _beam_y() -> float:
	return LOW_H if (low or (is_sweep() and kind != Kind.GATE) or kind == Kind.TRIPWIRE) else 1.1


func _animate(_delta: float) -> void:
	if not _built:
		return
	# Beams
	var tall := kind == Kind.GATE or (kind == Kind.SWEEPER and not low)
	var y := _beam_y()
	var thick := BEAM_W if not tall else 0.9
	var live_beams: Array = _beams if kind != Kind.TRIPWIRE else pose_at(_t)["beams"]
	var n := live_beams.size()
	while _beam_nodes.size() < n:
		_beam_nodes.append(_make_beam())
	for i in _beam_nodes.size():
		var m: MeshInstance3D = _beam_nodes[i]
		if i >= n:
			m.visible = false
			continue
		var b: Dictionary = live_beams[i]
		if b.has("r"):
			_place_ring(m, b, y)
		else:
			_beam_mat.albedo_color = Color(1.0, 0.8, 0.25) if kind == Kind.TRIPWIRE else Color(1.0, 0.25, 0.12)
			m.mesh = m.mesh if m.mesh is BoxMesh else BoxMesh.new()
			_place_seg(m, b, y, (0.05 if kind == Kind.TRIPWIRE else thick), false)
	# Ghost lines (where the beam will be): the dashed red floor line that fills in solid as the beam charges.
	var tl := tell()
	_ghost_mat.set_shader_parameter("fill", float(tl["fill"]))
	_ghost_mat.set_shader_parameter("rush", 1.0 if (float(tl["fill"]) < 1.0 and float(tl["left"]) < RUSH_TIME) else 0.0)
	var g := _ghosts.size() if active else 0
	while _ghost_nodes.size() < g:
		_ghost_nodes.append(_make_ghost())
	for i in _ghost_nodes.size():
		var m2: MeshInstance3D = _ghost_nodes[i]
		if i >= g:
			m2.visible = false
			continue
		var gb: Dictionary = _ghosts[i]
		if gb.has("r"):
			_place_ring(m2, gb, 0.04)
		else:
			_place_seg(m2, gb, 0.04, 0.2, true)
	# Rails glow while a pass is coming or running.
	var l := look()
	_rail_mat.emission_energy_multiplier = 1.4 if l == &"live" else (0.8 if l == &"warn" else 0.0)


func _make_beam() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	m.material_override = _beam_mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	# A white-hot core inside the glow: the live beam never looks like the red dashed warning.
	var core := MeshInstance3D.new()
	core.mesh = BoxMesh.new()
	core.material_override = _core_mat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(core)
	add_child(m)
	return m


func _make_ghost() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.orientation = PlaneMesh.FACE_Y
	m.mesh = q
	m.material_override = _ghost_mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	add_child(m)
	return m


func _place_ring(m: MeshInstance3D, beam: Dictionary, y: float) -> void:
	var r := maxf(float(beam["r"]), 0.05)
	if not (m.mesh is TorusMesh):
		var t := TorusMesh.new()
		t.inner_radius = 0.97
		t.outer_radius = 1.0
		m.mesh = t
	m.visible = true
	m.position = Vector3(0, y, 0)
	m.rotation = Vector3.ZERO
	m.scale = Vector3(r, 1.0, r)
