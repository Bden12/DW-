class_name SunHazard
extends Node3D
## Region 4's Sun set (GDD 14 "Sun / light"; plan row R4-10; Fire). Three hazards, one rulebook: they warn before they
## hurt, hurt players only, and a Fire resistance cuts what they take.
##   BEAM   a light line from a sun-eye that reflects off SunMirrors (the Sunlens' mirrors). A red dashed line shows the
##          whole path on the floor 0.7 s ahead, then the light fires; 12% of max HP and Burn. `turning` mirrors step one notch each
##          cycle. A puzzle's eye sets `guide`: a faint gold line always shows where its light would run, so a mirror answers at once.
##   GLARE  a sunlit patch: 1.5 s inside heats you (a rising shimmer and a hum), then Burn stacks every second you stay.
##          Shade (`shades`) is safe and cools you; so is leaving.
##   FLARE  an erupting point: a red closing ring for 1.0 s, then a burst (radius 2.5 m); 10% of max HP and Burn.
## Map shapes: "sunbeam" (rays), "glare" (a sun: ring and ticks), "flare" (a burst). Colour is never the only signal.

signal hurt(player: PlayerController, amount: float)

enum Kind { BEAM, GLARE, FLARE }

const BEAM_REST := 2.5
const BEAM_WARN := 0.7
const BEAM_LIVE := 0.5
const BEAM_W := 0.3
const BEAM_SHARE := 0.12
const BEAM_BODY_R := 0.4
const BEAM_RANGE := 40.0
const BEAM_BOUNCES := 4
const BEAM_Y := 1.0
const GLARE_HEAT := 1.5          # seconds inside before it burns
const GLARE_STACK := 1.0         # then a Burn stack each second
const GLARE_SHARE := 0.03        # the small hit that carries each Burn stack
const FLARE_REST := 3.0
const FLARE_WARN := 1.0
const FLARE_LIVE := 0.4
const FLARE_RADIUS := 2.5
const FLARE_SHARE := 0.10
const FLOOR_SAFE_HP := 0.15      # above this share of max HP a hazard never kills in one hit

var kind: Kind = Kind.BEAM
var mode: Enums.Mode = Enums.Mode.NORMAL
var overload := 0
var size := Vector2(8, 8)        # GLARE: the footprint
var heading := 0.0               # BEAM: yaw, radians (0 = along -Z, like a node's forward)
var phase_offset := 0.0
var rest_mult := 1.0
var active := true
var range_m := BEAM_RANGE        # BEAM: how far the light runs, bounces included
var tag: StringName = &""
var hits := 0
var mirrors_override: Array = [] # BEAM: use these mirrors instead of the group (tests, puzzles)
var guide := false               # BEAM: show the path faintly between pulses (step 386; it never hurts)
var turning: Array = []          # BEAM: mirrors that step one notch at the start of every cycle
var shades: Array[Rect2] = []    # GLARE: world (x, z) rectangles of shade

var _t := 0.0
var _hit := {}                   # player id -> cycle number last hurt in
var _heat := {}                  # GLARE: player id -> seconds of heat
var _stack := {}                 # GLARE: player id -> seconds to the next stack
var _last := &"off"
var _turned := -1
var _path := PackedVector3Array()
var _built := false
var _line: LightBeam              # the live light, drawn on the path that hits
var _line_mat: StandardMaterial3D
var _warn_line: FloorDashes       # the warning, on the floor under it
var _guide_line: FloorDashes
var _ring: MeshInstance3D
var _fill: MeshInstance3D
var _shimmer: MeshInstance3D
var _eye: MeshInstance3D


static func beam(at: Vector3, p_heading: float, offset: float = 0.0, p_mode: Enums.Mode = Enums.Mode.NORMAL,
		p_overload: int = 0) -> SunHazard:
	var h := _make(Kind.BEAM, at, Vector2.ONE, offset, p_mode, p_overload)
	h.heading = p_heading
	return h


static func glare(at: Vector3, p_size: Vector2, p_shades: Array[Rect2] = [], p_mode: Enums.Mode = Enums.Mode.NORMAL,
		p_overload: int = 0) -> SunHazard:
	var h := _make(Kind.GLARE, at, p_size, 0.0, p_mode, p_overload)
	h.shades = p_shades
	return h


