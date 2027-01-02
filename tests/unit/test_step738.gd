extends TestCase
## Step 738: the bot's hands know the low waves a boss gains from Hard up (they took nearly every Riptide before, and called the Leviathan far too hard).

const HumanHand := preload("res://tools/human_hand.gd")


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func test_the_hands_see_a_riptide_coming() -> void:
	Sim.repeat(5)
	var p := PlayerController.new()
	p.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(p)
	p.global_position = Vector3(6, 0, 0)
	var boss := SliceContent.make_enemy("Spire Leviathan")
	boss.setup("Spire Leviathan", 60, Enums.Variant.NORMAL, 1, Enums.Mode.NIGHTMARE)
	_root().add_child(boss)
	boss.global_position = Vector3.ZERO
	boss.target = p
	var tree := Engine.get_main_loop() as SceneTree
	var hand = HumanHand.new("skilled", Sim.dice())
	hand._mind_the_beams(p, tree, true)
	eq(hand._beams.size(), 0, "nothing to jump yet")
	boss.hard = HardMove.new(boss)
	boss.add_child(boss.hard)
	boss.hard.begin()
	eq(boss.hard.move.shape, HardStrike.Shape.RINGS, "the Riptide")
	var marks := tree.get_nodes_in_group(AttackTelegraph.GROUP).filter(func(t): return HumanHand._is_ring_mark(t, tree))
	eq(marks.size(), 1, "its warning circle is known")
	check(hand._see_marks(p, tree).is_empty() and not hand._marks.has(marks[0].get_instance_id()) if not marks.is_empty() else false, "and not walked out of")
	var noticed := 0
	for i in 400:
		if not boss.hard.running():
			break
		boss.hard.move.tick(1.0 / 60.0)
		hand._mind_the_beams(p, tree, true)
		noticed = maxi(noticed, hand.tally.beams)
	eq(noticed, HardMove.strikes(Enums.Mode.NIGHTMARE), "each wave is one thing to jump")
	boss.hard.cancel()
	boss.free()
	p.free()
	for n in tree.get_nodes_in_group(AttackTelegraph.GROUP):
		n.free()
	Sim.release()
