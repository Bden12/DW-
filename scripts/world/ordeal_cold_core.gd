class_name OrdealColdCore
extends Ordeal
## The Aetherworks' Ordeal, the Cold Core (step 572; GDD 09 "The Cold Core"): a dead reactor in a pit, a ring of plates hung round it, and
## four breakers to throw before the purge clock runs out. You run laps: each breaker sinks the ring you ran and raises the next.
##   lap 1   two low fences turn against you: jump them. The raised plates stand clear of them, so there is always a place to look from.
##   lap 2   the ring turns round and a tall fence follows you. Grates give way under you, so you can only go on.
##   lap 3   both at once, and a launch pad that throws you across the north.
##   the core   two hops inward, over a fence that whips round close in. The last breaker is the core itself.
## A touch of a fence costs seconds and a share of your health, a fall a little and the way back from the last solid plate. Nothing here can be struck, so
## no weapon helps and none hinders.
##   Hard    faster fences, a third low one and less time on a grate.
## The chasing fence, once it has touched you, gathers itself again behind you: you never have to run into its back.
## The plates count in order and a lap's way can turn (step 647), so it is shown: an arrow on every plate pointing to the next, the next plate
## framed and lit, a bead of light round the ring as a lap begins, the way in the HUD line, and "Other way" if you land ahead of your turn.

const R := 11.0                 ## the ring of plates
const SLOTS := 12
const REACH := 14.6             ## how far a fence reaches from the core
const LOW := 0.0
const HIGH := 0.55              ## a raised plate: a low fence (LaserHazard.LOW_H) passes under your feet
const PIT := -5.0
const HUB := Vector3(0, 0, R)
const LEAD := 1.15              ## radians the chasing fence starts behind you
const K := JumpPlatform.Kind
const AETHER := Color(0.45, 0.88, 0.95)
const HOT := Color(1.0, 0.32, 0.16)
const ALLOY := Color(0.36, 0.4, 0.4)

## The laps. `way`: 1 runs east from the south, -1 west. `plates`: slots 1 to 11 in the order you meet them: [kind, height] (null: no plate,
## a launch flies over it). `low`: low fences against you (tip speed m/s each); `chase`: s the tall one takes to go round (0: none).
const LAPS := [
	{"way": 1, "low": [7.0, 7.0], "chase": 0.0, "line": "Jump the low fences. The raised plates stand clear of them.",
		"plates": [[K.STATIC, LOW], [K.STATIC, LOW], [K.STATIC, HIGH], [K.STATIC, LOW], [K.STATIC, LOW], [K.STATIC, HIGH], [K.STATIC, LOW], [K.STATIC, LOW],
			[K.STATIC, HIGH], [K.STATIC, LOW], [K.STATIC, LOW]]},
	{"way": -1, "low": [], "chase": 18.0, "line": "Stay ahead of the tall fence. The grates won't hold you.",
		"plates": [[K.STATIC, LOW], [K.GRATE, LOW], [K.GRATE, LOW], [K.STATIC, HIGH], [K.GRATE, HIGH], [K.STATIC, LOW], [K.SINKING, LOW], [K.GRATE, LOW],
			[K.STATIC, HIGH], [K.GRATE, LOW], [K.GRATE, LOW]]},
	{"way": 1, "low": [6.5], "chase": 19.5, "line": "One behind you, one against you.",
		"plates": [[K.STATIC, LOW], [K.GRATE, LOW], [K.STATIC, HIGH], [K.GRATE, LOW], [K.LAUNCH, LOW], null, [K.STATIC, HIGH], [K.GRATE, LOW],
			[K.STATIC, LOW], [K.GRATE, HIGH], [K.STATIC, LOW]]},
]
const HARD_LOW := [[7.5, 7.5, 7.5], [], [7.0, 7.0]]
const HARD_CHASE := [0.0, 15.5, 16.5]

