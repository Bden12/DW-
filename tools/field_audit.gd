extends SceneTree
## Field collision audit (step 192). Builds a field and walks a capsule over it, then reports:
##   LEAK   a reachable spot inside rock, water, a root wall or off the map (an invisible wall is missing)
##   PIT    a reachable spot on open ground with no floor under it (a place to fall out of the world)
##   PROP   a visible prop you can walk through (a mesh with no collider under it)
##   SHOT   rock a shot flies through, or a tall solid that lets shots pass
##   STUCK  a spawn, chest, bloom or door inside a collider, or a nav path an enemy-sized capsule can't follow
##   $GODOT --headless --path . --script res://tools/field_audit.gd [-- gloamfen|saltmere|aetherworks|skyreach]
## Prints one summary line "FIELD_AUDIT <key> <n> findings" and exits 1 when there are findings.

const STEP := 1.0
const PLAYER_R := 0.45
const FLOOR_Y := 0.0

var _space: PhysicsDirectSpaceState3D
var _field: FieldArea
var _skip: Array[RID] = []
var _out: Array[String] = []
var _count := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var key := "gloamfen"
	for a in OS.get_cmdline_user_args():
		key = a
	var seeds := 6
	for sd in seeds:   # packs and ambushes place by chance (a commander's angle, events): several builds
		_field = _make(key, sd + 1, [Enums.Mode.NORMAL, Enums.Mode.HARD, Enums.Mode.NIGHTMARE][sd % 3])
		root.add_child(_field)
		for i in 4:
			await physics_frame
		_space = root.world_3d.direct_space_state
		_collect_skip()
		if sd == 0:
			_audit_walk("start")
			_audit_props()
			_audit_shots()
		_audit_spawns(sd == 0)
		if _field is GloamfenField and sd == 0:
			var g := _field as GloamfenField
			g.skip_to_siege()
			for i in 4:
				await physics_frame
			_collect_skip()
			_audit_walk("idols lit, causeway up")
			_audit_route()
		_field.queue_free()
		await process_frame
	var uniq := {}
	for line in _out:
		uniq[line] = true
	for line in uniq:
		print(line)
	print("FIELD_AUDIT %s %d findings %s" % [key, uniq.size(), _count])
	quit(1 if uniq.size() > 0 else 0)


func _make(key: String, seed_: int, mode: Enums.Mode) -> FieldArea:
	var def := RegionDef.by_key(key)
	var f: FieldArea = def.field_script.new()
	f.def = def
	f.mode = mode
	f.zone_min = 16
	f.zone_max = 21
	f.rng.seed = seed_
	return f


func _note(kind: String, text: String) -> void:
	_count[kind] = _count.get(kind, 0) + 1
	_out.append("%s %s" % [kind, text])


## Everything that isn't a StaticBody3D (enemies, the player, areas) is ignored by every query.
func _collect_skip() -> void:
	_skip.clear()
	_skip_walk(_field)


func _skip_walk(n: Node) -> void:
	if n is CollisionObject3D and not n is StaticBody3D:
		_skip.append((n as CollisionObject3D).get_rid())
	for c in n.get_children():
		_skip_walk(c)


func _capsule(r: float, h: float) -> CapsuleShape3D:
	var s := CapsuleShape3D.new()
	s.radius = r
	s.height = h
	return s


func _params(shape: Shape3D, at: Vector3, motion := Vector3.ZERO) -> PhysicsShapeQueryParameters3D:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, at)
	q.motion = motion
	q.exclude = _skip
	q.collide_with_areas = false
	return q


func _blocked_at(shape: Shape3D, at: Vector3, ignore_owned := false) -> bool:
	for h in _space.intersect_shape(_params(shape, at), 8):
		if not ignore_owned or not _owned(h.collider):
			return true
	return false


## Interactables (chests, doors, stones, NPCs, event props) carry their own bodies and meshes.
func _owned(n: Node) -> bool:
	while n != null and n != _field:
		if n is Interactable or n is EventProp or n is Npc or n is GateSiege or n is EggCluster or n is BloomIdol or n is FenWall:
			return true
		n = n.get_parent()
	return false


func _floor_at(x: float, z: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, 3.0, z), Vector3(x, -4.0, z))
	q.exclude = _skip
	var hit := _space.intersect_ray(q)
	if hit.is_empty() or hit.normal.y < 0.5:
		return NAN
	return hit.position.y


