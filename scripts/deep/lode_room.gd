class_name LodeRoom
extends Node3D
## What the Lode Warden's hall does by itself (step 667; GDD 18 "The boss arena standard"), on a clock of its own from the first phase on, also
## while the Warden is open. It casts none of it; it only drives the clock (`run`), so nothing moves when the fight is over or held.
##   CART  an ore cart runs one of the two rails that cross the hall, in at one mouth and out at the other. One rail runs in phase 1, both by turns in
##         phase 2, both at once in phase 3. If the Warden is in its way it is wrecked on it: open, that hurts it. Hung on a post across a rail, it calls one.
##   DRAG  loose iron stirs and is dragged over the floor to the lode, through where you stand. Two from phase 2, only one of them at you.
##   ROOF  (phase 3) a piece of the roof where you stand.
## Rules as every floor hazard's: the whole warning on every mode, players only, a share of max HP, never the killing blow from above FLOOR_SAFE_HP.

const RAILS := [-2.4, 2.4]       # z of each rail
const MOUTH := 17.0              # x of the mouths they come out of
const RAIL_STEP := 2.5
const CART_HALF := Vector2(1.3, 1.15)
const CART_LIGHT := 1.7           # m its lantern lights
const LOW := 1.2                 # feet higher than this are over a cart or the iron
const ORDER := [[], ["cart", "drag"], ["drag", "cart"], ["roof", "drag", "cart"]]
const WRECK := 2.4               # s a wrecked cart lies there

var hall: LodeHall
var quiet := false               # tests and pictures: nothing starts
var ran := {"cart": 0, "drag": 0, "roof": 0}
var hits := 0
var carts: Array[Dictionary] = []    # {node, rail, way (+1/-1), t, x, live, hit, mark}
var drags: Array[Dictionary] = []    # {node, from, dir, len, t, at, live, hit, mark}
var roofs: Array[Dictionary] = []    # {fall, left}
var _wrecks: Array[Dictionary] = []  # {node, left}
var _next := Tuning.LW_ROOM_FIRST
var _step := 0
var _rail := 0
var _was_open := false


func _ready() -> void:
	for z: float in RAILS:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = DeepKit.mesh(&"rail")
		mm.instance_count = ceili(2.0 * MOUTH / RAIL_STEP)
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-MOUTH + RAIL_STEP * (i + 0.5), -0.04, z)))
		var m := MultiMeshInstance3D.new()
		m.multimesh = mm
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		for s: float in [-1.0, 1.0]:
			var f := LodeHall.piece(&"frame")
			f.position = Vector3(MOUTH * s, 0, z)
			f.rotation.y = PI * 0.5
			f.scale = Vector3.ONE * 0.8
			add_child(f)


# --- The clock ---------------------------------------------------------------------------------------------

## One step of `delta` s (the Warden's own; its topple slows it).
func run(delta: float, who: LodeWarden) -> void:
	_move_carts(delta, who)
	_move_drags(delta)
	_move_roofs(delta)
	for i in range(_wrecks.size() - 1, -1, -1):
		_wrecks[i].left -= delta
		var n: Node3D = _wrecks[i].node
		n.position.y = minf(_wrecks[i].left - 0.6, 0.0) * 2.0
		if _wrecks[i].left <= 0.0:
			n.queue_free()
			_wrecks.remove_at(i)
	if quiet or not is_instance_valid(who.target):
		return
	_next -= delta
	var open := who.open_left() > 0.0
	if open and not _was_open and who.open_left() >= Tuning.LW_ROOM_LONG:
		_next = Tuning.LW_ROOM_OPEN_AT
		if _on_rail(who) >= 0:
			_send_cart(_on_rail(who), who)
	_was_open = open
	if _next > 0.0 or _waits(who):
		return
	if open:
		_next = Tuning.LW_ROOM_OPEN_GAP
		_drag(who)
		return
	_next = float(Tuning.LW_ROOM_GAP[who.phase]) * FloorHazard.dead_mult(hall.mode)
	var list: Array = ORDER[who.phase]
	var what: String = list[_step % list.size()]
	_step += 1
	if what == "drag" and who.under:      # nothing to be dragged to
		what = "cart"
	match what:
		"cart":
			_send_cart(_rail, who)
			if who.phase >= 3:
				_send_cart(1 - _rail, who, -carts.back().way if not carts.is_empty() else 0.0)
			if who.phase >= 2:
				_rail = 1 - _rail
		"drag": _drag(who)
		"roof": _roof(who.target.global_position)


