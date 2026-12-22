class_name JumpCourse
extends Node3D
## A jump course (step 124; GDD 09 Jump courses): platforms (JumpPlatform) over a pool that is the
## fall volume, the links between them (the jumps the course asks for), the takeoff and landing
## marks the bot uses, and a validator that holds every link to the sizing rules (Tuning "Jump
## courses"). Falling in costs Tuning.FALL_HP_SHARE of max HP (never below 1) and, above
## FALL_POISON_FLOOR, a Poison stack; after a short fade you are back on the last safe pad you
## stood on (a STATIC platform: never a cap that may be gone or a pad that may be under).
## Falls are a height test (inside the pool, feet below pool_y + FALL_MARGIN), not an Area3D, so a
## fast fall cannot tunnel through and a sunk pad needs nothing extra.
## The course node is placed unrotated; platforms are its children, in its local space.

const FALL_MARGIN := 0.3
const FALL_FADE := 0.3
const WATER_LEVEL := 0.28
## A vent link's ledge may stand at most this far under the lift (the capsule needs to clear it).
const LIFT_MARGIN := 0.4
const LIFT_REACH := 1.5
## Dark murky water, far from any grass green, so the drop reads from the high camera.
const WATER := Color(0.05, 0.07, 0.06)
const WATER_SHALLOW := Color(0.13, 0.15, 0.09)
## Region 3 fall volumes (step 217): coolant is a cold teal sump (Chill instead of Poison), a cargo pit is
## near black. Neither is aether blue: blue means safe.
const COOLANT := Color(0.04, 0.17, 0.2)
const COOLANT_SHALLOW := Color(0.14, 0.34, 0.36)
const PIT := Color(0.02, 0.02, 0.03)

var platforms: Array[JumpPlatform] = []
var links: Array[Dictionary] = []          # {from, to, kind: "jump" | "lift", optional}
var pool := Rect2()                         # local XZ
## A course inside a MoonHazard low-gravity zone: its landings are `low_gravity` times deeper (the longer hang
## carries a jump further), the gap and rise caps stay (the apex is unchanged).
var low_gravity := 1.0
var pool_y := 0.0                           # local height of the pool bed
var fall_kind := "water"                    # "water" (Poison), "coolant" (Chill) or "pit" (nothing): what a fall adds
var falls := 0
## Step 271 (rift pocket): >= 0 means a fall always returns to that platform (the pads behind you are gone).
var safe_fixed := -1
## Emitted after a fallen player is put back (`return_player`).
signal fell(p)
var safe := {}                              # player instance id -> index of the last safe platform
var _returning := {}                        # player instance id -> seconds of fade left
var _who = null                             # tests: the bodies to check instead of "players"


var _ramps: Array[MeshInstance3D] = []


func _ready() -> void:
	add_to_group("jump_courses")


## A region's look for the course (JumpPlatform.skin): "fen" makes the pads lily pads and each ramp
## a mossy log laid up the slope. Collision is unchanged. Call before the course enters the tree.
func set_skin(s: String) -> void:
	for p in platforms:
		p.skin = s
	if s != "fen":
		return
	for m in _ramps:
		var length := (m.mesh as BoxMesh).size.z
		var w := (m.mesh as BoxMesh).size.x
		var trunk := CylinderMesh.new()
		trunk.top_radius = w * 0.5
		trunk.bottom_radius = w * 0.5
		trunk.height = length
		trunk.radial_segments = 9
		m.mesh = trunk
		m.material_override = EnvMaterials.bark(JumpPlatform.WOOD.darkened(0.2))
		m.rotation.x = PI / 2
		m.scale = Vector3(1.0, 1.0, 0.32)   # squashed so the top reads flat enough to walk
		m.position.y = -w * 0.5 * 0.32 + 0.15


## Adds a platform (positions are local to the course) and returns its index.
func add(p: JumpPlatform) -> int:
	platforms.append(p)
	add_child(p)
	if p.kind == JumpPlatform.Kind.RAIL:
		_add_track(p)
	return platforms.size() - 1


