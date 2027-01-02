extends SceneTree
## Renders one finisher effect (FinisherFx) on the first meadow, a few frames apart:
##   tools/sh/render.sh screenshot_finisher <quake|wave|needle|cone|ricochet|rifle|afterburst|fire> out.png
## prime_<family> fires a +10 Prime of that family's effect for real (step 730; LEVEL=3 for the small one).
## prime_drop: a Common drop and a Common Prime side by side. Several effects with commas between: out_<effect>_0.png ... each.
## Saves out_0.png, out_1.png, out_2.png (early, middle, late in the effect).

var arena: Node
var frames := 0
var effect := "quake"
var grade := 0   # third argument: weapon grade index, scales like PlayerController.finisher_scale()
var out_path := "/tmp/fin.png"
var spawned_at := -1
var queue: Array = []
var many := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		queue = Array(args[0].split(","))
		effect = queue.pop_front()
		many = not queue.is_empty()
	if args.size() > 1:
		out_path = args[1]
	if args.size() > 2:
		grade = int(args[2])
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false
	arena.forced_field_events = []
	arena.forced_field_hunt = 0
	root.add_child(arena)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 1:
		arena.travel_to_region(arena.player, SaltmereFlats.ID)
		return false
	var player: PlayerController = arena.player
	player.hp = player.max_hp
	if frames == 3:
		player.global_position = arena.field.layout.center(20, 22) + Vector3(0, 0.1, 0)
		arena.rig.global_position = player.global_position
		arena.rig.distance = 10.0
		player.rotation.y = 0.0
	if frames >= 4 and frames < 40:
		for e in root.get_tree().get_nodes_in_group("enemies"):
			e.queue_free()
	if frames == 40:
		_spawn(player)
		spawned_at = frames
	if spawned_at > 0:
		var n := frames - spawned_at
		if n in _at():
			var i := _at().find(n)
			root.get_viewport().get_texture().get_image().save_png(out_path.replace(".png", ("_" + effect if many else "") + "_%d.png" % i))
		if n >= _at()[-1]:
			if queue.is_empty():
				return true
			effect = queue.pop_front()
			spawned_at = -1
			frames = 12   # let the last one fade
	return false


## The frames kept: two of the Primes' go off a moment after the blow.
func _at() -> Array:
	if effect == "prime_drop":
		return [10, 20, 30]
	if effect.begins_with("prime_"):
		var later := 15 if effect == "prime_warhammer" else (18 if effect == "prime_staff" else 0)   # the aftershock and the star land late
		return [later + 3, later + 8, later + 15]
	return [1, 4, 10]


func _spawn(player: PlayerController) -> void:
	var p := player.get_parent()
	var fwd := player.forward()
	var at := player.global_position + fwd * 3.0
	var fs := minf(Tuning.FINISH_SCALE_BASE * (1.0 + Tuning.FINISH_SCALE_PER_GRADE * grade), Tuning.FINISH_SCALE_MAX)
	var eye := player.global_position + Vector3(0, 0.9, 0)
	if effect == "prime_drop":
		for prime in [false, true]:
			var d := GearItem.of_weapon(SliceContent.weapon("Longblade"), Enums.Rarity.COMMON)
			d.prime = prime
			var drop := Pickup.spawn(p, player.global_position, Pickup.Kind.ITEM, 1, {"type": "gear", "item": d, "name": d.display_name(), "color": Color(0.85, 0.88, 0.92)},
				func(_who, _it): return false, RandomNumberGenerator.new())
			drop._velocity = Vector3.ZERO
			drop.global_position = player.global_position + Vector3(2.2 if prime else -2.2, 0.8, -1.5)
		return
	if effect.begins_with("prime_"):
		var g := SliceContent.prime_of(effect.trim_prefix("prime_").capitalize().replace("Double Head", "Double-Head"))
		g.prime_level = int(OS.get_environment("LEVEL")) if OS.get_environment("LEVEL") != "" else 10
		player.progress.inventory.add_gear(g)
		player.progress.equipment.weapon = g
		player.weapon_item = g
		player.weapon = g.weapon
		player._arm_model()
		player._prime_count = Implicits.prime_every(g) - 1
		if g.weapon.type in [Enums.WeaponType.SHOT, Enums.WeaponType.BLAST]:
			player.shoot()
		else:
			player._prime_melee(1.0)
		return
	match effect:
		"quake":
			FinisherFx.quake(p, at, 3.8 * fs)
		"wave":
			var s := Projectile.fire(p, eye + fwd * 0.6, fwd, 18.0, 7.0, func(_t): pass, Color(1, 0.85, 0.5), true, 0.45 * fs)
			FinisherFx.crescent_wave(s, fwd, FinisherFx.GOLD, fs)
		"needle":
			var s := Projectile.fire(p, eye + fwd * 0.6, fwd, 24.0, 9.0, func(_t): pass, Color(0.75, 0.95, 1.0), true, 0.2 * fs)
			FinisherFx.needle(s, fwd, FinisherFx.PALE, fs)
		"cone":
			FinisherFx.pressure_cone(p, player.global_position, fwd, 4.5 * fs)
		"ricochet":
			FinisherFx.ricochet_spark(p, at + Vector3(0, 0.9, 0), fwd.rotated(Vector3.UP, 0.8))
			FinisherFx.streak(p, at + Vector3(0, 0.9, 0), at + Vector3(2.5, 0.9, 1.0), Color(1, 0.9, 0.55), 0.07, 0.4)
		"rifle":
			FinisherFx.muzzle(p, eye + fwd * 0.6, fwd, FinisherFx.PALE)
			FinisherFx.streak(p, eye + fwd * 0.6, eye + fwd * 9.0, FinisherFx.PALE, 0.1, 0.5)
		"afterburst":
			FinisherFx.afterburst(p, at, 4.0, Color(1.0, 0.7, 0.3))
		"scatter":
			FinisherFx.muzzle(p, eye + fwd * 0.6, fwd, FinisherFx.GOLD)
		"bomblet":
			for i in 3:
				FinisherFx.bomblet(p, at + Vector3(1.4, 0, 0).rotated(Vector3.UP, TAU * i / 3.0), 1.4)
		"fire":
			FinisherFx.ground_fire(p, at, 2.5, 3.0)
