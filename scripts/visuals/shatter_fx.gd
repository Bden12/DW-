class_name ShatterFx
extends ComboFx
## Step 565 (revision 1, V1): Shatter's moment, on ImpactFeel. Ice locks round the enemy for a beat, bright
## cracks race across it, and at BURST_AT it bursts into chunks that fly, bounce, skid and melt; spikes run
## along the ground to each enemy it hits, a frost sheet stays behind, and an enemy it killed breaks into its
## parts instead of falling. A boss is cracked, not frozen. Only looks: the damage already landed (Reactions.run).
## The ice stays see-through and the sheet pale, so a red tell under or behind it still reads.

const BURST_AT := 0.1        # the beat the ice holds; the sound's crack lands with it
const CRACKS_AT := 0.025
const SPIKE_SPEED := 28.0    # m/s the spikes run at
const LIFE := 2.6
const PALE := Color(0.74, 0.91, 1.0)
const ICE := Color(0.42, 0.72, 0.95)
const DEEP := Color(0.22, 0.48, 0.82)

static var _chunk_mat: StandardMaterial3D
static var _spike_mat: StandardMaterial3D
static var _ice_mat: ShaderMaterial

var burst_done := false
var _lock: Node3D = null      # the ice block and its crystals
var _cracks: Node3D = null
var _due: Array = []          # {t, hit}: spikes arriving


## `splashed` were hit by the reaction, `burst` by its burst; `known` maps each (and the target) to remember().
static func play(parent: Node, target: Node3D, at: Vector3, splashed: Array, burst: Array,
		radius: float, known := {}) -> ShatterFx:
	if parent == null or not parent.is_inside_tree() or not FxKit.enabled:
		return null
	var fx := ShatterFx.new()
	fx._gather(parent, target, at, splashed, burst, radius, known)
	fx._build(target)
	return fx


func _build(target: Node3D) -> void:
	debris = FxDebris.new()
	add_child(debris)
	debris.setup(FxKit.ice_chunk(), chunk_material(), FxKit.spike(), spike_material())
	_measure(target)
	_hold_dead()
	_cracks = Node3D.new()
	add_child(_cracks)
	if not _big:
		_lock_up()


## Build-up: the ice closes round the body and crystals jut from the ground at its feet.
func _lock_up() -> void:
	_lock = Node3D.new()
	add_child(_lock)
	var block := _ice(FxKit.ice_block(), Vector3(_mid.x, _mid.y, _mid.z), 0.2)
	var full := _half * 1.16
	block.scale = full * 0.65
	block.rotation.y = randf() * TAU
	var tw := block.create_tween()
	tw.tween_property(block, "scale", full, 0.055).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	var ring := maxf(_half.x, _half.z) * 1.05
	for i in 7:
		var a := TAU * (i + randf_range(-0.25, 0.25)) / 7.0
		var out := Vector3(cos(a), 0, sin(a))
		var s := _ice(FxKit.spike(), Vector3(_mid.x, 0.0, _mid.z) + out * ring, 0.55)
		var up := (Vector3.UP + out * 0.55).normalized()
		s.basis = Basis(Vector3.UP.cross(up).normalized(), Vector3.UP.angle_to(up))
		var size := Vector3(1.5, clampf(_half.y * randf_range(0.7, 1.15), 0.5, 2.0), 1.5)
		s.scale = Vector3(size.x, 0.05, size.z)
		var st := s.create_tween()
		st.tween_interval(randf_range(0.0, 0.02))
		st.tween_property(s, "scale", size, 0.05).set_ease(Tween.EASE_OUT)


func _ice(mesh: Mesh, pos: Vector3, alpha: float) -> MeshInstance3D:
	if _ice_mat == null:
		_ice_mat = ShaderMaterial.new()
		_ice_mat.shader = load("res://scripts/visuals/shaders/fx_ice.gdshader")
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _ice_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_instance_shader_parameter(&"alpha", alpha)
	_lock.add_child(mi)
	mi.position = pos
	return mi


## Bright cracks racing over the ice from the side that faces the camera; a boss has none of the ice, so its own
## skin cracks.
func _crack() -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var face := (to_local(cam.global_position) - _mid).normalized() if cam != null else Vector3(0, 0.5, 0.85).normalized()
	var from := (face + Vector3(randf_range(-0.35, 0.35), randf_range(0.1, 0.45), 0)).normalized()
	if _big:
		_crack_skin(_mid + from * _half * 0.85)
		return
	var ext := _half * 1.2
	var race := 0.055
	var side := from.cross(Vector3.UP).normalized()
	for i in 7:
		var dir := from
		var heading := side.rotated(from, TAU * (i + randf_range(-0.3, 0.3)) / 7.0)
		var pts := [_mid + dir * ext]
		for k in randi_range(4, 6):
			heading = heading.rotated(dir, randf_range(-0.75, 0.75))
			var turn := dir.cross(heading).normalized()
			var ang := randf_range(0.2, 0.36)
			dir = dir.rotated(turn, ang).normalized()
			heading = heading.rotated(turn, ang)
			pts.append(_mid + dir * ext)
		var b := FxKit.part(_cracks, FxKit.ribbon(pts, 0.07, 0.55), FxKit.RIBBON, Color(1, 1, 1), ICE)
		FxKit.life(b, race, BURST_AT - CRACKS_AT - race, 0.015, 1.0)


