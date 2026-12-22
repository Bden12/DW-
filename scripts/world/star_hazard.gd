class_name StarHazard
extends Node3D
## Region 4's Star set and the field's sky hazards (GDD 14 "Star / constellation"; plan row R4-12; Thunder). One rulebook
## with the Moon set: warn before it hurts, players only, a share of max HP cut by Thunder resistance, never the killing
## blow from above FLOOR_SAFE_HP, Hard shortens only the quiet part, a map shape that is not a colour alone.
##   STAR     a falling star: a red impact ring closes for 1.2 s, it lands (14% and Shock), and the crater is a
##            StarAnchor for 6 s (the Starhook can grab it): the hazard pays you back with a way across.
##   LINES    star nodes joined by lines that go live in sequence with laser-gate timing (0.7 s warn, 1.0 s live).
##            A low line (0.5 m) can be jumped; a Starhook hit or any blow breaks a node and its lines go dark.
##   GAP      a gap in the cloud sea: fall in and you return to the last safe ground for 8% max HP (plan decision D10).
##   UPDRAFT  a column of rising air that lifts you 6 m (movement only; a courses' height budget counts on it).
## Map shapes: "starfall", "constellation", "cloudgap", "updraft".

signal hurt(player: PlayerController, amount: float)
signal fell(player: PlayerController)
signal node_broken(index: int)

enum Kind { STAR, LINES, GAP, UPDRAFT }

# Falling star
const STAR_REST := 2.5
const STAR_WARN := 1.2          # the red ring closes this long, then it lands
const STAR_IMPACT := 0.3        # the burst window: a body inside takes the hit
const STAR_RADIUS := 2.5
const STAR_SHARE := 0.14
const CRATER_TIME := 6.0        # the crater is a Starhook anchor this long
const CRATER_LIFT := 2.2        # the anchor's height over the crater (the hook hangs you 1.6 m below it)
# Constellation lines
const LINE_DEAD := LaserHazard.GATE_DEAD
const LINE_WARN := LaserHazard.GATE_WARN
const LINE_LIVE := LaserHazard.GATE_LIVE
const LINE_SHARE := 0.12
const LINE_LOW_H := LaserHazard.LOW_H
const LINE_TALL_H := LaserHazard.TALL_H
const LINE_W := LaserHazard.BEAM_W
const NODE_LIFT := 2.2          # each node carries a hook anchor this high
# Cloud gap and updraft
const GAP_FALL := 2.0           # metres under the rim before you count as fallen
const FALL_SHARE := 0.08        # plan decision D10
const UPDRAFT_RADIUS := 1.6
const UPDRAFT_RISE := 6.0       # metres: the peak of the lift
const UPDRAFT_AGAIN := 1.2      # a body is lifted again no sooner than this
const FLOOR_SAFE_HP := 0.15

var kind: Kind = Kind.STAR
var mode: Enums.Mode = Enums.Mode.NORMAL
var overload := 0
var size := Vector2(6, 6)       # GAP: the footprint
var phase_offset := 0.0
var rest_mult := 1.0
var active := true
var low := true                 # LINES: a low line (jumpable) or a tall one
var tag: StringName = &""
var hits := 0
var falls := 0
var enemy_falls := 0   # enemies the sea gave back (step 345)
var lifts := 0
var nodes: Array = []           # LINES: StarNode children
var node_points: Array[Vector3] = []   # LINES: node offsets from the hazard's position
var pairs: Array = []           # LINES: [i, j] segment pairs, live one after the other
var anchor: StarAnchor          # STAR: the crater's anchor
var node_anchors: Array = []    # LINES: one anchor per node, so the hook can break it

var _t := 0.0
var _hit := {}
var _lift_at := {}              # UPDRAFT: player id -> seconds left before it can lift them again
var _safe := {}
var _last := &"off"
var _star: MeshInstance3D
var _ring: MeshInstance3D
var _crater: MeshInstance3D
var _beams: Array = []
var _beam_mat: StandardMaterial3D
var _col: MeshInstance3D
var _built := false


