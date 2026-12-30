class_name MereRide
extends Wayside
## The leaf skimmer (step 623; GDD 09 "The leaf skimmer"): Gloamfen's signature ride. A giant lily leaf waits at each
## end of a lane through the mere, beside the long walk down the west shore. Stand on it and it casts off: you steer
## across the lane, hop the low roots, dodge the knots and catch the lights. Either way round, never needed.
##
## Always there, so it stands in FieldArea.rides, not among the trip's waysides; it keeps their contract
## (points, started, done, pay) so a chain of waysides can take it in later. Nothing is saved.
##
## The rider is moved by velocity (PlayerController asks `drive` each tick), never set down along the way: the jump,
## guard, blows and hits are the player's own. The mere's invisible walls stay up for everybody else; the rider alone
## passes them (collision exceptions) until back on land. Where the leaf is: `s` m along the lane from the north
## landing, `off` m to the side of its middle.

const TOP := 0.0            # the leaf's top is level with the bank: you walk on and off
const LEAF := 1.5           # its radius
const GATE_HALF := 1.15     # how far off a landing's middle you may step on
const SHORE := 1.9          # m from a landing's middle back to the bank
const LEAP_OUT := 2.6       # s a leap ashore may take before the water has you
const COLS := Vector2i(15, 22)
const ROWS := Vector2i(3, 12)

## The lane's knots (world x, z), north landing first. The middle stays where a leap reaches a bank all the way.
const KNOTS := [Vector2(-37.6, 329.4), Vector2(-36.6, 334.0), Vector2(-33.0, 340.5), Vector2(-35.0, 347.0), Vector2(-37.6, 353.0),
	Vector2(-34.2, 360.0), Vector2(-35.4, 366.5), Vector2(-30.5, 372.0), Vector2(-24.0, 373.2), Vector2(-18.6, 372.6), Vector2(-15.4, 375.6)]
## Which way the bank lies from each landing.
const LANDINGS := [Vector3(0, 0, -1), Vector3(0, 0, 1)]
## What is on the lane: [share of its length, m to the side]. High lights hang over a low root: they take the hop.
const KNOT_ROOTS := [[0.21, 1.6], [0.50, -0.3], [0.77, -1.2]]
const BAR_ROOTS := [0.355, 0.64]
const LIGHTS := [[0.12, 0.0, false], [0.21, -1.8, false], [0.285, 1.4, false], [0.355, 0.0, true], [0.415, -1.7, false],
	[0.50, 2.1, false], [0.585, -1.6, false], [0.64, 0.6, true], [0.77, 1.9, false], [0.87, 0.0, false]]

var lane := Curve3D.new()
var length := 0.0
var landing: Array[Vector3] = []      # by whole metre along the lane: the nearest ground to leap or be put back on
var rider: PlayerController
var way := 1                          # +1 southward from the north landing, -1 back
var s := 0.0
var off := 0.0
var pace := 0.0
var falls := 0
var rides_done := 0
var last_end := ""                    # how the last ride ended (tests, the bot)
var lights: Array[Vector3] = []
var paid_light: Array[bool] = []
var caught: Array[bool] = []          # this ride
var _side := 0.0                      # steering speed
var _slip := Vector3.ZERO             # where on the leaf you stood when it cast off, fading
var _slow := 0.0
var _hit := {}                        # roots touched this ride
var _walls: Array[PhysicsBody3D] = []
var _own: Array[PhysicsBody3D] = []   # the rails that keep you on a waiting leaf
var _wet := {}                        # player -> s of a leap left (0: passing the walls for another reason)
var _wait := {}                       # player -> s stood on a waiting leaf
var _spent := {}                      # player -> landing to step off before it will cast off again
var _glimpsed := {}                   # players looking down the lane from the bank
var _paid_all := false
var _told := false
var _at := Vector3.ZERO               # the leaf, this tick and the last (drawn between them, as DrawnFrame)
var _was := Vector3.ZERO
var _look: RideLook


# --- The lane ------------------------------------------------------------------------------------------

func _init() -> void:
	kind = &"ride"
	var knots: Array = KNOTS.map(func(k): return Vector3(k.x, TOP, k.y))
	lane.bake_interval = 0.25
	for p in WaysideGust.smooth_line(knots):
		lane.add_point(p)
	length = lane.get_baked_length()
	for l in LIGHTS:
		var at := spot(l[0] * length, l[1])
		lights.append(at + Vector3(0, 2.2 if l[2] else 1.1, 0))
		paid_light.append(false)
		caught.append(false)


