extends TestCase
## Step 115 (X1): a dormant sentry far from every player sleeps, and stirs when one comes back.


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func test_far_sentry_sleeps_and_wakes() -> void:
	var pl := Combatant.new()
	pl.add_to_group("players")
	_root().add_child(pl)
	pl.global_position = Vector3.ZERO
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 3)
	_root().add_child(e)
	e.make_sentry()
	e.global_position = Vector3(Enemy.SLEEP_DIST + 20.0, 0, 0)
	e._sleep_check()
	check(e.is_asleep(), "far and calm: asleep")
	eq(e.process_mode, Node.PROCESS_MODE_DISABLED, "its processing is off")
	e.global_position = Vector3(Enemy.SLEEP_WAKE_DIST - 5.0, 0, 0)
	e._sleep_check()
	check(not e.is_asleep(), "a player comes within range: awake")
	e.global_position = Vector3(Enemy.SLEEP_DIST + 20.0, 0, 0)
	e.hp = e.max_hp - 1.0
	e._sleep_check()
	check(not e.is_asleep(), "a hurt enemy never sleeps")
	e.hp = e.max_hp
	e._sleep_check()
	check(e.is_asleep(), "asleep again once whole")
	e.wake()
	check(not e.is_asleep(), "waking it (a pack mate called) stirs it")
	e._sleep_check()
	check(not e.is_asleep(), "an awake (non-sentry) enemy never sleeps")
	e.free()
	pl.free()


func test_no_player_no_sleep() -> void:
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 3)
	_root().add_child(e)
	e.make_sentry()
	e.global_position = Vector3(500, 0, 0)
	e._sleep_check()
	check(not e.is_asleep(), "nobody to sleep for")
	e.free()
