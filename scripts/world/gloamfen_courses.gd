class_name GloamfenCourses
extends RefCounted
## Gloamfen's four jump courses (plan row 129; GDD 09 "Course shape"), each a JumpCourse in its own
## local space: the origin is the south-west corner of its pool's cells, x east, z south (so the pool
## is Rect2(0, -h, w, h)). Copy `JumpCourse.shaped()`'s rules: runs of at most 3, a rest pad, two
## turns, a change of height, gaps that differ. Every route course passes validate() and
## shape_issues() (test_gloamfen). Sizes follow the map's `f` cells (5 m each).
##   lily      Lily Steps (north): static pads, then three sinking pads you cannot stop on, the last
##             turning you back toward the idol. The first course: no enemies.
##   roots     the Root Bridges (west): up three root arches, a drop onto a moving log, a pad, the ledge.
##   caps      the Cap Run (east): crumbling caps in two beats round a rest pad, a spore vent lifting
##             you to the idol ledge.
##   dead      the optional dead-tree course (south-west): 4.2 m hops out to a chest ledge and back.

const D := 0.9
const UP := D + 0.8
const TOP := D + 1.6

## key -> {cols: [first, last], rows: [first, last]} of the `f` cells in the map.
const SITES := {
	"lily": {"cols": [19, 26], "rows": [3, 7]},
	"roots": {"cols": [1, 9], "rows": [16, 19]},
	"caps": {"cols": [38, 45], "rows": [14, 16]},
	"dead": {"cols": [3, 10], "rows": [32, 36]},
}


## Where a walker stands to take the start ramp straight on (local; the bot's approach point).
const RAMP_BASE := {"lily": Vector3(18, 0, 9), "roots": Vector3(6, 0, 9), "caps": Vector3(6, 0, 9), "dead": Vector3(44, 0, -22)}


static func size_of(key: String) -> Vector2:
	var s: Dictionary = SITES[key]
	return Vector2((s.cols[1] - s.cols[0] + 1) * 5.0, (s.rows[1] - s.rows[0] + 1) * 5.0)


static func build(key: String) -> JumpCourse:
	var c: JumpCourse
	match key:
		"lily": c = lily_steps()
		"roots": c = root_bridges()
		"caps": c = cap_run()
		_: c = dead_tree()
	var sz := size_of(key)
	c.set_pool(Rect2(0.0, -sz.y, sz.x, sz.y), 0.0)
	c.set_skin("fen")
	return c


static func _p(c: JumpCourse, kind: JumpPlatform.Kind, x: float, y: float, z: float, s := 2.4, pillar := 1.0) -> int:
	return c.add(JumpPlatform.make(kind, Vector3(x, y, z), Vector2(s, s), pillar))


static func lily_steps() -> JumpCourse:
	var c := JumpCourse.new()
	var S := JumpPlatform.Kind.STATIC
	var K := JumpPlatform.Kind.SINKING
	# Axis-aligned hops (the bot jumps them cleanly): north, west, north (a step up to the rest pad),
	# west, then three sinking pads you cannot stop on - north, east - and a last hop north to the idol's ledge.
	var start := _p(c, S, 18.0, D, -1.5, 4.0, D)
	var a := _p(c, S, 18.0, D, -6.5)
	var b := _p(c, S, 13.6, D, -6.5)
	var rest := _p(c, S, 13.6, UP, -11.2, 3.0, UP)
	var s1 := _p(c, K, 8.6, D, -11.2, 3.0)
	var s2 := _p(c, K, 8.6, D, -17.2, 3.0)
	var s3 := _p(c, K, 14.2, D, -17.2, 3.0)
	var goal := _p(c, S, 14.2, D, -23.2, 4.0, D)
	for pair in [[start, a], [a, b], [b, rest], [rest, s1], [s1, s2], [s2, s3], [s3, goal]]:
		c.link(pair[0], pair[1])
	c.add_ramp(Vector3(18, 0, 5), Vector3(18, D, 0.5))
	c.add_ramp(Vector3(14.2, 0, -30), Vector3(14.2, D, -25.2))
	return c


static func root_bridges() -> JumpCourse:
	var c := JumpCourse.new()
	var S := JumpPlatform.Kind.STATIC
	var start := _p(c, S, 6.0, D, -1.5, 4.0, D)
	var a1 := _p(c, S, 6.0, UP, -5.7, 2.4, UP)
	var a2 := _p(c, S, 6.0, UP + 0.8, -9.6, 2.4, UP + 0.8)
	var a3 := _p(c, S, 11.5, UP + 0.8, -9.6, 3.0, UP + 0.8)
	var trunk := c.add(JumpPlatform.make_log(Vector3(16.0, 0.7, -9.6), Vector3(24.0, 0.7, -9.6), Vector2(2.4, 2.4)))
	var pad := _p(c, S, 24.0, D, -14.4, 3.0)
	var goal := _p(c, S, 24.0, D, -20.5, 4.0, D)
	for pair in [[start, a1], [a1, a2], [a2, a3], [a3, trunk], [trunk, pad], [pad, goal]]:
		c.link(pair[0], pair[1])
	c.add_ramp(Vector3(6, 0, 5), Vector3(6, D, 0.5))
	c.add_ramp(Vector3(24, 0, -26), Vector3(24, D, -22.5))
	return c


static func cap_run() -> JumpCourse:
	var c := JumpCourse.new()
	var S := JumpPlatform.Kind.STATIC
	var X := JumpPlatform.Kind.CRUMBLE
	var start := _p(c, S, 6.0, D, -1.5, 4.0, D)
	var c1 := _p(c, X, 10.5, D, -5.5)
	var c2 := _p(c, X, 15.5, D, -9.5)
	var rest := _p(c, S, 20.5, D, -6.5, 3.0)
	var c3 := _p(c, X, 25.5, D, -3.5)
	var c4 := _p(c, X, 30.5, D, -7.5)
	var vent := _p(c, JumpPlatform.Kind.VENT, 34.5, D, -11.0)
	var high := c.add(JumpPlatform.make(S, Vector3(35.0, TOP, -14.6), Vector2(4, 4), TOP))
	for pair in [[start, c1], [c1, c2], [c2, rest], [rest, c3], [c3, c4], [c4, vent]]:
		c.link(pair[0], pair[1])
	c.link(vent, high, "lift")
	c.add_ramp(Vector3(6, 0, 5), Vector3(6, D, 0.5))
	return c


## All optional (4.2 m hops): out to the chest ledge, and back the same way (the bot walks links
## in order, so the way back is linked too).
static func dead_tree() -> JumpCourse:
	var c := JumpCourse.new()
	var S := JumpPlatform.Kind.STATIC
	var pts := [Vector2(38.0, -22.0), Vector2(30.6, -22.0), Vector2(30.6, -15.4), Vector2(24.0, -15.4),
		Vector2(24.0, -8.8), Vector2(17.4, -8.8), Vector2(17.4, -2.2), Vector2(12.0, 3.5)]
	var ids: Array[int] = []
	for i in pts.size():
		var big := i == 0 or i == pts.size() - 1
		ids.append(_p(c, S, pts[i].x, D, pts[i].y, 4.0 if big else 2.4, D))
	for i in range(ids.size() - 1):
		c.link(ids[i], ids[i + 1], "jump", true)
	for i in range(ids.size() - 1, 0, -1):
		c.link(ids[i], ids[i - 1], "jump", true)
	c.add_ramp(Vector3(44.5, 0, -22), Vector3(40, D, -22))
	c.add_ramp(Vector3(12, 0, 9), Vector3(12, D, 5.5))
	return c