## Not now: the Pull, the slam's rockfall or Hard's extra attack has the floor, or enough red is on you.
func _waits(who: LodeWarden) -> bool:
	if who.stage == LodeWarden.Stage.ROAR or who._cur is LodeMoves.Pull or not hall.falls.is_empty() or (who.hard != null and who.hard.running()):
		return true
	return red_on(who.target.global_position) >= Tuning.LW_ROOM_RED


## Red marks on `p` right now, the room's and the Warden's.
func red_on(p: Vector3) -> int:
	var n := roofs.filter(func(r: Dictionary) -> bool: return r.fall.look() == &"warn" and r.fall.covers(p)).size()
	if is_inside_tree():
		for m in get_tree().get_nodes_in_group(AttackTelegraph.GROUP):
			if m is AttackTelegraph and not m.is_queued_for_deletion() and m.is_danger() and AttackTelegraph.inside(m.outline(), p, 0.0):
				n += 1
	return n


## What is on the floor for ArenaStandard: warning or live.
func shapes() -> Array:
	var out := []
	for c in carts:
		out.append({"key": c.node, "at": hall.world(Vector3(c.x, 0, RAILS[c.rail])), "half": CART_HALF, "live": c.live})
	for d in drags:
		out.append({"key": d.node, "at": d.at, "r": Tuning.LW_DRAG.width * 0.5, "live": d.live})
	for r in roofs:
		if r.fall.look() == &"warn":
			out.append({"key": r.fall, "at": r.fall.global_position, "r": DeepFall.RADIUS[r.fall.kind], "live": false})
	return out


func _mark(m: AttackTelegraph, stay: float) -> AttackTelegraph:
	m.parry_cue = false
	m.set_process(false)       # it fills at the room's pace (`_fill`)
	m.set_meta("stay", stay)   # how long what comes down it is about (tools/lode_fight.gd)
	return m


static func _fill(m, delta: float) -> void:
	if is_instance_valid(m) and not m.is_queued_for_deletion():
		m._process(delta)


func _hurt(p: PlayerController, share: float) -> void:
	var dmg := FloorHazard.damage_for(p, share * FloorHazard.share_mult(hall.mode, hall.overload), Enums.Element.GROUND)
	if p.hp > p.max_hp * DeepFall.FLOOR_SAFE_HP:
		dmg = minf(dmg, p.hp - 1.0)
	p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false, "telegraphed": true, "hazard": true})
	hits += 1


func _players() -> Array:
	return get_tree().get_nodes_in_group("players").filter(func(p): return p is PlayerController and not p.is_dead()) if is_inside_tree() else []


# --- Carts --------------------------------------------------------------------------------------------------

## The live rail the Warden lies across, or -1.
func _on_rail(who: LodeWarden) -> int:
	var z := hall.here(who.global_position).z
	for i in (1 if who.phase == 1 else 2):
		if absf(z - RAILS[i]) < who.body_radius and not who.under:
			return i
	return -1


## A cart on rail `i`, from the mouth nearer the Warden when it lies on it (`way` 0), so it gets there in time.
func _send_cart(i: int, who: LodeWarden, way := 0.0) -> void:
	if carts.any(func(c: Dictionary) -> bool: return c.rail == i):
		return
	if way == 0.0:
		way = (1.0 if hall.here(who.global_position).x < 0.0 else -1.0) if _on_rail(who) == i else (1.0 if ran.cart % 2 == 0 else -1.0)
	var n := LodeHall.piece(&"cart")
	n.rotation.y = PI * 0.5 * way
	var lamp := OmniLight3D.new()
	lamp.light_color = DeepKit.WICK
	lamp.light_energy = 2.0
	lamp.omni_range = 5.0
	lamp.position = Vector3(0, 1.6, 0)
	n.add_child(lamp)
	n.position = Vector3(-MOUTH * way, 0.1, RAILS[i])
	var lantern := LodeHall.piece(&"great_lamp")
	lantern.position = Vector3(0, 1.45, 0.75)
	lantern.scale = Vector3.ONE * 0.6
	n.add_child(lantern)
	add_child(n)
	var mark := _mark(AttackTelegraph.line(hall, hall.world(Vector3(-MOUTH * way, 0, RAILS[i])), Vector3(way, 0, 0), 2.0 * MOUTH, Tuning.LW_CART.width, Tuning.LW_CART.tell),
		2.0 * MOUTH / Tuning.LW_CART.speed)
	carts.append({"node": n, "rail": i, "way": way, "t": 0.0, "x": -MOUTH * way, "live": false, "hit": [], "mark": mark,
		"circle": hall._circle(n, CART_LIGHT, 1.0, n.position)})      # so you see it come in the dark
	ran.cart += 1
	Sfx.play("lamp_roll", hall.world(n.position), 4.0, 0.6)


