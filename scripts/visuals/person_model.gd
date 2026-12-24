class_name PersonModel
extends CreatureModel
## A person (step 301): a skinned body from tools/blender/build_people.py on a Skeleton3D, posed every
## frame. What makes it read as alive, from the ground up:
## - both feet stay planted (leg IK) while the weight drifts from hip to hip; to turn further than the
##   waist allows it takes steps;
## - the spine counters the hips, breathing lifts the chest and shoulders;
## - the hands go where the pose wants them (arm IK, so they travel in arcs), each at its own pace;
## - eyes move first, then the head, then the chest, then the feet; it blinks, and its gaze wanders;
## - capes, skirts, hair and beards hang on springs.
## It drifts between its ways of standing, fidgets now and then, notices a player nearby, and takes
## trigger("greet" | "talk" | any PersonMoves move). Who does what: PersonMoves.
## Every joint's rest has no rotation (people_kit.py), so a bone's turn is simply its turn from rest.

const PEOPLE_DIR := "res://art/people/"
const MATERIAL := preload("res://scripts/visuals/person.tres")   # everyone shares it
## How fast each channel follows its target (1/s): hands lead, the trunk is heavier.
const FOLLOW := {"rh": 9.0, "lh": 9.0, "rf": 11.0, "lf": 11.0, "rp": 10.0, "lp": 10.0, "re": 7.0, "le": 7.0, "rc": 13.0, "lc": 13.0,
	"lean": 7.0, "side": 6.0, "twist": 6.0, "drop": 12.0, "hp": 9.0, "hy": 7.0, "hr": 7.0, "jaw": 18.0, "brow": 14.0, "toss": 30.0}
const NOTICE := 6.5            # metres: a player nearer than this gets looked at
const NECK_REACH := 0.75       # rad the head and chest turn before the feet have to
const STEP_TIME := 0.36
const ARM_REST := 25.0         # degrees the arms stand out in the rest pose (people_kit.ARM)


var skel: Skeleton3D
## How far it may turn its body from where it was placed (a keeper stays at the counter).
var max_turn := PI
## Where whoever walks it is headed (world, flat; zero = no hint): it turns there at once instead of after the
## first step, so it never sets off backwards.
var walk_toward := Vector3.ZERO

var _who := {}
var _b := {}                   # bone name -> index
var _rest := {}                # bone name -> rest position in the model
var _size := 1.0               # model scale (1 = the size the poses are written at)
var _wide := 0.0               # how much wider than usual the shoulders are
var _g := {}                   # bone name -> this frame's Transform3D in the model
var _rng := RandomNumberGenerator.new()
var _seed := 0.0
var _now := {}                 # the pose as it is
var _stand := {}               # the pose it is standing in
var _stand_left := 0.0
var _idle_left := 3.0
var _move_keys: Array = []
var _calm := 1.0
var _shift := Spring.new()     # weight: -1 left foot .. +1 right foot
var _shift_to := 0.6
var _shift_left := 0.0
var _yaw := 0.0
var _yaw_v := 0.0
var _turning := false
var _feet: Array = []          # [position, yaw, step progress (1 = down), from position, from yaw] per foot
var _look := Vector2.ZERO      # head yaw, pitch toward what it looks at
var _eye := Vector2.ZERO
var _glance := Vector2.ZERO
var _glance_left := 1.0
var _blink := 0.0
var _blink_left := 2.0
var _sway := {}                # bone -> [Spring x, Spring z, last position]
var _seen: Node3D
var _scan := 0.0
var _talk := 0.0
var _float_at := Vector3.ZERO  # the middle of the thing on the Float bone
# Walking (step 469): whoever owns the model just moves it; it measures how fast and walks to match.
var _walk_from := Vector3.INF
var _walk_vel := Vector3.ZERO       # m/s, in the model's own space
var _walk_in := 0.0                 # 0 standing .. 1 walking
var _walk_at := 0.0              # 0..1 through a full stride (both feet)
var _planted: Array[Vector3] = [Vector3.INF, Vector3.INF]   # where on the ground each walking foot is down


static func art_of(who: StringName) -> String:
	var p := PEOPLE_DIR + String(who) + ".glb"
	return p if ResourceLoader.exists(p) else ""


