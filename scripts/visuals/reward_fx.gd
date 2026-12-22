class_name RewardFx
## Big-moment effects (GDD 21 §5, V1/V2): the column of aether light and ring on the ground for a
## level-up and an evolution, the chest burst, loot pips and beams by rarity, and motes that fly to
## you. Light is spent on rewards only (clarity first, GDD 21 §5); glow stays on aether, so these
## are additive unshaded shapes, not lights. Everything frees itself.

const AETHER := Color(0.45, 0.85, 1.0)
const GOLD := Color(1.0, 0.82, 0.35)
const LEVEL_UP_LIFE := 1.5
const EVOLUTION_LIFE := 2.6

## Per rarity (Enums.Rarity order): beam height, beam width, pips shown over the item, chest burst
## particles, how fast the beam pulses. Rarity is never colour alone: taller, wider, more pips.
const RARITY_STYLE := [
	{"beam_h": 1.6, "beam_w": 0.16, "pips": 1, "burst": 10, "pulse": 0.0},
	{"beam_h": 2.6, "beam_w": 0.2, "pips": 2, "burst": 22, "pulse": 0.0},
	{"beam_h": 3.6, "beam_w": 0.26, "pips": 3, "burst": 36, "pulse": 2.0},
	{"beam_h": 4.8, "beam_w": 0.32, "pips": 4, "burst": 54, "pulse": 3.0},
	{"beam_h": 6.2, "beam_w": 0.4, "pips": 5, "burst": 80, "pulse": 4.5},
]


static func style(rarity: int) -> Dictionary:
	return RARITY_STYLE[clampi(rarity, 0, RARITY_STYLE.size() - 1)]


## The rarity a drop reads as: gear's own, a chip or a key a step up from common.
static func loot_rarity(loot: Dictionary) -> int:
	if loot.get("type", "") == "gear":
		return int(loot.item.rarity)
	return 1 if loot.get("type", "") in ["chip", "key", "material"] else 0


static func _additive(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = color
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	return m


static func _mesh(parent: Node, mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = at
	return mi


## A tall soft cylinder of light that rises, narrows and fades.
static func column(parent: Node, at: Vector3, color: Color, height: float, radius: float, life: float) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = radius * 0.6
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = 20
	var mat := _additive(Color(color, 0.0))
	var mi := _mesh(parent, c, mat, at + Vector3(0, height * 0.5, 0))
	mi.scale = Vector3(0.2, 0.2, 0.2)
	var t := mi.create_tween().set_parallel(true)
	t.tween_property(mi, "scale", Vector3(1, 1, 1), life * 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(mat, "albedo_color:a", 0.42, life * 0.15)
	t.chain().tween_property(mi, "scale", Vector3(0.25, 1.15, 0.25), life * 0.75).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(mat, "albedo_color:a", 0.0, life * 0.75).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(mi.queue_free)
	return mi


## A ring on the ground that opens out and fades.
static func ring(parent: Node, at: Vector3, color: Color, radius: float, life: float) -> MeshInstance3D:
	var tm := TorusMesh.new()
	tm.inner_radius = 0.88
	tm.outer_radius = 1.0
	tm.rings = 32
	tm.ring_segments = 6
	var mat := _additive(Color(color, 0.9))
	var mi := _mesh(parent, tm, mat, Vector3(at.x, at.y + 0.06, at.z))
	mi.scale = Vector3(0.2, 0.05, 0.2)
	var t := mi.create_tween().set_parallel(true)
	t.tween_property(mi, "scale", Vector3(radius, 0.05, radius), life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(mat, "albedo_color:a", 0.0, life).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(mi.queue_free)
	return mi


## A one-shot puff of sparks: `amount` motes thrown up and out, then gone.
static func burst(parent: Node, at: Vector3, color: Color, amount: int, speed: float = 4.5, life: float = 0.9) -> GPUParticles3D:
	var p := GroundFx._particles(amount, life, 0.16, true)
	p.one_shot = true
	p.explosiveness = 0.95
	var pm: ParticleProcessMaterial = p.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.25
	pm.direction = Vector3.UP
	pm.spread = 55.0
	pm.initial_velocity_min = speed * 0.5
	pm.initial_velocity_max = speed
	pm.gravity = Vector3(0, -7.0, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	pm.color_ramp = GroundFx._ramp([Color(1, 1, 1, 1), Color(color, 0.95), Color(color, 0.0)])
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p


## Motes that rise, then curve into `target` (a node that may move): shards flying to you.
static func motes_to(parent: Node, from: Vector3, target: Node3D, color: Color, count: int) -> void:
	var target_ref: WeakRef = weakref(target)
	for i in count:
		var m := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.14, 0.22, 0.14)
		m.mesh = pm
		m.material_override = _additive(Color(color, 0.95))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(m)
		m.global_position = from + Vector3(0, 0.5, 0)
		var burst_dir := Vector3(cos(i * 2.4), 0.0, sin(i * 2.4)) * 0.9 + Vector3(0, 1.2 + 0.1 * (i % 4), 0)
		var peak := from + burst_dir
		var t := m.create_tween()
		t.tween_property(m, "global_position", peak, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.tween_method(func(k: float):
			var to := target_ref.get_ref() as Node3D
			if to == null:
				m.queue_free()
				return
			m.global_position = peak.lerp(to.global_position + Vector3(0, 0.9, 0), k)
			m.scale = Vector3.ONE * (1.0 - 0.6 * k)
			m.rotation.y += 0.4, 0.0, 1.0, 0.35 + 0.03 * i).set_ease(Tween.EASE_IN)
		t.tween_callback(m.queue_free)


## Row of little gems that say the rarity without colour: one pip common ... five legendary.
static func pip_row(rarity: int, color: Color) -> Node3D:
	var n: int = style(rarity).pips
	var row := Node3D.new()
	var mat := EnvMaterials.flat(color, color, 1.0, 0.3)
	for i in n:
		var m := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.13, 0.2, 0.13)
		m.mesh = pm
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position.x = (i - (n - 1) * 0.5) * 0.2
		row.add_child(m)
	return row


## Level-up: aether column, ring, a ring of sparks, and the camera pushes in a little.
static func level_up(parent: Node, at: Vector3) -> void:
	column(parent, at, AETHER, 7.0, 0.9, LEVEL_UP_LIFE)
	ring(parent, at, AETHER, 4.2, 1.1)
	ring(parent, at, Color(1, 1, 1), 2.6, 0.7)
	burst(parent, at + Vector3(0, 0.3, 0), AETHER, 36, 5.0, 1.1)


## Evolution: the same, bigger and gold, with a second ring after the first.
static func evolution(parent: Node, at: Vector3) -> void:
	column(parent, at, GOLD, 11.0, 1.4, EVOLUTION_LIFE)
	column(parent, at, Color(1, 1, 1), 9.0, 0.5, EVOLUTION_LIFE * 0.6)
	ring(parent, at, GOLD, 6.5, 1.6)
	ring(parent, at, AETHER, 4.0, 1.2)
	burst(parent, at + Vector3(0, 0.3, 0), GOLD, 70, 6.5, 1.6)
	var tree := parent.get_tree()
	if tree:
		var parent_ref: WeakRef = weakref(parent)
		tree.create_timer(0.5).timeout.connect(func():
			var pr = parent_ref.get_ref()
			if pr != null:
				ring(pr, at, Color(1, 1, 1), 5.0, 1.2))