func _move_carts(delta: float, who: LodeWarden) -> void:
	for k in range(carts.size() - 1, -1, -1):
		var c := carts[k]
		var n: Node3D = c.node
		_fill(c.mark, delta)
		c.t += delta
		if c.t < Tuning.LW_CART.tell:
			n.position.y = 0.1 + 0.05 * absf(sin(c.t * 40.0))      # it rattles in its mouth
			continue
		if not c.live:
			c.live = true
			Sfx.play("lode_run", hall.world(n.position), 2.0, 1.35)
		var was: float = c.x
		c.x += c.way * Tuning.LW_CART.speed * delta
		n.position = Vector3(c.x, 0.1 + 0.04 * absf(sin(c.x * 2.6)), RAILS[c.rail])
		for p: PlayerController in _players():
			var at := hall.here(p.global_position)
			var m := p.telegraph_margin()
			if p in c.hit or at.y > LOW or absf(at.z - RAILS[c.rail]) > CART_HALF.y + m or at.x < minf(was, c.x) - CART_HALF.x - m or at.x > maxf(was, c.x) + CART_HALF.x + m:
				continue
			c.hit.append(p)
			_hurt(p, Tuning.LW_CART.share)
			p.shove(Vector3(c.way * 0.5, 0, 1.0 if at.z >= RAILS[c.rail] else -1.0).normalized() * Tuning.LW_CART.throw)
		var w := hall.here(who.global_position)
		if not who.under and absf(w.z - RAILS[c.rail]) < who.body_radius and absf(w.x - c.x) < who.body_radius + CART_HALF.x * 0.5:
			_wreck(c)
			carts.remove_at(k)
			who.cart_struck(hall.world(Vector3(c.x, 0.8, RAILS[c.rail])), Vector3(c.way, 0, 0))
		elif absf(c.x) > MOUTH:
			_gone(c)
			carts.remove_at(k)


func _gone(c: Dictionary) -> void:
	if hall.light != null and is_instance_valid(hall.light):
		hall.light.remove_lamp(c.circle)
	(c.node as Node3D).queue_free()


func _wreck(c: Dictionary) -> void:
	var n := LodeHall.piece(&"cart_wreck")
	n.position = Vector3(c.x - c.way * 0.6, 0, RAILS[c.rail])
	n.rotation.y = PI * 0.5 * c.way + 0.5
	add_child(n)
	_gone(c)
	_wrecks.append({"node": n, "left": WRECK})


# --- Dragged iron --------------------------------------------------------------------------------------------

## Iron through where the player stands, to the lode; from phase 2 a second piece from another side.
func _drag(who: LodeWarden) -> void:
	var off := LodeWarden._flat(who.target.global_position - who.global_position)
	var yaw := atan2(off.x, off.z) if off.length() > 0.3 else 0.0
	_drag_from(who, yaw, maxf(Tuning.LW_DRAG.out, off.length() + 3.0))
	if who.phase >= 2:
		_drag_from(who, yaw + deg_to_rad(Tuning.LW_DRAG.side) * (1.0 if _step % 2 == 0 else -1.0), Tuning.LW_DRAG.out)