static func star(at: Vector3, offset: float = 0.0, p_mode: Enums.Mode = Enums.Mode.NORMAL, p_overload: int = 0) -> StarHazard:
	return _make(Kind.STAR, at, Vector2.ONE * STAR_RADIUS * 2.0, offset, p_mode, p_overload)


## A constellation: `points` (world, on the floor) are the nodes, joined in order (`closed` joins the last to the first).
static func lines(points: Array, p_low: bool = true, closed: bool = false, offset: float = 0.0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, p_overload: int = 0) -> StarHazard:
	var c := Vector3.ZERO
	for p in points:
		c += p
	c /= maxf(points.size(), 1)
	var h := _make(Kind.LINES, c, Vector2(4, 4), offset, p_mode, p_overload)
	h.low = p_low
	for p in points:
		h.node_points.append(p - c)
	for i in points.size() - 1:
		h.pairs.append([i, i + 1])
	if closed and points.size() > 2:
		h.pairs.append([points.size() - 1, 0])
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in h.node_points:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.z))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.z))
	h.size = (hi - lo) + Vector2.ONE * 2.0
	return h


static func gap(at: Vector3, p_size: Vector2) -> StarHazard:
	return _make(Kind.GAP, at, p_size, 0.0, Enums.Mode.NORMAL, 0)


static func updraft(at: Vector3) -> StarHazard:
	return _make(Kind.UPDRAFT, at, Vector2.ONE * UPDRAFT_RADIUS * 2.0, 0.0, Enums.Mode.NORMAL, 0)


static func _make(p_kind: Kind, at: Vector3, p_size: Vector2, offset: float, p_mode: Enums.Mode, p_overload: int) -> StarHazard:
	var h := StarHazard.new()
	h.kind = p_kind
	h.size = p_size
	h.phase_offset = offset
	h.mode = p_mode
	h.overload = p_overload
	h.position = at
	return h


func _ready() -> void:
	add_to_group("hazards")
	overload = maxi(overload, OverloadLadder.of(self))   # step 400
	_build()


func _physics_process(delta: float) -> void:
	advance(delta)


func _process(delta: float) -> void:
	_animate(delta)


# --- Timing -----------------------------------------------------------------------------------

func _dead() -> float:
	return FloorHazard.dead_mult(mode) * rest_mult   # only the quiet part shortens on Hard


func star_period() -> float:
	return STAR_REST * _dead() + STAR_WARN + CRATER_TIME


func lines_period() -> float:
	return LINE_DEAD * _dead() + pairs.size() * (LINE_WARN + LINE_LIVE)


func period() -> float:
	match kind:
		Kind.STAR:
			return star_period()
		Kind.LINES:
			return lines_period()
	return 1.0


func _cycle() -> Dictionary:
	var per := period()
	var u := _t + phase_offset
	return {"u": fposmod(u, per), "n": int(floorf(u / per))}


## STAR: idle (quiet, or the crater's anchor time), warn (the ring closes), live (the impact burst).
## LINES: the worst of its segments.
func look() -> StringName:
	if not active:
		return &"off"
	var u: float = _cycle().u
	match kind:
		Kind.STAR:
			var land := STAR_REST * _dead() + STAR_WARN
			if u < land - STAR_WARN:
				return &"idle"
			if u < land:
				return &"warn"
			return &"live" if u < land + STAR_IMPACT else &"idle"
		Kind.LINES:
			var best := &"idle"
			for k in pairs.size():
				var l := line_look(k)
				if l == &"live":
					return l
				if l == &"warn":
					best = l
			return best
	return &"idle"


