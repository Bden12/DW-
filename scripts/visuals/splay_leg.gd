class_name SplayLeg
extends RefCounted
## A leg that goes out from the body and comes down again, with a knee at the top: crabs, beetles, walking pots (step 616). It bends in
## its own upright plane, not the side view (LegIk), and ends in a point that stands wherever it is put.
## Also a hoofed leg with its hock behind, and a foreleg with its elbow behind (step 620): the bend is whichever way it was modelled.

const MOST := 2.75                 # rad: how far the shin folds back against the upper leg
const REACH := 0.985

var leg: Node3D
var shin: Node3D
var paw: Node3D                    # beyond the tip: a foot that stays flat, whatever the leg does
var rest := Vector3.ZERO           # the hip joint, in the model
var at := Vector3.ZERO             # the tip of the foot at rest, in the model
var out := Vector3.RIGHT           # flat, away from the body
var far := 0.0                     # the longest the leg reaches
var near_squared := 0.0           # and the shortest it folds, squared
var _u := Vector3.ZERO             # hip to knee and knee to tip, in the leg
var _v := Vector3.ZERO
var _n := Vector3.BACK             # the knee's hinge, in the leg
var _a := 0.0                      # how far the knee is bent at rest


func _init(p_leg: Node3D, p_shin: Node3D, tip: Vector3) -> void:
	leg = p_leg
	shin = p_shin
	rest = leg.position
	at = rest + tip
	out = Vector3(tip.x, 0.0, tip.z).normalized() if Vector2(tip.x, tip.z).length() > 0.3 * tip.length() else Vector3(signf(rest.x), 0, 0)
	_u = shin.position
	_v = tip - _u
	_n = _u.cross(_v).normalized()
	_a = _u.angle_to(_v)
	far = (_u.length() + _v.length()) * REACH
	near_squared = _u.length_squared() + _v.length_squared() + 2.0 * _u.length() * _v.length() * cos(MOST)


## How high the hip can be over the tip of a foot that is `along` ahead of it or behind.
func height(along: float) -> float:
	return sqrt(maxf(far * far - along * along, 0.0))


## The nearest point to `foot` along the ground that the leg reaches from `hip`.
func reached(hip: Vector3, foot: Vector3) -> Vector3:
	var to := foot - hip
	var flat := Vector2(to.x, to.z).limit_length(sqrt(maxf(far * far - to.y * to.y, 0.0)))
	var near := near_squared - to.y * to.y
	if flat.length_squared() < near:      # no room under it, folded right up: it goes out to the side
		flat = (flat + Vector2(out.x, out.z) * 0.001).normalized() * sqrt(near)
	return Vector3(hip.x + flat.x, foot.y, hip.z + flat.y)


## Puts the hip joint at `hip` and the tip of the foot at `foot` (both in the model), or as near as the leg can.
## `from`: how an attack turned the whole leg; a foot left where that put it keeps the attack's pose.
func pose(hip: Vector3, foot: Vector3, from := Quaternion.IDENTITY) -> void:
	var to := foot - hip
	var l1 := _u.length()
	var l2 := _v.length()
	var bend := minf(acos(clampf((to.length_squared() - l1 * l1 - l2 * l2) / (2.0 * l1 * l2), -1.0, 1.0)), MOST)
	shin.basis = Basis(_n, bend - _a)
	var now := (_u + shin.basis * _v).normalized()
	leg.position = hip
	var way := to.normalized()
	# As it stood at rest, turned the shortest way to where the foot is: the knee stays on top.
	# Turned nearly right round, Quaternion(a, b) is a little off length 1 (step 657), so the hinge is squared up again;
	# exactly right round it turns about the hinge itself.
	var was := from * (_u + _v).normalized()
	var hinge := from * _n
	if was.dot(way) > -0.99999:
		hinge = Quaternion(was, way).normalized() * hinge
	hinge = (hinge - way * hinge.dot(way)).normalized()
	leg.basis = Basis(way, hinge, way.cross(hinge)) * Basis(now, _n, now.cross(_n)).transposed()
	if paw:
		paw.basis = (leg.basis * shin.basis).inverse()


## Where the tip of the foot is now, in the model (tests).
func tip_now() -> Vector3:
	return leg.transform * (shin.transform * _v)
