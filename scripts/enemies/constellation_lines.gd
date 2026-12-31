class_name ConstellationLines
extends BossMove
## Constellation Lines (step 331, plan row R4-20): the Astrarch's second signature move, a kit move the Zenith Sovereign
## borrows. It links star nodes (`node_points`, a Callable giving their positions now; `pairs` index them) and the lines go
## live `at_once` at a time in sequence: each group is warned in red for RK_LINES_WARN s (the next group's warning overlaps
## the one before it being live), lives RK_LINES_LIVE s, and is gone. The group's lines are frozen where they were when its
## warning began, so a node on the move never changes a line that is already drawn. Groups alternate low (RK_LINES_LOW_H high:
## jump it, the feet RK_LINES_CLEAR above the floor) and tall (stand off it); the first is low. No opening of its own.
## Thunder. Its pacing is its warnings, so a boss's `speed` never shortens it.

var node_points := Callable()
var pairs: Array = [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 0], [0, 3]]
var at_once := Tuning.AS_LINES_AT_ONCE
var width := Tuning.RK_LINES_WIDTH
var first_low := true    # false: the first group is tall (the Astrarch's room, step 666)
var groups: Array = []   # [{segs: [[a, b]...], low: bool, state: 0 idle / 1 warned / 2 live / 3 gone, warn: [...], live: [...]}]
var _count := 0


func _init() -> void:
	id = "constellation_lines"
	element = Enums.Element.THUNDER
	moves_body = false
	tell_time = Tuning.RK_LINES_WARN
	blow = Tuning.RK_LINES_BLOW


func _step() -> float:
	return Tuning.RK_LINES_LIVE + Tuning.RK_LINES_GAP


func _aim() -> void:
	groups.clear()
	var n := pairs.size()
	_count = int(ceil(n / float(maxi(at_once, 1))))
	for g in _count:
		groups.append({"idx": g, "low": (g % 2 == 0) == first_low, "state": 0, "segs": [], "warn": [], "live": []})
	active_time = _count * _step() - Tuning.RK_LINES_GAP
	_freeze(0)


## The group's lines where the nodes are now (frozen for its warning and its live time).
func _freeze(g: int) -> void:
	var pts: Array = node_points.call() if node_points.is_valid() else []
	var grp: Dictionary = groups[g]
	grp.segs.clear()
	for i in range(g * at_once, mini((g + 1) * at_once, pairs.size())):
		var pr: Array = pairs[i]
		if pr[0] < pts.size() and pr[1] < pts.size():
			var a: Vector3 = pts[pr[0]]
			var b: Vector3 = pts[pr[1]]
			grp.segs.append([Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z)])
	grp.state = 1


func _warn(g: int, left: float) -> void:
	if not _in_tree():
		return
	for sg in groups[g].segs:
		var d: Vector3 = sg[1] - sg[0]
		if d.length() > 0.1:
			var t := AttackTelegraph.line(host.move_parent(), sg[0], d.normalized(), d.length(), width, left)
			groups[g].warn.append(t)
			_decal(t)


func _draw_tell() -> void:
	_warn(0, tell_time)


func _tell_sound() -> void:
	if _in_tree():
		Sfx.play("shock_hum", host.move_origin() + Vector3(0, 2, 0), 0.0, 1.2)


func _go_live(g: int) -> void:
	var grp: Dictionary = groups[g]
	grp.state = 2
	_hit = {}
	if not _in_tree():
		return
	var h := Tuning.RK_LINES_LOW_H if grp.low else LaserHazard.TALL_H
	for sg in grp.segs:
		var d: Vector3 = sg[1] - sg[0]
		if d.length() < 0.1:
			continue
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(width, h, d.length())
		m.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(GroundFx.DANGER, 0.7)   # live = red, as on every line in the Star set (step 386)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.material_override = mat
		host.move_parent().add_child(m)
		m.look_at_from_position((sg[0] + sg[1]) * 0.5 + Vector3(0, h * 0.5, 0), sg[1] + Vector3(0, h * 0.5, 0), Vector3.UP)
		grp.live.append(m)
		_decal(m)
	if grp.segs.is_empty():
		return   # its nodes were gone when it was warned: nothing to light
	Sfx.play("constellation_zap", (grp.segs[0][0] + grp.segs[0][1]) * 0.5, 0.0, 1.1)


func _end_group(g: int) -> void:
	var grp: Dictionary = groups[g]
	grp.state = 3
	for m in grp.live:
		if is_instance_valid(m):
			m.queue_free()
	grp.live.clear()


## Line `i` of `pairs` goes dark, warned or live. Only for a run of one group (the Astrarch's room).
func break_line(i: int) -> void:
	pairs.remove_at(i)
	for list in [groups[0].warn, groups[0].live]:
		if i < list.size():
			if is_instance_valid(list[i]):
				list[i].queue_free()
			list.remove_at(i)
	if i < groups[0].segs.size():
		groups[0].segs.remove_at(i)


func _tick_active(_k: float) -> void:
	for g in _count:
		var grp: Dictionary = groups[g]
		var live_at := g * _step()
		if grp.state == 0 and _t >= live_at - Tuning.RK_LINES_WARN:
			_freeze(g)
			_warn(g, maxf(live_at - _t, 0.05))
		if grp.state == 1 and _t >= live_at:
			_go_live(g)
		if grp.state == 2 and _t >= live_at + Tuning.RK_LINES_LIVE:
			_end_group(g)


func hits(point: Vector3, margin: float = 0.0) -> bool:
	if beat != Beat.ACTIVE:
		return false
	for grp in groups:
		if grp.state != 2:
			continue
		if grp.low and point.y >= Tuning.RK_LINES_CLEAR:
			continue
		for sg in grp.segs:
			if _seg_dist(point, sg[0], sg[1]) <= width * 0.5 + margin:
				return true
	return false


func cancel() -> void:
	for g in groups:
		for m in g.live:
			if is_instance_valid(m):
				m.queue_free()
	super.cancel()


func _active_len() -> float:
	return active_time


static func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var q := Vector3(p.x, 0, p.z)
	var ab := b - a
	var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return q.distance_to(a + ab * t)
