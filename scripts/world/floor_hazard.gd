class_name FloorHazard
extends Node3D
## Floor hazards (GDD 09): the floor itself fights you, so a corridor is never just a walk.
##   SHOCK  - a charged floor grating (Thunder). Cycles dead → red warning → live arcs.
##            Live panels zap anyone standing on them every TICK seconds. Neighbouring panels are
##            phase-shifted, so the charge rolls down a corridor in waves you time your run to.
##   GEYSER - a vent (Water). A red circle fills, then the vent erupts: damage, and you're thrown
##            clear of it. Step aside or wait it out.
##   MIRE   - sludge. Harmless, but you wade through it at about half speed - which matters when
##            an ambush drops in while you're standing in it.
##   POISON - a spore trap (Dark; for swamp / toxic dungeons, GDD 14). A mound of puffball caps:
##            step on it and it hisses (a red ring at the cloud's reach) then bursts into a cloud. Anyone in the cloud is
##            Poisoned - damage over time that keeps ticking after you leave. Then it re-arms.
##   TOXIC  - a toxic pool (Dark; swamp set, GDD 14). A zone like mire (half speed) that bubbles up
##            when you wade in (a short warning), then keeps a weaker Poison refreshed while you stand in it.
##   SAND   - quicksand (hidden-room Sinking sands, GDD 14). A zone like the mire, but you sink: a meter
##            fills while you stand or crawl in it (Tuning.SAND_*) and bleeds while you keep moving,
##            jump or stand on a slab (`safe_above`). Full: `sunk` fires and the meter resets (the
##            event drags you out). `pull` swirls whoever is in it toward `pull_to` (the vortex).
##   ROOTS  - grasping roots (swamp set). A pressure trap: step on it and the roots rustle (a red ring
##            closes over 0.8 s), then snap shut and Bind you for 1.5 s (never longer, never stacked).
##            Then they re-arm. Never placed in Normal ambush rooms (GDD 14).
## Every hazard can be switched off and on (set_active, set_group_active): a valve in a dungeon drains
## the pools and stops the spore traps. An off hazard does nothing and looks dim and drained.
## Looks (GDD 14 "How hazards look and sound"): idle has no red; the warning is the hazard's own
## outline in red; live is the element's motion. Visual animation runs in _process, apart from the
## gameplay clock (advance), so it never changes what the hazard does.
## New dungeons pick their hazards from the themed catalogue in GDD 14.
## Hazards hit players only; damage is a share of max HP, cut by the matching elemental resistance
## (Spirit and Defense don't help - you can't out-tank the floor, only out-step it).
## Difficulty (GDD 14 rule 7): on Hard and up the dead windows are shorter (HARD_DEAD_MULT) and
## every hit takes a bigger share (HARD_SHARE_MULT, then Overload's damage scaling on top). The
## warnings never get shorter: a hazard stays readable before it hurts on every mode.

signal hurt(player: PlayerController, amount: float)
## A valve (or a test) switched this hazard on or off.
signal toggled(on: bool)
## SAND: the sink meter of `player` filled.
signal sunk(player: PlayerController)

enum Kind { SHOCK, GEYSER, MIRE, POISON, TOXIC, ROOTS, COOLANT, CONVEYOR, SAND }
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
## The lab set (plan row R3-02): a coolant vent is the vent pattern with Chill instead of a hard throw;
## a conveyor carries whoever stands on it (enemies too, never hurt).
const COOLANT_DAMAGE := 0.08
const COOLANT_THROW := 4.0
const CONVEYOR_SPEED := 3.0
const MIRE_SLOW := 0.5
## The hiss before the cloud (0.8 s since step 123, the swamp's fix from GDD 14).
const POISON_HISS := 0.8
const POISON_CLOUD := 3.0
const POISON_REARM := 4.0
const POISON_RADIUS := 2.5
## Poison DoT per second while it lasts, as a share of max HP (StatusEffects POISON: 6 s).
const POISON_DPS := 0.025
## Toxic pool: wading in bubbles up for this long (the warning) before the poison starts.
const TOXIC_WARN := 0.5
## Toxic pool's poison, a share of max HP a second: weaker than the spore cloud's.
const TOXIC_DPS := 0.015
const PUDDLE_TICK := 1.0   # a shock puddle adds a Shock stack this often (s)
## Grasping roots: the warning (a red ring closing), how long they hold the snap, the re-arm, the reach.
const ROOTS_WARN := 0.8
const ROOTS_HOLD := 0.4
const ROOTS_REARM := 4.0
const ROOTS_RADIUS := 1.5
## Bind from the roots, in seconds. It is refreshed, never added to, so it never passes this.
const ROOTS_BIND := 1.5
## Map characters the swamp dungeon uses for its hazards (GDD 14), for TileLayout.find.
const MARKERS := {"t": Kind.TOXIC, "r": Kind.ROOTS, "s": Kind.POISON}
## Hard and up: dead windows (shock's off time, a vent's quiet time, a spore trap's re-arm) × this.
const HARD_DEAD_MULT := 0.8
## Hard and up: damage share × this.
const HARD_SHARE_MULT := 1.5
## Nightmare: shorter dead windows and bigger hits still (the warnings never shrink).
const NIGHTMARE_DEAD_MULT := 0.7
const NIGHTMARE_SHARE_MULT := 1.75

var kind: Kind = Kind.SHOCK
## TOXIC only: a shock puddle (the Voltoad's): Shock stacks instead of Poison.
var charged := false
## Footprint (x, z) in metres; a geyser uses GEYSER_RADIUS instead.
var size := Vector2(5, 5)
## Seconds added to the clock, so neighbouring hazards don't fire together.
var phase_offset: float = 0.0
## The dungeon's mode and Overload level (set before it's added to the tree; see make()).
var mode: Enums.Mode = Enums.Mode.NORMAL
var overload: int = 0
## A Distorted run's Restless floor (GDD 22): the rest windows scale by this; warnings never do.
var rest_mult := 1.0
var hits: int = 0
## GEYSER: it throws whoever it hits clear. Off for one that bursts beside a boss (step 679): that moves you round it, not away.
var throws := true
## GEYSER: x what it costs you (step 679: the Sluiceguard's marching ones are gentler).
var hurt_mult := 1.0
## Off: no effect and a dim, drained look. Valves switch sets of hazards through `tag`.
var active := true
## CONVEYOR: the lane's direction (radians, 0 = +x); `reverse_conveyor` flips it (puzzles).
var heading := 0.0
## SHOCK: the lab reskin (cracked grating over cable, aether-blue arcs). Same rules.
var lab := false
## SHOCK: a bed of charged quartz instead of a grating (the Lantern Deep's Crystal Galleries, step 422).
var quartz := false
## MIRE: an oval pool instead of a rectangle (the Lantern Deep's caves, step 422); what it covers is the oval you see.
var oval := false
var tag: StringName = &""
var _t: float = 0.0
var _hit_cd: Dictionary = {}   # player instance id -> seconds until it can be zapped again
## The hazard's floor surface (grating, vent pool, mire, the spore mound); none for a lone cloud.
var _panel: MeshInstance3D
var _warned: bool = false
var _who = null
var _grace := 0.0   # toxic pool: seconds somebody has been wading in
var trap: Trap = Trap.ARMED
var _trap_t: float = 0.0
## The spore cloud (particles and its ground ring).
var _cloud: Node3D
# Looks (see _build_visual).
var _vis_t := 0.0
var _arcs: MeshInstance3D
var _arc_t := 0.0
var _sparks: GPUParticles3D
var _spark_idle: GPUParticles3D
var _spark_wait := 1.0
var _ring: MeshInstance3D
var _steam: GPUParticles3D
var _spray: GPUParticles3D
var _caps: MeshInstance3D
var _caps_mat: StandardMaterial3D
var _roots: MeshInstance3D
var _roots_mat: StandardMaterial3D
var _bubbles: GPUParticles3D
var _jets: GPUParticles3D
var _spores: GPUParticles3D
var _cloud_ring: MeshInstance3D
var _ripples: Array = []          # Vector4(local x, local z, age, strength), newest last
var sand_tint := Color(0.8, 0.7, 0.5)   # SAND: the grains (SinkingSands.LOOKS: a dungeon's own)
var _sink := {}                   # SAND: player instance id -> sink meter 0..1
var _mounds := {}                 # SAND: player instance id -> the sand rising round its legs
var _beat := 0.0
## SAND: the vortex's pull (m/s) toward `pull_to`; 0 = still sand.
var pull := 0.0
var pull_to := Vector3.ZERO
var _swirl := 0.0
var _sink_at := Vector3.ZERO
var _wade := {}                   # player instance id -> where its last ripple started
var _last_phase: Phase = Phase.OFF
## A spore cloud with no plate (spore_cloud: a Mirebulb's death): bursts at once, frees itself after.
var one_shot := false
var cloud_radius := POISON_RADIUS
## A pool that dries up (toxic_pool: a Gloomtoad's belly-flop): seconds it lasts, 0 = for good.
var lifetime := 0.0
## Rot tide (step 134): anyone standing higher than this (on the crates) is out of the pool's reach.
var safe_above := INF
var _life := 0.0
## How long a dying pool takes to sink away, and how long a fresh one takes to spread.
const POOL_SPREAD := 0.3
const POOL_SINK := 1.0


