class_name ReactionFx
extends RefCounted
## Step 150 (GDD 22, GDD 16), redone in step 179 (docs/PLAN-vfx.md): each reaction has its own SHAPE
## on the body, so colour is never the only signal, and its own three phases (FxKit.life): a quick
## build-up on the body, an impact at full contrast that grows on an ease-out curve to the size that
## matters, and a dissipation that erodes it away.
##   Shatter: frost crusts the body, eight ice shards burst out, a frost ring; shards on each splashed foe.
##   Conduct: a bright pinch, then forked bolts up and to each linked enemy that flicker twice, sparks on each.
##   Blight Flare: the body swells sick green, a cloud rolls out to the reaction radius over a stain ring.
##   Sunder: two great slashes cross and slam down, plates crack off, a dust ring.
##   Arc Bleed: a crescent slash over the body, then curved slashes leap to each target, eaten from the tail.
## Kept short (under a second) and low on the ground so they never hide an enemy's tell.

## Core (near white) and edge colour per reaction. Arc Bleed is rose, not red: red means danger.
const LOOK := {
	&"shatter": [Color(0.95, 1.0, 1.0), Color(0.45, 0.8, 1.0)],
	&"conduct": [Color(1.0, 1.0, 0.92), Color(1.0, 0.88, 0.25)],
	&"blight": [Color(0.85, 1.0, 0.55), Color(0.22, 0.3, 0.08)],
	&"sunder": [Color(1.0, 0.96, 0.85), Color(1.0, 0.62, 0.2)],
	&"arc_bleed": [Color(1.0, 0.93, 0.96), Color(0.78, 0.22, 0.62)],
	&"overload": [Color(1.0, 0.98, 0.85), Color(1.0, 0.6, 0.15)],
}


static func play(parent: Node, id: StringName, at: Vector3, linked: Array, target: Node3D = null) -> void:
	if parent == null or not parent.is_inside_tree() or not FxKit.enabled:
		return
	var body := FxKit.body_of(target)
	var root := FxKit.root_at(parent, at, 1.4)
	var core: Color = LOOK[id][0]
	var edge: Color = LOOK[id][1]
	var mid := Vector3(0, body.x * 0.5, 0)
	var ends := []   # each linked enemy's middle, in root space
	for o in linked:
		if is_instance_valid(o):
			var ob := FxKit.body_of(o)
			ends.append(root.to_local((o as Node3D).global_position) + Vector3(0, ob.x * 0.5, 0))
	match id:
		&"shatter":
			_shatter(root, mid, body, ends, core, edge)
		&"conduct":
			_conduct(root, mid, body, ends, core, edge)
		&"blight":
			_blight(root, mid, body, core, edge)
		&"sunder":
			_sunder(root, mid, body, core, edge)
		&"arc_bleed":
			_arc_bleed(root, mid, body, ends, core, edge)
		&"overload":
			_overload(root, mid, body, ends, core, edge)


