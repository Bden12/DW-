class_name GulperLair
extends Node3D
## Where a Wickgulper lies (step 474, GDD 20): what the fight is over, kept apart from the colossus. Four glowcaps, each a safe circle in the
## Hush. It eats them, one at a time, and each grows back; it never takes the last. Two of the cave's own hazards are awake along the walls from the
## start (step 679); in its second phase it drinks the beetle's lamp and all four are; toppled, it coughs the lamp up again.
## With a DeepLight (the Deep) a cap holds off the dark; without one (a test, a tool) it is only a light.

const BAIT := &"gulper_bait"            # glowseeds that lie burning (DeepThrown)
const CAPS := [Vector3(-8.5, 0, -5.5), Vector3(8.5, 0, -5.5), Vector3(-8.5, 0, 5.0), Vector3(8.5, 0, 5.0)]
## Where the hazards wake: clear of every cap, of the doorway and of the lampstead.
const WAKE := [Vector3(0, 0, -9.0), Vector3(14.5, 0, 0), Vector3(-14.5, 0, -1.0), Vector3(0, 0, 8.0)]
const CAP_SIZE := 2.4
const EATEN := 0.35                      # what is left of a cap, as a share of its size
const ENERGY := 2.6
const COLOR := DeepThrown.SEED_COLOR

var half := Vector2(15.5, 12.0)
var _lamp_fade: Tween
var light: DeepLight
var beetle: Glimmerwick
var biome := DeepBiome.WORKINGS
var mode: Enums.Mode = Enums.Mode.NORMAL
var overload := 0
var asleep := false                      # starts dark: its caps open one after another when the fight begins (`wake`)
var caps: Array[Dictionary] = []         # {at, lit, left (s until it is back), node, omni, circle}
var hazards: Array[Node3D] = []
var _stirred := 0                        # how many of WAKE are awake
var drunk := false                       # the beetle's lamp is in its belly
var _all := {}                           # the circle that lights the whole lair once it is won


func _ready() -> void:
	add_to_group("gulper_lair")
	for at: Vector3 in CAPS:
		_plant(at)
	_all = _circle(maxf(half.x, half.y) * 1.6, 0.0, Vector3.ZERO)


func _exit_tree() -> void:
	if light == null or not is_instance_valid(light):
		return
	light.remove_lamp(_all)
	for c in caps:
		light.remove_lamp(c.circle)


func _plant(at: Vector3) -> void:
	var n := MeshInstance3D.new()
	n.mesh = DeepKit.mesh(&"glowmoss")
	n.position = at
	n.scale = Vector3.ONE * CAP_SIZE * (EATEN if asleep else 1.0)
	n.rotation.y = at.x + at.z * 0.3
	add_child(n)
	var o := OmniLight3D.new()
	o.light_color = COLOR
	o.light_energy = 0.0 if asleep else ENERGY
	o.omni_range = Tuning.WG_CAP_LIGHT * 1.6
	o.omni_attenuation = 1.2
	o.light_volumetric_fog_energy = 0.6
	o.position = at + Vector3(0, 1.8, 0)
	add_child(o)
	caps.append({"at": at, "lit": not asleep, "left": 0.0, "node": n, "omni": o, "circle": _circle(Tuning.WG_CAP_LIGHT, 0.0 if asleep else 1.0, at)})


func _circle(radius: float, power: float, at: Vector3) -> Dictionary:
	if light == null:
		return {"node": null, "at": at, "radius": radius, "power": power}
	return light.add_lamp(null, radius, power, world(at))


func world(at: Vector3) -> Vector3:
	return to_global(at) if is_inside_tree() else position + at


# --- Its lights -----------------------------------------------------------------------------------------

func lit() -> int:
	return caps.filter(func(c: Dictionary) -> bool: return c.lit).size()