# --- LEAK and PIT: a breadth-first walk of a capsule over a 1 m grid ---------------------------------

func _audit_walk(label: String) -> void:
	var l := _field.layout
	var cap := _capsule(PLAYER_R, 1.8)
	var start := _field.arrival_point()
	var key := func(p: Vector2i) -> int: return (p.x + 200) * 1000 + (p.y + 200)
	var origin := Vector2(start.x, start.z)
	var seen := {}
	var q: Array[Vector2i] = [Vector2i.ZERO]
	seen[key.call(Vector2i.ZERO)] = true
	var leaks := {}
	var pits := {}
	var reached := 0
	var bounds := l.bounds().grow(12.0)
	while not q.is_empty() and reached < 400000:
		var g: Vector2i = q.pop_back()
		reached += 1
		var p := Vector3(origin.x + g.x * STEP, 0, origin.y + g.y * STEP)
		var c := l.cell_of(p)
		var ch := l.at(c.x, c.y)
		var inside := l.bounds().has_point(Vector2(p.x, p.z))
		if not inside or not _field.walkable(c.x, c.y) and ch != "f":
			if not leaks.has(c):
				leaks[c] = [p, ch if inside else "off-map"]
			continue
		if ch == "f":
			continue   # a jump course's pool: the course owns its falls
		if is_nan(_floor_at(p.x, p.z)):
			if not pits.has(c):
				pits[c] = p
			continue
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
				Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			var n: Vector2i = g + d
			if seen.has(key.call(n)):
				continue
			var np := Vector3(origin.x + n.x * STEP, 0, origin.y + n.y * STEP)
			if not bounds.has_point(Vector2(np.x, np.z)):
				continue
			var from := p + Vector3(0, 1.0, 0)
			var res := _space.cast_motion(_params(cap, from, np - p))
			if res.size() >= 2 and res[0] >= 1.0 and not _blocked_at(cap, np + Vector3(0, 1.0, 0)):
				seen[key.call(n)] = true
				q.append(n)
	for c in leaks:
		_note("LEAK", "[%s] cell %s '%s' reachable at (%.1f, %.1f)" % [label, str(c), leaks[c][1], leaks[c][0].x, leaks[c][0].z])
	for c in pits:
		_note("PIT", "[%s] cell %s '%s' has no floor at (%.1f, %.1f)" % [label, str(c), l.at(c.x, c.y), pits[c].x, pits[c].z])
	print("walk [%s]: %d spots reached" % [label, reached])


# --- PROP: visible things you can walk through --------------------------------------------------------

func _audit_props() -> void:
	var found := {}
	_prop_walk(_field, found)
	for k in found:
		var f: Dictionary = found[k]
		_note("PROP", "%s x%d, about %.1f x %.1f x %.1f m, first at (%.1f, %.1f)" % [k, f.n, f.size.x, f.size.y, f.size.z, f.at.x, f.at.z])


func _prop_walk(n: Node, found: Dictionary) -> void:
	if n.is_in_group("critters"):
		return   # a stampede's herd (step 568): living things that run round you, not props
	if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
		var mm := (n as MultiMeshInstance3D).multimesh
		if mm.mesh != null:
			for i in mm.instance_count:
				_prop_check(mm.mesh, (n as Node3D).global_transform * mm.get_instance_transform(i), _label(n, mm.mesh), found)
	elif n is MeshInstance3D and (n as MeshInstance3D).mesh != null and not _in_course_or_body(n) and (OS.has_environment("AUDIT_OWNED") or not _owned(n)):
		_prop_check((n as MeshInstance3D).mesh, (n as Node3D).global_transform, _label(n, (n as MeshInstance3D).mesh), found)
	for c in n.get_children():
		_prop_walk(c, found)


func _in_course_or_body(n: Node) -> bool:
	var p := n.get_parent()
	while p != null and p != _field:
		if p is CollisionObject3D or p is JumpCourse or p is Combatant:
			return true
		p = p.get_parent()
	return false


func _label(n: Node, mesh: Mesh) -> String:
	var s := mesh.resource_name if mesh.resource_name != "" else mesh.get_class()
	var par := n.get_parent()
	return "%s (%s under %s)" % [s, n.name if n is MeshInstance3D else "batched", par.get_class() + ":" + String(par.get_script().get_global_name()) if par != null and par.get_script() != null else str(par.get_class() if par else "")]