## The lane's way at `at_s`, north to south.
func along(at_s: float) -> Vector3:
	var a := lane.sample_baked(clampf(at_s - 0.6, 0.0, length), true)
	var b := lane.sample_baked(clampf(at_s + 0.6, 0.0, length), true)
	return Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()


## A point of the lane, `side` m to the left of southward.
func spot(at_s: float, side: float) -> Vector3:
	var d := along(at_s)
	return lane.sample_baked(clampf(at_s, 0.0, length), true) + Vector3(d.z, 0.0, -d.x) * side


func landing_at(end: int) -> Vector3:
	return lane.sample_baked(0.0 if end == 0 else length, true)


## On the bank just before landing `end` (the bot walks here, then straight on).
func boarding(end: int) -> Vector3:
	return landing_at(end) + (LANDINGS[end] as Vector3) * (SHORE + 0.8)


## Whether `p` is within `margin` m of the lane (dressing and mist keep off it).
func covers(p: Vector3, margin: float) -> bool:
	var q := lane.get_closest_point(Vector3(p.x, TOP, p.z))
	return Wayside.flat(p, q) < span() + margin


func span() -> float:
	return Tuning.RIDE_HALF + LEAF


## Where the leaf goes now (flat, unit).
func heading() -> Vector3:
	return along(s) * way


# --- Building ------------------------------------------------------------------------------------------

func set_up(f: FieldArea) -> void:
	super(f)
	var pts: Array = [landing_at(0), landing_at(1)]
	pts.append_array(lights)
	layout = {"points": pts}
	_find_landings()
	for n in f.get_children():
		if n is StaticBody3D and n.has_meta(Projectile.SHOTS_PASS) and _over_mere(n):
			_walls.append(n)
	_floor(Rect2(-42.5, 327.5, 20.0, 50.0))
	_floor(Rect2(-22.5, 367.5, 20.0, 10.0))
	for end in 2:
		var c := landing_at(end)
		var bank: Vector3 = LANDINGS[end]
		var across := Vector3(bank.z, 0, -bank.x)
		for side in [-1.0, 1.0]:
			_rail(c + across * side * (GATE_HALF + 0.65), Vector3(0.3, 2.0, SHORE * 2.0))
		_rail(c - bank * (SHORE + 0.05), Vector3((GATE_HALF + 0.65) * 2.0, 2.0, 0.3))
	_look = RideLook.new()
	_look.ride = self
	add_child(_look)
	_at = landing_at(0)
	_was = _at


## One of the mere's walls that the lane runs through.
func _over_mere(body: StaticBody3D) -> bool:
	var shape := (body.get_child(0) as CollisionShape3D).shape as BoxShape3D
	if shape == null:
		return false
	var box := Rect2(body.position.x - shape.size.x * 0.5, body.position.z - shape.size.z * 0.5, shape.size.x, shape.size.z)
	for i in int(length) + 1:
		var p := lane.sample_baked(i, true)
		if box.has_point(Vector2(p.x, p.z)):
			return true
	return false


## Ground a leap may end on: only the west shore, the boardwalk below it and the north landing's bank, all of them
## walked to before any idol is lit. Never past the Lily Idol's root wall or on the Lilyreach: the ride is no shortcut.
func _find_landings() -> void:
	for i in int(length) + 1:
		var p := lane.sample_baked(i, true)
		var west := Vector3(-44.6, 0.0, clampf(p.z, 325.0, 379.6))
		var south := Vector3(clampf(p.x, -44.6, -13.0), 0.0, 379.6)
		var north := Vector3(clampf(p.x, -44.0, -36.0), 0.0, 325.4)
		var best := west
		for q in [south, north]:
			if Wayside.flat(p, q) < Wayside.flat(p, best):
				best = q
		landing.append(best)


func bank_near(at_s: float) -> Vector3:
	return landing[clampi(roundi(at_s), 0, landing.size() - 1)]


## Within `r` m of where a leap may set you down (no stump grows there).
func lands_near(p: Vector3, r: float) -> bool:
	return landing.any(func(q): return Wayside.flat(p, q) < r)


## Something to stand on level with the leaf. Only the rider ever gets there: the mere is walled for all others.
func _floor(r: Rect2) -> void:
	var c := r.get_center()
	_box(Vector3(c.x, TOP - 0.25, c.y), Vector3(r.size.x, 0.5, r.size.y))


func _rail(at: Vector3, size: Vector3) -> void:
	_own.append(_box(at + Vector3(0, 1.0, 0), size))