## The rail's track under a RAIL platform's whole run (it stays put while the platform moves).
func _add_track(p: JumpPlatform) -> void:
	var run := p.end_b - p._home
	var length := Vector2(run.x, run.z).length()
	var beam := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.3, 0.12, length + p.size.z)
	beam.mesh = bm
	beam.material_override = EnvMaterials.flat(JumpPlatform.ALLOY_DARK)
	beam.position = (p._home + p.end_b) * 0.5 + Vector3(0, -0.45, 0)
	beam.rotation.y = atan2(run.x, run.z)
	add_child(beam)


## A power group on or off (a switch pad, later a relay or breaker): rails and gantries that name it follow.
func set_power(group: String, on: bool) -> void:
	for p in platforms:
		if p.power_group == group:
			p.set_powered(on)


func link(a: int, b: int, kind: String = "jump", optional: bool = false) -> void:
	if kind == "launch":
		platforms[a].target = platforms[b]._home
	links.append({"from": a, "to": b, "kind": kind, "optional": optional})


## A walkable ramp (local): from `low` on the ground up to `high` (a ledge's edge), `width` wide.
func add_ramp(low: Vector3, high: Vector3, width: float = 2.4) -> void:
	var body := StaticBody3D.new()
	var run := high - low
	var length := run.length()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, 0.3, length)
	shape.shape = box
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box.size
	mesh.mesh = bm
	mesh.material_override = EnvMaterials.flat(JumpPlatform.STONE.darkened(0.1))
	body.add_child(mesh)
	_ramps.append(mesh)
	add_child(body)
	body.position = (low + high) * 0.5 + Vector3(0, -0.15, 0)
	body.look_at_from_position(body.position, body.position + run, Vector3.UP)


## The teaching course (the gallery's catalogue; placed courses copy `shaped()` instead): every
## platform kind in the taught order along +X, over one pool. Start ledge -> static pad ->
## sinking pad -> moving log -> crumbling cap -> rest pad -> spore vent -> high ledge (drop off
## its far side to leave). The ramp up to the start ledge is on the -X side.
static func teaching() -> JumpCourse:
	var c := JumpCourse.new()
	const D := 0.9
	var start := c.add(JumpPlatform.make(JumpPlatform.Kind.STATIC, Vector3(0, D, 0), Vector2(4, 4), D))
	var pad := c.add(JumpPlatform.make(JumpPlatform.Kind.STATIC, Vector3(5.7, D, 0)))
	var sink := c.add(JumpPlatform.make(JumpPlatform.Kind.SINKING, Vector3(10.6, D, 0)))
	var trunk := c.add(JumpPlatform.make_log(Vector3(15.5, 0.7, -2.0), Vector3(15.5, 0.7, 2.0), Vector2(2.4, 2.4)))
	var cap := c.add(JumpPlatform.make(JumpPlatform.Kind.CRUMBLE, Vector3(20.4, D, 0)))
	var rest := c.add(JumpPlatform.make(JumpPlatform.Kind.STATIC, Vector3(25.3, D, 0)))
	var vent := c.add(JumpPlatform.make(JumpPlatform.Kind.VENT, Vector3(29.7, D, 0)))
	var high := c.add(JumpPlatform.make(JumpPlatform.Kind.STATIC, Vector3(33.7, D + 2.5, 0), Vector2(4, 4), D + 2.5))
	c.link(start, pad)
	c.link(pad, sink)
	c.link(sink, trunk)
	c.link(trunk, cap)
	c.link(cap, rest)
	c.link(rest, vent)
	c.link(vent, high, "lift")
	c.set_pool(Rect2(2.0, -4.5, 29.7, 9.0))
	c.add_ramp(Vector3(-6.5, 0, 0), Vector3(-2.0, D, 0))
	return c