## A toxic pool that dries up after `seconds` (a Gloomtoad's belly-flop, step 127): the swamp
## dungeon's pool (half speed, bubbling warning, then poison) with a life. It spreads out over
## POOL_SPREAD s and sinks away over its last POOL_SINK s; the warning on wading in is unchanged.
static func toxic_pool(at: Vector3, radius: float, seconds: float,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, p_overload: int = 0) -> FloorHazard:
	var h := make(Kind.TOXIC, at, Vector2(radius, radius) * 2.0, 0.0, p_mode, p_overload)
	h.lifetime = seconds
	return h


## Step 222 (R3-07): the Voltoad's shock puddle: a toxic pool that charges instead of poisons. Same zone
## (half speed, the bubbling warning), but standing in it past the warning adds a Shock stack every
## PUDDLE_TICK s. In group "shock_puddles" so the Voltoad's croak can arc between every puddle.
static func shock_puddle(at: Vector3, radius: float, seconds: float,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, p_overload: int = 0) -> FloorHazard:
	var h := toxic_pool(at, radius, seconds, p_mode, p_overload)
	h.charged = true
	return h


## A one-shot spore cloud at `at` (a Mirebulb's death, GDD 08): the trap's cloud and poison
## without the plate or the hiss (the corpse's ring was the warning); gone once it clears.
static func spore_cloud(at: Vector3, radius: float = POISON_RADIUS,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, p_overload: int = 0) -> FloorHazard:
	var h := make(Kind.POISON, at, Vector2(radius, radius) * 2.0, 0.0, p_mode, p_overload)
	h.one_shot = true
	h.cloud_radius = radius
	h.trap = Trap.CLOUD
	return h


## A one-shot root snare at `at` (a Rootstalker's grab, step 128): the grasping roots without the
## mound, sprung at once: the red ring closes over ROOTS_WARN, then they snap and Bind whoever is
## still in it (ROOTS_BIND, a refresh, never a stack); gone once they slump.
static func root_snare(at: Vector3, p_mode: Enums.Mode = Enums.Mode.NORMAL, p_overload: int = 0) -> FloorHazard:
	var h := make(Kind.ROOTS, at, Vector2(ROOTS_RADIUS, ROOTS_RADIUS) * 2.0, 0.0, p_mode, p_overload)
	h.one_shot = true
	h.trap = Trap.HISSING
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
	overload = maxi(overload, OverloadLadder.of(self))   # step 400
	if charged:
		add_to_group(&"shock_puddles")
	_build_visual()
	if kind == Kind.ROOTS and one_shot and trap == Trap.HISSING:
		_sound("roots_creak", -2.0)   # a root snare is sprung as it appears


func _physics_process(delta: float) -> void:
	advance(delta)


func _process(delta: float) -> void:
	if lifetime > 0.0:
		scale = Vector3.ONE * clampf(minf(_life / POOL_SPREAD, (lifetime - _life) / POOL_SINK), 0.05, 1.0)
	# Looks only matter where the camera can see them: far hazards skip their animation.
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_squared_to(global_position) > ANIMATE_RANGE * ANIMATE_RANGE:
		_vis_t += delta
		return
	_animate(delta)


## Moves the hazard's clock on and applies it to whoever is standing on it: the "players" group,
## or `players` if given (tests, outside the scene tree).
func advance(delta: float, players = null) -> void:
	_who = players
	if not active:
		return
	var before := _clock()
	_t += delta
	if lifetime > 0.0:
		_life += delta
		if _life >= lifetime:
			active = false
			if is_inside_tree():
				queue_free()
			return
	for id in _hit_cd.keys():
		_hit_cd[id] = _hit_cd[id] - delta
	match kind:
		Kind.SHOCK:
			_update_shock()
		Kind.GEYSER, Kind.COOLANT:
			_update_geyser(before)
		Kind.CONVEYOR:
			_update_conveyor(delta)
		Kind.MIRE:
			for p in _players_on():
				_wade_slow(p, MIRE_SLOW)
		Kind.SAND:
			_update_sand(delta)
		Kind.POISON:
			_update_poison(delta)
		Kind.TOXIC:
			_update_toxic(delta)
		Kind.ROOTS:
			_update_roots(delta)


## Switches the hazard on or off. Off: whatever it was doing stops (a hiss, a cloud, a warning),
## nobody is hurt, bound or slowed, and it looks drained. On: it starts again from its idle state.
func set_active(on: bool) -> void:
	if on == active:
		return
	active = on
	_grace = 0.0
	_warned = false
	_last_phase = Phase.OFF
	_hit_cd.clear()
	if kind in [Kind.POISON, Kind.ROOTS] and not one_shot:
		_set_trap(Trap.ARMED)
	if is_inside_tree():
		_animate(0.0)
	toggled.emit(on)


## Switches every hazard in `tree` carrying `tag` (a valve's set). Returns how many it changed.
static func set_group_active(tree: SceneTree, p_tag: StringName, on: bool) -> int:
	var n := 0
	for h in tree.get_nodes_in_group("hazards"):
		if (h is FloorHazard or h is LaserHazard) and h.tag == p_tag and h.active != on:
			h.set_active(on)
			n += 1
	return n


## How the hazard reads right now: "off", "warn", "live" or "idle" (looks and tests).
func look() -> String:
	if not active:
		return "off"
	match kind:
		Kind.SHOCK:
			return ["idle", "warn", "live"][phase()]
		Kind.GEYSER, Kind.COOLANT:
			return "warn" if _clock() >= geyser_period() - GEYSER_WARN else "idle"
		Kind.POISON, Kind.ROOTS:
			return ["idle", "warn", "live", "idle"][trap]
		Kind.TOXIC:
			return "live" if _grace >= TOXIC_WARN else ("warn" if _grace > 0.0 else "idle")
	return "idle"


