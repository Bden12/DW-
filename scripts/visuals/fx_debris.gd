class_name FxDebris
extends Node3D
## Step 565: what a combo throws about. Loose chunks fly, bounce, skid and melt (one MultiMesh, one draw); ground
## spikes rise, stand and melt (a second); a broken body's parts fly whole, as their own nodes. Whoever made it
## calls step() each frame; step() returns false once everything is gone.

const GRAVITY := 17.0
const BOUNCE := 0.36        # share of the falling speed kept by a bounce
const SKID := 4.5           # how fast a sliding piece loses its speed
const MAX_CHUNKS := 72
const MAX_SPIKES := 96


class Bit:
	var pos := Vector3.ZERO
	var vel := Vector3.ZERO
	var basis := Basis.IDENTITY
	var size := Vector3.ONE
	var axis := Vector3.UP
	var spin := 0.0
	var floor_y := 0.0
	var half := 0.1             # its centre rests this high above the floor
	var born := 0.0
	var melt_at := 1.0          # seconds after born
	var melt_for := 0.5
	var age := 0.0
	var node: Node3D = null     # a body part; null = a chunk or a spike
	var moves := true           # false = a spike
	var gravity := GRAVITY      # step 569: embers rise, grit flies straight
	var bounce := BOUNCE
	var drag := 0.0             # air drag, per second
	var wander := 0.0           # sideways drift, m/s
	var streak := 0.0           # > 0: a spark, drawn long along its flight
	var flat := false           # a plate: it comes to lie flat


var chunks: Array[Bit] = []
var spikes: Array[Bit] = []
var parts: Array[Bit] = []
var clock := 0.0
var _chunk_mm: MultiMesh
var _spike_mm: MultiMesh


func setup(chunk_mesh: Mesh, chunk_mat: Material, spike_mesh: Mesh, spike_mat: Material) -> void:
	_chunk_mm = _multi(chunk_mesh, chunk_mat, MAX_CHUNKS)
	_spike_mm = _multi(spike_mesh, spike_mat, MAX_SPIKES)


func _multi(mesh: Mesh, mat: Material, count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-20, -8, -20), Vector3(40, 20, 40))
	add_child(mi)
	return mm


## A loose chunk, in this node's space. It bounces on `floor_y` and is gone by born + melt_at + melt_for.
## Returns it for the caller to tune, or null if there is no room left.
func chunk(pos: Vector3, vel: Vector3, size: Vector3, color: Color, floor_y: float, melt_at: float,
		melt_for: float) -> Bit:
	if chunks.size() >= MAX_CHUNKS:
		return null
	var b := Bit.new()
	b.pos = pos
	b.vel = vel
	b.size = size
	b.basis = Basis(Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized(), randf() * TAU)
	b.axis = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized()
	b.spin = randf_range(6.0, 16.0)
	b.floor_y = floor_y
	b.half = minf(size.x, minf(size.y, size.z)) * 0.6
	b.born = clock
	b.melt_at = melt_at
	b.melt_for = melt_for
	chunks.append(b)
	_chunk_mm.set_instance_color(chunks.size() - 1, FxKit.tinted(color))
	_chunk_mm.visible_instance_count = chunks.size()
	_place(_chunk_mm, chunks.size() - 1, b, 1.0)
	return b


## A spike standing at `pos` pointing along `up`, rising `delay` from now.
func spike(pos: Vector3, up: Vector3, size: Vector3, color: Color, delay: float, melt_at: float, melt_for: float) -> void:
	if spikes.size() >= MAX_SPIKES:
		return
	var b := Bit.new()
	b.moves = false
	b.pos = pos
	b.size = size
	var axis := Vector3.UP.cross(up)
	b.basis = Basis(axis.normalized(), Vector3.UP.angle_to(up)) if axis.length() > 0.001 else Basis.IDENTITY
	b.basis = b.basis * Basis(Vector3.UP, randf() * TAU)
	b.born = clock + delay
	b.melt_at = melt_at
	b.melt_for = melt_for
	spikes.append(b)
	_spike_mm.set_instance_color(spikes.size() - 1, FxKit.tinted(color))
	_spike_mm.visible_instance_count = spikes.size()
	_place(_spike_mm, spikes.size() - 1, b, 0.0)


