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
var _head: MeshInstance3D
var _ring: MeshInstance3D
var _glow := 0.0
var _gone := false


func setup(p_kind: String, p_level: int, p_variant: Enums.Variant, seed_value: int = 0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, p_affinity: int = 0) -> void:
	super.setup(p_kind, p_level, Enums.Variant.NORMAL, seed_value, p_mode, p_affinity)
	can_leash = false
	boss_rank = ""
	var col := Color(0.16, 0.42, 0.42)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.45
	mat.emission_enabled = true
	mat.emission = Color(0.3, 0.8, 1.0)
	mat.emission_energy_multiplier = 0.0
	_head = MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.62
	sph.height = 1.5
	_head.mesh = sph
	_head.material_override = mat
	_head.scale = Vector3(0.85, 0.8, 1.35)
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
	var mat := _head.material_override as StandardMaterial3D
	_glow = move_toward(_glow, 0.0, delta * 2.5)
	mat.emission_energy_multiplier = _glow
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
	_glow = 2.2
	Sfx.play("water_jet", global_position, -2.0, 1.1)
	var tell := BLAST_TELL * windup_mult
	var t := AttackTelegraph.circle(get_parent(), at, BLAST_RADIUS, tell)
	_lob(at, tell)
	t.landed.connect(func(c, r):
		if not is_inside_tree() or is_dead():
			return
		Sfx.play("flask_smash", c, -3.0, 0.8)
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