## Builds the person `who`, or returns null if it has no model.
static func make(who: StringName) -> PersonModel:
	var art := art_of(who)
	if art == "":
		return null
	var m := PersonModel.new()
	m.id = who
	m.name = "Model"
	var scene := (load(art) as PackedScene).instantiate()
	m.add_child(scene)
	m._set_up(scene)
	return m


func _set_up(scene: Node) -> void:
	skel = scene.find_children("*", "Skeleton3D", true, false)[0]
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = MATERIAL
		mi.extra_cull_margin = 0.5     # a pose reaches past the rest pose's box
	for i in skel.get_bone_count():
		var n := skel.get_bone_name(i)
		_b[n] = i
		_rest[n] = skel.get_bone_global_rest(i).origin
	_size = (_rest["Chest"] as Vector3).y / 1.16
	_wide = (_rest["UpperArmR"] as Vector3).x - 0.172 * _size
	_who = PersonMoves.PEOPLE.get(id, {"stands": [[]], "idles": ["look_round"], "hello": "nod_up"})
	_calm = _who.get("calm", 1.0)
	_stand = _with_posture(PersonMoves.stand(_who.stands[0]))
	_now = _stand.duplicate()
	for s: float in [1.0, -1.0]:
		_feet.append([_foot_home(s), _foot_turn(s), 1.0, Vector3.ZERO, 0.0])
	_seed_with(0)


## Two of the same person never move in step.
func _seed_with(n: int) -> void:
	_rng.seed = hash(String(id)) ^ n
	_seed = _rng.randf() * 100.0
	_idle_left = _rng.randf_range(1.5, 5.0)
	_stand_left = _rng.randf_range(4.0, 12.0)
	_shift_to = 0.7 if _rng.randf() < 0.5 else -0.7
	_shift.x = _shift_to


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if skel == null:
		return
	_seed_with(hash(Vector3i((global_position * 10.0).round())))
	settle()


## Poses it at once, standing at ease (the first frame, and sheets).
func settle(seconds: float = 0.5) -> void:
	for i in maxi(1, int(seconds / 0.05)):
		_pose_body(0.05)
	_blink = 0.0
	_face(0.001, 1.0)


# --- What it is doing ---------------------------------------------------------------------------

func trigger(action: String, duration: float = -1.0, _from_pos: Variant = null) -> void:
	if action == "talk":
		_talk = duration if duration > 0.0 else 2.4
		return
	var mv := PersonMoves.move(_who.get("hello", "nod_up") if action == "greet" else action)
	if mv.is_empty():
		return
	_action = action
	_action_t = 0.0
	_action_len = duration if duration > 0.0 else float(mv[0])
	_move_keys = mv[1]


## A person has no hit flash: nothing can hit them.
func flash(_on: bool) -> void:
	pass


func _process(delta: float) -> void:
	if skel == null:
		return
	_lod_t -= delta
	if _lod_t <= 0.0:
		_lod_t = 0.25
		_off_screen = _check_off_screen()
	if not _off_screen:
		_pose_body(minf(delta, 0.1))
	elif is_inside_tree() and _walk_from != Vector3.INF:
		_walk_from = global_position   # or the walk done unseen would all count as one frame's


func _with_posture(p: Dictionary) -> Dictionary:
	var add: Dictionary = _who.get("posture", {})
	for k in add:
		p[k] = p[k] + add[k]
	return p


## How fast it is being moved (a jump of more than a metre is a placing, not a walk).
func _measure(dt: float) -> void:
	if not is_inside_tree():
		return
	var at := global_position
	if _walk_from == Vector3.INF or at.distance_to(_walk_from) > 1.0:
		_walk_from = at
		_walk_vel = Vector3.ZERO
	var v := global_basis.orthonormalized().inverse() * (at - _walk_from) / maxf(dt, 0.001)
	_walk_from = at
	v.y = 0.0
	_walk_vel = _walk_vel.lerp(v, MoveFeel.smooth(12.0, dt))
	_walk_in = move_toward(_walk_in, 1.0 if _walk_vel.length() > 0.35 else 0.0, dt * 4.5)
	if _walk_in > 0.0:
		_idle_left = maxf(_idle_left, 1.2)


