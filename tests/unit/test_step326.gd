extends TestCase
## Step 326: region 3's monsters redrawn (painted hides, tools/blender/monsters_lab.py).

const REGION3: Array[StringName] = [&"sentry", &"bulwark", &"overseer", &"guard_drone", &"repair_drone", &"voltoad",
	&"splicerling", &"cablestalker", &"patient_nine", &"custodian", &"specimen_zero"]


func test_region_three_has_painted_hides() -> void:
	for id in REGION3:
		check(ModelLibrary.HIDES.has(id), "%s has a painted hide" % id)


## The emitter array must stay a mesh of its own: the boss hides every "*array*" node when it breaks.
func test_specimen_array_comes_off_alone() -> void:
	var m := ModelLibrary.build(&"specimen_zero", Color(0.46, 0.33, 0.38), Enums.Element.THUNDER)
	eq(m.find_children("*array*", "MeshInstance3D", true, false).size(), 1, "one array mesh")
	check(m.find_children("Hips__*", "MeshInstance3D", true, false).size() >= 2, "the body stays when it breaks")
	m.free()
