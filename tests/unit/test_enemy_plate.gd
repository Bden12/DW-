extends TestCase
## Playtest 1 H1: every enemy has a nameplate with a thin HP bar; it shows when hurt or close.


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _enemy(kind: String, variant := Enums.Variant.NORMAL) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 5, variant, 3)
	_root().add_child(e)
	e.global_position = Vector3(-900, 0, 900)
	return e


func test_plate_appears_on_damage_and_fill_matches_hp() -> void:
	var e := _enemy("Gristlehop")
	e.hp = e.max_hp
	e._plate_hurt_ms = -100000
	e._plate_tick(true)
	near(e.plate_fill(), 1.0, 0.001, "full bar")
	e.receive({"damage": e.max_hp * 0.4, "element": 0, "crit": false})
	e._plate_tick(true)
	near(e.plate_fill(), e.hp / e.max_hp, 0.001, "fill = hp / max_hp")
	check(e.plate_alpha() > 0.99, "plate shows after a hit")
	e.free()


func test_bosses_get_no_plate() -> void:
	var e := _enemy("Spire Leviathan")
	eq(e.plate_fill(), -1.0, "no bar on a boss")
	e.free()


func test_visibility_rules() -> void:
	check(Nameplate.wanted(1.0, 40.0), "hurt a second ago: shows at any range")
	check(Nameplate.wanted(30.0, 8.0), "close: shows")
	check(not Nameplate.wanted(30.0, 30.0), "far and quiet: hidden")
	check(Nameplate.scale_for(100.0) <= Nameplate.MAX_SCALE, "scale is capped")
	check(Nameplate.scale_for(1.0) >= Nameplate.MIN_SCALE, "scale has a floor")
