extends TestCase
## Step 337: the Lunarch (monsters_sky.lunarch) redrawn from its own art.

## The Lunarch wears its own art, not the Tidemoth's, and its moon-disk is a mesh named "disk" that the
## fight hides when it shatters.
func test_the_lunarch_has_its_own_art_and_disk() -> void:
	check(ModelLibrary.art_path(&"lunarch").ends_with("lunarch.glb"), "its own glb")
	var m := ModelLibrary.build(&"lunarch", Color.WHITE, Enums.Element.WATER)
	check(not m.find_children("*disk*", "", true, false).is_empty(), "a moon-disk to break")
	m.free()
