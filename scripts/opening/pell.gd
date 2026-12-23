class_name Pell
extends Npc
## Pell, the forager who saw you land (step 469, PLAN-first-ten section 5): stands, talks, and walks ahead of you to
## where they are sent, stopping whenever you fall behind. Never fights, and nothing can hurt them.

const SPEED := 2.7
const WAIT_AT := 8.5      # m between you before they stop and wait
const GO_ON := 5.5

var follower: Node3D
var dell: FirstlightDell
var _way: Array[Vector3] = []
var _waiting := false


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
	add_child(glow)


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
	if _way.is_empty():
		return
	if is_instance_valid(follower):
		var gap := follower.global_position.distance_to(global_position)
		_waiting = gap > (GO_ON if _waiting else WAIT_AT)
	if _waiting:
		return
	var to := _way[0] - global_position
	to.y = 0.0
	var step := SPEED * delta
	if to.length() <= maxf(step, 0.25 if _way.size() > 1 else step):
		_way.remove_at(0)
		if not _way.is_empty():
			return
	var at := global_position + to.limit_length(step)
	at.y = dell.ground_y(at.x, at.z)
	global_position = at
