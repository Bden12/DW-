class_name WaysideGust
extends Wayside
## The gust lane (step 564): a wind you can see, bending across a meadow along a line of lights. Walk with
## it and it carries you faster (PlayerController.apply_terrain); against it or across it nothing happens.
## Each light you pass through pays a little and turns gold.

const LEG := 6.0
const CATCH := 1.6
const WIND_SPEED := 11.0
const STREAKS := 44

var path: Array = []
var lights: Array = []
var lit: Array[bool] = []
var _orbs: Array[MeshInstance3D] = []
var _streaks: MultiMesh
var _wind_t := 0.0


func fit(s: Survey, at: Vector3, heading: Vector3, rng: RandomNumberGenerator) -> Dictionary:
	var want := rng.randi_range(5, 6)
	for legs in [want, 4, 3]:
		var knots: Array = [Vector3(at.x, 0.0, at.z)]
		var dir := heading
		var sway := 1.0 if rng.randf() < 0.5 else -1.0
		for i in legs:   # cheap: the bends one by one, then the whole curve
			if i % 2 == 1:
				sway = -sway
			dir = dir.rotated(Vector3.UP, deg_to_rad(rng.randf_range(10.0, 26.0) * sway))
			if not _room(s, [knots[i] + dir * LEG]):
				break
			knots.append(knots[i] + dir * LEG)
		if knots.size() <= legs:
			continue
		var line := smooth_line(knots)
		if _room(s, line):
			var along: Array = []
			var run := 0.0
			var next := 3.0
			for i in range(1, line.size()):
				run += (line[i] as Vector3).distance_to(line[i - 1])
				if run >= next:
					along.append(line[i])
					next += Tuning.WAYSIDE_LIGHT_EVERY
			return {"path": line, "points": along, "keep": along}
	return {}


func _room(s: Survey, line: Array) -> bool:
	for p in line:
		if not s.ok(p, Tuning.WAYSIDE_GUST_HALF, Tuning.WAYSIDE_OFF_ROUTE):
			return false
	return true


## A curve through `knots`, a point about every metre.
static func smooth_line(knots: Array) -> Array:
	var out: Array = [knots[0]]
	for i in knots.size() - 1:
		var a: Vector3 = knots[i]
		var b: Vector3 = knots[i + 1]
		var pre: Vector3 = knots[maxi(i - 1, 0)]
		var post: Vector3 = knots[mini(i + 2, knots.size() - 1)]
		var n := int(ceil(a.distance_to(b)))
		for k in range(1, n + 1):
			out.append(a.cubic_interpolate(b, pre, post, float(k) / n))
	return out


func set_up(f: FieldArea) -> void:
	super(f)
	path = layout.path
	lights = layout.points
	for i in lights.size():
		lit.append(false)
		_orbs.append(_light(lights[i]))
	_arrows()
	_wind()
	beacon(path[0], self)


## One light of the line: the region's own holder, thin enough to run through, and a blue orb over it.
func _light(at: Vector3) -> MeshInstance3D:
	var look := dress()
	var root := Node3D.new()
	root.position = at
	add_child(root)
	match region_key():
		"gloamfen":
			if FieldKit.has(&"glowcap"):
				for slot in [["grass", EnvMaterials.foliage(Color.WHITE, 0.08, 0.5)], ["cap", FieldKit.material("cap", field.theme)]]:
					var part := MeshInstance3D.new()
					part.mesh = FieldKit.part(&"glowcap", slot[0])
					part.material_override = slot[1]
					part.scale = Vector3.ONE * 0.8
					root.add_child(part)
		"skyreach":
			if SkyKit.has(&"vein_crystal"):
				var crystal := MeshInstance3D.new()
				crystal.mesh = SkyKit.mesh(&"vein_crystal")
				crystal.scale = Vector3.ONE * 0.22   # small enough to run through (field_audit counts taller ones as solid)
				root.add_child(crystal)
		_:
			var post := CylinderMesh.new()
			post.top_radius = 0.06
			post.bottom_radius = 0.11
			post.height = 0.85
			post.radial_segments = 6
			var m := MeshInstance3D.new()
			m.mesh = post
			m.material_override = EnvMaterials.flat(look.post)
			m.position.y = 0.42
			m.rotation.z = 0.08 if region_key() == "saltmere" else 0.0
			root.add_child(m)
	var s := SphereMesh.new()
	s.radius = 0.22
	s.height = 0.44
	s.radial_segments = 8
	s.rings = 4
	var orb := MeshInstance3D.new()
	orb.mesh = s
	orb.material_override = EnvMaterials.flat(Color(0.75, 0.93, 1.0), BLUE, 2.0, 0.3)
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	orb.position.y = 1.15
	root.add_child(orb)
	return orb


