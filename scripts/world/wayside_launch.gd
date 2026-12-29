class_name WaysideLaunch
extends Wayside
## The launch line (step 564): two to four aether pads that throw you across a meadow, one onto the next,
## through a trail of shards. The pads are JumpPlatform launch pads on a JumpCourse (no pool: nothing to
## fall into), so the jump kit's sizing rules hold them (`course.validate()`), and every arc is checked to
## pass over open meadow. Step off a pad during its warning and nothing happens.

const TOP := 0.08          # a pad's top over the meadow: walked onto, not jumped
const SHARD_SHARES := [0.3, 0.5, 0.7]

var course: JumpCourse
var shards: Array[Vector3] = []
var got: Array[bool] = []
var _gems: Array[Node3D] = []


func fit(s: Survey, at: Vector3, heading: Vector3, rng: RandomNumberGenerator) -> Dictionary:
	var want := rng.randi_range(2, 4)
	for pads in range(want, 1, -1):
		var pts: Array = [Vector3(at.x, 0.0, at.z)]
		var dir := heading
		for i in pads:
			dir = dir.rotated(Vector3.UP, deg_to_rad(rng.randf_range(-24.0, 24.0)))
			var next: Vector3 = pts[i] + dir * rng.randf_range(Tuning.WAYSIDE_LAUNCH_STEP.x, Tuning.WAYSIDE_LAUNCH_STEP.y)
			if not _pad_room(s, next):
				break
			pts.append(next)
		if pts.size() > pads and _room(s, pts):
			var all: Array = []
			for i in pts.size() - 1:
				all.append(pts[i])
				all.append((pts[i] as Vector3).lerp(pts[i + 1], 0.5))
			all.append(pts[-1])
			return {"pads": pts, "points": all, "keep": pts}
	return {}


func _pad_room(s: Survey, p: Vector3) -> bool:
	return s.ok(p, 2.0, Tuning.WAYSIDE_OFF_ROUTE, PADS)


## Pads off the route on open ground, and open ground under every arc (the pads past the first are already held).
func _room(s: Survey, pts: Array) -> bool:
	if not _pad_room(s, pts[0]):
		return false
	for i in pts.size() - 1:
		var leg: Vector3 = pts[i + 1] - pts[i]
		var n := int(leg.length())
		for t in range(1, n):
			if not s.ok(pts[i] + leg * (float(t) / n), 1.5):
				return false
	return true


func set_up(f: FieldArea) -> void:
	super(f)
	var pads: Array = layout.pads
	course = JumpCourse.new()
	var up := Vector3(0, TOP, 0)
	for i in pads.size():
		var last := i == pads.size() - 1
		var p := JumpPlatform.make(JumpPlatform.Kind.STATIC if last else JumpPlatform.Kind.LAUNCH, pads[i] + up,
			Vector2(3.0, 3.0) if last else Vector2(2.4, 2.4), 0.0)
		if region_key() != "aetherworks":   # the lab's own alloy pads belong there
			p.dress = _dress_pad
		p.centres = true
		course.add(p)
	for i in pads.size() - 1:
		course.link(i, i + 1, "launch")   # before it enters the tree: the arc's marks need the target
	add_child(course)
	for i in pads.size() - 1:
		for share in SHARD_SHARES:
			shards.append(flight_point(pads[i] + up, pads[i + 1] + up, share))
			got.append(false)
			_gems.append(_gem(shards[-1]))
	beacon(pads[0], course)


## Where the thrown body's middle is, `share` of the way along the throw from `a` to `b` (the player's own arc).
static func flight_point(a: Vector3, b: Vector3, share: float) -> Vector3:
	var f := MoveFeel.launch_flight(b.y - a.y)
	var y := 0.0
	var vy: float = f.vy
	var dt := 1.0 / 240.0
	for i in int(f.time * share / dt):
		vy -= MoveFeel.gravity(PlayerController.GRAVITY, vy, true) * dt
		y += vy * dt
	var at := a.lerp(b, share)
	return Vector3(at.x, a.y + y + 0.9, at.z)


func _gem(at: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = at
	course.add_child(root)
	var s := SphereMesh.new()
	s.radius = 0.2
	s.height = 0.62
	s.radial_segments = 4
	s.rings = 1
	var m := MeshInstance3D.new()
	m.mesh = s
	m.material_override = EnvMaterials.flat(Color(0.7, 0.93, 1.0), Color(0.3, 0.9, 1.0), 1.8, 0.3)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(m)
	return root


## The pad's body in the region's own materials (the chevrons, ring and arc marks are the jump kit's).
func _dress_pad(p: JumpPlatform) -> void:
	var look := dress()
	var half := p.size.x * 0.5
	if region_key() == "gloamfen":
		p._part(JumpPlatform.pad_mesh(Vector2(p.size.x, p.size.z), false, int(p.position.x * 7.0 + p.position.z)),
			JumpPlatform.pad_material())
	else:
		var disc := CylinderMesh.new()
		disc.top_radius = half * 1.08
		disc.bottom_radius = half * 1.18
		disc.height = 0.16
		disc.radial_segments = 16
		p._part(disc, EnvMaterials.flat(look.stone)).position.y = -0.08
	var rim := TorusMesh.new()
	rim.inner_radius = half * 0.98
	rim.outer_radius = half * 1.14
	rim.rings = 28
	rim.ring_segments = 6
	var r := p._part(rim, EnvMaterials.flat(look.rim))
	r.scale.y = 0.45
	if p.kind == JumpPlatform.Kind.STATIC:   # the landing: a blue ring says it is safe to come down on
		var mark := TorusMesh.new()
		mark.inner_radius = half * 0.45
		mark.outer_radius = half * 0.55
		var m := p._part(mark, EnvMaterials.flat(BLUE, BLUE, 0.7))
		m.position.y = 0.01
		m.scale.y = 0.2
	else:   # four stubs of the old stonework at the corners, the launch's frame
		for c in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var stub := BoxMesh.new()
			stub.size = Vector3(0.22, 0.55, 0.22)
			p._part(stub, EnvMaterials.flat(look.post)).position = Vector3(c.x * half, 0.2, c.y * half)


func tick(delta: float, bodies: Array) -> void:
	for i in _gems.size():
		if not got[i]:
			_gems[i].rotation.y += delta * 2.5
	for body in bodies:
		var at := Wayside.where(body)
		var pads: Array = layout.pads
		if not started and at.y < TOP + 0.6:
			for i in pads.size() - 1:
				if Wayside.flat(at, pads[i]) < 1.3:
					start()
		var middle := at + Vector3(0, 0.9, 0)
		for i in shards.size():
			if not got[i] and middle.distance_to(shards[i]) <= Tuning.WAYSIDE_SHARD_CATCH:
				_catch(i, at)
		if started and not done and at.y < TOP + 0.5 and Wayside.flat(at, pads[-1]) < 1.8:
			finish(at)
			if not got.has(false):
				pay(Tuning.WAYSIDE_ALL_BONUS, at + Vector3(0, 0.6, 0))
				EventStage.payoff(self, pads[-1], GOLD, 0)


func _catch(i: int, at: Vector3) -> void:
	started = true
	got[i] = true
	_gems[i].visible = false
	pay(Tuning.WAYSIDE_SHARD_PAY, at + Vector3(0, 0.6, 0))
	chime(shards[i], got.count(true))
