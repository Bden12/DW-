class_name ImpactFx
extends RefCounted
## Hit sparks (docs/art/README.md §7): a burst of short streaks at the point of contact, flying
## out along the blow and fading fast. They're plain unshaded quads (no glow: that's for aether),
## and they freeze with everything else during hitstop.

static var _mat: StandardMaterial3D


static func burst(parent: Node, at: Vector3, dir: Vector3, color: Color, count: int = 6) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.vertex_color_use_as_albedo = true
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = at
	for i in count:
		var s := MeshInstance3D.new()
		var q := BoxMesh.new()
		q.size = Vector3(0.07, 0.07, 0.55)
		s.mesh = q
		var m := _mat.duplicate() as StandardMaterial3D
		m.albedo_color = color
		s.material_override = m
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(s)
		# Fan out around the blow's direction, mostly sideways and up.
		var a := (float(i) / maxf(count - 1, 1) - 0.5) * 2.2 + randf_range(-0.2, 0.2)
		var out := dir.rotated(Vector3.UP, a) + Vector3(0, randf_range(0.1, 0.8), 0)
		out = out.normalized()
		s.look_at_from_position(Vector3.ZERO, out, Vector3.UP if absf(out.y) < 0.95 else Vector3.RIGHT)
		var dist := randf_range(0.6, 1.1)
		var tw := s.create_tween().set_parallel(true)
		tw.tween_property(s, "position", out * dist, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(s, "scale", Vector3(0.3, 0.3, 0.05), 0.16).set_ease(Tween.EASE_IN)
		tw.tween_property(m, "albedo_color:a", 0.0, 0.16).set_ease(Tween.EASE_IN)
	# A flash disc at the point of contact.
	var f := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	f.mesh = sm
	var fm := _mat.duplicate() as StandardMaterial3D
	fm.albedo_color = Color(1, 1, 1, 0.8)
	f.material_override = fm
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.scale = Vector3.ONE * 0.25
	root.add_child(f)
	var ft := f.create_tween().set_parallel(true)
	ft.tween_property(f, "scale", Vector3.ONE * 0.7, 0.1).set_ease(Tween.EASE_OUT)
	ft.tween_property(fm, "albedo_color:a", 0.0, 0.1)
	var done := root.create_tween()
	done.tween_interval(0.25)
	done.tween_callback(root.queue_free)
