extends TestCase
## Step 305 (PLAN-region4 R4-09): the Royal guards. The Dawn Lion (pounce; its glare Burns after 1.5 s),
## the Tidemoth (a gravity ring: pull, then push, never off an isle edge) and the Starstag (star nodes
## whose constellation lines go live in sequence).

const KINDS := ["Dawn Lion", "Tidemoth", "Starstag"]


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _enemy(kind: String, at: Vector3, target: Combatant) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 5, Enums.Variant.NORMAL, 13)
	_root().add_child(e)
	e.global_position = at
	e.target = target
	e.ground_probe = func(_p): return true
	return e


func _clear() -> void:
	for n in _root().get_children():
		if n is AttackTelegraph or n is StarNode or n is MeshInstance3D:
			n.free()


func test_data_profiles_and_moves() -> void:
	for k in KINDS:
		check(SliceContent.ENEMIES.has(k), "%s is in the roster" % k)
		var id := ModelLibrary.id_for(k)
		check(ModelLibrary.has_recipe(id), "%s has a rig" % k)
		check(ModelLibrary.art_path(id) != "", "%s has its Blender model" % k)
		var p := EnemyProfiles.of(k)
		check(float(p.tell) >= 1.0, "%s special has a readable tell" % k)
	eq(EnemyProfiles.of("Dawn Lion").special, "lion_pounce")
	eq(EnemyProfiles.of("Tidemoth").special, "gravity_ring")
	eq(EnemyProfiles.of("Starstag").special, "constellation")
	near(float(EnemyProfiles.of("Dawn Lion").glare_time), 1.5)
	for a in ["dl_ready", "dl_swipe", "dl_crouch", "dl_leap", "dl_land", "tm_spit", "tm_pulse", "tm_pull", "tm_rest",
			"ss_ready", "ss_swing", "ss_bolt", "ss_link", "ss_rest"]:
		check(EnemyMoves.KEYS.has(a), "%s is keyed" % a)
	for a in ["dl_ready", "dl_crouch", "tm_pulse", "tm_pull", "ss_ready", "ss_link"]:
		check(a in EnemyMoves.HOLDS, "%s is a held tell" % a)
	for a in ["dl_swipe", "tm_spit", "ss_swing", "ss_bolt"]:
		check(EnemyMoves.CONTACT.has(a), "%s lands on its contact frame" % a)
	for s in ["lion_roar", "lion_pounce", "glare_hum", "glare_burn", "moth_hum", "moth_pulse", "stag_call",
			"star_node_charge", "constellation_zap", "star_node_break"]:
		check(SfxSynth.SOUNDS.has(s), "%s is a synthesised sound" % s)


func test_lion_glare_burns_after_1_5s_in_front_only() -> void:
	var pc := _player(Vector3(0, 0, -4))
	var e := _enemy("Dawn Lion", Vector3(0, 0, 0), pc)
	e.face(Vector3(0, 0, -1), 1.0, 1000.0)
	e.wall_probe = func(_f, _d, _l): return {}
	for i in 12:   # 1.2 s in the glare: warm, no Burn yet
		RoyalGuards.glare_tick(e, 0.1)
	check(not pc.statuses.has(Enums.Status.BURN), "1.2 s in the glare does not Burn yet")
	for i in 5:
		RoyalGuards.glare_tick(e, 0.1)
	check(pc.statuses.has(Enums.Status.BURN), "past 1.5 s in the glare you Burn")
	# Behind it is shade: no heat builds.
	pc.statuses = StatusEffects.new()
	e.guard.clear()
	pc.global_position = Vector3(0, 0, 4)
	for i in 30:
		RoyalGuards.glare_tick(e, 0.1)
	check(not pc.statuses.has(Enums.Status.BURN), "behind the lion is shade")
	e.free()
	pc.free()
	_clear()