## How much the dead windows shrink on `m` (1.0 on Normal).
static func dead_mult(m: Enums.Mode) -> float:
	if m >= Enums.Mode.NIGHTMARE:
		return NIGHTMARE_DEAD_MULT
	return HARD_DEAD_MULT if m >= Enums.Mode.HARD else 1.0


## How much bigger each hit's share of max HP is on `m` at Overload `n` (1.0 on Normal).
static func share_mult(m: Enums.Mode, n: int = 0) -> float:
	if m >= Enums.Mode.NIGHTMARE:
		return NIGHTMARE_SHARE_MULT * Difficulty.overload_hazard_mult(n)
	return (HARD_SHARE_MULT if m >= Enums.Mode.HARD else 1.0) * Difficulty.overload_hazard_mult(n)


## This hazard's timings: only the dead part of each cycle changes with the mode.
func shock_off() -> float:
	return SHOCK_OFF * dead_mult(mode) * rest_mult


func geyser_period() -> float:
	return GEYSER_WARN + (GEYSER_PERIOD - GEYSER_WARN) * dead_mult(mode) * rest_mult


func poison_rearm() -> float:
	return POISON_REARM * dead_mult(mode) * rest_mult


func roots_rearm() -> float:
	return ROOTS_REARM * dead_mult(mode) * rest_mult


## Where the hazard is in its cycle (seconds).
func _clock() -> float:
	var period := shock_off() + SHOCK_WARN + SHOCK_LIVE if kind == Kind.SHOCK else geyser_period()
	return fmod(_t + phase_offset, period)


func phase() -> Phase:
	if kind != Kind.SHOCK or not active:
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
	if p.y > safe_above:
		return false
	var me := _pos(self)
	var local := Vector2(p.x - me.x, p.z - me.z)
	if kind == Kind.GEYSER or kind == Kind.COOLANT:
		return local.length() <= GEYSER_RADIUS
	if kind == Kind.POISON and trap == Trap.CLOUD:
		return local.length() <= cloud_radius   # the cloud, not just the plate
	if kind == Kind.ROOTS:
		return local.length() <= ROOTS_RADIUS
	if oval:
		return (local / (size * 0.5)).length() <= 1.0
	return absf(local.x) <= size.x * 0.5 and absf(local.y) <= size.y * 0.5


func _players_on() -> Array:
	var out := []
	var pool: Array = _who if _who != null else \
		(get_tree().get_nodes_in_group("players") if is_inside_tree() else [])
	for p in pool:
		if p is PlayerController and not p.is_dead() and covers(_pos(p)):
			out.append(p)
	return out


## Sludge and sand drag only at your feet (step 645): somebody in a jump is never slowed, however low over it they are.
static func _wade_slow(p: PlayerController, mult: float) -> void:
	if not p.in_jump():
		p.apply_terrain(mult)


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
	if ph != _last_phase:
		_last_phase = ph
		# Each state's sound, from the moment it changes: crackle, zap, then a quiet hum.
		match ph:
			Phase.WARN:
				_sound("shock_crackle", -6.0)
			Phase.LIVE:
				_sound("shock_zap", -2.0)
			Phase.OFF:
				_sound("shock_hum", -16.0)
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


## The warning: the vent's own red ring closing in from its reach (drawn by _animate).
func _warn() -> void:
	_warned = true
	_sound("geyser_rumble", -3.0)


## The burst: hurts and throws everyone in the circle away from the vent.
func _erupt() -> void:
	_warned = false
	for p in _players_on():
		if kind == Kind.COOLANT:
			_hit(p, COOLANT_DAMAGE, Enums.Element.WATER)
			p.apply_status(Enums.Status.CHILL)
		else:
			_hit(p, GEYSER_DAMAGE * hurt_mult, Enums.Element.WATER)
		var away := _pos(p) - _pos(self)
		away.y = 0.0
		if away.length() < 0.1:
			away = Vector3.BACK
		if throws:
			p.shove(away.normalized() * (COOLANT_THROW if kind == Kind.COOLANT else GEYSER_THROW))
	if is_inside_tree():
		_sound("geyser_burst", 0.0)
		_spout()


## The burst's look: a white water column, spray thrown up, a splash ring rushing out to the reach.
func _spout() -> void:
	if _spray:
		_spray.restart()
	var col := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.35
	cyl.bottom_radius = 0.75
	cyl.height = 1.0
	cyl.radial_segments = 16
	cyl.cap_top = false
	cyl.cap_bottom = false
	col.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 1.0, 1.0, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Streaks running up the water, so it reads as water and not a beam of light.
	var streaks := NoiseTexture2D.new()
	streaks.seamless = true
	streaks.width = 64
	streaks.height = 64
	streaks.noise = FastNoiseLite.new()
	mat.albedo_texture = streaks
	mat.uv1_scale = Vector3(3.0, 0.25, 1.0)
	col.material_override = mat
	col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	col.position = Vector3(0, 0.5, 0)
	add_child(col)
	var tw := col.create_tween()
	tw.tween_property(col, "scale", Vector3(1, 4.5, 1), 0.16).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(col, "position:y", 2.3, 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_property(col, "scale", Vector3(1.4, 2.0, 1.4), 0.5).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(col, "position:y", 1.0, 0.5).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.5)
	tw.tween_callback(col.queue_free)
	# The splash ring: a closing ring run backwards, from the vent out to the reach.
	var ring := GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CLOSING, Vector2(GEYSER_RADIUS, GEYSER_RADIUS),
			Color(0.9, 0.95, 1.0, 0.8), Color(0.9, 0.95, 1.0, 0.0), 0.18, 0.04)
	GroundFx.set_param(ring, &"progress", 1.0)
	add_child(ring)
	var rt := ring.create_tween()
	rt.tween_method(func(v: float): GroundFx.set_param(ring, &"progress", v), 1.0, 0.0, 0.3)
	rt.tween_method(func(v: float): GroundFx.set_param(ring, &"fade", v), 1.0, 0.0, 0.35)
	rt.tween_callback(ring.queue_free)


# --- Poison (spore trap) -------------------------------------------------------------------

func _update_poison(delta: float) -> void:
	_trap_t += delta
	match trap:
		Trap.ARMED:
			if not _players_on().is_empty():
				_set_trap(Trap.HISSING)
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
func poison(p: PlayerController, base_dps: float = POISON_DPS) -> void:
	var dps := FloorHazard.damage_for(p, base_dps * share_mult(mode, overload), Enums.Element.DARK)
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
	if _jets and t == Trap.HISSING:
		_jets.restart()
	if kind == Kind.ROOTS:
		if t == Trap.HISSING:
			_sound("roots_creak", -2.0)
		elif t == Trap.CLOUD:
			_sound("roots_snap", -1.0)
		return
	if t == Trap.HISSING:
		_sound("spore_hiss", -2.0)
	elif t == Trap.CLOUD and not one_shot:   # a Mirebulb's cloud has its own pop
		_sound("spore_burst", -2.0)
	if _spores:
		_spores.emitting = t == Trap.CLOUD
	if _cloud_ring:
		_cloud_ring.visible = t == Trap.CLOUD


