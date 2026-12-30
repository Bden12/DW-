class_name LegIk
extends RefCounted
## A leg with a knee (step 553): the player forms' thigh, shin and foot. CreatureModel says where the ball of the foot goes and how
## far the heel is up; this bends the three joints to put it there. Everything is seen from the side: x = forward, y = up, in the
## model's metres, angles in radians round the model's x axis (+ = the foot swings forward, the toes come up).
##
## The gait is a real run's: the foot lands under a bent knee, rolls onto its toes as the body passes, kicks up behind, folds
## under the hip and reaches out again. A walk is the same with the foot low and hardly folded.

const REACH := 0.995              # of the straight leg: the knee never quite locks
const PUSH_OFF := Vector2(0.45, 0.8)     # rad the heel is up as the foot leaves the ground, walking and running
const FOLD := Vector2(0.65, 1.25)        # rad: the most it tips, just after
const TOES_UP := Vector2(-0.22, -0.12)   # rad: reaching for the ground
const HIGH := Vector2(0.09, 0.44)        # how high the foot swings through, in leg lengths

var leg: Node3D
var shin: Node3D
var foot: Node3D
var rest := Vector3.ZERO          # the hip joint at rest, in the model
var ball := Vector2.ZERO          # the ball of the foot at rest, from the hip
var _sole := Vector2.ZERO         # the foot joint from the ball
var _l1 := 0.0
var _l2 := 0.0
var _a := 0.0                     # which way the thigh and shin point at rest
var _b := 0.0


func _init(p_leg: Node3D, p_shin: Node3D, p_foot: Node3D, p_ball: Vector3) -> void:
	leg = p_leg
	shin = p_shin
	foot = p_foot
	rest = leg.position
	var thigh := _side(shin.position)
	var calf := _side(foot.position)
	_l1 = thigh.length()
	_l2 = calf.length()
	_a = _angle(thigh)
	_b = _angle(calf)
	_sole = -_side(p_ball)
	ball = thigh + calf - _sole


## Bends the leg so the ball of its foot is at `at` (from the hip joint) with the heel tipped up by `tip`.
func pose(at: Vector2, tip: float) -> void:
	var to := ankle_at(at, tip)
	var d := clampf(to.length(), absf(_l1 - _l2) + 0.001, (_l1 + _l2) * REACH)
	to = to.normalized() * d
	var bend := acos(clampf((_l1 * _l1 + d * d - _l2 * _l2) / (2.0 * _l1 * d), -1.0, 1.0))
	var t := _angle(to) + bend                  # the knee goes forward
	var knee := Vector2(sin(t), -cos(t)) * _l1
	var s := _angle(to - knee)
	leg.rotation.x = t - _a
	shin.rotation.x = s - _b - leg.rotation.x
	foot.rotation.x = -tip - (s - _b)


## Where the foot joint is, from the hip joint, with the ball at `at`: the heel comes up and over the toes.
func ankle_at(at: Vector2, tip: float) -> Vector2:
	return at + _sole.rotated(-tip)


## How far the ball must come along the ground toward the hip (+ forward, - back) for the leg to reach it: 0 within reach.
func short_of(at: Vector2, tip: float) -> float:
	var to := ankle_at(at, tip)
	var far := (_l1 + _l2) * REACH
	var most := sqrt(maxf(far * far - to.y * to.y, 0.0))
	return clampf(to.x, -most, most) - to.x


## How high the hip can be over the ground with the sole flat, `along` ahead of the foot or behind it.
func height(along: float) -> float:
	var far := (_l1 + _l2) * REACH
	return maxf(_sole.y, 0.0) + sqrt(maxf(far * far - along * along, 0.0))


## How low over the ground the hip can come with the sole flat: the leg folded right up.
func folded() -> float:
	return absf(_l1 - _l2) + maxf(_sole.y, 0.0) + 0.01


## The most the heel can be up with the ball at `at` and the foot joint no higher than `y`.
func tip_under(at: Vector2, y: float) -> float:
	return asin(clampf((y - at.y) / _sole.length(), -1.0, 1.0)) - atan2(_sole.y, -_sole.x)


## Where the ball of the foot is now, from the hip joint at rest (the slide test).
func ball_now() -> Vector2:
	var k := leg.position + leg.basis * (shin.position + shin.basis * (foot.position + foot.basis * Vector3(0, -_sole.y, _sole.x)))
	return _side(k - rest)


## The gait at cycle position `ph` (0 = the foot lands): x = forward of the hip as a share of `half` (half its sweep), y = its height
## in leg lengths, z = how far the heel is up. On the ground it moves back at exactly the body's speed.
static func stride(ph: float, duty: float, run: float) -> Vector3:
	ph = fposmod(ph, 1.0)
	var off := lerpf(PUSH_OFF.x, PUSH_OFF.y, run)
	if ph < duty:
		var u := ph / duty
		return Vector3(1.0 - 2.0 * u, 0.0, off * smoothstep(0.35, 1.0, u) * smoothstep(0.35, 1.0, u))
	var u := (ph - duty) / (1.0 - duty)
	# It trails on behind a little after leaving and is already coming back when it lands.
	var m := -0.7 * (1.0 - duty) / maxf(duty, 0.1)
	var u2 := u * u
	var u3 := u2 * u
	var x := -(2.0 * u3 - 3.0 * u2 + 1.0) + (u3 - 2.0 * u2 + u) * m + (3.0 * u2 - 2.0 * u3) + (u3 - u2) * m
	var y := lerpf(HIGH.x, HIGH.y, run) * sin(PI * pow(u, 0.72))
	var fold := lerpf(FOLD.x, FOLD.y, run)
	var toes := lerpf(TOES_UP.x, TOES_UP.y, run)
	var tip := lerpf(off, fold, smoothstep(0.0, 0.25, u))
	tip = lerpf(tip, toes, smoothstep(0.3, 0.8, u))
	tip = lerpf(tip, 0.0, smoothstep(0.85, 1.0, u))
	return Vector3(x, y, tip)


static func _side(v: Vector3) -> Vector2:
	return Vector2(-v.z, v.y)


static func _angle(v: Vector2) -> float:
	return atan2(v.x, -v.y)
