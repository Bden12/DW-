extends TestCase
## Step 327: region 4's monsters redrawn (painted hides, tools/blender/monsters_sky.py).

const REGION4: Array[StringName] = [&"dawn_lion", &"tidemoth", &"starstag", &"aurorawing", &"zenith_marshal", &"starmote",
	&"comet_toad", &"voidstalker", &"prism_sentry", &"cloudmaw", &"starshell_sentinel", &"skyrake"]


## Every Ascended kind and Royal guard wears the same look: pale stone with gold in its cracks.
func test_region_four_has_painted_hides_and_gold() -> void:
	for id in REGION4:
		check(ModelLibrary.HIDES.has(id), "%s has a painted hide" % id)
		if ModelLibrary.HIDES.has(id):
			check(ModelLibrary.HIDES[id].has("metal"), "%s carries the gold" % id)


## The Spout Pup wears its own sculpted head, jaw and neck, hung on the nodes its script moves.
func test_spout_pup_has_a_sculpted_head_and_a_hinged_jaw() -> void:
	var pup := SliceContent.make_enemy("Spout Pup") as SpoutPup
	pup.setup("Spout Pup", 5, Enums.Variant.NORMAL, 3)
	check(pup._head.find_child("Hips__*", true, false) != null, "a sculpted skull")
	check(pup._jaw.find_child("Head__*", true, false) != null, "a jaw on its own hinge")
	check(pup._neck.find_child("Tail0__*", true, false) != null, "a neck down into the well")
	pup.free()
