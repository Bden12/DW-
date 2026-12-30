extends TestCase
## Step 638 (plan row BL2): the bigger Zenith Sovereign goes see-through only while it hides a player from the camera.


func test_she_fades_only_when_she_stands_between() -> void:
	var cam := Vector3(0, 40, 35)
	check(ZenithSovereign.hides(cam, Vector3(0, 0, -4.5), Vector3.ZERO), "straight behind her: hidden")
	check(not ZenithSovereign.hides(cam, Vector3(0, 0, 8), Vector3.ZERO), "in front of her: in view")
	check(not ZenithSovereign.hides(cam, Vector3(8, 0, -4), Vector3.ZERO), "off to the side: in view")
	check(not ZenithSovereign.hides(cam, Vector3(0, 0, -20), Vector3.ZERO), "far behind, the line passes over her crown")
