class_name SpoutPup
extends Enemy
## A Spout Pup: a small Leviathan that rises out of one of the boss's empty wells (one for every
## 20% of the boss's health gone) and lobs brine at you until it is killed. It never moves. Each
## blast is telegraphed: a red circle where it will land, filled over BLAST_TELL seconds; the
## pup sits still and glows while it winds up, so you can pick the pup out of the crowd.
## Killing it frees its well (the boss may rise from it again).

const RISE_TIME := 1.1
const BLAST_TELL := 1.15
const BLAST_RADIUS := 2.4
const BLAST_MULT := 1.15
const BURST_GAP := 0.55        # a pup's second blast follows this long after the first
const GAP := [3.4, 2.8]        # between volleys: first and last pups differ by the boss's phase
const NECK := 2.0              # how far the head rides above the water once risen

var well_center := Vector3.ZERO
var well_index := -1
var _t := 0.0
var _rise := 0.0
var _cd := 1.6
var _shots_left := 0
var _gen := 0
var _neck: MeshInstance3D
var _head: Node3D
var _jaw: Node3D
var _skin: StandardMaterial3D
var _ring: MeshInstance3D
var _glow := 0.0
var _gone := false


func setup(p_kind: String, p_level: int, p_variant: Enums.Variant, seed_value: int = 0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, p_affinity: int = 0) -> void:
	super.setup(p_kind, p_level, Enums.Variant.NORMAL, seed_value, p_mode, p_affinity)
	can_leash = false
	boss_rank = ""
	var col := Color(0.05, 0.2, 0.22)   # dark sea-green like the boss (the sun washes it out)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.45
	mat.emission_enabled = true
	mat.emission = Color(0.15, 0.55, 0.8)
	mat.emission_energy_multiplier = 0.0
	_skin = mat
	_head = _build_head(mat)
	body_mesh.add_child(_head)
	_neck = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.38
	cyl.bottom_radius = 0.55
	cyl.height = 1.0
	_neck.mesh = cyl
	_neck.material_override = mat
	body_mesh.add_child(_neck)
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.9
	torus.outer_radius = 1.25
	_ring.mesh = torus
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.7, 0.92, 1.0, 0.6)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring.material_override = wm
	_ring.scale = Vector3(1, 0.25, 1)
	body_mesh.add_child(_ring)
	for n in _body_parts:
		if n != body_mesh:
			n.visible = false
	body_mesh.transparency = 1.0   # the capsule stays as the hit body; the neck and head are drawn
	_place(1.0)   # shown at full height (the audit measures it); the rise starts from the first frame


## A small eel-dragon head, facing -Z like the boss's: long flat skull, underbite jaw on a hinge,
## needle fangs, scowling glowing eyes, swept cheek spines, gill fans and a crown of crystals.
func _build_head(skin: StandardMaterial3D) -> Node3D:
	var h := Node3D.new()
	var belly := StandardMaterial3D.new()
	belly.albedo_color = Color(0.82, 0.86, 0.78)
	belly.roughness = 0.6
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.07, 0.16, 0.17)
	var eye := StandardMaterial3D.new()
	eye.albedo_color = Color(1.0, 0.9, 0.5)
	eye.emission_enabled = true
	eye.emission = Color(1.0, 0.8, 0.3)
	eye.emission_energy_multiplier = 1.6
	var crystal := StandardMaterial3D.new()
	crystal.albedo_color = Color(0.5, 0.8, 1.0)
	crystal.emission_enabled = true
	crystal.emission = Color(0.3, 0.7, 1.0)
	crystal.emission_energy_multiplier = 1.2
	_blob(h, Vector3(0, 0, 0), Vector3(0.5, 0.36, 0.62), skin)             # skull
	_blob(h, Vector3(0, -0.04, -0.62), Vector3(0.36, 0.22, 0.5), skin)     # snout
	_jaw = Node3D.new()
	_jaw.position = Vector3(0, -0.2, -0.1)
	h.add_child(_jaw)
	_blob(_jaw, Vector3(0, -0.02, -0.58), Vector3(0.3, 0.12, 0.62), belly)   # the underbite jaw, it juts past the snout
	for side in [-1.0, 1.0]:
		for k in 4:
			_cone(_jaw, Vector3(side * 0.17, 0.07, -0.25 - k * 0.2), 0.035, 0.2, Vector3.ZERO, belly)   # lower fangs, up
			_cone(h, Vector3(side * 0.2, -0.17, -0.5 - k * 0.14), 0.03, 0.17, Vector3(PI, 0, 0), belly)   # upper fangs, down
		_blob(h, Vector3(side * 0.3, 0.17, -0.42), Vector3(0.1, 0.1, 0.1), eye)                          # eyes
		_blob(h, Vector3(side * 0.33, 0.17, -0.5), Vector3(0.04, 0.07, 0.04), dark)                      # slit pupils
		var brow := _blob(h, Vector3(side * 0.28, 0.3, -0.42), Vector3(0.17, 0.05, 0.15), dark)        # scowl
		brow.rotation = Vector3(0, 0, side * 0.5)
		_cone(h, Vector3(side * 0.42, 0.0, 0.12), 0.07, 0.55, Vector3(-PI * 0.5, 0, side * 0.9), skin)  # cheek spines
		_cone(h, Vector3(side * 0.46, 0.08, 0.3), 0.05, 0.4, Vector3(-PI * 0.5, 0, side * 1.15), skin)
		var gill := _blob(h, Vector3(side * 0.47, -0.02, 0.22), Vector3(0.04, 0.2, 0.18), dark)       # gill fans
		gill.rotation.z = side * 0.2
	for i in 3:
		var a := float(i - 1) * 0.28
		_cone(h, Vector3(a * 0.7, 0.34, 0.12 + absf(a) * 0.2), 0.07, 0.45 - absf(a) * 0.3,
			Vector3(-0.5, 0, -a * 1.2), crystal)                                                         # the crown
	for side in [-1.0, 1.0]:
		_cone(_jaw, Vector3(side * 0.1, -0.12, -0.95), 0.012, 0.35, Vector3(0.7, 0, side * 0.2), dark)   # chin barbels
	h.scale = Vector3.ONE * 1.25
	h.rotation.x = -0.18
	return h


