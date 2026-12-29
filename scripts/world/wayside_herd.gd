class_name WaysideHerd
extends Wayside
## The stampede (step 568): a herd of harmless long-eared critters grazes in the open, one of them gold. Come near and they bolt
## across the field; run among them (each one you brush leaps and drops a shard) and touch the golden one before the herd dives into
## its burrows at the far end. It darts ahead, stumbles, looks round and darts again: you catch it on a stumble.
## The herd is one MultiMesh, its dust another; nothing collides and nothing is hurt.

const LEG := 6.0
const START := 5.0            # m of the path the herd grazes over
const HALF := 2.1             # half the herd's width
const SIZE := 1.15
const DUST := 26
const FAR := 55.0             # nobody this near: the herd stands still

var path: Array = []
## Per critter (0 is the golden one): m along the path, m across, phase, state ("graze", "run", "gone") and s since it was touched (-1 not).
var along: PackedFloat32Array = []
var across: PackedFloat32Array = []
var phase: PackedFloat32Array = []
var pace: PackedFloat32Array = []
var gone: Array[bool] = []
var touched: PackedFloat32Array = []
var running := false
## The herd is away, golden one or not.
var over := false
var caught := false
var _t := 0.0
var _run_t := 0.0
var _joy := -1.0
var _step := 0.0
var _dt := 0.0
var _herd: MultiMesh
var _dust: MultiMesh
var _puffs: Array = []        # [{at, age, size}]
var _next_puff := 0
var _halo: Node3D

static var _mesh_cache: ArrayMesh


func turns() -> Array:
	return [0.0, 28.0, -28.0, 60.0, -60.0, 95.0, -95.0]   # with you or across you, never back the way you came


func fit(s: Survey, at: Vector3, heading: Vector3, rng: RandomNumberGenerator) -> Dictionary:
	var want := rng.randi_range(6, 7)
	var knots: Array = [Vector3(at.x, 0.0, at.z)]
	var dir := heading
	var sway := 1.0 if rng.randf() < 0.5 else -1.0
	while knots.size() <= want:
		if knots.size() % 2 == 0:
			sway = -sway
		dir = dir.rotated(Vector3.UP, deg_to_rad(rng.randf_range(4.0, 20.0) * sway))
		var next: Vector3 = knots[-1] + dir * LEG
		# They may cross the route (they harm nobody), but they graze and wait off it.
		if not s.ok(next, HALF, Tuning.WAYSIDE_OFF_ROUTE if knots.size() < 2 else 0.0):
			break
		knots.append(next)
	if knots.size() < 6:   # under 30 m there is no chase
		return {}
	var line := WaysideGust.smooth_line(knots)
	for p in line:
		if not s.ok(p, HALF * 0.8):
			return {}
	var pts: Array = []
	for i in range(2, line.size(), 6):
		pts.append(line[i])
	return {"path": line, "points": pts, "keep": line.slice(1, 6, 2)}


func set_up(f: FieldArea) -> void:
	super(f)
	path = layout.path
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(path[0])
	for i in Tuning.WAYSIDE_HERD:
		along.append(START * 0.45 if i == 0 else rng.randf_range(0.0, START))
		across.append(0.0 if i == 0 else HALF * (fposmod(i * 0.618, 1.0) * 2.0 - 1.0))
		phase.append(rng.randf())
		pace.append(Tuning.WAYSIDE_HERD_PACE * rng.randf_range(0.88, 1.12))
		gone.append(false)
		touched.append(-1.0)
	_build(rng)
	_beam = beacon(path[2], self)
	_draw()


# --- The chase ---------------------------------------------------------------------------------------