## The arms, lean and dip of a walk over a pose: the free hand swings against its foot, the full one barely moves.
func _walked(pose: Dictionary) -> Dictionary:
	var out := pose.duplicate()
	var c := cos(_walk_at * TAU)
	if _action == "":
		for k in ["rh", "re", "rf", "rp"]:
			out[k] = (out[k] as Vector3).lerp(PersonMoves.HANG[k], _walk_in)
	out["rh"] = (out["rh"] as Vector3) + Vector3(0, 0.02 * absf(c), 0.15 * c) * _walk_in
	out["lh"] = (out["lh"] as Vector3) + Vector3(0, 0, -0.05 * c) * _walk_in
	out["lean"] += 0.07 * _walk_in
	out["twist"] += 0.09 * c * _walk_in
	out["drop"] += (0.022 + 0.012 * cos(_walk_at * TAU * 2.0)) * _walk_in
	return out


func _think(dt: float) -> void:
	_scan -= dt
	if _scan <= 0.0 and is_inside_tree():
		_scan = 0.2
		_seen = null
		var best := NOTICE
		for p in get_tree().get_nodes_in_group("players"):
			var d := (p as Node3D).global_position.distance_to(global_position)
			if d < best:
				best = d
				_seen = p
	# Another way of standing, now and then, and the weight onto the other foot.
	_stand_left -= dt
	if _stand_left <= 0.0:
		_stand_left = _rng.randf_range(7.0, 14.0) * _calm
		var all: Array = _who.stands
		_stand = _with_posture(PersonMoves.stand(all[_rng.randi() % all.size()]))
	_shift_left -= dt
	if _shift_left <= 0.0:
		_shift_left = _rng.randf_range(3.5, 8.0) * _calm
		_shift_to = -signf(_shift_to) * _rng.randf_range(0.45, 1.0)
	_idle_left -= dt
	if _idle_left <= 0.0 and _action == "" and _talk <= 0.0:
		_idle_left = _rng.randf_range(4.0, 9.0) * _calm * (1.6 if _seen else 1.0)
		var idles: Array = _who.idles
		trigger(idles[_rng.randi() % idles.size()])
	if _action != "":
		_action_t += dt
		if _action_t >= _action_len:
			_action = ""
			_idle_left = maxf(_idle_left, 1.5)
	_talk = maxf(_talk - dt, 0.0)


## The pose it wants right now: the stand, with the move over it, with talking over that.
func _wanted() -> Dictionary:
	if _action == "" and _talk <= 0.0:
		return _stand
	var out := _stand.duplicate()
	if _action != "":
		var u := clampf(_action_t / _action_len, 0.0, 1.0)
		var before := [0.0, {}]
		var after: Array = _move_keys.back()
		for k: Array in _move_keys:
			if k[0] >= u:
				after = k
				break
			before = k
		var t := smoothstep(0.0, 1.0, (u - before[0]) / maxf(after[0] - before[0], 0.001))
		for key: String in (before[1] as Dictionary).merged(after[1]):
			out[key] = lerp(_key_value(before[1], key), _key_value(after[1], key), t)
	if _talk > 0.0:
		# The mouth works, the head nods along and a free hand marks the beats.
		var w := smoothstep(0.0, 0.3, _talk)
		out["jaw"] = maxf(out["jaw"], w * maxf(0.0, 0.55 * sin(_t * 17.0) * (0.6 + 0.4 * sin(_t * 5.3)) + 0.2))
		out["hp"] += w * 0.06 * sin(_t * 4.1)
		out["hr"] += w * 0.05 * sin(_t * 2.3)
		out["brow"] += w * (0.4 + 0.4 * sin(_t * 1.9))
		if _who.get("beat", false):
			var beat := 0.5 + 0.5 * sin(_t * 3.4)
			out["lh"] = (out["lh"] as Vector3).lerp(Vector3(-0.22, -0.05 + 0.07 * beat, -0.27), w)
			out["lf"] = (out["lf"] as Vector3).lerp(Vector3(-0.1, 0.25 + 0.3 * beat, -1.0), w)
			out["lp"] = (out["lp"] as Vector3).lerp(Vector3(0.45, 0.85, 0.1), w)
			out["le"] = (out["le"] as Vector3).lerp(Vector3(-0.6, -1.0, 0.4), w)
			out["lc"] = lerpf(out["lc"], 0.15, w)
	return out