## What it goes for: a glowseed burning on the floor before anything, else the cap nearest `prey` that is far enough from `from` to run at.
## {} when there is only one cap left: it never takes the last. {"at": Vector3, "cap": index or -1, "seed": DeepThrown or null}, in the world.
func meal(prey: Vector3, from: Vector3, reach := 4.5) -> Dictionary:
	var best := {}
	var near := INF
	for s in get_tree().get_nodes_in_group(BAIT) if is_inside_tree() else []:
		var t := s as DeepThrown
		var here: Vector3 = (t.global_position - world(Vector3.ZERO)).abs()
		if t.is_queued_for_deletion() or here.x > half.x or here.z > half.y or t.left < 1.5:
			continue
		var d := _flat(t.global_position - from).length()
		if d >= reach and d < near:
			near = d
			best = {"at": _flat(t.global_position), "cap": -1, "seed": t}
	if not best.is_empty() or lit() < 2:
		return best
	for i in caps.size():
		if not caps[i].lit:
			continue
		var at := _flat(world(caps[i].at))
		var d := at.distance_to(_flat(prey))
		if at.distance_to(_flat(from)) >= reach and d < near:
			near = d
			best = {"at": at, "cap": i, "seed": null}
	return best


## Its jaws close on `m` (`meal`): the light is gone. False if there was nothing left there to eat.
func eat(m: Dictionary) -> bool:
	if m.get("seed") != null or m.get("cap", -1) < 0:
		if not is_instance_valid(m.get("seed")) or (m.seed as Node).is_queued_for_deletion():
			return false
		(m.seed as Node).queue_free()
		return true
	var c := caps[m.cap]
	if not c.lit:
		return false
	c.lit = false
	c.left = Tuning.WG_REGROW
	_show(c, false, 0.25)
	return true


