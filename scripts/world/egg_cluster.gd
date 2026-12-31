class_name EggCluster
extends Node3D
## A clutch of swamp eggs (step 127, GDD 08): a smashable world object that hatches Leechlings.
## Built to be reused: the field's Leechling nest, the Hatching clutch event (smash them all
## within 20 s), the Blightheart's Brood and the siege's Leechling columns all place one and read
## its signals; none of those exist yet.
##
## Life: DORMANT (eggs sit, nothing happens) -> PULSING (`arm`: the shells glow and throb for
## `pulse_time` s, the warning, never shortened on Hard) -> HATCHED (`count` hatchlings climb out of
## it, SpawnStyle "hatch"). Any blow smashes it in DORMANT or PULSING: SMASHED, nothing hatches.
## A smashed or hatched cluster leaves its shells.
##
## API: `place(parent, at, kind, count, ...)`, `arm(pulse_time)`, `hatch_now()`, `smash()`,
## `phase`, `pulse_left()`, `hatchlings`, `tag`, `latch_target` (hatchlings that latch onto a ward
## instead of hunting you: the siege), `in_tag` / `all_smashed` / `smash_all` for events, signals
## `pulsing`, `hatched`, `smashed`.

signal pulsing(cluster: EggCluster)
signal hatched(cluster: EggCluster, enemies: Array)
signal smashed(cluster: EggCluster)

enum Phase { DORMANT, PULSING, HATCHED, SMASHED }

const GROUP := &"egg_clusters"
## The warning before the hatch, in seconds.
const PULSE_TIME := 2.0
## Reach of a blow, from the middle of the clutch.
const RADIUS := 0.7
const SHELL := Color(0.44, 0.52, 0.3)   # step 180: wet, sickly green-grey (was a bread-roll tan)
const GLOW := Color(0.85, 1.0, 0.35)
## Step 222 (R3-07): the specimen tank, region 3's reskin of the clutch. Same life, a glass tank of
## fluid in place of the eggs: cracked (`arm`) it drains over TANK_DRAIN s, then hatches Splicerlings;
## any blow before that smashes it (nothing hatches). Its look is the only thing that differs.
## Step 304 (R4-07): a fallen-star husk, region 4's reskin of the clutch. The same life and hatch timing, a
## dark star-glass shell with a gold-white glow in place of the eggs; it hatches Starmotes by default.
const HUSK_SHELL := Color(0.26, 0.28, 0.4)
const HUSK_GLOW := Color(1.0, 0.95, 0.75)
const TANK_DRAIN := 15.0
const TANK_GLASS := Color(0.55, 0.85, 0.95, 0.28)
const TANK_FLUID := Color(0.3, 0.95, 0.85)

var kind := "Leechling"
## "eggs" (swamp, the default) or "tank" (a specimen tank, step 222).
var style := "eggs"   # "eggs" | "tank" | "husk" (step 304)
var count := 3
var level := 1
var variant: Enums.Variant = Enums.Variant.NORMAL
var mode: Enums.Mode = Enums.Mode.NORMAL
## What an event or a boss calls this clutch by (in_tag, all_smashed).
var tag: StringName = &""
## Where the hatchlings go: set, they latch onto this (a ward) instead of hunting the player.
var latch_target: Node3D
## The room group the hatchlings join (&"" in the field).
var room: StringName = &""
var phase: Phase = Phase.DORMANT
var hatchlings: Array = []
var rng := Sim.dice()
var look_seed := 0
## Builds one hatchling at a spot (default: `kind` from SliceContent). A scene that wants its own
## sets it, as AmbushRoom does for its waves.
var make := Callable()

var _t := 0.0
var _pulse_time := PULSE_TIME
var _eggs: Array[MeshInstance3D] = []
var _base: Array[Vector3] = []
var _glow: StandardMaterial3D
var _spawn: SpawnStyle
## Smashed and hatched clutches, for the bot run's report.
static var smashes := 0
static var hatches := 0


## Puts a dormant clutch down at `at`.
static func place(parent: Node, at: Vector3, p_kind: String = "Leechling", p_count: int = 3,
		p_level: int = 1, p_mode: Enums.Mode = Enums.Mode.NORMAL, p_tag: StringName = &"",
		p_style: String = "eggs") -> EggCluster:
	var c := EggCluster.new()
	c.style = p_style
	c.kind = p_kind
	c.count = maxi(p_count, 1)
	c.level = p_level
	c.mode = p_mode
	c.tag = p_tag
	Sim.reseed(c.rng)
	parent.add_child(c)
	WorldPos.place(c, Vector3(at.x, SpawnStyle.ground_y(parent, at), at.z))
	return c


## A specimen tank (step 222): a clutch with the tank look that hatches Splicerlings by default.
static func place_tank(parent: Node, at: Vector3, p_count: int = 4, p_level: int = 1,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, p_tag: StringName = &"") -> EggCluster:
	return place(parent, at, "Splicerling", p_count, p_level, p_mode, p_tag, "tank")


