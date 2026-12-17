class_name BlightrootCourses
extends RefCounted
## Blightroot Hollow's two jump courses (step 145, plan row 135; GDD 09 "Blightroot Hollow"), built like
## GloamfenCourses: each in its own local space with the origin at the south-west corner of its pool's
## cells, x east, z south (the pool is Rect2(0, -h, w, h)).
##   shaft     the Rot Shaft (south-east, behind the key door): sinking pads and a spore vent up to the
##             halfway ledge, where the shaft valve shuts the vents and brings the root pads up out
##             of the pool: the way down to valve chamber 3, and a return line back to the key door
##             (the vent you rode is dead now, so the way back is another course). Off the start pad,
##             an optional hard course of 3.9-4.3 m hops runs along the north wall to a chest ledge.
##   crossing  the combination room's crossing (north): the bloom plates raise two sinking pads over
##             the channel to valve 2's island.
## Links are added in legs (LEGS names their ranges): the bot walks a leg at a time, and every leg
## after "up" uses pads that start under the pool (`raised = false`) until something raises them.

const D := 0.9
const UP := D + 0.8
const TOP := D + 1.6
const LEDGE := D + 2.4         # the halfway ledge: a vent lift up from D (VENT_LIFT minus margin)

## key -> {cols: [first, last], rows: [first, last]} of the `f` cells in the map.
const SITES := {
	"shaft": {"cols": [27, 35], "rows": [28, 36]},
	"crossing": {"cols": [25, 27], "rows": [5, 7]},
}

## Ramp ends (local): [low, high]. The low end is off the pool, on the bank's floor.
const RAMPS := {
	"shaft": [[Vector3(2.5, 0, -48.4), Vector3(2.5, D, -45.0)], [Vector3(39.5, 0, 4.5), Vector3(39.5, D, 0.0)]],
	"crossing": [[Vector3(-4.0, 0, -7.5), Vector3(0.3, D, -7.5)], [Vector3(18.7, 0, -7.5), Vector3(14.7, D, -7.5)]],
}


static func size_of(key: String) -> Vector2:
	var s: Dictionary = SITES[key]
	return Vector2((s.cols[1] - s.cols[0] + 1) * 5.0, (s.rows[1] - s.rows[0] + 1) * 5.0)


static func build(key: String) -> JumpCourse:
	var c := shaft() if key == "shaft" else crossing()
	var sz := size_of(key)
	c.set_pool(Rect2(0.0, -sz.y, sz.x, sz.y), 0.0)
	c.set_skin("fen")
	for r in RAMPS[key]:
		c.add_ramp(r[0], r[1])
	return c


## The bank-side foot of ramp `i` (local): where a walker lines up to take it straight on.
static func ramp_base(key: String, i: int) -> Vector3:
	var r: Array = RAMPS[key][i]
	var low: Vector3 = r[0]
	var high: Vector3 = r[1]
	return low + (low - high).normalized() * 0.8


static func _p(c: JumpCourse, kind: JumpPlatform.Kind, x: float, y: float, z: float, s := 2.4, sunk := false) -> int:
	var p := JumpPlatform.make(kind, Vector3(x, y, z), Vector2(s, s), y)
	p.raised = not sunk
	return c.add(p)


static func _chain(c: JumpCourse, ids: Array, optional: bool) -> void:
	for i in range(ids.size() - 1):
		c.link(ids[i], ids[i + 1], "jump", optional)


## The leg ranges of `c` (link indices [first, end)), kept on the course as meta "legs".
static func legs(c: JumpCourse) -> Dictionary:
	return c.get_meta("legs", {})


static func _leg(c: JumpCourse, name: String, from: int) -> void:
	var l: Dictionary = c.get_meta("legs", {})
	l[name] = [from, c.links.size()]
	c.set_meta("legs", l)


## The pads that start under the pool (raised by the shaft valve or the plates).
static func sunk_pads(c: JumpCourse) -> Array[JumpPlatform]:
	var out: Array[JumpPlatform] = []
	for p in c.platforms:
		if not p.raised:
			out.append(p)
	return out