var lap := 0                     ## breakers thrown
var course: JumpCourse
var fences: Array[LaserHazard] = []
var chaser: LaserHazard
var far := 0                     ## the furthest plate reached in order this lap
var counts := {"hits": 0, "falls": 0}
var _old: Array[JumpCourse] = []
var _new := 0.0                  ## s this lap has stood
var _core_rings: Array = []      ## one a breaker: {node, mat}
var _core_mat: StandardMaterial3D
var _core_light: OmniLight3D
var _lamps: Array = []           ## the pit wall's: they count the clock down
var _breaker: StandardMaterial3D
var _spin := 0.0
var _marks: Array = []           ## one a plate: {arrow: Node3D, frame: Node3D}
var _on := -1                    ## the plate you last stood on
var other_way_cues := 0          ## how often "Other way" was said (tests)


func _init() -> void:
	id = &"aetherworks"
	limit = Tuning.ORDEAL_CORE_TIME[0]


func _ready() -> void:
	limit = Tuning.ORDEAL_CORE_TIME[1 if is_hard() else 0]
	super()


func ring_radius() -> float:
	return R + 3.0


func view() -> Dictionary:
	return {"at": arena_at + Vector3(0, 0, 0.8), "wide": 27.0, "pitch": 50.0}


func arrival() -> Vector3:
	return arena_at + HUB + Vector3(0, 0.1, 0)


## A fall is the course's to answer: only being carried off ends the try.
func _inside() -> bool:
	var d := player.global_position - arena_at
	return absf(d.y) < 30.0 and Vector2(d.x, d.z).length() < ring_radius() + 12.0


# --- The courses -------------------------------------------------------------------------------------

## Where slot `i` of a lap stands (the core at 0): slot 0 is the hub, in the south.
static func slot(i: int, way: int, high := 0.0) -> Vector3:
	var a := TAU * i / float(SLOTS) * way
	return Vector3(sin(a) * R, high, cos(a) * R)


## Lap `n` (0 to 2), or the way into the core (3), as a course of its own round the core.
static func make_course(n: int, hard := false) -> JumpCourse:
	var c := JumpCourse.new()
	c.pool = Rect2(-40, -40, 80, 80)
	c.pool_y = PIT
	c.fall_kind = "pit"
	var hub := c.add(_plate(K.STATIC, HUB, 4.0, hard))
	if n >= LAPS.size():
		var mid := c.add(_plate(K.STATIC, Vector3(0, LOW, 6.3), 2.4, hard))
		var core := c.add(_plate(K.STATIC, Vector3(0, 0.9, 2.3), 2.8, hard))
		c.link(hub, mid)
		c.link(mid, core)
		return c
	var row: Dictionary = LAPS[n]
	var was := hub
	for i in row.plates.size():
		if row.plates[i] == null:
			continue
		var kind: JumpPlatform.Kind = row.plates[i][0]
		var at := c.add(_plate(kind, slot(i + 1, row.way, row.plates[i][1]), 3.0 if kind == K.STATIC else 2.8, hard))
		c.link(was, at, "launch" if c.platforms[was].kind == K.LAUNCH else "jump")
		was = at
	c.link(was, hub)
	return c


static func _plate(kind: JumpPlatform.Kind, at: Vector3, wide: float, hard: bool) -> JumpPlatform:
	var p := JumpPlatform.make(kind, at, Vector2(wide, wide), 0.4)
	if hard:
		p.crumble_delay = 0.6
	if kind in [K.STATIC, K.SINKING]:
		p.dress = _dress_plate
	return p


## A plate of the ring: alloy with a lit edge; a raised one stands on a lit collar, so its height reads from above.
static func _dress_plate(p: JumpPlatform) -> void:
	var w := p.size.x
	var root := p._mesh_root
	BellKit.box(root, Vector3(w, 0.4, w), EnvMaterials.flat(ALLOY.darkened(0.25)), Vector3(0, -0.24, 0))
	BellKit.box(root, Vector3(w - 0.3, 0.05, w - 0.3), EnvMaterials.lab_floor(Color(0.47, 0.51, 0.49), Color(0.2, 0.3, 0.16), 0.35, 0), Vector3(0, -0.02, 0))
	var high := p.position.y > 0.3
	var glow := EnvMaterials.flat(AETHER.darkened(0.4), AETHER, 1.6 if high else 0.7)
	if p.kind == K.SINKING:   # it gives way slowly: amber, and slatted
		glow = EnvMaterials.flat(Color(0.7, 0.42, 0.12), Color(1.0, 0.62, 0.2), 1.1)
		for i in 3:
			BellKit.box(root, Vector3(w * 0.7, 0.05, 0.16), glow, Vector3(0, 0.0, (i - 1) * 0.7))
	for s in [-1.0, 1.0]:
		BellKit.box(root, Vector3(w, 0.07, 0.1), glow, Vector3(0, 0.0, (w * 0.5 - 0.05) * s))
		BellKit.box(root, Vector3(0.1, 0.07, w), glow, Vector3((w * 0.5 - 0.05) * s, 0.0, 0))
	if high:
		BellKit.box(root, Vector3(w * 0.8, 0.35, w * 0.8), glow, Vector3(0, -0.6, 0))
	BellKit.rod(root, Vector3(0, -0.4, 0), Vector3(0, -6.0, 0), 0.22, EnvMaterials.flat(ALLOY.darkened(0.5)))