# --- Quicksand ----------------------------------------------------------------------------------

## The sink meter (0..1) of `p` here.
func sink_of(p: Node) -> float:
	return _sink.get(p.get_instance_id(), 0.0)


## Wading in: a little slower, and the meter fills while you stand or crawl (under SAND_MOVE_SPEED);
## it bleeds while you move on, jump (`safe_above` takes you off the sand) or leave. A full meter
## fires `sunk` and empties. The vortex's pull shoves whoever is in the sand toward `pull_to`.
func _update_sand(delta: float) -> void:
	var on := _players_on()
	var ids := {}
	for p in on:
		var id: int = p.get_instance_id()
		ids[id] = true
		_wade_slow(p, Tuning.SAND_SLOW)
		var v: Vector3 = p.velocity
		var slow := Vector2(v.x, v.z).length() < Tuning.SAND_MOVE_SPEED
		var m: float = _sink.get(id, 0.0)
		m = m + delta / Tuning.SAND_SINK_TIME if slow else m - delta * Tuning.SAND_BLEED
		_sink[id] = clampf(m, 0.0, 1.0)
		if pull > 0.0:
			var to := pull_to - _pos(p)
			to.y = 0
			if to.length() > 0.6:
				p.shove(to.normalized() * pull)
		if _sink[id] >= 1.0:
			_sink[id] = 0.0
			sunk.emit(p)
	for id in _sink.keys():
		if not ids.has(id):
			_sink[id] = maxf(_sink[id] - delta * Tuning.SAND_BLEED, 0.0)
	_beat -= delta
	var top := 0.0
	for id in _sink:
		top = maxf(top, _sink[id])
	if top > 0.5 and _beat <= 0.0:
		_beat = lerpf(1.0, 0.45, (top - 0.5) * 2.0)
		_sound("sand_heartbeat", -2.0)


# --- Toxic pool ------------------------------------------------------------------------------

## A zone: half speed, and bubbling for TOXIC_WARN seconds after you wade in (the warning), then a
## refreshed Poison (TOXIC_DPS, weaker than the cloud) for as long as you stay. Poison keeps ticking
## after you leave, as everywhere else. The warning never gets shorter on Hard.
func _update_toxic(delta: float) -> void:
	var on := _players_on()
	if on.is_empty():
		_grace = maxf(_grace - delta * 2.0, 0.0)
		return
	for p in on:
		_wade_slow(p, MIRE_SLOW)
	var was := _grace
	_grace += delta
	if was == 0.0:
		_sound("toxic_bubble", -4.0)
	if _grace < TOXIC_WARN:
		return
	for p in on:
		if charged:
			_charge(p)
		else:
			poison(p, TOXIC_DPS)


## A shock puddle's tick: one more Shock stack (two with a Splicerling on you), then PUDDLE_TICK s of rest.
func _charge(p: PlayerController) -> void:
	var id := p.get_instance_id()
	if _hit_cd.has(id) and _hit_cd[id] > 0.0:
		return
	_hit_cd[id] = PUDDLE_TICK
	hits += 1
	Enemy.shock_player(p, 1)
	hurt.emit(p, 0.0)


# --- Grasping roots ---------------------------------------------------------------------------
# Reuses the trap states: HISSING is the rustle (the red ring closes), CLOUD is the snap (Bind),
# SPENT is the slump before it re-arms.

func _update_roots(delta: float) -> void:
	_trap_t += delta
	match trap:
		Trap.ARMED:
			if not _players_on().is_empty():
				_set_trap(Trap.HISSING)
		Trap.HISSING:
			if _trap_t >= ROOTS_WARN:
				_set_trap(Trap.CLOUD)
				for p in _players_on():
					bind(p)
		Trap.CLOUD:
			if _trap_t >= ROOTS_HOLD:
				_set_trap(Trap.SPENT)
		Trap.SPENT:
			if one_shot:   # a Rootstalker's snare: gone once the roots slump
				if is_inside_tree() and _trap_t >= ROOTS_HOLD:
					queue_free()
			elif _trap_t >= roots_rearm():
				_set_trap(Trap.ARMED)


## Binds `p` for ROOTS_BIND seconds (cut by Ground resistance). A refresh, never a stack: a player
## already bound has its time topped back up to the same length, not extended past it.
func bind(p: PlayerController) -> void:
	var res: float = p.stats.get_res(Enums.Element.GROUND)
	var fresh := not p.statuses.has(Enums.Status.BIND)
	p.statuses.apply(Enums.Status.BIND, 0.0, res, false)
	hits += 1
	hurt.emit(p, 0.0)
	if fresh and p.is_inside_tree():
		p.popup_text("Bound", Color(0.7, 0.55, 0.3))


# --- Visuals ---------------------------------------------------------------------------------
# GDD 14 "How hazards look and sound": idle has no red, only a small harmless tell; the warning
# is the hazard's own outline in red, changing shape or blinking; live is the element's motion.

const SURFACE := preload("res://scripts/visuals/shaders/hazard_surface.gdshader")
const ARC_EVERY := 0.07   # live arcs are rebuilt this often
const ANIMATE_RANGE := 45.0   # metres from the camera beyond which looks stop animating
const MIRE_RIPPLE_STEP := 0.55   # metres waded between ripples


func _build_visual() -> void:
	match kind:
		Kind.SHOCK:
			_build_shock()
		Kind.GEYSER:
			_build_geyser()
		Kind.COOLANT:
			_build_geyser()
			_build_frost()
		Kind.CONVEYOR:
			_build_conveyor()
		Kind.MIRE:
			_build_mire()
		Kind.SAND:
			_build_sand()
		Kind.POISON:
			_build_spores()
		Kind.TOXIC:
			_build_toxic()
		Kind.ROOTS:
			_build_roots()
	_animate(0.0)