## Step 285 (R1): the burst, drawn at the burst radius so the player sees how far it reaches. Each reaction
## has its own shape on the ground (never colour alone): Shatter a ring of ice spikes, Conduct four straight
## bolts, Blight a ring of blobs, Sunder an X, Arc Bleed three curved slashes, Overload a double ring.
static func burst(parent: Node, id: StringName, at: Vector3, r: float = Tuning.REACTION_BURST_RADIUS) -> void:
	if parent == null or not parent.is_inside_tree() or not FxKit.enabled:
		return
	var root := FxKit.root_at(parent, at, 1.2)
	var core: Color = LOOK[id][0]
	var edge: Color = LOOK[id][1]
	var y := Vector3(0, 0.08, 0)
	match id:
		&"shatter":
			for i in 12:
				var a := TAU * i / 12.0
				var s := FxKit.part(root, FxKit.shard(), FxKit.SOLID, core, edge, Vector3(cos(a), 0, sin(a)) * r * 0.85 + y)
				s.look_at(root.to_global(s.position + Vector3(cos(a), 1.2, sin(a))), Vector3.UP, true)
				s.scale = Vector3(1.6, 1.6, 1.0)
				FxKit.life(s, 0.1, 0.1, 0.35, 0.2)
		&"conduct":
			for i in 4:
				var a := TAU * i / 4.0 + PI * 0.25
				var d := Vector3(cos(a), 0, sin(a))
				var b := FxKit.part(root, FxKit.ribbon(FxKit.bolt_points(y + d * 0.6, y + d * r, 6, 0.35), 0.28, 0.5), FxKit.RIBBON, core, edge)
				FxKit.life(b, 0.06, 0.05, 0.3, 1.0, Vector3.ZERO, 0.0, true)
		&"blight":
			for i in 10:
				var a := TAU * i / 10.0
				var p := FxKit.part(root, FxKit.puff(), FxKit.SOLID, core, edge, Vector3(cos(a), 0.3, sin(a)) * r * 0.8)
				p.scale = Vector3.ONE * 1.6
				FxKit.life(p, 0.15, 0.15, 0.4, 0.3, Vector3(0, 0.5, 0))
		&"sunder":
			for sgn in [-1.0, 1.0]:
				var d := Vector3(1, 0, sgn).normalized()
				var b := FxKit.part(root, FxKit.ribbon([y - d * r, y + d * r], 0.4, 0.0), FxKit.RIBBON, core, edge)
				FxKit.life(b, 0.06, 0.1, 0.3, 1.0, Vector3.ZERO, 0.0, true)
		&"arc_bleed":
			for i in 3:
				var a := TAU * i / 3.0
				var p0 := y + Vector3(cos(a), 0, sin(a)) * r
				var p1 := y + Vector3(cos(a + 1.9), 0, sin(a + 1.9)) * r
				var b := FxKit.part(root, FxKit.ribbon(FxKit.arc_points(p0, p1, 0.25, Vector3(0, 0, 0), 10), 0.3, 0.6), FxKit.RIBBON, core, edge)
				FxKit.life(b, 0.08, 0.05, 0.3, 1.0, Vector3.ZERO, 0.0, true)
		&"overload":
			_ground_ring(root, r * 0.55, core, edge, 0.06, 0.3)
	_ground_ring(root, r, core, edge, 0.1, 0.4)


static func _ground_ring(root: Node3D, radius: float, core: Color, edge: Color, build: float, fade: float, at := Vector3.ZERO) -> void:
	var r := FxKit.part(root, FxKit.ring(), FxKit.RIBBON, core, edge, at + Vector3(0, 0.06, 0))
	r.scale = Vector3.ONE * radius
	FxKit.life(r, build, 0.05, fade, 0.3, Vector3.ZERO, 0.0, false, false)


static func _shatter(root: Node3D, mid: Vector3, body: Vector2, ends: Array, core: Color, edge: Color) -> void:
	# Build-up: a frost crust over the body.
	var crust := FxKit.part(root, FxKit.shell(), FxKit.SOLID, core, edge, mid)
	crust.scale = Vector3(body.y * 1.25, body.x * 0.6, body.y * 1.25)
	crust.set_instance_shader_parameter(&"alpha", 0.4)   # see-through: never hide the enemy
	FxKit.life(crust, 0.06, 0.03, 0.2, 0.85)
	# Impact: shards burst out and up, then tumble and erode.
	var n := 8
	for i in n:
		var a := TAU * (i + randf_range(-0.2, 0.2)) / n
		var dir := Vector3(cos(a), randf_range(0.15, 0.6), sin(a)).normalized()
		var s := FxKit.part(root, FxKit.shard(), FxKit.SOLID, core, edge, mid + dir * body.y * 0.6)
		s.look_at(root.to_global(s.position + dir), Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT, true)
		s.scale = Vector3(1.8, 1.8, 1.0) * randf_range(0.9, 1.3) * clampf(body.x * 0.7, 0.9, 1.8)
		FxKit.life(s, 0.09, 0.12, 0.35, 0.15, dir * 0.9 + Vector3(0, -0.35, 0))
	_ground_ring(root, maxf(body.y * 2.6, 1.6), core, edge, 0.12, 0.4)
	for e in ends:
		for k in 3:
			var d := Vector3(randf_range(-1, 1), randf_range(0.2, 1.0), randf_range(-1, 1)).normalized()
			var t := FxKit.part(root, FxKit.shard(), FxKit.SOLID, core, edge, e)
			t.look_at(root.to_global(e + d), Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT, true)
			t.scale = Vector3(1.6, 1.6, 0.8)
			FxKit.life(t, 0.08, 0.1, 0.3, 0.2, d * 0.5)