## One segment's state: it tells for LINE_WARN, goes live for LINE_LIVE, one after the other; dark when a node is gone.
func line_look(k: int) -> StringName:
	if not active or k >= pairs.size() or line_dark(k):
		return &"off"
	var u: float = _cycle().u - LINE_DEAD * _dead() - float(k) * (LINE_WARN + LINE_LIVE)
	if u < 0.0 or u >= LINE_WARN + LINE_LIVE:
		return &"idle"
	return &"warn" if u < LINE_WARN else &"live"


func line_dark(k: int) -> bool:
	var pr: Array = pairs[k]
	for i in pr:
		if i < nodes.size() and (not is_instance_valid(nodes[i]) or nodes[i].is_broken):
			return true
	return false


## The crater anchor is grabbable now (STAR): from the landing until CRATER_TIME later.
func crater_open() -> bool:
	if kind != Kind.STAR or not active:
		return false
	var u: float = _cycle().u
	var land := STAR_REST * _dead() + STAR_WARN
	return u >= land and u < land + CRATER_TIME


## The star's descent now, 0 (high, far) to 1 (landed).
func fall_progress() -> float:
	var u: float = _cycle().u - STAR_REST * _dead()
	return clampf(u / STAR_WARN, 0.0, 1.0)


## A low line's height and a tall one's.
func line_height() -> float:
	return LINE_LOW_H if low else LINE_TALL_H


## Peak height of a lift launched at `vy` with the real jump gravity (apex hang and fast fall included).
static func lift_peak(vy: float, dt: float = 1.0 / 240.0) -> float:
	var y := 0.0
	var v := vy
	var top := 0.0
	while v > 0.0:
		v -= MoveFeel.gravity(PlayerController.GRAVITY, v, true) * dt
		y += v * dt
		top = maxf(top, y)
	return top


## The launch speed that peaks at UPDRAFT_RISE metres.
static func lift_speed() -> float:
	var lo := 1.0
	var hi := 40.0
	for _i in 30:
		var mid := (lo + hi) * 0.5
		if lift_peak(mid) < UPDRAFT_RISE:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


# --- Play -------------------------------------------------------------------------------------

func set_active(on: bool) -> void:
	active = on
	_sync_anchors()


func advance(delta: float, players = null) -> void:
	if not active:
		return
	_t += delta
	_sound_phase()
	_sync_anchors()
	var pool: Array = players if players != null else \
		(get_tree().get_nodes_in_group("players") if is_inside_tree() else [])
	var mid: Vector3 = global_position if is_inside_tree() else position
	for id in _lift_at.keys():
		_lift_at[id] -= delta
	for p in pool:
		if not (p is PlayerController) or p.is_dead():
			continue
		var feet: Vector3 = p.global_position if p.is_inside_tree() else p.position
		match kind:
			Kind.STAR:
				_star_on(p, feet - mid)
			Kind.LINES:
				_lines_on(p, feet, mid)
			Kind.GAP:
				_gap_on(p, feet, mid)
			Kind.UPDRAFT:
				_updraft_on(p, feet - mid)
	if kind == Kind.GAP and is_inside_tree():
		_gap_enemies(mid)


## Step 345: an enemy that walks or is shoved off an isle sinks into the cloud sea the same way (no isle has a wall).
## It would fall for ever, out of reach and never down; the sky puts it back where it stood, as it does you.
func _gap_enemies(mid: Vector3) -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and not e.is_dead() and e.global_position.y < mid.y - GAP_FALL and _in_rect(e.global_position, mid, 1.5):
			e.sky_return()
			enemy_falls += 1


func _graced(p: PlayerController) -> bool:
	return p.is_jolted() or p.statuses.rooted()


func _star_on(p: PlayerController, rel: Vector3) -> void:
	if look() != &"live":
		return
	var id := p.get_instance_id()
	var n: int = _cycle().n
	if _hit.get(id, -1) == n:
		return
	if Vector2(rel.x, rel.z).length() <= STAR_RADIUS and absf(rel.y) < 3.0:
		_hit[id] = n
		_hurt(p, STAR_SHARE)