static func shaft() -> JumpCourse:
	var c := JumpCourse.new()
	var S := JumpPlatform.Kind.STATIC
	var K := JumpPlatform.Kind.SINKING
	var C := JumpPlatform.Kind.CRUMBLE
	# Up: south off the start, two sinking pads east, a rest pad, the vent, lifted to the ledge.
	var start := _p(c, S, 2.5, D, -43.0, 4.0)
	var p1 := _p(c, S, 2.5, D, -36.5)
	var k2 := _p(c, K, 7.5, D, -36.5)
	var k3 := _p(c, K, 12.0, D, -36.5)
	var rest := _p(c, S, 12.0, D, -31.0, 3.0)
	var vent := _p(c, JumpPlatform.Kind.VENT, 17.5, D, -31.0)
	var ledge := _p(c, S, 22.9, LEDGE, -31.0, 6.0)
	var up_from := c.links.size()
	_chain(c, [start, p1, k2, k3, rest, vent], false)
	c.link(vent, ledge, "lift")
	_leg(c, "up", up_from)
	# The hard course (optional, 3.9-4.3 m hops): out along the north wall to the chest ledge and back.
	# Solid pads: the long hops are the test (a run-up off a crumbling cap can't be made). The climbs
	# come on the shorter hops (3.9 m), the flat ones are the longest (4.2-4.3 m).
	var h1 := _p(c, S, 9.9, D, -43.0)
	var h2 := _p(c, S, 16.2, UP, -42.0)
	var h3 := _p(c, S, 22.9, UP, -43.4)
	var h4 := _p(c, S, 29.2, TOP, -42.0)
	var chest := _p(c, S, 36.7, TOP, -42.5, 4.0)
	var hard_from := c.links.size()
	var hard := [start, h1, h2, h3, h4, chest]
	_chain(c, hard, true)
	_leg(c, "hard", hard_from)
	var back_hard := c.links.size()
	var back := hard.duplicate()
	back.reverse()
	_chain(c, back, true)
	_leg(c, "hard_back", back_hard)
	# Down (the root pads rise when the valve turns): east off the ledge, a turn south, two sinking
	# pads, a rest pad, a cap, and three steps south to the goal pad on valve chamber 3's edge.
	var r7 := _p(c, S, 29.0, UP, -31.0, 2.4, true)
	var k8 := _p(c, K, 29.0, UP, -25.5, 2.4, true)
	var k9 := _p(c, K, 34.0, UP, -25.5, 2.4, true)
	var r10 := _p(c, S, 34.0, D, -19.5, 3.0, true)
	var c11 := _p(c, C, 39.5, D, -19.5, 2.4, true)
	var k12 := _p(c, K, 39.5, D, -14.0, 2.4, true)
	var k13 := _p(c, K, 39.5, D, -8.3, 2.4, true)
	var goal := _p(c, S, 39.5, D, -2.0, 4.0, true)
	var down_from := c.links.size()
	_chain(c, [ledge, r7, k8, k9, r10, c11, k12, k13, goal], false)
	_leg(c, "down", down_from)
	# Back (also risen by the valve; optional so the shape rules read the way there): west along the
	# south wall, up a step, west again, then north up the west wall to the first pad and the start.
	# Every hop works both ways, so the shaft stays crossable either way once the vent is dead.
	var b1 := _p(c, S, 33.0, D, -3.0, 2.4, true)
	var b2 := _p(c, K, 27.5, D, -3.0, 2.4, true)
	var b3 := _p(c, K, 22.0, D, -3.0, 2.4, true)
	var b4 := _p(c, S, 22.0, D, -9.0, 3.0, true)
	var b5 := _p(c, S, 16.0, UP, -9.0, 2.4, true)
	var b6 := _p(c, K, 10.5, UP, -9.0, 2.4, true)
	var b7 := _p(c, S, 5.0, UP, -9.0, 2.4, true)
	var b8 := _p(c, S, 5.0, D, -15.0, 3.0, true)
	var b9 := _p(c, C, 5.0, D, -20.5, 2.4, true)
	var b10 := _p(c, S, 5.0, D, -26.0, 2.4, true)
	var b11 := _p(c, S, 5.0, D, -31.5, 2.4, true)
	var back_from := c.links.size()
	_chain(c, [goal, b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11, p1, start], true)
	_leg(c, "back", back_from)
	c.set_meta("ledge", ledge)
	c.set_meta("chest", chest)
	c.set_meta("vent", vent)
	return c


static func crossing() -> JumpCourse:
	var c := JumpCourse.new()
	var S := JumpPlatform.Kind.STATIC
	var K := JumpPlatform.Kind.SINKING
	var a := _p(c, S, 1.5, D, -7.5)
	var k1 := _p(c, K, 5.9, D, -6.0, 2.4, true)
	var k2 := _p(c, K, 9.8, D, -9.2, 2.4, true)
	var b := _p(c, S, 13.5, D, -7.5)
	_chain(c, [a, k1, k2, b], false)
	_leg(c, "over", 0)
	var back_from := c.links.size()
	_chain(c, [b, k2, k1, a], true)
	_leg(c, "back", back_from)
	return c