## A fallen-star husk (step 304): a clutch with the husk look that hatches Starmotes by default.
static func place_husk(parent: Node, at: Vector3, p_count: int = 4, p_level: int = 1,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, p_tag: StringName = &"") -> EggCluster:
	return place(parent, at, "Starmote", p_count, p_level, p_mode, p_tag, "husk")


func _ready() -> void:
	add_to_group("breakables")
	add_to_group(GROUP)
	_build_look()


## The eggs begin to throb; they hatch after `pulse_time` s unless smashed first.
func arm(pulse_time: float = -1.0) -> void:
	if phase != Phase.DORMANT:
		return
	if pulse_time < 0.0:
		pulse_time = TANK_DRAIN if style == "tank" else PULSE_TIME
	phase = Phase.PULSING
	_t = 0.0
	_pulse_time = maxf(pulse_time, 0.1)
	Sfx.play("egg_pulse", WorldPos.of(self) + Vector3(0, 0.4, 0), -4.0)
	pulsing.emit(self)


## Time left before it hatches while it pulses (0 otherwise).
func pulse_left() -> float:
	return maxf(_pulse_time - _t, 0.0) if phase == Phase.PULSING else 0.0


func is_live() -> bool:
	return phase == Phase.DORMANT or phase == Phase.PULSING


func _process(delta: float) -> void:
	_animate(delta)


func _physics_process(delta: float) -> void:
	advance(delta)


## The clock: callable by tests and tools. Hatches when the pulse has run its course.
func advance(delta: float) -> void:
	if phase != Phase.PULSING:
		return
	_t += delta
	if _t >= _pulse_time:
		hatch_now()


## Hatches at once (skipping the rest of the pulse). The warning is the caller's to give.
func hatch_now() -> Array:
	if not is_live():
		return []
	phase = Phase.HATCHED
	hatches += 1
	remove_from_group("breakables")
	Sfx.play("egg_hatch", global_position + Vector3(0, 0.4, 0))
	hatchlings.clear()
	var maker := make if make.is_valid() else _default_make
	var wrapped := func(at: Vector3) -> Enemy:
		var e: Enemy = maker.call(at)
		if e != null:
			hatchlings.append(e)
			if latch_target != null and e.has_method("latch_onto"):
				e.latch_onto(latch_target)
		return e
	_spawn = SpawnStyle.start(get_parent(), "hatch", global_position, wrapped, count, room)
	_burst_shells()
	_set_eggs(false)
	hatched.emit(self, hatchlings)
	return hatchlings


func _default_make(at: Vector3) -> Enemy:
	var e := SliceContent.make_enemy(kind)
	e.overload = OverloadLadder.of(self)
	e.setup(kind, level, variant, rng.randi() | 1, mode)
	if room != &"":
		e.add_to_group(room)
	get_parent().add_child(e)
	e.global_position = Vector3(at.x, maxf(at.y, 0.1), at.z)
	return e


## Smashes it: nothing hatches (true), or false when it is already smashed or hatched.
func smash() -> bool:
	if not is_live():
		return false
	phase = Phase.SMASHED
	smashes += 1
	remove_from_group("breakables")
	Sfx.play("egg_smash", WorldPos.of(self) + Vector3(0, 0.3, 0))
	_burst_shells()
	_set_eggs(false)
	smashed.emit(self)
	return true


## Whole and dormant again (step 664: Patient Nine's tanks, for a new try).
func restock() -> void:
	if phase == Phase.DORMANT:
		return
	phase = Phase.DORMANT
	_t = 0.0
	add_to_group("breakables")
	_set_eggs(true)


## A melee blow (the player's `_hit_breakables`).
func strike() -> bool:
	return smash()


func surface_distance(from: Vector3) -> float:
	return maxf(Vector2(from.x - global_position.x, from.z - global_position.z).length() - RADIUS, 0.0)


func break_note() -> String:
	return "smash"


# --- Events and bosses ----------------------------------------------------------------------

## Every clutch in `tree` carrying `tag`.
static func in_tag(tree: SceneTree, p_tag: StringName) -> Array:
	return tree.get_nodes_in_group(GROUP).filter(func(c): return c is EggCluster and c.tag == p_tag)


## Whether every clutch with `tag` (at least one) is smashed: the Hatching clutch's win.
static func all_smashed(tree: SceneTree, p_tag: StringName) -> bool:
	var list := in_tag(tree, p_tag)
	return not list.is_empty() and list.all(func(c): return c.phase == Phase.SMASHED)


## Arms every dormant clutch with `tag`; returns how many began to pulse.
static func arm_all(tree: SceneTree, p_tag: StringName, pulse_time: float = PULSE_TIME) -> int:
	var n := 0
	for c in in_tag(tree, p_tag):
		if c.phase == Phase.DORMANT:
			c.arm(pulse_time)
			n += 1
	return n


## Smashes every live clutch with `tag` (an event's reward or failure clean-up).
static func smash_all(tree: SceneTree, p_tag: StringName) -> int:
	var n := 0
	for c in in_tag(tree, p_tag):
		if c.smash():
			n += 1
	return n


