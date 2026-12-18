class_name AetherworksCourses
extends RefCounted
## The Grounds' two jump courses (plan row R3-08, step 226; movement kit 2, GDD 09 "Course shape"). Each is a
## JumpCourse in its own local space: the origin is the south-west corner of its pool's `f` cells, x east,
## z south (the pool is Rect2(0, -h, w, h)). Both pools are coolant (a fall costs 6% HP and a Chill stack).
##   crane   the Cargo Dock crane (the first course, no enemies): the model course of movement kit 2, "the
##           machine carries you": a failing grate, a launch pad to a high deck, a cargo rail to a switch
##           pad that powers the gantry, a grav lift to the chest deck; a long ramp walks you down again.
##   yard    the Reactor Yard's cooling pond (optional, a chest at the far side): a failing grate, a rest
##           pad, a rail platform ferrying you north across the pond, a step up, then back down to the
##           east bank.

const D := 0.9
const UP := D + 0.8
const HI := D + 2.2

## key -> {cols: [first, last], rows: [first, last]} of the `f` cells in the map.
const SITES := {
	"crane": {"cols": [28, 31], "rows": [41, 44]},
	"yard": {"cols": [43, 46], "rows": [26, 30]},
}
## Where a walker stands to take the start ramp straight on (local; the bot's approach point).
const RAMP_BASE := {"crane": Vector3(-6.5, 0, 0), "yard": Vector3(-6.5, 0, -2)}


static func size_of(key: String) -> Vector2:
	var s: Dictionary = SITES[key]
	return Vector2((s.cols[1] - s.cols[0] + 1) * 5.0, (s.rows[1] - s.rows[0] + 1) * 5.0)


static func build(key: String) -> JumpCourse:
	var c: JumpCourse = crane() if key == "crane" else yard()
	var sz := size_of(key)
	c.set_pool(Rect2(0.0, -sz.y, sz.x, sz.y), 0.0, "coolant")
	return c


static func crane() -> JumpCourse:
	var c := JumpCourse.new()
	var P := JumpPlatform.Kind
	var start := c.add(JumpPlatform.make(P.STATIC, Vector3(0, D, 0), Vector2(4, 4), D))
	var grate := c.add(JumpPlatform.make(P.GRATE, Vector3(4.4, D, 0)))
	var rest := c.add(JumpPlatform.make(P.STATIC, Vector3(7.9, D, 0), Vector2(3, 3), D))
	var pad := c.add(JumpPlatform.make(P.LAUNCH, Vector3(7.9, D, -4.0), Vector2(2.4, 2.4), D))
	var deck := c.add(JumpPlatform.make(P.STATIC, Vector3(8.4, HI, -14.0), Vector2(3, 3), HI))
	var rail := c.add(JumpPlatform.make_rail(Vector3(13.5, HI, -12.5), Vector3(13.5, HI, -16.0)))
	var sw := c.add(JumpPlatform.make(P.STATIC, Vector3(18.4, HI, -14.2), Vector2(3, 3), HI))
	c.platforms[sw].powers = "gantry"
	var gantry := c.add(JumpPlatform.make_gantry(Vector3(18.4, HI, -10.3), Vector3(18.4, HI - 0.2, -15.1), Vector2(2.4, 4.8), "gantry"))
	var lift := c.add(JumpPlatform.make(P.GRAV, Vector3(18.4, HI, -5.4)))
	var goal := c.add(JumpPlatform.make(P.STATIC, Vector3(18.4, HI + 2.5, -1.5), Vector2(3, 3), HI + 2.5))
	c.link(start, grate)
	c.link(grate, rest)
	c.link(rest, pad)
	c.link(pad, deck, "launch")
	c.link(deck, rail)
	c.link(rail, sw)
	c.link(sw, gantry)
	c.link(gantry, lift)
	c.link(lift, goal, "lift")
	c.add_ramp(Vector3(-6.5, 0, 0), Vector3(-2.0, D, 0))
	# Down again: the goal deck's long ramp south to the Dock floor (the map keeps those cells open).
	c.add_ramp(Vector3(18.4, 0, 15.0), Vector3(18.4, HI + 2.5, 0.2))
	return c


static func yard() -> JumpCourse:
	var c := JumpCourse.new()
	var P := JumpPlatform.Kind
	var start := c.add(JumpPlatform.make(P.STATIC, Vector3(0, D, -2), Vector2(4, 4), D))
	var grate := c.add(JumpPlatform.make(P.GRATE, Vector3(4.4, D, -2)))
	var rest := c.add(JumpPlatform.make(P.STATIC, Vector3(8.4, D, -5.8), Vector2(3, 3), D))
	var rail := c.add(JumpPlatform.make_rail(Vector3(12.8, D, -8.5), Vector3(12.8, D, -18.5)))
	var deck := c.add(JumpPlatform.make(P.STATIC, Vector3(12.8, D, -23.0), Vector2(3, 3), D))
	var step := c.add(JumpPlatform.make(P.STATIC, Vector3(17.6, UP, -22.6), Vector2(2.4, 2.4), UP))
	var down := c.add(JumpPlatform.make(P.STATIC, Vector3(18.0, D, -17.4), Vector2(3, 3), D))
	var goal := c.add(JumpPlatform.make(P.STATIC, Vector3(18.4, D, -12.2), Vector2(3.6, 3.6), D))
	c.link(start, grate)
	c.link(grate, rest)
	c.link(rest, rail)
	c.link(rail, deck)
	c.link(deck, step)
	c.link(step, down)
	c.link(down, goal)
	c.add_ramp(Vector3(-6.5, 0, -2), Vector3(-2.0, D, -2))
	c.add_ramp(Vector3(24.5, 0, -12.2), Vector3(20.2, D, -12.2))
	return c