## A copy of each of a boss's meshes, hung on it, that draws only the fissures, spreading from `at`.
func _crack_skin(at: Vector3) -> void:
	if _model_of(_info) == null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/visuals/shaders/fx_crack.gdshader")
	mat.set_shader_parameter(&"impact", to_global(at))
	var skins := _skin(_info, mat)
	var reach := maxf(_half.length() * 1.6, 2.0)
	var tw := create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter(&"front", v), 0.0, reach, 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.45)
	tw.tween_method(func(v: float): mat.set_shader_parameter(&"fade", v), 1.0, 0.0, 0.45)
	tw.tween_callback(_shed.bind(skins))


## The timeline (public so a test can drive it).
func step(delta: float) -> void:
	var before := t
	t += delta
	_follow()
	if before < CRACKS_AT and t >= CRACKS_AT:
		_crack()
	if not burst_done and t >= BURST_AT:
		_burst()
	while not _due.is_empty() and t >= _due[0].t:
		_arrive(_due.pop_front().hit)
	debris.step(delta)
	if t >= LIFE:
		queue_free()


## The ice and a boss's cracks stay on a body that is still moving.
func _follow() -> void:
	var who: Variant = _target.get_ref() if _target else null
	if who == null or not (who as Node3D).is_inside_tree() or _dead or (burst_done and not _big):
		return
	var off := to_local((who as Node3D).global_position)
	_cracks.position = off
	if _lock != null:
		_lock.position = off


## Contact: the ice goes. Chunks, the frost sheet, the ring at the burst's reach, spikes to everyone hit, and
## the pause, kick and light.
func _burst() -> void:
	burst_done = true
	if _lock != null:
		_lock.queue_free()
		_lock = null
	if not _big:
		for c in _cracks.get_children():
			c.queue_free()
	var centre := _mid + _cracks.position
	var floor_y := 0.0
	var size := clampf((_half.x + _half.y + _half.z) / 2.4, 0.75, 1.5) if not _big else 0.8   # a boss only spalls
	var count := 34 if not _big else 22
	if _dead and _info.get("breaks", false):
		count -= 16   # its own pieces are the show
	for i in count:
		var dir := Vector3(randf() - 0.5, randf() - 0.35, randf() - 0.5).normalized()
		var start := centre + dir * _half * randf_range(0.5, 1.05)
		var flat := Vector3(dir.x, 0, dir.z).normalized()
		var vel := flat * randf_range(2.2, 7.0) + Vector3(0, randf_range(1.5, 6.0), 0)
		var big_one := i < (9 if not _big else 4)
		var s := (randf_range(0.22, 0.34) if big_one else randf_range(0.08, 0.17)) * size
		var color: Color = [PALE, ICE, ICE, DEEP][randi() % 4]
		debris.chunk(start, vel, Vector3(s, s * randf_range(0.55, 1.0), s * randf_range(0.8, 1.5)), color, floor_y,
			randf_range(0.8, 1.25), 0.55)
	var here := global_position + Vector3(centre.x, 0, centre.z)
	ImpactFeel.strike(get_parent(), here, {"pause": 0.15 if _dead else 0.12, "trauma": 0.46 if _dead else 0.38,
		"light": Color(0.62, 0.84, 1.0), "energy": 3.2, "reach": 7.0})
	ImpactFeel.mark(get_parent(), global_position, maxf(float(Tuning.REACTIONS[&"shatter"].radius), _half.x * 1.8),
		FxKit.frost_texture(), Color(0.82, 0.93, 1.0, 0.85))
	_reach_ring()
	_run_spikes()
	if _dead and not _big:
		_shatter_body(_info, Vector3.ZERO)


## The burst's reach on the ground (never colour alone): short spikes leaning out and a thin ring.
func _reach_ring() -> void:
	var n := 16
	for i in n:
		var a := TAU * (i + randf_range(-0.15, 0.15)) / n
		var out := Vector3(cos(a), 0, sin(a))
		debris.spike(out * _radius * 0.93, (Vector3.UP + out).normalized(),
			Vector3(1.5, randf_range(0.45, 0.7), 1.5), ICE, _radius / SPIKE_SPEED * 0.8, 0.35, 0.25)
	var round_it := []
	for i in 49:
		round_it.append(Vector3(cos(TAU * i / 48.0), 0, sin(TAU * i / 48.0)))
	var ring := FxKit.part(self, FxKit.ribbon(round_it, 0.045), FxKit.RIBBON, Color(0.95, 1.0, 1.0), ICE, Vector3(0, 0.07, 0))
	ring.scale = Vector3.ONE * _radius
	ring.set_instance_shader_parameter(&"alpha", 0.7)
	FxKit.life(ring, 0.12, 0.0, 0.25, 0.3, Vector3.ZERO, 0.0, false, false)


