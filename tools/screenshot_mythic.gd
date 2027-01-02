extends SceneTree
## Step 735: one boss Mythic used for real on the first meadow (the swing, the charge, the shot itself, never the effect alone):
##   tools/sh/render.sh screenshot_mythic <bm_three_wells|bm_safe_tiles|bm_high_dry|bm_spout_brood|bm_ninth_wave|bm_breakwater> out.png
## Headless it only plays it and prints (a few seconds): $GODOT --headless --fixed-fps 60 --path . --script res://tools/screenshot_mythic.gd -- <id> none
## Saves out_0.png (set up) and out_1.png (going off), and prints what the power did.

var arena: Node
var frames := 0
var id := &"bm_three_wells"
var out_path := "/tmp/mythic.png"
var foe: Enemy
var side: Enemy
var shots := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		id = StringName(args[0])
	if args.size() > 1:
		out_path = args[1]
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false
	arena.forced_field_events = []
	arena.forced_field_hunt = 0
	root.add_child(arena)


func _foe(p: PlayerController, off: Vector3) -> Enemy:
	var e := SliceContent.make_enemy("Gristlehop")
	e.setup("Gristlehop", 40, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
	p.get_parent().add_child(e)
	e.global_position = p.global_position + off
	e.snap_visual()
	e.set_physics_process(false)
	e.max_hp = 1.0e7
	e.hp = e.max_hp
	return e


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 1:
		arena.travel_to_region(arena.player, SaltmereFlats.ID)
		return false
	var p: PlayerController = arena.player
	if not id in [&"bm_breakwater"]:
		p.hp = p.max_hp
	if frames == 3:
		p.global_position = arena.field.layout.center(20, 22) + Vector3(0, 0.1, 0)
		arena.rig.global_position = p.global_position
		arena.rig.distance = 11.0
		p.rotation.y = 0.0
		p.progress.level = 60
		var drop := BossMythics.roll_drop(arena.rng, 60, Enums.Mode.HARD, 0)
		drop.grade = Enums.Grade.ALPHA   # no tech needed
		drop.prime = false
		var g := BossMythics.make(arena.rng, id, drop)
		p.progress.inventory.add_gear(g)
		p.weapon_hit.connect(func(e, r, _g): print("  blow: %d%s%s, wave %d, spots %d" % [r.damage, " blocked" if r.blocked else "", " big" if p._finishing or p._charged_blow else "", p.myth.wave, p.myth.spots.size()]) if out_path == "none" else null)
		print("equip: ", p.equip_weapon(g) if g.is_weapon() else p.toggle_armor(g))
	if frames >= 4 and frames < 40:
		for e in get_nodes_in_group("enemies"):
			e.queue_free()
	if frames == 42:
		var away := 2.2 if not p.weapon.ranged else 6.0
		foe = _foe(p, p.forward() * away)
		side = _foe(p, p.forward() * (away + 1.0) + Vector3(2.0, 0, 0))
	if out_path != "none":
		return _picture(p)
	if frames > 44:
		_play(p, frames - 44)
	if frames == 44 + 150:
		_save(0, p)
	if frames == 44 + 320:
		return true
	return false


## The pictures: the same powers, laid and set off by hand, so they take a few drawn frames and not a whole fight.
func _picture(p: PlayerController) -> bool:
	if frames == 44:
		match id:
			&"bm_three_wells", &"bm_high_dry", &"bm_spout_brood":
				p.myth._lay(id, foe.global_position)
				p.myth._lay(id, side.global_position + Vector3(0, 0, 1.2) if id != &"bm_high_dry" else foe.global_position)
			&"bm_safe_tiles":
				p.myth.charge_swung()
			&"bm_ninth_wave":
				for i in 3:
					p.myth.parried()
			&"bm_breakwater":
				p.gain_barrier(p.max_hp * 0.1)
	if frames == 56:
		_save(0, p)
		match id:
			&"bm_three_wells":
				p.myth._spout(100.0)
			&"bm_safe_tiles":
				p.global_position = p.myth.of(id)[0].global_position
				p.snap_visual()
				p.myth._strike_from_tile(foe, 100.0)
			&"bm_spout_brood":
				p.myth._burst_pups()
			&"bm_ninth_wave":
				p.myth._break_wave(100.0)
			&"bm_breakwater":
				p.receive({"damage": roundi(p.max_hp * 0.2), "crit": false, "blocked": false}, foe)
	if frames == 59:
		_save(1, p)
	return frames >= 59


func _save(i: int, p: PlayerController) -> void:
	if out_path != "none":
		root.get_viewport().get_texture().get_image().save_png(out_path.replace(".png", "_%d.png" % i))
	print("%s frame %d: spots %d, wave %d, ward %d, foe lost %d, other lost %d" % [id, i, p.myth.spots.size(), p.myth.wave, p.barrier, foe.max_hp - foe.hp, side.max_hp - side.hp])


func _play(p: PlayerController, n: int) -> void:
	match id:
		&"bm_three_wells", &"bm_safe_tiles":
			if n in [1, 60, 110] and (id == &"bm_three_wells" or n == 110):
				p.charge_attack()
			if n == 152 and id == &"bm_safe_tiles":
				p.global_position = p.myth.of(id)[0].global_position
				p.snap_visual()
			if n > 155 and p._swing_cd <= 0.0 and shots < 4:
				shots += 1
				if id == &"bm_safe_tiles" and shots > 1:
					return
				p.swing()
			_watch(p, n)
		&"bm_high_dry":
			if p._swing_cd <= 0.0 and shots < 9:
				shots += 1
				p.shoot()
			_watch(p, n)
		&"bm_spout_brood":
			if n in [1, 60]:   # open floor, then another
				foe.remove_from_group("enemies")
				side.remove_from_group("enemies")
				p.rotation.y = 0.5 if n == 1 else -0.5
				p.shoot(Tuning.CHARGE_MULT)
			if n == 125:
				foe.add_to_group("enemies")
				side.add_to_group("enemies")
			if n == 200:
				p.rotation.y = 0.5
				foe.global_position = p.myth.of(id)[0].global_position + Vector3(1.5, 0, 0)
				foe.snap_visual()
				p.shoot(Tuning.CHARGE_MULT)
			_watch(p, n)
		&"bm_ninth_wave":
			if n == 20:
				for i in 3:
					p.myth.parried()
			if n == 160:
				p._combo_index = p.weapon.combo.size() - 1
				p.swing()
			_watch(p, n)
		&"bm_breakwater":
			if n == 20:
				p.gain_barrier(p.max_hp * 0.1)
			if n == 160:
				p.receive({"damage": roundi(p.max_hp * 0.2), "crit": false, "blocked": false}, foe)
			_watch(p, n)


var _was := 0.0
var _shot1 := false
## The second picture: a few frames after the power's own damage lands.
func _watch(p: PlayerController, n: int) -> void:
	var lost := (foe.max_hp - foe.hp) + (side.max_hp - side.hp)
	if n > 155 and lost > _was + 1.0:
		print("  n %d: +%d" % [n, lost - _was])
	_was = lost
	if n == {&"bm_three_wells": 236, &"bm_safe_tiles": 182, &"bm_high_dry": 190, &"bm_spout_brood": 246, &"bm_ninth_wave": 184, &"bm_breakwater": 164}[id] and not _shot1:
		_shot1 = true
		_save(1, p)
