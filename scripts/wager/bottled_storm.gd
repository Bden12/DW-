class_name BottledStorm
extends Node3D
## A Bottled Storm (step 736): thrown out ahead of you, it comes back through whatever stands between and then keeps to your side.
## Low, pale and banded in gold, with no ring on the floor: the storms that hunt you are tall, and ringed in red.

const OUT_TIME := 0.55
const OUT_SPEED := 10.0
const HEEL := 1.3        ## how near you it rests
const MEET := 1.1        ## two this near each other burst
const FAR := 30.0
const BASE_REACH := 2.6  ## the Leviathan's tornado's

var relics: WagerRelics
var t := 0.0
var gone := false
var dir := Vector3.FORWARD
var _tick := 0.0
var _bands: Array[MeshInstance3D] = []


static func reach() -> float:
	return BASE_REACH * Tuning.RELIC_STORM_SIZE


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON   # moved and spun in _physics_process
	dir = relics.pc.forward()
	global_position = relics.pc.global_position + dir * 0.9
	var mist := StandardMaterial3D.new()
	mist.albedo_color = Color(0.75, 0.93, 1.0, 0.45)
	mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist.emission_enabled = true
	mist.emission = Color(0.35, 0.75, 1.0)
	mist.emission_energy_multiplier = 0.7
	mist.cull_mode = BaseMaterial3D.CULL_DISABLED
	var gold := EnvMaterials.flat(UiStyle.GOLD, UiStyle.GOLD, 1.0)
	for i in 5:
		var k := i / 4.0
		var m := MeshInstance3D.new()
		if i == 2:
			var tor := TorusMesh.new()
			tor.outer_radius = 0.62
			tor.inner_radius = 0.54
			m.mesh = tor
			m.material_override = gold
			m.rotation.z = 0.22
		else:
			var c := CylinderMesh.new()
			c.height = 0.34
			c.bottom_radius = lerpf(0.16, 0.8, k)
			c.top_radius = lerpf(0.3, 0.98, k)
			c.cap_top = false
			c.cap_bottom = false
			c.radial_segments = 10
			m.mesh = c
			m.material_override = mist
			m.rotation.z = 0.1 if i % 2 == 0 else -0.1
		m.position.y = 0.2 + i * 0.27
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_bands.append(m)
	_spin(0.0)
	reset_physics_interpolation()
	Sfx.play("whoosh_heavy", global_position + Vector3(0, 0.8, 0), -8.0, 1.5, true)


func _spin(delta: float) -> void:
	for i in _bands.size():
		_bands[i].rotation.y += delta * (9.0 + i) * (1.0 if i % 2 == 0 else -1.0)
	var fade := clampf(t / 0.2, 0.05, 1.0) * clampf((Tuning.RELIC_STORM_LIFE - t) / 0.6, 0.05, 1.0)
	for m in _bands:
		m.scale = Vector3.ONE * fade


func _physics_process(delta: float) -> void:
	var p := relics.pc
	if gone or not is_instance_valid(p) or not p.is_inside_tree() or p.is_dead() or p.global_position.distance_to(global_position) > FAR:
		gone = true
		queue_free()
		return
	t += delta
	if t >= Tuning.RELIC_STORM_LIFE:
		gone = true
		queue_free()
		return
	if t < OUT_TIME:
		global_position += dir * OUT_SPEED * (1.0 - t / OUT_TIME) * delta
	else:
		var to := p.global_position - global_position
		to.y = 0.0
		if to.length() > HEEL:
			global_position += to.normalized() * minf(Tuning.RELIC_STORM_SPEED * delta, to.length() - HEEL)
		global_position.y = move_toward(global_position.y, p.global_position.y, 4.0 * delta)
		for other in relics.storms:
			if is_instance_valid(other) and other != self and not other.gone and other.t >= OUT_TIME \
					and other.global_position.distance_to(global_position) <= MEET:
				other.gone = true
				gone = true
				relics.storms_burst((global_position + other.global_position) * 0.5)
				return
	_spin(delta)
	_tick -= delta
	if _tick <= 0.0 and not relics.near(global_position, reach()).is_empty():
		_tick = Tuning.RELIC_STORM_TICK
		relics.storm_tick(global_position, reach())