func _surface(p_look: int, half: Vector2, plane: Vector2, y: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = plane
	pm.subdivide_width = 0
	m.mesh = pm
	var mat := ShaderMaterial.new()
	mat.shader = SURFACE
	mat.set_shader_parameter("kind", p_look)
	mat.set_shader_parameter("danger", SignalPalette.map_signal(Color(1.0, 0.08, 0.05)))
	mat.set_shader_parameter("size", half)
	m.material_override = mat
	m.position.y = y
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


var _surface_vals := {}


func _set_surface(param: StringName, value: Variant) -> void:
	if _panel and _panel.material_override is ShaderMaterial and _surface_vals.get(param) != value:
		_surface_vals[param] = value
		(_panel.material_override as ShaderMaterial).set_shader_parameter(param, value)


## Shock panel: a flush iron grating under a water film; arcs and sparks on top.
func _build_shock() -> void:
	var dims := size - Vector2(0.2, 0.2)
	_panel = _surface(0, dims * 0.5, dims, 0.025)
	if lab:
		_build_lab_grate(dims)
	_set_surface("quartz", 1.0 if quartz else 0.0)
	if quartz:      # the Hush dims the floor itself: a mark drawn over it, so the dark never hides the warning
		_ring = GroundFx.decal(GroundFx.Shape.RECT, GroundFx.Mode.CLOSING, dims * 0.5, GroundFx.DANGER, Color(GroundFx.DANGER, 0.10), 0.09, 0.05)
		_ring.visible = false
		add_child(_ring)
	_arcs = MeshInstance3D.new()
	var am := StandardMaterial3D.new()
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	am.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	am.cull_mode = BaseMaterial3D.CULL_DISABLED
	am.vertex_color_use_as_albedo = true
	_arcs.material_override = am
	_arcs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arcs.visible = false
	add_child(_arcs)
	_sparks = GroundFx.sparks(Vector3(dims.x * 0.4, 0.05, dims.y * 0.4), 10)
	_sparks.emitting = false
	_sparks.visible = false
	_sparks.position.y = 0.1
	add_child(_sparks)
	_spark_idle = GroundFx.sparks(Vector3(0.05, 0.02, 0.05), 3)
	_spark_idle.one_shot = true
	_spark_idle.explosiveness = 1.0
	_spark_idle.emitting = false
	_spark_idle.visible = false
	add_child(_spark_idle)
	_spark_wait = randf_range(0.5, 2.5)


## Live arcs: jagged storm-yellow ribbons between grating nodes, just above the water, renewed
## every ARC_EVERY seconds. One mesh, a thin bright core in a soft wider halo.
func _rebuild_arcs() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := (size - Vector2(0.6, 0.6)) * 0.5
	var nx := maxi(int(half.x / 0.5), 1)
	var nz := maxi(int(half.y / 0.5), 1)
	for i in 5:
		var a := Vector3(randi_range(-nx, nx) * 0.5, 0, randi_range(-nz, nz) * 0.5)
		var dir := Vector2.from_angle(randf() * TAU) * randf_range(1.2, 2.6)
		var b := Vector3(clampf(a.x + dir.x, -half.x, half.x), 0, clampf(a.z + dir.y, -half.y, half.y))
		_arc(st, a, b, 7)
		if i < 2:   # a short fork off the middle
			var mid := a.lerp(b, randf_range(0.35, 0.65))
			var fork := Vector2.from_angle(randf() * TAU) * 0.7
			_arc(st, mid, mid + Vector3(fork.x, 0, fork.y), 3)
	_arcs.mesh = st.commit()


func _arc(st: SurfaceTool, a: Vector3, b: Vector3, segments: int) -> void:
	var flat := Vector3(b.x - a.x, 0, b.z - a.z)
	var side := Vector3(-flat.z, 0, flat.x).normalized()
	var pts: Array[Vector3] = []
	for k in segments + 1:
		var u := float(k) / segments
		var jag := 0.0 if k == 0 or k == segments else randf_range(-0.22, 0.22)
		pts.append(a.lerp(b, u) + side * jag + Vector3(0, 0.06 + 0.1 * sin(PI * u) + randf() * 0.04, 0))
	for k in segments:
		var p0 := pts[k]
		var p1 := pts[k + 1]
		var s := Vector3(-(p1.z - p0.z), 0, p1.x - p0.x).normalized()
		for w in [[0.2, Color(GroundFx.STORM, 0.22)], [0.045, Color(1.0, 1.0, 0.85, 1.0)]]:
			var hw: float = w[0] * 0.5
			var c: Color = w[1]
			for v in [p0 - s * hw, p0 + s * hw, p1 + s * hw, p0 - s * hw, p1 + s * hw, p1 - s * hw]:
				st.set_color(c)
				st.add_vertex(v)


## Geyser vent: a wet stain marking its full reach, a stone collar round a dark pool, steam.
func _build_geyser() -> void:
	var stain := GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.STAIN, Vector2(GEYSER_RADIUS, GEYSER_RADIUS),
			Color.BLACK, Color(0.015, 0.03, 0.035, 0.5), 0.45, 0.012)
	GroundFx.set_param(stain, &"noise_amount", 0.5)
	GroundFx.set_param(stain, &"noise_scale", 2.5)
	add_child(stain)
	var collar := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.66
	tor.outer_radius = 1.1
	tor.rings = 20
	tor.ring_segments = 8
	collar.mesh = tor
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.25, 0.26, 0.27)
	cm.roughness = 0.92
	collar.material_override = cm
	collar.scale = Vector3(1, 0.42, 1)
	collar.position.y = 0.04
	add_child(collar)
	_panel = _surface(1, Vector2(0.78, 0.78), Vector2(1.6, 1.6), 0.07)
	_steam = GroundFx.steam(0.4, 4)
	_steam.position.y = 0.2
	add_child(_steam)
	_spray = GroundFx.spray(0.8)
	_spray.position.y = 0.2
	add_child(_spray)
	_ring = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CLOSING, Vector2(GEYSER_RADIUS, GEYSER_RADIUS),
			GroundFx.DANGER, Color(GroundFx.DANGER, 0.14), 0.1, 0.03)
	_ring.visible = false
	add_child(_ring)


## Mire: glossy peat with an uneven, muddy lip, and a few reeds standing in it at the edge.
func _build_mire() -> void:
	var damp := GroundFx.decal(GroundFx.Shape.RECT, GroundFx.Mode.STAIN, size * 0.5 + Vector2(0.5, 0.5),
			Color.BLACK, Color(0.04, 0.035, 0.02, 0.45), 0.7, 0.01)
	GroundFx.set_param(damp, &"noise_amount", 0.8)
	damp.visible = not oval      # its square stain would show past the round lip
	add_child(damp)
	_panel = _surface(2, size * 0.5, size + Vector2(1.0, 1.0), 0.02)
	_set_surface("oval", 1.0 if oval else 0.0)
	var reeds := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(int(position.x), int(position.z)))
	var half := size * 0.5
	for i in int((size.x + size.y) * 1.6):
		# A clump on the edge (pushed a little inward).
		var side := rng.randi() % 4
		var u := rng.randf_range(-1.0, 1.0)
		var at := Vector3(half.x * u, 0, half.y * (1 if side == 0 else -1)) if side < 2 else Vector3(half.x * (1 if side == 2 else -1), 0, half.y * u)
		at -= Vector3(signf(at.x) * rng.randf_range(0.1, 0.5) * float(side >= 2), 0, signf(at.z) * rng.randf_range(0.1, 0.5) * float(side < 2))
		if oval:
			var turn := (float(side) + u * 0.5) * PI * 0.5
			at = Vector3(cos(turn) * half.x, 0, sin(turn) * half.y) * rng.randf_range(0.82, 0.96)
		for k in 3:
			var h := rng.randf_range(0.45, 0.9)
			var lean := Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.15, 0.15))
			var base := at + Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12))
			var ang := rng.randf() * PI
			var w := Vector3(cos(ang), 0, sin(ang)) * 0.03
			st.set_color(Color(0.16, 0.19, 0.07))
			st.add_vertex(base - w)
			st.add_vertex(base + w)
			st.set_color(Color(0.36, 0.38, 0.16))
			st.add_vertex(base + lean + Vector3(0, h, 0))
	st.generate_normals()
	reeds.mesh = st.commit()
	var rm := StandardMaterial3D.new()
	rm.vertex_color_use_as_albedo = true
	rm.cull_mode = BaseMaterial3D.CULL_DISABLED
	rm.roughness = 0.85
	reeds.material_override = rm
	reeds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # small foliage: no shadow
	add_child(reeds)


