class_name FallReturn
extends RefCounted
## One way back from every fall in region 4 (step 386): a cloud gap, a faded moonlight bridge, the Sovereign's broken floor.
## Each used to teleport you on a hard cut, and a bridge could put you back on itself (or on the next span) after it had gone,
## so one fall became several. Now the ground a fall returns you to is always ground that stays: `stays` refuses a moonlight
## span, `inward` steps you off the very edge you left, and `put` clears every scrap of momentum and covers the cut with a short
## veil of cloud that thins as the camera settles. What the fall costs is still the hazard's own business.

const SPANS := &"moon_spans"       # MoonHazard bridges join it: ground that comes and goes
const STEP_IN := 0.6               # metres back from the edge
const VEIL := Color(0.62, 0.7, 0.86)
const VEIL_HOLD := 0.08
const VEIL_OUT := 0.38


## Whether the ground at `feet` is there to stay: not a moonlight span (solid this moment or not).
static func stays(tree: SceneTree, feet: Vector3) -> bool:
	if tree == null:
		return true
	for s in tree.get_nodes_in_group(SPANS):
		if s is Node3D and s.has_method("covers") and s.covers(feet):
			return false
	return true


## `at` moved STEP_IN m away from the hole `hole` (world x, z): straight out over the side it is nearest to.
static func inward(at: Vector3, hole: Rect2) -> Vector3:
	var q := Vector2(clampf(at.x, hole.position.x, hole.end.x), clampf(at.z, hole.position.y, hole.end.y))
	var out := Vector2(at.x, at.z) - q
	if out.length() < 0.01:
		return at   # inside the rect (an isle in the cloud sea): it knows no side to step to
	out = out.normalized() * STEP_IN
	return at + Vector3(out.x, 0.0, out.y)


## The end of a span (its long side) nearest to `feet`, a metre past it: where a fall goes when no safe ground is known.
static func span_end(hole: Rect2, feet: Vector3, y: float) -> Vector3:
	var c := hole.get_center()
	if hole.size.x >= hole.size.y:
		var side := -1.0 if feet.x <= c.x else 1.0
		return Vector3(c.x + side * (hole.size.x * 0.5 + 1.0), y, c.y)
	var s := -1.0 if feet.z <= c.y else 1.0
	return Vector3(c.x, y, c.y + s * (hole.size.y * 0.5 + 1.0))


## Puts `p` on `at` with nothing left of the fall, behind a short veil.
static func put(p: PlayerController, at: Vector3) -> void:
	p.set_down(at + Vector3(0, 0.1, 0))
	if p.is_inside_tree():
		_veil(p.get_tree())


static func _veil(tree: SceneTree) -> void:
	if DisplayServer.get_name() == "headless" or tree.root == null:
		return
	var layer := CanvasLayer.new()
	layer.layer = 40
	var rect := ColorRect.new()
	rect.color = VEIL
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
	tree.root.add_child(layer)
	var tw := layer.create_tween()
	tw.tween_interval(VEIL_HOLD)
	tw.tween_property(rect, "color:a", 0.0, VEIL_OUT).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(layer.queue_free)
