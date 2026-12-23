class_name CampDressing
extends RefCounted
## What makes the Frontier Camp a place (step 309; art README 6, Camp): planted beds with the field's
## own trees, the frontier outside the walls, pennants and cables over the streets, banners on the
## walls, motes over the spring. Everything repeated is one MultiMesh per mesh and material, moved by
## shaders, so it costs a handful of draw calls and no script time. Nothing here collides except what
## the camp adds itself.

const CLOTH := "res://scripts/visuals/shaders/camp_cloth.gdshader"
## The land round the camp: Saltmere's meadow (the first region), so the outpost stands in the wild.
const LAND := {
	"grass": Color(0.27, 0.4, 0.17), "dry": Color(0.5, 0.49, 0.27), "earth": Color(0.45, 0.37, 0.26), "sand": Color(0.62, 0.57, 0.43),
	"rock": Color(0.48, 0.46, 0.42), "strata": Color(0.38, 0.36, 0.34), "cliff_grass": Color(0.28, 0.4, 0.18),
	"bark": Color(0.3, 0.23, 0.16), "ruin": Color(0.4, 0.41, 0.43), "vein": Color(0.3, 0.65, 1.0),
}
const LEAVES := [Color(0.22, 0.38, 0.18), Color(0.28, 0.42, 0.2), Color(0.32, 0.4, 0.17), Color(0.2, 0.33, 0.2)]
const TUFT := Color(0.38, 0.52, 0.24)
## Flowers stay off red (red means danger).
const FLOWERS := [Color(0.95, 0.95, 0.88), Color(0.95, 0.85, 0.35), Color(0.65, 0.75, 1.0), Color(0.85, 0.7, 0.95)]
## Cloth: muted, never red. The Market's are warm, the Services' cool.
const WARM := [Color(0.8, 0.58, 0.26), Color(0.84, 0.8, 0.68), Color(0.3, 0.52, 0.5), Color(0.62, 0.45, 0.3)]
const COOL := [Color(0.24, 0.42, 0.62), Color(0.78, 0.83, 0.86), Color(0.42, 0.4, 0.64), Color(0.25, 0.54, 0.6)]

var root: Node3D
var rng := RandomNumberGenerator.new()
var _mm := {}   # key -> {mesh, mat, shadow, xf, col, cd}


func _init(p_root: Node3D, seed_value: int = 5) -> void:
	root = p_root
	rng.seed = seed_value


## One instance of a piece; `col` is an sRGB tint, `cd` the shader's custom data.
func add(key: String, mesh: Mesh, mat: Material, xf: Transform3D, col := Color.WHITE, shadow := true, cd := Color(0, 0, 0, 0)) -> void:
	if mesh == null:
		return
	if not _mm.has(key):
		_mm[key] = {"mesh": mesh, "mat": mat, "shadow": shadow, "xf": [], "col": [], "cd": []}
	_mm[key].xf.append(xf)
	_mm[key].col.append(col)
	_mm[key].cd.append(cd)


## Makes the MultiMeshes. Call once, after everything is added.
func flush() -> void:
	for k in _mm:
		var e: Dictionary = _mm[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = e.mesh
		mm.instance_count = e.xf.size()
		for i in e.xf.size():
			mm.set_instance_transform(i, e.xf[i])
			mm.set_instance_color(i, (e.col[i] as Color).srgb_to_linear())
			mm.set_instance_custom_data(i, e.cd[i])
		var inst := MultiMeshInstance3D.new()
		inst.name = "Dress_" + String(k)
		inst.multimesh = mm
		inst.material_override = e.mat
		if not e.shadow:
			inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(inst)
	_mm.clear()


# --- Planting ------------------------------------------------------------------------------------

## One of the field's trees. `zone` keeps near and far ones in separate batches, so the far ones cull.
func tree(at: Vector3, s: float, zone: String = "in") -> void:
	var id: StringName = FieldKit.TREES[rng.randi() % FieldKit.TREES.size()]
	var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.95, 1.1), s)), at)
	add("bark_%s_%s" % [id, zone], FieldKit.part(id, "bark"), EnvMaterials.bark(LAND.bark), xf)
	add("leaf_%s_%s" % [id, zone], FieldKit.part(id, "leaf"), EnvMaterials.foliage(Color.WHITE, 0.03), xf,
		(LEAVES[rng.randi() % LEAVES.size()] as Color).lightened(rng.randf_range(0.0, 0.12)))