## Spore trap: a mossy mound of fat puffball caps (none for a lone cloud), and the cloud.
func _build_spores() -> void:
	if not one_shot:
		_panel = MeshInstance3D.new()
		var mound := SphereMesh.new()
		mound.radius = 1.05
		mound.height = 0.5
		_panel.mesh = mound
		var mm := StandardMaterial3D.new()
		mm.albedo_color = Color(0.17, 0.2, 0.1)
		mm.roughness = 1.0
		_panel.material_override = mm
		_panel.position.y = 0.02
		add_child(_panel)
		_caps = MeshInstance3D.new()
		var st := SurfaceTool.new()
		var caps := [[Vector3(0, 0.22, 0), 0.38], [Vector3(0.48, 0.14, 0.2), 0.27], [Vector3(-0.42, 0.13, 0.32), 0.3],
				[Vector3(0.1, 0.12, -0.5), 0.26], [Vector3(-0.5, 0.08, -0.25), 0.2], [Vector3(0.55, 0.08, -0.32), 0.18]]
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for c in caps:
			var sph := SphereMesh.new()
			sph.radius = c[1]
			sph.height = c[1] * 1.5
			sph.radial_segments = 14
			sph.rings = 7
			st.append_from(sph, 0, Transform3D(Basis(), c[0]))
		_caps.mesh = st.commit()   # one surface: one draw call
		_caps_mat = StandardMaterial3D.new()
		_caps_mat.albedo_color = Color(0.62, 0.53, 0.4)
		_caps_mat.roughness = 0.7
		_caps.material_override = _caps_mat
		_caps.position.y = 0.12
		add_child(_caps)
		_jets = GroundFx.spore_jets(0.5)
		_jets.position.y = 0.4
		add_child(_jets)
		_ring = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CLOSING, Vector2(cloud_radius, cloud_radius),
				GroundFx.DANGER, Color(GroundFx.DANGER, 0.12), 0.1, 0.03)
		_ring.visible = false
		add_child(_ring)
	_cloud = Node3D.new()
	add_child(_cloud)
	_spores = GroundFx.spores(cloud_radius)
	_spores.emitting = false
	_cloud.add_child(_spores)
	_cloud_ring = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CRAWL, Vector2(cloud_radius, cloud_radius),
			Color(GroundFx.SPORE, 0.5), Color(GroundFx.SPORE, 0.1), 0.07, 0.025)
	GroundFx.set_param(_cloud_ring, &"noise_amount", 0.7)
	_cloud_ring.visible = false
	_cloud.add_child(_cloud_ring)
	_set_trap(Trap.CLOUD if one_shot else Trap.ARMED)


## Toxic pool: sludge in green-violet with bubbles that never stop; wading in makes it froth (warn).
func _build_toxic() -> void:
	var damp := GroundFx.decal(GroundFx.Shape.RECT, GroundFx.Mode.STAIN, size * 0.5 + Vector2(0.5, 0.5),
			Color.BLACK, Color(0.05, 0.07, 0.04, 0.5), 0.7, 0.01)
	GroundFx.set_param(damp, &"noise_amount", 0.8)
	add_child(damp)
	_panel = _surface(3, size * 0.5, size + Vector2(3.4, 3.4), 0.02)   # room for the bulge and the bank
	_bubbles = GroundFx.bubbles(minf(size.x, size.y) * 0.4)
	add_child(_bubbles)
	_ring = GroundFx.decal(GroundFx.Shape.RECT, GroundFx.Mode.CRAWL, size * 0.5,
			GroundFx.DANGER, Color(GroundFx.DANGER, 0.0), 0.08, 0.03)
	_ring.visible = false
	add_child(_ring)
	if charged:   # step 222: a shock puddle: a pale aether-blue sheen over the pool, crackling
		var sheen := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = minf(size.x, size.y) * 0.5
		cm.bottom_radius = cm.top_radius
		cm.height = 0.01
		sheen.mesh = cm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.35, 0.9, 1.0, 0.45)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.emission_enabled = true
		mat.emission = Color(0.35, 0.9, 1.0)
		mat.emission_energy_multiplier = 1.2
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sheen.material_override = mat
		sheen.position.y = 0.05
		sheen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sheen)


## Toxic pools that touch side by side read as one pond (step 180): each shared side runs on under
## its neighbour (the shader's `join`), so no bank or edge is drawn between them. Looks only.
static func join_pools(pools: Array) -> void:
	for a in pools:
		var j := Vector4.ZERO
		for b in pools:
			if a == b:
				continue
			var d: Vector3 = (b as FloorHazard).position - (a as FloorHazard).position
			var span: Vector2 = ((a as FloorHazard).size + (b as FloorHazard).size) * 0.5
			if absf(absf(d.x) - span.x) < 0.1 and absf(d.z) < 0.1:
				j[0 if d.x < 0.0 else 1] = 1.0
			elif absf(absf(d.z) - span.y) < 0.1 and absf(d.x) < 0.1:
				j[2 if d.z < 0.0 else 3] = 1.0
		(a as FloorHazard)._set_surface(&"join", j)


func _animate_toxic() -> void:
	var warn := clampf(_grace / TOXIC_WARN, 0.0, 1.0) if active else 0.0
	var live := 1.0 if active and _grace >= TOXIC_WARN else 0.0
	_set_surface(&"warn", warn * (1.0 - live))
	_set_surface(&"live", live)
	if _ring:
		_ring.visible = warn > 0.0 and live == 0.0
	if _bubbles:
		_bubbles.emitting = active
		_bubbles.speed_scale = 1.0 + 1.5 * warn + 1.0 * live
		_bubbles.amount_ratio = 0.35 + 0.65 * maxf(warn, live)


## Grasping roots: a tangle of dark tendrils round a low mound. Idle they lie low and sway a little;
## the warning is a rustle (they rise and shake) with a red ring closing in; live they snap shut
## upright; then they slump and creep out again as they re-arm.
func _build_roots() -> void:
	if one_shot:   # a Rootstalker's snare: the roots tear up out of bare ground
		_build_root_fingers()
		return
	var mound := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 1.0
	sph.height = 0.3
	mound.mesh = sph
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.13, 0.1, 0.07)
	mm.roughness = 1.0
	mound.material_override = mm
	mound.position.y = 0.02
	add_child(mound)
	_panel = mound
	_build_root_fingers()


func _build_root_fingers() -> void:
	_roots = MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(int(position.x), int(position.z)))
	for i in 9:
		var ang := TAU * float(i) / 9.0 + rng.randf_range(-0.2, 0.2)
		var out := Vector3(cos(ang), 0, sin(ang))
		var base := out * rng.randf_range(0.5, 1.2)
		var tip := out * rng.randf_range(0.25, 0.7) + Vector3(0, rng.randf_range(0.8, 1.3), 0)
		var side := Vector3(-out.z, 0, out.x) * 0.09
		var mid := base.lerp(tip, 0.5) + out * 0.25 + Vector3(0, 0.1, 0)
		for seg in [[base, mid, 0.13, 0.085], [mid, tip, 0.085, 0.02]]:
			var a: Vector3 = seg[0]
			var b: Vector3 = seg[1]
			var wa: float = seg[2]
			var wb: float = seg[3]
			var sa := side.normalized() * wa
			var sb := side.normalized() * wb
			st.set_color(Color(0.09, 0.055, 0.03))
			st.add_vertex(a - sa)
			st.add_vertex(a + sa)
			st.set_color(Color(0.2, 0.13, 0.06))
			st.add_vertex(b + sb)
			st.add_vertex(a - sa)
			st.add_vertex(b + sb)
			st.add_vertex(b - sb)
	st.generate_normals()
	_roots.mesh = st.commit()
	_roots_mat = StandardMaterial3D.new()
	_roots_mat.vertex_color_use_as_albedo = true
	_roots_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_roots_mat.roughness = 0.9
	_roots.material_override = _roots_mat
	_roots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_roots)
	_ring = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CLOSING, Vector2(ROOTS_RADIUS, ROOTS_RADIUS),
			GroundFx.DANGER, Color(GroundFx.DANGER, 0.12), 0.1, 0.03)
	_ring.visible = false
	add_child(_ring)


