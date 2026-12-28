class_name ShatterFx
extends Node3D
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
static var _inner_mat: StandardMaterial3D
static var _cuts := {}   # [mesh, cuts] -> the pieces

var t := 0.0
var debris: FxDebris
var burst_done := false
var _target: WeakRef = null
var _big := false
var _dead := false
var _mid := Vector3.ZERO      # the body's middle, from this node
var _half := Vector3.ONE      # the body's half size
var _lock: Node3D = null      # the ice block and its crystals
var _cracks: Node3D = null
var _hits: Array = []         # {at: Vector3 (from this node), victim: WeakRef, info: Dictionary, splash: bool}
var _due: Array = []          # {t, hit}: spikes arriving
var _radius := 4.0
var _info := {}               # the target's own {model, breaks}
var _skins: Array[MeshInstance3D] = []   # a boss's cracked skin, hung on its own meshes


## What a Shatter needs to know about an enemy BEFORE it is hurt: its model (a dead enemy hands it to its
## corpse) and whether it may break apart (not a boss, and not one whose corpse holds a death blast's warning).
static func remember(c: Combatant) -> Dictionary:
	var model: Variant = c.get("model")
	var breaks := not Reactions.is_big(c)
	if c is Enemy and not (c as Enemy).profile.get("death", {}).is_empty():
		breaks = false
	return {"model": model if model is Node3D else null, "breaks": breaks}


## `splashed` were hit by the reaction, `burst` by its burst; `known` maps each (and the target) to remember().
static func play(parent: Node, target: Node3D, at: Vector3, splashed: Array, burst: Array,
		radius: float, known := {}) -> ShatterFx:
	if parent == null or not parent.is_inside_tree() or not FxKit.enabled:
		return null
	var fx := ShatterFx.new()
	parent.add_child(fx)
	fx.global_position = at
	fx._radius = radius
	if target != null:
		fx._target = weakref(target)
		fx._big = target is Combatant and Reactions.is_big(target)
		fx._dead = target is Combatant and (target as Combatant).is_dead()
		fx._info = known.get(target, {})
	for pair in [[splashed, true], [burst, false]]:
		for o in pair[0]:
			if is_instance_valid(o):
				fx._hits.append({"at": fx.to_local((o as Node3D).global_position), "victim": weakref(o),
					"info": known.get(o, {}), "splash": pair[1], "dead": o is Combatant and (o as Combatant).is_dead()})
	fx._build(target)
	return fx


func _build(target: Node3D) -> void:
	debris = FxDebris.new()
	add_child(debris)
	debris.setup(FxKit.ice_chunk(), chunk_material(), FxKit.spike(), spike_material())
	_measure(target)
	if _dead:
		_hold(_info)
	for hit in _hits:
		if hit.dead:
			_hold(hit.info)
	_cracks = Node3D.new()
	add_child(_cracks)
	if not _big:
		_lock_up()


## One it killed is caught by the ice as it stood: no death fall before it breaks.
func _hold(info: Dictionary) -> void:
	var body: Variant = info.get("model")
	if info.get("breaks", false) and body != null and is_instance_valid(body):
		(body as Node).process_mode = Node.PROCESS_MODE_DISABLED


## The body's middle and half size, from its meshes (its collision size if it has none).
func _measure(target: Node3D) -> void:
	var box := AABB()
	var first := true
	var model: Variant = _info.get("model")
	if model != null and is_instance_valid(model):
		for mi: MeshInstance3D in (model as Node).find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null or not mi.is_visible_in_tree():
				continue
			var b := (global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
			box = b if first else box.merge(b)
			first = false
	if first:
		var body := FxKit.body_of(target)
		box = AABB(Vector3(-body.y, 0, -body.y), Vector3(body.y * 2.0, body.x, body.y * 2.0))
	_mid = box.get_center()
	_half = (box.size * 0.5).clamp(Vector3.ONE * 0.35, Vector3(3.0, 3.0, 3.0))
	_mid.y = maxf(_mid.y, _half.y * 0.8)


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
	var model: Variant = _info.get("model")
	if model == null or not is_instance_valid(model):
		return
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/visuals/shaders/fx_crack.gdshader")
	mat.set_shader_parameter(&"impact", to_global(at))
	var skins: Array[MeshInstance3D] = []
	for mi: MeshInstance3D in (model as Node).find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var skin := MeshInstance3D.new()
		skin.name = "Cracked"
		skin.mesh = mi.mesh
		skin.material_override = mat
		skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(skin)
		skins.append(skin)
	var reach := maxf(_half.length() * 1.6, 2.0)
	var tw := create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter(&"front", v), 0.0, reach, 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.45)
	tw.tween_method(func(v: float): mat.set_shader_parameter(&"fade", v), 1.0, 0.0, 0.45)
	tw.tween_callback(_shed.bind(skins))
	_skins = skins