## A key's value for a channel: hands as given, leans and turns on top of how this person holds themself.
func _key_value(key: Dictionary, channel: String) -> Variant:
	if not key.has(channel):
		return _stand[channel]
	if key[channel] is Vector3:
		return key[channel]
	return key[channel] + (_who.get("posture", {}) as Dictionary).get(channel, 0.0)


# --- The body -------------------------------------------------------------------------------------

func _pose_body(dt: float) -> void:
	_t += dt
	_think(dt)
	_measure(dt)
	var want := _wanted()
	if _walk_in > 0.0:
		want = _walked(want)
	for k: String in want:
		_now[k] = lerp(_now[k], want[k], MoveFeel.smooth(FOLLOW.get(k, 9.0), dt))
	var n := _now
	var s := _size
	var tt := _t + _seed
	var breath := sin(tt * TAU / (3.4 * lerpf(1.0, _calm, 0.5)))
	var weight := _shift.step(_shift_to, 5.5, 4.4, dt)
	_turn_to_look(dt)

	# Root and hips: over the standing foot, that hip up, the other knee loose.
	var root := Transform3D(Basis(Vector3.UP, _yaw), Vector3.ZERO)
	_put("Root", root)
	var drift := Vector3(sin(tt * 0.83) + 0.6 * sin(tt * 1.37), 0.0, sin(tt * 0.71 + 2.0) + 0.5 * sin(tt * 1.19)) * 0.0028
	var hip := (_rest["Hips"] as Vector3) + (Vector3(0.034 * weight, -0.004 - 0.005 * absf(weight) - n.drop, 0.05 * n.lean) + drift) * s
	_put("Hips", root * Transform3D(Basis.from_euler(Vector3(-n.lean * 0.3, n.twist * 0.25 - 0.07 * weight, 0.05 * weight - n.side * 0.3)), hip))
	# The spine carries the chest back over the feet and the shoulders settle the other way.
	_chain("Spine", "Hips", Vector3(-n.lean * 0.4 + 0.006 * breath, n.twist * 0.35 + 0.03 * weight, -0.045 * weight - n.side * 0.5 + 0.006 * sin(tt * 0.61)))
	_chain("Chest", "Spine", Vector3(-n.lean * 0.3 + 0.014 * breath, n.twist * 0.4 + _look.x * 0.2 + 0.05 * weight, -0.035 * weight - n.side * 0.5), Vector3(0, 0.003 * breath * s, 0))

	# Head: looks where it looks, kept level against the body, with its own small life.
	var gz: float = clampf(n.gaze, 0.0, 1.0)
	var hy: float = n.hy + _look.x * 0.8 * gz + 0.05 * sin(tt * 0.47) * sin(tt * 0.19) + _glance.x * 0.35
	var hp: float = n.hp + _look.y * gz + 0.018 * sin(tt * 0.59) + _glance.y * 0.3 + n.lean * 0.45
	var hr: float = n.hr + 0.02 * sin(tt * 0.37) - 0.03 * weight
	if absf(n.look) > 0.02:
		var held: Vector3 = (_g.get("HandR" if n.look > 0.0 else "HandL", _g["Chest"]) as Transform3D).origin
		if _who.get("float", "") in ["orb", "hand"]:
			held = _float_at
		var to: Vector3 = (_g["Chest"] as Transform3D).basis.inverse() * (held - _at("Chest", "Head"))
		var k := absf(n.look)
		hy = lerpf(hy, clampf(atan2(-to.x, -to.z), -0.9, 0.9) * 0.8, k)
		hp = lerpf(hp, clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.7, 0.7) * 0.75 + n.hp, k)
	_chain("Neck", "Chest", Vector3(hp * 0.4, hy * 0.4, hr * 0.4))
	_chain("Head", "Neck", Vector3(hp * 0.6, hy * 0.6, hr * 0.6))
	_chain("Jaw", "Head", Vector3(-0.2 * n.jaw, 0, 0))
	_chain("Brow", "Head", Vector3.ZERO, Vector3(0, 0.007 * n.brow * s, 0))
	_face(dt, gz)

	_arm("R", 1.0, n.rh, n.re, n.rf, n.rp, n.rc, n.rw, 0.0035 * breath + n.shrug)
	_arm("L", -1.0, n.lh, n.le, n.lf, n.lp, n.lc, 0.0, 0.0035 * breath + n.shrug)
	_step_feet(dt)
	_leg("R", 0)
	_leg("L", 1)
	_hang_all(dt)
	_float_prop(n.toss, tt)


