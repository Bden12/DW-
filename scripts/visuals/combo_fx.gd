class_name ComboFx
extends Node3D
## Step 569 (revision 1, V2): what every combo's moment shares, grown out of step 565's ShatterFx: who it hit and how
## big they are, a timeline, thrown debris, a skin over a body's own meshes, and an enemy it killed coming apart its
## own way. Only looks: the damage already landed (Reactions.run). The owner's rule: each combo its own shape, rhythm
## and pitch, none of them a recolour of another.

static var _inner_mats := {}
static var _band: ArrayMesh
static var _cuts := {}   # [mesh, cuts] -> the pieces

var t := 0.0
var life := 2.6
var debris: FxDebris
var _more: Array[FxDebris] = []   # further debris of other meshes
var _events: Array = []     # {t, run: Callable}, soonest first
var _movers: Array = []     # {born, run: Callable(age) -> bool}: run each step until it says it is done
var _target: WeakRef = null
var _big := false
var _dead := false
var _mid := Vector3.ZERO      # the body's middle, from this node
var _half := Vector3.ONE      # the body's half size
var _radius := 4.0            # the burst's reach
var _info := {}               # the target's own {model, breaks, plates}
var _hits: Array = []         # {at: Vector3 (from this node), victim: WeakRef, info: Dictionary, splash: bool, dead: bool}
var _skins: Array[MeshInstance3D] = []   # copies hung on a body's own meshes
var _broke := AABB()           # the room the last body broken apart took


## What a combo needs to know about an enemy BEFORE it is hurt: its model (a dead enemy hands it to its corpse),
## whether it may break apart (not a boss, and not one whose corpse holds a death blast's warning) and its plates.
static func remember(c: Combatant) -> Dictionary:
	var model: Variant = c.get("model")
	var breaks := not Reactions.is_big(c)
	if c is Enemy and not (c as Enemy).profile.get("death", {}).is_empty():
		breaks = false
	return {"model": model if model is Node3D else null, "breaks": breaks, "plates": RobotRules.plates_left(c)}


## Sets this moment at `at` under `parent` and starts it. `linked` were reached by the reaction itself, `burst` hurt
## by its burst; `known` maps each of them (and the target) to remember().
func begin(parent: Node, target: Node3D, at: Vector3, linked: Array, burst: Array, radius: float, known := {}) -> ComboFx:
	_gather(parent, target, at, linked, burst, radius, known)
	debris = _debris(FxMarks.box(), FxMarks.spark_material(), FxMarks.box(), FxMarks.spark_material())
	_measure(target)
	_start()
	return self


func _gather(parent: Node, target: Node3D, at: Vector3, linked: Array, burst: Array, radius: float, known: Dictionary) -> void:
	parent.add_child(self)
	global_position = at
	_radius = radius
	if target != null:
		_target = weakref(target)
		_big = target is Combatant and Reactions.is_big(target)
		_dead = target is Combatant and (target as Combatant).is_dead()
		_info = known.get(target, {})
	var seen := [target]
	for pair in [[linked, true], [burst, false]]:
		for o in pair[0]:
			if is_instance_valid(o) and not o in seen:
				seen.append(o)
				_hits.append({"at": to_local((o as Node3D).global_position), "victim": weakref(o),
					"info": known.get(o, {}), "splash": pair[1], "dead": o is Combatant and (o as Combatant).is_dead()})


## The combo's own opening: build what shows at once and book the rest (at_time).
func _start() -> void:
	pass


## Anything the combo animates by hand, every step.
func _tick(_delta: float) -> void:
	pass


func at_time(when: float, run: Callable) -> void:
	_events.append({"t": when, "run": run})
	_events.sort_custom(func(a, b): return a.t < b.t)


## `run(age)` every step from now until it returns false.
func move(run: Callable) -> void:
	_movers.append({"born": t, "run": run})
	run.call(0.0)


func _process(delta: float) -> void:
	step(delta)


## The timeline (public so a test can drive it).
func step(delta: float) -> void:
	t += delta
	while not _events.is_empty() and t >= _events[0].t:
		_events.pop_front().run.call()
	_movers = _movers.filter(func(m): return m.run.call(t - m.born))
	_tick(delta)
	_step_debris(delta)
	if t >= life:
		queue_free()