func tick(delta: float, bodies: Array) -> void:
	_dt = delta
	if over:
		_age_dust(delta)
		return
	var near := INF
	var wake := false
	for b in bodies:
		var at := Wayside.where(b)
		near = minf(near, Wayside.flat(at, path[2]))
		wake = wake or Wayside.flat(at, path[2]) < Tuning.WAYSIDE_HERD_WAKE
	if not running:
		if near > FAR:
			return
		_t += delta
		if wake:
			_bolt()
	else:
		_t += delta
		_run_t += delta
		_run(delta)
		if _joy >= 0.0:
			_joy += delta
		for b in bodies:
			var at := Wayside.where(b)
			if at.y < 2.4:
				_touch(at)
	_age_dust(delta)
	_draw()


func _bolt() -> void:
	running = true
	start()
	hide_beam()
	if is_inside_tree():
		Sfx.play("keeper_chirp", path[2] + Vector3(0, 0.6, 0), -2.0, 1.5)
		EventStage.dust(self, path[2], 2.4)


func _run(delta: float) -> void:
	var end := path.size() - 1.0
	var left := 0
	for i in along.size():
		if gone[i]:
			continue
		var v := pace[i] * clampf((_run_t - phase[i] * 0.25) / 0.35, 0.0, 1.0)   # a beat to look up, one after another
		if i == 0:
			v = 0.0 if caught else gold_pace(_run_t)
			across[0] = sin(_run_t * 1.9) * HALF * 0.75
		along[i] += v * delta
		if along[i] >= end:
			gone[i] = true
			_puff(spot(i), 1.3)
			if is_inside_tree() and i % 4 == 0:
				Sfx.play("burrow_burst", spot(i), -14.0, 1.5)
			continue
		left += 1
	_step += delta
	if _step >= 0.16:
		_step = 0.0
		var i := _next_puff % along.size()
		for k in along.size():
			if not gone[(i + k) % along.size()]:
				_puff(spot((i + k) % along.size()), 0.8)
				if is_inside_tree() and _next_puff % 2 == 0:
					Sfx.play("step_grass", spot((i + k) % along.size()), -8.0, 1.25)
				break
	if left == 0 or (caught and _joy > 1.6):
		_away()


## The golden one's pace: a dash, then a stumble, and so on.
static func gold_pace(t: float) -> float:
	var beat := fposmod(t / Tuning.WAYSIDE_GOLD_BEAT, 2.0)
	return Tuning.WAYSIDE_GOLD_PACE.x if beat < 1.0 else Tuning.WAYSIDE_GOLD_PACE.y


func _touch(at: Vector3) -> void:
	for i in along.size():
		if gone[i] or touched[i] >= 0.0:
			continue
		if Wayside.flat(at, spot(i)) > (Tuning.WAYSIDE_GOLD_TOUCH if i == 0 else Tuning.WAYSIDE_HERD_TOUCH):
			continue
		touched[i] = 0.0
		if i > 0:
			pay(Tuning.WAYSIDE_HERD_PAY, at + Vector3(0, 0.6, 0))
			if is_inside_tree():
				Sfx.play("keeper_chirp", spot(i), -9.0, 1.5 + 0.3 * phase[i])
			continue
		caught = true
		_joy = 0.0
		finish(at)
		pay(Tuning.WAYSIDE_GOLD_PAY, at + Vector3(0, 0.6, 0))
		chime(spot(0) + Vector3(0, 0.8, 0), 6)
		EventStage.payoff(self, spot(0), GOLD, 1)


func _away() -> void:
	over = true
	for i in gone.size():
		if not gone[i]:
			_puff(spot(i), 1.2)
			gone[i] = true
	if _halo:
		_halo.visible = false
	_draw()


## Where critter `i` is on the ground.
func spot(i: int) -> Vector3:
	var n := path.size() - 1
	var a := clampf(along[i], 0.0, float(n))
	var k := mini(int(a), n - 1)
	var dir := heading_at(k)
	return (path[k] as Vector3).lerp(path[k + 1], a - k) + Vector3(dir.z, 0, -dir.x) * across[i]


func heading_at(k: int) -> Vector3:
	var d: Vector3 = path[mini(k + 1, path.size() - 1)] - path[maxi(k - 1, 0)]
	return d.normalized()


# --- Looks -------------------------------------------------------------------------------------------

