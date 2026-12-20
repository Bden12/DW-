extends TestCase
## Step 325: region 2's monsters redrawn (painted hides, tools/blender/monsters_gloam.py).

const REGION2: Array[StringName] = [&"gloomtoad", &"brood_frog", &"leechling", &"rootstalker", &"sporewing", &"hollowstump",
	&"bogmarshal", &"thornwarden", &"gloam_matriarch"]


func test_region_two_has_painted_hides() -> void:
	for id in REGION2:
		check(ModelLibrary.HIDES.has(id), "%s has a painted hide" % id)


## The venom sac must stay a mesh of its own: the boss hides every "*sac*" node when it bursts.
func test_matriarch_sac_comes_off_alone() -> void:
	var m := ModelLibrary.build(&"gloam_matriarch", Color(0.3, 0.36, 0.18), Enums.Element.DARK)
	eq(m.find_children("*sac*", "MeshInstance3D", true, false).size(), 1, "one sac mesh (its eggs join it)")
	check(m.find_children("Hips__body*", "MeshInstance3D", true, false).size() >= 1, "her body stays when it bursts")
	m.free()


func test_brood_frog_has_its_own_mesh() -> void:
	check(ModelLibrary.art_path(&"brood_frog") != "", "built in Blender, not the stand-in")