func _step_debris(delta: float) -> void:
	debris.step(delta)
	for d in _more:
		d.step(delta)


func _debris(chunk_mesh: Mesh, chunk_mat: Material, spike_mesh: Mesh, spike_mat: Material) -> FxDebris:
	var d := FxDebris.new()
	add_child(d)
	d.setup(chunk_mesh, chunk_mat, spike_mesh, spike_mat)
	return d


func _more_debris(chunk_mesh: Mesh, chunk_mat: Material, spike_mesh: Mesh, spike_mat: Material) -> FxDebris:
	var d := _debris(chunk_mesh, chunk_mat, spike_mesh, spike_mat)
	_more.append(d)
	return d


## A kill is caught as it stood: no death fall before it breaks.
func _hold(info: Dictionary) -> void:
	var body := _model_of(info)
	if info.get("breaks", false) and body != null:
		body.process_mode = Node.PROCESS_MODE_DISABLED


func _hold_dead() -> void:
	if _dead:
		_hold(_info)
	for hit in _hits:
		if hit.dead:
			_hold(hit.info)


static func _model_of(info: Dictionary) -> Node3D:
	var model: Variant = info.get("model")
	return model if model != null and is_instance_valid(model) else null


## The body's middle and half size, from its meshes (its collision size if it has none).
func _measure(target: Node3D) -> void:
	var box := AABB()
	var first := true
	var model := _model_of(_info)
	if model != null:
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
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


## The camera's right and up, flat enough to draw a stroke that reads on screen.
func _view_axes() -> Array:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var right := cam.global_basis.x
	right.y = 0.0
	right = right.normalized()
	var back := right.cross(Vector3.UP).normalized()
	return [right, Vector3.UP, back]


## A ribbon that grows from its first point at an even speed over `grow` seconds, holds, then is eaten from its start.
func _streak(mi: GeometryInstance3D, grow: float, hold: float, fade: float) -> void:
	mi.set_instance_shader_parameter(&"reveal", 0.0)
	var ref: WeakRef = weakref(mi)
	move(func(age: float) -> bool:
		var g = ref.get_ref()
		if g == null:
			return false
		var f := clampf((age - grow - hold) / maxf(fade, 0.001), 0.0, 1.0)
		g.set_instance_shader_parameter(&"reveal", clampf(age / maxf(grow, 0.001), 0.0, 1.0) * 1.07)
		g.set_instance_shader_parameter(&"tail", f * 1.12)
		g.set_instance_shader_parameter(&"erode", f * f * 0.6)
		g.visible = f < 1.0
		return f < 1.0)


## A soft puff moved by hand: `pose(age)` returns [position, size, alpha, erode].
func _puff(core: Color, edge: Color, secs: float, pose: Callable) -> void:
	var p := FxKit.part(self, FxKit.puff(), FxKit.PUFF, core, edge)
	p.set_instance_shader_parameter(&"torn", 1.4)
	var ref: WeakRef = weakref(p)
	move(func(age: float) -> bool:
		var g = ref.get_ref()
		if g == null:
			return false
		if age >= secs:
			g.queue_free()
			return false
		var at: Array = pose.call(age)
		g.position = at[0]
		g.scale = Vector3.ONE * float(at[1])
		g.set_instance_shader_parameter(&"alpha", at[2])
		g.set_instance_shader_parameter(&"erode", 0.28 + 0.72 * float(at[3]))
		return true)


## A 1 m flat ring, thin enough that a warning circle under it still reads (FxKit.ring() is a broad band).
static func band() -> ArrayMesh:
	if _band == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var segs := 56
		for i in segs:
			var a0 := TAU * i / segs
			var a1 := TAU * (i + 1) / segs
			for v: Array in [[a0, 0.91, 0.0], [a0, 1.0, 1.0], [a1, 1.0, 1.0], [a0, 0.91, 0.0], [a1, 1.0, 1.0], [a1, 0.91, 0.0]]:
				st.set_uv(Vector2(float(v[0]) / TAU, v[2]))
				st.add_vertex(Vector3(cos(v[0]) * v[1], 0, sin(v[0]) * v[1]))
		_band = st.commit()
	return _band


