class_name MythicMark
extends Node3D
## Step 742: something a boss Mythic leaves on an enemy: eggs, a locked emitter, the tip of a lance. It counts them, holds what they store,
## and shows them round the body. It goes with the enemy. Yours, so never red.

var on: Combatant
var power := &""
var n := 0
var left := 0.0
var stored := 0.0
var swing := -1        # the swing that last added to it
var _bits: Array = []
var _spin := 0.0


## The mark of `what` on `enemy`, made if there is none.
static func put(play: MythicPlay, enemy: Combatant, what: StringName) -> MythicMark:
	for m in play.marks_of(what):
		if m.on == enemy:
			return m
	var m := MythicMark.new()
	m.on = enemy
	m.power = what
	play.marks.append(m)
	enemy.drawn().add_child(m)
	return m


func alive() -> bool:
	return is_instance_valid(on) and not on.is_dead() and on.is_inside_tree()


## Shows `to` of them.
func count(to: int) -> void:
	n = to
	while _bits.size() < n:
		var mi := MeshInstance3D.new()
		mi.mesh = _mesh()
		mi.material_override = _mat()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_bits.append(mi)
		mi.scale = Vector3.ONE * 0.1
		if is_inside_tree():
			mi.create_tween().tween_property(mi, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	while _bits.size() > n:
		(_bits.pop_back() as Node).queue_free()
	_place()


func _process(delta: float) -> void:
	if power == MythicZero.LOCK:
		_spin += delta * 1.6
		_place()


func _place() -> void:
	if not is_instance_valid(on):
		return
	var r := maxf(on.body_hit_radius(), 0.35) / maxf(on.scale.x, 0.01)
	for i in _bits.size():
		var b: Node3D = _bits[i]
		var a := _spin + TAU * i / maxi(_bits.size(), 1)
		match power:
			MythicZero.TIP:
				b.position = Vector3(0, 1.1, r * 0.8)
				b.rotation = Vector3(deg_to_rad(-65), 0, 0)
			MythicZero.LOCK:
				b.position = Vector3(sin(a) * (r + 0.45), 1.3, cos(a) * (r + 0.45))
				b.rotation.y = a
			_:
				b.position = Vector3(sin(a + 0.6) * r * 0.9, 0.75 + 0.35 * (i % 2), cos(a + 0.6) * r * 0.9)


func _mesh() -> Mesh:
	match power:
		MythicZero.TIP:
			var c := CylinderMesh.new()
			c.top_radius = 0.0
			c.bottom_radius = 0.1
			c.height = 0.9
			c.radial_segments = 6
			return c
		MythicZero.LOCK:
			var t := TorusMesh.new()
			t.inner_radius = 0.13
			t.outer_radius = 0.2
			t.rings = 10
			t.ring_segments = 5
			return t
	var s := SphereMesh.new()
	s.radius = 0.14
	s.height = 0.36
	s.radial_segments = 8
	s.rings = 5
	return s


func _mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = MythicGloam.SPAWN if power == MythicGloam.CLUTCH else MythicPlay.GOLD
	m.emission_enabled = true
	m.emission = m.albedo_color
	m.emission_energy_multiplier = 0.7
	m.roughness = 0.35
	return m