func _prop_check(mesh: Mesh, xf: Transform3D, label: String, found: Dictionary) -> void:
	if mesh is PlaneMesh or mesh is QuadMesh or mesh.get_aabb().size.x > 20.0:
		return
	var a := xf * mesh.get_aabb()
	var size := a.size
	var foot := Vector2(size.x, size.z)
	if foot.x < 0.5 and foot.y < 0.5 or size.y < 0.7 or a.position.y > 1.0 or a.position.y + a.size.y < 0.5:
		return   # too thin, too low, or overhead: you step over it or under it
	var ctr := a.get_center()
	var l := _field.layout
	var cell := l.cell_of(ctr)
	var ch := l.at(cell.x, cell.y)
	if not _field.walkable(cell.x, cell.y) and ch != "k":
		return   # stands in rock or water already walled
	var r := clampf(minf(foot.x, foot.y) * 0.25, 0.1, 0.6)
	var probe := _capsule(r, 0.6)
	if _blocked_at(probe, Vector3(ctr.x, clampf(ctr.y, 0.8, 1.5), ctr.z)):
		return
	var k := "%s %s" % [label, "%.1fx%.1f" % [snappedf(size.x, 0.5), snappedf(size.y, 0.5)]]
	if not found.has(k):
		found[k] = {"n": 0, "size": size, "at": ctr}
	found[k].n += 1


# --- SHOT: rock must stop a shot, water must not; tall solids that shots pass -------------------------

func _audit_shots() -> void:
	var l := _field.layout
	var w := _field.get_world_3d()
	var rock_open := 0
	for r in l.height:
		for c in l.width:
			if not _field.walkable(c, r) or l.at(c, r) == "f":
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = Vector2i(c, r) + d
				if l.at(n.x, n.y) != "#":
					continue
				var a := l.center_v(Vector2i(c, r)) + Vector3(0, 1.2, 0)
				var b := l.center_v(n) + Vector3(0, 1.2, 0)
				if not Projectile.blocked(w, a, b):
					rock_open += 1
					_note("SHOT", "a shot from cell (%d,%d) flies through rock at (%d,%d)" % [c, r, n.x, n.y])
	_shot_walk(_field)


func _shot_walk(n: Node) -> void:
	if n is StaticBody3D and n.has_meta(Projectile.SHOTS_PASS):
		for cs in n.get_children():
			if cs is CollisionShape3D and cs.shape is BoxShape3D:
				var s := (cs.shape as BoxShape3D).size
				var p := (n as Node3D).global_position
				var cell := _field.layout.cell_of(p)
				var ch := _field.layout.at(cell.x, cell.y)
				if s.y > 1.5 and not "~kf".contains(ch) and s.x < 4.9:
					_note("SHOT", "a %.1f x %.1f x %.1f m solid at (%.1f, %.1f) on '%s' lets shots through" % [s.x, s.y, s.z, p.x, p.z, ch])
	for c in n.get_children():
		_shot_walk(c)


# --- STUCK: spawns inside colliders, routes an enemy-sized body can't follow --------------------------

func _audit_spawns(markers: bool) -> void:
	var l := _field.layout
	for e in get_nodes_in_group("enemies"):
		if not e is Enemy or not is_instance_valid(e) or not _field.is_ancestor_of(e):
			continue
		var p: Vector3 = e.global_position
		var shape: CapsuleShape3D = _capsule(0.5, 1.6)
		for c in e.get_children():
			if c is CollisionShape3D and c.shape is CapsuleShape3D:
				shape = c.shape
		var ec := l.cell_of(p)
		var air: bool = _is_air(e)
		var src := "pack" if _field.pack_enemies.has(e) else "event" if _field.event_enemies.has(e) else "rampager" if _field.rampager == e else "hunt" if _field.hunt == e else "other"
		var what := "%s (%s) at (%.1f, %.1f) cell %s '%s'" % [e.get("kind"), src, p.x, p.z, str(ec), l.at(ec.x, ec.y)]
		if air:
			continue   # flyers hover over props and water
		if not _field.open_at(p):
			_note("STUCK", "%s spawns on ground nothing can stand on" % what)
		elif _blocked_at(shape, p + Vector3(0, shape.height * 0.5 * e.scale.x + 0.2, 0)):
			var by := ""
			for h in _space.intersect_shape(_params(shape, p + Vector3(0, shape.height * 0.5 * e.scale.x + 0.2, 0)), 4):
				var col: Node = h.collider
				by += " [%s %s at (%.1f,%.1f,%.1f)]" % [col.get_class(), String(col.get_script().get_global_name()) if col.get_script() else "", col.global_position.x, col.global_position.y, col.global_position.z]
			_note("STUCK", "%s spawns inside a collider%s" % [what, by])
	if not markers:
		return
	var small := _capsule(0.4, 1.4)
	for ch in ["$", "g", "N", "w", "h", "u", "e", "p", "i", "q"]:
		for cell in l.find(ch):
			if _blocked_at(small, l.center_v(cell) + Vector3(0, 0.95, 0), true):
				_note("STUCK", "marker '%s' at cell %s sits inside a collider" % [ch, str(cell)])