# --- The try -----------------------------------------------------------------------------------------

func _begin() -> void:
	lap = 0
	for k in counts:
		counts[k] = 0
	for r in _core_rings:
		_light_ring(r, 0.0)
	_core(0.0)
	_set_lap(0)
	Sfx.play("run_klaxon", arena_at + Vector3(0, 3, 0), -4.0)
	if tries <= 1:
		said.emit("Run the ring and throw the breaker you began at. Four of them wake the core.", 6.0)


func _set_lap(n: int) -> void:
	_drop_course()
	course = make_course(n, is_hard())
	course.fell.connect(func(_p): counts.falls += 1)
	far = 0
	_on = 0
	var first := n == 0
	for i in course.platforms.size():
		if i > 0:
			course.platforms[i].raised = false
	ring.add_child(course)
	course._who = [player]
	_mark_course()
	_new = 0.0
	if first:
		for i in range(1, course.platforms.size()):
			course.platforms[i].rise(true)
	if n < LAPS.size():
		_sweep_light(int(LAPS[n].way))
	_drop_fences()
	var hard := is_hard()
	if n >= LAPS.size():
		_fence(true, [8.5, 10.0][1 if hard else 0] * -1.0, 0.0, 8.6)
		if hard:
			_fence(true, -10.0, PI, 8.6)
		return
	var row: Dictionary = LAPS[n]
	var low: Array = HARD_LOW[n] if hard else row.low
	for i in low.size():   # they start across the ring from you, evenly apart, turning the way you come from
		_fence(true, float(low[i]) * row.way, -PI * 0.5 + (0.0 if low.size() == 1 else PI * (i - 0.5 * (low.size() - 1)) * (1.2 / low.size())))
	var secs: float = HARD_CHASE[n] if hard else row.chase
	if secs > 0.0:
		chaser = _fence(false, -TAU / secs * REACH * row.way, PI * 0.5 + LEAD * row.way)
		chaser.hurt.connect(func(_p, _d): _gather.call_deferred())


## A fence turning round the core. `at`: its heading now (radians, x to z: the south is PI / 2).
func _fence(low: bool, tip: float, at: float, reach := REACH) -> LaserHazard:
	var f := LaserHazard.sweeper(Vector3.ZERO, low, false, at, reach, mode)
	f.tip_speed = tip
	f.flat_share = Tuning.ORDEAL_FENCE_HIT[1 if is_hard() else 0]
	f.hurt.connect(func(_p, _d):
		counts.hits += 1
		left = maxf(left - Tuning.ORDEAL_FENCE_SECS, 0.01)   # the clock is what you race, so that is what a touch costs most
		player.popup_text("-%d s" % roundi(Tuning.ORDEAL_FENCE_SECS), Color(1.0, 0.5, 0.35), 0.0, 0.5)
		get_tree().call_group("camera_rig", "add_trauma", 0.4))
	ring.add_child(f)
	fences.append(f)
	return f


## The chasing fence has touched you: it is behind you again, as far as it began.
func _gather() -> void:
	if state != State.RUN or not is_instance_valid(chaser):
		return
	var d := player.global_position - arena_at
	var way: int = LAPS[mini(lap, 2)].way
	var want := atan2(d.z, d.x) + LEAD * way
	chaser.start_angle += angle_difference(chaser._sweeper_angle(chaser._t), want)
	RewardFx.ring(ring, arena_at + Vector3(0, 0.4, 0), HOT, 6.0, 0.5)


