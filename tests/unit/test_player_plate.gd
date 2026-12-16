extends TestCase
## Overhead HP bar (playtest H2): when it shows, and that the setting is kept.

func test_auto_rules() -> void:
	var A := PlayerPlate.Mode.AUTO
	check(not PlayerPlate.should_show(A, 100, 100, 99.0), "full and quiet hides")
	check(PlayerPlate.should_show(A, 100, 100, 1.0), "just changed shows")
	check(not PlayerPlate.should_show(A, 100, 100, 5.0), "linger over")
	check(PlayerPlate.should_show(A, 49, 100, 99.0), "below half stays up")
	check(not PlayerPlate.should_show(A, 50, 100, 99.0), "exactly half is not below")
	check(not PlayerPlate.should_show(A, 10, 100, 0.0, true), "dead hides")


func test_always_and_off() -> void:
	check(PlayerPlate.should_show(PlayerPlate.Mode.ALWAYS, 100, 100, 99.0), "always shows when full")
	check(not PlayerPlate.should_show(PlayerPlate.Mode.OFF, 10, 100, 0.0), "off never shows")


func test_setting() -> void:
	eq(GameSettings.DEFAULTS["overhead_hp"], 0, "starts Auto")
	GameSettings.set_value("overhead_hp", 7)
	eq(GameSettings.get_value("overhead_hp"), 2, "clamped")
	GameSettings.set_value("overhead_hp", 0)
