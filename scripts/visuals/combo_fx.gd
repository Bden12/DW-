class_name ComboFx
extends Node3D
## Step 569 (revision 1, V2): what every combo's moment shares, grown out of step 565's ShatterFx: who it hit and how
## big they are, a timeline, thrown debris, a skin over a body's own meshes, and an enemy it killed coming apart its
## own way. Only looks: the damage already landed (Reactions.run). The owner's rule: each combo its own shape, rhythm
## and pitch, none of them a recolour of another.

static var _inner_mats := {}
static var _band: ArrayMesh
static var _cuts := {}   # [mesh file, cuts] -> the pieces
const CUTS_KEPT := 800   # more than every kind that breaks needs (step 578), so a warmed cut is never thrown away

var t := 0.0
var life := 2.6
var debris: FxDebris
var _more: Array[FxDebris] = []   # further debris of other meshes
var _events: Array = []     # {t, run: Callable}, soonest first
var _movers: Array = []     # {born, run: Callable(age) -> bool}: run each step until it says it is done
var by: WeakRef = null        # who set it off (step 600: Exsanguinate streams to them); set before begin()
var strong := false          # it hit harder than usual (step 606: Brittle on a reeling enemy); set before begin()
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


var _recolor := FxKit.recolor   # step 597: the hue it was made in, held for every later step


func _process(delta: float) -> void:
	FxKit.recolor = _recolor
	step(delta)
	FxKit.recolor = Color(0, 0, 0, 0)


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


## Toward the camera, its height included: a stroke moved this way stays in front of the body it is drawn over, where
## _view_axes()'s flat "back" slides it down the screen to the feet.
func _to_eye() -> Vector3:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return cam.global_basis.z if cam != null else Vector3.BACK


## The burst's reach as a hair-thin circle, for a combo whose own shape should lead (band() is three times as broad).
func _reach_line(radius: float, core: Color, edge: Color, grow: float, fade: float, from := 0.25) -> void:
	var pts := []
	for i in 49:
		var a := TAU * i / 48.0
		pts.append(Vector3(cos(a), 0, sin(a)))
	var ring := FxKit.part(self, FxKit.ribbon(pts, 0.032), FxKit.RIBBON, core, edge, Vector3(0, 0.08, 0))
	ring.scale = Vector3(radius, 1.0, radius)
	FxKit.life(ring, grow, 0.02, fade, from, Vector3.ZERO, 0.0, false, false)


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
		if mi.skin != null:      # a limb that bends: the copy bends with it
			skin.skin = mi.skin
			skin.skeleton = skin.get_path_to(mi.get_node(mi.skeleton))
		made.append(skin)
	_skins.append_array(made)
	return made


