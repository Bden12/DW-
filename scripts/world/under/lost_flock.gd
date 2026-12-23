class_name LostFlock
extends Node3D
## The Lost Flock (step 434, docs/PLAN-knellborn.md): six lambs of ghost-light that run from you. Get behind them and drive them into the fold; one that
## is in stays in. Walk one down and it trots before you; crowd it (closer than BOLT) and it bolts past you. They keep to their own, drift home when left
## alone, and slip out of a corner by themselves, so nothing can be stuck and nothing is lost by waiting. They are light, not enemies: nothing can strike
## them. It sleeps until the yard's fight is won (`wake`), then the hurdles rise.
## Local space: the yard's middle; the fold lies against its west wall, its mouth to the east.

signal said(text: String)
signal penned(n: int)
signal solved

const COUNT := 6
const FLEE := 6.5          # they feel you this near
const BOLT := 2.3          # nearer than this they bolt
const TROT := [2.0, 5.0]   # m/s at the edge of FLEE, and close (you run at about 6)
const BOLT_SPEED := 8.5
const BOLT_TIME := 0.7
const SLIP_TIME := 1.1     # s a cornered one runs along the wall
const HERD := 5.0          # they lean towards a neighbour this near
const LONELY := 5.0        # s without you before they drift home
const BODY := 0.45
const FOLD := Rect2(-14.4, -4.5, 7.4, 9.0)      # x, z, width, depth
const MOUTH := 2.4         # half the gap in its east side
const WING := Vector2(-3.2, 6.6)                # where the two wings of the funnel end (x, +-z)
const HOMES := [Vector3(3, 0, -7), Vector3(5.5, 0, -5), Vector3(8, 0, 4), Vector3(10.5, 0, 6.5), Vector3(1.5, 0, 7.5), Vector3(11, 0, -6)]

class Lamb:
	extends RefCounted
	var at := Vector3.ZERO
	var home := Vector3.ZERO
	var heading := Vector3(0, 0, -1)
	var in_fold := false
	var bolt := 0.0
	var alone := 99.0
	var gait := 0.0
	var speed := 0.0
	var slot := Vector3.ZERO
	var node: Node3D
	var legs: Array = []

var half := Vector2(15.0, 12.5)
var lambs: Array[Lamb] = []
var awake := false
var done := false
var bolts := 0
var rng := RandomNumberGenerator.new()
var bot_wp := {}           # the bot's waypoint, kept behind the lamb it is driving (WetherBarrow.route)
var walls: Array = []      # [a, b] the hurdles, once they stand
var _hurdles: Node3D
var _bodies: Array[StaticBody3D] = []
var _plaque: Label3D


func _ready() -> void:
	rng.seed = 5
	for i in COUNT:
		var l := Lamb.new()
		l.home = HOMES[i]
		l.at = l.home
		l.slot = Vector3(FOLD.position.x + 1.7 + 2.0 * (i % 3), 0, -2.0 if i < 3 else 2.0)
		l.heading = Vector3(cos(i * 2.0), 0, sin(i * 2.0))
		l.node = Node3D.new()
		l.node.position = l.at
		l.node.visible = false
		add_child(l.node)
		l.legs = BarrowKit.lamb(l.node, 1.25)[1]
		lambs.append(l)
	_hurdles = Node3D.new()
	_hurdles.position.y = -1.5
	add_child(_hurdles)
	var x := FOLD.end.x
	for s in [-1.0, 1.0]:
		walls.append([Vector3(FOLD.position.x, 0, s * FOLD.end.y), Vector3(x, 0, s * FOLD.end.y)])
		walls.append([Vector3(x, 0, s * FOLD.end.y), Vector3(x, 0, s * MOUTH)])
		walls.append([Vector3(x, 0, s * MOUTH), Vector3(WING.x, 0, s * WING.y)])
	for w in walls:
		BarrowKit.hurdle(_hurdles, w[0], w[1])
	_plaque = BarrowKit.sign_text(self, "", BarrowKit.GHOST, 3.4, 60)
	_plaque.position = Vector3(FOLD.get_center().x, 3.2, 0)


