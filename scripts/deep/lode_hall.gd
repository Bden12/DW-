class_name LodeHall
extends Node3D
## The hall behind the Drowned Gate, where the Lode Warden lives (step 435, GDD 20): what the fight is over, kept apart from the
## boss. Four iron lamp-posts that light it and that its magnet slams onto, the mine's iron on the walls, the roof, and the
## great lamps that roll free of its back.
##   A post is LIT, then DARK after one slam (it still stands, and still catches), then FELLED by the second.
## Step 667: its own hazards are the LodeRoom's (`room`: ore carts, dragged iron, the roof), and small lights lie about in it: what crawls in with a
## lamp on its back drops it where it dies (`carry`, `drops`). They burn down; the Warden drives both clocks (`burn`, `room.run`).
## With a DeepLight (the Deep) every lamp is a safe circle in the Hush; without one (a test, another mode) it is only a lamp.

enum Post { LIT, DARK, FELLED }

const POSTS := [Vector3(-7.0, 0, -5.5), Vector3(7.0, 0, -5.5), Vector3(-7.0, 0, 5.5), Vector3(7.0, 0, 5.5)]
## Where the iron hangs, as shares of the hall's half size, and the turn that faces it into the room.
const IRON := [[Vector3(-0.62, 0, -1), 0.0], [Vector3(0.0, 0, -1), 0.0], [Vector3(0.62, 0, -1), 0.0], [Vector3(-1, 0, -0.25), 90.0],
	[Vector3(1, 0, -0.25), -90.0], [Vector3(-1, 0, 0.5), 90.0], [Vector3(1, 0, 0.5), -90.0]]
const POST_BODY := 0.55          # metres: its solid middle
const POST_LAMP := 4.2           # how high its lamp hangs
const POST_ENERGY := 3.4
const FREE_ENERGY := 2.2
const FREE_MARGIN := 2.0         # metres a lamp that rolls free stops short of the hall's edge
const FREE_R := 0.42
const FLAME := Color(1.0, 0.72, 0.36)

var half := Vector2(15.5, 13.0)
var light: DeepLight
var beetle: Glimmerwick
var mode: Enums.Mode = Enums.Mode.NORMAL
var overload := 0
var asleep := false                      # starts dark: the posts catch one after another when the fight begins (`wake`)
var posts: Array[Dictionary] = []        # {at, state, node, omni, circle, body}
var irons: Array[Dictionary] = []        # {at (the floor below it, in the hall's space), yaw, node}
var iron_home := true                    # on the walls (false: the Warden wears it)
var free_lamps: Array[Dictionary] = []   # {node, omni, circle, to}
var falls: Array[DeepFall] = []
var room: LodeRoom
var drops: Array[Dictionary] = []        # {node, omni, circle, left, seen (a Rush has gone for it)}
var carried: Array[Dictionary] = []      # {who, node, circle}
var drops_made := 0
var drunk := false
var _rng := Sim.dice()
var _all := {}                           # the circle that lights the whole hall once it is won
var _fall_t: Array[float] = []


func _ready() -> void:
	_rng.seed = 435
	add_to_group("lode_hall")
	for at: Vector3 in POSTS:
		_build_post(at)
	for w: Array in IRON:
		var n := scrap()
		irons.append({"at": Vector3(w[0].x * half.x, 0, w[0].z * half.y), "yaw": deg_to_rad(w[1]), "node": n})
		add_child(n)
		_hang(irons.back())
	room = LodeRoom.new()
	room.hall = self
	add_child(room)
	_all = _circle(null, maxf(half.x, half.y) * 1.5, 0.0, Vector3.ZERO)


func _exit_tree() -> void:
	if light == null or not is_instance_valid(light):
		return
	light.remove_lamp(_all)
	for l in posts + free_lamps + drops + carried:
		light.remove_lamp(l.circle)


