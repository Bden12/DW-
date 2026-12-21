extends TestCase
## Step 337: the player's line (Cindrel, Pyrefang, Magmaul; tools/blender/monsters_hero.py) and the Lunarch
## (monsters_sky.lunarch) redrawn, each from its own art.

const FORMS: Array[StringName] = [&"cindrel", &"pyrefang", &"magmaul"]


## The fox line shares one look: a white coat, black fur, leather and brass.
func test_the_forms_have_painted_hides() -> void:
	for id in FORMS:
		check(ModelLibrary.HIDES.has(id), "%s has a painted hide" % id)
		check(ModelLibrary.art_path(id) != "", "%s has its own art" % id)
	check(SliceContent.cindrel().color.r > 0.85 and SliceContent.cindrel().color.b > 0.8, "Cindrel's coat is white, like the line's")


## A form still holds its weapon in its sculpted paw.
func test_a_form_still_holds_its_weapon() -> void:
	for id in FORMS:
		var m := ModelLibrary.build(id, Color.WHITE, Enums.Element.FIRE)
		check(m.find_child("Arm0__*", true, false) != null, "%s wears sculpted arms" % id)
		m.free()


## The Lunarch wears its own art, not the Tidemoth's, and its moon-disk is a mesh named "disk" that the
## fight hides when it shatters.
func test_the_lunarch_has_its_own_art_and_disk() -> void:
	check(ModelLibrary.art_path(&"lunarch").ends_with("lunarch.glb"), "its own glb")
	var m := ModelLibrary.build(&"lunarch", Color.WHITE, Enums.Element.WATER)
	check(not m.find_children("*disk*", "", true, false).is_empty(), "a moon-disk to break")
	m.free()
