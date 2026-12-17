class_name ElementFx
extends RefCounted
## Step 167 (Builds B14, GDD 22 / art README §7): the spectacle of the five element keystones. Each burst has its
## own SHAPE as well as its colour (so colour is never the only signal): Fire a pillar with rising embers, Water
## a ring wave with leaping droplets, Thunder a bolt from the sky that forks, Dark an implosion around a black
## core, Ground a ring of rock slabs bursting up over two shockwaves. All unshaded quads and solids that fade out
## in under a second, plus one short light flash (glow stays reserved for aether, so the light is the only glow).

const COL := {&"pyre": Color(1.0, 0.5, 0.15), &"tide": Color(0.4, 0.78, 1.0), &"storm": Color(1.0, 0.95, 0.4),
	&"maw": Color(0.62, 0.35, 0.9), &"quake": Color(0.78, 0.6, 0.38)}


static func _mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	return m


static func _mesh(root: Node3D, mesh: Mesh, m: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.position = pos
	return mi


static func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s


static func _ring(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 24
	t.ring_segments = 6
	return t


static func _box(sz: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = sz
	return b


## An expanding flat ring on the ground that fades.
static func _wave(root: Node3D, m: Material, radius: float, secs: float, thick := 0.12) -> void:
	var r := _mesh(root, _ring(1.0 - thick, 1.0), m, Vector3(0, 0.1, 0))
	r.scale = Vector3(0.2, 0.3, 0.2)
	r.create_tween().tween_property(r, "scale", Vector3(radius, 0.3, radius), secs).set_ease(Tween.EASE_OUT)


static func _bolt(root: Node3D, from: Vector3, to: Vector3, m: Material, width: float) -> void:
	var prev := from
	var d := to - from
	var steps := maxi(4, int(d.length() / 1.2))
	for i in range(1, steps + 1):
		var p := from + d * (float(i) / steps)
		if i < steps:
			p += Vector3(randf_range(-0.45, 0.45), 0.0, randf_range(-0.45, 0.45))
		var len := maxf(prev.distance_to(p), 0.01)
		var b := _mesh(root, _box(Vector3(width, width, len)), m, (prev + p) * 0.5)
		b.look_at_from_position(b.position, p, Vector3.UP if absf((p - prev).normalized().y) < 0.95 else Vector3.RIGHT)
		prev = p


static func play(parent: Node, id: StringName, at: Vector3, victims: Array, radius: float) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var col: Color = COL[id]
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = at
	var m := _mat(col)
	var life := 0.7
	match id:
		&"pyre":   # a pillar of fire, a ring and embers thrown up
			var pil := _mesh(root, _box(Vector3(1.0, 1.0, 1.0)), m, Vector3(0, 0.1, 0))
			pil.scale = Vector3(0.4, 0.2, 0.4)
			var tp := pil.create_tween().set_parallel(true)
			tp.tween_property(pil, "scale", Vector3(1.6, 6.5, 1.6), 0.25).set_ease(Tween.EASE_OUT)
			tp.tween_property(pil, "position:y", 3.2, 0.25).set_ease(Tween.EASE_OUT)
			_wave(root, m, radius, 0.3)
			for i in 16:
				var a := TAU * i / 16.0
				var e := _mesh(root, _sphere(0.12), m, Vector3(cos(a), 0.2, sin(a)) * randf_range(0.3, 1.2))
				var up := Vector3(cos(a) * randf_range(0.5, 2.0), randf_range(3.0, 6.0), sin(a) * randf_range(0.5, 2.0))
				e.create_tween().tween_property(e, "position", e.position + up, 0.6).set_ease(Tween.EASE_OUT)
			life = 0.8
		&"tide":   # a wave ring, a second thinner one behind, droplets arcing out
			_wave(root, m, radius, 0.4, 0.2)
			var m2 := _mat(col.lightened(0.4))
			_wave(root, m2, radius * 0.7, 0.35, 0.08)
			for i in 14:
				var a := TAU * i / 14.0
				var dd := _mesh(root, _sphere(0.14), m, Vector3(cos(a), 0.3, sin(a)) * 0.6)
				var tw := dd.create_tween()
				tw.tween_property(dd, "position", Vector3(cos(a), 1.6, sin(a)) * radius * 0.6, 0.25).set_ease(Tween.EASE_OUT)
				tw.tween_property(dd, "position", Vector3(cos(a), 0.1, sin(a)) * radius * 0.8, 0.25).set_ease(Tween.EASE_IN)
			life = 0.7
		&"storm":   # a bolt from the sky onto the first enemy, forks to the others, a flash on the ground
			var wide := _mat(Color(col.r, col.g, col.b, 0.5))
			var sky := Vector3(3.2, 9.0, 2.4)   # slanted, so the top-down camera sees a bolt, not a dot
			_bolt(root, sky, Vector3(0, 0.2, 0), _mat(Color(1, 1, 1, 0.95)), 0.2)
			_bolt(root, sky + Vector3(0.2, 0, 0.1), Vector3(0, 0.2, 0), wide, 0.7)
			var spot := _mesh(root, CylinderMesh.new(), wide, Vector3(0, 0.12, 0))
			(spot.mesh as CylinderMesh).top_radius = 1.4
			(spot.mesh as CylinderMesh).bottom_radius = 1.4
			(spot.mesh as CylinderMesh).height = 0.05
			for v in victims:
				if v is Node3D and (v as Node3D).is_inside_tree() and (v as Node3D).global_position.distance_to(at) > 0.5:
					_bolt(root, Vector3(0, 1.2, 0), root.to_local((v as Node3D).global_position + Vector3(0, 1.0, 0)), m, 0.12)
			_wave(root, m, 2.2, 0.2)
			life = 0.45
		&"maw":   # embers of dark falling inward to a black core with a purple rim
			var core := _mesh(root, _sphere(0.5), _mat(Color(0.05, 0.0, 0.1, 0.95)), Vector3(0, 1.0, 0))
			core.scale = Vector3.ONE * 0.2
			var tc := core.create_tween()
			tc.tween_property(core, "scale", Vector3.ONE * 2.4, 0.3).set_ease(Tween.EASE_OUT)
			tc.tween_property(core, "scale", Vector3.ONE * 0.1, 0.25).set_ease(Tween.EASE_IN)
			var rim := _mesh(root, _ring(0.85, 1.0), m, Vector3(0, 1.0, 0))
			rim.rotation.x = deg_to_rad(70.0)
			rim.scale = Vector3.ONE * 0.6
			var tr := rim.create_tween().set_parallel(true)
			tr.tween_property(rim, "scale", Vector3.ONE * 3.0, 0.3).set_ease(Tween.EASE_OUT)
			tr.tween_property(rim, "rotation:z", TAU, 0.55)
			for i in 14:
				var a := TAU * i / 14.0
				var s := _mesh(root, _sphere(0.1), m, Vector3(cos(a), 0.5, sin(a)) * radius * 0.8)
				s.create_tween().tween_property(s, "position", Vector3(0, 1.0, 0), 0.35).set_ease(Tween.EASE_IN)
			life = 0.65
		&"quake":   # two shockwaves and a ring of rock slabs thrown up
			_wave(root, m, radius, 0.35, 0.15)
			_wave(root, _mat(col.darkened(0.25)), radius * 0.6, 0.25, 0.1)
			for i in 12:
				var a := TAU * i / 12.0
				var slab := _mesh(root, _box(Vector3(0.7, 1.4, 0.4)), m, Vector3(cos(a), -0.6, sin(a)) * radius * 0.55)
				slab.rotation.y = -a
				slab.rotation.x = deg_to_rad(randf_range(-20.0, 20.0))
				var ts := slab.create_tween()
				ts.tween_property(slab, "position:y", 0.6, 0.15).set_ease(Tween.EASE_OUT)
				ts.tween_interval(0.25)
				ts.tween_property(slab, "position:y", -0.8, 0.2)
			life = 0.75
	var flash := OmniLight3D.new()
	flash.light_color = col
	flash.light_energy = 6.0
	flash.omni_range = maxf(radius, 4.0) * 1.2
	root.add_child(flash)
	flash.position = Vector3(0, 1.5, 0)
	flash.create_tween().tween_property(flash, "light_energy", 0.0, 0.3)
	var tw := root.create_tween()
	tw.tween_interval(life * 0.55)
	tw.tween_property(m, "albedo_color:a", 0.0, life * 0.45)
	tw.tween_callback(root.queue_free)