## A model course for the shape rules (GDD 09 "Course shape"; the gallery's `shaped` mode): one
## idea, sinking pads, in four beats, along a path that turns and climbs. Introduce: an easy
## 1.6 m hop to a static pad. Develop: two sinking pads heading off to the side (keep moving),
## then a step up to a rest pad. Twist: a crumbling cap, then the longest gap of the course,
## dropping onto a sinking pad. Conclude: an easy turn onto the goal ledge. An optional 4.2 m
## jump off the rest pad leads to a side pad (a chest's spot, seen from the start) and back.
static func shaped() -> JumpCourse:
	var c := JumpCourse.new()
	const D := 0.9
	const UP := D + 0.8
	var start := c.add(JumpPlatform.make(JumpPlatform.Kind.STATIC, Vector3(0, D, 0), Vector2(4, 4), D))
	var pad := c.add(JumpPlatform.make(JumpPlatform.Kind.STATIC, Vector3(4.8, D, 0)))
	var sink_a := c.add(JumpPlatform.make(JumpPlatform.Kind.SINKING, Vector3(5.4, D, -4.6)))
	var sink_b := c.add(JumpPlatform.make(JumpPlatform.Kind.SINKING, Vector3(4.6, D, -9.6)))
	var rest := c.add(JumpPlatform.make(JumpPlatform.Kind.STATIC, Vector3(9.3, UP, -10.6), Vector2(3, 3), UP))
	var side := c.add(JumpPlatform.make(JumpPlatform.Kind.STATIC, Vector3(9.3, UP, -17.5), Vector2(2.4, 2.4), UP))
	var cap := c.add(JumpPlatform.make(JumpPlatform.Kind.CRUMBLE, Vector3(14.4, UP, -9.8)))
	var sink_c := c.add(JumpPlatform.make(JumpPlatform.Kind.SINKING, Vector3(19.6, 0.7, -10.6)))
	var goal := c.add(JumpPlatform.make(JumpPlatform.Kind.STATIC, Vector3(20.0, D, -5.0), Vector2(4, 4), D))
	c.link(start, pad)
	c.link(pad, sink_a)
	c.link(sink_a, sink_b)
	c.link(sink_b, rest)
	c.link(rest, side, "jump", true)    # the branch: out to the side pad and back, in route order
	c.link(side, rest, "jump", true)    # so the bot (which walks links in order) takes it too
	c.link(rest, cap)
	c.link(cap, sink_c)
	c.link(sink_c, goal)
	c.set_pool(Rect2(2.0, -19.2, 20.0, 22.7))
	c.add_ramp(Vector3(-6.5, 0, 0), Vector3(-2.0, D, 0))
	return c


## Movement kit 2's model course (R3-03; the gallery's `kit2` mode): the Cargo Dock crane in one idea, "the
## machine carries you", in four beats. Introduce: a failing grate and a long hop to a rest pad. Develop: a
## launch pad throws you the 7 m to a high deck. Twist: a cargo rail ferries you to a switch pad, whose
## landing powers the gantry that slides out across the last gap. Conclude: a grav lift up to the goal. The
## pool is coolant (a fall costs 6% HP and a Chill stack). Turns at the launch, the rail and the gantry.
static func kit2() -> JumpCourse:
	var c := JumpCourse.new()
	const D := 0.9
	const HI := D + 2.2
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
	c.set_pool(Rect2(2.0, -19.0, 19.5, 19.5), 0.0, "coolant")
	c.add_ramp(Vector3(-6.5, 0, 0), Vector3(-2.0, D, 0))
	return c