static func flare(at: Vector3, offset: float = 0.0, p_mode: Enums.Mode = Enums.Mode.NORMAL, p_overload: int = 0) -> SunHazard:
	return _make(Kind.FLARE, at, Vector2.ONE * FLARE_RADIUS * 2.0, offset, p_mode, p_overload)


static func _make(p_kind: Kind, at: Vector3, p_size: Vector2, offset: float, p_mode: Enums.Mode, p_overload: int) -> SunHazard:
	var h := SunHazard.new()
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
	return FloorHazard.dead_mult(mode) * rest_mult   # only the quiet part shortens on Hard: warnings never do


func period() -> float:
	match kind:
		Kind.BEAM:
			return BEAM_REST * _dead() + BEAM_WARN + BEAM_LIVE
		Kind.FLARE:
			return FLARE_REST * _dead() + FLARE_WARN + FLARE_LIVE
	return 1.0


func _cycle() -> Dictionary:
	var per := period()
	var u := _t + phase_offset
	return {"u": fposmod(u, per), "n": int(floorf(u / per))}


## idle / warn / live. A glare zone is always "live" (it is a place, not a pulse).
func look() -> StringName:
	if not active:
		return &"off"
	var u: float = _cycle().u
	match kind:
		Kind.BEAM:
			var rest := BEAM_REST * _dead()
			if u < rest:
				return &"idle"
			return &"warn" if u < rest + BEAM_WARN else &"live"
		Kind.FLARE:
			var rest := FLARE_REST * _dead()
			if u < rest:
				return &"idle"
			return &"warn" if u < rest + FLARE_WARN else &"live"
	return &"live"


func seconds_until_live() -> float:
	var u: float = _cycle().u
	match kind:
		Kind.BEAM:
			return fposmod(BEAM_REST * _dead() + BEAM_WARN - u, period())
		Kind.FLARE:
			return fposmod(FLARE_REST * _dead() + FLARE_WARN - u, period())
	return INF


# --- The beam's path --------------------------------------------------------------------------

func _mirror_pool() -> Array:
	if not mirrors_override.is_empty():
		return mirrors_override
	return get_tree().get_nodes_in_group(SunLens.MIRRORS) if is_inside_tree() else []


## The polyline the light follows: from the eye, bouncing off mirrors, stopping at walls.
func beam_path() -> PackedVector3Array:
	var mid: Vector3 = global_position if is_inside_tree() else position
	var origin := Vector3(mid.x, mid.y + BEAM_Y, mid.z)
	var dir := Vector3(-sin(heading), 0.0, -cos(heading))
	var world: World3D = get_world_3d() if is_inside_tree() else null
	var res := SunLens.trace(world, origin, dir, _mirror_pool(), [], [], range_m)
	return res.points


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.0001:
		return p.distance_to(a)
	return p.distance_to(a + ab * clampf((p - a).dot(ab) / l2, 0.0, 1.0))


## Is the world point `p` within a body's reach of the beam path `path`?
static func path_hits(path: PackedVector3Array, p: Vector3) -> bool:
	var reach := BEAM_W * 0.5 + BEAM_BODY_R
	for i in range(path.size() - 1):
		if _seg_dist(Vector2(p.x, p.z), Vector2(path[i].x, path[i].z), Vector2(path[i + 1].x, path[i + 1].z)) <= reach:
			return true
	return false


# --- Play -------------------------------------------------------------------------------------

func set_active(on: bool) -> void:
	active = on


## Start again from the quiet part of the cycle, `share` (0..1) of the way through it, so a hazard woken in mid-fight always
## gives its whole warning first (step 365). Already awake: nothing changes.
func wake(share: float = 0.0) -> void:
	if active:
		return
	active = true
	_t = 0.0
	phase_offset = clampf(share, 0.0, 0.95) * (FLARE_REST if kind == Kind.FLARE else BEAM_REST) * _dead()
	_hit.clear()
	_turned = -1


## Start over at once, `offset` s into the cycle, with nothing remembered (step 672: a run plays the same beat every time).
func restart(offset: float = 0.0) -> void:
	active = true
	_t = 0.0
	phase_offset = offset
	_hit.clear()
	_heat.clear()
	_stack.clear()
	_turned = -1
	_last = &"off"


