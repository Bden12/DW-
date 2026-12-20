extends TestCase
## Step 285 (playtest 3, R1): every reaction also bursts on nearby enemies.


func _mk(root: Node3D, at: Vector3) -> Enemy:
	var e := SliceContent.make_enemy("Gristlehop")
	e.setup("Gristlehop", 20, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
	e.can_leash = false
	root.add_child(e)
	e.global_position = at
	return e


func test_burst_reaches_3m_not_6m() -> void:
	var r := Node3D.new()
	Engine.get_main_loop().root.add_child(r)
	var pl := PlayerController.new()
	r.add_child(pl)
	for id in [&"shatter", &"conduct", &"blight", &"sunder", &"arc_bleed", &"overload"]:
		var t := _mk(r, Vector3.ZERO)
		var near_e := _mk(r, Vector3(3, 0, 0))
		var far := _mk(r, Vector3(6, 0, 0))
		var n0 := near_e.hp
		var f0 := far.hp
		Reactions.run(pl, t, id, 40.0)
		check(near_e.hp < n0, "%s: an enemy 3 m away takes the burst" % id)
		eq(far.hp, f0, "%s: one 6 m away does not" % id)
		t.queue_free()
		near_e.queue_free()
		far.queue_free()
	r.free()