func _show(c: Dictionary, on: bool, seconds: float) -> void:
	var power := 1.0 if on else 0.0
	var size := Vector3.ONE * CAP_SIZE * (1.0 if on else EATEN)
	if not is_inside_tree() or seconds <= 0.0:
		c.circle.power = power
		c.omni.light_energy = ENERGY * power
		c.node.scale = size
		return
	var t := create_tween().set_parallel()
	t.tween_method(func(v: float) -> void: c.circle.power = v, float(c.circle.power), power, seconds)
	t.tween_property(c.omni, "light_energy", ENERGY * power, seconds)
	t.tween_property(c.node, "scale", size, seconds).set_trans(Tween.TRANS_BACK if on else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _open_cap(i: int, seconds := 0.7) -> void:
	caps[i].lit = true
	caps[i].left = 0.0
	_show(caps[i], true, seconds)
	if is_inside_tree():
		Sfx.play("seed_wake", world(caps[i].at), -2.0, 0.85 + 0.05 * i)


func _physics_process(delta: float) -> void:
	grow(delta)


## Eaten caps grow back.
func grow(delta: float) -> void:
	if asleep:
		return
	for i in caps.size():
		if not caps[i].lit and caps[i].left > 0.0:
			caps[i].left -= delta
			if caps[i].left <= 0.0:
				_open_cap(i)


# --- The fight's turns ----------------------------------------------------------------------------------

## It begins: the caps open, one after another.
func wake() -> void:
	if not asleep:
		return
	asleep = false
	for i in caps.size():
		if is_inside_tree():
			caps[i].left = 0.05 + 0.25 * i
		else:
			_open_cap(i)


## It drinks the beetle's lamp, and the cave stirs. `mouth`: who drinks.
func drink(mouth: Node3D) -> void:
	if not drunk:
		drunk = true
		if is_inside_tree() and is_instance_valid(beetle):
			RewardFx.motes_to(self, beetle.global_position + Vector3(0, 1.8, 0), mouth, LodeHall.FLAME, 16)
		_beetle(0.0, 1.4)
	stir()


## Toppled: the lamp comes up again, for good.
func cough() -> bool:
	if not drunk:
		return false
	drunk = false
	_beetle(1.0, 0.8)
	return true


## The cave's own pair of hazards, by turns along the walls: the first `n` of WAKE's four. They run on the colossus's clock (`run`).
func stir(n := WAKE.size()) -> void:
	if not is_inside_tree():
		return
	var pair: Array = DeepHazards.PAIR[biome]
	while _stirred < mini(n, WAKE.size()):
		var i := _stirred
		_stirred += 1
		for h: Node3D in DeepHazards.build({"what": pair[i % 2], "at": WAKE[i], "along": PI / 2.0 if i % 3 == 0 else 0.0, "offset": 0.9 * i}, mode, overload):
			_add(h)


func _add(h: Node3D) -> void:
	h.ready.connect(h.set_physics_process.bind(false))
	hazards.append(h)
	if Engine.is_in_physics_frame():
		add_child.call_deferred(h)
	else:
		add_child(h)


## `near`: one within NEAR m of here that is at rest stays at rest (what strikes beside the colossus takes its turn).
func run(delta: float, near := Vector3.INF) -> void:
	for h in hazards:
		if is_instance_valid(h) and h.is_inside_tree() and (near == Vector3.INF or warns(h) or h.global_position.distance_to(near) > NEAR):
			h.advance(delta)


const NEAR := 7.5


static func warns(h: Node3D) -> bool:
	return h.look() in ["warn", "live", &"warn", &"live"]


## The one of the pair that strikes by itself, for a strike beside the colossus; the still ones (mire, spores) would only lie there.
const STRIKES := {DeepBiome.BASALT: DeepHazards.PIPES, DeepBiome.WORKINGS: DeepHazards.GEYSER, DeepBiome.CRYSTAL: DeepHazards.CRYSTAL,
	DeepBiome.FOSSIL: DeepHazards.ROCKS}

## One strike at `at` (the lair's own metres), its warning beginning now; `along`: which way a row of them lies. It is not in `hazards`: whoever asked runs
## it, for `strike_time` s, and frees it.
func strike(at: Vector3, along: float) -> Node3D:
	var h: Node3D = DeepHazards.build({"what": STRIKES[biome], "at": at, "along": along, "offset": 0.0}, mode, overload)[0]
	h.phase_offset = h.geyser_period() - FloorHazard.GEYSER_WARN if h is FloorHazard else h.rest()
	h.throws = false
	if h is FloorHazard:
		h.lifetime = strike_time(h)
	h.ready.connect(h.set_physics_process.bind(false))
	if Engine.is_in_physics_frame():
		add_child.call_deferred(h)
	else:
		add_child(h)
	return h


static func strike_time(h: Node3D) -> float:
	return FloorHazard.GEYSER_WARN + 0.9 if h is FloorHazard else h.period() - h.rest()


func calm() -> void:
	for h in hazards:
		if is_instance_valid(h):
			h.queue_free()
	hazards.clear()
	_stirred = 0


## The colossus is down: everything lights, and stays so.
func restore() -> void:
	calm()
	cough()
	asleep = false
	for i in caps.size():
		if not caps[i].lit:
			caps[i].left = 0.4 + 0.3 * i
	if is_inside_tree():
		create_tween().tween_method(func(v: float) -> void: _all.power = v, 0.0, 1.0, 2.2).set_trans(Tween.TRANS_CUBIC)
	else:
		_all.power = 1.0


## As it was before the fight (you fell, or it was left).
func reset() -> void:
	calm()
	drunk = false
	_beetle(1.0, 0.0)
	for c in caps:
		c.lit = true
		c.left = 0.0
		_show(c, true, 0.0)


## One fade at a time: a lamp given back while it is still going out must not be put out by the older fade.
func _beetle(power: float, seconds: float) -> void:
	if _lamp_fade != null:
		_lamp_fade.kill()
		_lamp_fade = null
	if not is_instance_valid(beetle) or beetle.circle.is_empty():
		return
	var circle := beetle.circle
	if seconds <= 0.0 or not is_inside_tree():
		circle.power = power
		beetle.dim = power
		return
	_lamp_fade = create_tween().set_parallel()
	var t := _lamp_fade
	t.tween_method(func(v: float) -> void: circle.power = v, float(circle.power), power, seconds)
	t.tween_property(beetle, "dim", power, seconds)


static func _flat(p: Vector3) -> Vector3:
	return Vector3(p.x, 0, p.z)
