extends TestCase
## Step 51: the Leviathan fights harder: bigger tells, the geyser chase and tide cross, and a
## Spout Pup rising from an empty well at every 20% of its health lost.

const FAR := Vector3(-1250, 0, -1250)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func test_zones_are_wide() -> void:
	check(SpireLeviathan.BREACH_RADIUS >= 4.4, "the breach circle is big")
	check(SpireLeviathan.LUNGE_WIDTH >= 4.2, "the lunge line is wide")
	check(SpireLeviathan.SWEEP_RADIUS >= 11.0 and SpireLeviathan.SWEEP_ANGLE >= 150.0, "the sweep covers most of a side")
	check(SpireLeviathan.VOLLEY_RADIUS >= 2.8, "volley circles are big")


func test_a_pup_rises_for_every_fifth_of_its_health() -> void:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = FAR + Vector3(0, 0, 10)
	var e := SpireLeviathan.new()
	e.setup("Spire Leviathan", 8, Enums.Variant.NORMAL, 21)
	_root().add_child(e)
	e.global_position = FAR
	e.target = pc
	var seen: Array = []
	e.summoned.connect(func(a): seen.append(a))
	for i in 3:
		e._physics_process(0.05)
	eq(e.pups.size(), 0, "none at full health")
	e.hp = e.max_hp * 0.79
	e._physics_process(0.05)
	eq(e.pups.size(), 1, "one below 80%")
	eq(seen.size(), 1, "announced as a summon")
	check(e.pups[0].well_index != e.well, "never in the well the boss uses")
	e.hp = e.max_hp * 0.15
	for i in 6:
		e._physics_process(0.05)
	check(e.pups.size() <= 3, "never more pups than free wells")
	check(e._pups_spawned >= 3, "later thresholds each add one")
	var wells := {}
	for p in e.pups:
		check(not wells.has(p.well_index), "one pup per well")
		wells[p.well_index] = true
	for p in e.pups:
		p._physics_process(2.0)
		check(p.stats.strength > 0.0, "a pup has stats")
	e._on_died()
	for p in e.pups.duplicate():
		check(not is_instance_valid(p) or p._gone, "pups sink when the boss dies")
	for n in _root().get_children():
		if n is SerpentBody or n is AttackTelegraph or n is FloorHazard or n is SpoutPup:
			n.free()
	if is_instance_valid(e):
		e.free()
	pc.free()
