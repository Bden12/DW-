extends TestCase
## Step 389: the causes of the errors that used to be written off as noise stay fixed.


func _body(at: Vector3) -> PlayerController:
	var p := own(PlayerController.new()) as PlayerController
	tree.root.add_child(p)
	p.build_body(Color.WHITE, 0.4, 1.6)
	p.global_position = at
	return p


func test_world_positions_off_the_tree() -> void:
	var root := own(Node3D.new()) as Node3D
	root.position = Vector3(10, 0, 0)
	root.rotation.y = PI / 2.0
	var child := Node3D.new()
	root.add_child(child)
	WorldPos.place(child, Vector3(10, 2, -4))
	near(WorldPos.of(child).distance_to(Vector3(10, 2, -4)), 0.0, 0.001, "placed and read back without a tree")
	tree.root.add_child(root)
	near(child.global_position.distance_to(Vector3(10, 2, -4)), 0.0, 0.001, "the engine agrees once it is in the tree")


func test_only_what_physics_moves_is_interpolated() -> void:
	var on := Node.PHYSICS_INTERPOLATION_MODE_ON
	var p := _body(Vector3.ZERO)
	eq(p.physics_interpolation_mode, on, "a body moves in physics ticks")
	eq(p.drawn().physics_interpolation_mode, Node.PHYSICS_INTERPOLATION_MODE_OFF, "what is drawn on it is placed every frame")
	var host := own(Node3D.new()) as Node3D
	tree.root.add_child(host)
	var shot := Projectile.fire(host, Vector3(0, 1, 0), Vector3.FORWARD, 1.0, 5.0, func(_a, _b): pass)
	eq(shot.physics_interpolation_mode, on, "and so does a shot")


func test_the_drawn_frame_follows_the_body() -> void:
	var p := _body(Vector3(3, 0, 4))
	var d := p.drawn()
	check(p.body_mesh.get_parent() == d, "the model hangs on it")
	d._process(0.0)
	near(d.global_position.distance_to(Vector3(3, 0, 4)), 0.0, 0.001, "placed after it was added: drawn there at once")
	d._physics_process(0.0)
	p.global_position = Vector3(4, 0, 4)
	d._physics_process(0.0)
	d._process(0.0)
	check(d.global_position.x >= 2.999 and d.global_position.x <= 4.001, "a step is drawn between the two poses")
	p.global_position = Vector3(40, 0, 4)
	d._physics_process(0.0)
	d._process(0.0)
	near(d.global_position.x, 40.0, 0.001, "a teleport is never drawn as a slide")
	p.scale = Vector3.ONE * 2.0
	d._process(0.0)
	near(d.global_basis.get_scale().x, 2.0, 0.001, "it grows with the body")


## Axis by axis blending would squash a body to nothing half way through an about-turn.
func test_an_about_turn_keeps_the_models_size() -> void:
	var a := Transform3D(Basis(Vector3.UP, 0.0).scaled(Vector3.ONE * 1.5), Vector3.ZERO)
	var b := Transform3D(Basis(Vector3.UP, PI * 0.99).scaled(Vector3.ONE * 1.5), Vector3(1, 0, 0))
	var mid := DrawnFrame.between(a, b, 0.5)
	near(mid.basis.get_scale().x, 1.5, 0.001, "full size half way round")
	near(mid.origin.x, 0.5, 0.001, "and half way there")
	eq(DrawnFrame.between(a, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO), 0.5).basis, Basis.from_scale(Vector3.ZERO),
		"a body scaled to nothing just takes the pose")


func test_effects_hide_and_go_with_the_body() -> void:
	var p := _body(Vector3.ZERO)
	var fx := MeshInstance3D.new()
	p.drawn().add_child(fx)
	check(fx.is_visible_in_tree(), "shown with the body")
	p.visible = false
	check(not fx.is_visible_in_tree(), "hidden with it")
	p.visible = true
	p.build_body(Color.RED, 0.5, 2.0)
	check(p.body_mesh.get_parent() == p.drawn() and is_instance_valid(fx), "a rebuilt body goes back on the same frame")


func test_enemies_called_in_on_one_spot_do_not_stack() -> void:
	var spot := Vector3(905, 0.1, 905)
	var pack: Array[Enemy] = []
	for i in 8:
		var e := own(Enemy.new()) as Enemy
		tree.root.add_child(e)
		e.setup("Gristlehop", 5, Enums.Variant.NORMAL, i)
		e.global_position = spot
		pack.append(e)
	var spots: Array[Vector3] = []
	for e in pack:
		e._unstack()
		var at := e.global_position
		e._unstack()
		eq(e.global_position, at, "moved once only")
		check(at.distance_to(spot) <= Enemy.UNSTACK + 0.001, "a hair off its spot, on the ground")
		for s in spots:
			check(s.distance_to(at) > 0.005, "no two share an axis (they would push each other into the sky)")
		spots.append(at)
	eq(spots[-1], spot, "the last has the spot to itself by then: an enemy alone is never moved")


class Shooter extends CharacterBody3D:
	var bursts := 0
	func shoot(host: Node3D) -> Projectile:
		return Projectile.fire_blast(host, Vector3(950, 1, 950), Vector3.FORWARD, 1.0, 5.0, func(_at): bursts += 1, Color.WHITE)


func test_a_shot_outlives_its_shooter() -> void:
	var host := own(Node3D.new()) as Node3D
	tree.root.add_child(host)
	var s := Shooter.new()
	var with_owner := s.shoot(host)
	check(with_owner._owner_lives(), "the shooter is there")
	with_owner._burst()
	eq(s.bursts, 1, "so its burst counts")
	for i in 20:
		var late := s.shoot(host) if i == 0 else Shooter.new().shoot(host)
		var id := late._owner_id
		instance_from_id(id).free()
		var over := []   # something else takes the freed memory, as in play
		for size in range(300, 3000, 8):
			var b := PackedByteArray()
			b.resize(size)
			b.fill(0xAB)
			over.append(b)
		check(not late._owner_lives(), "gone")
		late._burst()   # an engine error here fails check.sh
		check(late.is_queued_for_deletion(), "it still bursts, and hurts nobody")


func test_a_damaged_save_is_handled_quietly() -> void:
	var path := "user://unit_389.json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{ not json")
	f.close()
	check(SaveService.summary(path).is_empty(), "no Continue card, and no engine error (check.sh fails on one)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
