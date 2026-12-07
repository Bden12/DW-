extends SceneTree
## Renders the test arena mid-fight and saves a PNG. The player walks into the first wave
## with the Double-Head Axe + Quake Brand, swings, casts Ember Bolt, then charge-attacks.
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/screenshot.gd -- out.png

var arena: Node
var frames := 0
var out_path := "user://arena.png"
var shot_at := -1


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	arena = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(arena)


func _process(_delta: float) -> bool:
	frames += 1
	var player: PlayerController = arena.player
	player.hp = player.max_hp
	if frames == 5:
		for w in player.weapons:
			if w.family == "Double-Head Axe":
				player.equip_weapon(w)
		for r in player.relics:
			if r.id == &"quake_brand":
				player.relic = r
	var nearest: Node3D = null
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if nearest == null or e.global_position.distance_to(player.global_position) < nearest.global_position.distance_to(player.global_position):
			nearest = e
	if nearest and shot_at < 0:
		var to: Vector3 = nearest.global_position - player.global_position
		to.y = 0
		player.rotation.y = atan2(-to.x, -to.z)
		if to.length() > 2.0:
			player.global_position += to.normalized() * 0.15
		else:
			# In melee range: swing, cast, then charge and take the picture.
			player.attack_once()
			player._cast_lock = 0.0
			player.cast(player.caster.active())
			player._swing_cd = 0.0
			player.charge_attack()
			shot_at = frames + 5
	if frames == shot_at or frames > 900:
		Engine.time_scale = 1.0
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(out_path)
		print("saved ", out_path, " ", img.get_size())
		return true
	return false