func tuft(at: Vector3, s: float, zone: String = "in") -> void:
	var id: StringName = FieldKit.TUFTS[rng.randi() % FieldKit.TUFTS.size()]
	var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.3), s)), at)
	add("tuft_%s_%s" % [id, zone], FieldKit.part(id, "grass"), EnvMaterials.foliage(Color.WHITE, 0.14, 0.6), xf,
		TUFT.darkened(rng.randf_range(0.05, 0.3)), false)


func flower(at: Vector3, col: Color) -> void:
	var s := rng.randf_range(0.1, 0.17)
	var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * 0.6, s)), at)
	add("flower", FieldArea._unit_sphere(), EnvMaterials.foliage(Color.WHITE, 0.05, 0.5), xf, col, false)


func boulder(at: Vector3, s: float, id: StringName = &"boulder_s") -> void:
	var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), at)
	add("rock_%s" % id, FieldKit.mesh(id, LAND), null, xf)


## A bed planted thick: `trees` trees along it, grass over all of it, drifts of one or two flowers.
func bed(at: Vector3, size: Vector2, trees: int, scale: float = 0.8) -> void:
	for i in trees:
		var along := (i + 0.5) / trees - 0.5
		var p := at + Vector3(along * size.x * 0.8, 0, rng.randf_range(-0.2, 0.2))
		tree(p, scale * rng.randf_range(0.85, 1.1))
	for i in int(size.x * size.y * 5.0):
		tuft(at + Vector3(rng.randf_range(-0.5, 0.5) * (size.x - 0.5), 0, rng.randf_range(-0.5, 0.5) * (size.y - 0.5)), rng.randf_range(0.8, 1.35))
	for drift in 3:
		var col: Color = FLOWERS[rng.randi() % FLOWERS.size()]
		var mid := at + Vector3(rng.randf_range(-0.4, 0.4) * size.x, 0, rng.randf_range(-0.3, 0.3) * size.y)
		for i in 7:
			var p := mid + Vector3(rng.randfn(0.0, 0.35), 0, rng.randfn(0.0, 0.25))
			p.x = clampf(p.x, at.x - size.x * 0.5 + 0.3, at.x + size.x * 0.5 - 0.3)
			p.z = clampf(p.z, at.z - size.y * 0.5 + 0.3, at.z + size.y * 0.5 - 0.3)
			flower(p + Vector3(0, rng.randf_range(0.22, 0.36), 0), col)
	for i in 2:
		boulder(at + Vector3(rng.randf_range(-0.38, 0.38) * size.x, -0.05, rng.randf_range(-0.25, 0.25) * size.y), rng.randf_range(0.5, 0.9))


## The land outside the walls: meadow, trees thickening away from the camp, rocks, and a cliff line
## to the north, where the camera looks. South of the camp it stays low, so nothing stands between
## the camera and the camp.
func outskirts(c: Vector3) -> void:
	var ground := MeshInstance3D.new()
	ground.name = "Meadow"
	var pm := PlaneMesh.new()
	pm.size = Vector2(190, 150)
	ground.mesh = pm
	ground.material_override = EnvMaterials.ground(LAND.grass, LAND.dry, LAND.earth, LAND.sand, null, Rect2(), 0.12)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.position = c + Vector3(0, -0.1, 0)
	root.add_child(ground)
	var trees := 0
	for i in 740:
		var p := Vector3(rng.randf_range(-58, 58), 0, rng.randf_range(-56, 30))
		var out := maxf(absf(p.x) - 33.5, maxf(-p.z - 25.0 - FrontierCamp.TERRACE_D, p.z - 26.0))
		if out < 0.0 or rng.randf() > 0.25 + out * 0.06:
			continue
		if p.z > 20.0 and absf(p.x) < 34.0:
			continue
		if _near_tower(p):
			continue
		if trees < 60 and rng.randf() < 0.3:
			trees += 1
			tree(c + p + Vector3(0, -0.15, 0), rng.randf_range(1.0, 1.6), "w" if p.x < -33.0 else ("e" if p.x > 33.0 else "n"))
		elif rng.randf() < 0.3:
			boulder(c + p + Vector3(0, -0.1, 0), rng.randf_range(0.8, 1.5), FieldKit.BOULDERS[rng.randi() % 3])
		else:
			for k in 6:
				tuft(c + p + Vector3(rng.randfn(0, 0.8), -0.1, rng.randfn(0, 0.8)), rng.randf_range(1.2, 2.0), "out")
	for i in 14:
		var x := -62.0 + i * 9.4
		var id: StringName = FieldKit.CLIFFS[i % 3]
		var s := rng.randf_range(0.95, 1.4)
		add("cliff_%s" % id, FieldKit.mesh(id, LAND), null, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.15, 0.15)).scaled(Vector3(s, s, s)),
			c + Vector3(x, -0.4, -45.0 - FrontierCamp.TERRACE_D + rng.randf_range(-2.0, 2.0))))