## Every way the course reads as a straight line or never lets you rest (empty when it passes;
## GDD 09 "Course shape", numbers in Tuning). Separate from `validate()`: that one says a course
## can be crossed, this one says it is worth crossing. Placed courses pass both; the teaching
## course is a catalogue of kinds in a line and is exempt.
func shape_issues() -> Array[String]:
	var out: Array[String] = []
	var route: Array[int] = []
	for k in links.size():
		if not links[k].optional:
			route.append(k)
	var headings := []      # per route link: a flat direction, or null for a lift
	var gaps: Array[float] = []
	var climbs := false
	for k in route:
		var l := links[k]
		var a := platforms[l.from]._home
		var b := platforms[l.to]._home
		if l.kind == "lift":
			headings.append(null)
			climbs = true
			continue
		headings.append(Vector2(b.x - a.x, b.z - a.z).normalized())
		gaps.append(measure(k).gap)
		if absf(b.y - a.y) >= Tuning.JUMP_HEIGHT_CHANGE - 0.001:
			climbs = true
	# Straight runs: links in a row within the turn angle of the run's first heading.
	var run := 0
	var first = null
	var turns := 0
	for i in headings.size() + 1:
		var h = headings[i] if i < headings.size() else null
		if h != null and first != null and rad_to_deg(absf((first as Vector2).angle_to(h))) < Tuning.JUMP_TURN_DEG:
			run += 1
			continue
		if run > Tuning.JUMP_STRAIGHT_RUN:
			out.append("links %d-%d: %d jumps in a straight line (max %d)" % [route[i - run], route[i - 1],
					run, Tuning.JUMP_STRAIGHT_RUN])
		if h != null and first != null:
			turns += 1
		first = h
		run = 1 if h != null else 0
	# Rest: landings in a row on platforms that move, sink or break.
	var unsteady := 0
	for k in route:
		if platforms[links[k].to].kind == JumpPlatform.Kind.STATIC:
			unsteady = 0
			continue
		unsteady += 1
		if unsteady == Tuning.JUMP_REST_EVERY + 1:
			out.append("link %d: %d landings in a row with no rest pad (max %d)" % [k, unsteady, Tuning.JUMP_REST_EVERY])
	if route.size() >= Tuning.JUMP_SHAPE_MIN_LINKS:
		if turns < 2:
			out.append("the route turns %d times (min 2)" % turns)
		if not climbs:
			out.append("the route never climbs or drops %.1f m (or rides a vent)" % Tuning.JUMP_HEIGHT_CHANGE)
		if gaps.size() >= 2:
			var lo: float = gaps.min()
			var hi: float = gaps.max()
			if hi - lo < Tuning.JUMP_GAP_SPREAD - 0.001:
				out.append("gaps all %.1f-%.1f m: vary them by %.1f m or more" % [lo, hi, Tuning.JUMP_GAP_SPREAD])
	return out

## The pool under the course: a local XZ rect and the bed's local height. Builds a bed you can stand
## in (so the course works on any ground) and the murky water over it.
func set_pool(rect: Rect2, bed_y: float = 0.0, p_fall_kind: String = "water") -> void:
	fall_kind = p_fall_kind
	pool = rect
	pool_y = bed_y
	var bed := StaticBody3D.new()
	bed.set_meta(Projectile.SHOTS_PASS, true)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(rect.size.x, 0.4, rect.size.y)
	shape.shape = box
	bed.add_child(shape)
	bed.position = Vector3(rect.get_center().x, bed_y - 0.2, rect.get_center().y)
	add_child(bed)
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = rect.size
	water.mesh = plane
	match fall_kind:
		"coolant":
			water.material_override = EnvMaterials.water(COOLANT, COOLANT_SHALLOW)
		"pit":
			water.material_override = EnvMaterials.flat(PIT)
		_:
			water.material_override = EnvMaterials.water(WATER, WATER_SHALLOW)
	water.position = Vector3(rect.get_center().x, bed_y + WATER_LEVEL, rect.get_center().y)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	# A dark lip round the pool, so its edge reads from the high camera.
	for side in 4:
		var lip := MeshInstance3D.new()
		var along_x := side < 2
		var bm := BoxMesh.new()
		bm.size = Vector3(rect.size.x + 0.6 if along_x else 0.3, 0.5, 0.3 if along_x else rect.size.y)
		lip.mesh = bm
		lip.material_override = EnvMaterials.flat(Color(0.22, 0.2, 0.16))
		var c := rect.get_center()
		lip.position = Vector3(c.x if along_x else (rect.position.x if side == 2 else rect.end.x),
				bed_y + 0.2, (rect.position.y if side == 0 else rect.end.y) if along_x else c.y)
		add_child(lip)


