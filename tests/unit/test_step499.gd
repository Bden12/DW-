extends TestCase
## Step 499: signs in front of what stands behind them (playtest 5, plan row S).


func test_a_title_inside_the_opening_stands_in_front_of_the_void_and_the_rot() -> void:
	var f := SaltmereFlats.new()
	f.build()
	var d: DungeonDoor = f.gate_door
	d._build()   # the door builds itself on entering the tree, which this one never does
	var title := _title(d)
	check(title != null and d.title_height < d.height, "the Spire's title hangs inside its opening")
	check(title.position.z > d._veil.position.z + 1.0, "well in front of the void")
	var front := -INF
	var rot_box := d._rot.transform * d._rot.mesh.get_aabb()
	front = rot_box.end.z
	for bulb: MeshInstance3D in d._rot.get_children():
		front = maxf(front, (d._rot.transform * bulb.transform * bulb.mesh.get_aabb()).end.z)
	check(title.position.z > front, "in front of the rot and its bulbs (%.2f > %.2f)" % [title.position.z, front])
	f.free()


func test_a_title_over_the_frame_stays_over_the_void() -> void:
	var d := DungeonDoor.new()
	d.title = "Stair"
	own(d)
	d._build()
	check(is_equal_approx(_title(d).position.z, -d.depth), "nothing to get in front of up there")


func test_the_forge_sign_hangs_clear_of_its_chimney() -> void:
	# The chimney (build_props.py, stall_forge): at z -1.0 in the stall's space, its cap 0.42 m round
	# about x -0.55. The stall is side-on: its +x is toward the camera, so the cap's near side is x -0.13.
	var sign_at: Vector3 = Vendor.SIGN_OWN[&"forge"]
	var lean_back := sin(absf(HoloSign.LEAN)) * 1.5   # the board's top edge, over the hinge
	check(sign_at.x - lean_back > -0.55 + 0.42, "the whole board is in front of the chimney")


func _title(d: DungeonDoor) -> Label3D:
	for c in d.get_children():
		if c is Label3D:
			return c
	return null
