extends TestCase
## Playtest 1 B2: a climb out of the ground cut short must not leave the model under it.
## Repro: hit a Siltmaw while it climbs out of its burst (the punish window) so the stun lands, then
## let it bite and sink: the sink took the half-buried model position as its resting place, so it
## stayed (partly) under the ground, active and hittable but invisible.

const FAR := Vector3(-950, 0, 950)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func test_stun_mid_emerge_puts_the_model_back() -> void:
	var pc := _player(FAR + Vector3(0, 0, 6))
	var s := Enemy.new()
	s.setup("Siltmaw", 5, Enums.Variant.NORMAL, 11)
	_root().add_child(s)
	s.global_position = FAR
	s.target = pc
	var n: Node3D = s.model if s.model else s.body_mesh
	var rest := n.position
	s.emerge("burrow", 2.0)
	check(n.position.y < rest.y - 0.1, "the climb starts under the ground")
	s.stun(0.3)
	near(n.position.y, rest.y, 0.001, "stunned mid-climb: the model is back at rest")
	# Then a sink must rest where the model really rests.
	s._sink()
	near(s._model_rest.y, rest.y, 0.001, "the sink remembers the true resting place")
	s.stun(0.3)
	near(n.position.y, rest.y, 0.001, "and a stun mid-sink brings it back up")
	for pop in ["rise", "unfold", "hatch"]:
		s.emerge(pop, 1.0)
		s.stun(0.2)
		check(n.scale.is_equal_approx(Vector3.ONE), "%s cut short: full size again" % pop)
		near(n.position.y, rest.y, 0.001, "%s cut short: at rest" % pop)
	s.free()
	pc.free()
