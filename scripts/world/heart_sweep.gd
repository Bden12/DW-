class_name HeartSweep
extends Node3D
## The root that goes round a siege's heart while it is open (step 574, GDD 19 "A fight you move in"): one at a time, slow, low.
## Walk ahead of it or jump it; caught, you take a small hit and a nudge the way it was going, never a knock-down.
## Each heart's has its own way of going round: the Rotbloom's drags steadily; the Blightheart's swings out, stops and comes
## back; the Door Core's cable jerks round like a clock's hand. It comes up for TELL seconds before it moves (and hurts).

const LENGTH := 9.0        # from the heart's middle: a gun or spell player at their own range is clear of it
const INNER := 1.8         # inside this is the heart's own body
const HALF_WIDTH := 0.5
const HEIGHT := 0.55       # feet above this are over it
const SPEED := 55.0        # degrees per second, on average: about 3.8 m/s where a blade stands (you walk at 6)
const TELL := 1.0
const SINK := 0.35         # it goes back into the ground, harmless
const BLOW := 0.5          # of the heart's strength (its lightest other blow is 1.2)
const NUDGE := 7.0         # m/s, gone within a quarter second
const AGAIN := 1.5         # seconds before it can catch the same player again
const STEP := 30.0         # degrees the cable jerks at a time...
const STEP_MOVE := 0.24    # ...in this many seconds (then it lies still until the next)
const SWING := 125.0       # degrees the Blightheart's goes out before it turns
const TURN_REST := 0.4     # seconds it hangs at the turn

enum Way { DRAG, SWING_BACK, CLOCK }

var way: Way = Way.DRAG
var heart: Combatant
var from_deg := 0.0
var dir := 1.0             # +1 or -1: which way it sets off
var life := 4.0            # seconds, tell and all
var caught := 0
var _t := 0.0
var _sink := -1.0
var _steps := 0
var _was := 0.0
var _hit := {}             # player id -> seconds until it can be caught again
var _arm: Node3D
var _parts: Array[MeshInstance3D] = []
var _line: MeshInstance3D
var _ahead: MeshInstance3D
static var _cast: StandardMaterial3D


## `art`: the kit file of the heart it belongs to ("" = none), `tint` its colour.
func setup(p_heart: Combatant, p_way: Way, p_from_deg: float, p_dir: float, p_life: float, art: String, tint: Color) -> void:
	heart = p_heart
	way = p_way
	from_deg = p_from_deg
	dir = signf(p_dir) if p_dir != 0.0 else 1.0
	life = p_life
	_arm = Node3D.new()
	add_child(_arm)
	# What is dangerous is drawn exactly: the red strip it lies in, and a red wedge where it is about to go.
	_line = GroundFx.decal(GroundFx.Shape.LINE, GroundFx.Mode.CRAWL, Vector2(HALF_WIDTH, LENGTH - INNER), GroundFx.DANGER,
		Color(GroundFx.DANGER, 0.4), 0.1, 0.07)
	_line.position.z = -INNER
	_arm.add_child(_line)
	_ahead = GroundFx.decal(GroundFx.Shape.WEDGE, GroundFx.Mode.FILL, Vector2(LENGTH, 0), Color(GroundFx.DANGER, 0.3),
		Color(GroundFx.DANGER, 0.13), 0.05, 0.05)
	GroundFx.set_param(_ahead, &"angle", deg_to_rad(STEP * 0.5))
	_arm.add_child(_ahead)
	for i in 2:   # two of the heart's own roots end to end, thicker than the eight that lie still
		var mi := SiegeKit.place(_arm, art + "/root", tint) if art != "" else null
		if mi == null:
			mi = MeshInstance3D.new()
			var cap := CapsuleMesh.new()
			cap.radius = 0.32
			cap.height = 4.6
			mi.mesh = cap
			mi.material_override = EnvMaterials.flat(Color(0.2, 0.13, 0.08), Color.BLACK, 0.0, 0.95)
			mi.rotation.x = PI * 0.5
			mi.position.z = -3.6 - i * 3.6
			_arm.add_child(mi)
		else:
			mi.scale = Vector3(1.7 - 0.45 * i, 2.1 - 0.6 * i, 1.0)
			mi.position.z = -3.55 * i
		mi.material_overlay = _red()
		_parts.append(mi)
	_pose()


## A red cast over it: the one root of nine that hurts.
static func _red() -> StandardMaterial3D:
	if _cast == null:
		_cast = StandardMaterial3D.new()
		_cast.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_cast.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_cast.albedo_color = Color(1.0, 0.16, 0.08, 0.3)
	return _cast