func wake() -> void:
	if awake or done:
		return
	awake = true
	for l in lambs:
		l.node.visible = true
		l.node.scale = Vector3.ONE * 0.05
		if is_inside_tree():
			l.node.create_tween().tween_property(l.node, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if is_inside_tree():
		_hurdles.create_tween().tween_property(_hurdles, "position:y", 0.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Sfx.play("bell_hit", global_position + Vector3(0, 1, 0), -4.0, 1.6)
	for w in walls:
		_solid(w[0], w[1])
	_say()
	said.emit("Six lost lambs stir. They run from you: get behind them and drive them into the fold. Don't crowd them.")


## The hurdles stop a walker (a jump clears them).
func _solid(a: Vector3, b: Vector3) -> void:
	var body := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(a.distance_to(b), 1.0, 0.25)
	c.shape = box
	body.add_child(c)
	body.position = (a + b) * 0.5 + Vector3(0, 0.5, 0)
	body.rotation.y = -atan2(b.z - a.z, b.x - a.x)
	body.set_meta(Projectile.SHOTS_PASS, true)
	add_child(body)
	_bodies.append(body)


func count_in() -> int:
	return lambs.filter(func(l): return l.in_fold).size()


func _say() -> void:
	if _plaque:
		_plaque.text = "" if done else "Fold: %d of %d" % [count_in(), COUNT]


func _physics_process(delta: float) -> void:
	if not awake:
		return
	var who: Array = []
	for p in get_tree().get_nodes_in_group("players"):
		if not p.is_dead():
			who.append(to_local(p.global_position))
	advance(delta, who)
	if not bot_wp.is_empty() and not who.is_empty() and not done:
		bot_wp.at = to_global(herd_spot(who[0]))


## `who`: where the players stand, local.
func advance(delta: float, who: Array) -> void:
	if not awake or done:
		return
	for l in lambs:
		_step(l, delta, who)
		_pose(l, delta)
	if count_in() == COUNT:
		_finish()


func _step(l: Lamb, delta: float, who: Array) -> void:
	if l.in_fold:
		var to := l.slot - l.at
		l.speed = minf(to.length() * 2.0, 2.0)
		if to.length() > 0.1:
			l.at += to.normalized() * l.speed * delta
			l.heading = to.normalized()
		return
	var near := INF
	var away := Vector3.ZERO
	for p in who:
		var d := l.at - Vector3(p.x, 0, p.z)
		d.y = 0.0
		if d.length() < near:
			near = d.length()
			away = d.normalized() if d.length() > 0.05 else l.heading
	var v := Vector3.ZERO
	l.alone += delta
	if l.bolt > 0.0:
		l.bolt -= delta
		v = l.heading * BOLT_SPEED
	elif near < BOLT:
		# Crowded: past your shoulder, to whichever side is more open.
		bolts += 1
		l.bolt = BOLT_TIME
		l.alone = 0.0
		var side := away.cross(Vector3.UP)
		if (l.at + side * 4.0).length() > (l.at - side * 4.0).length():
			side = -side
		l.heading = (side + away * 0.35).normalized()
		v = l.heading * BOLT_SPEED
		if is_inside_tree():
			Sfx.play("peal_bell", to_global(l.at), -10.0, 2.1)
	elif near < FLEE:
		l.alone = 0.0
		var k := 1.0 - (near - BOLT) / (FLEE - BOLT)
		var dir := away
		var mate := _mate(l)
		if mate != Vector3.INF:
			dir = (dir + (mate - l.at).normalized() * 0.18).normalized()
		dir = _open_way(l, dir)
		v = dir * lerpf(TROT[0], TROT[1], k)
		if _nose(l, away):   # nowhere left before you: out along the wall, in one go
			l.bolt = SLIP_TIME
			l.heading = _slip(l, away)
			v = l.heading * BOLT_SPEED
	elif l.alone > LONELY and l.at.distance_to(l.home) > 1.0:
		v = _open_way(l, (l.home - l.at).normalized()) * 1.2
	if v.length() > 0.01:
		l.heading = v.normalized()
	l.speed = v.length()
	l.at = _keep_out(l.at + v * delta)
	if FOLD.grow(-0.9).has_point(Vector2(l.at.x, l.at.z)):
		l.in_fold = true
		if is_inside_tree():
			Sfx.play("peal_bell", to_global(l.at), -2.0, 1.2 + 0.08 * count_in())
			WaveRing.pulse(self, to_global(l.at), 0.3, 2.5, 0.6, BarrowKit.GHOST, 0.25)
		penned.emit(count_in())
		_say()


## The nearest other lamb still out, or INF.
func _mate(l: Lamb) -> Vector3:
	var best := Vector3.INF
	for o in lambs:
		if o != l and not o.in_fold and o.at.distance_to(l.at) < HERD and o.at.distance_to(l.at) > 1.2 \
				and (best == Vector3.INF or o.at.distance_to(l.at) < best.distance_to(l.at)):
			best = o.at
	return best


## Pressed against the yard's own wall with you straight behind?
func _nose(l: Lamb, away: Vector3) -> bool:
	var x := absf(l.at.x) > half.x - 0.7 and l.at.x * away.x > 0.0
	var z := absf(l.at.z) > half.y - 0.7 and l.at.z * away.z > 0.0
	return (x and z) or (x and absf(away.z) < 0.35) or (z and absf(away.x) < 0.35)


## Which way it slips: along the wall you leave more open, towards the yard's middle when there is nothing in it.
func _slip(l: Lamb, away: Vector3) -> Vector3:
	var x := absf(l.at.x) > half.x - 0.7
	var z := absf(l.at.z) > half.y - 0.7
	if x and z:
		return Vector3(0, 0, -signf(l.at.z)) if absf(away.x) > absf(away.z) else Vector3(-signf(l.at.x), 0, 0)
	return Vector3(0, 0, -signf(l.at.z)) if x else Vector3(-signf(l.at.x), 0, 0)


## `dir`, turned along whatever stands in the way: a wall is followed towards the yard's middle, so a corner lets it out by itself.
func _open_way(l: Lamb, dir: Vector3) -> Vector3:
	var out := dir
	var look := 1.3
	if absf(l.at.x + dir.x * look) > half.x - BODY:
		out.x = 0.0
	if absf(l.at.z + dir.z * look) > half.y - BODY:
		out.z = 0.0
	if out.length() < 0.35:   # nose to the wall
		out = Vector3(-signf(l.at.x), 0, 0) if absf(l.at.z) > absf(l.at.x) * half.y / half.x else Vector3(0, 0, -signf(l.at.z))
	for w in walls:
		if _off_segment(l.at + out.normalized() * look, w[0], w[1]).length() < 0.7:
			var along: Vector3 = (w[1] - w[0]).normalized()
			out = along * signf(along.dot(out)) if absf(along.dot(out)) > 0.05 else along
	return out.normalized()


static func _off_segment(p: Vector3, a: Vector3, b: Vector3) -> Vector3:
	var d := b - a
	return p - (a + d * clampf((p - a).dot(d) / d.length_squared(), 0.0, 1.0))


## Inside the yard and out of the hurdles.
func _keep_out(p: Vector3) -> Vector3:
	p.x = clampf(p.x, -half.x + BODY, half.x - BODY)
	p.z = clampf(p.z, -half.y + BODY, half.y - BODY)
	p.y = 0.0
	for w in walls:
		var off := _off_segment(p, w[0], w[1])
		if off.length() < BODY and off.length() > 0.001:
			p += off.normalized() * (BODY - off.length())
	return p


func _pose(l: Lamb, delta: float) -> void:
	if l.node == null:
		return
	l.gait += delta * (3.0 + l.speed * 2.4)
	var hop := absf(sin(l.gait)) * clampf(l.speed * 0.05, 0.0, 0.28)
	l.node.position = l.at + Vector3(0, hop + 0.04 * sin(l.gait * 0.5), 0)
	l.node.rotation.y = lerp_angle(l.node.rotation.y, atan2(-l.heading.x, -l.heading.z), MoveFeel.smooth(9.0, delta))
	var swing := clampf(l.speed * 0.14, 0.0, 0.7)
	for i in l.legs.size():
		(l.legs[i] as Node3D).rotation.x = sin(l.gait * 2.0 + (0.0 if i in [0, 3] else PI)) * swing


func _finish() -> void:
	done = true
	for b in _bodies:
		b.queue_free()
	_bodies.clear()
	_say()
	if is_inside_tree():
		Sfx.play("plate_solved", global_position, 1.0)
		var tw := _hurdles.create_tween()
		tw.tween_interval(0.6)
		tw.tween_property(_hurdles, "position:y", -1.5, 0.9)
	for l in lambs:
		if is_inside_tree():
			# Found at last: they go up like sparks.
			var tw := l.node.create_tween()
			tw.tween_interval(0.5 + 0.12 * lambs.find(l))
			tw.tween_property(l.node, "position:y", 5.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(l.node, "scale", Vector3.ONE * 0.05, 1.6)
			tw.tween_callback(l.node.hide)
	solved.emit()


# --- Driving (the bot, and the test that says it can be done) -----------------------------------------------------

## Where to stand to drive the lamb nearest the fold: behind it, on the line to the mouth, going round it rather than through it.
func herd_spot(me: Vector3) -> Vector3:
	var l: Lamb = null
	for o in lambs:
		if not o.in_fold and (l == null or o.at.distance_to(_gate()) < l.at.distance_to(_gate())):
			l = o
	if l == null:
		return me
	var goal := _gate()
	if l.at.x < _gate().x + 1.0 and absf(l.at.z) < MOUTH + 1.5:
		goal = Vector3(FOLD.get_center().x, 0, 0)
	elif walls.any(func(w): return Geometry2D.segment_intersects_segment(_flat(l.at), _flat(goal), _flat(w[0]), _flat(w[1])) != null):
		goal = Vector3(WING.x + 3.5, 0, signf(l.at.z) * (WING.y + 1.5))   # behind the fold: round the wing's tip first
	var back := l.at - goal
	back = back.normalized() if back.length() > 0.1 else Vector3.RIGHT
	var spot := l.at + back * 3.6
	var from := me - l.at
	from.y = 0.0
	var turn := from.normalized().signed_angle_to(back, Vector3.UP) if from.length() > 0.1 else 0.0
	if absf(turn) > 0.6:   # round it, out of its sight
		spot = l.at + from.normalized().rotated(Vector3.UP, signf(turn) * 0.6) * (FLEE + 0.8)
	return Vector3(clampf(spot.x, -half.x + 0.8, half.x - 0.8), 0, clampf(spot.z, -half.y + 0.8, half.y - 0.8))


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


static func _gate() -> Vector3:
	return Vector3(FOLD.end.x + 1.2, 0, 0)