## The fissure shader over a body: a filled colour (`fill`, its alpha how solid) with bright cracks through it.
func _skin_material(fill: Color, line: Color, edge: Color, at: Vector3, cell := 0.45) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/visuals/shaders/fx_crack.gdshader")
	mat.set_shader_parameter(&"impact", to_global(at))
	mat.set_shader_parameter(&"fill_color", FxKit.tinted(fill))
	mat.set_shader_parameter(&"line_color", FxKit.tinted(line))
	mat.set_shader_parameter(&"edge_color", FxKit.tinted(edge))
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
	var plan := _plan(m)
	if plan.is_empty():
		return false
	var whole := AABB()
	var first := true
	for joint in plan:
		for mi: MeshInstance3D in plan[joint].meshes:
			var box := (global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
			whole = box if first else whole.merge(box)
			first = false
	var core := whole.get_center()
	var grouped := {}   # group -> [{mi, piece}]
	for joint in plan:
		var cuts: int = plan[joint].cuts if how.get("cuts", true) else 0
		var shards := {}   # which side of the cuts -> [{mi, piece}]
		for mi: MeshInstance3D in plan[joint].meshes:
			for piece: Dictionary in _bones_of(mi) if mi.skin != null else _split(mi.mesh, _cuts_of(mi.mesh, cuts)):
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


## Cuts a model's meshes now, so the combo that kills its kind has nothing left to cut (step 578: the loading
## screen does every kind). The pieces are kept by the mesh's file, whichever copy of the model they came from.
static func warm(model: Node3D) -> void:
	var plan := _plan(model)
	for joint in plan:
		for mi: MeshInstance3D in plan[joint].meshes:
			if mi.skin != null:
				_bones_of(mi)
			else:
				_split(mi.mesh, _cuts_of(mi.mesh, plan[joint].cuts))


## The same for a kind of creature by name, from a throwaway model.
static func warm_kind(kind: String) -> void:
	var id := ModelLibrary.id_for(kind)
	if not ModelLibrary.has_recipe(id) and ModelLibrary.override_path(id) == "":
		return
	var model := ModelLibrary.build(id, Color.WHITE, Enums.Element.NEUTRAL)
	warm(model)
	model.free()


## The kinds a combo's kill takes apart: bosses crack instead, and a corpse that goes off later keeps its body.
static func warm_list() -> Array:
	var out := []
	for kind: String in EnemyProfiles.DATA:
		if EnemyProfiles.DATA[kind].get("death", {}).is_empty() and SliceContent.enemy_data(kind).get("boss", "") == "":
			out.append(kind)
	return out


## Draws the ground marks and loads the effects' shaders: each is made once, on first use otherwise.
static func warm_art() -> void:
	FxKit.frost_texture()
	for mark: StringName in [&"fern", &"blot", &"fissure", &"scratches", &"spokes"]:
		FxMarks.mark(mark)
	for shader: String in ["fx_erode", "fx_crack", "fx_ice"]:
		load("res://scripts/visuals/shaders/%s.gdshader" % shader)


## Which of a model's meshes come apart, and how much each joint is cut: {joint: {cuts, meshes}}. The torso
## breaks in four, another big part in two, a small one flies whole. Sizes are the model's own, so a large or
## small variant of a kind breaks the same way and is cut once.
static func _plan(model: Node3D) -> Dictionary:
	var plan := {}   # joint -> {cuts, meshes, box}
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.name.begins_with("Skin"):
			continue
		var at := Transform3D.IDENTITY   # from the model's own space
		var shown := true
		var n: Node = mi
		while n != model:
			if n is Node3D:
				at = (n as Node3D).transform * at
				shown = shown and (n as Node3D).visible
			n = n.get_parent()
		if not shown:
			continue
		var box := at * mi.get_aabb()
		var on: Node = mi if mi.skin != null else mi.get_parent()   # limbs that bend share a skeleton: each is its own part
		if not plan.has(on):
			plan[on] = {"cuts": 0, "meshes": [], "box": box}
		var joint: Dictionary = plan[on]
		joint.meshes.append(mi)
		joint.box = (joint.box as AABB).merge(box)
	var biggest: Variant = null
	for joint in plan:
		if biggest == null or (plan[joint].box as AABB).get_volume() > (plan[biggest].box as AABB).get_volume():
			biggest = joint
	for joint in plan:
		plan[joint].cuts = 2 if joint == biggest else (1 if (plan[joint].box as AABB).get_longest_axis_size() > 0.55 else 0)
	return plan


static func _cuts_of(mesh: Mesh, cuts: int) -> int:
	return cuts if mesh.get_aabb().get_longest_axis_size() > 0.3 else 0


## Where a list of pieces is, from this node.
func _box_of(list: Array) -> AABB:
	var box := AABB()
	var one := true
	for e: Dictionary in list:
		var mi: MeshInstance3D = e.mi
		var b := (global_transform.affine_inverse() * _place_of(mi, e.piece)) * (e.piece.box as AABB)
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
		for i in 0 if how.has("mat") else surfaces.size():   # under a cover they never show, and the renderer errors on them (step 599)
			if surfaces[i] < mi.get_surface_override_material_count():
				copy.set_surface_override_material(i, mi.get_surface_override_material(surfaces[i]))
		# No tint pass and no shadow: a body in flight already draws its broken faces twice (the inside says the rest).
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(copy)
		copy.global_transform = _place_of(mi, piece)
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
	var key := [mesh.resource_path if mesh.resource_path != "" else str(mesh.get_rid().get_id()), cuts]
	if _cuts.has(key):
		return _cuts[key]
	var mid := mesh.get_aabb().get_center()
	var first := Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)).normalized()
	var second := first.cross(Vector3.UP).normalized().rotated(first, randf_range(-0.5, 0.5))
	var made := {}   # side -> {mesh, surfaces, lo, hi}
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		# A list per side in a local of its own: a Packed array held in an Array is copied on every read.
		var a := PackedInt32Array()
		var b := PackedInt32Array()
		var c := PackedInt32Array()
		var d := PackedInt32Array()
		var lo := PackedVector3Array([Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF])
		var hi := PackedVector3Array([-Vector3.INF, -Vector3.INF, -Vector3.INF, -Vector3.INF])
		for i in range(0, index.size(), 3):
			var i0 := index[i]
			var i1 := index[i + 1]
			var i2 := index[i + 2]
			var at := (verts[i0] + verts[i1] + verts[i2]) / 3.0
			var side := int((at - mid).dot(first) > 0.0) + (int((at - mid).dot(second) > 0.0) * 2 if cuts > 1 else 0)
			match side:
				0:
					a.push_back(i0)
					a.push_back(i1)
					a.push_back(i2)
				1:
					b.push_back(i0)
					b.push_back(i1)
					b.push_back(i2)
				2:
					c.push_back(i0)
					c.push_back(i1)
					c.push_back(i2)
				3:
					d.push_back(i0)
					d.push_back(i1)
					d.push_back(i2)
			lo[side] = lo[side].min(at)
			hi[side] = hi[side].max(at)
		var lists := [a, b, c, d]
		for side in 4:
			var tris: PackedInt32Array = lists[side]
			if tris.is_empty():
				continue
			var piece: Dictionary = made.get_or_add(side, {"side": side, "mesh": ArrayMesh.new(), "surfaces": [],
				"lo": lo[side], "hi": hi[side], "cut": true})
			var part := arrays.duplicate()
			part[Mesh.ARRAY_INDEX] = tris
			var am: ArrayMesh = piece.mesh
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part)
			am.surface_set_material(am.get_surface_count() - 1, mesh.surface_get_material(surface))
			piece.surfaces.append(surface)
			piece.lo = (piece.lo as Vector3).min(lo[side])
			piece.hi = (piece.hi as Vector3).max(hi[side])
	var out: Array = made.values()
	for piece: Dictionary in out:
		piece.box = AABB(piece.lo, (piece.hi as Vector3) - (piece.lo as Vector3))
		(piece.mesh as ArrayMesh).custom_aabb = piece.box   # its vertices still hold the whole body
	if _cuts.size() > CUTS_KEPT:
		_cuts.clear()
	_cuts[key] = out
	return out


