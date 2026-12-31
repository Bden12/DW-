class_name DeepLight
extends Node3D
## Where it is safe in the Lantern Deep (step 402, GDD 20). One list of light circles (the beetle, thrown glowseeds,
## lit waylamps), read two ways: `light_at` for the rules and the Hush shader for the eyes, so the edge you see is the
## edge that counts. One full-screen pass however many lamps there are; no light nodes of its own.

const SHADER := "res://scripts/visuals/shaders/hush.gdshader"
const MAX := 24              # the shader's array
const MAX_VEILS := 16        # and that of the enemies the dark hides (step 451)
const GROUP := &"deep_light"
const FLAME := Color(1.0, 0.62, 0.28)
const FLAMES := 4            # fires that cast real light; the rest only hold off the Hush
const DYING := 0.5           # seconds a fire's circle takes to go

## Each: {node: Node3D (or null), at: Vector3, radius: float, power: float 0..1}
var lamps: Array[Dictionary] = []
var mat: ShaderMaterial
var grip := 0.0            # 0..1: how far the dark has closed on the player (DeepHush.grip)
var eyes := Vector4(0, 0, 1, 0)      # x, z, radius, strength: the little you still see round you in the dark
var lent := 0.0            # seconds of gear light used up (step 676), and whether it has gone out
var guttered := false
var _quad: MeshInstance3D
var _fires: Array[Dictionary] = []      # {lamp, left, on: what burns, or null}
var _veils: Array[Vector4] = []         # x, z, radius, strength 0..1


func _init() -> void:
	name = "DeepLight"
	add_to_group(GROUP)
	mat = ShaderMaterial.new()
	mat.shader = load(SHADER)
	mat.render_priority = Material.RENDER_PRIORITY_MIN   # before every other see-through thing: danger marks stay bright
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	_quad = MeshInstance3D.new()
	_quad.mesh = q
	_quad.material_override = mat
	_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_quad.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)   # never culled: it covers the screen
	add_child(_quad)


## Adds a circle that follows `node` (or stays at `at`). Keep the dictionary to change its radius or power.
func add_lamp(node: Node3D, radius: float, power: float = 1.0, at: Vector3 = Vector3.ZERO) -> Dictionary:
	var l := {"node": node, "at": at, "radius": radius, "power": power}
	lamps.append(l)
	return l


func remove_lamp(l: Dictionary) -> void:
	for i in lamps.size():
		if is_same(lamps[i], l):
			lamps.remove_at(i)
			return


## The Lantern Deep's light, or null anywhere else.
static func here(from: SceneTree) -> DeepLight:
	var l := from.get_first_node_in_group(GROUP) as DeepLight if from != null else null
	return null if l == null or l.is_queued_for_deletion() else l


## Whether `p` lies out of every light of the Deep (false outside it).
static func is_dark(from: SceneTree, p: Vector3) -> bool:
	var l := here(from)
	return l != null and l.light_at(p) <= -DeepDungeon.SLACK


## Step 676: a circle Deep gear makes (DeepGear), on `on` or at `at`, one per `key`. It is lent: see `lend`.
static func gear(from: SceneTree, key: StringName, at: Vector3, radius: float, life: float, on: Node3D = null) -> void:
	var l := here(from)
	if l == null or l.guttered:
		return
	for f in l._fires:
		if f.get("key", &"") == key:
			f.left = 0.0      # `burn` clears it away
			f.lamp.power = 0.0
	fire(from, at, radius - Tuning.DEEP_FIRE_REACH, life, on)
	l._fires[-1]["key"] = key
	l._fires[-1].lamp["gear"] = true


## Gear's light is a loan: every second you are lit by nothing else uses it up, and only a real lamp gives it back. Used up, it is out
## until all of it is repaid. Returns true the moment it goes out.
func lend(delta: float, by_lamp: bool, by_gear: bool) -> bool:
	var c := Tuning.DEEP_GEAR_LIGHT
	if by_lamp:
		lent = maxf(lent - delta * float(c.repay), 0.0)
		guttered = guttered and lent > 0.0
	elif by_gear:
		lent += delta
		if lent >= float(c.lent):
			guttered = true
			for f in _fires:
				if f.has("key"):
					f.left = 0.0
					f.lamp.power = 0.0
			return true
	return false