## A ragged closed ring of `radius` on the ground.
static func _rough_ring(radius: float, jitter: float, segs := 48, y := 0.09) -> Array:
	var pts := []
	for i in segs:
		var a := TAU * i / segs
		var r := radius * (1.0 + randf_range(-jitter, jitter))
		pts.append(Vector3(cos(a) * r, y, sin(a) * r))
	pts.append(pts[0])
	return pts


## A copy of each of a body's meshes, hung on it, drawing `mat` over its own shape.
func _skin(info: Dictionary, mat: Material) -> Array[MeshInstance3D]:
	var made: Array[MeshInstance3D] = []
	var model := _model_of(info)
	if model == null:
		return made
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.name.begins_with("Skin"):
			continue
		var skin := MeshInstance3D.new()
		skin.name = "Skin"
		skin.mesh = mi.mesh
		skin.material_override = mat
		skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(skin)
		made.append(skin)
	_skins.append_array(made)
	return made


## The fissure shader over a body: a filled colour (`fill`, its alpha how solid) with bright cracks through it.
func _skin_material(fill: Color, line: Color, edge: Color, at: Vector3, cell := 0.45) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/visuals/shaders/fx_crack.gdshader")
	mat.set_shader_parameter(&"impact", to_global(at))
	mat.set_shader_parameter(&"fill_color", fill)
	mat.set_shader_parameter(&"line_color", line)
	mat.set_shader_parameter(&"edge_color", edge)
	mat.set_shader_parameter(&"cell", cell)
	mat.set_shader_parameter(&"front", maxf(_half.length() * 3.0, 4.0))
	return mat


func _shed(skins: Array) -> void:
	for s: Variant in skins:
		if is_instance_valid(s):
			s.queue_free()


func _exit_tree() -> void:
	_shed(_skins)   # they hang on the bodies, not on this


## An enemy the combo killed comes apart into its joints' meshes, and the corpse's own model is hidden.
## `how`, every key optional:
##   cuts  bool       cut the torso in four and other big parts in two (the cuts Shatter makes, so a kind is cut once)
##   mat   Material   drawn over every piece instead of its own (char)
##   inner Material   what shows through a cut
##   push  Callable(box_centre, body_centre, size, side) -> Vector3   each piece's starting speed
##   group Callable(box_centre, body_centre) -> int   pieces with the same answer fly as one
##   turn  Callable(side) -> [axis, radians a second]
##   melt  float      seconds before the pieces go
func _break_apart(info: Dictionary, feet: Vector3, how := {}) -> bool:
	var m := _model_of(info)
	if m == null or not info.get("breaks", false) or not m.visible:
		return false
	var groups := {}   # joint -> its visible meshes
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh != null and mi.is_visible_in_tree() and not mi.name.begins_with("Skin"):
			(groups.get_or_add(mi.get_parent(), []) as Array).append(mi)
	if groups.is_empty():
		return false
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
	var grouped := {}   # group -> [{mi, piece}]
	for joint in groups:
		# The torso breaks in four, another big part in two, a small one flies whole.
		var box: AABB = boxes[joint]
		var cuts := 2 if joint == biggest else (1 if box.get_longest_axis_size() > 0.55 else 0)
		if not how.get("cuts", true):
			cuts = 0
		var shards := {}   # which side of the cuts -> [{mi, piece}]
		for mi: MeshInstance3D in groups[joint]:
			for piece: Dictionary in _split(mi.mesh, cuts if mi.mesh.get_aabb().get_longest_axis_size() > 0.3 else 0):
				(shards.get_or_add(piece.side, []) as Array).append({"mi": mi, "piece": piece})
		for side in shards:
			if how.has("group"):
				var key: int = how.group.call(_box_of(shards[side]).get_center(), core)
				(grouped.get_or_add(key, []) as Array).append_array(shards[side])
			else:
				_fly(shards[side], core, feet.y, how, 0)
	for key in grouped:
		_fly(grouped[key], core, feet.y, how, key)
	m.visible = false
	_broke = whole
	return true