func _animate_roots() -> void:
	if _roots == null:
		return
	var sand := Color(1, 1, 1)
	if not active:
		# Withered: grey, flat on the ground.
		_roots.scale = Vector3(1.0, 0.18, 1.0)
		_roots_mat.albedo_color = Color(0.45, 0.45, 0.45)
		_ring.visible = false
		return
	match trap:
		Trap.ARMED:
			_roots.scale = Vector3(1.0, 0.35 + 0.04 * sin(_vis_t * 1.7), 1.0)
			_roots_mat.albedo_color = sand
			_ring.visible = false
		Trap.HISSING:
			var k := clampf(_trap_t / ROOTS_WARN, 0.0, 1.0)
			var shake := 0.05 * sin(_vis_t * 55.0)
			_roots.scale = Vector3(1.0 + shake, 0.35 + 0.55 * k, 1.0 - shake)
			_roots.rotation.y = 0.12 * sin(_vis_t * 40.0) * k
			_roots_mat.albedo_color = sand
			_ring.visible = true
			GroundFx.set_param(_ring, &"progress", k)
		Trap.CLOUD:
			_roots.scale = Vector3(0.62, 1.5, 0.62)   # snapped shut: upright, drawn in
			_roots.rotation.y = 0.0
			_roots_mat.albedo_color = Color(0.85, 0.85, 0.85)
			_ring.visible = false
		Trap.SPENT:
			var k := clampf(_trap_t / roots_rearm(), 0.0, 1.0)
			_roots.scale = Vector3(1.0, lerpf(0.15, 0.35, k), 1.0)
			_roots.rotation.y = 0.0
			_roots_mat.albedo_color = Color(0.6, 0.6, 0.6).lerp(sand, k)
			_ring.visible = false


## Moves every look on: warnings blink and close, arcs jump, caps breathe, ripples spread.
func _animate(delta: float) -> void:
	_vis_t += delta
	match kind:
		Kind.SHOCK:
			_animate_shock(delta)
		Kind.GEYSER, Kind.COOLANT:
			_animate_geyser()
		Kind.CONVEYOR:
			_animate_conveyor()
		Kind.MIRE:
			_animate_mire(delta)
		Kind.SAND:
			_animate_sand(delta)
		Kind.POISON:
			_animate_spores()
		Kind.TOXIC:
			_animate_toxic()
		Kind.ROOTS:
			_animate_roots()
	_set_surface(&"off", 0.0 if active else 1.0)


func _animate_shock(delta: float) -> void:
	var ph := phase()
	var c := _clock()
	var warn := 0.0
	var flick := 1.0
	if ph == Phase.WARN:
		warn = clampf((c - shock_off()) / SHOCK_WARN, 0.0, 1.0)
		# Blinks faster as it gets closer to going live.
		flick = 1.0 if fmod(_vis_t * (5.0 + 12.0 * warn), 1.0) < 0.55 else 0.2
	var live := ph == Phase.LIVE
	if quartz and _ring:
		_ring.visible = live or warn > 0.0
		GroundFx.set_param(_ring, &"progress", 1.0 if live else warn)
	_set_surface(&"warn", 1.0 if live else warn)
	_set_surface(&"flicker", flick)
	_set_surface(&"live", 1.0 if live else 0.0)
	if _arcs == null:
		return
	_arcs.visible = live
	_sparks.visible = live
	if _sparks.emitting != live:
		_sparks.emitting = live
	if live:
		_arc_t -= delta
		if _arc_t <= 0.0:
			_arc_t = ARC_EVERY
			_rebuild_arcs()
	elif ph == Phase.OFF and active:
		# Now and then a tiny harmless spark at one node: it says "electric" without saying "danger".
		_spark_wait -= delta
		if _spark_wait <= 0.0:
			_spark_wait = randf_range(1.2, 3.2)
			var half := size * 0.5 - Vector2(0.5, 0.5)
			_spark_idle.position = Vector3(snappedf(randf_range(-half.x, half.x), 0.5), 0.08, snappedf(randf_range(-half.y, half.y), 0.5))
			_spark_idle.visible = true
			_spark_idle.restart()
			_sound("shock_tick", -20.0, _spark_idle.position)


func _animate_geyser() -> void:
	var c := _clock()
	var warn_at := geyser_period() - GEYSER_WARN
	var warn := clampf((c - warn_at) / GEYSER_WARN, 0.0, 1.0) if c >= warn_at and active else 0.0
	if _ring:
		_ring.visible = warn > 0.0
		GroundFx.set_param(_ring, &"progress", warn)
	_set_surface(&"warn", warn)
	_set_surface(&"live", clampf(1.0 - c / 0.8, 0.0, 1.0))   # foam just after a burst
	if _panel:
		# The pool rises as it warns, drains after the burst.
		_panel.position.y = 0.07 + 0.08 * warn + 0.1 * randf() * warn * warn
	if _steam:
		_steam.emitting = active
		_steam.speed_scale = 1.0 + 2.0 * warn


## Quicksand: a pale, slightly dished sheet with a darker damp stain at its edge.
func _build_sand() -> void:
	var damp := GroundFx.decal(GroundFx.Shape.RECT, GroundFx.Mode.STAIN, size * 0.5 + Vector2(0.3, 0.3),
			Color.BLACK, Color(0.3, 0.24, 0.12, 0.4), 0.5, 0.01)
	add_child(damp)
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	m.mesh = pm
	m.material_override = EnvMaterials.quicksand(sand_tint)
	m.position.y = 0.02
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	_panel = m


## The sand rises up whoever is sinking (a pale cuff at the feet that grows with the meter), and
## whoever wades leaves a ripple. Meter 0 frees the cuff.
func _animate_sand(delta: float) -> void:
	if not is_inside_tree():
		return
	var look := (_panel as MeshInstance3D).material_override as ShaderMaterial
	if pull > 0.0 and _swirl < 1.0:   # the whirl winds up over about 2 s
		_swirl = minf(_swirl + delta * 0.5, 1.0)
		look.set_shader_parameter("swirl", _swirl)
	if pull_to != _sink_at:
		_sink_at = pull_to
		look.set_shader_parameter("sink", Vector2(pull_to.x, pull_to.z))
	for p in _players_on():
		var id: int = p.get_instance_id()
		var k: float = _sink.get(id, 0.0)
		var mound: MeshInstance3D = _mounds.get(id)
		if k > 0.02 and mound == null:
			mound = MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.5
			cm.bottom_radius = 0.7
			cm.height = 1.0
			mound.mesh = cm
			mound.material_override = EnvMaterials.flat(sand_tint.lightened(0.05))
			mound.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mound)
			_mounds[id] = mound
		if mound != null:
			mound.global_position = _pos(p) + Vector3(0, k * 0.9 * 0.5, 0)
			mound.scale = Vector3(1, maxf(k * 0.9, 0.01), 1)
			mound.visible = k > 0.02
	for id in _mounds.keys():
		if sink_of_id(id) <= 0.02 and is_instance_valid(_mounds[id]):
			(_mounds[id] as Node3D).visible = false