func advance(delta: float, players = null) -> void:
	if not active:
		return
	_t += delta
	if kind == Kind.BEAM:
		var n: int = _cycle().n
		if n != _turned:
			if _turned >= 0:
				for m in turning:
					if is_instance_valid(m):
						m.turn(1)
			_turned = n
		_path = beam_path()
	_sound_phase()
	var pool: Array = players if players != null else \
		(get_tree().get_nodes_in_group("players") if is_inside_tree() else [])
	for p in pool:
		if not (p is PlayerController) or p.is_dead():
			continue
		var feet: Vector3 = p.global_position if p.is_inside_tree() else p.position
		var mid: Vector3 = global_position if is_inside_tree() else position
		match kind:
			Kind.BEAM:
				if look() == &"live" and path_hits(_path, feet):
					_strike(p, BEAM_SHARE)
			Kind.GLARE:
				_glare_on(p, feet, mid, delta)
			Kind.FLARE:
				if look() == &"live" and Vector2(feet.x - mid.x, feet.z - mid.z).length() <= FLARE_RADIUS:
					_strike(p, FLARE_SHARE)


func _strike(p: PlayerController, share: float) -> void:
	var id := p.get_instance_id()
	var n: int = _cycle().n
	if _hit.get(id, -1) == n:
		return
	_hit[id] = n
	_hurt(p, share)


func in_shade(x: float, z: float) -> bool:
	for r in shades:
		if r.has_point(Vector2(x, z)):
			return true
	return false


func _in_zone(feet: Vector3, mid: Vector3) -> bool:
	return absf(feet.x - mid.x) <= size.x * 0.5 and absf(feet.z - mid.z) <= size.y * 0.5 and absf(feet.y - mid.y) < 6.0


func heat_of(p: PlayerController) -> float:
	return _heat.get(p.get_instance_id(), 0.0)


func _glare_on(p: PlayerController, feet: Vector3, mid: Vector3, delta: float) -> void:
	var id := p.get_instance_id()
	var h: float = _heat.get(id, 0.0)
	if _in_zone(feet, mid) and not in_shade(feet.x, feet.z):
		var before := h
		h += delta
		if before < GLARE_HEAT * 0.6 and h >= GLARE_HEAT * 0.6:
			_sound("glare_hum", -4.0)
		if h >= GLARE_HEAT:
			var s: float = _stack.get(id, 0.0) - delta
			if s <= 0.0:
				_stack[id] = GLARE_STACK
				_sound("glare_burn", -4.0)
				_hurt(p, GLARE_SHARE)
			else:
				_stack[id] = s
	else:
		h = maxf(h - delta * 2.0, 0.0)   # shade cools you twice as fast as the sun heats you
		_stack.erase(id)
	_heat[id] = h


## A share of max HP cut by Fire resistance, then Burn; never the killing blow from above FLOOR_SAFE_HP.
func _hurt(p: PlayerController, share: float) -> void:
	var dmg := FloorHazard.damage_for(p, share * FloorHazard.share_mult(mode, overload), Enums.Element.FIRE)
	if p.hp > p.max_hp * FLOOR_SAFE_HP:
		dmg = minf(dmg, p.hp - 1.0)
	p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false,
		"telegraphed": true, "hazard": true})
	p.apply_status(Enums.Status.BURN, dmg)
	hits += 1
	hurt.emit(p, dmg)


func covers(p: Vector3) -> bool:
	var mid: Vector3 = global_position if is_inside_tree() else position
	match kind:
		Kind.FLARE:
			return Vector2(p.x - mid.x, p.z - mid.z).length() <= FLARE_RADIUS
		Kind.GLARE:
			return _in_zone(p, mid)
	return path_hits(beam_path(), p)


func _sound_phase() -> void:
	var l := look()
	if l == _last:
		return
	_last = l
	match kind:
		Kind.BEAM:
			if l == &"warn":
				_sound("moon_chime", -8.0)
			elif l == &"live":
				_sound("sun_beam", -3.0)
		Kind.FLARE:
			if l == &"warn":
				_sound("sun_flare_warn", -3.0)
			elif l == &"live":
				_sound("sun_flare", -2.0)


