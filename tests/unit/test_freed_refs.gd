extends TestCase
## Step 281 (playtest 3 B1): references that outlive the node they name must never reach a typed variable
## ("Trying to assign invalid previously freed instance" stopped region 3). A tether partner and a latch host.

const FAR := Vector3(-1350, 0, 1350)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _enemy(kind: String, at: Vector3) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 5, Enums.Variant.NORMAL, 9)
	_root().add_child(e)
	e.global_position = at
	return e


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.free()
	EnemyProfiles.clear_bonus()


func test_tether_other_after_the_partner_is_freed() -> void:
	var a := _enemy("Hexlantern", FAR)
	var b := _enemy("Hexlantern", FAR + Vector3(2, 0, 0))
	var t := Tether.link(_root(), a, b, 0.5, 10.0)
	eq(t.other(a), b, "the partner while both live")
	b.free()   # freed before the tether's next tick has snapped it
	eq(t.other(a), null, "a freed partner reads as none")
	var r := a.modify_incoming(10.0, {})   # a hit on the survivor routes through tether.other
	check(r > 0.0, "the survivor still takes the hit")
	_free([a, t])


func test_a_latched_leech_after_its_host_is_freed() -> void:
	var host := LatchFakeWard.new()
	_root().add_child(host)
	host.global_position = FAR
	var e := _enemy("Leechling", FAR + Vector3(1, 0, 0))
	check(e._attach(host), "it latches on")
	host.free()   # the ward is gone (sold, or the siege ended) under the leech
	e._latch_step(0.05)   # reads the host into a typed variable
	check(not e.is_latched(), "it drops off the freed host")
	_free([e])


func test_throwing_off_and_unlatching_a_freed_host() -> void:
	var host := LatchFakeWard.new()
	_root().add_child(host)
	host.global_position = FAR
	var e := _enemy("Leechling", FAR + Vector3(1, 0, 0))
	e._attach(host)
	host.free()
	e._throw_off()
	check(not e.is_latched(), "thrown off a freed host without reading it")
	_free([e])
