extends TestCase
## Step 631: the Sunfall Pounce's body passes players on its way down (it pushed them through the floor), and is solid again once
## they are clear of it.

class Body:
	extends CharacterBody3D

	func move_origin() -> Vector3:
		return global_position

	func move_parent() -> Node:
		return get_parent()

	func move_players() -> Array:
		return []

	func move_deal(_p, _mult: float, _element, _can_block: bool) -> void:
		pass

	func move_beat(_name: String, _seconds: float) -> void:
		pass

	func move_set_pos(p: Vector3) -> void:
		global_position = p

	func move_clamp(p: Vector3) -> Vector3:
		return p

	func move_add_piece(_n: Node) -> void:
		pass


func _leap(m: SunfallPounce, b: Body, p: Node3D) -> void:
	m.start(b, p)
	for i in 600:
		if m.beat == BossMove.Beat.ACTIVE:
			return
		m.tick(1.0 / 60.0)


func _pass_of(b: Body) -> SunfallPounce.PassPlayers:
	for c in b.get_children():
		if c is SunfallPounce.PassPlayers and not c.is_queued_for_deletion():
			return c
	return null


func test_a_leaping_body_passes_players_until_they_are_clear() -> void:
	var root := Node3D.new()
	tree.root.add_child(root)
	var b := Body.new()
	var p := CharacterBody3D.new()
	p.add_to_group("players")
	root.add_child(b)
	root.add_child(p)
	b.global_position = Vector3(6, 0, 0)
	var m := SunfallPounce.new()
	_leap(m, b, p)
	var by := _pass_of(b)
	check(by != null and p in b.get_collision_exceptions(), "off the ground it passes the player")
	by._physics_process(0.016)
	check(p in b.get_collision_exceptions(), "still far away in the air: it goes on passing")
	for i in 600:
		m.tick(1.0 / 60.0)
		if m.landed:
			break
	check(m.landed, "it lands on the player")
	by._physics_process(0.016)
	check(p in b.get_collision_exceptions(), "landed on top of the player: not solid yet")
	var again := SunfallPounce.new()
	_leap(again, b, p)
	check(_pass_of(b) != by and by.is_queued_for_deletion(), "a second leap takes the player over")
	by = _pass_of(b)
	again.cancel()
	p.global_position = b.global_position + Vector3(3, 0, 0)
	by._physics_process(0.016)
	check(not p in b.get_collision_exceptions(), "clear of the body (and the move cancelled): solid again")
	check(by.is_queued_for_deletion(), "and the helper goes")
	root.free()
