extends TestCase
## Step 320: the other eleven region 1 monsters redrawn (painted hides, tools/blender/monsters_*.py).

const REGION1: Array[StringName] = [&"gristlehop", &"rustcarapace", &"mirebulb", &"hexlantern", &"stormwing", &"gullrake",
	&"siltmaw", &"reedlash", &"brinecrab_sentinel", &"tidepot", &"warcaller", &"warden", &"mender", &"sluiceguard", &"spire_leviathan"]


func test_region_one_has_painted_hides() -> void:
	for id in REGION1:
		check(ModelLibrary.HIDES.has(id), "%s has a painted hide" % id)


## The crown must stay a mesh of its own: the boss hides every "*crown*" node when it shatters.
func test_leviathan_crown_breaks_off() -> void:
	var m := ModelLibrary.build(&"spire_leviathan", Color(0.14, 0.33, 0.34), Enums.Element.WATER)
	var crowns := m.find_children("*crown*", "MeshInstance3D", true, false)
	eq(crowns.size(), 1, "one crown mesh")
	var skull := m.find_children("*body*", "MeshInstance3D", true, false)
	check(skull.size() >= 1, "the skull is a separate mesh and stays")
	m.free()