func _sound(sound: String, db: float) -> void:
	if is_inside_tree():
		Sfx.play(sound, global_position + Vector3(0, 0.4, 0), db)


func map_kind() -> String:
	return ["sunbeam", "glare", "flare"][kind]


## The floor rectangle on the map. A beam is drawn as its eye's tile, long along its first leg.
func footprint() -> Rect2:
	var c := Vector2(position.x, position.z)
	if is_inside_tree():
		c = Vector2(global_position.x, global_position.z)
	match kind:
		Kind.FLARE:
			return Rect2(c - Vector2.ONE * FLARE_RADIUS, Vector2.ONE * FLARE_RADIUS * 2.0)
		Kind.GLARE:
			return Rect2(c - size * 0.5, size)
	var d := Vector2(-sin(heading), -cos(heading))
	var far := c + d * 12.0
	var lo := Vector2(minf(c.x, far.x), minf(c.y, far.y))
	var hi := Vector2(maxf(c.x, far.x), maxf(c.y, far.y))
	return Rect2(lo - Vector2.ONE * 0.6, (hi - lo) + Vector2.ONE * 1.2)


# --- Look -------------------------------------------------------------------------------------

const GOLD := Color(1.0, 0.92, 0.55)    # sunlight: gold-white
const HEAT := Color(1.0, 0.7, 0.25)


func _build() -> void:
	if _built:
		return
	_built = true
	match kind:
		Kind.BEAM:
			_eye = MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.45
			sm.height = 0.9
			_eye.mesh = sm
			var em := StandardMaterial3D.new()
			em.albedo_color = GOLD
			em.emission_enabled = true
			em.emission = GOLD
			em.emission_energy_multiplier = 1.5
			_eye.material_override = em
			_eye.position.y = BEAM_Y
			add_child(_eye)
			_line = LightBeam.make(LightBeam.SUN, BEAM_W * 0.3, BEAM_W * 1.1)
			add_child(_line)
			_warn_line = FloorDashes.make(0.3, Color(GroundFx.DANGER, 0.9))
			add_child(_warn_line)
		Kind.GLARE:
			_fill = GroundFx.decal(GroundFx.Shape.RECT, GroundFx.Mode.CRAWL, size * 0.5, HEAT, Color(HEAT, 0.16), 0.1, 0.02)
			add_child(_fill)
			_shimmer = GroundFx.decal(GroundFx.Shape.RECT, GroundFx.Mode.CLOSING, size * 0.5, GroundFx.DANGER,
				Color(GroundFx.DANGER, 0.0), 0.12, 0.04)
			_shimmer.visible = false
			add_child(_shimmer)
			for r in shades:
				var c := r.get_center()
				var s := GroundFx.decal(GroundFx.Shape.RECT, GroundFx.Mode.STAIN, r.size * 0.5, Color(0.3, 0.4, 0.6, 0.9),
					Color(0.05, 0.08, 0.16, 0.55), 0.1, 0.05)
				s.position = Vector3(c.x - position.x, 0.0, c.y - position.z)
				add_child(s)
		Kind.FLARE:
			_fill = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.STAIN, Vector2(FLARE_RADIUS * 0.4, 0),
				Color(1.0, 0.8, 0.3, 0.9), Color(0.25, 0.1, 0.04, 0.8), 0.1, 0.03)
			add_child(_fill)
			_ring = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CLOSING, Vector2(FLARE_RADIUS, 0), GroundFx.DANGER,
				Color(GroundFx.DANGER, 0.0), 0.14, 0.05)
			_ring.visible = false
			add_child(_ring)
			_shimmer = MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = FLARE_RADIUS * 0.6
			cm.bottom_radius = FLARE_RADIUS
			cm.height = 4.0
			cm.cap_top = false
			cm.cap_bottom = false
			_shimmer.mesh = cm
			_line_mat = StandardMaterial3D.new()
			_line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_line_mat.albedo_color = Color(GOLD, 0.4)
			_line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_line_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			_shimmer.material_override = _line_mat
			_shimmer.position.y = 2.0
			_shimmer.visible = false
			add_child(_shimmer)
	_animate(0.0)


