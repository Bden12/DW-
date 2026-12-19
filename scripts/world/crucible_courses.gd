class_name CrucibleCourses
extends RefCounted
## The Crucible's jump course (step 244, plan row R3-14; PLAN-region3 "Lasers and jumping combined", rung 6): the Reactor
## Climb, from the reactor lobby's north door over the reactor's coolant pit to the generator gantry. Local space as the
## Grounds' courses: the origin is the south-west corner of the pool's `f` cells, x east, z south (the pool is
## Rect2(0, -h, w, h)); the pit is coolant (a fall costs 6% HP and a Chill stack).
##   beats  1 a failing grate under a tall laser gate (time the hop), 2 a launch pad to the upper deck, 3 two failing
##          grates under a tall half-sweeper's arc (keep moving, or fall), 4 a cargo rail north, with a second gate on
##          Hard only, 5 a step pad and the goal pad on the gantry's bank.
## Low beams never reach a platform (their height is absolute, 0.5 m), so every laser here is tall (`LaserHazard.TALL_H`).

const D := 0.9
const UP := D + 0.8

## key -> {cols: [first, last], rows: [first, last]} of the `f` cells in the map.
const SITES := {"climb": {"cols": [39, 43], "rows": [12, 18]}}
## Ramp ends (local): [low, high]. The low end is off the pool, on the bank's floor.
const RAMPS := {"climb": [[Vector3(7.5, 0, 4.5), Vector3(7.5, D, 0.0)], [Vector3(12.5, 0, -41.5), Vector3(12.5, UP, -34.9)]]}
## Lasers over the course (local): [kind, x, z, extra]. Gates are 5 m beams across the hop; "B" is Hard only.
const GATE_A := Vector3(5.0, 0, -9.7)      # heading 0: a beam along x across the grate -> rest hop
const GATE_B := Vector3(19.3, 0, -35.7)    # heading PI/2: a beam along z across the rail -> step hop
const SWEEPER_AT := Vector3(15.1, 0, -23.0)


static func size_of(key: String) -> Vector2:
	var s: Dictionary = SITES[key]
	return Vector2((s.cols[1] - s.cols[0] + 1) * 5.0, (s.rows[1] - s.rows[0] + 1) * 5.0)


static func build(key: String) -> JumpCourse:
	var c := climb()
	var sz := size_of(key)
	c.set_pool(Rect2(0.0, -sz.y, sz.x, sz.y), 0.0, "coolant")
	for r in RAMPS[key]:
		c.add_ramp(r[0], r[1])
	return c


## The bank-side foot of ramp `i` (local): where a walker lines up to take it straight on.
static func ramp_base(key: String, i: int) -> Vector3:
	var r: Array = RAMPS[key][i]
	var low: Vector3 = r[0]
	var high: Vector3 = r[1]
	return low + (low - high).normalized() * 0.8


static func climb() -> JumpCourse:
	var c := JumpCourse.new()
	var P := JumpPlatform.Kind
	var a0 := c.add(JumpPlatform.make(P.STATIC, Vector3(7.5, D, -2.0), Vector2(4, 4), D))
	var g1 := c.add(JumpPlatform.make(P.GRATE, Vector3(7.5, D, -7.2)))
	var r1 := c.add(JumpPlatform.make(P.STATIC, Vector3(7.5, D, -12.6), Vector2(3, 3), D))
	var pad := c.add(JumpPlatform.make(P.LAUNCH, Vector3(11.5, D, -15.6), Vector2(2.4, 2.4), D))
	var deck := c.add(JumpPlatform.make(P.STATIC, Vector3(8.0, UP, -26.0), Vector2(3, 3), UP))
	var g2 := c.add(JumpPlatform.make(P.GRATE, Vector3(12.9, UP, -26.0)))
	var g3 := c.add(JumpPlatform.make(P.GRATE, Vector3(17.3, UP, -26.0)))
	var r2 := c.add(JumpPlatform.make(P.STATIC, Vector3(21.7, UP, -26.0), Vector2(3, 3), UP))
	var rail := c.add(JumpPlatform.make_rail(Vector3(21.7, UP, -29.4), Vector3(21.7, UP, -33.0)))
	var step := c.add(JumpPlatform.make(P.STATIC, Vector3(17.2, UP, -33.2), Vector2(2.4, 2.4), UP))
	var goal := c.add(JumpPlatform.make(P.STATIC, Vector3(12.5, UP, -33.2), Vector2(3.6, 3.6), UP))
	c.link(a0, g1)
	c.link(g1, r1)
	c.link(r1, pad)
	c.link(pad, deck, "launch")
	c.link(deck, g2)
	c.link(g2, g3)
	c.link(g3, r2)
	c.link(r2, rail)
	c.link(rail, step)
	c.link(step, goal)
	c.set_meta("goal", goal)
	return c