static func _conduct(root: Node3D, mid: Vector3, body: Vector2, ends: Array, core: Color, edge: Color) -> void:
	# Build-up: a bright pinch on the body.
	var pinch := FxKit.part(root, FxKit.puff(), FxKit.PUFF, core, edge, mid)
	pinch.scale = Vector3.ONE * body.y * 2.4
	FxKit.life(pinch, 0.05, 0.04, 0.25, 0.3)
	# Impact: a bolt up into the air and one to each linked enemy; each flickers to a new path twice.
	var targets := [mid + Vector3(randf_range(-0.3, 0.3), body.x * 1.3, randf_range(-0.3, 0.3))] + ends
	for e in targets:
		for k in 3:
			var b := FxKit.part(root, FxKit.ribbon(FxKit.bolt_points(mid, e, 6, 0.32), 0.16), FxKit.RIBBON, core, edge)
			b.visible = k == 0
			FxKit.life(b, 0.05, 0.12 + k * 0.08, 0.18)
			if k > 0:
				var b_ref: WeakRef = weakref(b)
				root.get_tree().create_timer(0.06 * k, false).timeout.connect(func():
					var bb = b_ref.get_ref()
					if bb != null:
						bb.visible = true)
	for e in ends:
		var spark := FxKit.part(root, FxKit.puff(), FxKit.PUFF, core, edge, e)
		spark.scale = Vector3.ONE * 1.1
		FxKit.life(spark, 0.08, 0.1, 0.3, 0.2)
	_ground_ring(root, maxf(body.y * 2.0, 1.2), core, edge, 0.1, 0.3)