## Fire is light (step 451): a circle `radius` wide at `at` for `life` seconds, a little wider than the flames. `on`: what burns, if it is
## a node; the circle goes when it does. Outside the Lantern Deep there is no DeepLight, and this does nothing.
static func fire(tree: SceneTree, at: Vector3, radius: float, life: float, on: Node3D = null) -> void:
	var l := here(tree)
	if l == null:
		return
	var wide: float = radius + Tuning.DEEP_FIRE_REACH
	var glow: OmniLight3D = null
	if l._fires.filter(func(f: Dictionary) -> bool: return f.glow != null).size() < FLAMES:
		glow = OmniLight3D.new()
		glow.light_color = FLAME
		glow.omni_range = wide * 1.7
		glow.light_specular = 0.2
		l.add_child(glow)
		glow.global_position = at + Vector3(0, 1.1, 0)
	l._fires.append({"lamp": l.add_lamp(on, wide, 1.0, at), "left": life, "on": on, "tied": on != null, "glow": glow})


func burn(delta: float) -> void:
	for i in range(_fires.size() - 1, -1, -1):
		var f := _fires[i]
		f.left -= delta
		if f.left <= 0.0 or (f.tied and not is_instance_valid(f.on)):
			remove_lamp(f.lamp)
			if f.glow != null:
				f.glow.queue_free()
			_fires.remove_at(i)
		else:
			f.lamp.power = clampf(f.left / DYING, 0.0, 1.0)
			if f.glow != null:
				f.glow.light_energy = f.lamp.power * (1.6 + 0.25 * sin(f.left * 13.0) + 0.15 * sin(f.left * 29.0))


## The enemies the dark hides this frame (DeepVeil): their bodies sink into the smoke and only what glows is left.
func veil(list: Array[Vector4]) -> void:
	_veils = list.slice(0, MAX_VEILS)


static func spot(l: Dictionary) -> Vector3:
	return (l.node as Node3D).global_position if is_instance_valid(l.node) else l.at


## Metres inside the nearest circle's edge, in plan: + is safe, - is out in the Hush.
## `gear` false: only the light nobody has to lend you (step 676).
func light_at(p: Vector3, gear := true) -> float:
	var best := -INF
	for l in lamps:
		if l.power <= 0.01 or (l.has("gear") and not gear):
			continue
		var s := spot(l)
		best = maxf(best, l.radius * l.power - Vector2(p.x - s.x, p.z - s.z).length())
	return best


func _process(delta: float) -> void:
	burn(delta)
	# The nearest lamps to the camera, if there are ever more than the shader holds.
	var use := lamps.filter(func(l: Dictionary) -> bool: return l.power > 0.01)
	if use.size() > MAX:
		var cam := get_viewport().get_camera_3d()
		var o := cam.global_position if cam else Vector3.ZERO
		use.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return spot(a).distance_squared_to(o) < spot(b).distance_squared_to(o))
		use = use.slice(0, MAX)
	var out: Array[Vector4] = []
	for l in use:
		var s := spot(l)
		out.append(Vector4(s.x, s.z, l.radius, l.power))
	while out.size() < MAX:
		out.append(Vector4.ZERO)
	var hid := _veils.duplicate()
	while hid.size() < MAX_VEILS:
		hid.append(Vector4.ZERO)
	mat.set_shader_parameter(&"veils", hid)
	mat.set_shader_parameter(&"veil_count", _veils.size())
	mat.set_shader_parameter(&"floor_y", global_position.y)
	mat.set_shader_parameter(&"grip", grip)
	mat.set_shader_parameter(&"eyes", eyes)
	mat.set_shader_parameter(&"lights", out)
	mat.set_shader_parameter(&"light_count", use.size())