## Sets a bone's place in the model (its parent must already be placed).
func _put(bone: String, xf: Transform3D) -> void:
	_g[bone] = xf
	var i: int = _b[bone]
	var up := skel.get_bone_parent(i)
	var local := xf if up < 0 else (_g[skel.get_bone_name(up)] as Transform3D).affine_inverse() * xf
	skel.set_bone_pose_position(i, local.origin)
	skel.set_bone_pose_rotation(i, local.basis.get_rotation_quaternion())


## Where a child's joint is, given its (posed) parent.
func _at(parent: String, bone: String) -> Vector3:
	return (_g[parent] as Transform3D) * ((_rest[bone] as Vector3) - (_rest[parent] as Vector3))


func _chain(bone: String, parent: String, euler: Vector3, offset: Vector3 = Vector3.ZERO) -> void:
	var b := (_g[parent] as Transform3D).basis
	_put(bone, Transform3D(b * Basis.from_euler(euler), _at(parent, bone) + b * offset))


## An orthonormal frame along `dir`, its second axis as near `up` as it can be.
static func _frame(dir: Vector3, up: Vector3) -> Basis:
	var x := dir.normalized()
	var y := up - x * up.dot(x)
	if y.length() < 0.01:
		y = x.cross(Vector3(0.31, 0.9, 0.3))
	y = y.normalized()
	return Basis(x, y, x.cross(y))


## Two-bone IK: places upper and lower so the end reaches `goal`, the middle joint bent toward `pole`.
## Returns where the end came to.
func _reach(upper: String, lower: String, end: String, from: Vector3, goal: Vector3, pole: Vector3, rest_pole: Vector3) -> Vector3:
	var r1: Vector3 = _rest[lower] - _rest[upper]
	var r2: Vector3 = _rest[end] - _rest[lower]
	var l1 := r1.length()
	var l2 := r2.length()
	var d := clampf(from.distance_to(goal), absf(l1 - l2) + 0.02, (l1 + l2) * 0.9985)
	var dir := from.direction_to(goal)
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var mid := from + dir * a + _frame(dir, pole).y * sqrt(maxf(l1 * l1 - a * a, 0.0))
	var tip := from + dir * d
	_put(upper, Transform3D(_frame(mid - from, pole) * _frame(r1, rest_pole).transposed(), from))
	_put(lower, Transform3D(_frame(tip - mid, pole) * _frame(r2, rest_pole).transposed(), mid))
	return tip


func _arm(side: String, sgn: float, hand: Vector3, elbow: Vector3, fingers: Vector3, palm: Vector3, curl: float, in_room: float, lift: float) -> void:
	var frame: Transform3D = _g["Chest"]
	var from := _at("Chest", "UpperArm" + side) + frame.basis.y * lift * _size
	if in_room > 0.001:
		var room := (_g["Root"] as Transform3D) * Transform3D(Basis.IDENTITY, _rest["Chest"])
		frame = frame.interpolate_with(room, in_room)
	var wrist := _reach("UpperArm" + side, "ForeArm" + side, "Hand" + side, from, frame * (hand * _size + Vector3(_wide * sgn, 0, 0)),
		frame.basis * elbow, Vector3(0, 0, 1))
	# The hand: from the rest pose (fingers along the arm, palm in) to what the pose asks.
	var out := Basis(Vector3(0, 0, 1), deg_to_rad(ARM_REST) * sgn)
	var hb := _frame(frame.basis * fingers, frame.basis * palm) * _frame(out * Vector3.DOWN, out * Vector3(-sgn, 0, 0)).transposed()
	_put("Hand" + side, Transform3D(hb, wrist))
	# Fingers curl toward the palm.
	var amount := -sgn * (0.12 + 1.35 * curl + 0.03 * sin(_t * 0.9 + sgn))
	for f: Array in [["FingA", "Hand", 0.75], ["FingB", "FingA", 1.0], ["Thumb", "Hand", 0.3]]:
		var up: String = f[1] + side
		_put(f[0] + side, Transform3D((_g[up] as Transform3D).basis * Basis(Vector3(0, 0, 1), amount * f[2]), _at(up, f[0] + side)))