func _blob(parent: Node3D, at: Vector3, radii: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 1.0
	sph.height = 2.0
	sph.radial_segments = 12
	sph.rings = 6
	m.mesh = sph
	m.scale = radii
	m.position = at
	m.material_override = mat
	parent.add_child(m)
	return m


func _cone(parent: Node3D, at: Vector3, radius: float, length: float, rot: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.bottom_radius = radius
	c.top_radius = 0.0
	c.height = length
	c.radial_segments = 6
	c.rings = 1
	m.mesh = c
	m.position = at + Vector3(0, length * 0.5, 0)
	m.rotation = rot
	m.material_override = mat
	parent.add_child(m)
	return m


## Rise out of `center` (a well). `index` is that well's slot, so the boss avoids it.
func rise_at(center: Vector3, index: int) -> void:
	well_center = center
	well_index = index
	global_position = Vector3(center.x, 0.0, center.z)
	collision_layer = 0   # not hittable until it has risen
	_rise = 0.0


func _place(k: float) -> void:
	var up := lerpf(-1.2, NECK, ease(k, 0.5))
	var base := -body_mesh.position.y
	_head.position = Vector3(0, base + up + 0.6, 0.0)
	_neck.position = Vector3(0, base + up * 0.5 - 0.1, 0)
	_neck.scale = Vector3(1, maxf(0.2, up + 1.6), 1)
	_ring.position.y = base + 0.08
	_ring.visible = k > 0.0
	_head.visible = k > 0.02
	_neck.visible = k > 0.02


func _physics_process(delta: float) -> void:
	if is_dead() or _gone:
		return
	_t += delta
	_retarget -= delta
	if _retarget <= 0.0 or not is_instance_valid(target) or target.is_dead():
		_retarget = 1.0
		target = _nearest_player()
	_rise = minf(1.0, _rise + delta / RISE_TIME)
	if collision_layer == 0 and _rise >= 0.6:
		collision_layer = 1
	_place(_rise)
	_glow = move_toward(_glow, 0.0, delta * 2.5)
	_skin.emission_energy_multiplier = _glow
	_jaw.rotation.x = -clampf(_glow / 1.3, 0.0, 1.0) * 0.65   # the jaw drops as it spits
	_ring.rotation.y += delta * 1.5
	if not is_instance_valid(target) or _rise < 1.0:
		return
	var to := target.global_position - global_position
	to.y = 0.0
	if to.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), delta * 4.0)
	_cd -= delta
	if _cd <= 0.0:
		_shots_left = 2
		_cd = GAP[1] if _frenzied else GAP[0]
		_blast()


## One lobbed blast: a circle at where you are now (it does not follow), then the gob lands.
func _blast() -> void:
	if _shots_left <= 0 or is_dead() or _gone or not is_instance_valid(target):
		return
	_shots_left -= 1
	var at := target.global_position
	at.y = 0.0
	_glow = 1.3
	Sfx.play("pup_spit", global_position, 0.0)
	var tell := BLAST_TELL * windup_mult
	var t := AttackTelegraph.circle(get_parent(), at, BLAST_RADIUS, tell)
	_lob(at, tell)
	t.landed.connect(func(c, r):
		if not is_inside_tree() or is_dead():
			return
		Sfx.play("pup_splash", c, 0.0)
		ImpactFx.burst(get_parent(), c + Vector3(0, 0.2, 0), Vector3.UP, Color(0.55, 0.85, 1.0), 8)
		for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, c, r, p.telegraph_margin())):
			_deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * BLAST_MULT, pc.stats.spirit,
				pc.stats.get_res(Enums.Element.WATER)), false))
	if _shots_left > 0:
		var g := _gen
		get_tree().create_timer(BURST_GAP, false).timeout.connect(func():
			if g == _gen:
				_blast())


## The visible gob flies over in an arc and arrives with the circle.
func _lob(at: Vector3, time: float) -> void:
	var gob := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.28
	s.height = 0.56
	gob.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.5, 0.85, 1.0)
	m.emission_enabled = true
	m.emission = Color(0.4, 0.8, 1.0)
	gob.material_override = m
	get_parent().add_child(gob)
	var from := global_position + Vector3(0, NECK + 0.9, 0)
	gob.global_position = from
	var tw := gob.create_tween()
	tw.tween_method(func(k: float):
		var p := from.lerp(at, k)
		p.y = lerpf(from.y, 0.2, k) + sin(k * PI) * 4.5
		gob.global_position = p, 0.0, 1.0, time)
	tw.tween_callback(gob.queue_free)


## The boss is gone: the pup sinks back into its well (no corpse, no reward).
func dismiss() -> void:
	if _gone or is_dead():
		return
	_gone = true
	_gen += 1
	remove_from_group("enemies")
	collision_layer = 0
	var tw := create_tween()
	tw.tween_method(func(k: float): _place(k), _rise, 0.0, 0.7)
	tw.tween_callback(queue_free)


func _on_died() -> void:
	_gen += 1
	Sfx.play("flask_smash", global_position, 0.0, 0.7)
	ImpactFx.burst(get_parent(), global_position + Vector3(0, 1.0, 0), Vector3.UP, Color(0.55, 0.85, 1.0), 12)
	queue_free()
