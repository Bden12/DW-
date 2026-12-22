class_name WorldPos
## World positions for nodes that may not be in the tree yet. Fields and dungeons are built before they are
## added (and unit tests never add them), and there Node3D.global_position logs "!is_inside_tree()" and
## answers the origin. These walk up the parents instead, so a build gives the same places either way.


static func xform(n: Node3D) -> Transform3D:
	if n.is_inside_tree():
		return n.global_transform
	var t := n.transform
	var up := n.get_parent() as Node3D
	while up != null and not n.top_level:
		t = up.transform * t
		n = up
		up = n.get_parent() as Node3D
	return t


static func of(n: Node3D) -> Vector3:
	return xform(n).origin


## Moves `n` to the world position `at` (what setting global_position does in the tree).
static func place(n: Node3D, at: Vector3) -> void:
	if n.is_inside_tree():
		n.global_position = at
		return
	var up := n.get_parent() as Node3D
	n.position = at if up == null or n.top_level else xform(up).affine_inverse() * at
