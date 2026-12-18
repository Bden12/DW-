extends TestCase
## Step 196 (playtest): rot bulbs and secret walls answer every kind of attack, not only melee:
## every ranged family's round (normal and charged), spells, and blasts (ShotBreak).

const FAR := Vector3(-1900, 0, 1900)
const RANGED := ["Handcannon", "Rifle", "Scattergun", "Launcher", "Lobber", "Burner"]


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(family: String) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = FAR
	pc.weapon = SliceContent.weapon(family)
	return pc


func _shots() -> Array:
	var out := []
	for n in _root().get_children():
		if n is Projectile and not n.is_queued_for_deletion():
			out.append(n)
	return out


func _bulb(at: Vector3) -> RotBulb:
	var b := RotBulb.new()
	_root().add_child(b)
	b.global_position = Vector3(at.x, 0, at.z)
	return b


func _wall(at: Vector3, dir: Vector3) -> BreakableWall:
	var w := BreakableWall.new()
	_root().add_child(w)
	w.global_position = Vector3(at.x, 0, at.z)
	w.rotation.y = atan2(dir.x, dir.z)   # its face across the round's path
	return w


## Fires one volley, puts the target where the first round will meet it (4 m on, or where a lobbed
## shell lands), and flies every round until it is spent.
func _volley(pc: PlayerController, mult: float, make: Callable) -> Node3D:
	for s in _shots():
		s.free()
	pc.shoot(mult)
	var shots := _shots()
	check(not shots.is_empty(), "%s fires a round" % pc.weapon.family)
	if shots.is_empty():
		return null
	var p: Projectile = shots[0]
	var at := p.global_position + p.direction * (p.max_distance if p.lob else 4.0)
	var target: Node3D = make.call(at, p.direction)
	for i in 80:
		for s in _shots():
			s._physics_process(1.0 / 30.0)
	for s in _shots():
		s.free()
	return target


func test_every_ranged_family_lights_a_bulb() -> void:
	for fam in RANGED:
		for mult in [1.0, Tuning.CHARGE_MULT]:
			var pc := _player(fam)
			var b: RotBulb = _volley(pc, mult, func(at, _d): return _bulb(at))
			if b:
				eq(b.state, RotBulb.State.FUSE, "%s round (x%.1f) lights the bulb" % [fam, mult])
				b.free()
			pc.free()


func test_every_ranged_family_chips_a_secret_wall() -> void:
	for fam in RANGED:
		var pc := _player(fam)
		var w: BreakableWall = _volley(pc, 1.0, func(at, d): return _wall(at, d))
		if w:
			eq(w.hits, 1, "%s volley chips the wall once (a Scattergun's pellets count as one)" % fam)
			w.free()
		pc.free()


func test_a_round_stops_at_the_wall() -> void:
	var w := _wall(FAR + Vector3(4, 0, 0), Vector3.RIGHT)
	var beyond := _bulb(FAR + Vector3(7, 0, 0))
	var p := Projectile.fire(_root(), FAR + Vector3(0, 0.9, 0), Vector3.RIGHT, 30.0, 14.0, Callable(), Color.WHITE, true)
	for i in 30:
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			p._physics_process(1.0 / 30.0)
	eq(w.hits, 1, "even a piercing round strikes the wall")
	eq(beyond.state, RotBulb.State.READY, "and goes no further")
	w.free()
	beyond.free()


func test_enemy_rounds_leave_them() -> void:
	var b := _bulb(FAR + Vector3(3, 0, 0))
	var p := Projectile.fire(_root(), FAR + Vector3(0, 0.9, 0), Vector3.RIGHT, 30.0, 14.0, Callable(), Color.WHITE)
	p.target_group = &"player"
	for i in 10:
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			p._physics_process(1.0 / 30.0)
	eq(b.state, RotBulb.State.READY, "enemy rounds don't set bulbs off")
	if is_instance_valid(p):
		p.free()
	b.free()


func test_spells_strike_them() -> void:
	var pc := _player("Longblade")
	var f := pc.forward()
	# Ember Bolt (a projectile spell).
	var b := _bulb(pc.global_position + f * 4.0)
	pc._release_spell(SliceContent.spell(&"ember_bolt"))
	for i in 40:
		for s in _shots():
			s._physics_process(1.0 / 30.0)
	eq(b.state, RotBulb.State.FUSE, "an Ember Bolt lights the bulb")
	b.free()
	for s in _shots():
		s.free()
	# Flare Burst (a burst at range) and Frost Breath (a cone).
	var flare := SliceContent.spell(&"flare_burst")
	var w := _wall(pc.global_position + f * minf(flare.range, 5.0), f)
	pc._release_spell(flare)
	eq(w.hits, 1, "a Flare Burst chips the wall")
	w.free()
	var cone := SliceContent.spell(&"frost_breath")
	b = _bulb(pc.global_position + f * minf(cone.range * 0.6, 2.5))
	pc._release_spell(cone)
	eq(b.state, RotBulb.State.FUSE, "Frost Breath lights the bulb")
	b.free()
	pc.free()


func test_blasts_and_relic_rings_strike_in_radius() -> void:
	var near_b := _bulb(FAR + Vector3(0, 0, 30))
	var far_b := _bulb(FAR + Vector3(9, 0, 30))
	var w := _wall(FAR + Vector3(-1.5, 0, 30), Vector3.RIGHT)
	eq(ShotBreak.in_radius(TestCase.tree, FAR + Vector3(0, 0, 30), 2.0), 2, "the bulb and the wall in reach")
	eq(near_b.state, RotBulb.State.FUSE, "the bulb in the ring is lit")
	eq(far_b.state, RotBulb.State.READY, "one outside it isn't")
	eq(w.hits, 1, "the wall is chipped")
	eq(ShotBreak.in_radius(TestCase.tree, FAR + Vector3(0, 0, 30), 2.0), 0, "the same blow doesn't count twice")
	near_b.free()
	far_b.free()
	w.free()


func test_three_ranged_hits_open_the_wall() -> void:
	var w := _wall(FAR + Vector3(0, 0, -30), Vector3.RIGHT)
	var opened := [false]
	w.broken.connect(func(_w): opened[0] = true)
	for i in BreakableWall.HITS_TO_BREAK:
		if w.has_meta(&"shot_break_ms"):
			w.remove_meta(&"shot_break_ms")
		ShotBreak.strike(w)
	check(w.is_broken and opened[0], "it crumbles after HITS_TO_BREAK, as to melee")
	check(not w.is_in_group(ShotBreak.GROUP), "and leaves the group")
	w.free()