static func _blight(root: Node3D, mid: Vector3, body: Vector2, core: Color, edge: Color) -> void:
	var radius := float(Tuning.REACTIONS[&"blight"].radius)
	# Build-up: the body swells sick green.
	var swell := FxKit.part(root, FxKit.shell(), FxKit.SOLID, core, Color(edge, 0.7), mid)
	swell.scale = Vector3(body.y * 1.3, body.x * 0.62, body.y * 1.3)
	swell.set_instance_shader_parameter(&"alpha", 0.5)
	FxKit.life(swell, 0.1, 0.0, 0.15, 0.7)
	# Impact: a cloud of soft puffs rolls out to the radius (dark edges, pale cores), over a stain ring.
	for i in 11:
		var a := TAU * i / 11.0 + randf_range(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		var p := FxKit.part(root, FxKit.puff(), FxKit.PUFF, core, edge, mid + Vector3(0, randf_range(-0.2, 0.3), 0))
		p.scale = Vector3.ONE * randf_range(1.3, 1.9) * (1.0 if i % 2 else 1.3)
		p.set_instance_shader_parameter(&"alpha", 0.55)
		FxKit.life(p, 0.2, 0.08, 0.45, 0.25, d * radius * randf_range(0.45, 0.8) + Vector3(0, 0.25, 0))
	var c := FxKit.part(root, FxKit.puff(), FxKit.PUFF, core, edge, mid + Vector3(0, 0.2, 0))
	c.scale = Vector3.ONE * radius * 1.1
	c.set_instance_shader_parameter(&"alpha", 0.4)
	FxKit.life(c, 0.2, 0.05, 0.4, 0.3)
	var stain := FxKit.part(root, FxKit.ring(), FxKit.RIBBON, core, edge, Vector3(0, 0.06, 0))
	stain.scale = Vector3.ONE * radius
	FxKit.life(stain, 0.2, 0.25, 0.45, 0.4, Vector3.ZERO, 0.0, false, false)


static func _sunder(root: Node3D, mid: Vector3, body: Vector2, core: Color, edge: Color) -> void:
	# Build-up and impact: two great crescent slashes cross over the body and slam down to it.
	var w := body.y * 2.4 + 0.9
	var cam := root.get_viewport().get_camera_3d()
	var right := Vector3.RIGHT
	if cam != null:
		right = cam.global_basis.x
		right.y = 0.0
		right = right.normalized()
	for sgn: float in [-1.0, 1.0]:
		var a := mid + right * (-w * 0.5 * sgn) + Vector3(0, body.x * 0.65, 0)
		var b := mid + right * (w * 0.5 * sgn) - Vector3(0, body.x * 0.45, 0)
		var x := FxKit.part(root, FxKit.ribbon(FxKit.arc_points(a, b, 0.0, Vector3(0, 0.25, 0) * sgn, 10), 0.55, 1.0),
			FxKit.RIBBON, core, edge, Vector3(0, 0.9, 0))
		FxKit.life(x, 0.08, 0.08, 0.25, 1.0, Vector3(0, -0.9, 0), 0.0, true)
	# Plates crack off the body and drop.
	for i in 6:
		var a2 := TAU * i / 6.0 + randf_range(-0.3, 0.3)
		var d := Vector3(cos(a2), randf_range(0.3, 0.8), sin(a2)).normalized()
		var p := FxKit.part(root, FxKit.shard(), FxKit.SOLID, core, edge, mid + d * body.y * 0.5)
		p.look_at(root.to_global(p.position + d), Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT, true)
		p.scale = Vector3(1.6, 0.6, 0.45) * clampf(body.x * 0.5, 0.7, 1.4)
		FxKit.life(p, 0.06, 0.1, 0.4, 0.4, d * 0.8 + Vector3(0, -0.9, 0), randf_range(-2, 2))
	_ground_ring(root, maxf(body.y * 2.4, 1.5), core, Color(0.55, 0.45, 0.35), 0.14, 0.45)


static func _arc_bleed(root: Node3D, mid: Vector3, body: Vector2, ends: Array, core: Color, edge: Color) -> void:
	# A crescent slash across the body first...
	var w := body.y * 1.6 + 0.5
	var over := FxKit.part(root, FxKit.ribbon(FxKit.arc_points(mid + Vector3(-w * 0.5, 0.35, 0.2), mid + Vector3(w * 0.5, -0.25, -0.2),
		0.35, Vector3.ZERO, 10), 0.5, 1.0), FxKit.RIBBON, core, edge)
	FxKit.life(over, 0.07, 0.06, 0.25, 1.0, Vector3.ZERO, 0.0, true)
	# ...then a curved slash leaps to each target, a beat later, eaten from its tail.
	for e in ends:
		var dist: float = mid.distance_to(e)
		var side: Vector3 = (e - mid).cross(Vector3.UP).normalized() * dist * 0.15
		var arc := FxKit.part(root, FxKit.ribbon(FxKit.arc_points(mid, e, 0.5 + dist * 0.08, side, 14), 0.4, 0.6),
			FxKit.RIBBON, core, edge)
		arc.visible = false
		var arc_ref: WeakRef = weakref(arc)
		root.get_tree().create_timer(0.06, false).timeout.connect(func():
			var arc_n = arc_ref.get_ref()
			if arc_n != null:
				arc_n.visible = true
				FxKit.life(arc_n, 0.1, 0.06, 0.25, 1.0, Vector3.ZERO, 0.0, true))
		var nick := FxKit.part(root, FxKit.ribbon(FxKit.arc_points(e + Vector3(-0.35, 0.25, 0), e + Vector3(0.45, -0.25, 0), 0.15), 0.34, 1.0),
			FxKit.RIBBON, core, edge)
		nick.visible = false
		var nick_ref: WeakRef = weakref(nick)
		root.get_tree().create_timer(0.16, false).timeout.connect(func():
			var nick_n = nick_ref.get_ref()
			if nick_n != null:
				nick_n.visible = true
				FxKit.life(nick_n, 0.05, 0.05, 0.2, 1.0, Vector3.ZERO, 0.0, true))


## Step 219: Overload: a flash ring on the ground (the 3 m blast's edge, never colour alone) with a bolt
## from the body to each enemy the blast caught, and a shell that pops outward.
static func _overload(root: Node3D, mid: Vector3, body: Vector2, ends: Array, core: Color, edge: Color) -> void:
	_ground_ring(root, float(Tuning.REACTIONS[&"overload"].radius), core, edge, 0.08, 0.35)
	var pop := FxKit.part(root, FxKit.shell(), FxKit.SOLID, core, edge, mid)
	pop.scale = Vector3(body.y * 1.2, body.x * 0.6, body.y * 1.2)
	pop.set_instance_shader_parameter(&"alpha", 0.4)   # see-through: never hide the enemy
	FxKit.life(pop, 0.05, 0.05, 0.25, 1.0, Vector3.ZERO, 0.0, false, false)
	for e in ends:
		var dist: float = mid.distance_to(e)
		var side: Vector3 = (e - mid).cross(Vector3.UP).normalized() * dist * 0.2
		var arc := FxKit.part(root, FxKit.ribbon(FxKit.arc_points(mid, e, 0.4, side, 10), 0.3, 0.5),
			FxKit.RIBBON, core, edge)
		FxKit.life(arc, 0.06, 0.05, 0.22, 1.0, Vector3.ZERO, 0.0, true)
