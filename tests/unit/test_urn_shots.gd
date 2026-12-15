extends TestCase
## Player gun rounds break urns; enemy rounds do not (playtest 1, B4).

## Far from anything other tests left in the shared tree (a stray wall would stop the round).
const OFF := 5000.0


func _urn(at: Vector3) -> Urn:
	var u := Urn.new()
	TestCase.tree.root.add_child(u)
	u.global_position = at
	return u


func _round(group: StringName, from: Vector3) -> Projectile:
	var p := Projectile.fire(TestCase.tree.root, from, Vector3.RIGHT, 30.0, 14.0, Callable(), Color.WHITE)
	p.target_group = group
	return p


func test_player_round_breaks_urn_in_path() -> void:
	var u := _urn(Vector3(OFF, 0, OFF))
	var p := _round(&"enemies", Vector3(OFF - 1.0, 1.0, OFF))
	p._physics_process(0.05)
	check(u.is_broken, "player round breaks the urn it passes")
	check(not is_instance_valid(p) or p.is_queued_for_deletion(), "a non-piercing round is spent")
	u.queue_free()


func test_enemy_round_leaves_urn() -> void:
	var u := _urn(Vector3(OFF, 0, OFF))
	var p := _round(&"player", Vector3(OFF - 1.0, 1.0, OFF))
	p._physics_process(0.05)
	check(not u.is_broken, "enemy rounds do not break urns")
	p.queue_free()
	u.queue_free()


func test_blast_splash_breaks_urn_in_radius() -> void:
	var u := _urn(Vector3(OFF + 1.5, 0, OFF))
	var far := _urn(Vector3(OFF + 9, 0, OFF))
	var p := Projectile.fire_blast(TestCase.tree.root, Vector3(OFF, 1.0, OFF), Vector3.RIGHT, 20.0, 1.0,
			func(_at): pass, Color.WHITE)
	p.burst_radius = 2.5
	p._burst()
	check(u.is_broken, "splash breaks the urn in its radius")
	check(not far.is_broken, "but not one outside it")
	u.queue_free()
	far.queue_free()
