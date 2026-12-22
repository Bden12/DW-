class_name DistortFx
extends RefCounted
## Step 253 (docs/PLAN-vfx.md V9): the in-world look of a Distorted run, on the shared FxKit shader.
##   engine(root): the camp's Distortion Engine - two ribbon rings turn against each other over the
##   core, and violet motes rise and erode, forever. Friendly aether violet-blue, never red.
##   core(pickup, color): an Aether Core on the ground - an orbiting ring and a crown of shards, so
##   the rare drop reads from across the room (the beam, pips and label stay as they were).
## CurseSign (a node) is the third piece: the rune ring under a cursed player.

const LOOK := [Color(0.92, 0.9, 1.0), Color(0.55, 0.5, 1.0)]
const CORE_CORE := Color(0.92, 0.97, 1.0)


static func _loop(n: Node3D, turns_per_s: float, axis := Vector3.UP) -> void:
	var start := n.rotation
	var n_ref: WeakRef = weakref(n)
	var turn := func(v: float) -> void:
		var nn = n_ref.get_ref()
		if nn != null:
			nn.rotation = start + axis * v
	n.create_tween().set_loops().tween_method(turn, 0.0, TAU * signf(turns_per_s), 1.0 / absf(turns_per_s))


## A mote that rises from a to b over `secs` and erodes in and out, forever.
static func _rise(g: GeometryInstance3D, a: Vector3, b: Vector3, secs: float, delay: float) -> void:
	g.set_instance_shader_parameter(&"erode", 1.0)
	var g_ref: WeakRef = weakref(g)
	var step := func(t: float) -> void:
		var gn = g_ref.get_ref()
		if gn == null:
			return
		gn.position = a.lerp(b, t)
		var fade := clampf(t * 5.0, 0.0, 1.0) * clampf((1.0 - t) * 3.0, 0.0, 1.0)
		gn.set_instance_shader_parameter(&"erode", 1.0 - fade * 0.95)
	var tw := g.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func():
		var gn = g_ref.get_ref()
		if gn != null:
			gn.create_tween().set_loops().tween_method(step, 0.0, 1.0, secs))


static func engine(root: Node3D) -> void:
	if not FxKit.enabled:
		return
	var fx := Node3D.new()
	fx.name = "EngineFx"
	fx.position = Vector3(0, 1.7, 0)
	root.add_child(fx)
	for k in 2:
		var r := FxKit.part(fx, FxKit.ring(), FxKit.RIBBON, LOOK[0], LOOK[1])
		r.rotation.x = PI * 0.5 + (0.5 if k == 0 else -0.5)
		r.scale = Vector3.ONE * (1.15 if k == 0 else 0.9)
		r.set_instance_shader_parameter(&"alpha", 0.8)
		_loop(r, 0.35 if k == 0 else -0.5, Vector3.UP)
	for i in 6:
		var a := TAU * i / 6.0
		var m := FxKit.part(fx, FxKit.puff(), FxKit.PUFF, LOOK[0], LOOK[1])
		m.scale = Vector3.ONE * 0.3
		var from := Vector3(cos(a) * 0.5, -1.0, sin(a) * 0.5)
		_rise(m, from, from + Vector3(cos(a) * 0.2, 2.4, sin(a) * 0.2), 2.6, i * 0.43)


## The camp's Blightwell (step 398): a slow ribbon on the pool and sour motes that drift up past the shard.
static func well(root: Node3D, pale: Color, color: Color) -> void:
	if not FxKit.enabled:
		return
	var fx := Node3D.new()
	fx.name = "WellFx"
	fx.position = Vector3(0, 1.1, 0)
	root.add_child(fx)
	var r := FxKit.part(fx, FxKit.ring(), FxKit.RIBBON, pale, color)
	r.rotation.x = PI * 0.5
	r.scale = Vector3.ONE * 0.8
	r.set_instance_shader_parameter(&"alpha", 0.7)
	_loop(r, -0.25)
	for i in 5:
		var a := TAU * i / 5.0
		var m := FxKit.part(fx, FxKit.puff(), FxKit.PUFF, pale, color)
		m.scale = Vector3.ONE * 0.24
		var from := Vector3(cos(a) * 0.7, 0.0, sin(a) * 0.7)
		_rise(m, from, Vector3(cos(a + 0.9) * 0.35, 1.7, sin(a + 0.9) * 0.35), 3.2, i * 0.64)


static func core(pickup: Node3D, color: Color) -> void:
	if not FxKit.enabled:
		return
	var fx := Node3D.new()
	fx.name = "CoreFx"
	fx.position = Vector3(0, 0.05, 0)
	pickup.add_child(fx)
	var ring := FxKit.part(fx, FxKit.ring(), FxKit.RIBBON, CORE_CORE, color)
	ring.rotation.x = PI * 0.5 - 0.5
	ring.scale = Vector3.ONE * 0.62
	ring.set_instance_shader_parameter(&"alpha", 0.85)
	_loop(ring, 0.6)
	var crown := Node3D.new()
	fx.add_child(crown)
	for i in 5:
		var a := TAU * i / 5.0
		var s := FxKit.part(crown, FxKit.shard(), FxKit.SOLID, CORE_CORE, color, Vector3(cos(a) * 0.3, 0.32, sin(a) * 0.3))
		s.scale = Vector3.ONE * 0.28
		s.look_at_from_position(s.position, s.position + Vector3(cos(a) * 0.5, 1.0, sin(a) * 0.5), Vector3.UP)
		s.set_instance_shader_parameter(&"alpha", 0.9)
	_loop(crown, -0.4)
	for i in 3:
		var m := FxKit.part(fx, FxKit.puff(), FxKit.PUFF, CORE_CORE, color)
		m.scale = Vector3.ONE * 0.18
		var a := TAU * i / 3.0
		var from := Vector3(cos(a) * 0.25, 0.0, sin(a) * 0.25)
		_rise(m, from, from + Vector3(0, 1.1, 0), 1.8, i * 0.6)