## A tangle of the mine's iron, in the brighter metal of what the lode has scoured.
static func scrap() -> MeshInstance3D:
	var m := piece(&"iron_scrap")
	m.material_override = DeepKit.material("scrap")
	return m


static func piece(id: StringName) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = String(id)
	m.mesh = DeepKit.mesh(id)
	return m


func _build_post(at: Vector3) -> void:
	var n := piece(&"gate_post" if asleep else &"gate_post_lit")
	n.position = at
	add_child(n)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = POST_BODY
	cyl.height = 3.0
	shape.shape = cyl
	shape.position.y = 1.5
	body.add_child(shape)
	body.position = at
	add_child(body)
	posts.append({"at": at, "state": Post.LIT, "node": n, "body": shape,
		"omni": _omni(at + Vector3(0, POST_LAMP, 0), 0.0 if asleep else POST_ENERGY, 15.0),
		"circle": _circle(null, Tuning.LW_POST_LIGHT, 0.0 if asleep else 1.0, at)})


func _omni(at: Vector3, energy: float, reach: float) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.light_color = DeepKit.WICK
	o.light_energy = energy
	o.omni_range = reach
	o.omni_attenuation = 1.2
	o.light_volumetric_fog_energy = 0.6
	o.position = at
	add_child(o)
	return o


func _circle(node: Node3D, radius: float, power: float, at: Vector3) -> Dictionary:
	if light == null:
		return {"node": node, "at": at, "radius": radius, "power": power}
	return light.add_lamp(node, radius, power, world(at))


## A spot of the hall in the world (and back), in the tree or out of it.
func world(at: Vector3) -> Vector3:
	return to_global(at) if is_inside_tree() else position + at


func here(at: Vector3) -> Vector3:
	return to_local(at) if is_inside_tree() else at - position