# --- Feet -------------------------------------------------------------------------------------------

func _foot_home(sgn: float) -> Vector3:
	return Basis(Vector3.UP, _yaw) * ((_rest["FootR" if sgn > 0.0 else "FootL"] as Vector3) + Vector3(0.022 * sgn, 0, -0.02 * sgn) * _size)


func _foot_turn(sgn: float) -> float:
	return _yaw - 0.2 * sgn


## A foot the body has turned away from lifts and steps under it again, one at a time.
func _step_feet(dt: float) -> void:
	if _walk_in > 0.0:
		_walk_feet(dt)
		return
	_planted = [Vector3.INF, Vector3.INF]
	for i in 2:
		var f: Array = _feet[i]
		var sgn := 1.0 if i == 0 else -1.0
		if f[2] >= 1.0:
			var off := (f[0] as Vector3).distance_to(_foot_home(sgn)) > 0.075 * _size or absf(wrapf(_foot_turn(sgn) - f[1], -PI, PI)) > 0.42
			if off and _feet[1 - i][2] >= 1.0:
				f[2] = 0.0
				f[3] = f[0]
				f[4] = f[1]
			continue
		f[2] = minf(f[2] + dt / STEP_TIME, 1.0)
		var u := smoothstep(0.0, 1.0, f[2])
		f[0] = (f[3] as Vector3).lerp(_foot_home(sgn), u) + Vector3(0, 0.055 * _size * sin(u * PI), 0)
		f[1] = lerp_angle(f[4], _foot_turn(sgn), u)
		if f[2] >= 1.0:
			stepped.emit(global_position if is_inside_tree() else position, 0.5)


## A walk: each foot stays where it landed while the body passes over it, then swings through. The stride follows the
## speed, and a foot that is down is held to its spot on the ground, so nothing slides through a start, turn or stop.
func _walk_feet(dt: float) -> void:
	const DOWN := 0.6   # share of a stride each foot is on the ground
	const STRETCH := 0.55   # m: further from under the hip than this and a planted foot is dragged along
	var speed := _walk_vel.length()
	var stride := (0.7 + 0.24 * speed) * _size
	_walk_at = fposmod(_walk_at + speed * dt / stride, 1.0)
	var dir := _walk_vel.normalized() if speed > 0.05 else Basis(Vector3.UP, _yaw) * Vector3.FORWARD
	for i in 2:
		var f: Array = _feet[i]
		var sgn := 1.0 if i == 0 else -1.0
		var u := fposmod(_walk_at + 0.5 * i, 1.0)
		var reach := DOWN * stride * 0.5
		var home := _foot_home(sgn)
		var before: float = f[2]
		if u < DOWN:
			f[2] = 1.0
			if not is_inside_tree():   # a model on its own (sheets, tests): slide it back at the body's speed
				f[0] = home + dir * lerpf(reach, -reach, u / DOWN) * _walk_in
				f[1] = _foot_turn(sgn * 0.4)
			else:
				if _planted[i] == Vector3.INF:
					_planted[i] = global_transform * (f[0] as Vector3)
				var at := global_transform.affine_inverse() * _planted[i]
				at.y = home.y
				if at.distance_to(home) > STRETCH * _size:
					at = home + (at - home).limit_length(STRETCH * _size)
					_planted[i] = global_transform * at
				f[0] = at
		else:
			if before >= 1.0:
				f[3] = f[0]
			_planted[i] = Vector3.INF
			var k := (u - DOWN) / (1.0 - DOWN)
			var land := home + dir * reach * _walk_in
			f[0] = (f[3] as Vector3).lerp(land, smoothstep(0.0, 1.0, k)) + Vector3(0, 0.085 * _size * sin(PI * k) * _walk_in, 0)
			f[1] = lerp_angle(f[1], _foot_turn(sgn * 0.4), minf(1.0, k * 1.5))
			f[2] = minf(k, 0.99)
		if before < 1.0 and f[2] >= 1.0:
			stepped.emit(global_position if is_inside_tree() else position, 0.7)
	if _walk_in < 0.05:
		for f: Array in _feet:
			f[2] = 1.0