## A body part: `node` (already a child of this node) flies and bounces like a chunk, then shrinks away.
func part(node: Node3D, vel: Vector3, half: float, floor_y: float, melt_at: float, melt_for: float) -> Bit:
	var b := Bit.new()
	b.node = node
	b.pos = node.position
	b.vel = vel
	b.basis = node.basis
	b.axis = Vector3(randf() - 0.5, randf() * 0.3, randf() - 0.5).normalized()
	b.spin = randf_range(3.0, 8.0)
	b.floor_y = floor_y
	b.half = half
	b.born = clock
	b.melt_at = melt_at
	b.melt_for = melt_for
	parts.append(b)
	return b


func step(delta: float) -> bool:
	clock += delta
	var alive := false
	for i in chunks.size():
		var b := chunks[i]
		var k := _advance(b, delta)
		_place(_chunk_mm, i, b, k)
		alive = alive or k > 0.0
	for i in spikes.size():
		var b := spikes[i]
		var age := clock - b.born
		var k := 0.0
		if age >= 0.0:
			var grow := minf(age / 0.06, 1.0)
			k = (1.0 - pow(1.0 - grow, 3.0)) * _left(b, age)
		_place(_spike_mm, i, b, k)
		alive = alive or age < b.melt_at + b.melt_for
	for b in parts:
		if not is_instance_valid(b.node):
			continue
		var k := _advance(b, delta)
		if k <= 0.0:
			b.node.queue_free()
			continue
		alive = true
		b.node.position = b.pos
		b.node.basis = b.basis * Basis.from_scale(Vector3.ONE * k)
	return alive


## 1 while whole, falling to 0 as it melts.
func _left(b: Bit, age: float) -> float:
	var f := clampf((age - b.melt_at) / maxf(b.melt_for, 0.001), 0.0, 1.0)
	return 1.0 - f * f


func _advance(b: Bit, delta: float) -> float:
	b.age = clock - b.born
	var left := _left(b, b.age)
	var rest := b.floor_y + b.half * lerpf(0.3, 1.0, left)
	b.vel.y -= b.gravity * delta
	if b.drag > 0.0:
		b.vel *= exp(-b.drag * delta)
	if b.wander > 0.0:
		b.pos += Vector3(sin(clock * 5.3 + b.size.x * 911.0), 0.0, cos(clock * 4.1 + b.size.x * 577.0)) * b.wander * delta
	b.pos += b.vel * delta
	if b.pos.y <= rest and b.gravity > 0.0:
		b.pos.y = rest
		if b.vel.y < -1.8:          # a real bounce
			b.vel.y *= -b.bounce
			b.vel.x *= 0.72
			b.vel.z *= 0.72
			b.spin *= 0.6
		else:                       # skidding to a stop
			b.vel.y = 0.0
			var drag := exp(-SKID * delta)
			b.vel.x *= drag
			b.vel.z *= drag
			b.spin *= exp(-9.0 * delta)
		if b.flat:
			var up := b.basis.y.normalized()
			var lie := Vector3.UP if up.y >= 0.0 else Vector3.DOWN
			if up.dot(lie) < 0.9999:
				b.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(up, lie), 1.0 - exp(-14.0 * delta))) * b.basis
	if b.spin > 0.01:
		b.basis = Basis(b.axis, b.spin * delta) * b.basis
	return left


## A melting chunk slumps: it flattens faster than it narrows.
func _place(mm: MultiMesh, i: int, b: Bit, k: float) -> void:
	var s := b.size * k
	if b.moves:
		s = Vector3(b.size.x * lerpf(0.5, 1.0, k), b.size.y * k, b.size.z * lerpf(0.5, 1.0, k)) * (1.0 if k > 0.0 else 0.0)
	if b.streak > 0.0:
		var speed := b.vel.length()
		if speed > 0.6 and absf(b.vel.y) < speed * 0.99:
			s.z *= 1.0 + b.streak * speed
			mm.set_instance_transform(i, Transform3D(Basis.looking_at(b.vel / speed) * Basis.from_scale(s.max(Vector3.ONE * 0.0001)), b.pos))
			return
	mm.set_instance_transform(i, Transform3D(b.basis * Basis.from_scale(s.max(Vector3.ONE * 0.0001)), b.pos))