func _fade(p: Dictionary, power: float, energy: float, seconds: float) -> void:
	var circle: Dictionary = p.circle
	if not is_inside_tree() or seconds <= 0.0:
		circle.power = power
		(p.omni as OmniLight3D).light_energy = energy
		return
	var t := create_tween().set_parallel()
	t.tween_method(func(v: float) -> void: circle.power = v, float(circle.power), power, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(p.omni, "light_energy", energy, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _after(seconds: float, what: Callable) -> void:
	if not is_inside_tree():
		what.call()
		return
	var t := create_tween()
	t.tween_interval(seconds)
	t.tween_callback(what)


# --- Waking, winning, trying again -----------------------------------------------------------------------

## The fight begins: the four posts catch, one after another.
func wake() -> void:
	if not asleep:
		return
	asleep = false
	for i in posts.size():
		_after(0.22 * i + 0.05, _light_post.bind(i))


func _light_post(i: int) -> void:
	var p := posts[i]
	if p.state == Post.FELLED:
		return
	p.state = Post.LIT
	(p.node as MeshInstance3D).mesh = DeepKit.mesh(&"gate_post_lit")
	_fade(p, 1.0, POST_ENERGY, 0.6)
	if is_inside_tree():
		Sfx.play("lamp_catch", world(p.at + Vector3(0, POST_LAMP, 0)), 0.0, 0.8 + 0.06 * i)


## The Warden is down: what it drank comes back, the whole hall is lit and stays so.
func restore() -> void:
	drunk = false
	asleep = false
	clear_falls()
	clear_lights()
	room.clear()
	for i in posts.size():
		_after(0.5 + 0.35 * i, _light_post.bind(i))
	if is_inside_tree():
		create_tween().tween_method(func(v: float) -> void: _all.power = v, 0.0, 1.0, 2.6).set_trans(Tween.TRANS_CUBIC)
	else:
		_all.power = 1.0
	_beetle_light(1.0, 1.5)


## As it was before the fight (you fell, and will try again).
func reset() -> void:
	clear_falls()
	clear_lights()
	room.clear()
	drunk = false
	for f in free_lamps:
		if light != null:
			light.remove_lamp(f.circle)
		(f.node as Node3D).queue_free()
		(f.omni as Node3D).queue_free()
	free_lamps.clear()
	hang_iron()
	for p in posts:
		p.state = Post.LIT
		(p.node as Node3D).transform = Transform3D(Basis.IDENTITY, p.at)
		(p.node as MeshInstance3D).mesh = DeepKit.mesh(&"gate_post_lit")
		(p.body as CollisionShape3D).set_deferred("disabled", false)
		_fade(p, 1.0, POST_ENERGY, 0.0)
	_beetle_light(1.0, 0.0)


# --- The posts ------------------------------------------------------------------------------------------

func lit_posts() -> int:
	return posts.filter(func(p: Dictionary) -> bool: return p.state == Post.LIT).size()


func standing() -> int:
	return posts.filter(func(p: Dictionary) -> bool: return p.state != Post.FELLED).size()


func post_at(i: int) -> Vector3:
	return world(posts[i].at)


## The first post still standing that a lane from `from` (world) runs onto, or -1. One it is already up against doesn't count.
func post_in_lane(from: Vector3, dir: Vector3, length: float, width: float) -> int:
	var best := -1
	var near := length
	for i in posts.size():
		if posts[i].state == Post.FELLED:
			continue
		var to := post_at(i) - from
		to.y = 0.0
		var along := to.dot(dir)
		if along > 2.0 and along < near and absf(to.cross(dir).y) <= width * 0.5 + 0.2:
			near = along
			best = i
	return best


## The lode slams onto post `i`: its lamp goes out, or, dark already, it comes down along `dir`.
func slam_post(i: int, dir: Vector3) -> void:
	var p := posts[i]
	if p.state == Post.FELLED:
		return
	var node := p.node as MeshInstance3D
	var top: Vector3 = p.at + Vector3(0, POST_LAMP, 0)
	var over := Vector3(dir.z, 0, -dir.x).normalized()      # the axis it tips over
	node.mesh = DeepKit.mesh(&"gate_post")
	if p.state == Post.LIT:
		p.state = Post.DARK
		_fade(p, 0.0, 0.0, 0.35)
		if is_inside_tree():
			Sfx.play("lamp_burst", world(top), 2.0)
			RewardFx.burst(self, world(top), FLAME, 26, 5.0, 0.8)
			var shake := create_tween()      # it rings, and leans where it was hit
			shake.tween_method(func(a: float) -> void: node.basis = Basis(over, a), 0.0, 0.1, 0.09)
			shake.tween_method(func(a: float) -> void: node.basis = Basis(over, a), 0.1, 0.045, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		return
	p.state = Post.FELLED
	(p.body as CollisionShape3D).set_deferred("disabled", true)
	_fade(p, 0.0, 0.0, 0.0)
	if not is_inside_tree():
		node.basis = Basis(over, deg_to_rad(86.0))
		return
	var t := create_tween()
	t.tween_method(func(a: float) -> void: node.basis = Basis(over, a), 0.045, deg_to_rad(86.0), 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		var at := world(p.at + dir * 3.4)
		Sfx.play("post_fall", at, 3.0)
		FinisherFx.quake(self, at, 1.6)
		get_tree().call_group("camera_rig", "add_trauma", 0.3))


# --- The iron on the walls ------------------------------------------------------------------------------

func _hang(w: Dictionary) -> void:
	var turn := Basis(Vector3.UP, w.yaw)
	(w.node as Node3D).transform = Transform3D(turn * Basis(Vector3.BACK, 1.15 + 0.1 * sin(w.at.x * 3.1 + w.at.z * 1.7)), w.at + turn * Vector3(0, 1.3, -0.5))


func iron_at(i: int) -> Vector3:
	return world(irons[i].at)


## Piece `i` is torn off its wall and flies to `to` (world), low over the floor.
func fly_iron(i: int, to: Vector3, seconds: float) -> void:
	iron_home = false
	var n: Node3D = irons[i].node
	if not is_inside_tree():
		n.visible = false
		return
	var from := n.global_position
	var was := n.global_basis.orthonormalized()
	var axis := Vector3(0.4, 1, 0.2).normalized()
	Sfx.play("iron_fly", from, 0.0, 0.9 + 0.04 * i)
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		n.global_transform = Transform3D(was * Basis(axis, k * 6.0), from.lerp(to + Vector3(0, 1.6, 0), k)), 0.0, 1.0, seconds)
	t.tween_callback(n.hide)


## The iron is flung back at the walls from `from` (world).
func fling_iron(from: Vector3) -> void:
	hang_iron()
	if not is_inside_tree():
		return
	var start := here(from) + Vector3(0, 1.6, 0)
	var axis := Vector3(0.3, 1, 0).normalized()
	for i in irons.size():
		var n: Node3D = irons[i].node
		var home := n.transform
		var t := create_tween()
		t.tween_method(func(k: float) -> void:
			n.transform = Transform3D(home.basis * Basis(axis, (1.0 - k) * 7.0), start.lerp(home.origin, k)), 0.0, 1.0, 0.45)
		if i % 2 == 0:
			t.tween_callback(func() -> void: Sfx.play("lode_clang", n.global_position, -7.0, 1.3 + 0.05 * i))


func hang_iron() -> void:
	iron_home = true
	for w in irons:
		(w.node as Node3D).show()
		_hang(w)


# --- Lamps broken free ----------------------------------------------------------------------------------

## A lamp off its back: it drops at `from` (world), rolls to `to` and burns there, a small safe circle for the rest of the fight.
func free_lamp(from: Vector3, to: Vector3) -> void:
	var a := here(from)
	var b := here(to)
	b = Vector3(clampf(b.x, -half.x + FREE_MARGIN, half.x - FREE_MARGIN), FREE_R, clampf(b.z, -half.y + FREE_MARGIN, half.y - FREE_MARGIN))
	var n := piece(&"great_lamp")
	n.position = b
	add_child(n)
	var o := _omni(b + Vector3(0, 0.7, 0), FREE_ENERGY, 6.5)
	free_lamps.append({"node": n, "omni": o, "circle": _circle(n, Tuning.LW_FREE_LIGHT, 1.0, b), "to": b})
	if not is_inside_tree():
		return
	n.position = a
	var run := Vector3(b.x - a.x, 0, b.z - a.z)
	var axis := Vector3(run.z, 0, -run.x).normalized() if run.length() > 0.1 else Vector3.RIGHT
	Sfx.play("lamp_roll", world(b), 0.0)
	create_tween().tween_method(func(k: float) -> void:
		var drop := minf(k * 2.4, 1.0)      # off its back, two bounces, then it rolls out
		var p := a.lerp(b, k)
		p.y = lerpf(a.y, FREE_R, drop * drop) + (absf(sin(k * 9.0)) * 0.5 * (1.0 - k) if drop >= 1.0 else 0.0)
		n.transform = Transform3D(Basis(axis, -run.length() * (1.0 - k) / FREE_R), p)
		o.position = p + Vector3(0, 0.7, 0), 0.0, 1.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# --- The roof -------------------------------------------------------------------------------------------

## The slam shakes the roof loose: quartz or boulders at `spots` (world), each with its own ring. They fall once.
func cave_in(spots: Array) -> void:
	for i in spots.size():
		var f := DeepFall.make(DeepFall.Kind.CRYSTAL if i % 2 == 0 else DeepFall.Kind.ROCK, here(spots[i]), _rng.randf() * TAU, 0.0, mode, overload)
		f.phase_offset = maxf(f.rest() - 0.02 - 0.18 * i, 0.0)
		falls.append(f)
		_fall_t.append(f.period() - f.phase_offset - 0.05)
		if Engine.is_in_physics_frame() and is_inside_tree():
			add_child.call_deferred(f)
		else:
			add_child(f)


func _physics_process(delta: float) -> void:
	for i in range(falls.size() - 1, -1, -1):
		_fall_t[i] -= delta
		if _fall_t[i] <= 0.0:
			_drop_fall(i)


func _drop_fall(i: int) -> void:
	if is_instance_valid(falls[i]):
		falls[i].active = false
		falls[i].queue_free()
	falls.remove_at(i)
	_fall_t.remove_at(i)


func clear_falls() -> void:
	for i in range(falls.size() - 1, -1, -1):
		_drop_fall(i)


# --- Lights out ------------------------------------------------------------------------------------------

## It drinks every lamp that still burns, the beetle's too; only those broken free are left. `mouth`: who drinks.
func drink(mouth: Node3D) -> void:
	drunk = true
	for i in posts.size():
		put_out(i, mouth, 0.9 + 0.2 * i)
	if is_inside_tree() and is_instance_valid(beetle):
		RewardFx.motes_to(self, beetle.global_position + Vector3(0, 1.8, 0), mouth, FLAME, 14)
	_beetle_light(0.0, 1.4)


## Post `i` burns no more, its light gone into `mouth`; it still stands.
func put_out(i: int, mouth: Node3D, seconds := 0.35) -> bool:
	var p := posts[i]
	if p.state != Post.LIT:
		return false
	p.state = Post.DARK
	(p.node as MeshInstance3D).mesh = DeepKit.mesh(&"gate_post")
	_fade(p, 0.0, 0.0, seconds)
	if is_inside_tree():
		RewardFx.motes_to(self, world(p.at + Vector3(0, POST_LAMP, 0)), mouth, FLAME, 12)
	return true


## Post `i`'s lamp gutters for `seconds`: it is what the Warden is after.
func gutter(i: int, seconds: float) -> void:
	if not is_inside_tree():
		return
	var p := posts[i]
	var o := p.omni as OmniLight3D
	Sfx.play("flame_gutter", world(p.at + Vector3(0, POST_LAMP, 0)), 3.0)
	create_tween().tween_method(func(k: float) -> void:
		if p.state == Post.LIT:
			o.light_energy = POST_ENERGY * (0.65 + 0.45 * sin(k * 34.0) * sin(k * 21.0)), 0.0, seconds, seconds)
	var ring := GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CLOSING, Vector2.ONE * 2.4, FLAME, Color(FLAME, 0.1), 0.1, 0.04)
	ring.position = p.at + Vector3(0, 0.04, 0)
	add_child(ring)
	var t := create_tween()
	t.tween_method(func(k: float) -> void: GroundFx.set_param(ring, &"progress", k), 0.0, 1.0, seconds)
	t.tween_callback(ring.queue_free)


# --- Small lights ------------------------------------------------------------------------------------------

## `e` comes in with a lamp on its back: a small circle that goes where it goes. Killed, it drops it.
func carry(e: Enemy) -> void:
	var n := piece(&"great_lamp")
	n.position = Vector3(0, 1.15, 0.15)
	n.scale = Vector3.ONE * 0.75
	e.add_child(n)
	var o := OmniLight3D.new()
	o.light_color = DeepKit.WICK
	o.light_energy = 1.6
	o.omni_range = 4.0
	o.position = Vector3(0, 1.6, 0)
	e.add_child(o)
	var c := {"who": e, "node": n, "circle": _circle(e, Tuning.LW_BEARER_LIGHT, 1.0, here(e.global_position) if e.is_inside_tree() else Vector3.ZERO)}
	carried.append(c)
	e.died.connect(func(_w) -> void:
		n.hide()
		o.hide())
	e.died.connect(_dropped.bind(c))
	e.tree_exiting.connect(_lay_down.bind(c))


func _dropped(e: Enemy, c: Dictionary) -> void:
	if not _lay_down(c).is_empty():
		drop_light(e.global_position)


## Its light no longer counts. Returns it, or {} if it was gone already.
func _lay_down(c: Dictionary) -> Dictionary:
	for i in carried.size():
		if is_same(carried[i], c):
			carried.remove_at(i)
			if light != null and is_instance_valid(light):
				light.remove_lamp(c.circle)
			return c
	return {}


## A dropped light at `at` (world): it burns LW_DROP_BURN s, and any Hush on you goes while you stand in it.
func drop_light(at: Vector3) -> Dictionary:
	var a := here(at)
	a = Vector3(clampf(a.x, -half.x + 0.6, half.x - 0.6), FREE_R * 0.7, clampf(a.z, -half.y + 0.6, half.y - 0.6))
	var n := piece(&"great_lamp")
	n.position = a
	n.rotation = Vector3(0.5, a.x, 0.3)
	n.scale = Vector3.ONE * 0.75
	add_child(n)
	var d := {"node": n, "omni": _omni(a + Vector3(0, 0.7, 0), FREE_ENERGY, 6.0), "circle": _circle(n, Tuning.LW_DROP_LIGHT, 1.0, a), "left": Tuning.LW_DROP_BURN, "seen": false}
	drops.append(d)
	drops_made += 1
	if is_inside_tree():
		Sfx.play("lamp_catch", world(a), 0.0, 1.25)
		RewardFx.burst(self, world(a) + Vector3(0, 0.4, 0), FLAME, 16, 3.5, 0.7)
	return d


## `delta` seconds of burning. The Warden's to call, so they wait when it does.
func burn(delta: float) -> void:
	for i in range(drops.size() - 1, -1, -1):
		var d := drops[i]
		d.left -= delta
		var k := clampf(d.left / Tuning.LW_DROP_FADE, 0.0, 1.0)
		d.circle.power = k
		(d.omni as OmniLight3D).light_energy = FREE_ENERGY * k
		if d.left <= 0.0:
			_douse(i)


func _douse(i: int) -> void:
	var d := drops[i]
	drops.remove_at(i)
	if light != null and is_instance_valid(light):
		light.remove_lamp(d.circle)
	if is_instance_valid(d.node):
		(d.node as Node3D).queue_free()
		(d.omni as Node3D).queue_free()


## The nearest dropped light a Rush from `from` has not gone for yet, or {}.
func bait(from: Vector3) -> Dictionary:
	var best := {}
	var near: float = Tuning.LW_BAIT.y
	for d in drops:
		var off := world((d.node as Node3D).position) - from
		off.y = 0.0
		if not d.seen and d.left > 1.5 and off.length() > Tuning.LW_BAIT.x and off.length() < near:
			near = off.length()
			best = d
	return best


## A rush ran from `from` to `to` (world): the dropped lights in its way are out.
func trample(from: Vector3, to: Vector3, width: float) -> int:
	var n := 0
	var way := to - from
	for i in range(drops.size() - 1, -1, -1):
		if AttackTelegraph.point_in_line(world((drops[i].node as Node3D).position), from, way.normalized(), way.length() + 1.5, width):
			_douse(i)
			n += 1
	return n


## Whether a dropped light still burns for more than `seconds`.
func light_lies(seconds: float) -> bool:
	return drops.any(func(d: Dictionary) -> bool: return d.left > seconds)


func clear_lights() -> void:
	for i in range(drops.size() - 1, -1, -1):
		_douse(i)
	for c in carried.duplicate():
		_lay_down(c)
		if is_instance_valid(c.node):
			(c.node as Node3D).visible = false


func _beetle_light(power: float, seconds: float) -> void:
	if not is_instance_valid(beetle) or beetle.circle.is_empty():
		return
	var circle := beetle.circle
	if seconds <= 0.0 or not is_inside_tree():
		circle.power = power
		beetle.dim = power
		return
	var t := create_tween().set_parallel()
	t.tween_method(func(v: float) -> void: circle.power = v, float(circle.power), power, seconds)
	t.tween_property(beetle, "dim", power, seconds)