## Chevrons on the ground pointing downwind: the way reads by shape as well as colour.
func _arrows() -> void:
	var bar := BoxMesh.new()
	bar.size = Vector3(0.16, 0.02, 0.9)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.8, 0.94, 1.0, 0.55)
	var at: Array[Transform3D] = []   # one draw for the whole lane
	for i in range(2, path.size() - 2, 3):
		var dir := _heading(i)
		var yaw := atan2(dir.x, dir.z)
		for side in [-1.0, 1.0]:
			var across := Vector3(dir.z, 0, -dir.x)
			at.append(Transform3D(Basis(Vector3.UP, yaw - side * 0.75), path[i] + across * side * 0.29 - dir * 0.15 + Vector3(0, 0.07, 0)))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = bar
	many.instance_count = at.size()
	for i in at.size():
		many.set_instance_transform(i, at[i])
	var m := MultiMeshInstance3D.new()
	m.multimesh = many
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## The wind: thin pale streaks running down the lane.
func _wind() -> void:
	var streak := BoxMesh.new()
	streak.size = Vector3(0.05, 0.035, 1.5)
	_streaks = MultiMesh.new()
	_streaks.transform_format = MultiMesh.TRANSFORM_3D
	_streaks.mesh = streak
	_streaks.instance_count = STREAKS
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = _streaks
	inst.material_override = RewardFx._additive(Color(0.75, 0.92, 1.0, 0.45))
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)
	_blow(0.0)


func _heading(i: int) -> Vector3:
	var d: Vector3 = path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]
	return d.normalized()


func _blow(t: float) -> void:
	var n := path.size() - 1
	for k in STREAKS:
		var along := fposmod(t * WIND_SPEED + k * 7.31, float(n))
		var i := int(along)
		var at: Vector3 = (path[i] as Vector3).lerp(path[mini(i + 1, n)], along - i)
		var dir := _heading(i)
		var across := Vector3(dir.z, 0, -dir.x)
		var off := sin(k * 12.9898) * Tuning.WAYSIDE_GUST_HALF * 0.85
		var high := 0.35 + fposmod(k * 0.618, 1.0) * 1.3
		# A streak grows in at the lane's mouth and dies at its end.
		var size := clampf(minf(along, n - along) / 3.0, 0.05, 1.0)
		var turned := Basis(Vector3.UP, atan2(dir.x, dir.z)) * Basis.from_scale(Vector3(1.0, 1.0, size))
		_streaks.set_instance_transform(k, Transform3D(turned, at + across * off + Vector3(0, high, 0)))


func _process(delta: float) -> void:
	if _streaks:
		_wind_t += delta
		_blow(_wind_t)


## The nearest point of the lane to `at` (its index).
func nearest(at: Vector3) -> int:
	var best := 0
	var best_d := INF
	for i in path.size():
		var d := Wayside.flat(at, path[i])
		if d < best_d:
			best_d = d
			best = i
	return best


func tick(_delta: float, bodies: Array) -> void:
	for body in bodies:
		var p := body as PlayerController
		if p == null:
			continue
		var at := Wayside.where(p)
		var i := nearest(at)
		if Wayside.flat(at, path[i]) > Tuning.WAYSIDE_GUST_HALF or at.y > 2.5:
			continue
		if Vector3(p.velocity.x, 0.0, p.velocity.z).dot(_heading(i)) > 0.5:
			if not started:
				start()
				if is_inside_tree():
					Sfx.play("whoosh", at + Vector3(0, 0.8, 0), -6.0, 0.7)
			p.apply_terrain(Tuning.WAYSIDE_GUST_MULT)
		for k in lights.size():
			if not lit[k] and Wayside.flat(at, lights[k]) <= CATCH:
				_light_up(k, at)


func _light_up(k: int, at: Vector3) -> void:
	started = true
	lit[k] = true
	_orbs[k].material_override = EnvMaterials.flat(Color(1.0, 0.92, 0.65), GOLD, 2.0, 0.3)
	pay(Tuning.WAYSIDE_LIGHT_PAY, at + Vector3(0, 0.6, 0))
	chime(lights[k] + Vector3(0, 1.15, 0), lit.count(true))
	if not done and not lit.has(false):
		finish(at)
		pay(Tuning.WAYSIDE_ALL_BONUS, at + Vector3(0, 0.6, 0))
		EventStage.payoff(self, lights[k], GOLD, 0)
