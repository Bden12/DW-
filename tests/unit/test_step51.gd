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


func test_pipes_line_the_walls() -> void:
	var pts := SpireLeviathan.pipe_points(FAR)
	eq(pts.size(), 8, "eight pipes, two on each wall")
	for pp in pts:
		var rel: Vector3 = pp.pos - FAR
		check(absf(absf(rel.x) - SpireLeviathan.ARENA_HALF) < 0.01 or absf(absf(rel.z) - SpireLeviathan.ARENA_HALF) < 0.01,
			"each pipe sits in a wall")
		check((pp.dir as Vector3).dot(rel) < 0.0, "and fires toward the middle")


func test_a_pipe_fires_on_its_timer_and_the_first_topple_calls_a_tornado() -> void:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = FAR + Vector3(0, 0, 12)
	var e := SpireLeviathan.new()
	e.setup("Spire Leviathan", 8, Enums.Variant.NORMAL, 21)
	_root().add_child(e)
	e.global_position = FAR
	e.target = pc
	e._physics_process(0.05)
	var before := _root().get_child_count()
	e._pipe_t = 0.01
	e._physics_process(0.05)
	var lines := 0
	for n in _root().get_children():
		if n is AttackTelegraph:
			lines += 1
	check(lines >= 1, "a pipe telegraphs a line")
	check(e._pipe_t > 5.0, "and rearms")
	e._topple()
	check(e._tornado_due, "the first topple owes a tornado")
	e._retreat()
	check(is_instance_valid(e.tornado), "it calls the tornado as it retreats")
	var start: Vector3 = e.tornado.global_position
	for i in 40:
		e.tornado._process(0.1)
	check(e.tornado.global_position.distance_to(start) > 1.5, "the tornado follows")
	check(e.tornado.global_position.distance_to(start) < 4.0 * 2.6 + 1.0, "but slowly")
	e.topples = 2
	var t0: WaterTornado = e.tornado
	e._tornado_due = false
	e._retreat()
	check(e.tornado == t0, "later topples call no second one")
	for n in _root().get_children():
		if n is SerpentBody or n is AttackTelegraph or n is FloorHazard or n is SpoutPup or n is WaterTornado:
			n.free()
	e.free()
	pc.free()


func test_the_boss_dies_in_a_sequence_not_at_once() -> void:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = FAR + Vector3(0, 0, 12)
	var e := SpireLeviathan.new()
	e.setup("Spire Leviathan", 8, Enums.Variant.NORMAL, 21)
	_root().add_child(e)
	e.global_position = FAR
	e.target = pc
	e._physics_process(0.05)
	e.hp = 0.0
	e._on_died()
	check(e._dying and is_instance_valid(e), "it stays in the world while it dies")
	check(not e.is_in_group("enemies") and e.collision_layer == 0, "but can't be hit or targeted")
	for i in 200:
		e._physics_process(0.05)
	check(e._death_step >= 3, "it crashed and began to sink")
	check(e.crown_broken, "the crown shattered on the way")
	for i in 80:
		if is_instance_valid(e):
			e._physics_process(0.05)
	check(e.is_queued_for_deletion() or not is_instance_valid(e), "and it is freed at the end")
	for n in _root().get_children():
		if n is SerpentBody or n is AttackTelegraph or n is FloorHazard or n is SpoutPup or n is WaterTornado or n is WaterBeam:
			n.free()
	if is_instance_valid(e) and not e.is_queued_for_deletion():
		e.free()
	pc.free()