func _lines_on(p: PlayerController, feet: Vector3, mid: Vector3) -> void:
	var id := p.get_instance_id()
	var n: int = _cycle().n
	for k in pairs.size():
		if line_look(k) != &"live":
			continue
		if _hit.get(id, -1) == n or _graced(p):
			return
		var pr: Array = pairs[k]
		var a: Vector3 = mid + node_points[pr[0]]
		var b: Vector3 = mid + node_points[pr[1]]
		if feet.y - a.y >= line_height():
			continue   # a low line: feet above it clear it
		var reach := LINE_W * 0.5 + LaserHazard.BODY_R
		if _seg_dist(Vector2(feet.x, feet.z), Vector2(a.x, a.z), Vector2(b.x, b.z)) <= reach:
			_hit[id] = n
			_hurt(p, LINE_SHARE, true)
			return


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _gap_on(p: PlayerController, feet: Vector3, mid: Vector3) -> void:
	var id := p.get_instance_id()
	if p.is_on_floor() and not _in_rect(feet, mid, 0.4):
		if _in_rect(feet, mid, 3.0) and FallReturn.stays(get_tree() if is_inside_tree() else null, feet):
			_safe[id] = feet
	elif feet.y < mid.y - GAP_FALL and _in_rect(feet, mid, 1.5):
		var hole := Rect2(Vector2(mid.x, mid.z) - size * 0.5, size)
		var back: Vector3 = FallReturn.inward(_safe[id], hole) if _safe.has(id) else mid + Vector3(-size.x * 0.5 - 1.0, 0.1, 0)
		falls += 1
		FallReturn.put(p, back)
		_hurt(p, FALL_SHARE)
		fell.emit(p)
		_sound("star_updraft", -8.0)


func _in_rect(feet: Vector3, mid: Vector3, pad: float) -> bool:
	return absf(feet.x - mid.x) <= size.x * 0.5 + pad and absf(feet.z - mid.z) <= size.y * 0.5 + pad \
		and absf(feet.y - mid.y) < 8.0


func _updraft_on(p: PlayerController, rel: Vector3) -> void:
	if Vector2(rel.x, rel.z).length() > UPDRAFT_RADIUS or rel.y < -0.5 or rel.y > UPDRAFT_RISE:
		return
	var id := p.get_instance_id()
	if _lift_at.get(id, 0.0) > 0.0 or p.is_hooked():
		return
	_lift_at[id] = UPDRAFT_AGAIN
	lifts += 1
	p.launch(lift_speed())
	_sound("star_updraft", -2.0)


## A share of max HP cut by Thunder resistance; never the killing blow from above FLOOR_SAFE_HP.
func _hurt(p: PlayerController, share: float, line: bool = false) -> void:
	var dmg := FloorHazard.damage_for(p, share * FloorHazard.share_mult(mode, overload), Enums.Element.THUNDER)
	if p.hp > p.max_hp * FLOOR_SAFE_HP:
		dmg = minf(dmg, p.hp - 1.0)
	p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false,
		"telegraphed": true, "hazard": true})
	p.apply_status(Enums.Status.SHOCK, dmg)
	hits += 1
	hurt.emit(p, dmg)
	if line:
		_sound("constellation_zap", -2.0)


## A node broke (a blow or the Starhook's grab): its lines go dark.
func break_node(i: int) -> void:
	if i < 0 or i >= nodes.size() or not is_instance_valid(nodes[i]):
		return
	nodes[i].break_down()
	node_broken.emit(i)


## Sync the crater anchor and break the node a Starhook player has grabbed.
func _sync_anchors() -> void:
	if anchor:
		anchor.active = crater_open() and active
	for i in node_anchors.size():
		var a: StarAnchor = node_anchors[i]
		if a and is_instance_valid(a):
			a.active = active and i < nodes.size() and is_instance_valid(nodes[i]) and not nodes[i].is_broken
	if kind == Kind.LINES and is_inside_tree():
		for p in get_tree().get_nodes_in_group("players"):
			if p is PlayerController and p.hook_anchor() != null:
				var at: int = node_anchors.find(p.hook_anchor())
				if at >= 0:
					break_node(at)


