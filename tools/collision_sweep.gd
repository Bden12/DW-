extends SceneTree
## Region 2 collision sweep (step 279, playtest 3 B3): compares what you SEE with what you HIT.
##   BIGGER   a collider whose footprint is more than TOL wider than the mesh beside it (an invisible blocker)
##   SMALLER  a collider more than TOL narrower than its mesh (you clip into the visible prop)
##   NONE     a tall mesh prop with no collider under it (colliders are separate invisible bodies here)
##   INVIS    a small collider standing on open ground with no visible prop on it
##   $GODOT --headless --path . --script res://tools/collision_sweep.gd [-- gloamfen|blightroot]
## Prints "COLLISION_SWEEP <key> <n> findings"; exits 1 when there are findings.
## Hollow walls, floors and rims are skipped (long thin shapes that belong to the layout, not props).

const TOL := 0.4
const MAX_PROP := 8.0   # larger things are terrain, not props

var _out: Array[String] = []
var _root_node: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var key := "gloamfen"
	for a in OS.get_cmdline_user_args():
		key = a
	var n: Node3D
	if key == "blightroot":
		var d := BlightrootHollow.new()
		d.mode = Enums.Mode.NORMAL
		root.add_child(d)
		n = d
	else:
		var f := GloamfenField.new()
		f.mode = Enums.Mode.NORMAL
		f.zone_min = 16
		f.zone_max = 21
		f.rng.seed = 1
		root.add_child(f)
		n = f
	for i in 4:
		await physics_frame
	_root_node = n
	_walk(n)
	var uniq := {}
	for l in _out:
		uniq[l] = true
	for l in uniq:
		print(l)
	print("COLLISION_SWEEP %s %d findings" % [key, uniq.size()])
	quit(1 if uniq.size() > 0 else 0)


func _owned(n: Node) -> bool:
	while n != null:
		if n is Interactable or n is EventProp or n is Npc or n is Combatant or n is JumpCourse or n is GateSiege or n is EggCluster or n is BloomIdol or n is FenWall:
			return true
		n = n.get_parent()
	return false


func _shape_aabb(cs: CollisionShape3D) -> AABB:
	var s := cs.shape
	if s == null:
		return AABB()
	var local: AABB
	if s is BoxShape3D:
		local = AABB(-s.size * 0.5, s.size)
	elif s is CylinderShape3D:
		local = AABB(Vector3(-s.radius, -s.height * 0.5, -s.radius), Vector3(s.radius * 2, s.height, s.radius * 2))
	elif s is SphereShape3D:
		local = AABB(Vector3.ONE * -s.radius, Vector3.ONE * s.radius * 2)
	elif s is CapsuleShape3D:
		local = AABB(Vector3(-s.radius, -s.height * 0.5, -s.radius), Vector3(s.radius * 2, s.height, s.radius * 2))
	elif s is ConvexPolygonShape3D or s is ConcavePolygonShape3D:
		local = s.get_debug_mesh().get_aabb()
	else:
		return AABB()
	return cs.global_transform * local


