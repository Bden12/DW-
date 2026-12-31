extends SceneTree
## Step 648: the picture sheet for "lasers you can read": today's look and two variants, each with one and two
## beams, low and tall, at the game camera (55 degrees, 14 m, FOV 45) under the Aetherworks' dungeon light.
## Draws nothing in the game: the owner picks a look first. Beams come from LaserHazard.pose_at, so the geometry is real.
##   RES=1600x900 tools/sh/render.sh laser_looks <out_dir>     then stitch the 12 PNGs (row_col.png)

const COLS := ["one_low", "two_low", "one_tall", "two_tall"]
const ROWS := ["today", "a", "b"]

var out_dir := "user://laser_looks"
var cell := 0
var frames := 0
var holder: Node3D
var hazards: Array = []
var times: Array = []
var env: Dictionary


## A LaserHazard drawn in one of the proposed looks. `style`: "a" strip, threads and chevrons; "b" curtain and wedge.
class Proposal extends LaserHazard:
	var style := "a"

	func _animate(_delta: float) -> void:
		pass

	func draw() -> void:
		var tall := kind == Kind.GATE or (kind == Kind.SWEEPER and not low)
		var top := LaserHazard.TALL_H if tall else LaserHazard.LOW_H
		_rail_mat.emission_energy_multiplier = 0.25
		var samples: Array = []
		var steps := 14
		for k in steps + 1:
			var pose := pose_at(_t + LaserHazard.AHEAD * k / steps)
			if not pose["live"]:
				break
			samples.append(pose["beams"].map(func(b): return _line(b)))
		if samples.is_empty():
			return
		for i in samples[0].size():
			_beam_look(samples[0][i], top, tall)
			if style == "a":
				_chevrons(samples, i)
			else:
				_wedge(samples, i)

	## A beam as points in local space, ends and ring alike.
	func _line(beam: Dictionary) -> PackedVector3Array:
		var o := _origin()
		var out := PackedVector3Array()
		for k in 25:
			var p: Vector2
			if beam.has("r"):
				p = beam["c"] + Vector2.from_angle(TAU * k / 24.0) * float(beam["r"])
			else:
				p = (beam["a"] as Vector2).lerp(beam["b"], k / 24.0)
			out.append(Vector3(p.x - o.x, 0, p.y - o.y))
		return out

	func _beam_look(line: PackedVector3Array, top: float, tall: bool) -> void:
		var up := Vector3(0, top, 0)
		# The beam itself: the only bright line. Tall ones carry it at the top and at chest height.
		for h in [top]:   # one bright line per beam, so lines count beams
			_tube(line, h, 0.11, Color(1.0, 0.22, 0.1, 0.9), true)
			_tube(line, h, 0.05, Color(1.0, 0.96, 0.88, 1.0), false, 2)
		# The contact strip straight under it.
		_flat(line, 0.03, 0.2, Color(0.75, 0.06, 0.04, 0.75 if style == "a" else 0.55))
		if style == "a":
			# Threads tying beam to floor: a few for a low beam, a close curtain for a tall one.
			var every := 2 if tall else 3
			for k in range(0, line.size(), every):
				_quad(line[k] - _side(line, k) * 0.018, line[k] + _side(line, k) * 0.018,
					line[k] + up + _side(line, k) * 0.018, line[k] + up - _side(line, k) * 0.018,
					Color(1.0, 0.35, 0.22, 0.75), Color(1.0, 0.35, 0.22, 0.75), true)
				if not tall:
					_box(line[k] + up, Vector3(0.11, 0.11, 0.11), Color(1.0, 0.5, 0.3, 1.0))
			if tall:
				_curtain(line, top, 0.14, 0.08)
		else:
			_curtain(line, top, 0.5, 0.22)
			for end in [0, line.size() - 1]:
				_box(line[end] + up * 0.5, Vector3(0.14, top, 0.14), Color(0.55, 0.12, 0.08, 1.0))
			if tall:   # crossbars: "a fence", not only a taller thing
				for h in [0.55, 1.7]:
					_tube(line, h, 0.04, Color(1.0, 0.3, 0.18, 0.7), true)

	func _curtain(line: PackedVector3Array, top: float, bottom_a: float, top_a: float) -> void:
		var up := Vector3(0, top, 0)
		for k in line.size() - 1:
			_quad(line[k], line[k + 1], line[k + 1] + up, line[k] + up,
				Color(1.0, 0.12, 0.06, bottom_a), Color(1.0, 0.12, 0.06, top_a), true)

	## A: small arrowheads on the floor between the beam and where it will be, fading with distance.
	func _chevrons(samples: Array, i: int) -> void:
		var now: PackedVector3Array = samples[0][i]
		var last := samples.size() - 1
		for k in ([2, 4, 6, 8] if i % 2 == 0 else [1, 3, 5, 7]):   # along the beam, interleaved
			for f in [0.3, 0.62, 0.95]:
				var j := mini(int(round(f * 14)), last)
				if j < 2:
					continue
				var p: Vector3 = samples[j][i][k * 3]
				var from: Vector3 = samples[maxi(j - 2, 0)][i][k * 3]
				var dir := p - from
				if dir.length() < 0.05 or p.distance_to(now[k * 3]) < 0.45:
					continue
				dir = dir.normalized()
				var side := Vector3(-dir.z, 0, dir.x)
				var c := Color(1.0, 0.3, 0.18, lerpf(0.9, 0.35, f))
				var tip := p + dir * 0.22 + Vector3(0, 0.04, 0)
				for s in [-1.0, 1.0]:
					var wing: Vector3 = p - dir * 0.08 + side * 0.26 * s + Vector3(0, 0.04, 0)
					_quad(wing, wing - dir * 0.13, tip - dir * 0.15, tip, c, c, true)

	## B: a soft floor glow from the beam toward where it will be, gone at the far edge (no leading line).
	func _wedge(samples: Array, i: int) -> void:
		var n := samples.size() - 1
		var lift := Vector3(0, 0.035, 0)
		for j in n:
			var a0 := 0.45 * pow(1.0 - float(j) / 14.0, 2.0) + 0.04
			var a1 := 0.45 * pow(1.0 - float(j + 1) / 14.0, 2.0) + 0.04
			var l0: PackedVector3Array = samples[j][i]
			var l1: PackedVector3Array = samples[j + 1][i]
			for k in l0.size() - 1:
				_quad(l0[k] + lift, l0[k + 1] + lift, l1[k + 1] + lift, l1[k] + lift,
					Color(1.0, 0.18, 0.08, a0), Color(1.0, 0.18, 0.08, a1), true)

	func _side(line: PackedVector3Array, k: int) -> Vector3:
		var d := line[mini(k + 1, line.size() - 1)] - line[maxi(k - 1, 0)]
		return d.normalized()

	func _tube(line: PackedVector3Array, h: float, thick: float, col: Color, add: bool, priority := 1) -> void:
		var up := Vector3(0, h, 0)
		for k in line.size() - 1:
			var m := MeshInstance3D.new()
			var b := BoxMesh.new()
			var d := line[k + 1] - line[k]
			b.size = Vector3(d.length() + 0.001, thick, thick)
			m.mesh = b
			var mat := _mat(col, add)
			mat.render_priority = priority
			m.material_override = mat
			m.position = (line[k] + line[k + 1]) * 0.5 + up
			m.rotation.y = atan2(-d.z, d.x)
			add_child(m)

	func _flat(line: PackedVector3Array, y: float, width: float, col: Color) -> void:
		var up := Vector3(0, y, 0)
		for k in line.size() - 1:
			var d := (line[k + 1] - line[k]).normalized()
			var s := Vector3(-d.z, 0, d.x) * width * 0.5
			_quad(line[k] - s + up, line[k + 1] - s + up, line[k + 1] + s + up, line[k] + s + up, col, col, false)

	func _box(at: Vector3, p_size: Vector3, col: Color) -> void:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = p_size
		m.mesh = b
		m.material_override = _mat(col, false)
		m.position = at
		add_child(m)

	## p0-p1 take c0, p2-p3 take c1.
	func _quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, c0: Color, c1: Color, mix: bool) -> void:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in [[p0, c0], [p1, c0], [p2, c1], [p0, c0], [p2, c1], [p3, c1]]:
			st.set_color(v[1])
			st.add_vertex(v[0])
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		var mat := _mat(Color.WHITE, false)
		mat.vertex_color_use_as_albedo = true
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)

	func _mat(col: Color, add: bool) -> StandardMaterial3D:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = col
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		if add:
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		return mat


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	env = WorldLook.build(root)
	WorldLook.apply(env.env, env.sun, 0.0, RegionDef.by_key("aetherworks").look)


