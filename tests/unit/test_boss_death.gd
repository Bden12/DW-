extends TestCase
## Step 87 (playtest B3): a knock-out in the Leviathan's arena sends you to the last shrine before
## the boss door, and the retry starts from a clean arena.


func test_ko_checkpoint_rules() -> void:
	var run := DungeonRun.new(&"drowned_spire")
	eq(run.ko_checkpoint(true), &"camp", "not running: camp")
	run.start()
	eq(run.ko_checkpoint(false), &"camp", "running, no shrine, not in the boss arena: camp")
	eq(run.ko_checkpoint(true), &"shrine2", "boss arena without a shrine: the shrine before the door")
	run.set_checkpoint(&"shrine")
	eq(run.ko_checkpoint(true), &"shrine", "a touched shrine wins")
	eq(run.ko_checkpoint(false), &"shrine")
	run.set_checkpoint(&"shrine2")
	eq(run.ko_checkpoint(true), &"shrine2")
	run.abandon()
	eq(run.ko_checkpoint(true), &"camp", "abandoned run: camp")


func test_leaving_a_living_leviathan_clears_the_arena() -> void:
	var holder := Node3D.new()
	var chamber := CrownChamber.new()
	holder.add_child(chamber)
	var e := SpireLeviathan.new()
	e.setup("Spire Leviathan", 8, Enums.Variant.NORMAL, 21)
	holder.add_child(e)
	Engine.get_main_loop().root.add_child(holder)
	e.hold = true
	var hazard := FloorHazard.make(FloorHazard.Kind.MIRE, Vector3.ZERO, Vector2(3, 3), 0.0, Enums.Mode.NORMAL)
	holder.add_child(hazard)
	e._flood.append(hazard)
	e.flooded = true
	e.phase = 3
	e.clear_arena()
	check(e._flood.is_empty() and not e.flooded, "flood bands dropped")
	check(hazard.is_queued_for_deletion(), "flood hazard freed")
	eq(chamber._flood_t, -1.0, "the pylon can flood again")
	holder.free()