func _run(delta: float) -> void:
	_new += delta
	_turn_core(delta, 0.4 + lap * 0.5)
	for i in range(1, course.platforms.size()):   # the ring rises plate by plate, ahead of you
		if not course.platforms[i].raised and _new > 0.07 * i:
			course.platforms[i].rise()
	if player.is_on_floor():
		for i in course.platforms.size():
			if course.platforms[i].holds(player.global_position):
				_stood(i)
				break
	if state == State.RUN:
		_clock_lamps()


## The plate that counts next (0: the breaker at the hub).
func next_plate() -> int:
	if course == null:
		return -1
	var last := course.platforms.size() - 1
	if far >= last or (lap < LAPS.size() and far >= last - 1 and _on == last):
		return 0
	return far + 1


## The arrows and frames of a fresh course: each plate's arrow points along the course's links, and rises and sinks with it.
func _mark_course() -> void:
	_marks.clear()
	var last := course.platforms.size() - 1
	var bright := EnvMaterials.flat(Color(0.75, 0.97, 1.0), AETHER, 3.2)
	var dim := EnvMaterials.flat(AETHER.darkened(0.2), AETHER, 1.0)
	for i in course.platforms.size():
		var plate := course.platforms[i]
		var root: Node3D = plate._mesh_root
		if root == null:
			return
		var mark := {"arrow": null, "frame": null}
		var to := i + 1
		if i == last:
			to = 0 if lap < LAPS.size() else -1
		if to >= 0:
			var d := course.platforms[to]._home - plate._home
			var arrow := Node3D.new()
			arrow.position = Vector3(0, 0.05, 0)
			arrow.rotation.y = atan2(-d.z, d.x)
			root.add_child(arrow)
			for x in [-0.35, 0.45]:
				for side in [-1.0, 1.0]:
					BellKit.box(arrow, Vector3(0.2, 0.05, 0.85), dim, Vector3(x, 0, side * 0.28), Vector3(0, -side * 0.72, 0))
			mark.arrow = arrow
		var frame := Node3D.new()
		root.add_child(frame)
		var w: float = plate.size.x + 0.3
		for side in [-1.0, 1.0]:
			BellKit.box(frame, Vector3(w, 0.16, 0.2), bright, Vector3(0, 0.08, side * w * 0.5))
			BellKit.box(frame, Vector3(0.2, 0.16, w), bright, Vector3(side * w * 0.5, 0.08, 0))
			for other in [-1.0, 1.0]:   # corner studs: a shape, so it is not the brightness alone
				BellKit.box(frame, Vector3(0.34, 0.6, 0.34), bright, Vector3(side * w * 0.5, 0.3, other * w * 0.5))
		frame.visible = false
		mark.frame = frame
		_marks.append(mark)
	_show_next()


func _show_next() -> void:
	var next := next_plate()
	for i in _marks.size():
		var m: Dictionary = _marks[i]
		if is_instance_valid(m.frame):
			m.frame.visible = i == next
		if is_instance_valid(m.arrow):
			m.arrow.scale = Vector3.ONE * (1.25 if i == next else 1.0)


## A bead of light runs once round the ring the way the lap goes, as the plates come up.
func _sweep_light(way: int) -> void:
	if not is_inside_tree():
		return
	var bead := Node3D.new()
	ring.add_child(bead)
	bead.position = slot(0, way, 1.2)
	BellKit.part(bead, OrdealTideBell._disc(0.45, 0.45), EnvMaterials.flat(Color(0.8, 1.0, 1.0), AETHER, 4.0), Vector3.ZERO)
	var light := OmniLight3D.new()
	light.light_color = AETHER
	light.light_energy = 3.0
	light.omni_range = 6.0
	bead.add_child(light)
	var tw := bead.create_tween()
	tw.tween_interval(0.35)
	tw.tween_method(func(k: float):
		bead.position = slot(0, way, 1.2).rotated(Vector3.UP, TAU * k * way), 0.0, 1.0, 1.6)
	tw.tween_callback(bead.queue_free)


## The way this lap starts from the breaker, as the screen shows it.
func way_line() -> String:
	if lap >= LAPS.size():
		return ""
	return "Go round to the RIGHT  >>" if int(LAPS[lap].way) > 0 else "<<  Go round to the LEFT"


