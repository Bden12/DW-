class_name DeepLight
extends Node3D
## Where it is safe in the Lantern Deep (step 402, GDD 20). One list of light circles (the beetle, thrown glowseeds,
## lit waylamps), read two ways: `light_at` for the rules and the Hush shader for the eyes, so the edge you see is the
## edge that counts. One full-screen pass however many lamps there are; no light nodes of its own.

const SHADER := "res://scripts/visuals/shaders/hush.gdshader"
const MAX := 12              # the shader's array

## Each: {node: Node3D (or null), at: Vector3, radius: float, power: float 0..1}
var lamps: Array[Dictionary] = []
var mat: ShaderMaterial
var grip := 0.0            # 0..1: how far the dark has closed on the player (DeepHush.grip)
var eyes := Vector4(0, 0, 1, 0)      # x, z, radius, strength: the little you still see round you in the dark
var _quad: MeshInstance3D


func _init() -> void:
	name = "DeepLight"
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


static func spot(l: Dictionary) -> Vector3:
	return (l.node as Node3D).global_position if is_instance_valid(l.node) else l.at


## Metres inside the nearest circle's edge, in plan: + is safe, - is out in the Hush.
func light_at(p: Vector3) -> float:
	var best := -INF
	for l in lamps:
		if l.power <= 0.01:
			continue
		var s := spot(l)
		best = maxf(best, l.radius * l.power - Vector2(p.x - s.x, p.z - s.z).length())
	return best


func _process(_delta: float) -> void:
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
	mat.set_shader_parameter(&"grip", grip)
	mat.set_shader_parameter(&"eyes", eyes)
	mat.set_shader_parameter(&"lights", out)
	mat.set_shader_parameter(&"light_count", use.size())