# --- Look -----------------------------------------------------------------------------------

func _build_look() -> void:
	if style == "tank":
		_build_tank()
		return
	var r := RandomNumberGenerator.new()
	r.seed = look_seed if look_seed != 0 else int(global_position.x * 31.0 + global_position.z * 17.0) + 5
	_glow = StandardMaterial3D.new()
	_glow.albedo_color = HUSK_SHELL if style == "husk" else SHELL
	_glow.roughness = 0.2   # wet shells: the sun glints on them
	_glow.rim_enabled = true   # a pale membrane edge, so they read as soft eggs, not stones
	_glow.rim = 0.7
	_glow.rim_tint = 0.6
	_glow.emission_enabled = true
	_glow.emission = HUSK_GLOW if style == "husk" else GLOW
	_glow.emission_energy_multiplier = 0.0
	var slime := StandardMaterial3D.new()
	slime.albedo_color = Color(0.1, 0.13, 0.06)
	slime.roughness = 0.12
	var pad := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.62
	cm.bottom_radius = 0.7
	cm.height = 0.1
	pad.mesh = cm
	pad.material_override = slime
	pad.position.y = 0.04
	add_child(pad)
	for i in 5:
		var m := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		sm.radial_segments = 14
		sm.rings = 7
		m.mesh = sm
		m.material_override = _glow
		var a := TAU * i / 5.0 + r.randf() * 0.5
		var d := 0.0 if i == 0 else r.randf_range(0.26, 0.42)
		var s := r.randf_range(0.3, 0.42) if i == 0 else r.randf_range(0.22, 0.32)
		m.scale = Vector3(s, s * 1.3, s)
		m.position = Vector3(cos(a) * d, 0.1 + s * 0.6 + (0.1 if i == 0 else 0.0), sin(a) * d)
		add_child(m)
		_eggs.append(m)
		_base.append(m.scale)


## The tank: a glass cylinder over a steel plinth, filled with glowing fluid (`_eggs` holds the fluid,
## so smashing or hatching hides it). Cracked, the fluid level drops as the drain runs out.
func _build_tank() -> void:
	_glow = StandardMaterial3D.new()
	_glow.albedo_color = TANK_FLUID
	_glow.emission_enabled = true
	_glow.emission = TANK_FLUID
	_glow.emission_energy_multiplier = 0.5
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.28, 0.32, 0.36)
	steel.metallic = 0.7
	steel.roughness = 0.4
	var glass := StandardMaterial3D.new()
	glass.albedo_color = TANK_GLASS
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	var plinth := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.62
	pm.bottom_radius = 0.7
	pm.height = 0.18
	plinth.mesh = pm
	plinth.material_override = steel
	plinth.position.y = 0.09
	add_child(plinth)
	var fluid := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 0.5
	fm.bottom_radius = 0.5
	fm.height = 1.6
	fluid.mesh = fm
	fluid.material_override = _glow
	fluid.position.y = 0.18 + 0.8
	add_child(fluid)
	_eggs.append(fluid)
	_base.append(fluid.scale)
	var tube := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.54
	tm.bottom_radius = 0.54
	tm.height = 1.7
	tube.mesh = tm
	tube.material_override = glass
	tube.position.y = 0.18 + 0.85
	add_child(tube)
	var cap := MeshInstance3D.new()
	cap.mesh = pm
	cap.material_override = steel
	cap.position.y = 0.18 + 1.75
	add_child(cap)


func _set_eggs(on: bool) -> void:
	for e in _eggs:
		e.visible = on


## Dormant: still. Pulsing: the shells throb, faster as the hatch nears.
func _animate(_delta: float) -> void:
	if phase != Phase.PULSING or _glow == null:
		return
	var left := pulse_left()
	if style == "tank":   # the fluid drains and the glow flickers faster
		var left_k := clampf(left / _pulse_time, 0.05, 1.0)
		_eggs[0].scale = Vector3(1.0, left_k, 1.0)
		_eggs[0].position.y = 0.18 + 0.8 * left_k
		_glow.emission_energy_multiplier = 0.2 + (0.5 + 0.5 * sin(_t * lerpf(4.0, 16.0, 1.0 - left_k))) * 0.6   # step 514: throbs, no longer washes white
		return
	var rate := lerpf(5.0, 14.0, 1.0 - clampf(left / _pulse_time, 0.0, 1.0))
	var beat := 0.5 + 0.5 * sin(_t * rate)
	_glow.emission_energy_multiplier = 0.15 + beat * 0.8
	for i in _eggs.size():
		_eggs[i].scale = _base[i] * (1.0 + 0.1 * beat * (1.0 if i % 2 == 0 else 0.7))


func _burst_shells() -> void:
	if not is_inside_tree():
		return
	ImpactFx.burst(get_parent(), global_position + Vector3(0, 0.3, 0), Vector3.UP, SHELL, 9)
	ImpactFx.burst(get_parent(), global_position + Vector3(0, 0.15, 0), Vector3.UP, Color(0.5, 0.7, 0.2), 5)