func test_lion_pounce_is_telegraphed_and_stops_at_an_edge() -> void:
	var pc := _player(Vector3(0, 0, -7))
	var e := _enemy("Dawn Lion", Vector3(0, 0, 0), pc)
	e.wall_probe = func(_f, _d, _l): return {}
	e.ground_probe = func(p): return p.z > -3.0   # the isle ends 3 m ahead
	e._state = Enemy.State.SPECIAL   # _start_special sets this before the move
	RoyalGuards.lion_pounce(e, 1.0)
	eq(_root().get_children().filter(func(n): return n is AttackTelegraph).size(), 1, "one red circle during the tell")
	check(e._queued.is_valid(), "the leap waits for the tell")
	e._timer = 0.0
	e._physics_process(0.05)   # the tell is over: the leap starts
	eq(e._state, Enemy.State.TRAVEL)
	check(float(e._travel.dir.z) < 0.0, "it leaps toward you")
	var reach: float = float(e._travel.left) * float(e._travel.speed)
	check(reach <= 3.2, "it never leaps past the isle edge (%.2f m)" % reach)
	e.free()
	pc.free()
	_clear()


func test_tidemoth_ring_pulls_then_pushes_and_stops_at_edge() -> void:
	var pc := _player(Vector3(3.5, 0, 0))
	var e := _enemy("Tidemoth", Vector3(0, 0, 0), pc)
	RoyalGuards.gravity_ring(e, 1.1)
	check(_root().get_children().any(func(n): return n is AttackTelegraph), "a red ring marks the pull")
	e._timer = 0.0
	e._physics_process(0.05)   # the ring begins
	check(e.guard.has("ring"), "the ring is live")
	var shoved := {"v": Vector3.ZERO}
	pc.shove(Vector3.ZERO)
	RoyalGuards._ring_tick(e, 0.05)
	check(pc._shove.x < 0.0, "pulled toward the centre")
	# An edge just past the player: the pull is inward, so it still pulls; the push must stop.
	e.guard.ring.phase = "push"
	e.guard.ring.left = 0.5
	e.ground_probe = func(p): return p.x < 4.0   # the isle ends right beyond the player
	pc.shove(Vector3.ZERO)
	RoyalGuards._ring_tick(e, 0.05)
	near(pc._shove.x, 0.0, 0.001, "the push stops at the edge, never carrying you off")
	e.ground_probe = func(_p): return true
	RoyalGuards._ring_tick(e, 0.05)
	check(pc._shove.x > 0.0, "with ground behind you the push throws you out")
	e.free()
	pc.free()
	_clear()


func test_starstag_constellation_lines_go_live_in_sequence() -> void:
	var pc := _player(Vector3(0, 0, -6))
	var e := _enemy("Starstag", Vector3(0, 0, 0), pc)
	e.wall_probe = func(_f, _d, _l): return {}
	RoyalGuards.constellation(e, 1.2)
	var c: Dictionary = e.guard.get("const", {})
	eq(c.get("nodes", []).size(), 3, "three star nodes grow round you")
	eq(c.pairs.size(), 3, "three lines link them")
	check(_root().get_children().any(func(n): return n is StarNode), "the nodes are in the world")
	# Plant -> first line tell -> live, in order.
	RoyalGuards._const_tick(e, 1.3)
	eq(c.phase, "tell")
	eq(c.i, 0)
	RoyalGuards._const_tick(e, float(e.profile.line_tell) + 0.01)
	eq(c.phase, "live")
	RoyalGuards._const_tick(e, float(e.profile.line_live) + 0.01)
	eq(c.i, 1, "the next line follows")
	eq(c.phase, "tell")
	# Break a node: the lines to it go dark.
	(c.nodes[2] as StarNode).hook_break()
	check(RoyalGuards._line_ends(c, 1).is_empty(), "a line to a broken node is dark")
	check(RoyalGuards._line_ends(c, 0).size() == 2, "the other line still runs")
	e.stun(1.0)
	check(not e.guard.has("const"), "a stun cuts the constellation short")
	e.free()
	pc.free()
	_clear()