func _leg(side: String, i: int) -> void:
	var f: Array = _feet[i]
	var toe := Basis(Vector3.UP, f[1])
	var ankle := _reach("Thigh" + side, "Shin" + side, "Foot" + side, _at("Hips", "Thigh" + side), f[0],
		toe * Vector3(0.1 if i == 0 else -0.1, 0, -1), Vector3(0, 0, -1))
	_put("Foot" + side, Transform3D(toe * Basis(Vector3.RIGHT, -0.5 * sin(PI * f[2])), ankle))


# --- Looking -----------------------------------------------------------------------------------------

func _turn_to_look(dt: float) -> void:
	var goal := Vector2.ZERO
	var turn := 0.0
	if is_instance_valid(_seen) and _seen.is_inside_tree() and is_inside_tree():
		var to := global_transform.affine_inverse() * (_seen.global_position + Vector3(0, 0.75, 0)) - Vector3(0, (_rest["Head"] as Vector3).y + 0.1, 0)
		var yaw := atan2(-to.x, -to.z)
		var rel := wrapf(yaw - _yaw, -PI, PI)
		goal = Vector2(clampf(rel, -1.15, 1.15), clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.55, 0.35))
		# The feet follow only once the neck can't; then the body comes all the way round.
		_turning = absf(rel) > (0.12 if _turning else NECK_REACH)
		turn = clampf(yaw, -max_turn, max_turn) if _turning else _yaw
	else:
		_turning = false
	if _walk_in > 0.2 and _walk_vel.length() > 0.2:   # walking: the feet go where it goes, the head may still look at you
		turn = atan2(-_walk_vel.x, -_walk_vel.z)
		goal.x = clampf(goal.x, -0.7, 0.7)
	var k := Vector2(14.0, 7.5)   # spring and damping of the turn
	var top := 3.2
	if walk_toward != Vector3.ZERO and is_inside_tree():
		var way := global_basis.orthonormalized().inverse() * walk_toward
		turn = atan2(-way.x, -way.z)
		goal.x = clampf(goal.x, -0.7, 0.7)
		k = Vector2(60.0, 15.0)
		top = 7.0
	# A damped turn, so it starts and stops softly.
	_yaw_v = clampf(_yaw_v + (wrapf(turn - _yaw, -PI, PI) * k.x - _yaw_v * k.y) * dt, -top, top)
	_yaw = wrapf(_yaw + _yaw_v * dt, -PI, PI)
	_look = _look.lerp(goal, MoveFeel.smooth(5.0, dt))
	_glance_left -= dt
	if _glance_left <= 0.0:
		# Eyes never rest on one point: small darts while they look at you, wider ones alone.
		var wide := 0.06 if _seen else 0.32
		_glance_left = _rng.randf_range(0.5, 2.6)
		_glance = Vector2(_rng.randf_range(-wide, wide), _rng.randf_range(-wide, wide) * 0.5) if _rng.randf() < 0.75 else Vector2.ZERO
		if _rng.randf() < 0.3:
			_blink_left = minf(_blink_left, 0.05)
	_eye = _eye.lerp((goal - _look) * 0.8 + _glance, MoveFeel.smooth(28.0, dt))


func _face(dt: float, gaze: float) -> void:
	_blink_left -= dt
	if _blink_left <= 0.0:
		_blink_left = _rng.randf_range(1.8, 5.5) if _rng.randf() > 0.18 else 0.22   # sometimes twice
		_blink = 1.0
	_blink = maxf(_blink - dt / 0.17, 0.0)
	var e := Vector2(clampf(_eye.x, -0.5, 0.5), clampf(_eye.y, -0.35, 0.35)) * lerpf(0.5, 1.0, gaze)
	if absf(_now.look) > 0.4:
		e.y -= 0.2
	var open := 0.16 + 0.12 * maxf(_now.brow, 0.0) + minf(e.y, 0.2) * 0.6 - float(_who.get("lid", 0.05))
	for side: String in ["R", "L"]:
		_chain("Eye" + side, "Head", Vector3(e.y, e.x, 0))
		_chain("Lid" + side, "Head", Vector3(lerpf(open, -0.92, sin(_blink * PI)), 0, 0))