## A limb that bends (step 610) comes apart at its joints: a piece for each bone, no longer skinned, placed by _place_of.
static func _bones_of(mi: MeshInstance3D) -> Array:
	var key := [mi.mesh.resource_path if mi.mesh.resource_path != "" else str(mi.mesh.get_rid().get_id()), "bones"]
	if _cuts.has(key):
		return _cuts[key]
	var made := {}   # bone of the skin -> piece
	for surface in mi.mesh.get_surface_count():
		var arrays := mi.mesh.surface_get_arrays(surface)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / verts.size()
		var most := PackedInt32Array()
		most.resize(verts.size())
		for v in verts.size():
			var best := v * per
			for k in range(v * per + 1, (v + 1) * per):
				if weights[k] > weights[best]:
					best = k
			most[v] = bones[best]
		arrays[Mesh.ARRAY_BONES] = null
		arrays[Mesh.ARRAY_WEIGHTS] = null
		for bone in mi.skin.get_bind_count():
			var tris := PackedInt32Array()
			var box := AABB()
			for i in range(0, index.size(), 3):
				if most[index[i]] != bone:
					continue
				for k in 3:
					var p := verts[index[i + k]]
					box = AABB(p, Vector3.ZERO) if tris.is_empty() else box.expand(p)
					tris.push_back(index[i + k])
			if tris.is_empty():
				continue
			var piece: Dictionary = made.get_or_add(bone, {"side": bone, "bone": bone, "mesh": ArrayMesh.new(), "surfaces": [], "box": box, "cut": true})
			var part := arrays.duplicate()
			part[Mesh.ARRAY_INDEX] = tris
			var am: ArrayMesh = piece.mesh
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part)
			am.surface_set_material(am.get_surface_count() - 1, mi.mesh.surface_get_material(surface))
			piece.surfaces.append(surface)
			piece.box = (piece.box as AABB).merge(box)
			am.custom_aabb = piece.box
	if _cuts.size() > CUTS_KEPT:
		_cuts.clear()
	_cuts[key] = made.values()
	return _cuts[key]


## Where a piece of `mi` is drawn now, in the world: with its mesh, or with its bone.
static func _place_of(mi: MeshInstance3D, piece: Dictionary) -> Transform3D:
	if not piece.has("bone"):
		return mi.global_transform
	var sk := mi.get_node(mi.skeleton) as Skeleton3D
	var bone := mi.skin.get_bind_bone(piece.bone)
	if bone < 0:
		bone = sk.find_bone(mi.skin.get_bind_name(piece.bone))
	return mi.global_transform * sk.get_bone_global_pose(bone) * mi.skin.get_bind_pose(piece.bone)


## What shows where a body was cut: its far side, in one colour with a little light of its own.
static func inner_of(color: Color, glow: Color) -> StandardMaterial3D:
	color = FxKit.tinted(color)
	glow = FxKit.tinted(glow)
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