func covers(p: Vector3) -> bool:
	var r := footprint()
	return r.has_point(Vector2(p.x, p.z))


## Seconds until the next live moment (the host's bots wait): the impact, or the first line.
func seconds_until_live() -> float:
	var u: float = _cycle().u
	var start := 0.0
	match kind:
		Kind.STAR:
			start = STAR_REST * _dead() + STAR_WARN
		Kind.LINES:
			start = LINE_DEAD * _dead() + LINE_WARN
		_:
			return INF
	return fposmod(start - u, period())


func _sound_phase() -> void:
	var l := look()
	if l == _last:
		return
	_last = l
	if kind == Kind.STAR:
		if l == &"warn":
			_sound("star_fall", -2.0)
		elif l == &"live":
			_sound("star_crash", -1.0)
	elif kind == Kind.LINES and l == &"warn":
		_sound("star_node_charge", -4.0)


func _sound(sound: String, db: float) -> void:
	if is_inside_tree():
		Sfx.play(sound, global_position + Vector3(0, 0.4, 0), db)


func map_kind() -> String:
	return ["starfall", "constellation", "cloudgap", "updraft"][kind]


func footprint() -> Rect2:
	var c := Vector2(position.x, position.z)
	if is_inside_tree():
		c = Vector2(global_position.x, global_position.z)
	match kind:
		Kind.STAR:
			return Rect2(c - Vector2.ONE * STAR_RADIUS, Vector2.ONE * STAR_RADIUS * 2.0)
		Kind.UPDRAFT:
			return Rect2(c - Vector2.ONE * UPDRAFT_RADIUS, Vector2.ONE * UPDRAFT_RADIUS * 2.0)
	return Rect2(c - size * 0.5, size)


# --- Look -------------------------------------------------------------------------------------

const GOLD := Color(1.0, 0.92, 0.55)        # starlight: warm white-gold, never red (red is the warning only)
const LINE_HOT := Color(1.0, 0.24, 0.16)    # a live constellation line
const AIR := Color(0.7, 0.92, 1.0)          # the updraft's rising air: cool and friendly


func _build() -> void:
	if _built:
		return
	_built = true
	match kind:
		Kind.STAR:
			_ring = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CLOSING, Vector2(STAR_RADIUS, 0), GroundFx.DANGER,
				Color(GroundFx.DANGER, 0.0), 0.14, 0.05)
			_ring.visible = false
			add_child(_ring)
			_crater = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.STAIN, Vector2(STAR_RADIUS * 0.7, 0),
				Color(0.12, 0.1, 0.06, 0.9), Color(GOLD, 0.25), 0.1, 0.03)
			_crater.visible = false
			add_child(_crater)
			_star = _glow_ball(0.6)
			add_child(_star)
			anchor = StarAnchor.new()
			anchor.position.y = CRATER_LIFT
			anchor.active = false
			add_child(anchor)
		Kind.LINES:
			_beam_mat = StandardMaterial3D.new()
			_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_beam_mat.albedo_color = Color(GOLD, 0.2)
			for i in node_points.size():
				var nd := StarNode.new()
				nd.position = node_points[i]
				add_child(nd)
				nodes.append(nd)
				var a := StarAnchor.new()
				a.position = node_points[i] + Vector3(0, NODE_LIFT, 0)
				add_child(a)
				node_anchors.append(a)
			for k in pairs.size():
				var m := MeshInstance3D.new()
				m.mesh = BoxMesh.new()
				m.material_override = _beam_mat.duplicate()
				add_child(m)
				_beams.append(m)
		Kind.GAP:
			add_child(GroundFx.decal(GroundFx.Shape.RECT, GroundFx.Mode.CRAWL, size * 0.5, AIR, Color(AIR, 0.08), 0.1, 0.02))
		Kind.UPDRAFT:
			add_child(GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CRAWL, Vector2(UPDRAFT_RADIUS, 0), AIR,
				Color(AIR, 0.12), 0.1, 0.02))
			_col = MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = UPDRAFT_RADIUS * 0.8
			cm.bottom_radius = UPDRAFT_RADIUS
			cm.height = UPDRAFT_RISE
			cm.cap_top = false
			cm.cap_bottom = false
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color(AIR, 0.16)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			cm.material = mat
			_col.mesh = cm
			_col.position.y = UPDRAFT_RISE * 0.5
			add_child(_col)
	_sync_anchors()
	_animate(0.0)