const COATS := {
	"saltmere": Color(0.62, 0.47, 0.31), "gloamfen": Color(0.42, 0.44, 0.3),
	"aetherworks": Color(0.68, 0.72, 0.72), "skyreach": Color(0.74, 0.76, 0.88),
}


func _build(rng: RandomNumberGenerator) -> void:
	_herd = MultiMesh.new()
	_herd.transform_format = MultiMesh.TRANSFORM_3D
	_herd.use_colors = true
	_herd.mesh = critter()
	_herd.instance_count = along.size()
	var coat: Color = COATS[region_key()]
	for i in along.size():
		_herd.set_instance_color(i, (Color(1.0, 0.76, 0.2) if i == 0 else coat.lightened(rng.randf_range(0.0, 0.25)).darkened(rng.randf_range(0.0, 0.25))))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.9
	var inst := MultiMeshInstance3D.new()
	inst.name = "Herd"
	inst.multimesh = _herd
	inst.material_override = mat
	inst.add_to_group("critters")   # creatures, not props: field_audit doesn't ask them for a collider
	inst.visibility_range_end = FAR + 15.0
	add_child(inst)
	_dust = MultiMesh.new()
	_dust.transform_format = MultiMesh.TRANSFORM_3D
	_dust.use_colors = true
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE * 1.5
	_dust.mesh = puff
	_dust.instance_count = DUST
	var haze := StandardMaterial3D.new()
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.vertex_color_use_as_albedo = true
	haze.albedo_texture = GroundFx.soft_texture()
	haze.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	haze.billboard_keep_scale = true
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var puffs := MultiMeshInstance3D.new()
	puffs.multimesh = _dust
	puffs.material_override = haze
	puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puffs.add_to_group("critters")
	add_child(puffs)
	for i in DUST:
		_puffs.append({"at": Vector3.ZERO, "age": 1.0, "size": 0.0})
		_dust.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), path[0]))
	# The golden one is told by more than its colour: a light of its own over it.
	_halo = Node3D.new()
	add_child(_halo)
	beacon(Vector3(0, 0.6, 0), _halo, GOLD, 4.0)
	EventStage.light(_halo, GOLD, 1.4, 4.5, 0.9)


func _puff(at: Vector3, size: float) -> void:
	_puffs[_next_puff % DUST] = {"at": at, "age": 0.0, "size": size}
	_next_puff += 1


func _age_dust(delta: float) -> void:
	for i in DUST:
		var p: Dictionary = _puffs[i]
		if p.age >= 1.0:
			continue
		p.age = minf(p.age + delta * 1.3, 1.0)
		var k: float = p.age
		var s: float = p.size * (0.4 + k) if k < 1.0 else 0.001
		_dust.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * s), p.at + Vector3(0, 0.15 + k * 0.5, 0)))
		_dust.set_instance_color(i, Color(0.8, 0.73, 0.6, 0.6 * (1.0 - k)))


func _draw() -> void:
	for i in along.size():
		if touched[i] >= 0.0:
			touched[i] += _dt
		_herd.set_instance_transform(i, _pose(i))
	if _halo.visible:
		_halo.position = spot(0) + Vector3(0, _pose(0).origin.y, 0)


