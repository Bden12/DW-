class_name ElbowIk
extends RefCounted
## An arm with an elbow (step 556): the player forms' upper arm and forearm. The poses (CreatureModel.KEYS, MoveSets) still say where
## the whole arm points; bending the elbow keeps the hand on that line and only draws it in, so a swing keeps its path and an arm at
## no bend is exactly the arm the poses were made for. Bends are radians from the modelled arm (+ = the hand comes up and forward).

const MOST := 2.1                 # rad: the forearm against the upper arm

var arm: Node3D
var fore: Node3D
var hand: Node3D
var bend := 0.0
var turned := Basis.IDENTITY      # how the bend has turned the hand, in the unbent arm's space (a wrist undoes this)
var _axis := Vector3.RIGHT        # the elbow's hinge, in the arm's space
var _line := Vector3.DOWN         # shoulder to grip, unbent
var _q := Basis.IDENTITY          # what keeps the hand on the line
var _k := Vector3.ZERO            # the reach: d² = x + y cos(bend) + z sin(bend)


func _init(p_arm: Node3D, p_fore: Node3D, p_hand: Node3D) -> void:
	arm = p_arm
	fore = p_fore
	hand = p_hand
	var u := fore.position
	var f := hand.position
	_axis = (Vector3.RIGHT - u * (u.x / u.length_squared())).normalized()
	_line = (u + f).normalized()
	_k = Vector3(u.length_squared() + f.length_squared(), 2.0 * u.dot(f), 2.0 * u.dot(_axis.cross(f)))


## How far the hand is from the shoulder at a bend.
func reach(at: float) -> float:
	return sqrt(maxf(_k.x + _k.y * cos(at) + _k.z * sin(at), 0.0))


## The bend with the arm out straight (a little below 0: the arms are modelled slightly bent).
func straight() -> float:
	return atan2(_k.z, _k.y)


## The bend that puts the hand `d` from the shoulder, or as near as the arm can.
func bend_for(d: float) -> float:
	var c := clampf((d * d - _k.x) / Vector2(_k.y, _k.z).length(), -1.0, 1.0)
	return minf(straight() + acos(c), MOST)


## The arm has just been posed afresh: bend it.
func pose(at: float) -> void:
	_q = Basis.IDENTITY
	rebend(at)


## Changes the bend of an arm already posed (and perhaps turned since).
func rebend(at: float) -> void:
	bend = clampf(at, straight(), MOST)
	fore.basis = Basis(_axis, bend)
	var to := (fore.position + fore.basis * hand.position).normalized()
	var q := Basis(Quaternion(to, _line))
	arm.basis = arm.basis * _q.inverse() * q
	_q = q
	turned = q * fore.basis
