class_name DrawnFrame
extends Node3D
## Where a physics-moved node (a body, a shot) is DRAWN this frame: between its last two 60 Hz steps, as
## VisualSmoother draws a creature's model. Hang anything that is animated every rendered frame under it
## (a health plate, a status effect, a guard shield: `DrawnFrame.of(body).add_child(fx)`); positions stay in the
## body's own space.
## Neither native setting is right for those. Physics interpolation expects a node to move only in physics ticks, so
## one that is also tweened or posed in _process smears; with it off, the node steps along at 60 Hz beside a
## smooth model. Top level, so a tick that moves the body never touches it; placed once a frame here.

var _prev := Transform3D.IDENTITY
var _cur := Transform3D.IDENTITY


## The frame of `body`, made the first time it is asked for.
static func of(body: Node3D) -> DrawnFrame:
	var f := body.get_node_or_null(^"Drawn") as DrawnFrame
	if f == null:
		f = DrawnFrame.new()
		f.name = "Drawn"
		body.add_child(f)
	return f


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_physics_priority = 1000   # after the body has moved this tick
	process_priority = -10            # placed before the effects under it look at where they are


func _enter_tree() -> void:
	top_level = true
	snap()


## After a teleport: at the body at once, no sliding from the old spot.
func snap() -> void:
	var body := get_parent() as Node3D
	if body == null or not body.is_inside_tree():
		return
	_cur = body.global_transform
	_prev = _cur
	global_transform = _cur


func _physics_process(_delta: float) -> void:
	_prev = _cur
	_cur = (get_parent() as Node3D).global_transform
	if _prev.origin.distance_to(_cur.origin) > Tuning.VISUAL_SNAP_DIST:
		_prev = _cur


func _process(_delta: float) -> void:
	var at := between(_prev, _cur, Engine.get_physics_interpolation_fraction())
	if at != global_transform:
		global_transform = at


## Part way from one step's pose to the next. Axis by axis (as the engine does for a small turn): unlike
## Transform3D.interpolate_with it is safe for a body scaled to nothing.
static func between(a: Transform3D, b: Transform3D, f: float) -> Transform3D:
	return Transform3D(a.basis.x.lerp(b.basis.x, f), a.basis.y.lerp(b.basis.y, f), a.basis.z.lerp(b.basis.z, f),
		a.origin.lerp(b.origin, f))
