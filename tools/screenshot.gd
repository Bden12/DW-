extends SceneTree
## Renders a sealed ambush room mid-fight and saves a PNG. The player is dropped at Room B's
## doorway, walks in (the gates seal and the first wave drops in), an Elite Stormwing joins,
## a Gristlehop slam and the Elite's dash are telegraphed, and the picture is taken.
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/screenshot.gd -- out.png

var arena: Node
var frames := 0
var time := 0.0
var out_path := "user://arena.png"
var spawned_at := -1.0
var elite_added := false
var elite: Enemy
var specials_done := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	arena = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(arena)


func _process(delta: float) -> bool:
	frames += 1
	time += delta
	var player: PlayerController = arena.player
	player.hp = player.max_hp
	if frames == 3:
		player.global_position = Vector3(0, 0.1, -13)
		for w in player.weapons:
			if w.family == "Double-Head Axe":
				player.equip_weapon(w)
		for r in player.relics:
			if r.id == &"quake_brand":
				player.relic = r
	var room: AmbushRoom = arena.rooms[1]
	if frames > 3 and not room.is_sealed() and spawned_at < 0.0:
		player.global_position += Vector3(0, 0, -0.12)
		player.rotation.y = 0.0
	var enemies := arena.get_tree().get_nodes_in_group("enemies")
	if spawned_at < 0.0 and enemies.size() > 0:
		spawned_at = time
	if spawned_at >= 0.0 and not elite_added and time - spawned_at > 0.3:
		elite_added = true
		elite = arena.spawn_test_enemy("Stormwing", Enums.Variant.ELITE)
		elite.global_position = player.global_position + Vector3(4.5, 0, -6.0)
	if elite_added and not specials_done and time - spawned_at > 1.2:
		specials_done = true
		for e in arena.get_tree().get_nodes_in_group("enemies"):
			if e.kind == "Gristlehop" or e == elite:
				e.target = player
				e._start_special()
				if e != elite:
					break
	# Face the nearest enemy and swing now and then so arcs show up.
	var nearest: Node3D = null
	for e in enemies:
		if nearest == null or e.global_position.distance_to(player.global_position) < nearest.global_position.distance_to(player.global_position):
			nearest = e
	if nearest:
		var to: Vector3 = nearest.global_position - player.global_position
		to.y = 0
		player.rotation.y = atan2(-to.x, -to.z)
		if to.length() < 2.2 and player._swing_cd <= 0.0 and time - spawned_at > 1.9:
			player.attack_once()
	var telegraph := false
	for n in arena.get_children():
		if n is AttackTelegraph and n.color != AttackTelegraph.SPAWN:
			telegraph = true
	var ready := specials_done and time - spawned_at > 2.0 and telegraph
	if ready or time > 20.0:
		Engine.time_scale = 1.0
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(out_path)
		print("saved ", out_path, " ", img.get_size(), " telegraph=", telegraph, " t=", snappedf(time, 0.1))
		return true
	return false