# --- What hangs ---------------------------------------------------------------------------------------

## Cloth and hair: [bone, parent, share of hanging straight down, weight of the swing, wind].
const HANGING := [["Hair0", "Head", 0.35, 0.5, 0.35], ["Hair1", "Hair0", 0.5, 0.9, 0.8], ["Beard", "Jaw", 0.45, 0.5, 0.4],
	["Cape0", "Chest", 0.45, 0.5, 0.4], ["Cape1", "Cape0", 0.4, 0.7, 0.8], ["Cape2", "Cape1", 0.3, 0.9, 1.3],
	["SkirtF", "Hips", 0.6, 0.6, 0.45], ["SkirtB", "Hips", 0.6, 0.6, 0.6], ["SkirtR", "Hips", 0.6, 0.6, 0.45], ["SkirtL", "Hips", 0.6, 0.6, 0.45]]


func _hang_all(dt: float) -> void:
	for h: Array in HANGING:
		var bone: String = h[0]
		var b := (_g[h[1]] as Transform3D).basis
		var at := _at(h[1], bone)
		if not _sway.has(bone):
			_sway[bone] = [Spring.new(), Spring.new(), at]
		var st: Array = _sway[bone]
		var inv := b.inverse()
		var v: Vector3 = inv * ((at - (st[2] as Vector3)) / maxf(dt, 0.001))
		st[2] = at
		var down := inv * Vector3.DOWN
		var ph := _t * 1.1 + _seed + float(_b[bone]) * 0.5
		var gust: float = h[4] * (0.5 + 0.5 * sin(_t * 0.31 + _seed)) * 0.05
		var x := asin(clampf(-down.z, -0.9, 0.9)) * float(h[2]) + clampf(v.z * 0.9, -0.5, 0.5) * float(h[3]) + gust * (sin(ph) + 0.5 * sin(ph * 2.3))
		var z := asin(clampf(down.x, -0.9, 0.9)) * float(h[2]) + clampf(-v.x * 0.9, -0.5, 0.5) * float(h[3]) + gust * 0.7 * sin(ph * 0.8 + 1.0)
		x = (st[0] as Spring).step(clampf(x, -0.45, 0.45), 42.0, 6.5, dt)
		z = (st[1] as Spring).step(clampf(z, -0.45, 0.45), 42.0, 6.5, dt)
		_put(bone, Transform3D(b * Basis.from_euler(Vector3(x, 0, z)), at))


## The Float bone: a light between the hands, stones circling, or a disk on the palm that can be tossed.
func _float_prop(toss: float, tt: float) -> void:
	var r: Vector3 = _rest["Float"]
	match _who.get("float", ""):
		"orb":
			var c := ((_g["HandR"] as Transform3D).origin + (_g["HandL"] as Transform3D).origin) * 0.5
			var up := (_g["Chest"] as Transform3D).basis * Vector3(0, 0.1 + 0.014 * sin(tt * 1.7), -0.07)
			_float_at = c + up * _size
			_put("Float", Transform3D(Basis.from_euler(Vector3(tt * 0.5, tt * 0.8, 0)), _float_at))
		"orbit":
			_put("Float", (_g["Root"] as Transform3D) * Transform3D(Basis(Vector3.UP, tt * 0.45), Vector3(0, r.y + 0.03 * sin(tt * 1.1), 0)))
		"hand":
			var h: Transform3D = _g["HandR"]
			var out := Basis(Vector3(0, 0, 1), deg_to_rad(ARM_REST))
			var mid := out * Vector3(-0.033, -0.1, -0.02) * _size          # the disk's middle, from the wrist
			var turn := h.basis * Basis(out * Vector3.LEFT, toss * 22.0)   # it spins as it flies
			_float_at = h * mid + Vector3(0, toss * _size, 0)
			_put("Float", Transform3D(turn, _float_at + turn * (r - (_rest["HandR"] as Vector3) - mid)))
		_:
			_put("Float", (_g["Root"] as Transform3D) * Transform3D(Basis.IDENTITY, r))
