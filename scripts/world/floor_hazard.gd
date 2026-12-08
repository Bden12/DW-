class_name FloorHazard
extends Node3D
## Floor hazards (GDD 09): the floor itself fights you, so a corridor is never just a walk.
##   SHOCK  - a charged floor panel (Thunder). Cycles dead → flickering amber warning → live.
##            Live panels zap anyone standing on them every TICK seconds. Neighbouring panels are
##            phase-shifted, so the charge rolls down a corridor in waves you time your run to.
##   GEYSER - a vent (Water). A red circle fills, then the vent erupts: damage, and you're thrown
##            clear of it. Step aside or wait it out.
##   MIRE   - sludge. Harmless, but you wade through it at about half speed - which matters when
##            an ambush drops in while you're standing in it.
## Hazards hit players only; damage is a share of max HP, cut by the matching elemental resistance
## (Spirit and Defense don't help - you can't out-tank the floor, only out-step it).

signal hurt(player: PlayerController, amount: float)

enum Kind { SHOCK, GEYSER, MIRE }
enum Phase { OFF, WARN, LIVE }

const SHOCK_OFF := 2.0
const SHOCK_WARN := 0.8
const SHOCK_LIVE := 1.6
const SHOCK_TICK := 0.5
## Share of max HP per zap.
const SHOCK_DAMAGE := 0.06
const GEYSER_PERIOD := 3.2
const GEYSER_WARN := 1.0
const GEYSER_RADIUS := 1.8
const GEYSER_DAMAGE := 0.10
const GEYSER_THROW := 10.0
const MIRE_SLOW := 0.5

var kind: Kind = Kind.SHOCK
## Footprint (x, z) in metres; a geyser uses GEYSER_RADIUS instead.
var size := Vector2(5, 5)
## Seconds added to the clock, so neighbouring hazards don't fire together.
var phase_offset: float = 0.0
var hits: int = 0
var _t: float = 0.0
var _hit_cd: Dictionary = {}   # player instance id -> seconds until it can be zapped again
var _panel: MeshInstance3D
var _mat: StandardMaterial3D
var _warned: bool = false
var _who = null
var _arcs: Node3D


static func make(p_kind: Kind, at: Vector3, p_size: Vector2 = Vector2(5, 5), offset: float = 0.0) -> FloorHazard:
	var h := FloorHazard.new()
	h.kind = p_kind
	h.size = p_size
	h.phase_offset = offset
	h.position = Vector3(at.x, 0, at.z)
	return h


func _ready() -> void:
	add_to_group("hazards")
	_build_visual()


func _physics_process(delta: float) -> void:
	advance(delta)


## Moves the hazard's clock on and applies it to whoever is standing on it: the "players" group,
## or `players` if given (tests, outside the scene tree).
func advance(delta: float, players = null) -> void:
	_who = players
	var before := _clock()
	_t += delta
	for id in _hit_cd.keys():
		_hit_cd[id] = _hit_cd[id] - delta
	match kind:
		Kind.SHOCK:
			_update_shock()
		Kind.GEYSER:
			_update_geyser(before)
		Kind.MIRE:
			for p in _players_on():
				p.apply_terrain(MIRE_SLOW)


## Where the hazard is in its cycle (seconds).
func _clock() -> float:
	var period := SHOCK_OFF + SHOCK_WARN + SHOCK_LIVE if kind == Kind.SHOCK else GEYSER_PERIOD
	return fmod(_t + phase_offset, period)


func phase() -> Phase:
	if kind != Kind.SHOCK:
		return Phase.OFF
	var c := _clock()
	if c < SHOCK_OFF:
		return Phase.OFF
	if c < SHOCK_OFF + SHOCK_WARN:
		return Phase.WARN
	return Phase.LIVE


static func _pos(n: Node3D) -> Vector3:
	return n.global_position if n.is_inside_tree() else n.position


func covers(p: Vector3) -> bool:
	var me := _pos(self)
	var local := Vector2(p.x - me.x, p.z - me.z)
	if kind == Kind.GEYSER:
		return local.length() <= GEYSER_RADIUS
	return absf(local.x) <= size.x * 0.5 and absf(local.y) <= size.y * 0.5


func _players_on() -> Array:
	var out := []
	var pool: Array = _who if _who != null else \
		(get_tree().get_nodes_in_group("players") if is_inside_tree() else [])
	for p in pool:
		if p is PlayerController and not p.is_dead() and covers(_pos(p)):
			out.append(p)
	return out


## Damage for one hit on `p`: a share of max HP, cut by the element's resistance.
static func damage_for(p: Combatant, share: float, element: Enums.Element) -> float:
	return maxf(1.0, p.max_hp * share * DamageCalc.elem_mult(p.stats.get_res(element)))


func _hit(p: PlayerController, share: float, element: Enums.Element) -> void:
	var dmg := damage_for(p, share, element)
	p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false,
		"telegraphed": true, "hazard": true})
	hits += 1
	hurt.emit(p, dmg)


# --- Shock -----------------------------------------------------------------------------------