## You stand on plate `i` of this lap. They count in order (a long jump may miss one), so nobody goes round the back way.
func _stood(i: int) -> void:
	var landed := i != _on
	_on = i
	if landed and lap < LAPS.size() and i > far + 2:
		_other_way()
	if i > far and i <= far + 2:
		far = i
		if course.platforms[i].kind == K.STATIC:
			Sfx.play("sentry_ping", player.global_position, -12.0, 0.8 + 0.04 * i)
	_show_next()
	var last := course.platforms.size() - 1
	if lap >= LAPS.size():
		if i == last:
			_throw()
	elif i == 0 and far >= last - 1:
		_throw()


## A landing ahead of your turn: it does not count, and it says so, softly.
func _other_way() -> void:
	other_way_cues += 1
	if is_inside_tree() and is_instance_valid(player):
		player.popup_text("Other way  >>" if int(LAPS[lap].way) > 0 else "<<  Other way", Color(1.0, 0.85, 0.55), 0.0, 0.5)
		Sfx.play("shock_tick", player.global_position, -6.0, 0.6)


## The breaker is thrown: a ring of the core takes light, and the plates change.
func _throw() -> void:
	_light_ring(_core_rings[lap], 1.0)
	lap += 1
	_core(lap / 4.0)
	var at := player.global_position
	RewardFx.column(ring, at, AETHER, 9.0, 1.4, 1.2)
	RewardFx.ring(ring, arena_at + Vector3(0, 0.3, 0), AETHER, R + 4.0, 0.9)
	Sfx.play("valve_turn", at, 0.0)
	Sfx.play("core_open", arena_at + Vector3(0, 2, 0), -2.0, 0.8 + 0.12 * lap)
	get_tree().call_group("camera_rig", "add_trauma", 0.3 + 0.08 * lap)
	if lap > LAPS.size():
		finish(true)
		return
	player.popup_text(["", "First breaker", "Second breaker", "Third breaker. Now the core!"][lap], Color(0.75, 0.97, 1.0))
	player.heal(player.max_hp * Tuning.ORDEAL_BREAKER_HEAL)
	_set_lap(lap)


func _drop_fences() -> void:
	for f in fences:
		if is_instance_valid(f):
			f.set_active(false)
			f.queue_free()
	fences.clear()
	chaser = null


## The ring you ran sinks away. (Its hub goes at once: the next course stands on the same spot.)
func _drop_course() -> void:
	_old = _old.filter(func(c): return is_instance_valid(c))
	if course == null or not is_instance_valid(course):
		return
	var was := course
	course = null
	was.set_physics_process(false)
	was.remove_from_group("jump_courses")
	for m in _marks:
		if is_instance_valid(m.frame):
			m.frame.visible = false
	for plate in was.platforms:   # nothing to stand on any more, and it can still be seen to go
		plate.set_physics_process(false)
		plate._set_solid(false)
	was.platforms[0].queue_free()
	for i in range(1, was.platforms.size()):
		was.platforms[i].sink(0.1 + 0.05 * i)
	if was.is_inside_tree():
		var tw := was.create_tween()
		tw.tween_interval(2.0)
		tw.tween_callback(was.queue_free)
	_old.append(was)


func _clear(did_win_it: bool) -> void:
	_drop_fences()
	if did_win_it:
		_finale()
	elif is_inside_tree() and is_instance_valid(player):
		Sfx.play("core_cap", arena_at + Vector3(0, 2, 0), 0.0, 0.7)
		_core(0.0)


func release() -> void:
	super()
	for c in _old + [course]:
		if c != null and is_instance_valid(c):
			c.queue_free()
	_old.clear()
	course = null


func hud_state() -> Dictionary:
	var out := super()
	out.pip = "core"
	out.goals = [lap, 4]
	out.count = "PLATE"
	if state == State.RUN and is_instance_valid(course) and far > 0:
		out.chain = [far, course.platforms.size() - 1]
	out.line = way_line() + "\n" + String(LAPS[lap].line) if lap < LAPS.size() else "The core is open. In, over the last fence!"
	if state == State.SHOWN:
		out.line = "The core wakes" if _did_win else _why
	return out


# --- The landmark ------------------------------------------------------------------------------------