func _is_air(e: Node) -> bool:
	return e.get("flying") == true or str(e.get("kind")).contains("wing")


## A body of each size follows the field's own nav path between the route's stops, steering round
## what is in the way (what an enemy does); it is STUCK if it stops getting closer.
func _audit_route() -> void:
	var l := _field.layout
	var prev: Vector3 = _field.arrival_point()
	var bad := {}
	for step in _field.route():
		var at: Vector3 = step.at
		var c := l.cell_of(at)
		if step.action in ["jump", "land"] or l.at(c.x, c.y) in ["f", "i"] or not _field.walkable(c.x, c.y):
			prev = at
			continue
		var interact: bool = not step.action in ["walk", "pack", "gate"]
		var path: Array[Vector3] = _field.nav_path(prev, at)
		for r in [0.45, 0.9]:
			var from := prev
			for wp in path:
				var res := _sim_walk(from, wp, r)
				if not res.ok and interact and wp == path[path.size() - 1]:
					break   # the last metres to a chest, stone or NPC end at its own body
				if not res.ok and _near_course(res.at):
					break   # a ramp is a slope you climb, not a wall
				if not res.ok:
					var k := "%d,%d,%s" % [roundi(res.at.x / 4.0), roundi(res.at.z / 4.0), str(r)]
					if not bad.has(k):
						bad[k] = true
						var near := ""
						var probe := _capsule(r + 0.6, 1.8)
						for h in _space.intersect_shape(_params(probe, res.at + Vector3(0, 0.95, 0)), 6):
							var col: Node = h.collider
							near += " [%s %s at (%.1f,%.1f)]" % [col.get_class(), String(col.get_script().get_global_name()) if col.get_script() else "", col.global_position.x, col.global_position.z]
						_note("STUCK", "a body of radius %.2f gets stuck at (%.1f, %.1f) going to %s at (%.1f, %.1f), near%s" % [r, res.at.x, res.at.z, step.action, wp.x, wp.z, near])
					break
				from = wp
		prev = at


func _near_course(p: Vector3) -> bool:
	if not _field is GloamfenField:
		return false
	for key in GloamfenCourses.SITES:
		var c: JumpCourse = (_field as GloamfenField).courses[key]
		var sz := GloamfenCourses.size_of(key)
		var r := Rect2(c.position.x, c.position.z - sz.y, sz.x, sz.y).grow(12.0)   # the pool, its ramps and platforms
		if r.has_point(Vector2(p.x, p.z)):
			return true
	return false


func _sim_walk(from: Vector3, to: Vector3, r: float) -> Dictionary:
	var body := _capsule(r, maxf(1.6, r * 2.0 + 0.2))
	var y := body.height * 0.5 + 0.05
	var pos := from
	if _blocked_at(body, from + Vector3(0, y, 0)):
		return {"ok": true, "at": pos}   # a chest or stone's own standing spot: this body doesn't fit there, no verdict
	var best := INF
	var since := 0
	for i in 1500:
		var d := Vector3(to.x - pos.x, 0, to.z - pos.z)
		var dist := d.length()
		if dist < 1.2:
			return {"ok": true, "at": pos}
		if dist < best - 0.05:
			best = dist
			since = 0
		else:
			since += 1
			if since > 25:
				return {"ok": false, "at": pos}
		var dir := d / dist
		var moved := false
		for ang in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
			var m: Vector3 = dir.rotated(Vector3.UP, ang) * minf(0.5, dist)
			var res := _space.cast_motion(_params(body, pos + Vector3(0, y, 0), m))
			if res.size() >= 2 and res[0] >= 1.0:
				pos += m
				moved = true
				break
		if not moved:
			since += 5
			if OS.has_environment("AUDIT_DEBUG") and since > 20:
				print("blocked at ", pos, " dir ", dir)
	return {"ok": false, "at": pos}
