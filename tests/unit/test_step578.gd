extends TestCase
## Step 578: what a combo's kill needs is made on the loading screen. A warmed kind is already cut when it dies,
## whichever copy of its model it wears.


func _mk(r: Node3D, kind: String) -> Enemy:
	var e := SliceContent.make_enemy(kind)
	e.setup(kind, 20, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
	r.add_child(e)
	return e


func test_a_warmed_kind_has_nothing_left_to_cut_when_it_dies() -> void:
	var r := Node3D.new()
	tree.root.add_child(r)
	own(r)
	ComboFx._cuts.clear()
	ComboFx.warm_kind("Gristlehop")
	var warmed := ComboFx._cuts.size()
	check(warmed > 0, "cuts made ahead")
	var fx := ComboFx.new()
	r.add_child(fx)
	fx.debris = fx._debris(FxMarks.box(), FxMarks.spark_material(), FxMarks.box(), FxMarks.spark_material())
	for i in 2:   # each enemy loads a copy of the model of its own
		check(fx._break_apart(ComboFx.remember(_mk(r, "Gristlehop")), Vector3.ZERO), "it breaks")
		eq(ComboFx._cuts.size(), warmed, "nothing cut at the kill")


func test_the_warm_up_covers_what_breaks_and_leaves_out_bosses() -> void:
	var list := ComboFx.warm_list()
	check(list.has("Gristlehop"), "a regular creature")
	check(not list.has("Thornwarden"), "a boss cracks, it is not cut")
	check(not list.has("Rustcarapace"), "a corpse that goes off keeps its body")
	check(list.size() <= ComboFx.CUTS_KEPT / 16, "room for every kind's cuts")