func win_view() -> Array:
	return [arena_at + Vector3(0, 4.0, -2.0), 32.0]


func solids() -> Array:
	return [[Vector3(-5.6, 0, 0.6), 1.5, 3.0], [Vector3(5.4, 0, 1.2), 0.9, 1.5], [Vector3(6.6, 0, 1.8), 0.7, 1.2]]


## A ring gate of the old reactor, half sunk, its fence still trying to light; a core cell lies beside it, dark but for one line.
func _build_landmark() -> void:
	var dark := EnvMaterials.flat(ALLOY.darkened(0.45))
	var alloy := EnvMaterials.tech_panel(ALLOY, ALLOY.darkened(0.5), AETHER)
	for i in 14:   # the ring stands up out of the ground, one plate gone
		var a := lerpf(-0.72, 0.72, i / 13.0) * PI
		if i == 10:
			continue
		var at := Vector3(sin(a) * 4.0, 3.2 + cos(a) * 4.0, 0)
		BellKit.box(self, Vector3(1.75, 1.15, 1.4), alloy, at, Vector3(0, 0, -a))
		if i % 2 == 0:
			BellKit.box(self, Vector3(0.7, 0.5, 1.7), dark, at * Vector3(1.09, 1.0, 1.0) + Vector3(0, cos(a) * 0.35, 0), Vector3(0, 0, -a))
	var glow := EnvMaterials.flat(AETHER.darkened(0.4), AETHER, 1.9)
	for i in 11:
		var a := lerpf(-0.66, 0.66, i / 10.0) * PI
		BellKit.box(self, Vector3(1.0, 0.08, 0.16), glow, Vector3(sin(a) * 3.35, 3.2 + cos(a) * 3.35, 0.72), Vector3(0, 0, -a))
	for s in [-1.0, 1.0]:
		BellKit.box(self, Vector3(1.9, 1.5, 2.2), dark, Vector3(3.2 * s, 0.35, 0), Vector3(0, 0, 0.05 * s))
	var cell := Node3D.new()   # the cell: a drum on its side
	cell.position = Vector3(-5.6, 1.1, 0.6)
	cell.rotation = Vector3(0.1, 0.5, PI * 0.5)
	add_child(cell)
	BellKit.part(cell, OrdealTideBell._disc(1.2, 3.0), alloy, Vector3.ZERO)
	for y in [-1.2, 0.0, 1.2]:
		BellKit.ring(cell, 1.22, 0.1, glow if y == 0.0 else dark, Vector3(0, y, 0))
	for i in 3:
		BellKit.box(self, Vector3(1.1 - 0.2 * i, 0.5, 0.8), dark, Vector3(5.2 + 0.7 * i, 0.12, 0.8 + 0.5 * i), Vector3(0.2 * i, 0.6 * i, 0.15))
	var l := OmniLight3D.new()
	l.light_color = AETHER
	l.light_energy = 1.6
	l.omni_range = 9.0
	l.position = Vector3(0, 2.6, 2.2)
	add_child(l)
	if is_inside_tree():
		var tw := l.create_tween().set_loops()   # it still tries to start
		for k in [0.3, 2.2, 0.2, 1.8]:
			tw.tween_property(l, "light_energy", k, 0.12 if k < 1.0 else 0.5)
			tw.tween_interval(0.1 if k < 1.0 else 1.6)
	door = DungeonDoor.new()
	door.action_text = "face the Ordeal"
	door.title = "Ordeal: The Cold Core"
	door.stone_frame = false
	door.width = 4.6
	door.height = 4.4
	door.depth = 1.4
	door.arch_spring = 0.5
	door.title_height = 8.6
	door.glow_color = Color(0.4, 0.85, 0.95)
	door.position = Vector3(0, 0, 0.4)
	add_child(door)
	door.talk_range = 1.8


# --- The reactor -------------------------------------------------------------------------------------

