extends TestCase
## Playtest 1 E3: tiny enemies are still hit by every melee family's first blow at mid-reach.

const FAR := Vector3(-900, 0, 900)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func test_min_hit_radius_floors_tiny_bodies() -> void:
	var e := Enemy.new()
	e.setup("Gristlehop", 3, Enums.Variant.NORMAL, 5)
	_root().add_child(e)
	check(e.hit_radius() >= Tuning.MIN_HIT_RADIUS, "a small enemy is at least the minimum hit radius")
	e.free()


func test_every_melee_family_first_blow_hits_a_pup_at_mid_reach() -> void:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = FAR
	var pup := Enemy.new()
	pup.setup("Spout Pup", 5, Enums.Variant.NORMAL, 3)
	_root().add_child(pup)
	var tiny := Enemy.new()
	tiny.setup("Gristlehop", 5, Enums.Variant.NORMAL, 3)
	_root().add_child(tiny)
	for fam in SliceContent.FAMILIES:
		var w := SliceContent.weapon(fam)
		if w.ranged:
			continue
		pc.weapon = w
		var f := pc.forward()
		for target in [pup, tiny]:
			# Mid-reach, and a low one: the target's node sits below the blade line.
			target.global_position = FAR + f * w.reach * 0.5
			var imp := pc.impact_point(w.reach)
			check(pc._in_blow(target, w.reach, w.arc_degrees, imp), "%s hits %s at mid-reach" % [fam, target.kind])
			target.global_position = FAR + f * w.reach * 0.5 + Vector3(0, -0.6, 0)
			check(pc._in_blow(target, w.reach, w.arc_degrees, imp), "%s hits a low %s" % [fam, target.kind])
	pup.free()
	tiny.free()
	pc.free()