func _glow_ball(r: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = GOLD
	mat.emission_enabled = true
	mat.emission = GOLD
	mat.emission_energy_multiplier = 2.5
	m.mesh = s
	m.material_override = mat
	return m


func _animate(_delta: float) -> void:
	if not _built:
		return
	var l := look()
	var tick := Time.get_ticks_msec() * 0.001
	match kind:
		Kind.STAR:
			var u: float = _cycle().u
			var land := STAR_REST * _dead() + STAR_WARN
			_ring.visible = l == &"warn"
			if l == &"warn":
				GroundFx.set_param(_ring, &"progress", fall_progress())
			_star.visible = l == &"warn" or l == &"live"
			_star.position.y = lerpf(14.0, 0.5, fall_progress() * fall_progress())
			_crater.visible = u >= land
		Kind.LINES:
			var mid := Vector3.ZERO
			for k in pairs.size():
				var m: MeshInstance3D = _beams[k]
				var ll := line_look(k)
				var pr: Array = pairs[k]
				# Step 386: a line hangs where it hurts. A low one runs just under the height your feet must clear, a tall one at
				# the chest (it was drawn at 0.7 m whatever it was, so a clean jump over a low line looked like a hit).
				var y := LINE_LOW_H - 0.12 if low else 1.0
				var a: Vector3 = node_points[pr[0]] + Vector3(0, y, 0)
				var b: Vector3 = node_points[pr[1]] + Vector3(0, y, 0)
				var thick := 0.05
				var col := Color(GOLD, 0.2)
				if ll == &"warn":   # thin red flicker: width and flicker say it too, not the colour alone
					thick = 0.07
					col = Color(GroundFx.DANGER, 0.9 if int(tick * 12.0) % 2 == 0 else 0.3)
				elif ll == &"live":
					thick = LINE_W * 2.0
					col = LINE_HOT if int(tick * 20.0) % 3 != 0 else LINE_HOT.lightened(0.2)   # live lines are red (the Star palette)
				m.visible = ll != &"off"
				(m.material_override as StandardMaterial3D).albedo_color = col
				m.mesh.size = Vector3(thick, thick, (b - a).length())
				var dir := b - a
				var turned := Basis.looking_at(dir.normalized(), Vector3.UP) if dir.length() > 0.01 else Basis()
				m.transform = Transform3D(turned, mid + (a + b) * 0.5)
		Kind.UPDRAFT:
			_col.rotation.y = tick * 0.6


## A gallery pose: freeze at look `state` ("idle", "warn", "live").
func pose(state: String) -> void:
	set_physics_process(false)
	match kind:
		Kind.STAR:
			var rest := STAR_REST
			_t = {"idle": 0.5, "warn": rest + STAR_WARN * 0.6, "live": rest + STAR_WARN + 0.1}.get(state, 0.5)
		Kind.LINES:
			_t = {"idle": 0.5, "warn": LINE_DEAD + LINE_WARN * 0.5, "live": LINE_DEAD + LINE_WARN + 0.3}.get(state, 0.5)
	_sync_anchors()
	_animate(0.0)