func _meshes(n: Node, acc: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and (n as MeshInstance3D).visible:
		var m := (n as MeshInstance3D).mesh
		if not (m is PlaneMesh or m is QuadMesh) and m.get_aabb().size.length() > 0.0:
			acc.append((n as Node3D).global_transform * m.get_aabb())
	for c in n.get_children():
		if not c is StaticBody3D:
			_meshes(c, acc)


func _union(list: Array) -> AABB:
	var a: AABB = list[0]
	for i in range(1, list.size()):
		a = a.merge(list[i])
	return a


var _props: Array = []   # {a: AABB, label}
var _cols: Array = []    # {a: AABB, label, body}


func _walk(n: Node) -> void:
	if n is StaticBody3D and not _owned(n):
		for c in n.get_children():
			if c is CollisionShape3D and not (c as CollisionShape3D).disabled:
				var a := _shape_aabb(c)
				if a.size.length() > 0.0 and maxf(a.size.x, a.size.z) <= MAX_PROP:
					_cols.append({"a": a, "label": "%s/%s" % [n.get_parent().name, n.name]})
	elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null and (n as MultiMeshInstance3D).multimesh.mesh != null:
		var mm := (n as MultiMeshInstance3D).multimesh
		for i in mm.instance_count:
			_add_prop(mm.mesh, (n as Node3D).global_transform * mm.get_instance_transform(i), n.name)
	elif n is MeshInstance3D and (n as MeshInstance3D).mesh != null and not _owned(n) and not _in_body(n) and (n as MeshInstance3D).is_visible_in_tree():
		_add_prop((n as MeshInstance3D).mesh, (n as Node3D).global_transform, str(n.get_parent().name))
	if n is StaticBody3D or n is Combatant:
		return
	for c in n.get_children():
		_walk(c)
	if n == _root_node:
		_compare()


func _in_body(n: Node) -> bool:
	var p := n.get_parent()
	while p != null:
		if p is CollisionObject3D:
			return true
		p = p.get_parent()
	return false


func _add_prop(mesh: Mesh, xf: Transform3D, label: String) -> void:
	if mesh is PlaneMesh or mesh is QuadMesh:
		return
	var a := xf * mesh.get_aabb()
	var fp := maxf(a.size.x, a.size.z)
	if a.size.y < 0.9 or fp < 0.5 or fp > MAX_PROP or a.position.y > 1.0 or a.position.y + a.size.y < 0.6:
		return   # flat, tiny, huge (terrain) or overhead: nothing to bump into
	_props.append({"a": a, "label": "%s %s" % [label, mesh.resource_name if mesh.resource_name != "" else mesh.get_class()]})


func _xz(a: AABB) -> Rect2:
	return Rect2(a.position.x, a.position.z, a.size.x, a.size.z)


func _compare() -> void:
	var l: Variant = _root_node.get("layout")
	for p in _props:
		var pr := _xz(p.a)
		var cen := pr.get_center()
		var best: Dictionary = {}
		var best_d := INF
		for c in _cols:
			var cr := _xz(c.a)
			if not cr.grow(0.2).intersects(pr.grow(0.2)):
				continue
			var d := cr.get_center().distance_to(cen)
			if d < best_d:
				best_d = d
				best = c
		var at := "(%.1f, %.1f)" % [cen.x, cen.y]
		if best.is_empty():
			_out.append("NONE %s at %s %.1fx%.1fx%.1f" % [p.label, at, p.a.size.x, p.a.size.y, p.a.size.z])
			continue
		var cr := _xz(best.a)
		var dx := cr.size.x - pr.size.x
		var dz := cr.size.y - pr.size.y
		var shift := cr.get_center().distance_to(cen)
		var info := "%s at %s: mesh %.1fx%.1f, collider %.1fx%.1f (%s), offset %.1f" % [p.label, at, pr.size.x, pr.size.y, cr.size.x, cr.size.y, best.label, shift]
		if maxf(dx, dz) > TOL:
			_out.append("BIGGER " + info)
		elif minf(dx, dz) < -TOL or shift > TOL * 1.5:
			_out.append("SMALLER " + info)
	# colliders standing in the open with nothing visible on them
	for c in _cols:
		var cr := _xz(c.a)
		if c.a.size.y < 0.5 or c.a.size.y > 6.0 and maxf(cr.size.x, cr.size.y) > 4.0:
			continue
		var seen := false
		for p in _props:
			if cr.grow(0.4).intersects(_xz(p.a)):
				seen = true
				break
		if seen:
			continue
		if l != null and l.has_method("cell_of"):
			var cell: Vector2i = l.cell_of(_root_node.to_local(c.a.get_center()))
			if _root_node.has_method("open_at") and not _root_node.open_at(l.center_v(cell)):
				continue   # rock, water: walled by design
		_out.append("INVIS %s at (%.1f, %.1f) %.1fx%.1fx%.1f" % [c.label, cr.get_center().x, cr.get_center().y, c.a.size.x, c.a.size.y, c.a.size.z])