func _box(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.set_meta(Projectile.SHOTS_PASS, true)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	body.position = at
	add_child(body)
	return body


# --- On and off ----------------------------------------------------------------------------------------

## The landing whose leaf `at` stands on or is stepping onto, or -1.
func gate(at: Vector3, slack := 0.0) -> int:
	for end in 2:
		var d := at - landing_at(end)
		var bank: Vector3 = LANDINGS[end]
		var toward := d.dot(bank)
		var across := absf(d.dot(Vector3(bank.z, 0, -bank.x)))
		if across <= GATE_HALF + slack and toward <= SHORE + 0.7 + slack and toward >= -SHORE - slack:
			return end
	return -1


## Over the mere: neither on land nor on a waiting leaf.
func _in_mere(at: Vector3) -> bool:
	var c := field.layout.cell_of(at)
	return c.x >= COLS.x and c.x <= COLS.y and c.y >= ROWS.x and c.y <= ROWS.y and not field.walkable(c.x, c.y)


func _pass_walls(p: PlayerController, on: bool) -> void:
	for b in _walls:
		if is_instance_valid(b):
			if on:
				p.add_collision_exception_with(b)
			else:
				p.remove_collision_exception_with(b)
	if not on:
		_pass_rails(p, false)


func _pass_rails(p: PlayerController, on: bool) -> void:
	for b in _own:
		if on:
			p.add_collision_exception_with(b)
		else:
			p.remove_collision_exception_with(b)


## Casts off from landing `end` with `p` aboard.
func board(p: PlayerController, end: int) -> void:
	if rider != null or p.is_dead():
		return
	start()
	rider = p
	way = 1 if end == 0 else -1
	s = 0.0 if end == 0 else length
	off = 0.0
	pace = 0.0
	_side = 0.0
	_slow = 0.0
	_hit = {}
	caught.fill(false)
	_at = landing_at(end)
	_was = _at
	_slip = Wayside.where(p) - _at
	_slip.y = 0.0
	if not _wet.has(p):
		_pass_walls(p, true)
	_wet[p] = 0.0
	_pass_rails(p, true)
	_wait.erase(p)
	p.ride_glimpse = Vector3.ZERO
	p.ride = self
	_look.cast_off(end)
	if is_inside_tree():
		Sfx.play("whoosh_heavy", _at, -6.0, 0.8)
		Sfx.play("step_water", _at, 0.0, 0.8)
		if not _told:
			_told = true
			var pad := "pad" if PlayerInput.using_pad() else "key"
			p.notify.emit("Steer the leaf across the lane. %s hops the low roots; steer at the bank and %s leaps ashore." % [
				PlayerInput.short_name("jump", pad), PlayerInput.short_name("jump", pad)])


## The one way off, however it ends (a landing, a leap, a root, a knock-out, a teleport, the field put away). Safe to call twice.
func let_go(p: PlayerController, how := "carried off") -> void:
	if rider == null or rider != p:
		return
	rider = null
	last_end = how
	if is_instance_valid(p):
		p.ride = null
		_pass_rails(p, false)
	_look.left(how)


func _exit_tree() -> void:
	if rider != null:
		let_go(rider, "field put away")
	for p in _wet:
		if is_instance_valid(p):
			_pass_walls(p, false)
	for p in _glimpsed:
		if is_instance_valid(p):
			p.ride_glimpse = Vector3.ZERO
	_wet.clear()
	_wait.clear()
	_glimpsed.clear()


func _physics_process(delta: float) -> void:
	watch(delta, get_tree().get_nodes_in_group("players"))


## Who is stepping on, who has been let go, and who is in the water (tests call it with their own bodies).
func watch(delta: float, bodies: Array) -> void:
	if rider != null and (not is_instance_valid(rider) or rider.is_dead()):
		let_go(rider, "knocked out")
	for b in bodies:
		var p := b as PlayerController
		if p == null or p == rider or p.is_dead():
			continue
		var at := Wayside.where(p)
		var end := gate(at)
		var by := gate(at, 2.6)   # the view leans down the lane while you still stand on the bank, choosing
		if by >= 0:
			p.ride_glimpse = along(length * 0.12) if by == 0 else -along(length * 0.8)
			_glimpsed[p] = true
		elif _glimpsed.has(p):
			_glimpsed.erase(p)
			p.ride_glimpse = Vector3.ZERO
		var near_leaf := end >= 0 and at.y < 2.5
		if near_leaf and not _wet.has(p):
			_pass_walls(p, true)
			_wet[p] = 0.0
		elif _wet.has(p):
			if _wet[p] > 0.0:   # leaping ashore
				_wet[p] = maxf(_wet[p] - delta, 0.0)
				if p.is_on_floor() and not _in_mere(at):
					_wet[p] = 0.0
			if _wet[p] <= 0.0 and gate(at, 0.3) < 0:
				if _in_mere(at):
					dunk(p)
				_pass_walls(p, false)
				_wet.erase(p)
		_stand(p, at, end, delta)


## Standing on a waiting leaf: it dips and trembles, then casts off. One you have just ridden in on waits until you step ashore.
func _stand(p: PlayerController, at: Vector3, end: int, delta: float) -> void:
	var aboard := end >= 0 and p.is_on_floor() and (at - landing_at(end)).dot(LANDINGS[end]) < SHORE - 0.5
	if not aboard:
		_wait.erase(p)
		if end < 0 or (at - landing_at(end)).dot(LANDINGS[end]) > SHORE - 0.1:
			_spent.erase(p)
		return
	if _spent.has(p) or rider != null or p.guarding:
		return
	if not _wait.has(p) and is_inside_tree():
		Sfx.play("step_water", at, -4.0, 0.9)
	_wait[p] = float(_wait.get(p, 0.0)) + delta
	_look.tremble(end, _wait[p] / Tuning.RIDE_CAST_OFF)
	if _wait[p] >= Tuning.RIDE_CAST_OFF:
		board(p, end)


# --- The ride ------------------------------------------------------------------------------------------

## The rider's velocity for this tick. `dir` is the way they push (world, up to 1 long).
func drive(p: PlayerController, dir: Vector3, delta: float) -> Vector3:
	var ahead := heading()
	var d := along(s)
	var left := Vector3(d.z, 0.0, -d.x)
	if _wants_ashore(p, dir):
		var v := _leap(p)
		if v != Vector3.ZERO:
			return v
	_slow = maxf(_slow - delta, 0.0)
	var push := clampf(dir.dot(ahead), -1.0, 1.0)
	var want := lerpf(Tuning.RIDE_PACE, Tuning.RIDE_PACE_FAST if push > 0.0 else Tuning.RIDE_PACE_SLOW, absf(push))
	if _slow > 0.0:
		want *= lerpf(1.0, Tuning.RIDE_BUMP, _slow / Tuning.RIDE_BUMP_SECS)
	var gone := s if way > 0 else length - s
	var to_go := length - gone
	want = minf(want, maxf(sqrt(2.0 * Tuning.RIDE_ACCEL * 0.7 * maxf(to_go - 0.3, 0.0)), 1.5))   # glides in
	pace = move_toward(pace, want, Tuning.RIDE_ACCEL * delta)
	_side = move_toward(_side, clampf(dir.dot(left), -1.0, 1.0) * Tuning.RIDE_STEER, Tuning.RIDE_STEER_ACCEL * delta)
	# The lane narrows to its landings, so the leaf always comes in on its mark.
	var room := Tuning.RIDE_HALF * clampf(minf(gone, to_go) / 8.0, 0.0, 1.0)
	var before := s
	off += _side * delta
	if absf(off) > room:
		off = signf(off) * room
		_side = 0.0
	s = clampf(s + pace * way * delta, 0.0, length)
	_slip = _slip.lerp(Vector3.ZERO, MoveFeel.smooth(4.0, delta))
	_was = _at
	_at = spot(s, off)
	var at := Wayside.where(p)
	var to := _at + _slip - at
	to.y = 0.0
	var v := (to / delta).limit_length(30.0)
	if not _roots(p, before):
		return Vector3.ZERO
	_catch(p)
	if to_go <= 0.05:
		_arrive(p)
		return Vector3.ZERO
	return v


func _arrive(p: PlayerController) -> void:
	rides_done += 1
	_spent[p] = 1 if way > 0 else 0
	let_go(p, "landed")
	if is_inside_tree():
		Sfx.play("step_wood", _at, -2.0, 0.8)


## Jump, pushed at the bank from the lane's edge on that side: off the leaf and ashore.
func _wants_ashore(p: PlayerController, dir: Vector3) -> bool:
	return dir.length() > 0.4 and p.is_on_floor() and not p.guarding and PlayerInput.pressed(p.player_id, "jump") and can_leap(dir)


func can_leap(dir: Vector3) -> bool:
	var bank := bank_near(s) - _at
	bank.y = 0.0
	var d := along(s)
	var side := signf(bank.dot(Vector3(d.z, 0.0, -d.x)))
	var gone := minf(s, length - s)
	var room := Tuning.RIDE_HALF * clampf(gone / 8.0, 0.0, 1.0)
	return bank.length() <= Tuning.RIDE_LEAP and off * side >= room - 0.5 and dir.normalized().dot(bank.normalized()) > 0.6


## Thrown to the bank along a fixed arc, as a launch pad throws you.
func _leap(p: PlayerController) -> Vector3:
	var to := bank_near(s) - Wayside.where(p)
	to.y = 0.0
	var f := MoveFeel.launch_flight(0.0)
	var flat_v: Vector3 = to / float(f.time)
	let_go(p, "leapt")
	_wet[p] = LEAP_OUT
	_pass_rails(p, true)
	p.launch_arc(f.vy, flat_v, f.time)
	if is_inside_tree():
		Sfx.play("whoosh", _at + Vector3(0, 0.6, 0), -4.0, 1.1, true)
		WaterSplash.splash(self, Vector3(_at.x, RideLook.WATER, _at.z), 1.2, RideLook.SPLASH)
	return flat_v


## Roots met between `before` and here. False when one has just tipped the rider in.
func _roots(p: PlayerController, before: float) -> bool:
	for i in KNOT_ROOTS.size():
		var k := spot(KNOT_ROOTS[i][0] * length, KNOT_ROOTS[i][1])
		if not _hit.has(i) and Wayside.flat(_at, k) < Tuning.RIDE_KNOT:
			_hit[i] = true
			_side = (1.0 if off >= float(KNOT_ROOTS[i][1]) else -1.0) * Tuning.RIDE_STEER   # shouldered aside
			if not _bump(p, k, i):
				return false
	for i in BAR_ROOTS.size():
		var at_s: float = BAR_ROOTS[i] * length
		var key := KNOT_ROOTS.size() + i
		if not _hit.has(key) and (before - at_s) * (s - at_s) <= 0.0 and before != s:
			_hit[key] = true
			if Wayside.where(p).y < TOP + Tuning.RIDE_BAR_CLEAR:
				if not _bump(p, spot(at_s, off), key):
					return false
			elif is_inside_tree():
				Sfx.play("whoosh", _at, -10.0, 1.3)
	return true


func _bump(p: PlayerController, at: Vector3, which: int) -> bool:
	_look.shudder(which)
	if is_inside_tree():
		Sfx.play("strike_wood", at + Vector3(0, 0.4, 0), 0.0, 0.85)
		WaterSplash.splash(self, Vector3(at.x, RideLook.WATER, at.z), 0.9, RideLook.SPLASH)
		get_tree().call_group("camera_rig", "add_trauma", 0.3)
	if _slow > 0.0:   # still reeling from the last one: over it goes
		let_go(p, "tipped")
		dunk(p)
		return false
	_slow = Tuning.RIDE_BUMP_SECS
	pace *= Tuning.RIDE_BUMP
	return true


## In the water: a jump course fall's cost, and back on the nearest bank.
func dunk(p: PlayerController) -> void:
	falls += 1
	last_end = "in the water"
	var here := Wayside.where(p)
	if is_inside_tree():
		WaterSplash.splash(self, Vector3(here.x, RideLook.WATER, here.z), 1.6, RideLook.SPLASH)
		Sfx.play("slam_water", here, -4.0, 1.1)
	var back := bank_near(lane.get_closest_offset(Vector3(here.x, TOP, here.z)))
	FallReturn.put(p, back)
	_pass_walls(p, false)
	_wet.erase(p)
	var cost := Tuning.FALL_HP_SHARE * p.max_hp
	p.hp = maxf(p.hp - cost, minf(p.hp, 1.0))
	if p.hp > Tuning.FALL_POISON_FLOOR * p.max_hp:
		p.apply_status(Enums.Status.POISON, cost)
	if p.is_inside_tree():
		p.popup_text("Fell in", Color(0.7, 0.9, 0.5))


func _catch(p: PlayerController) -> void:
	var at := Wayside.where(p) + Vector3(0, 0.9, 0)
	for i in lights.size():
		if caught[i] or Wayside.flat(at, lights[i]) > Tuning.RIDE_CATCH:
			continue
		if LIGHTS[i][2] and at.y < TOP + 0.9 + Tuning.RIDE_BAR_CLEAR:
			continue   # a high one takes the hop
		caught[i] = true
		_look.light_up(i)
		chime(lights[i], caught.count(true))
		if not paid_light[i]:
			paid_light[i] = true
			pay(Tuning.RIDE_LIGHT_PAY, at)
		if not caught.has(false) and not _paid_all:
			_paid_all = true
			finish(at)
			pay(Tuning.RIDE_ALL_BONUS, at)
			EventStage.payoff(self, _at, GOLD, 0)


## Where the leaf is drawn this frame: between its last two ticks, exactly as the rider's DrawnFrame is.
func drawn_at() -> Vector3:
	return _was.lerp(_at, Engine.get_physics_interpolation_fraction())