static func _near_tower(p: Vector3) -> bool:
	for t in FrontierCamp.TOWERS:
		if Vector2(p.x - t[0].x, p.z - t[0].z).length() < maxf(t[1].x, t[1].z) + 1.0:
			return true
	return false


# --- Cloth and cables ------------------------------------------------------------------------------

static func _cloth_mesh(size: Vector2, cuts: Vector2i) -> Mesh:
	var q := PlaneMesh.new()
	q.orientation = PlaneMesh.FACE_Z
	q.size = size
	q.subdivide_width = cuts.x
	q.subdivide_depth = cuts.y
	q.center_offset = Vector3(0, -size.y * 0.5, 0)   # hung from its top edge
	return q


static func cloth(sway: float, taper: float) -> ShaderMaterial:
	return EnvMaterials.shader_material(CLOTH, {"sway": sway, "taper": taper})


## A line hung from a to b, sagging, with pennants along it.
func pennant_line(a: Vector3, b: Vector3, colors: Array, n: int = 9, sag: float = 0.7) -> void:
	cable(a, b, sag)
	var mesh := _cloth_mesh(Vector2(0.46, 0.72), Vector2i(1, 3))
	var along := b - a
	var yaw := atan2(-along.z, along.x)
	for i in n:
		var t := (i + 0.5) / n
		var p := a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		add("pennant", mesh, cloth(0.16, 1.0), Transform3D(Basis(Vector3.UP, yaw), p), colors[i % colors.size()], true,
			Color(rng.randf(), 0, 0, 0))


## A hanging cable in short straight pieces.
func cable(a: Vector3, b: Vector3, sag: float = 0.7) -> void:
	var n := 10
	var last := a
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		var d := p - last
		add("cable", FieldArea._unit_box(), EnvMaterials.flat(FrontierCamp.THEME.trim),
			Transform3D(Basis.looking_at(d.normalized(), Vector3.UP) * Basis.from_scale(Vector3(0.035, 0.035, d.length())), (last + p) * 0.5))
		last = p


## A long banner hung flat on a wall. emblem: 1 the camp's shard, 2 the Spire.
static func banner_node(size: Vector2, color: Color, emblem: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _cloth_mesh(size, Vector2i(3, 8))
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D.IDENTITY)
	mm.set_instance_color(0, color.srgb_to_linear())
	mm.set_instance_custom_data(0, Color(0.3, emblem, 0, 0))
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = cloth(0.12, 0.0)
	return inst


func banner(at: Vector3, yaw: float, color: Color) -> void:
	add("banner", _cloth_mesh(Vector2(1.15, 2.3), Vector2i(3, 8)), cloth(0.12, 0.0), Transform3D(Basis(Vector3.UP, yaw), at), color, true,
		Color(rng.randf(), 1.0, 0, 0))


## Motes of aether rising off the spring (AmbientLife's shader: no script time).
func motes(c: Vector3) -> void:
	var items := []
	for i in 46:
		var a := rng.randf() * TAU
		var r := 7.75 + rng.randf_range(-0.6, 0.6)
		items.append({"at": c + Vector3(cos(a) * r, 1.0, sin(a) * r), "size": rng.randf_range(0.04, 0.085), "extent": 0.5, "speed": rng.randf_range(0.7, 1.3)})
	for i in 26:
		var side := 1.0 if i % 2 == 0 else -1.0
		var off := 2.75 * (1.0 if i % 4 < 2 else -1.0)
		var along := rng.randf_range(8.8, 13.6) * side
		items.append({"at": c + (Vector3(off, 1.0, along) if i % 3 == 0 else Vector3(along, 1.0, off)), "size": rng.randf_range(0.035, 0.07), "extent": 0.35, "speed": rng.randf_range(0.7, 1.2)})
	var m := AmbientLife.batch(root, "SpringMotes", AmbientLife.MOTE, items, Color(0.55, 0.85, 1.0, 0.9), 4.0, 2.2, rng, 70.0)
	if m:
		m.material_override = EnvMaterials.shader_material(AmbientLife.SHADER, {"kind": AmbientLife.MOTE, "color": Color(0.55, 0.85, 1.0, 0.9), "emit": 2.2, "soft": 1.0})