## One critter's place, turn and stretch: small hops as it grazes, long bounds as it runs, a leap when it is touched.
func _pose(i: int) -> Transform3D:
	var at := spot(i)
	if gone[i]:
		return Transform3D(Basis.from_scale(Vector3.ONE * 0.001), at - Vector3(0, 1.0, 0))
	var dir := heading_at(clampi(int(along[i]), 0, path.size() - 1))
	var yaw := atan2(dir.x, dir.z)
	var up := 0.0
	var pitch := 0.0
	var stretch := 1.0
	if not running:
		# Grazing: each faces its own way, hops now and then and dips its head.
		var beat := fposmod(_t * 0.45 + phase[i] * 3.0, 3.0)
		yaw += sin(i * 2.4) * 2.6
		if beat < 0.35:
			up = sin(beat / 0.35 * PI) * 0.22
		elif beat > 1.4:
			pitch = 0.22 * sin((beat - 1.4) / 1.6 * PI)
	else:
		var slow := i == 0 and gold_pace(_run_t) < Tuning.WAYSIDE_HERD_PACE and not caught
		var bound := fposmod(_t * (1.6 if slow else 2.7) + phase[i], 1.0)
		up = sin(bound * PI) * (0.18 if slow else 0.5)
		pitch = -cos(bound * PI) * (0.1 if slow else 0.4)
		stretch = 1.0 + sin(bound * PI) * (0.0 if slow else 0.22)
		if slow:
			yaw += sin(_t * 9.0) * 0.5   # it looks round for you
		if _joy >= 0.0:   # the golden one is caught: the whole herd leaps
			up += absf(sin((_joy + phase[i] * 0.2) * 5.0)) * 0.7
	if touched[i] >= 0.0 and touched[i] < 0.6:
		var k := touched[i] / 0.6
		up += sin(k * PI) * (2.0 if i == 0 else 1.1)
		yaw += k * TAU
	var size := SIZE * (1.25 if i == 0 else 0.88 + 0.24 * phase[i])
	var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis.from_scale(Vector3(size, size / sqrt(stretch), size * stretch))
	return Transform3D(basis, at + Vector3(0, up, 0))


## The critter: a round-backed, long-eared hopper about 0.75 m long, facing +Z. White coat (the instance colour tints it), dark
## ear tips and eyes, pale tail and belly.
static func critter() -> ArrayMesh:
	if _mesh_cache:
		return _mesh_cache
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var coat := Color(1, 1, 1)
	var dark := Color(0.28, 0.24, 0.24)
	_blob(st, Vector3(0, 0.27, -0.06), Vector3(0.2, 0.21, 0.3), coat)
	_blob(st, Vector3(0, 0.25, -0.2), Vector3(0.22, 0.22, 0.2), coat.darkened(0.06))
	_blob(st, Vector3(0, 0.43, 0.24), Vector3(0.135, 0.13, 0.17), coat)
	_blob(st, Vector3(0, 0.38, 0.38), Vector3(0.06, 0.05, 0.05), Color(1.0, 0.95, 0.9))
	_blob(st, Vector3(0, 0.33, -0.41), Vector3(0.09, 0.09, 0.08), Color(1.25, 1.25, 1.2))
	for x in [-1.0, 1.0]:
		_blob(st, Vector3(0.075 * x, 0.67, 0.12), Vector3(0.045, 0.19, 0.03), coat, -0.4, -0.2 * x)
		_blob(st, Vector3(0.11 * x, 0.82, 0.05), Vector3(0.035, 0.07, 0.028), dark, -0.4, -0.2 * x)
		_blob(st, Vector3(0.115 * x, 0.46, 0.3), Vector3(0.03, 0.035, 0.03), dark)
		_blob(st, Vector3(0.16 * x, 0.07, -0.16), Vector3(0.07, 0.07, 0.17), coat.darkened(0.15))
		_blob(st, Vector3(0.1 * x, 0.08, 0.2), Vector3(0.045, 0.09, 0.07), coat.darkened(0.15))
	_mesh_cache = st.commit()
	return _mesh_cache


static func _blob(st: SurfaceTool, at: Vector3, r: Vector3, color: Color, pitch := 0.0, roll := 0.0) -> void:
	const SIDES := 7
	const RINGS := 4
	var turn := Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll)
	var point := func(ring: int, side: int) -> Vector3:
		var v := PI * ring / RINGS
		var u := TAU * side / SIDES
		return Vector3(sin(v) * cos(u), cos(v), sin(v) * sin(u))
	for ring in RINGS:
		for side in SIDES:
			for k in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var n: Vector3 = point.call(ring + k[0], side + k[1])
				st.set_color(color)
				st.set_normal((turn * (n / r)).normalized())
				st.add_vertex(at + turn * (n * r))
