class_name DrawnFrame
extends Node3D
## Where a physics-moved node (a body, a shot) is DRAWN this frame: between its last two 60 Hz steps. A Combatant's
## model hangs under it (step 66 smoothed that by hand, step 389 gave the rest the same), and so must anything else
## that is animated every rendered frame: a health plate, a status effect, a guard shield
## (`body.drawn().add_child(fx)`). Positions stay in the body's own space.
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
	snap.call_deferred()   # a body is usually put on its spot just after it is added: be there for this frame's picture


## After a teleport: at the body at once, no sliding from the old spot.
func snap() -> void:
	var body := get_parent() as Node3D
	if body == null or not body.is_inside_tree():
		return
	_cur = body.global_transform
	_prev = _cur
	global_transform = _cur


## Where the body is drawn this frame (the camera follows this).
func drawn_position() -> Vector3:
	return _prev.origin.lerp(_cur.origin, Engine.get_physics_interpolation_fraction())


func _physics_process(_delta: float) -> void:
	_prev = _cur
	_cur = (get_parent() as Node3D).global_transform
	if _prev.origin.distance_to(_cur.origin) > Tuning.VISUAL_SNAP_DIST:
		_prev = _cur


func _process(_delta: float) -> void:
	# Placed outside a tick (spawned and then put somewhere, a teleport): be there now. Grown by a tween: grow with it.
	var body := (get_parent() as Node3D).global_transform
	if body.origin != _cur.origin:
		_prev = body
		_cur = body
	elif body.basis != _cur.basis:
		_prev.basis = body.basis
		_cur.basis = body.basis
	var at := between(_prev, _cur, Engine.get_physics_interpolation_fraction())
	if at != global_transform:
		global_transform = at


## Part way from one step's pose to the next: turned the short way round (a body may face about in one tick).
## A body scaled to nothing has no turn to blend, so it just takes the new pose.
static func between(a: Transform3D, b: Transform3D, f: float) -> Transform3D:
	var at := a.origin.lerp(b.origin, f)
	if a.basis == b.basis or is_zero_approx(a.basis.determinant()) or is_zero_approx(b.basis.determinant()):
		return Transform3D(b.basis, at)
	var turn := Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), f))
	return Transform3D(turn * Basis.from_scale(a.basis.get_scale().lerp(b.basis.get_scale(), f)), at)
