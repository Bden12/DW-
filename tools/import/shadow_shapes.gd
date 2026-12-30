@tool
extends EditorScenePostImport
## Step 622: bakes one shadow shape for every model part that is painted in several colours. A shadow has no paint, but the
## engine draws a part's shadow once per colour, in every step of the sun's shadow. The shape is all of the part's surfaces
## in one, with exactly the triangles they had at every distance (their own coarser copies, side by side), so the picture
## and the triangle count stay the same and only the draw calls fall. It is kept on the mesh as meta `shadow_shape`;
## ShadowShape (scripts/visuals/shadow_shape.gd) hangs it on the part in the game.
## Set as `import_script/path` in the .glb.import files; project.godot's importer defaults give it to new models.
## No class_name and no use of any: the import runs before the project's classes are known.

const KEY := &"shadow_shape"
## Slots the kits glaze with see-through paint, which casts no shadow: left out of the shape. Meta `shadow_glass` lists them,
## and the game checks that they still are see-through.
const GLASS := ["crystal", "glass", "pane"]


func _post_import(scene: Node) -> Object:
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var m := mi.mesh as ArrayMesh
		if m == null or m.get_blend_shape_count() > 0:
			continue
		var glass := PackedInt32Array()
		for i in m.get_surface_count():
			var paint := m.surface_get_material(i)
			if (paint.resource_name if paint else m.surface_get_name(i)) in GLASS:
				glass.append(i)
		if m.get_surface_count() - glass.size() < 2:
			continue
		var shape := merged(m, glass)
		if shape:
			m.set_meta(KEY, shape)
			m.set_meta(&"shadow_glass", glass)
	return scene


## All surfaces of `m` but the glass as one: positions (and bones) only, corners shared, with every coarser step any of them had.
static func merged(m: ArrayMesh, glass := PackedInt32Array()) -> ArrayMesh:
	var parts: Array = m.get("_surfaces")
	var verts := PackedVector3Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var skinned := (m.surface_get_format(0) & Mesh.ARRAY_FORMAT_BONES) != 0
	var eight := m.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	var per := 8 if eight else 4
	var seen := {}
	var steps := []      # per surface: [[edge length, its indices in the shape's corners], ..], finest first
	var edges := {}
	for s in m.get_surface_count():
		if s in glass:
			continue
		var f := m.surface_get_format(s)
		if m.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES or (f & Mesh.ARRAY_FORMAT_INDEX) == 0 \
				or ((f & Mesh.ARRAY_FORMAT_BONES) != 0) != skinned or (f & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) != eight:
			return null
		var arr := m.surface_get_arrays(s)
		var at: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var map := PackedInt32Array()
		map.resize(at.size())
		for i in at.size():
			var key: Variant = at[i]
			if skinned:
				key = [at[i], (arr[Mesh.ARRAY_BONES] as PackedInt32Array).slice(i * per, i * per + per),
					(arr[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array).slice(i * per, i * per + per)]
			if not seen.has(key):
				seen[key] = verts.size()
				verts.append(at[i])
				if skinned:
					bones.append_array(key[1])
					weights.append_array(key[2])
			map[i] = seen[key]
		var mine := [[0.0, _moved(arr[Mesh.ARRAY_INDEX], map)]]
		var lods: Array = (parts[s] as Dictionary).get("lods", [])
		for l in range(0, lods.size(), 2):
			mine.append([lods[l], _moved(_indices(lods[l + 1], at.size()), map)])
			edges[lods[l]] = true
		steps.append(mine)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_INDEX] = _at(steps, 0.0)
	if skinned:
		out[Mesh.ARRAY_BONES] = bones
		out[Mesh.ARRAY_WEIGHTS] = weights
	var coarser := {}
	for e: float in edges:
		coarser[e] = _at(steps, e)
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], coarser, eight)
	shape.custom_aabb = m.custom_aabb
	if not glass.is_empty() and not skinned:
		shape.custom_aabb = m.get_aabb()      # the coarser copies are chosen by the size of the whole
	return shape


## What the surfaces draw together when edges up to `edge` may be lost: each its own coarsest copy that is allowed.
static func _at(steps: Array, edge: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	for mine: Array in steps:
		var pick: PackedInt32Array = mine[0][1]
		for l in mine:
			if l[0] <= edge:
				pick = l[1]
		out.append_array(pick)
	return out


static func _moved(idx: PackedInt32Array, map: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(idx.size())
	for i in idx.size():
		out[i] = map[idx[i]]
	return out


static func _indices(raw: PackedByteArray, verts: int) -> PackedInt32Array:
	if verts > 65536:
		return raw.to_int32_array()
	var out := PackedInt32Array()
	@warning_ignore("integer_division")
	out.resize(raw.size() / 2)
	for i in out.size():
		out[i] = raw.decode_u16(i * 2)
	return out