## The first turn near `yaw` with room for a lane and no post in it.
func _drag_from(who: LodeWarden, yaw: float, out: float) -> void:
	var mid := LodeWarden._flat(who.global_position)
	var best := Vector3.ZERO
	for turn: float in [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9, 1.3, -1.3, 1.8, -1.8, 2.4, -2.4, PI]:
		var way := Vector3(sin(yaw + turn), 0, cos(yaw + turn))
		var reach := out
		while reach > 1.0 and not who._clamp_in_arena(mid + way * reach, 0.4).is_equal_approx(mid + way * reach):
			reach -= 0.5
		var from := mid + way * reach
		var clear := range(hall.posts.size()).all(func(i: int) -> bool: return hall.posts[i].state == LodeHall.Post.FELLED or not AttackTelegraph.point_in_line(hall.post_at(i), from, mid - from, (mid - from).length(), Tuning.LW_DRAG.width, LodeHall.POST_BODY))
		if (from - mid).length() > who.hit_radius() + 3.0 and clear:
			best = from
			break
		if (from - mid).length() > (best - mid).length() or best == Vector3.ZERO:
			best = from
	var dir := (mid - best).normalized()
	var length := maxf((mid - best).length() - who.body_radius * 0.8, 1.0)
	var n := LodeHall.scrap()
	n.scale = Vector3.ONE * 0.8
	add_child(n)
	n.position = hall.here(best) + Vector3(0, -0.6, 0)
	var mark := _mark(AttackTelegraph.line(hall, best, dir, length, Tuning.LW_DRAG.width, Tuning.LW_DRAG.tell), length / Tuning.LW_DRAG.speed)
	drags.append({"node": n, "from": best, "dir": dir, "len": length, "t": 0.0, "at": best, "live": false, "hit": [], "mark": mark})
	ran.drag += 1
	Sfx.play("iron_fly", best, -3.0, 0.7)


func _move_drags(delta: float) -> void:
	for k in range(drags.size() - 1, -1, -1):
		var d := drags[k]
		var n: Node3D = d.node
		_fill(d.mark, delta)
		d.t += delta
		var u: float = d.t / Tuning.LW_DRAG.tell
		if u < 1.0:      # it works itself out of the floor and starts to shiver
			n.position = hall.here(d.from) + Vector3(0.05 * sin(d.t * 47.0), lerpf(-0.6, 0.35, smoothstep(0.0, 0.7, u)), 0.05 * sin(d.t * 39.0))
			continue
		d.live = true
		var gone := minf((d.t - Tuning.LW_DRAG.tell) * Tuning.LW_DRAG.speed, d.len)
		var was: Vector3 = d.at
		d.at = d.from + d.dir * gone
		n.position = hall.here(d.at) + Vector3(0, 0.35, 0)
		n.rotation += Vector3(6.0, 3.0, 0.0) * delta
		for p: PlayerController in _players():
			if p in d.hit or p.global_position.y > d.from.y + LOW:
				continue
			if AttackTelegraph.point_in_line(p.global_position, was, d.dir, d.at.distance_to(was), Tuning.LW_DRAG.width, p.telegraph_margin()):
				d.hit.append(p)
				_hurt(p, Tuning.LW_DRAG.share)
		if gone >= d.len:
			Sfx.play("lode_clang", d.at + Vector3(0, 1.0, 0), -7.0, 1.3)
			ImpactFx.burst(hall, d.at + Vector3(0, 0.6, 0), -d.dir + Vector3.UP, LodeWarden.DUST, 6)
			n.queue_free()
			drags.remove_at(k)


# --- The roof -------------------------------------------------------------------------------------------------

func _roof(at: Vector3) -> void:
	var f := DeepFall.make(DeepFall.Kind.CRYSTAL if ran.roof % 2 == 0 else DeepFall.Kind.ROCK, hall.here(at), _step * 1.3, 0.0, hall.mode, hall.overload)
	f.phase_offset = maxf(f.rest() - 0.02, 0.0)
	f.ready.connect(f.set_physics_process.bind(false))      # `_move_roofs` drives it, at the room's pace
	add_child(f)
	roofs.append({"fall": f, "left": f.period() - f.phase_offset - 0.05})
	ran.roof += 1


func _move_roofs(delta: float) -> void:
	for k in range(roofs.size() - 1, -1, -1):
		var r := roofs[k]
		r.fall.advance(delta)
		r.left -= delta
		if r.left <= 0.0:
			r.fall.queue_free()
			roofs.remove_at(k)


func clear() -> void:
	for d in carts + drags:
		if d.has("circle"):
			_gone(d)
		else:
			(d.node as Node3D).queue_free()
		if is_instance_valid(d.mark):
			d.mark.queue_free()
	for r in roofs:
		(r.fall as Node3D).queue_free()
	for w in _wrecks:
		(w.node as Node3D).queue_free()
	carts.clear()
	drags.clear()
	roofs.clear()
	_wrecks.clear()
	_next = Tuning.LW_ROOM_FIRST
	_step = 0
	_rail = 0
	_was_open = false