const BEAM_FADE := 0.14          # the light's tail after it stops hurting


## The beam's three looks: the faint guide between pulses, red dashes on the floor while it warns (they widen and beat faster
## as it comes), then the light, exactly on the path that hits.
func _draw_beam(l: StringName, u: float) -> void:
	var rest := BEAM_REST * _dead()
	var k := clampf((u - rest) / BEAM_WARN, 0.0, 1.0) if l == &"warn" else 0.0
	var eye_mat := _eye.material_override as StandardMaterial3D
	eye_mat.emission_energy_multiplier = 4.0 if l == &"live" else lerpf(1.5, 3.5, k)
	_eye.scale = Vector3.ONE * (1.25 if l == &"live" else 1.0 + 0.25 * k)
	if not is_inside_tree():
		return
	var path := _path if not _path.is_empty() else beam_path()
	var ground := global_position.y
	if l == &"warn":
		_warn_line.width = lerpf(0.2, 0.42, k)
		_warn_line.tint(Color(SignalPalette.map_signal(GroundFx.DANGER), 0.65 + 0.35 * sin(u * lerpf(14.0, 34.0, k))))
		_warn_line.set_path(path, ground)
	else:
		_warn_line.clear()
	if l == &"live":
		_line.strength = 1.0
		_line.set_path(path, 0.5 + 0.5 * sin(u * 40.0))
	elif l == &"idle" and u < BEAM_FADE and _t > BEAM_FADE and _line.visible:
		_line.strength = 1.0 - u / BEAM_FADE
		_line.set_path(path)
	else:
		_line.clear()
	if guide and _guide_line == null:
		_guide_line = FloorDashes.make(0.1, Color(GOLD, 0.4))
		add_child(_guide_line)
	if _guide_line:
		if guide and l == &"idle":
			_guide_line.set_path(path, ground)
		else:
			_guide_line.clear()


func _animate(_delta: float) -> void:
	if not _built:
		return
	var l := look()
	var u: float = _cycle().u
	match kind:
		Kind.BEAM:
			_draw_beam(l, u)
		Kind.GLARE:
			var hmax := 0.0
			for v in _heat.values():
				hmax = maxf(hmax, v)
			_shimmer.visible = hmax > 0.05
			if _shimmer.visible:
				GroundFx.set_param(_shimmer, &"progress", clampf(hmax / GLARE_HEAT, 0.0, 1.0))   # the rising shimmer
		Kind.FLARE:
			_ring.visible = l == &"warn"
			_shimmer.visible = l == &"live"
			if l == &"warn":
				GroundFx.set_param(_ring, &"progress", clampf((u - FLARE_REST * _dead()) / FLARE_WARN, 0.0, 1.0))
			elif l == &"live":   # it leaps up and thins out over the burst instead of standing there
				var b := clampf((u - FLARE_REST * _dead() - FLARE_WARN) / FLARE_LIVE, 0.0, 1.0)
				var up := 1.0 - pow(1.0 - b, 3.0)
				_shimmer.scale = Vector3(lerpf(0.7, 1.0, up), lerpf(0.25, 1.15, up), lerpf(0.7, 1.0, up))
				_shimmer.position.y = 2.0 * _shimmer.scale.y
				_line_mat.albedo_color = Color(GOLD.lerp(HEAT, b), 0.65 * (1.0 - b * b))


## A gallery pose: freeze at look `state` ("idle", "warn", "live").
func pose(state: String) -> void:
	set_physics_process(false)
	match kind:
		Kind.BEAM:
			_t = {"idle": 0.5, "warn": BEAM_REST + BEAM_WARN * 0.5, "live": BEAM_REST + BEAM_WARN + 0.1}.get(state, 0.5)
		Kind.FLARE:
			_t = {"idle": 0.5, "warn": FLARE_REST + FLARE_WARN * 0.5, "live": FLARE_REST + FLARE_WARN + 0.1}.get(state, 0.5)
		Kind.GLARE:
			if state != "idle" and state != "off":
				_heat[-1] = GLARE_HEAT * (0.6 if state == "warn" else 1.0)
	_path = beam_path() if kind == Kind.BEAM else _path
	_animate(0.0)