## Spikes run out along the ground to each enemy the reaction hurt, rising as they go.
func _run_spikes() -> void:
	for hit in _hits:
		var to: Vector3 = hit.at
		var flat := Vector3(to.x, 0, to.z)
		var dist := flat.length()
		if dist < 0.6:
			_due.append({"t": t, "hit": hit})
			continue
		var dir := flat / dist
		var side := dir.cross(Vector3.UP)
		var reach: float = dist - 0.35
		var d := maxf(_half.x, 0.5)
		var i := 0
		var tall: float = 1.25 if hit.splash else 0.8   # the splash hits harder than the burst's edge
		while d < reach:
			var k := d / dist
			var up := (Vector3.UP + dir * 0.65 + side * randf_range(-0.3, 0.3)).normalized()
			var pos := dir * d + side * (0.14 if i % 2 else -0.14)
			pos.y = lerpf(0.0, to.y, k)
			var wide := 2.3 if hit.splash else 1.7
			debris.spike(pos, up, Vector3(wide, lerpf(0.55, tall, k) * randf_range(0.85, 1.2), wide),
				PALE if i % 3 == 0 else ICE, d / SPIKE_SPEED, 0.55, 0.35)
			d += 0.3
			i += 1
		_due.append({"t": t + dist / SPIKE_SPEED, "hit": hit})
	_due.sort_custom(func(a, b): return a.t < b.t)


## The spikes reach an enemy: a crown of ice bursts at its feet, and if that killed it, it comes apart.
func _arrive(hit: Dictionary) -> void:
	var at: Vector3 = hit.at
	var tall: float = 1.3 if hit.splash else 0.85
	for i in 7:
		var a := TAU * (i + randf_range(-0.2, 0.2)) / 7.0
		var out := Vector3(cos(a), 0, sin(a))
		debris.spike(at + out * 0.35, (Vector3.UP + out * 0.75).normalized(), Vector3(2.0, tall * randf_range(0.7, 1.2), 2.0),
			PALE if i % 2 else ICE, 0.0, 0.45, 0.3)
	if hit.splash:   # the burst's far victims get the crown only: the marks are few (ImpactFeel.MARKS_MAX)
		ImpactFeel.mark(get_parent(), to_global(at), 1.1, FxKit.frost_texture(), Color(0.82, 0.93, 1.0, 0.75))
	for i in 4:
		var dir := Vector3(randf() - 0.5, 0, randf() - 0.5).normalized()
		var s := randf_range(0.07, 0.13)
		debris.chunk(at + Vector3(0, 0.6, 0), dir * randf_range(1.5, 3.5) + Vector3(0, randf_range(2.0, 4.0), 0),
			Vector3(s, s * 0.8, s * 1.2), PALE, at.y, 0.6, 0.4)
	if hit.dead:
		_shatter_body(hit.info, at)


## An enemy Shatter killed comes apart: each joint's meshes fly off (the torso in four), solid ice where they
## broke, and the corpse's own model is hidden. Ice fills the gap they leave.
func _shatter_body(info: Dictionary, feet: Vector3) -> void:
	if not _break_apart(info, feet, {"inner": inner_material()}):
		return
	var whole := _broke
	var core := whole.get_center()
	for i in 8:
		var dir := Vector3(randf() - 0.5, randf() - 0.4, randf() - 0.5).normalized()
		var s := randf_range(0.1, 0.22)
		debris.chunk(core + dir * whole.size * 0.3, Vector3(dir.x, 0, dir.z) * randf_range(1.0, 4.0)
			+ Vector3(0, randf_range(1.5, 4.5), 0), Vector3(s, s * 0.8, s * 1.3), [PALE, ICE, DEEP][randi() % 3],
			feet.y, randf_range(0.8, 1.2), 0.55)


static func chunk_material() -> StandardMaterial3D:
	if _chunk_mat == null:
		_chunk_mat = StandardMaterial3D.new()
		_chunk_mat.vertex_color_use_as_albedo = true
		_chunk_mat.roughness = 0.1
		_chunk_mat.metallic_specular = 0.9
		_chunk_mat.rim_enabled = true
		_chunk_mat.rim = 0.8
		_chunk_mat.emission_enabled = true   # reads in shade and by night; under the glow threshold
		_chunk_mat.emission = Color(0.3, 0.5, 0.68)
		_chunk_mat.emission_energy_multiplier = 0.22
	return _chunk_mat


static func spike_material() -> StandardMaterial3D:
	if _spike_mat == null:
		_spike_mat = chunk_material().duplicate()
		_spike_mat.emission_energy_multiplier = 0.55
	return _spike_mat


static func inner_material() -> StandardMaterial3D:
	return inner_of(Color(0.68, 0.86, 0.97), Color(0.28, 0.52, 0.75))