func _slab(at: Vector3, p_size: Vector3, col: Color) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = p_size
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.8
	m.material_override = mat
	m.position = at
	holder.add_child(m)


func _laser(style: String, kind: LaserHazard.Kind, at: Vector3, t: float, setup: Dictionary) -> void:
	var h: LaserHazard
	if style == "today":
		h = LaserHazard.new()
	else:
		var p := Proposal.new()
		p.style = style
		h = p
	h.kind = kind
	h.position = at
	for key in setup:
		h.set(key, setup[key])
	holder.add_child(h)
	h.set_process(false)
	h.set_physics_process(false)
	hazards.append(h)
	times.append(t)


func _setup_cell() -> void:
	var style: String = ROWS[cell / COLS.size()]
	var col: String = COLS[cell % COLS.size()]
	holder = Node3D.new()
	root.add_child(holder)
	hazards = []
	times = []
	_slab(Vector3(0, -0.5, 0), Vector3(30, 1, 30), Color(0.2, 0.23, 0.27))
	for i in range(-7, 8):
		_slab(Vector3(i * 2.0, 0.002, 0), Vector3(0.04, 0.004, 30), Color(0.13, 0.15, 0.18))
		_slab(Vector3(0, 0.003, i * 2.0), Vector3(30, 0.004, 0.04), Color(0.13, 0.15, 0.18))
	var room := Vector2(10, 9)
	var mid := LaserHazard.SWEEP_WARN + room.y / LaserHazard.SWEEP_SPEED * 0.27
	match col:
		"one_low":
			_laser(style, LaserHazard.Kind.SCAN, Vector3.ZERO, mid, {"size": room})
		"two_low":
			_laser(style, LaserHazard.Kind.TWIN, Vector3.ZERO, mid, {"size": room})
		"one_tall":
			_laser(style, LaserHazard.Kind.SWEEPER, Vector3(-2.5, 0, 0), 0.0, {"arm": 5.5, "start_angle": -0.45})
		"two_tall":
			_laser(style, LaserHazard.Kind.SWEEPER, Vector3(-4.0, 0, -1.0), 0.0, {"arm": 4.0, "start_angle": -0.2})
			_laser(style, LaserHazard.Kind.SWEEPER, Vector3(4.0, 0, 1.0), 0.0, {"arm": 4.0, "start_angle": PI - 0.2})
	var body: Node3D = ModelLibrary.build(&"cindrel", Color(0.9, 0.45, 0.2), Enums.Element.FIRE)
	body.position = Vector3(1.2, 0, 3.4)
	body.rotation.y = 0.3
	holder.add_child(body)
	var cam := Camera3D.new()
	cam.fov = 45.0
	holder.add_child(cam)
	var p := deg_to_rad(55.0)
	cam.position = Vector3(0, sin(p) * 14.0, cos(p) * 14.0)
	cam.rotation = Vector3(-p, 0, 0)
	cam.current = true


func _process(_delta: float) -> bool:
	if holder == null:
		_setup_cell()
		frames = 0
	for i in hazards.size():
		var h: LaserHazard = hazards[i]
		h._t = times[i]
		h.advance(0.0, [])
		if not (h is Proposal):
			h._animate(0.0)
		elif frames == 1:
			h.draw()
	frames += 1
	if frames < 8:
		return false
	var path := "%s/%s_%s.png" % [out_dir, ROWS[cell / COLS.size()], COLS[cell % COLS.size()]]
	root.get_viewport().get_texture().get_image().save_png(path)
	holder.queue_free()
	holder = null
	cell += 1
	return cell >= ROWS.size() * COLS.size()
