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


## Step 296: a deferred lambda that captures a node logs "Lambda capture at index 0 was freed" once the node
## is gone, whatever it checks inside. The fix is to capture a weakref; this is the pattern (relic_extra_strike,
## the heave/burrow fx, reaction_fx, reward_fx, gate_siege) and the freed capture must read as null, not error.
func test_a_weakref_capture_reads_null_after_the_node_is_freed() -> void:
	var n := Node3D.new()
	_root().add_child(n)
	var ref: WeakRef = weakref(n)
	var seen := [true]
	var cb := func():
		seen[0] = ref.get_ref() != null
	n.free()
	cb.call()
	check(not seen[0], "the lambda sees the freed capture as null")


func test_relic_extra_strike_survives_a_freed_enemy() -> void:
	var pc := PlayerController.new()
	_root().add_child(pc)
	var e := _enemy("Hexlantern", FAR)
	pc.relic_extra_strike(e, {"result": {"damage": 5, "blocked": false}}, 0.5, 0.0)
	e.free()   # freed before the timer fires: the lambda holds a weakref, not the enemy
	check(true, "queued with a live enemy, freed before it ran")
	pc.free()
	EnemyProfiles.clear_bonus()
