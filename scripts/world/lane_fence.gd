class_name LaneFence
extends Node3D
## The Lockdown Siege's security fence (docs/PLAN-region3.md row R3-10, step 230): a laser fence across one
## lane. The lane's switch raises it for HOLD_TIME s; walkers reaching it stand still in front of it (bunching up
## for wards and area attacks), and it never hurts anyone (GDD 14 rule 3). It also blocks the player, and
## needs RECHARGE_TIME s before the switch works again.

signal raised
signal dropped

enum State { READY, UP, RECHARGE }

const HOLD_TIME := 5.0
const RECHARGE_TIME := 12.0
const HALF_WIDTH := 3.6       # a lane is one cell (5 m) wide; the fence spans a bit more
const HOLD_REACH := 4.0       # walkers this close in front of it are held
const BEAM := Color(1.0, 0.72, 0.25)

var state: State = State.READY
var lane_i := 0
var dir := Vector3.FORWARD    # the lane's heading here (walkers come from behind it)
var timer := 0.0
var raises := 0
var _body: StaticBody3D
var _beams: Array[MeshInstance3D] = []
var _post_glow: StandardMaterial3D


func setup(p_lane: int, at: Vector3, p_dir: Vector3) -> void:
	lane_i = p_lane
	dir = Vector3(p_dir.x, 0.0, p_dir.z).normalized()
	position = at
	rotation.y = atan2(dir.x, dir.z)
	_build()


func _build() -> void:
	_post_glow = EnvMaterials.flat(Color(0.25, 0.3, 0.28), BEAM, 0.5).duplicate()
	for s in [-1.0, 1.0]:
		var pylon := SiegeKit.place(self, "lane_fence/post")
		if pylon != null:   # its emitters face across the lane; its lamps brighten while the fence is up
			pylon.position.x = HALF_WIDTH * s
			pylon.rotation.y = PI if s > 0.0 else 0.0
			var lit := SiegeKit.place(pylon, "lane_fence/lamp", SiegeKit.AMBER, false)
			lit.material_override = _post_glow
			continue
		var post := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.5, 3.2, 0.5)
		post.mesh = bm
		post.material_override = _post_glow
		post.position = Vector3(HALF_WIDTH * s, 1.6, 0)
		add_child(post)
	for h in [0.6, 1.4, 2.2]:
		var beam := MeshInstance3D.new()
		var bm2 := BoxMesh.new()
		bm2.size = Vector3(HALF_WIDTH * 2.0, 0.07, 0.07)
		beam.mesh = bm2
		beam.material_override = EnvMaterials.flat(Color(0.5, 0.35, 0.1), BEAM, 2.2)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.position = Vector3(0, h, 0)
		beam.visible = false
		add_child(beam)
		_beams.append(beam)
	_body = StaticBody3D.new()
	_body.set_meta(Projectile.SHOTS_PASS, true)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(HALF_WIDTH * 2.0, 3.0, 0.6)
	cs.shape = box
	cs.position.y = 1.5
	_body.add_child(cs)
	add_child(_body)
	_set_solid(false)


func _set_solid(on: bool) -> void:
	_body.collision_layer = 1 if on else 0
	_body.collision_mask = 0
	for b in _beams:
		b.visible = on
	if _post_glow:
		_post_glow.emission_energy_multiplier = 1.6 if on else 0.3


func is_up() -> bool:
	return state == State.UP


func ready_to_raise() -> bool:
	return state == State.READY


## The switch: raise the fence (false while it is up or recharging).
func raise() -> bool:
	if state != State.READY:
		return false
	state = State.UP
	timer = HOLD_TIME
	raises += 1
	_set_solid(true)
	if is_inside_tree():
		Sfx.play("plinth_upgrade", global_position + Vector3(0, 1.5, 0), -2.0, 1.2)
	raised.emit()
	return true


## Back to ready and down at once (a new siege, a win or a loss).
func reset() -> void:
	state = State.READY
	timer = 0.0
	if _body:
		_set_solid(false)


## Whether a walker at `p` is in front of the fence (on the side it arrives from) and close enough to stop.
func holds(p: Vector3) -> bool:
	if state != State.UP:
		return false
	var d := p - position   # the siege sits at the world origin, so local = world (and it works outside a tree)
	d.y = 0.0
	return d.dot(dir) < 0.4 and d.length() < HOLD_REACH


func status() -> String:
	match state:
		State.UP:
			return "fence up %d s" % ceili(timer)
		State.RECHARGE:
			return "recharging %d s" % ceili(timer)
	return "ready"


func _process(delta: float) -> void:
	if state == State.READY:
		return
	timer -= delta
	if timer > 0.0:
		return
	if state == State.UP:
		state = State.RECHARGE
		timer = RECHARGE_TIME
		_set_solid(false)
		dropped.emit()
	else:
		state = State.READY