func _origin() -> Vector3:
	return global_position if is_inside_tree() else position


## True if world point `p` is in the pool (inside its rect and below the fall line).
func over_pool(p: Vector3) -> bool:
	var o := _origin()
	return pool.has_point(Vector2(p.x - o.x, p.z - o.z)) and p.y < o.y + pool_y + FALL_MARGIN


## True if world point `p` is in the pool of any course in the tree (the landing marker asks).
static func is_fall_point(tree: SceneTree, p: Vector3) -> bool:
	return fall_course_at(tree, p) != null


## The course whose pool holds world point `p`, or null.
static func fall_course_at(tree: SceneTree, p: Vector3) -> JumpCourse:
	if tree == null:
		return null
	for c in tree.get_nodes_in_group("jump_courses"):
		if c.over_pool(p):
			return c
	return null


## The water's surface height (world), where the landing marker sits over the pool.
func surface_y() -> float:
	return _origin().y + pool_y + WATER_LEVEL


## The middle of platform `i`'s top (world), where a return puts you.
func mark(i: int) -> Vector3:
	return platforms[i]._home + _origin()


func _bodies() -> Array:
	if _who != null:
		return _who
	return get_tree().get_nodes_in_group("players") if is_inside_tree() else []


func _physics_process(delta: float) -> void:
	advance(delta)


## Watches the players: remembers the last safe pad each stood on, and returns anyone in the pool.
func advance(delta: float) -> void:
	for p in _bodies():
		if not (p is PlayerController) or p.is_dead():
			continue
		var id: int = p.get_instance_id()
		if _returning.has(id):
			_returning[id] -= delta
			if _returning[id] <= 0.0:
				_returning.erase(id)
				return_player(p)
			continue
		if safe_fixed >= 0:
			safe[id] = safe_fixed
		elif p.is_on_floor():
			for i in platforms.size():
				if platforms[i].kind == JumpPlatform.Kind.STATIC and platforms[i].holds(p.global_position):
					safe[id] = i
		if over_pool(p.global_position):
			_returning[id] = FALL_FADE
			_fade()


## Puts `p` back on its last safe pad: the fall's cost, no speed left over, the model snapped.
func return_player(p: PlayerController) -> void:
	var i: int = safe.get(p.get_instance_id(), 0)
	p.global_position = mark(i) + Vector3(0, 0.1, 0)
	p.velocity = Vector3.ZERO
	p._walk_vel = Vector3.ZERO
	p._shove = Vector3.ZERO
	p._fall_speed = 0.0
	p.snap_visual()
	falls += 1
	var cost := Tuning.FALL_HP_SHARE * p.max_hp
	p.hp = maxf(p.hp - cost, minf(p.hp, 1.0))
	# Poison ticks can kill, so the stack comes only while there is room for it.
	if p.hp > Tuning.FALL_POISON_FLOOR * p.max_hp and fall_kind != "pit":
		p.apply_status(Enums.Status.CHILL if fall_kind == "coolant" else Enums.Status.POISON, cost)
	if p.is_inside_tree():
		p.popup_text("Fell", Color(0.7, 0.9, 0.5))
	fell.emit(p)


func _fade() -> void:
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var layer := CanvasLayer.new()
	layer.layer = 40
	var rect := ColorRect.new()
	rect.color = Color(0, 0, 0, 0)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
	get_tree().root.add_child(layer)
	var tw := layer.create_tween()
	tw.tween_property(rect, "color:a", 1.0, FALL_FADE)
	tw.tween_property(rect, "color:a", 0.0, 0.35)
	tw.tween_callback(layer.queue_free)


# --- Links, marks and the validator ------------------------------------------------------------

