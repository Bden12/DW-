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
var rest_mult := 1.0   # the mode's share of GAP (SpireLeviathan.PUP_REST); the warning never changes
var _t := 0.0
var _rise := 0.0
var _cd := 1.6
var _shots_left := 0
var _gen := 0
var _neck: Node3D
var _head: Node3D
var _jaw: Node3D
var _skin: StandardMaterial3D
var _ring: MeshInstance3D
var _glow := 0.0
var _gone := false


func setup(p_kind: String, p_level: int, _p_variant: Enums.Variant, seed_value: int = 0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, p_affinity: int = 0) -> void:
	super.setup(p_kind, p_level, Enums.Variant.NORMAL, seed_value, p_mode, p_affinity)
	can_leash = false
	boss_rank = ""
	var art := ModelLibrary.pup_parts(Color(0.1, 0.36, 0.38), Enums.Element.WATER)   # sea-green like the boss
	if art.is_empty():   # no imported art (a fresh checkout before its first import): a plain stand-in
		art = _stand_in()
	_skin = art.main
	_skin.emission_enabled = true
	_skin.emission = Color(0.15, 0.55, 0.8)
	_skin.emission_energy_multiplier = 0.0
	_head = art.Hips
	_head.rotation.x = -0.18
	_jaw = art.Head
	_jaw.position = ModelLibrary.PUP_JAW
	_head.add_child(_jaw)
	_neck = art.Tail0
	body_mesh.add_child(_head)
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


func _stand_in() -> Dictionary:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.05, 0.2, 0.22)
	var out := {"main": mat, "Hips": Node3D.new(), "Head": Node3D.new(), "Tail0": Node3D.new()}
	for part: Array in [["Hips", Vector3(0, 0, -0.3), Vector3(0.6, 0.45, 1.0)], ["Head", Vector3(0, -0.02, -0.6), Vector3(0.36, 0.15, 0.7)],
			["Tail0", Vector3(0, -1.7, 0), Vector3(0.5, 1.8, 0.5)]]:
		var m := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 1.0
		sph.height = 2.0
		m.mesh = sph
		m.position = part[1]
		m.scale = part[2]
		m.material_override = mat
		out[part[0]].add_child(m)
	return out


## Rise out of `center` (a well). `index` is that well's slot, so the boss avoids it.
func rise_at(center: Vector3, index: int) -> void:
	well_center = center
	well_index = index
	global_position = Vector3(center.x, 0.0, center.z)
	snap_visual()   # a jump between wells, not a glide
	collision_layer = 0   # not hittable until it has risen
	_rise = 0.0


func _place(k: float) -> void:
	var up := lerpf(-1.2, NECK, ease(k, 0.5))
	var base := -body_mesh.position.y
	_head.position = Vector3(0, base + up + 0.6, 0.0)
	_neck.position = _head.position   # the whole neck rides up out of the well with the head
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
		_cd = float(GAP[1] if _frenzied else GAP[0]) * rest_mult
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
		WaterSplash.splash(get_parent(), c, r)
		for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, c, r, p.telegraph_margin())):
			_deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * BLAST_MULT, pc.stats.spirit,
				pc.stats.get_res(Enums.Element.WATER)), false))
	if _shots_left > 0:
		var g := _gen
		get_tree().create_timer(BURST_GAP, false).timeout.connect(func():
			if g == _gen:
				_blast())


## The visible gob of water flies over in an arc and arrives with the circle.
func _lob(at: Vector3, time: float) -> void:
	var from := global_position + Vector3(0, NECK + 0.9, 0)
	WaterSplash.blob(get_parent(), from, at, time)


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