func sink_of_id(id: int) -> float:
	return _sink.get(id, 0.0)


func _animate_mire(delta: float) -> void:
	# Whoever wades through leaves ripples behind them.
	if is_inside_tree():
		for p in _players_on():
			var at := _pos(p) - _pos(self)
			var id: int = p.get_instance_id()
			var last: Vector3 = _wade.get(id, Vector3.INF)
			if last == Vector3.INF or at.distance_to(last) > MIRE_RIPPLE_STEP:
				_wade[id] = at
				ripple_at(_pos(p))
	var packed := PackedVector4Array()
	var keep: Array = []
	for r in _ripples:
		var v: Vector4 = r
		v.z += delta
		if v.z < 2.0:
			keep.append(v)
	_ripples = keep
	for i in 4:
		packed.append(_ripples[_ripples.size() - 1 - i] if i < _ripples.size() else Vector4.ZERO)
	_set_surface(&"ripples", packed)


func _sound(sound: String, db: float, local: Vector3 = Vector3(0, 0.3, 0)) -> void:
	if is_inside_tree():
		Sfx.play(sound, global_position + local, db)


## Starts a ripple in the mire at world point `at` (wading feet; the gallery view).
func ripple_at(at: Vector3) -> void:
	var me := _pos(self)
	_ripples.append(Vector4(at.x - me.x, at.z - me.z, 0.0, 1.0))
	if _ripples.size() > 4:
		_ripples.pop_front()


func _animate_spores() -> void:
	if _caps == null:
		return
	var grey := Color(0.32, 0.31, 0.28)
	var sand := Color(0.62, 0.53, 0.4)
	if not active:
		# Switched off: caps shrunken and grey, no ring, no cloud.
		_caps.scale = Vector3(1.0, 0.4, 1.0)
		_caps_mat.albedo_color = grey
		_ring.visible = false
		return
	match trap:
		Trap.ARMED:
			_caps.scale = Vector3.ONE * (1.0 + 0.045 * sin(_vis_t * 2.4))
			_caps_mat.albedo_color = sand
			_ring.visible = false
		Trap.HISSING:
			var k := clampf(_trap_t / POISON_HISS, 0.0, 1.0)
			_caps.scale = Vector3(1.0 + 0.3 * k, 1.0 + 0.45 * k, 1.0 + 0.3 * k) + Vector3.ONE * 0.03 * sin(_vis_t * 60.0)
			_caps_mat.albedo_color = sand.lerp(Color(0.75, 0.62, 0.45), k)
			_ring.visible = true
			GroundFx.set_param(_ring, &"progress", k)
		Trap.CLOUD:
			_caps.scale = Vector3(1.0, 0.5, 1.0)
			_caps_mat.albedo_color = grey
			_ring.visible = false
		Trap.SPENT:
			# Slowly filling again: how full the caps are shows how soon it re-arms.
			var k := clampf(_trap_t / poison_rearm(), 0.0, 1.0)
			_caps.scale = Vector3(1.0, lerpf(0.5, 1.0, k), 1.0)
			_caps_mat.albedo_color = grey.lerp(sand, k)
			_ring.visible = false


## Minimap shape kind for this hazard.
func map_kind() -> String:
	return ["shock", "vent", "mire", "poison", "toxic", "roots", "coolant", "conveyor", "sand"][kind]


# --- Lab set (plan row R3-02) -------------------------------------------------------------------

## A coolant vent: the vent's pool with a frost ring and pale vapour, so it reads as cold.
func _build_frost() -> void:
	var frost := GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.STAIN, Vector2(GEYSER_RADIUS, GEYSER_RADIUS),
			Color.BLACK, Color(0.7, 0.9, 1.0, 0.35), 0.5, 0.015)
	GroundFx.set_param(frost, &"noise_amount", 0.6)
	add_child(frost)


## Cracked grating over cable: the shock panel's lab look. Aether-blue arcs, a cable under the slats.
func _build_lab_grate(dims: Vector2) -> void:
	_set_surface(&"storm", Color(0.55, 0.85, 1.0))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.06, 0.07, 0.08)
	mat.roughness = 0.6
	for i in 3:
		var cable := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.07
		cyl.bottom_radius = 0.07
		cyl.height = dims.x
		cable.mesh = cyl
		cable.material_override = mat
		cable.rotation = Vector3(0, 0, PI * 0.5)
		cable.position = Vector3(0, 0.012, (float(i) - 1.0) * dims.y * 0.25)
		add_child(cable)


## The conveyor's direction as a unit vector on the floor (x, z).
func conveyor_dir() -> Vector2:
	return Vector2.from_angle(heading)


## Flip the lane (a switch in a puzzle).
func reverse_conveyor() -> void:
	heading = fposmod(heading + PI, TAU)
	if is_inside_tree():
		_animate_conveyor()


## Carries everyone on the lane along it at CONVEYOR_SPEED: players are shoved, enemies knocked
## (nothing is hurt). Bosses and travelling enemies ignore it, as for any push.
func _update_conveyor(delta: float) -> void:
	var d := conveyor_dir()
	var v := Vector3(d.x, 0, d.y)
	for p in _players_on():
		p.shove(v * CONVEYOR_SPEED)
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e != null and not e.is_dead() and covers(e.global_position):
			e.knock(v, CONVEYOR_SPEED * delta)


const BELT_SHADER := """
shader_type spatial;
render_mode cull_back;
uniform vec2 half_size = vec2(2.5, 2.5);
uniform float scroll = 0.0;
uniform float off = 0.0;
uniform vec2 dir = vec2(1.0, 0.0);
varying vec2 lp;
void vertex() { lp = VERTEX.xz; }
void fragment() {
	// Chevrons point along local +x and slide with `scroll`; the shape carries the direction, not colour.
	float x = dot(lp, dir) * 1.4 - scroll;
	float side = lp.x * dir.y - lp.y * dir.x;
	float chev = abs(fract(x) - 0.5) * 2.0;
	float arrow = step(abs(side) * 0.7, 0.55 - chev * 0.55) * step(0.6, chev) ;
	vec2 d = half_size - abs(lp);
	float rail = 1.0 - smoothstep(0.1, 0.16, min(d.x, d.y));
	vec3 belt = mix(vec3(0.09, 0.1, 0.11), vec3(0.05, 0.05, 0.06), off);
	ALBEDO = belt + vec3(0.32, 0.34, 0.36) * arrow * (1.0 - off) + vec3(0.2, 0.22, 0.24) * rail;
	ROUGHNESS = 0.7;
}
"""
var _belt_mat: ShaderMaterial
var _belt_t := 0.0


func _build_conveyor() -> void:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size - Vector2(0.2, 0.2)
	m.mesh = pm
	var sh := Shader.new()
	sh.code = BELT_SHADER
	_belt_mat = ShaderMaterial.new()
	_belt_mat.shader = sh
	_belt_mat.set_shader_parameter("half_size", (size - Vector2(0.2, 0.2)) * 0.5)
	m.material_override = _belt_mat
	m.position.y = 0.03
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	_panel = m


func _animate_conveyor() -> void:
	if _belt_mat == null:
		return
	if active:
		_belt_t += 0.016 * CONVEYOR_SPEED * 0.7
	_belt_mat.set_shader_parameter("scroll", _belt_t)
	_belt_mat.set_shader_parameter("off", 0.0 if active else 1.0)
	_belt_mat.set_shader_parameter("dir", conveyor_dir())
