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
##   POISON - a spore trap (Dark; for swamp / toxic dungeons, GDD 14). A cracked plate: step on it
##            and it hisses (a green circle) then bursts into a cloud. Anyone in the cloud is
##            Poisoned - damage over time that keeps ticking after you leave. Then it re-arms.
## New dungeons pick their hazards from the themed catalogue in GDD 14.
## Hazards hit players only; damage is a share of max HP, cut by the matching elemental resistance
## (Spirit and Defense don't help - you can't out-tank the floor, only out-step it).
## Difficulty (GDD 14 rule 7): on Hard and up the dead windows are shorter (HARD_DEAD_MULT) and
## every hit takes a bigger share (HARD_SHARE_MULT, then Overload's damage scaling on top). The
## warnings never get shorter: a hazard stays readable before it hurts on every mode.

signal hurt(player: PlayerController, amount: float)

enum Kind { SHOCK, GEYSER, MIRE, POISON }
enum Trap { ARMED, HISSING, CLOUD, SPENT }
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
const POISON_HISS := 0.6
const POISON_CLOUD := 3.0
const POISON_REARM := 4.0
const POISON_RADIUS := 2.5
## Poison DoT per second while it lasts, as a share of max HP (StatusEffects POISON: 6 s).
const POISON_DPS := 0.025
## Hard and up: dead windows (shock's off time, a vent's quiet time, a spore trap's re-arm) × this.
const HARD_DEAD_MULT := 0.8
## Hard and up: damage share × this.
const HARD_SHARE_MULT := 1.5

var kind: Kind = Kind.SHOCK
## Footprint (x, z) in metres; a geyser uses GEYSER_RADIUS instead.
var size := Vector2(5, 5)
## Seconds added to the clock, so neighbouring hazards don't fire together.
var phase_offset: float = 0.0
## The dungeon's mode and Overload level (set before it's added to the tree; see make()).
var mode: Enums.Mode = Enums.Mode.NORMAL
var overload: int = 0
var hits: int = 0
var _t: float = 0.0
var _hit_cd: Dictionary = {}   # player instance id -> seconds until it can be zapped again
var _panel: MeshInstance3D
var _mat: StandardMaterial3D
var _warned: bool = false
var _who = null
var _arcs: Node3D
var trap: Trap = Trap.ARMED
var _trap_t: float = 0.0
var _cloud: MeshInstance3D
## A spore cloud with no plate (spore_cloud: a Mirebulb's death): bursts at once, frees itself after.
var one_shot := false
var cloud_radius := POISON_RADIUS


## A one-shot spore cloud at `at` (a Mirebulb's death, GDD 08): the trap's cloud and poison
## without the plate or the hiss (the corpse's ring was the warning); gone once it clears.
static func spore_cloud(at: Vector3, radius: float = POISON_RADIUS,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, p_overload: int = 0) -> FloorHazard:
	var h := make(Kind.POISON, at, Vector2(radius, radius) * 2.0, 0.0, p_mode, p_overload)
	h.one_shot = true
	h.cloud_radius = radius
	h.trap = Trap.CLOUD
	return h


static func make(p_kind: Kind, at: Vector3, p_size: Vector2 = Vector2(5, 5), offset: float = 0.0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, p_overload: int = 0) -> FloorHazard:
	var h := FloorHazard.new()
	h.kind = p_kind
	h.mode = p_mode
	h.overload = p_overload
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
		Kind.POISON:
			_update_poison(delta)


## How much the dead windows shrink on `m` (1.0 on Normal).
static func dead_mult(m: Enums.Mode) -> float:
	return HARD_DEAD_MULT if m >= Enums.Mode.HARD else 1.0


## How much bigger each hit's share of max HP is on `m` at Overload `n` (1.0 on Normal).
static func share_mult(m: Enums.Mode, n: int = 0) -> float:
	return (HARD_SHARE_MULT if m >= Enums.Mode.HARD else 1.0) * Difficulty.overload_dmg_mult(n)


## This hazard's timings: only the dead part of each cycle changes with the mode.
func shock_off() -> float:
	return SHOCK_OFF * dead_mult(mode)


func geyser_period() -> float:
	return GEYSER_WARN + (GEYSER_PERIOD - GEYSER_WARN) * dead_mult(mode)


func poison_rearm() -> float:
	return POISON_REARM * dead_mult(mode)


## Where the hazard is in its cycle (seconds).
func _clock() -> float:
	var period := shock_off() + SHOCK_WARN + SHOCK_LIVE if kind == Kind.SHOCK else geyser_period()
	return fmod(_t + phase_offset, period)


func phase() -> Phase:
	if kind != Kind.SHOCK:
		return Phase.OFF
	var c := _clock()
	if c < shock_off():
		return Phase.OFF
	if c < shock_off() + SHOCK_WARN:
		return Phase.WARN
	return Phase.LIVE