## Where a list of pieces is, from this node.
func _box_of(list: Array) -> AABB:
	var box := AABB()
	var one := true
	for e: Dictionary in list:
		var mi: MeshInstance3D = e.mi
		var b := (global_transform.affine_inverse() * mi.global_transform) * (e.piece.box as AABB)
		box = b if one else box.merge(b)
		one = false
	return box


## One shard of a broken body: its meshes under a pivot at its own middle, thrown away from the body's.
func _fly(list: Array, core: Vector3, floor_y: float, how: Dictionary, group: int) -> void:
	var box := _box_of(list)
	var pivot := Node3D.new()
	debris.add_child(pivot)
	pivot.position = box.get_center()
	for e: Dictionary in list:
		var mi: MeshInstance3D = e.mi
		var piece: Dictionary = e.piece
		var copy := MeshInstance3D.new()
		copy.mesh = piece.mesh
		copy.material_override = how.get("mat", mi.material_override)
		var surfaces: Array = piece.surfaces
		for i in surfaces.size():
			if surfaces[i] < mi.get_surface_override_material_count():
				copy.set_surface_override_material(i, mi.get_surface_override_material(surfaces[i]))
		# No tint pass and no shadow: a body in flight already draws its broken faces twice (the inside says the rest).
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(copy)
		copy.global_transform = mi.global_transform
		var inner: Material = how.get("inner")
		if piece.cut and inner != null:   # solid where it broke: its far side, seen through the hole
			var inside := MeshInstance3D.new()
			inside.mesh = piece.mesh
			inside.material_override = inner
			inside.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			copy.add_child(inside)
	var vel: Vector3
	if how.has("push"):
		vel = how.push.call(box.get_center(), core, box.size, group)
	else:
		vel = _burst_push(box.get_center(), core, box.size)
	var bit := debris.part(pivot, vel, maxf(minf(box.size.x, minf(box.size.y, box.size.z)) * 0.35, 0.08), floor_y,
		float(how.get("melt", randf_range(0.95, 1.35))), 0.55)
	if how.has("turn"):
		var turn: Array = how.turn.call(group)
		bit.axis = turn[0]
		bit.spin = turn[1]


## Out from the body's middle and up, small pieces further.
static func _burst_push(at: Vector3, core: Vector3, size: Vector3) -> Vector3:
	var out := at - core
	var up := out.y
	out.y = 0.0
	out = out.normalized() if out.length() > 0.05 else Vector3(randf() - 0.5, 0, randf() - 0.5).normalized()
	var light := clampf(0.6 / maxf(size.length(), 0.2), 0.45, 1.3)
	return out * randf_range(4.0, 7.0) * light + Vector3(0, randf_range(3.0, 5.5) * (0.5 + light * 0.5) + maxf(up, 0.0) * 3.0, 0)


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
		for i in range(0, index.size(), 3):
			var c := (verts[index[i]] + verts[index[i + 1]] + verts[index[i + 2]]) / 3.0 - mid
			var side := int(c.dot(planes[0]) > 0.0) + (int(c.dot(planes[1]) > 0.0) * 2 if cuts > 1 else 0)
			if not by_side.has(side):
				by_side[side] = [[], c + mid, c + mid]   # a plain Array: a Packed one would be copied on every read
			var e: Array = by_side[side]
			(e[0] as Array).append_array([index[i], index[i + 1], index[i + 2]])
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


## What shows where a body was cut: its far side, in one colour with a little light of its own.
static func inner_of(color: Color, glow: Color) -> StandardMaterial3D:
	var key := [color, glow]
	if not _inner_mats.has(key):
		var m := StandardMaterial3D.new()
		m.cull_mode = BaseMaterial3D.CULL_FRONT
		m.albedo_color = color
		m.roughness = 0.15
		m.emission_enabled = true
		m.emission = glow
		m.emission_energy_multiplier = 0.25
		_inner_mats[key] = m
	return _inner_mats[key]