func _shed(skins: Array) -> void:
	for s: Variant in skins:
		if is_instance_valid(s):
			s.queue_free()


func _exit_tree() -> void:
	_shed(_skins)   # the skins hang on the boss, not on this


func _process(delta: float) -> void:
	step(delta)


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
		_break_apart(_info, Vector3.ZERO)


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
		_break_apart(hit.info, at)


## An enemy Shatter killed comes apart: each joint's meshes fly off (the torso in four), solid ice where they
## broke, and the corpse's own model is hidden. Ice fills the gap they leave.
func _break_apart(info: Dictionary, feet: Vector3) -> void:
	var model: Variant = info.get("model")
	if model == null or not is_instance_valid(model) or not info.get("breaks", false):
		return
	var m := model as Node3D
	var groups := {}   # joint -> its visible meshes
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh != null and mi.is_visible_in_tree():
			(groups.get_or_add(mi.get_parent(), []) as Array).append(mi)
	if groups.is_empty():
		return
	var whole := AABB()
	var boxes := {}
	var first := true
	for joint in groups:
		var box := AABB()
		var one := true
		for mi: MeshInstance3D in groups[joint]:
			var b := (global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
			box = b if one else box.merge(b)
			one = false
		boxes[joint] = box
		whole = box if first else whole.merge(box)
		first = false
	var core := whole.get_center()
	var biggest: Variant = null
	for joint in groups:
		if biggest == null or (boxes[joint] as AABB).get_volume() > (boxes[biggest] as AABB).get_volume():
			biggest = joint
	for joint in groups:
		# The torso breaks in four, another big part in two, a small one flies whole.
		var box: AABB = boxes[joint]
		var cuts := 2 if joint == biggest else (1 if box.get_longest_axis_size() > 0.55 else 0)
		var shards := {}   # which side of the cuts -> [{mi, mesh, surfaces}]
		for mi: MeshInstance3D in groups[joint]:
			for piece: Dictionary in _split(mi.mesh, cuts if mi.mesh.get_aabb().get_longest_axis_size() > 0.3 else 0):
				(shards.get_or_add(piece.side, []) as Array).append({"mi": mi, "piece": piece})
		for side in shards:
			_fly(shards[side], core, feet.y)
	m.visible = false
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


## One shard of a broken body: its meshes under a pivot at its own middle, thrown away from the body's.
func _fly(list: Array, core: Vector3, floor_y: float) -> void:
	var box := AABB()
	var one := true
	for e: Dictionary in list:
		var mi: MeshInstance3D = e.mi
		var b := (global_transform.affine_inverse() * mi.global_transform) * (e.piece.box as AABB)
		box = b if one else box.merge(b)
		one = false
	var pivot := Node3D.new()
	debris.add_child(pivot)
	pivot.position = box.get_center()
	for e: Dictionary in list:
		var mi: MeshInstance3D = e.mi
		var piece: Dictionary = e.piece
		var copy := MeshInstance3D.new()
		copy.mesh = piece.mesh
		copy.material_override = mi.material_override
		var surfaces: Array = piece.surfaces
		for i in surfaces.size():
			if surfaces[i] < mi.get_surface_override_material_count():
				copy.set_surface_override_material(i, mi.get_surface_override_material(surfaces[i]))
		# No tint pass and no shadow: a body in flight already draws its broken faces twice (the ice says the rest).
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(copy)
		copy.global_transform = mi.global_transform
		if piece.cut:   # solid ice where it broke: its far side, seen through the hole
			var inside := MeshInstance3D.new()
			inside.mesh = piece.mesh
			inside.material_override = inner_material()
			inside.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			copy.add_child(inside)
	var out := box.get_center() - core
	var up := out.y
	out.y = 0.0
	out = out.normalized() if out.length() > 0.05 else Vector3(randf() - 0.5, 0, randf() - 0.5).normalized()
	var light := clampf(0.6 / maxf(box.size.length(), 0.2), 0.45, 1.3)   # small pieces go further
	debris.part(pivot, out * randf_range(4.0, 7.0) * light
		+ Vector3(0, randf_range(3.0, 5.5) * (0.5 + light * 0.5) + maxf(up, 0.0) * 3.0, 0),
		maxf(minf(box.size.x, minf(box.size.y, box.size.z)) * 0.35, 0.08), floor_y, randf_range(0.95, 1.35), 0.55)


## `mesh` cut by `cuts` planes through its middle, by whole triangles (the jagged edge is the break). Each piece:
## {side, mesh, surfaces (which of the original's each of its own was), box, cut}. Kept, so a kind is cut once.
static func _split(mesh: Mesh, cuts: int) -> Array:
	if cuts <= 0 or not mesh is ArrayMesh:
		return [{"side": 0, "mesh": mesh, "surfaces": range(mesh.get_surface_count()), "box": mesh.get_aabb(), "cut": false}]
	var key := [mesh.get_rid(), cuts]
	if _cuts.has(key):
		return _cuts[key]
	var mid := mesh.get_aabb().get_center()
	var first := Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)).normalized()
	var planes: Array[Vector3] = [first, first.cross(Vector3.UP).normalized().rotated(first, randf_range(-0.5, 0.5))]
	var made := {}   # side -> {mesh, surfaces, lo, hi}
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var by_side := {}
		for t in range(0, index.size(), 3):
			var c := (verts[index[t]] + verts[index[t + 1]] + verts[index[t + 2]]) / 3.0 - mid
			var side := int(c.dot(planes[0]) > 0.0) + (int(c.dot(planes[1]) > 0.0) * 2 if cuts > 1 else 0)
			if not by_side.has(side):
				by_side[side] = [[], c + mid, c + mid]   # a plain Array: a Packed one would be copied on every read
			var e: Array = by_side[side]
			(e[0] as Array).append_array([index[t], index[t + 1], index[t + 2]])
			e[1] = (e[1] as Vector3).min(c + mid)
			e[2] = (e[2] as Vector3).max(c + mid)
		for side in by_side:
			var piece: Dictionary = made.get_or_add(side, {"side": side, "mesh": ArrayMesh.new(), "surfaces": [],
				"lo": by_side[side][1], "hi": by_side[side][2], "cut": true})
			var part := arrays.duplicate()
			part[Mesh.ARRAY_INDEX] = PackedInt32Array(by_side[side][0])
			var am: ArrayMesh = piece.mesh
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part)
			am.surface_set_material(am.get_surface_count() - 1, mesh.surface_get_material(s))
			piece.surfaces.append(s)
			piece.lo = (piece.lo as Vector3).min(by_side[side][1])
			piece.hi = (piece.hi as Vector3).max(by_side[side][2])
	var out: Array = made.values()
	for piece: Dictionary in out:
		piece.box = AABB(piece.lo, (piece.hi as Vector3) - (piece.lo as Vector3))
		(piece.mesh as ArrayMesh).custom_aabb = piece.box   # its vertices still hold the whole body
	if _cuts.size() > 96:
		_cuts.clear()
	_cuts[key] = out
	return out


static func inner_material() -> StandardMaterial3D:
	if _inner_mat == null:
		_inner_mat = StandardMaterial3D.new()
		_inner_mat.cull_mode = BaseMaterial3D.CULL_FRONT
		_inner_mat.albedo_color = Color(0.68, 0.86, 0.97)
		_inner_mat.roughness = 0.15
		_inner_mat.emission_enabled = true
		_inner_mat.emission = Color(0.28, 0.52, 0.75)
		_inner_mat.emission_energy_multiplier = 0.25
	return _inner_mat
