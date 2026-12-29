class_name EmberBloom
extends StrikeProp
## The arena's own fire against the Gloam Matriarch's gloom (step 577; GDD 18): a fen flower with a live coal in its cup. Any blow
## (melee, a round, a spell, a blast) knocks the coal away from you: it flies in an arc to the gloom ahead, or THROW m on, and lights what it
## lands in. The flower closes and has another REGROW s later. So every form and weapon can burn the gloom, not only fire's.
## A blue ring at its foot: it is yours to use. Nothing is built when it is struck.

signal thrown(at: Vector3)

const REGROW := 9.0
const THROW := 7.0
const THROW_MOST := 10.5        # to gloom ahead, no further
const FLIGHT := 0.7
const LANDS := 1.3              # what the coal lights around where it lands
const AIM := 50.0               # degrees either side of the blow that it finds gloom in

var web: GloomPool
var throws := 0
var _coal: MeshInstance3D
var _cup: Node3D
var _petals: Array = []
var _ring: MeshInstance3D
var _sparks: GPUParticles3D
var _grow := 0.0
var _fly := -1.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO


static func plant(at: Vector3, p_web: GloomPool) -> EmberBloom:
	var b := EmberBloom.new()
	b.web = p_web
	b.hits = 1
	b.radius = 0.7
	b.height = 1.5
	b.note = "Ember loosed!"
	b.position = Vector3(at.x, 0.0, at.z)
	return b


func _ready() -> void:
	super()
	add_to_group(&"ember_blooms")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var bark := EnvMaterials.bark(Color(0.17, 0.12, 0.09))
	var stalk := CylinderMesh.new()
	stalk.top_radius = 0.13
	stalk.bottom_radius = 0.3
	stalk.height = 0.95
	stalk.radial_segments = 8
	_part(stalk, bark, self).position.y = 0.47
	for i in 5:   # roots splayed on the mud
		var root := CylinderMesh.new()
		root.top_radius = 0.03
		root.bottom_radius = 0.11
		root.height = 0.8
		root.radial_segments = 6
		var r := _part(root, bark, self)
		var a := TAU * i / 5.0 + 0.4
		r.position = Vector3(sin(a) * 0.4, 0.08, cos(a) * 0.4)
		r.rotation = Vector3(PI * 0.44, a, 0.0)
	_cup = Node3D.new()
	_cup.position.y = 0.95
	add_child(_cup)
	var leaf := EnvMaterials.flat(Color(0.42, 0.12, 0.07), Color(0.95, 0.32, 0.06), 0.22, 0.6)
	var petal := SphereMesh.new()
	petal.radius = 0.2
	petal.height = 0.78
	petal.radial_segments = 10
	petal.rings = 6
	for i in 6:
		var hinge := Node3D.new()
		hinge.rotation.y = TAU * i / 6.0
		_cup.add_child(hinge)
		var m := _part(petal, leaf, hinge)
		m.scale = Vector3(1.0, 1.0, 0.32)
		m.position = Vector3(0, 0.3, 0.2)
		_petals.append(hinge)
	var ball := SphereMesh.new()
	ball.radius = 0.27
	ball.height = 0.54
	ball.radial_segments = 16
	ball.rings = 8
	_coal = _part(ball, EnvMaterials.flat(Color(1.0, 0.5, 0.12), Color(1.0, 0.45, 0.08), 2.0, 0.5), self)
	_sparks = FinisherFx.flames(0.22, 12)
	_sparks.local_coords = true
	_sparks.lifetime = 0.9
	_coal.add_child(_sparks)
	_sparks.emitting = true
	_ring = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CRAWL, Vector2(1.15, 1.15), AttackTelegraph.BUFF, Color(AttackTelegraph.BUFF, 0.06), 0.09, 0.06)
	add_child(_ring)
	_pose()


func _part(mesh: Mesh, mat: Material, on: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	on.add_child(m)
	return m


func is_ripe() -> bool:
	return live


## A blow: the coal goes the way it was struck.
func strike() -> bool:
	if not live:
		return false
	var me := WorldPos.of(self)
	var dir := Vector3.FORWARD
	var who: Node3D = null
	for p in get_tree().get_nodes_in_group("players") if is_inside_tree() else []:
		if p is Node3D and (who == null or p.global_position.distance_to(me) < who.global_position.distance_to(me)):
			who = p
	if who != null:
		dir = me - who.global_position
	throw(dir)
	return true


## Off it goes along `dir`: to the nearest gloom ahead (more than a step away), or THROW m on.
func throw(dir: Vector3) -> void:
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
	set_live(false)
	throws += 1
	_grow = 0.0
	_from = WorldPos.of(self) + Vector3(0, 1.2, 0)
	_to = _from + dir * THROW
	if is_instance_valid(web):
		var best := THROW_MOST
		for q in web.live():
			var to: Vector3 = web.world(q.p) - _from
			to.y = 0.0
			var gap := to.length() - float(q.r)
			if gap < best and (gap < 0.5 or rad_to_deg(dir.angle_to(to.normalized())) <= AIM):
				best = gap
				_to = web.world(q.p)
	_to.y = 0.1
	_fly = 0.0
	if is_inside_tree():
		Sfx.play("flash_ignite", _from, -5.0, 1.35)
	thrown.emit(_to)


func _physics_process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if live:
		return
	if _fly >= 0.0:
		_fly += delta / FLIGHT
		if _fly >= 1.0:
			_fly = -1.0
			_land()
		return
	if is_instance_valid(web) and web.frozen:
		return   # it waits out the flood
	_grow += delta
	if _grow >= REGROW:
		set_live(true)
		if is_inside_tree():
			Sfx.play("toxic_bubble", global_position + Vector3(0, 1, 0), -6.0, 1.7)


func _land() -> void:
	if is_inside_tree():
		ImpactFx.burst(get_parent(), _to + Vector3(0, 0.3, 0), Vector3.UP, Color(1.0, 0.55, 0.15), 8)
	if is_instance_valid(web):
		web.ignite_in(_to, LANDS)


func _process(_delta: float) -> void:
	_pose()


## Open and lit while it has a coal; shut and dark, swelling again, while it hasn't.
func _pose() -> void:
	if _coal == null:
		return
	var ripe := 1.0 if live else 0.0
	var open := ripe if live or _fly >= 0.0 else clampf(_grow / REGROW, 0.0, 1.0) * 0.55
	for h in _petals:
		h.rotation.x = 0.0
		(h.get_child(0) as Node3D).rotation.x = lerpf(-0.12, 0.62, open)
	_ring.visible = live
	var t := Time.get_ticks_msec() / 1000.0
	if _fly >= 0.0:
		_coal.visible = true
		_coal.scale = Vector3.ONE
		_coal.global_position = _from.lerp(_to, _fly) + Vector3(0, sin(_fly * PI) * 2.6, 0)
	else:
		_coal.visible = live
		_coal.position = Vector3(0, 1.35 + 0.04 * sin(t * 2.0), 0)
		_coal.scale = Vector3.ONE * (1.0 + 0.07 * sin(t * 3.1))
