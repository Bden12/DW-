class_name WagerShadow
extends WagerEffect
## Your shadow (GDD 23): your own shape, dark and see-through, walking the path you took a few seconds
## ago. Touching it hurts, then it breaks up and starts over from where you stand. The red ring at its
## feet is its reach.

var clock := 0.0
var trail: Array = []         # [time, world position, yaw], oldest first
var ghost: Ghost
var _form: StringName = &""


## The body that carries the model: it gives the model a velocity to walk by.
class Ghost extends Node3D:
	var velocity := Vector3.ZERO


func delay() -> float:
	return maxf(Tuning.WAGER_SHADOW_DELAY - Tuning.WAGER_SHADOW_RANK * (rank - 1), Tuning.WAGER_SHADOW_MIN)


func _begin() -> void:
	restart()


## It starts again from where you stand now: harmless until its delay has passed.
func restart() -> void:
	clock = 0.0
	trail.clear()
	_make_ghost()
	if is_instance_valid(ghost):
		ghost.visible = false


func _make_ghost() -> void:
	var p := player()
	if p == null or (is_instance_valid(ghost) and _form == p.form.id):
		return
	if is_instance_valid(ghost):
		ghost.queue_free()
	_form = p.form.id
	ghost = Ghost.new()
	ghost.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # posed each frame in _process
	add_child(ghost)
	var m := ModelLibrary.build(p.form.id, p.form.color, p.form.element)
	if m != null:
		m.mover = ghost
		ghost.add_child(m)
		ArmorShapes.dress(m, p.progress.equipment.core, p.progress.equipment.board)
		var dark := StandardMaterial3D.new()   # a violet-black shape with a lit edge, on any floor
		dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		dark.albedo_color = Color(0.1, 0.04, 0.2, 0.85)
		dark.emission_enabled = true
		dark.emission = Color(0.3, 0.1, 0.6)
		dark.emission_energy_multiplier = 0.45
		dark.rim_enabled = true
		dark.rim = 1.0
		dark.rim_tint = 0.0
		for g: GeometryInstance3D in m.find_children("*", "GeometryInstance3D", true, false):
			g.material_override = dark
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.outer_radius = Tuning.WAGER_SHADOW_REACH
	tor.inner_radius = Tuning.WAGER_SHADOW_REACH - 0.12
	ring.mesh = tor
	ring.scale.y = 0.08
	ring.position.y = 0.06
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = SignalPalette.map_signal(GroundFx.DANGER)
	ring.material_override = red
	ghost.add_child(ring)


func _tick(delta: float) -> void:
	var p := player()
	if p == null or p.is_dead():
		return
	clock += delta
	trail.append([clock, p.global_position, p.rotation.y])
	while trail.size() > 2 and float(trail[1][0]) < clock - delay():
		trail.pop_front()
	if walking() and touches(p.global_position) and arena.hurt(p, Tuning.WAGER_SHADOW_SHARE, Enums.Element.DARK, true):
		p.popup_text("Your shadow caught you", Color(0.75, 0.55, 1.0))
		ImpactFx.burst(arena, p.global_position + Vector3(0, 0.9, 0), Vector3.UP, Color(0.45, 0.25, 0.7), 14)
		Sfx.play("void_pass", p.global_position, 0.0)
		restart()


## It has set off (it stands where you stood once its delay has passed).
func walking() -> bool:
	return clock >= delay()


func touches(at: Vector3) -> bool:
	var d := at - spot_at(clock - delay())
	return Vector2(d.x, d.z).length() <= Tuning.WAGER_SHADOW_REACH and absf(d.y) < 1.4


## Where you were at time `t`.
func spot_at(t: float) -> Vector3:
	for i in range(1, trail.size()):
		if float(trail[i][0]) >= t:
			var a: Array = trail[i - 1]
			var b: Array = trail[i]
			return (a[1] as Vector3).lerp(b[1], clampf(inverse_lerp(a[0], b[0], t), 0.0, 1.0))
	return trail[-1][1] if not trail.is_empty() else Vector3.INF


func _process(delta: float) -> void:
	if not is_instance_valid(ghost):
		return
	var show_it := on and walking() and not trail.is_empty()
	if not show_it:
		ghost.visible = false
		return
	var spot := spot_at(clock - delay() + Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second)
	var step := spot - ghost.global_position
	ghost.velocity = step / maxf(delta, 0.001) if ghost.visible and step.length() < 3.0 else Vector3.ZERO
	ghost.global_position = spot
	ghost.rotation.y = lerp_angle(ghost.rotation.y, float(trail[0][2]), MoveFeel.smooth(14.0, delta))
	ghost.visible = true


func _end() -> void:
	trail.clear()
	clock = 0.0
	if is_instance_valid(ghost):
		ghost.visible = false