func _update_shock() -> void:
	var ph := phase()
	if _mat:
		match ph:
			Phase.OFF:
				_mat.emission = Color(0.2, 0.3, 0.45)
				_mat.emission_energy_multiplier = 0.15
			Phase.WARN:
				# Flickers faster as it gets closer to going live.
				var on := fmod(_t * (8.0 + 10.0 * (_clock() - SHOCK_OFF) / SHOCK_WARN), 1.0) < 0.5
				_mat.emission = Color(1.0, 0.7, 0.1)
				_mat.emission_energy_multiplier = 0.6 if on else 0.1
			Phase.LIVE:
				_mat.emission = Color(1.0, 0.75, 0.05).lerp(Color(0.3, 0.75, 1.0), randf() * 0.4)
				_mat.emission_energy_multiplier = 0.3 + randf() * 0.2
	if _arcs:
		_arcs.visible = ph == Phase.LIVE
		if _arcs.visible:
			_arcs.rotation.y = randf() * TAU
	if ph != Phase.LIVE:
		return
	for p in _players_on():
		var id: int = p.get_instance_id()
		if _hit_cd.get(id, 0.0) <= 0.0:
			_hit_cd[id] = SHOCK_TICK
			_hit(p, SHOCK_DAMAGE, Enums.Element.THUNDER)


# --- Geyser ----------------------------------------------------------------------------------

func _update_geyser(before: float) -> void:
	var c := _clock()
	var warn_at := GEYSER_PERIOD - GEYSER_WARN
	# Crossed the warning mark, or wrapped round (= the burst), this frame.
	if before < warn_at and c >= warn_at:
		_warn()
	elif c < before and _warned:   # never erupts without having shown its circle first
		_erupt()


func _warn() -> void:
	_warned = true
	if is_inside_tree():
		AttackTelegraph.circle(get_parent(), global_position, GEYSER_RADIUS, GEYSER_WARN)


## The burst: hurts and throws everyone in the circle away from the vent.
func _erupt() -> void:
	_warned = false
	for p in _players_on():
		_hit(p, GEYSER_DAMAGE, Enums.Element.WATER)
		var away := _pos(p) - _pos(self)
		away.y = 0.0
		if away.length() < 0.1:
			away = Vector3.BACK
		p.shove(away.normalized() * GEYSER_THROW)
	if is_inside_tree():
		_spout()


func _spout() -> void:
	var m := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.7
	cyl.bottom_radius = GEYSER_RADIUS * 0.7
	cyl.height = 1.0
	m.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.6, 0.85, 1.0, 0.75)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.4, 0.7, 1.0)
	mat.emission_energy_multiplier = 0.6
	m.material_override = mat
	m.position = Vector3(0, 0.5, 0)
	add_child(m)
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3(1, 5, 1), 0.18)
	tw.parallel().tween_property(m, "position:y", 2.5, 0.18)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.5)
	tw.tween_callback(m.queue_free)


# --- Visuals ---------------------------------------------------------------------------------

func _build_visual() -> void:
	match kind:
		Kind.SHOCK:
			_panel = _slab(Vector3(size.x - 0.3, 0.06, size.y - 0.3), Color(0.1, 0.11, 0.14), 0.04)
			_mat = _panel.material_override
			_mat.emission_enabled = true
			_mat.metallic = 0.6
			# Copper rails along the edges, so the panel reads as a machine, not a puddle.
			for s in [-1.0, 1.0]:
				_slab(Vector3(size.x - 0.3, 0.1, 0.18), Color(0.7, 0.42, 0.2), 0.06, Vector3(0, 0, s * (size.y * 0.5 - 0.25)))
			# Crackling arcs across the panel while it's live: thin bright bars, spun every frame.
			_arcs = Node3D.new()
			add_child(_arcs)
			var am := StandardMaterial3D.new()
			am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			am.albedo_color = Color(0.85, 0.95, 1.0)
			for i in 3:
				var bar := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(size.x * 0.7, 0.03, 0.07)
				bar.mesh = bm
				bar.material_override = am
				bar.position = Vector3(0, 0.12, (i - 1) * size.y * 0.22)
				bar.rotation.y = (i - 1) * 0.5
				_arcs.add_child(bar)
			_update_shock()
		Kind.GEYSER:
			var ring := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.9
			cyl.bottom_radius = 1.1
			cyl.height = 0.3
			ring.mesh = cyl
			var rm := StandardMaterial3D.new()
			rm.albedo_color = Color(0.3, 0.32, 0.36)
			ring.material_override = rm
			ring.position.y = 0.15
			add_child(ring)
			_slab(Vector3(1.2, 0.02, 1.2), Color(0.04, 0.1, 0.16), 0.31)
		Kind.MIRE:
			_panel = _slab(Vector3(size.x, 0.04, size.y), Color(0.2, 0.22, 0.1), 0.03)
			_mat = _panel.material_override
			_mat.roughness = 0.2
			for i in 5:
				var bub := MeshInstance3D.new()
				var sph := SphereMesh.new()
				sph.radius = 0.18
				sph.height = 0.2
				bub.mesh = sph
				bub.material_override = _mat
				bub.position = Vector3(randf_range(-0.4, 0.4) * size.x, 0.05, randf_range(-0.4, 0.4) * size.y)
				add_child(bub)


func _slab(dims: Vector3, color: Color, y: float, off: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = dims
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	m.material_override = mat
	m.position = Vector3(off.x, y, off.z)
	add_child(m)
	return m


## Minimap shape kind for this hazard.
func map_kind() -> String:
	return ["shock", "vent", "mire"][kind]
