class_name StarfallMove
extends BossMove
## Starfall (step 331, plan row R4-20): the Astrarch's volley, a kit move the Zenith Sovereign borrows. `count` red rings
## close for RK_STARFALL_TELL s (never shortened; the first lies on the target, the rest ring it, so there is always a way
## out), the stars land together (RK_STARFALL_BLAST s: the ring's shape is the hit), and every crater is a StarCrater:
## a Starhook anchor for RK_CRATER_LIFE s and a burning star the pull can take (`on_star_pulled(player, position)`).
## The kneel after it (`kneel`) is the Astrarch's opening; set `kneel` to 0 for a trickle that never opens the boss.
## Thunder, and it stays Thunder when borrowed. Needs nothing of the host beyond the kit's `move_*` methods.

var count := Tuning.RK_STARFALL_COUNT
var radius := Tuning.RK_STARFALL_RADIUS
var spread := Tuning.RK_STARFALL_SPREAD
var kneel := Tuning.RK_STARFALL_KNEEL
var leaves_craters := true         # false: the stars burn out where they land (Vesper, step 445)
var crater_life := Tuning.RK_CRATER_LIFE
var crater_burn := Tuning.RK_CRATER_BURN
## Called with (player, position) when a burning star is pulled (the host throws it where it likes).
var on_star_pulled := Callable()
var points: Array[Vector3] = []
var craters: Array = []


func _init() -> void:
	id = "starfall"
	element = Enums.Element.THUNDER
	moves_body = false
	tell_time = Tuning.RK_STARFALL_TELL
	active_time = Tuning.RK_STARFALL_BLAST
	blow = Tuning.RK_STARFALL_BLOW


func _aim() -> void:
	points.clear()
	var at := _flat(target.global_position) if is_instance_valid(target) else _flat(host.move_origin())
	points.append(host.move_clamp(at))
	var a0 := Sim.between(0.0, TAU)
	for k in range(1, count):
		var a := a0 + TAU * k / float(maxi(count - 1, 1))
		var r := lerpf(radius * 1.4, spread, float(k % 3) / 2.0)
		points.append(host.move_clamp(at + Vector3(cos(a), 0, sin(a)) * r))


func _draw_tell() -> void:
	if not _in_tree():
		return
	for p in points:
		_decal(AttackTelegraph.circle(host.move_parent(), p, radius, tell_time + _active_len()))
		_decal(_falling_star(p))


func _falling_star(p: Vector3) -> Node3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.35
	s.height = 0.7
	m.mesh = s
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.9, 0.6)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.75, 0.35)
	mat.emission_energy_multiplier = 2.5
	m.material_override = mat
	host.move_parent().add_child(m)
	m.global_position = Vector3(p.x, 16.0, p.z)
	var tw := m.create_tween()
	tw.tween_property(m, "global_position:y", 0.5, tell_time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	return m


func _tell_sound() -> void:
	if _in_tree() and not points.is_empty():
		Sfx.play("whoosh_heavy", points[0] + Vector3(0, 6, 0), 0.0, 0.7)


func _contact() -> void:
	if not _in_tree():
		return
	for p in points:
		if not leaves_craters:
			ImpactFx.burst(host.move_parent(), p + Vector3(0, 0.3, 0), Vector3.UP, Color(0.72, 0.88, 1.0), 14)
			continue
		var crater := StarCrater.new()
		crater.life = crater_life
		crater.burn = crater_burn
		crater.on_pulled = on_star_pulled
		crater.position = p
		craters.append(crater)
		host.move_add_piece(crater)
		ImpactFx.burst(host.move_parent(), p + Vector3(0, 0.3, 0), Vector3.UP, Color(1.0, 0.8, 0.45), 14)
	Sfx.play("shock_zap", points[0], 3.0, 0.7)


func hits(point: Vector3, margin: float = 0.0) -> bool:
	if beat != Beat.ACTIVE:
		return false
	for p in points:
		if AttackTelegraph.point_in_circle(point, p, radius, margin):
			return true
	return false


func _proposed_opening() -> float:
	return kneel


## A blast, not a pace: it is as long as it is whatever the boss's speed.
func _active_len() -> float:
	return active_time


static func _flat(p: Vector3) -> Vector3:
	return Vector3(p.x, 0, p.z)
