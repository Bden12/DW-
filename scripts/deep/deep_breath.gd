class_name DeepBreath
extends DeepFall
## The Basalt Organ's breath (step 446, GDD 14 and 20): three mouths low in the stone, and the lane in front of them. A note rises and
## the lane fills red for 1.3 s; then the sea breathes out for 1.8 s. The wind itself hardly hurts. It carries you down the lane, away
## from the road and the beetle's light, faster than you can run against it: step out sideways. It carries enemies too.
## The same rulebook as DeepFall: warns first, players hurt once a breath, never the killing blow, Hard shortens only the quiet.
## Map shape: "breath".

const DRAW := 1.3
const BLOW := 1.8
const SPEED := 7.5             # m/s down the lane; you run at 6
const HALF := Vector2(1.6, 4.2)
const DIM := 0.38              # how much of the lane's red stays once it blows, so you see the wind

var _stung := {}
var _lane: MeshInstance3D
var _wind: GPUParticles3D
var _blowing := false


## Blows along +z turned by `along`.
static func lane(at: Vector3, along: float, offset: float, p_mode: Enums.Mode = Enums.Mode.NORMAL, p_overload: int = 0) -> DeepBreath:
	var b := DeepBreath.new()
	b.kind = Kind.BREATH
	b.position = Vector3(at.x, 0, at.z)
	b.rotation.y = along
	b.phase_offset = offset
	b.mode = p_mode
	b.overload = p_overload
	b.marks.append(Vector3.ZERO)
	b._warned.append(false)
	return b


func land_at(_i: int) -> float:
	return rest() + DRAW


func period() -> float:
	return land_at(0) + BLOW


func way() -> Vector3:
	return Vector3(sin(rotation.y), 0, cos(rotation.y))


func is_blowing() -> bool:
	return _blowing


func advance(delta: float, players = null) -> void:
	if not active:
		_blowing = false
		return
	var before := clock()
	_t += delta
	var now := clock()
	if before < warn_at(0) and now >= warn_at(0):
		_warned[0] = true
		_sound(WARN_SOUND[kind], 0, -3.0)
	if before < land_at(0) and now >= land_at(0) and _warned[0]:      # never without having filled first
		_warned[0] = false
		_blowing = true
		_stung.clear()
		_sound(LAND_SOUND[kind], 0, 0.0)
	elif now < before or now < land_at(0):
		_blowing = false
	if _blowing:
		_carry(delta, players)


func _carry(delta: float, players: Variant) -> void:
	var pool: Array = players if players != null else (get_tree().get_nodes_in_group("players") if is_inside_tree() else [])
	for p in pool:
		if not (p is PlayerController) or p.is_dead() or not covers(p.global_position if p.is_inside_tree() else p.position):
			continue
		p.shove(way() * SPEED)
		if not _stung.has(p.get_instance_id()):
			_stung[p.get_instance_id()] = true
			_hurt(p)
	if is_inside_tree():
		for e in get_tree().get_nodes_in_group("enemies"):
			if e is Enemy and not e.is_dead() and covers(e.global_position):
				e.knock(way(), SPEED * 0.6 * delta)


# --- Where it is ----------------------------------------------------------------------------------------

func covers(p: Vector3) -> bool:
	var at := (p - (global_position if is_inside_tree() else position)).rotated(Vector3.UP, -rotation.y)
	return absf(at.x) <= HALF.x and absf(at.z) <= HALF.y and absf(at.y) < HEAD


func map_kind() -> String:
	return "breath"


func footprint() -> Rect2:
	var across := absf(way().x) > 0.5
	var s := Vector2(HALF.y, HALF.x) if across else HALF
	return Rect2(Vector2(position.x, position.z) - s, s * 2.0)


# --- Looks ----------------------------------------------------------------------------------------------

func _build() -> void:
	var mouths := _piece(&"pipe_vent", 1.0)
	mouths.position.z = -HALF.y + 0.1
	add_child(mouths)
	var worn := GroundFx.decal(GroundFx.Shape.RECT, GroundFx.Mode.STAIN, HALF * Vector2(0.9, 0.96), Color.BLACK, Color(0.42, 0.40, 0.37, 0.20), 0.5, 0.012)      # swept clean: you can read it while it is quiet
	GroundFx.set_param(worn, &"noise_amount", 0.7)
	add_child(worn)
	_lane = GroundFx.decal(GroundFx.Shape.LINE, GroundFx.Mode.FILL, Vector2(HALF.x, HALF.y * 2.0), GroundFx.DANGER, Color(GroundFx.DANGER, 0.22), 0.1, 0.03)
	_lane.rotation.y = PI      # LINE runs to -z; this lane to +z
	_lane.position.z = -HALF.y
	add_child(_lane)
	_wind = GPUParticles3D.new()      # long streaks of ash, laid along the way they fly
	_wind.amount = 90
	_wind.lifetime = 0.6
	_wind.local_coords = true
	_wind.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	_wind.visibility_aabb = AABB(Vector3(-3, -1, -1), Vector3(6, 4, HALF.y * 2.0 + 4.0))
	var streak := QuadMesh.new()
	streak.size = Vector2(0.09, 2.2)
	var air := StandardMaterial3D.new()
	air.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	air.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	air.cull_mode = BaseMaterial3D.CULL_DISABLED
	air.vertex_color_use_as_albedo = true
	air.albedo_color = Color(0.92, 0.90, 0.84, 0.55)
	air.albedo_texture = GroundFx.soft_texture()
	streak.material = air
	_wind.draw_pass_1 = streak
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(HALF.x * 0.9, 0.65, 0.4)
	m.direction = Vector3(0, 0.02, 1)
	m.spread = 2.5
	m.initial_velocity_min = 12.0
	m.initial_velocity_max = 17.0
	m.gravity = Vector3.ZERO
	m.scale_min = 0.5
	m.scale_max = 1.2
	m.color_ramp = GroundFx._ramp([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.0)])
	_wind.process_material = m
	_wind.position = Vector3(0, 0.75, -HALF.y + 0.5)
	_wind.emitting = false
	add_child(_wind)
	_animate()


func _animate() -> void:
	if _lane == null:
		return
	var c := clock()
	var warned := active and c >= warn_at(0) and c < land_at(0)
	var blows := active and c >= land_at(0) and (_blowing or not is_physics_processing())
	_lane.visible = warned or blows
	if _lane.visible:
		GroundFx.set_param(_lane, &"progress", 1.0 if blows else (c - warn_at(0)) / DRAW)
		GroundFx.set_param(_lane, &"fade", DIM if blows else 1.0)
	if _wind.emitting != blows:
		_wind.emitting = blows


func pose(state: String, u := 0.6) -> void:
	set_physics_process(false)
	phase_offset = 0.0
	_t = {"idle": 0.3, "warn": rest() + DRAW * u, "lying": land_at(0) + 0.5}.get(state, 0.3)
	_animate()
