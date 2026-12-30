extends TestCase
## Step 613 (weapon impact, row A1): sparks on the surface you struck, one hit pause for everything, and a heavy thump that follows the blow.


func _world() -> Node3D:
	var r := Node3D.new()
	tree.root.add_child(r)
	own(r)
	ImpactFeel.reset()
	return r


func _mk(r: Node3D, kind: String, at: Vector3) -> Enemy:
	var e := SliceContent.make_enemy(kind)
	e.setup(kind, 20, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
	e.can_leash = false
	r.add_child(e)
	e.global_position = at
	return e


func _player(r: Node3D) -> PlayerController:
	var pl := PlayerController.new()
	pl.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))   # a Longblade in hand
	r.add_child(pl)
	pl.global_position = Vector3(0, 0, 2.2)
	return pl


## The burst's streaks and the flash, as they stand on their first frame.
func _burst_of(r: Node3D) -> MultiMeshInstance3D:
	var all := r.find_children("*", "MultiMeshInstance3D", true, false)
	return all[-1] if not all.is_empty() else null


func test_sparks_sit_on_the_near_side() -> void:
	for radius: float in [0.45, 0.8, 2.7]:
		var at := ImpactFx.contact_point(Vector3(0, 0, 6), Vector3.ZERO, radius, 1.0)
		near(at.z, radius + ImpactFx.SKIN, 0.001, "just off a body of %.2f m" % radius)
		near(at.x, 0.0, 0.001)
	# A boss whose reach takes you in: between the two of you, never behind you.
	var close := ImpactFx.contact_point(Vector3(0, 0, 1.5), Vector3.ZERO, 3.0, 1.0)
	near(close.z, 1.5 - ImpactFx.NOSE, 0.001, "in front of the attacker")
	var inside := ImpactFx.contact_point(Vector3.ZERO, Vector3.ZERO, 3.0, 1.0)
	check(inside.is_finite(), "standing on it")
	near(ImpactFx.contact_point(Vector3(0, 0, 9), Vector3.ZERO, 2.0, 3.0).y, ImpactFx.CHEST_MAX, 0.001, "a giant is struck where the weapon swings")
	near(ImpactFx.contact_point(Vector3(0, 0, 9), Vector3.ZERO, 0.4, 0.5).y, 0.45, 0.001, "a tiny one at its own chest")


func test_streaks_fly_off_the_body_already_open() -> void:
	var r := _world()
	ImpactFx.contact(r, Vector3(0, 0, 3), Vector3.ZERO, 0.8, 1.0, Color.WHITE, 7, 1.0)
	eq(_burst_of(r).multimesh.instance_count, 7)
	eq(r.find_children("*", "GeometryInstance3D", true, false).size(), 2, "two draws a burst, not one a streak")
	for n in 20:
		var furthest := 0.0
		for w in ImpactFx.ways(Vector3.BACK, 7, 1.0, ImpactFx.CONTACT_SPREAD):
			var o := ImpactFx.streak_at(w, 1.0, ImpactFx.OPEN).origin
			check(o.z > -0.4, "a streak doesn't fly into the body (%.2f)" % o.z)
			furthest = maxf(furthest, o.length())
		check(furthest > 0.4, "open on the frame the pause holds (%.2f m)" % furthest)


func test_the_pause_that_ends_last_wins() -> void:
	_world()
	var long := ImpactFeel.pause(tree, 0.12)
	var short := ImpactFeel.pause(tree, 0.03)
	near(long.time_left, 0.12 * Tuning.HITSTOP_SCALE, 0.001, "scaled once")
	short.timeout.emit()
	near(Engine.time_scale, ImpactFeel.SLOW, 0.0001, "a jab doesn't cut the longer pause short")
	long.timeout.emit()
	near(Engine.time_scale, 1.0, 0.0001)
	near(ImpactFeel.pause(tree, 5.0).time_left, ImpactFeel.PAUSE_MAX, 0.001, "capped")
	ImpactFeel.reset()


func test_a_weapon_pause_runs_on_the_shared_clock() -> void:
	var r := _world()
	var pl := _player(r)
	pl._hitstop(0.0)
	near(Engine.time_scale, 1.0, 0.0001, "no pause, no hitch (the Burner)")
	pl._hitstop(0.05)
	near(Engine.time_scale, ImpactFeel.SLOW, 0.0001)
	eq(ImpactFeel._holding.size(), 1)
	ImpactFeel.reset()


func test_the_thump_follows_the_blow_not_the_build() -> void:
	var r := _world()
	var pl := _player(r)
	var foe := _mk(r, "Rustcarapace", Vector3.ZERO)
	foe.max_hp = 1e7
	foe.hp = 1e7
	check(not pl.weapon_strike(foe, 3.0, false).heavy, "a jab from a strong build")
	pl._finishing = true
	check(pl.weapon_strike(foe, 1.0, false).heavy, "a finisher")
	pl._finishing = false
	pl._charged_blow = true
	check(pl.weapon_strike(foe, 1.0, false).heavy, "a charged blow")
	pl._charged_blow = false
	ImpactFeel.reset()


func test_heavier_weapons_make_bigger_sparks() -> void:
	var want := {"Talons": 0, "Twinblades": 0, "Rapier": 0, "Gauntlets": 0, "Longblade": 1, "Spear": 1, "Thin Axe": 1, "Flail": 1, "Staff": 1,
		"Mace": 2, "Honed Axe": 2, "Double-Head Axe": 2, "Greatblade": 2, "Lance": 2, "Breakers": 2, "Warhammer": 2}
	for fam in want:
		eq(SliceContent.weapon(fam, Enums.Grade.ALPHA).weight(), want[fam], fam)
	var light := SliceContent.weapon("Talons", Enums.Grade.ALPHA)
	var heavy := SliceContent.weapon("Warhammer", Enums.Grade.ALPHA)
	check(PlayerController.blow_size(light, false) < PlayerController.blow_size(heavy, false), "weight shows")
	check(PlayerController.blow_size(heavy, true) > PlayerController.blow_size(heavy, false), "a finisher is bigger")
