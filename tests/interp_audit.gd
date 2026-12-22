class_name InterpAudit
extends RefCounted
## Finds every drawn node moved in the wrong kind of frame, which Godot only samples ("[Physics interpolation] ...
## (possibly benign)", a few a run). Run a bot with INTERP_AUDIT=1: it prints one AUDIT line per script and node,
## the most frequent first.
##   moved    interpolation on, moved outside a physics tick (_process, a tween): it is drawn between its last two
##            physics poses, so it stutters or smears. Turn interpolation off where it is made.
##   stepped  interpolation off, moved only by a physics tick (carried by a body): it is drawn at the raw 60 Hz step
##            and judders against the smooth camera. Turn interpolation on, or hang it on the body's DrawnFrame.
##   adrift   a body drawn more than a snap's distance from where it is
##   added    interpolation on, moved outside a tick on the frame it appeared (nothing to see: a new node is reset)

const EVERY := 5   # looks at every 5th frame: enough to catch whatever moves for a quarter of a second

var tree: SceneTree
var _drawn := {}     # nodes with interpolation on: instance id -> global transform as the frame's _process began
var _ticked := {}    # nodes with it off: the same as the physics tick began
var _carried := {}   # those the tick moved: where it left them
var _found := {}
var _frame := 0
var _placed := false   # no tick has run since the frame's _process placed the drawn frames


func _init(t: SceneTree) -> void:
	tree = t
	tree.process_frame.connect(_process_begins)
	tree.physics_frame.connect(_tick_begins)   # the frame's _process, timers and tweens are over by the next tick


func _nodes(interpolated: bool) -> Array:
	return tree.root.find_children("*", "VisualInstance3D", true, false).filter(func(n: VisualInstance3D) -> bool:
		return n.is_visible_in_tree() and n.is_physics_interpolated_and_enabled() == interpolated)


func _process_begins() -> void:
	_check_drawn()   # (no tick ran since)
	if not _ticked.is_empty():
		for n in _nodes(false):
			var id: int = n.get_instance_id()
			if _ticked.has(id) and not (_ticked[id] as Transform3D).is_equal_approx(n.global_transform) and not _smoothed(n):
				_carried[id] = n.global_transform
		_ticked.clear()
	_placed = true
	_frame += 1
	if _frame % EVERY == 0 and not tree.paused:
		for n in _nodes(true):
			_drawn[n.get_instance_id()] = n.global_transform


func _tick_begins() -> void:
	_check_drawn()
	if _placed and _frame % EVERY == 2:
		for c in tree.root.find_children("*", "CharacterBody3D", true, false):
			if c is Combatant and c.is_visible_in_tree() and c.drawn().global_position.distance_to(c.global_position) > Tuning.VISUAL_SNAP_DIST:
				_note("adrift", c)
	_placed = false
	for id in _carried:
		var n := instance_from_id(id) as VisualInstance3D
		if n != null and n.is_inside_tree() and (_carried[id] as Transform3D).is_equal_approx(n.global_transform):
			_note("stepped", n)
	_carried.clear()
	if _ticked.is_empty() and _frame % EVERY == 1 and not tree.paused:
		for n in _nodes(false):
			_ticked[n.get_instance_id()] = n.global_transform


func _check_drawn() -> void:
	if _drawn.is_empty():
		return
	for n in _nodes(true):
		var id: int = n.get_instance_id()
		if not _drawn.has(id):
			_note("added", n)
		elif not (_drawn[id] as Transform3D).is_equal_approx(n.global_transform) and not _on_platform(n):
			_note("moved", n)
	_drawn.clear()


## A moving platform's step is applied as the tick starts, just before physics_frame.
func _on_platform(n: Node) -> bool:
	while n != null and not n is AnimatableBody3D:
		n = n.get_parent()
	return n != null


func _smoothed(n: Node) -> bool:
	var up := n.get_parent()
	while up != null:
		if up is DrawnFrame:
			return true
		up = up.get_parent()
	return false


func _note(what: String, n: Node) -> void:
	var path: Array[String] = []
	var up := n
	while up != null and up != tree.root:
		var s := up.get_script() as Script
		if s != null:
			path.push_front(s.resource_path.get_file())
			break
		path.push_front(up.get_class() if String(up.name).begins_with("@") else String(up.name))
		up = up.get_parent()
	var key := "%s %s" % [what, "/".join(path)]
	_found[key] = int(_found.get(key, 0)) + 1


func report() -> void:
	var keys := _found.keys()
	keys.sort_custom(func(a, b): return _found[a] > _found[b])
	for k in keys:
		print("AUDIT %d x %s" % [_found[k], k])
