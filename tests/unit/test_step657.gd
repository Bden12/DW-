extends TestCase
## Step 657: a splayed leg swung to nearly the opposite of how it stood at rest is still a clean turn, with its foot in place.
## (Quaternion(a, b) for nearly opposite a and b comes out a little off length 1, and Godot then refuses to turn a vector with it.)


func test_a_leg_swung_right_round_is_still_a_leg() -> void:
	var leg := Node3D.new()
	var shin := Node3D.new()
	leg.add_child(shin)
	leg.position = Vector3(0.3, 0.8, 0.1)
	shin.position = Vector3(0.4, 0.25, 0.05)
	var k := SplayLeg.new(leg, shin, Vector3(0.7, -0.75, 0.1))
	var rest := (k.at - k.rest)
	var side := rest.cross(Vector3.UP).normalized()
	var skewed := 0
	var missed := 0
	for i in 400:
		var off := 0.1 * pow(0.96, i)      # rad short of right round: 0.1 down to nothing
		var foot := k.rest + (-rest).rotated(side.rotated(rest.normalized(), i * 0.7), off)
		k.pose(k.rest, foot)
		var b := leg.basis
		if not b.is_conformal() or absf(b.determinant() - 1.0) > 0.001:
			skewed += 1
		if k.tip_now().distance_to(foot) > 0.005:
			missed += 1
	eq(skewed, 0, "the leg isn't bent out of shape")
	eq(missed, 0, "the foot is where it was put")
	leg.free()
