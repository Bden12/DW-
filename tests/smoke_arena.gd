extends SceneTree
## Headless gameplay smoke test: a bot fights the test arena for ~40 simulated seconds.
##   godot --headless --path . --script res://tests/smoke_arena.gd

var arena: Node
var frames := 0
var kills := 0
var took_damage := false
var max_frames := 2400


func _initialize() -> void:
	arena = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(arena)


func _process(_delta: float) -> bool:
	frames += 1
	var player: PlayerController = arena.player
	if frames == 2:
		player.died.connect(func(_w): print("player was knocked out"))
		player.damaged.connect(func(_w, _r): took_damage = true)
		player.max_hp = 1.0e9   # keep the bot alive so the run is long enough
		player.hp = 1.0e9
	# Bot: walk to the nearest enemy, face it, swing whenever ready.
	var nearest: Node3D = null
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if nearest == null or e.global_position.distance_to(player.global_position) < nearest.global_position.distance_to(player.global_position):
			nearest = e
	if nearest:
		var to: Vector3 = nearest.global_position - player.global_position
		to.y = 0
		player.rotation.y = atan2(-to.x, -to.z)
		if to.length() > 1.8:
			player.global_position += to.normalized() * 0.12
		elif player._swing_cd <= 0.0:
			player.swing()
	if frames >= max_frames:
		_report()
		return true
	return false


func _report() -> void:
	var p: PlayerProgress = arena.progress
	var ok := true
	var checks := {
		"waves spawned": arena.wave >= 2,
		"player levelled": p.level > 1,
		"slash tech gained": p.tech.get_tech(Enums.WeaponType.SLASH) > 0.0,
		"blunt tech untouched": p.tech.get_tech(Enums.WeaponType.BLUNT) == 0.0,
		"shards collected": p.shards_carried > 0,
		"enemies dealt damage": took_damage,
	}
	for k in checks:
		print(("PASS " if checks[k] else "FAIL ") + k)
		ok = ok and checks[k]
	print("wave %d, Lv %d, Slash tech %d, shards %d, gold %d" % [arena.wave, p.level,
		p.tech.display(Enums.WeaponType.SLASH), p.shards_carried, p.gold])
	Engine.time_scale = 1.0
	quit(0 if ok else 1)