## Degrees round from where it came up, `t` seconds after it started to move.
func turned(t: float) -> float:
	if t <= 0.0:
		return 0.0
	match way:
		Way.CLOCK:
			var beat := STEP / SPEED
			var n := floorf(t / beat)
			return STEP * (n + smoothstep(0.0, 1.0, clampf((t - n * beat) / STEP_MOVE, 0.0, 1.0)))
		Way.SWING_BACK:
			var out := SWING / SPEED
			if t < out:
				return SPEED * t
			if t < out + TURN_REST:
				return SWING
			return SWING - minf((t - out - TURN_REST) * SPEED, SWING * 2.0)
	return SPEED * t


## Which way it is going (-1, +1); at the end of its swing, which way it is about to go.
func heading() -> float:
	var t := _t - TELL
	if way == Way.SWING_BACK and t > SWING / SPEED:
		return -dir
	return dir


func angle_deg() -> float:
	return from_deg + dir * turned(_t - TELL)


func moving() -> bool:
	return _sink < 0.0 and _t >= TELL


## Does it touch feet at `p` (world), a body `margin` wide?
func touches(p: Vector3, margin: float = 0.2) -> bool:
	if not moving():
		return false
	var c := WorldPos.of(heart)
	if p.y - c.y > HEIGHT:
		return false
	var a := deg_to_rad(angle_deg())
	var d := Vector3(cos(a), 0, sin(a))
	return AttackTelegraph.point_in_line(p, c + d * INNER, d, LENGTH - INNER, HALF_WIDTH * 2.0, margin)


func tick(delta: float) -> void:
	_t += delta
	if _sink >= 0.0:
		_sink += delta
		if _sink >= SINK:
			queue_free()
	elif _t >= life - SINK:
		withdraw()
	_pose()
	for k in _hit.keys():
		_hit[k] -= delta
	if moving():
		_sounds()
		if is_inside_tree():
			for p in get_tree().get_nodes_in_group("players"):
				var pc := p as PlayerController
				if pc != null and not pc.is_dead() and float(_hit.get(pc.get_instance_id(), 0.0)) <= 0.0 \
						and touches(pc.global_position, minf(pc.telegraph_margin(), 0.3)):
					_catch(pc)


func _catch(pc: PlayerController) -> void:
	_hit[pc.get_instance_id()] = AGAIN
	caught += 1
	var out := pc.global_position - WorldPos.of(heart)
	out.y = 0.0
	out = out.normalized()
	(heart as RotHeart).sweep_blow(pc, BLOW)
	if not pc.is_dead():
		pc.shove((Vector3(-out.z, 0, out.x) * heading() + out * 0.35).normalized() * NUDGE)


func withdraw() -> void:
	if _sink < 0.0:
		_sink = 0.0


func _sounds() -> void:
	var t := _t - TELL
	var n := int(t / (STEP / SPEED)) if way == Way.CLOCK else int(t / 1.1)
	if n != _steps or t < 0.02:
		_steps = n
		(heart as RotHeart).sweep_sound(way == Way.CLOCK)


func _pose() -> void:
	var a := deg_to_rad(angle_deg())
	_arm.rotation.y = -a - PI * 0.5   # -Z along (cos a, sin a)
	var up := smoothstep(0.0, 1.0, clampf(_t / (TELL * 0.8), 0.0, 1.0))
	if _sink >= 0.0:
		up = 1.0 - clampf(_sink / SINK, 0.0, 1.0)
	for i in _parts.size():
		var mi := _parts[i]
		# A shiver as it comes up, then it writhes along its length as it goes.
		var writhe := sin(_t * (30.0 if _t < TELL else 7.0) + i * 1.7) * (0.02 if _t < TELL else 0.05)
		if way == Way.CLOCK:
			writhe *= 0.3
		mi.position.y = lerpf(-0.9, 0.04, up) + (0.32 if mi.mesh is CapsuleMesh else 0.0)
		mi.rotation.y = writhe - heading() * (0.10 * i if way != Way.CLOCK else 0.0)
	var show := up if _sink >= 0.0 else clampf(_t / 0.3, 0.0, 1.0)
	GroundFx.set_param(_line, &"fade", show)
	GroundFx.set_param(_ahead, &"fade", show)
	GroundFx.set_param(_ahead, &"progress", clampf(_t / TELL, 0.0, 1.0))
	_ahead.rotation.y = -heading() * deg_to_rad(STEP * 0.5)