static func _pos(n: Node3D) -> Vector3:
	return n.global_position if n.is_inside_tree() else n.position


func covers(p: Vector3) -> bool:
	var me := _pos(self)
	var local := Vector2(p.x - me.x, p.z - me.z)
	if kind == Kind.GEYSER:
		return local.length() <= GEYSER_RADIUS
	if kind == Kind.POISON and trap == Trap.CLOUD:
		return local.length() <= cloud_radius   # the cloud, not just the plate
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
	var dmg := damage_for(p, share * share_mult(mode, overload), element)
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
				var on := fmod(_t * (8.0 + 10.0 * (_clock() - shock_off()) / SHOCK_WARN), 1.0) < 0.5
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
	var warn_at := geyser_period() - GEYSER_WARN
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


# --- Poison (spore trap) -------------------------------------------------------------------

func _update_poison(delta: float) -> void:
	_trap_t += delta
	match trap:
		Trap.ARMED:
			if not _players_on().is_empty():
				_set_trap(Trap.HISSING)
				if is_inside_tree():
					AttackTelegraph.circle(get_parent(), global_position, POISON_RADIUS, POISON_HISS)
		Trap.HISSING:
			if _trap_t >= POISON_HISS:
				_set_trap(Trap.CLOUD)
		Trap.CLOUD:
			for p in _players_on():
				poison(p)
			if _trap_t >= POISON_CLOUD:
				_set_trap(Trap.SPENT)
		Trap.SPENT:
			if one_shot:
				if is_inside_tree():
					queue_free()
			elif _trap_t >= poison_rearm():
				_set_trap(Trap.ARMED)


## Poisons `p` (or refreshes it): POISON_DPS of max HP a second (× share_mult on Hard and up) for
## the status's duration, cut by Dark resistance. Counts as a hit once per cloud.
func poison(p: PlayerController) -> void:
	var dps := FloorHazard.damage_for(p, POISON_DPS * share_mult(mode, overload), Enums.Element.DARK)
	var share: float = Tuning.STATUSES[Enums.Status.POISON].share
	var fresh := not p.statuses.has(Enums.Status.POISON)
	p.statuses.apply_from_hit(Enums.Status.POISON, dps / share)
	var id := p.get_instance_id()
	if not _hit_cd.has(id) or _hit_cd[id] <= 0.0:
		_hit_cd[id] = POISON_CLOUD
		hits += 1
		hurt.emit(p, dps)
		if fresh and p.is_inside_tree():
			p.popup_text("Poisoned", Color(0.55, 1.0, 0.3))


func _set_trap(t: Trap) -> void:
	trap = t
	_trap_t = 0.0
	if _cloud:
		_cloud.visible = t == Trap.CLOUD
	if _mat:
		_mat.emission_energy_multiplier = 0.8 if t == Trap.HISSING else (0.05 if t == Trap.SPENT else 0.3)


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
			_mat.roughness = 0.6
			for i in 5:
				var bub := MeshInstance3D.new()
				var sph := SphereMesh.new()
				sph.radius = 0.18
				sph.height = 0.2
				bub.mesh = sph
				bub.material_override = _mat
				bub.position = Vector3(randf_range(-0.4, 0.4) * size.x, 0.05, randf_range(-0.4, 0.4) * size.y)
				add_child(bub)
		Kind.POISON:
			# A cracked plate with a sickly glow, and the cloud (hidden until it bursts).
			if not one_shot:
				_panel = _slab(Vector3(size.x - 0.4, 0.08, size.y - 0.4), Color(0.25, 0.28, 0.2), 0.04)
				_mat = _panel.material_override
				_mat.emission_enabled = true
				_mat.emission = Color(0.4, 0.9, 0.15)
			# The cloud: a cluster of violet puffs (violet reads against the green floors).
			_cloud = MeshInstance3D.new()
			add_child(_cloud)
			var cm := StandardMaterial3D.new()
			cm.albedo_color = Color(0.62, 0.3, 0.85, 0.5)
			cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			for i in 7:
				var puff := MeshInstance3D.new()
				var sph := SphereMesh.new()
				var r := cloud_radius * (0.55 if i == 0 else 0.4)
				sph.radius = r
				sph.height = r * 1.4
				puff.mesh = sph
				puff.material_override = cm
				var ang := TAU * i / 6.0
				puff.position = Vector3.ZERO if i == 0 else Vector3(cos(ang), 0, sin(ang)) * cloud_radius * 0.55
				puff.position.y = 0.7 + 0.2 * (i % 2)
				_cloud.add_child(puff)
			_set_trap(Trap.CLOUD if one_shot else Trap.ARMED)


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
	return ["shock", "vent", "mire", "poison"][kind]
