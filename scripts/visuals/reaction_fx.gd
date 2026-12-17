class_name ReactionFx
extends RefCounted
## Step 150 (GDD 22, GDD 16): each reaction has its own SHAPE on the body, so colour is never the
## only signal: Shatter a ring of ice spikes, Conduct a zigzag bolt to each linked enemy, Blight
## Flare a swelling cloud of blobs, Sunder an X slammed down, Arc Bleed a curved slash to each target.

static func _mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	return m


static func _bar(root: Node3D, from: Vector3, to: Vector3, width: float, m: Material) -> MeshInstance3D:
	var b := MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(width, width, maxf(from.distance_to(to), 0.01))
	b.mesh = q
	b.material_override = m
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(b)
	b.position = (from + to) * 0.5
	if from.distance_to(to) > 0.01:
		b.look_at(root.to_global(to), Vector3.UP if absf((to - from).normalized().y) < 0.95 else Vector3.RIGHT)
	return b


static func play(parent: Node, id: StringName, at: Vector3, linked: Array) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var col: Color = Reactions.COLOR[id]
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = at + Vector3(0, 0.9, 0)
	var m := _mat(col)
	match id:
		&"shatter":   # eight spikes burst out and fall
			for i in 8:
				var a := TAU * i / 8.0
				var d := Vector3(cos(a), 0.15, sin(a))
				var s := _bar(root, d * 0.2, d * 1.3, 0.1, m)
				s.scale = Vector3(1, 1, 0.2)
				s.create_tween().tween_property(s, "scale", Vector3(0.3, 0.3, 1.1), 0.12).set_ease(Tween.EASE_OUT)
		&"conduct":   # a zigzag bolt up from the body and to each linked enemy
			_zig(root, Vector3.ZERO, Vector3(0, 1.6, 0), m)
			for o in linked:
				_zig(root, Vector3.ZERO, root.to_local((o as Node3D).global_position + Vector3(0, 0.9, 0)), m)
		&"blight":    # a cloud of blobs swelling out to the cloud's radius
			var r := float(Tuning.REACTIONS[&"blight"].radius)
			for i in 9:
				var blob := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 0.5
				sm.height = 1.0
				blob.mesh = sm
				blob.material_override = m
				root.add_child(blob)
				var a := TAU * i / 9.0
				blob.position = Vector3(cos(a), randf_range(-0.3, 0.3), sin(a)) * r * 0.5
				blob.scale = Vector3.ONE * 0.2
				blob.create_tween().tween_property(blob, "scale", Vector3.ONE * 1.1, 0.25).set_ease(Tween.EASE_OUT)
		&"sunder":    # an X that slams down over the body
			for sign in [-1.0, 1.0]:
				var x := _bar(root, Vector3(-0.8 * sign, 0.8, 0), Vector3(0.8 * sign, -0.8, 0), 0.12, m)
				x.position.y += 1.2
				x.create_tween().tween_property(x, "position:y", x.position.y - 1.2, 0.1).set_ease(Tween.EASE_IN)
		&"arc_bleed": # a curved slash to each target it jumps to (and one over the body)
			_arc(root, Vector3(-0.8, 0.8, 0), Vector3(0.8, -0.4, 0), m)
			for o in linked:
				_arc(root, Vector3.ZERO, root.to_local((o as Node3D).global_position + Vector3(0, 0.9, 0)), m)
	var tw := root.create_tween()
	tw.tween_interval(0.25)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.2)
	tw.tween_callback(root.queue_free)


static func _zig(root: Node3D, a: Vector3, b: Vector3, m: Material) -> void:
	var prev := a
	var d := b - a
	for i in range(1, 5):
		var p := a + d * (i / 4.0)
		if i < 4:
			p += Vector3(randf_range(-0.3, 0.3), randf_range(-0.2, 0.2), randf_range(-0.3, 0.3))
		_bar(root, prev, p, 0.07, m)
		prev = p


static func _arc(root: Node3D, a: Vector3, b: Vector3, m: Material) -> void:
	var prev := a
	var lift := Vector3(0, 0.6, 0)
	for i in range(1, 7):
		var t := i / 6.0
		var p := a.lerp(b, t) + lift * sin(PI * t)
		_bar(root, prev, p, 0.09, m)
		prev = p