## The platform's footprint (local XZ) at the spot that matters for a jump toward `toward`: a log
## at the end nearer that point.
func _rect_toward(i: int, toward: Vector3) -> Rect2:
	var pl := platforms[i]
	var c := _end_toward(i, toward)
	return Rect2(c.x - pl.size.x * 0.5, c.z - pl.size.z * 0.5, pl.size.x, pl.size.z)


func _end_toward(i: int, toward: Vector3) -> Vector3:
	var pl := platforms[i]
	if pl.moves() and pl.end_b.distance_to(toward) < pl._home.distance_to(toward):
		return pl.end_b
	return pl._home


func _end_index(i: int, toward: Vector3) -> int:
	return 1 if _end_toward(i, toward) != platforms[i]._home else 0


static func rect_gap(a: Rect2, b: Rect2) -> float:
	var dx := maxf(0.0, absf(a.get_center().x - b.get_center().x) - (a.size.x + b.size.x) * 0.5)
	var dz := maxf(0.0, absf(a.get_center().y - b.get_center().y) - (a.size.y + b.size.y) * 0.5)
	return Vector2(dx, dz).length()


## Edge-to-edge gap and rise of link `k` (local metres).
func measure(k: int) -> Dictionary:
	var l := links[k]
	var a: int = l.from
	var b: int = l.to
	var ra := _rect_toward(a, platforms[b]._home)
	var rb := _rect_toward(b, platforms[a]._home)
	return {"gap": rect_gap(ra, rb), "rise": platforms[b]._home.y - platforms[a]._home.y,
			"depth": minf(platforms[b].size.x, platforms[b].size.z)}


## Every way the course breaks the sizing rules (empty when it passes). `hazard_rects` are the
## footprints (local XZ) of floor hazards near the course: none may touch a takeoff or landing.
func validate(hazard_rects: Array = []) -> Array[String]:
	var out: Array[String] = []
	for k in links.size():
		var l := links[k]
		var m := measure(k)
		var link_name := "link %d (%d->%d)" % [k, l.from, l.to]
		if l.kind == "launch":
			if platforms[l.from].kind != JumpPlatform.Kind.LAUNCH:
				out.append("%s: a launch must start on a launch pad" % link_name)
			if m.gap > Tuning.LAUNCH_GAP_MAX + 0.001:
				out.append("%s: launch gap %.2f m (max %.2f)" % [link_name, m.gap, Tuning.LAUNCH_GAP_MAX])
			if m.rise > Tuning.LAUNCH_RISE_MAX + 0.001:
				out.append("%s: launch rise %.2f m (max %.2f)" % [link_name, m.rise, Tuning.LAUNCH_RISE_MAX])
			if m.depth < Tuning.JUMP_LAND_DEPTH - 0.001:
				out.append("%s: landing %.2f m deep (min %.2f)" % [link_name, m.depth, Tuning.JUMP_LAND_DEPTH])
			var aim := platforms[l.to]._home
			if Vector2(platforms[l.from].target.x - aim.x, platforms[l.from].target.z - aim.z).length() > 0.05:
				out.append("%s: the pad's mark is not the landing's middle" % link_name)
			continue
		if l.kind == "lift":
			var grav := platforms[l.from].kind == JumpPlatform.Kind.GRAV
			var lift_h := Tuning.GRAV_LIFT if grav else Tuning.VENT_LIFT
			if platforms[l.from].kind != JumpPlatform.Kind.VENT and not grav:
				out.append("%s: a lift must start on a vent" % link_name)
			if m.rise > lift_h - LIFT_MARGIN:
				out.append("%s: ledge %.2f m above the vent (max %.2f)" % [link_name, m.rise, lift_h - LIFT_MARGIN])
			if m.gap > LIFT_REACH:
				out.append("%s: ledge %.2f m from the vent (max %.2f)" % [link_name, m.gap, LIFT_REACH])
			continue
		var max_gap: float = Tuning.JUMP_GAP_OPTIONAL if l.optional else Tuning.JUMP_GAP_MAX
		if m.gap > max_gap + 0.001:
			out.append("%s: gap %.2f m (max %.2f)" % [link_name, m.gap, max_gap])
		if m.rise > Tuning.JUMP_RISE_MAX + 0.001:
			out.append("%s: rise %.2f m (max %.2f)" % [link_name, m.rise, Tuning.JUMP_RISE_MAX])
		var need_depth: float = Tuning.JUMP_LAND_DEPTH * low_gravity
		if m.depth < need_depth - 0.001:
			out.append("%s: landing %.2f m deep (min %.2f)" % [link_name, m.depth, need_depth])
	for k in links.size():
		for end in [links[k].from, links[k].to]:
			var r := _rect_toward(end, platforms[links[k].to if end == links[k].from else links[k].from]._home)
			for h in hazard_rects:
				if r.intersects(h):
					out.append("link %d: a hazard touches platform %d" % [k, end])
	return out