func _build_ring() -> void:
	var dark := EnvMaterials.flat(Color(0.05, 0.06, 0.07))
	var alloy := EnvMaterials.tech_panel(ALLOY.darkened(0.2), ALLOY.darkened(0.6), AETHER.darkened(0.3))
	BellKit.box(ring, Vector3(120, 0.4, 120), EnvMaterials.flat(JumpCourse.PIT), Vector3(0, PIT - 5.0, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var deep := EnvMaterials.flat(Color(0.012, 0.03, 0.036)).duplicate() as StandardMaterial3D
	deep.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	deep.disable_fog = true   # the region's haze would fill the pit like a pale floor
	BellKit.part(ring, OrdealTideBell._disc(R + 8.2, 0.1), deep, Vector3(0, PIT - 0.9, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bed := StaticBody3D.new()   # what a fall lands on, out of sight
	bed.set_meta(Projectile.SHOTS_PASS, true)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(80, 1, 80)
	cs.shape = bs
	bed.position.y = PIT - 0.6
	bed.add_child(cs)
	ring.add_child(bed)
	for i in 30:   # the pit's wall: panels round the far side, low toward the camera, a lamp in each
		var a := TAU * i / 30.0
		var out := Vector3(sin(a), 0, cos(a))
		var south := cos(a) > 0.25
		var high := 5.0 if south else 12.0 + 2.5 * float(i * 7 % 3)
		var at := out * (R + 8.0)
		BellKit.box(ring, Vector3(4.05, high, 1.0), alloy, Vector3(at.x, (-7.6 if south else -6.0) + high * 0.5, at.z), Vector3(0, a, 0))
		if i % 3 == 0:
			BellKit.box(ring, Vector3(0.9, high + 1.4, 1.8), dark, Vector3(at.x, (-7.6 if south else -6.0) + high * 0.5, at.z) - out * 0.4, Vector3(0, a, 0))
		if not south:
			var mat := EnvMaterials.flat(Color(0.1, 0.16, 0.17), AETHER, 0.6).duplicate() as StandardMaterial3D
			BellKit.box(ring, Vector3(2.2, 0.22, 0.14), mat, Vector3(at.x, 3.2, at.z) - out * 0.62, Vector3(0, a, 0))
			_lamps.append({"mat": mat, "a": wrapf(a, 0.0, TAU)})
	_lamps.sort_custom(func(x, y): return x.a < y.a)
	var vine := EnvMaterials.bark(Color(0.16, 0.2, 0.11))
	var dice := RandomNumberGenerator.new()
	dice.seed = 5722
	for i in 16:   # the wild has the walls: creepers hang down them
		var a := PI + dice.randf_range(-1.6, 1.6)
		var out := Vector3(sin(a), 0, cos(a)) * (R + 7.2)
		var y := dice.randf_range(6.0, 8.5)
		var was := out + Vector3(0, y, 0)
		for j in 5:
			var p := was + Vector3(dice.randf_range(-0.4, 0.4), -dice.randf_range(0.8, 1.7), dice.randf_range(-0.2, 0.2))
			BellKit.rod(ring, was, p, 0.11 - 0.015 * j, vine)
			was = p
	# The core: a slim column in the middle with a ring for every breaker.
	BellKit.rod(ring, Vector3(0, -12, 0), Vector3(0, -0.2, 0), 2.0, alloy)
	_core_mat = EnvMaterials.flat(Color(0.12, 0.2, 0.22), AETHER, 0.1).duplicate()
	_core_mat.emission_enabled = true
	BellKit.rod(ring, Vector3(0, -0.2, 0), Vector3(0, 4.4, 0), 0.5, _core_mat)
	BellKit.box(ring, Vector3(1.7, 0.5, 1.7), alloy, Vector3(0, 4.6, 0), Vector3(0, PI * 0.25, 0))
	for i in 4:
		var mat := EnvMaterials.flat(ALLOY.darkened(0.3), AETHER, 0.0).duplicate() as StandardMaterial3D
		mat.emission_enabled = true
		mat.emission = AETHER
		mat.emission_energy_multiplier = 0.0
		var n := Node3D.new()
		n.position.y = 1.2 + 0.85 * i
		ring.add_child(n)
		BellKit.ring(n, 1.15, 0.1, mat, Vector3.ZERO)
		for j in 3:
			var a := TAU * j / 3.0
			BellKit.box(n, Vector3(0.5, 0.24, 0.24), mat, Vector3(sin(a) * 1.3, 0, cos(a) * 1.3), Vector3(0, a, 0))
		var far_down := mat.duplicate() as StandardMaterial3D   # and one on the pit's floor, wider each time
		far_down.disable_fog = true
		BellKit.ring(ring, 5.0 + 4.0 * i, 0.14, far_down, Vector3(0, PIT - 0.8, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_core_rings.append({"node": n, "mat": mat, "pit": far_down})
	_core_light = OmniLight3D.new()
	_core_light.light_color = AETHER
	_core_light.omni_range = 24.0
	_core_light.position = Vector3(0, 3.6, 2.0)
	ring.add_child(_core_light)
	# The breaker's stand, behind the hub, and the way out beside it.
	var stand := Node3D.new()
	stand.position = HUB + Vector3(1.5, 0, 1.6)
	ring.add_child(stand)
	BellKit.box(stand, Vector3(0.7, 0.9, 0.5), alloy, Vector3(0, 0.45, 0))
	_breaker = EnvMaterials.flat(Color(0.5, 0.36, 0.1), Color(1.0, 0.75, 0.3), 1.6).duplicate()
	BellKit.box(stand, Vector3(0.12, 0.6, 0.12), _breaker, Vector3(0, 1.1, 0), Vector3(0.5, 0, 0))
	way_out = OrdealTideBell.WayOut.new()
	way_out.talk_range = 0.9
	way_out.position = HUB + Vector3(-1.5, 0, 1.75)
	ring.add_child(way_out)
	BellKit.box(way_out, Vector3(0.9, 0.12, 0.4), EnvMaterials.flat(Color(0.1, 0.2, 0.26), Color(0.35, 0.8, 1.0), 1.6), Vector3(0, 0.05, 0))
	way_out.used.connect(func(p): if state == State.RUN: leave_asked.emit(p))
	_core(0.0)


func _light_ring(r: Dictionary, k: float) -> void:
	r.mat.emission_energy_multiplier = 3.4 * k
	r.pit.emission_energy_multiplier = 0.06 + 1.6 * k


func _core(k: float) -> void:
	if _core_mat == null:
		return
	_core_mat.emission_energy_multiplier = 0.1 + 2.4 * k
	_core_light.light_energy = 0.7 + 2.6 * k


func _turn_core(delta: float, rate: float) -> void:
	_spin += delta * rate
	for i in _core_rings.size():
		_core_rings[i].node.rotation.y = _spin * (1.0 if i % 2 == 0 else -1.0) * (1.0 + 0.3 * i)


## The wall's lamps are the clock: they go out one by one round the pit, and the last few burn red.
func _clock_lamps() -> void:
	var k := left / limit
	for i in _lamps.size():
		var on := float(i) / _lamps.size() < k
		_lamps[i].mat.emission = HOT if k < 0.2 else AETHER
		_lamps[i].mat.emission_energy_multiplier = 1.5 if on else 0.03


## The core takes: its light climbs out of the pit and the dead fences swing round once more, blue.
func _finale() -> void:
	if not is_inside_tree():
		return
	_core(2.2)
	for l in _lamps:
		l.mat.emission = AETHER
	var tw := create_tween()
	for i in _lamps.size():
		tw.tween_callback(func(): _lamps[i].mat.emission_energy_multiplier = 3.2)
		tw.tween_interval(0.05)
	var beam := create_tween()
	for i in 3:
		beam.tween_interval(0.02 + 0.33 * mini(i, 1))
		beam.tween_callback(func():
			RewardFx.ring(ring, arena_at + Vector3(0, 0.4 + i, 0), AETHER, R + 5.0, 1.0)
			RewardFx.column(ring, arena_at, AETHER.lightened(0.3 * i / 2.0), 26.0, 2.6 - 0.5 * i, 2.6))
	RewardFx.burst(ring, arena_at + Vector3(0, 4.6, 0), AETHER, 70, 10.0, 1.8)
	Sfx.play("elem_pyre", arena_at + Vector3(0, 2, 0), 2.0, 0.7)
	Sfx.play("aurora_chime", arena_at + Vector3(0, 4, 0), 3.0, 0.8)
	get_tree().call_group("camera_rig", "add_trauma", 0.7)
	var fast := create_tween()
	fast.tween_method(func(k: float): _turn_core(get_process_delta_time(), k), 3.0, 14.0, Tuning.ORDEAL_WIN_SHOW)
