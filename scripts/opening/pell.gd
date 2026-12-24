class_name Pell
extends Npc
## Pell, the forager who saw you land (step 469, PLAN-first-ten section 5): stands, talks, and walks ahead of you to
## where they are sent, stopping whenever you fall behind. Never fights, and nothing can hurt them.

const SPEED := 2.7
const ACCEL := 5.0        # m/s^2 off the mark
const BRAKE := 6.0        # m/s^2 to a stop
const TURN := 6.0         # rad/s the way they are going comes round
const CREEP := 0.08       # m/s they never brake below on the way in, so they get there
const WAIT_AT := 8.5      # m between you before they stop and wait
const GO_ON := 5.5

var follower: Node3D
var dell: FirstlightDell
var _way: Array[Vector3] = []
var _waiting := false
var _speed := 0.0
var _heading := Vector3.ZERO   # flat, unit: the way they are going


func _ready() -> void:
	display_name = "Pell"
	model_id = &"pell"
	color = Color(0.72, 0.32, 0.18)
	super()
	var glow := OmniLight3D.new()   # the lantern and the moon-caps
	glow.light_color = Color(0.55, 0.85, 1.0)
	glow.light_energy = 1.1
	glow.omni_range = 5.0
	glow.position = Vector3(-0.3, 1.1, 0.2)
	_carrier().add_child(glow)


## They walk in physics steps, so all you see of them is drawn between those, like the player (step 498).
func _carrier() -> Node3D:
	return DrawnFrame.of(self)


## What they say is Lessons' business (Npc's own lines stay empty).
func interact(p: PlayerController) -> void:
	used.emit(p)


## Off to `to` along the road.
func send(to: Vector3) -> void:
	_way = dell.nav_path(global_position, to)
	_way.append(to)
	_waiting = false


func arrived() -> bool:
	return _way.is_empty()


func talk(text: String) -> void:
	if person:
		person.trigger("talk", clampf(text.length() * 0.045, 1.6, 5.0))


func _physics_process(delta: float) -> void:
	if not _way.is_empty() and is_instance_valid(follower):
		var gap := follower.global_position.distance_to(global_position)
		_waiting = gap > (GO_ON if _waiting else WAIT_AT)
	var going := not _way.is_empty() and not _waiting
	var want := 0.0
	if going:
		var to := _way[0] - global_position
		to.y = 0.0
		var ahead := to.normalized()
		if _speed < 0.05 or _heading == Vector3.ZERO or (_way.size() == 1 and to.length() < 0.45):
			_heading = ahead   # from a standstill they set off straight there; the body turns by itself
		else:
			var off := _heading.signed_angle_to(ahead, Vector3.UP)
			_heading = _heading.rotated(Vector3.UP, clampf(off, -TURN * delta, TURN * delta))
		# Slow for a sharp turn, and brake into the last spot.
		want = SPEED * clampf(_heading.dot(ahead), 0.25, 1.0)
		if _way.size() == 1:
			want = minf(want, maxf(sqrt(BRAKE * to.length()), CREEP))   # half of BRAKE, so the speed can keep up
	_speed = move_toward(_speed, want, (ACCEL if want > _speed else BRAKE) * delta)
	if person is PersonModel:
		(person as PersonModel).walk_toward = _heading if going else Vector3.ZERO
	if _speed <= 0.0:
		return
	var step := _speed * delta
	var at := global_position
	if going:
		var left := Vector2(_way[0].x - at.x, _way[0].z - at.z).length()
		if _way.size() > 1 and left <= maxf(step, 0.45):
			_way.remove_at(0)
		elif _way.size() == 1 and left <= step:
			at.x = _way[0].x
			at.z = _way[0].z
			_way.clear()
			_speed = 0.0
			step = 0.0
	at += _heading * step
	at.y = dell.ground_y(at.x, at.z)
	global_position = at