## The bot's waypoints for the whole course, in link order: {"action": "jump", "at": the takeoff
## mark (world), "to": the landing mark (world), "course": self, "link": k}. The takeoff sits
## 0.3 m inside the edge facing the landing, so a 1.5 m run-up from behind stays on the pad.
func bot_waypoints() -> Array:
	var out := []
	var o := _origin()
	for k in links.size():
		var l := links[k]
		var a := _end_toward(l.from, platforms[l.to]._home)
		var b := _end_toward(l.to, platforms[l.from]._home)
		var dir := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		var pa := platforms[l.from]
		var half := absf(dir.x) * pa.size.x * 0.5 + absf(dir.z) * pa.size.z * 0.5
		var at := a + dir * maxf(half - 0.3, 0.0)
		if l.kind == "lift" or l.kind == "launch":
			at = a    # stand in the middle: the pad does the throwing
		var wp := {"action": "jump", "at": at + o, "to": b + o, "course": self, "link": k}
		if l.kind == "launch":
			wp["kind"] = "launch"   # R3-03: dispatched like a jump (every route already handles "jump"), JumpBot just waits
		out.append(wp)
	return out


## How far link `k`'s takeoff (end 0) or landing (end 1) has moved from its mark: a log carries
## its marks with it. The bot adds this to the waypoint's "at" and "to".
func drift(k: int, end: int) -> Vector3:
	var l := links[k]
	var i: int = l.from if end == 0 else l.to
	var other: int = l.to if end == 0 else l.from
	var pl := platforms[i]
	if not pl.moves():
		return Vector3.ZERO
	return pl.position - _end_toward(i, platforms[other]._home)


## True when link `k` can be taken now: a log at either end must be resting at the end that
## faces the jump (the bot waits on the pad until then).
func ready_for(k: int) -> bool:
	var l := links[k]
	var a: int = l.from
	var b: int = l.to
	if not platforms[b].raised or not platforms[a].raised:
		return false
	if l.kind == "lift" and not platforms[a].active:
		return false
	if l.kind == "launch" and (platforms[a].hold_fire or platforms[a].state != "idle"):
		return false
	if (platforms[a].kind == JumpPlatform.Kind.GANTRY and platforms[a].state != "out") \
			or (platforms[b].kind == JumpPlatform.Kind.GANTRY and platforms[b].state != "out"):
		return false
	if not platforms[b].solid() and platforms[b].kind != JumpPlatform.Kind.SINKING \
			and platforms[b].kind != JumpPlatform.Kind.GANTRY:
		return false
	if platforms[b].kind == JumpPlatform.Kind.SINKING:
		if platforms[b].state != "idle":
			return false
		# A sinking pad gives you SINK_DELAY s: go only when the next platform is about ready.
		for l2 in links:
			if l2.from == b and platforms[l2.to].moves():
				var e := _end_index(l2.to, platforms[b]._home)
				if platforms[l2.to].time_to_rest(e) > 0.9 or platforms[l2.to].time_to_rest(e) < 0.5:
					return false
	return platforms[a].resting_at(_end_index(a, platforms[b]._home), 0.05) \
			and platforms[b].resting_at(_end_index(b, platforms[a]._home), 1.2)
