extends TestCase
## Step 128 (PLAN-region2): new kind 2, the Rootstalker (a root ridge under the ground; its grab
## springs a root snare: a red ring 0.8 s, then Bind 1.5 s; it climbs out beside it, open; the
## pack piles in through the Bind opening), and region 2's recipe set in Encounter.

const FAR := Vector3(-1450, 0, 1450)
## Region 2's cast (PLAN-region2 "The cast"), plus the underlings a commander brings.
const CAST := ["Gristlehop", "Mirebulb", "Hexlantern", "Siltmaw", "Reedlash", "Brinecrab Sentinel",
	"Sporewing", "Bogmarshal", "Hollowstump", "Gloomtoad", "Leechling", "Rootstalker", "Warden", "Mender"]


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _enemy(kind: String, at: Vector3, target: Combatant, level: int = 16) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, level, Enums.Variant.NORMAL, 17)
	_root().add_child(e)
	e.global_position = at
	e.target = target
	e.rotation.y = 0.0
	e.wall_probe = func(_f, _d, _l): return {}
	return e


func _snares() -> Array:
	return _root().get_children().filter(func(n): return n is FloorHazard and n.kind == FloorHazard.Kind.ROOTS)


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.free()
	for n in _root().get_children():
		if n is FloorHazard or n is AttackTelegraph:
			n.free()
	Enemy._grab_free_at.clear()


func _run(e: Enemy, done: Callable, steps: int = 120, dt: float = 0.05) -> void:
	for i in steps:
		if done.call():
			return
		e._physics_process(dt)


## A buried stalker at FAR, its grab ready; the player `dist` m in front of it.
func _stalker(dist: float) -> Array:
	Enemy._grab_free_at.clear()
	var pc := _player(FAR + Vector3(0, 0, -dist))
	var e := _enemy("Rootstalker", FAR, pc)
	e._set_buried(true)
	return [e, pc]


# --- Profile, data, assets ----------------------------------------------------------------

func test_profile_and_assets() -> void:
	var k := "Rootstalker"
	check(EnemyProfiles.DATA.has(k) and not EnemyProfiles.DATA[k].has("base"), "a new kind with its own profile")
	eq(EnemyProfiles.of(k).pattern, "stalk")
	eq(EnemyProfiles.of(k).special, "grab")
	check("pinner" in EnemyProfiles.of(k).pack_roles, "a pinner: its Bind sets up the pack")
	check(SliceContent.ENEMIES.has(k), "it has data")
	eq(SliceContent.ENEMIES[k].element, Enums.Element.GROUND)
	eq(Encounter.role(k), "emerger")
	check(ModelLibrary.has_recipe(ModelLibrary.id_for(k)), "it has a rig")
	check(ModelLibrary.art_path(ModelLibrary.id_for(k)) != "", "and its Blender model")
	check(CompendiumText.ENEMY_TEXT.has(k), "and compendium text")
	check("rs_ready" in EnemyMoves.HOLDS, "its wind-up is a held tell")
	for a in ["rs_rake", "rs_drag"]:
		check(EnemyMoves.CONTACT.has(a), "%s lands on its contact frame" % a)
	for a in ["rs_burst", "rs_sink"]:
		check(EnemyMoves.KEYS.has(a), "%s is keyed" % a)
	eq(EnemyMoves.basic(k, "emerge", ""), "rs_burst")
	eq(EnemyMoves.basic(k, "sink", ""), "rs_sink")
	for snd in ["stalk_creep", "stalk_burst"]:
		check(SfxSynth.SOUNDS.has(snd), "%s is synthesised" % snd)
		eq(SfxSynth.variants_of(snd), 5)
	eq(SfxHits.MATERIAL.get(k, ""), "earth")


func test_buried_it_is_a_root_ridge_out_of_reach() -> void:
	var s := _stalker(6.0)
	var e: Enemy = s[0]
	check(e.hit_radius() < 0.0, "under the ground nothing reaches it")
	check(e._ripple != null and e._ripple.visible, "its ridge shows where it is")
	var tori := 0
	for hump in e._ripple.get_children():
		for m in hump.get_children():
			if m is MeshInstance3D and m.mesh is TorusMesh:
				tori += 1
	eq(tori, 6, "arched roots (three humps of two), not a Siltmaw's earth mounds")
	_free(s)


# --- The grab -----------------------------------------------------------------------------

func test_the_grab_springs_a_root_snare_where_you_stand() -> void:
	var s := _stalker(5.0)
	var e: Enemy = s[0]
	var pc: PlayerController = s[1]
	check(e._special_ready(pc.global_position - e.global_position), "buried and free: the grab is ready")
	var grabs := Enemy.root_grabs
	e._start_special()
	eq(Enemy.root_grabs, grabs + 1)
	var sn := _snares()
	eq(sn.size(), 1, "a root snare")
	var h: FloorHazard = sn[0]
	check(h.one_shot, "a one-shot snare, not a trap that re-arms")
	eq(h.look(), "warn", "its red ring is closing from the first moment")
	check(h.covers(pc.global_position), "round the player's feet")
	eq(e._state, Enemy.State.TRAVEL, "the ridge runs in under the ground")
	check(e.buried, "still out of reach while it runs")
	_free(s)


func test_the_snare_binds_after_its_warning_and_never_stacks() -> void:
	var s := _stalker(5.0)
	var e: Enemy = s[0]
	var pc: PlayerController = s[1]
	e._start_special()
	var h: FloorHazard = _snares()[0]
	var binds := Enemy.root_binds
	h.advance(FloorHazard.ROOTS_WARN - 0.05, [pc])
	check(not pc.statuses.has(Enums.Status.BIND), "nothing before the ring closes")
	h.advance(0.1, [pc])
	check(pc.statuses.has(Enums.Status.BIND), "then the roots snap: Bound")
	eq(Enemy.root_binds, binds + 1)
	check(GroupTactics.opening(pc), "a Bound player is an opening: the pack piles in")
	check(pc.statuses.time_left(Enums.Status.BIND) <= FloorHazard.ROOTS_BIND + 0.001, "1.5 s at most")
	# A second snare on a Bound player refreshes, never adds.
	var h2 := FloorHazard.root_snare(pc.global_position)
	h2.advance(FloorHazard.ROOTS_WARN + 0.05, [pc])
	check(pc.statuses.time_left(Enums.Status.BIND) <= FloorHazard.ROOTS_BIND + 0.001, "a refresh, never a stack")
	h2.free()
	_free(s)


func test_stepping_out_of_the_ring_escapes() -> void:
	var s := _stalker(5.0)
	var e: Enemy = s[0]
	var pc: PlayerController = s[1]
	e._start_special()
	var h: FloorHazard = _snares()[0]
	h.advance(0.4, [pc])
	pc.global_position += Vector3(3.0, 0, 0)
	h.advance(0.5, [pc])
	check(not pc.statuses.has(Enums.Status.BIND), "out of the ring when it snaps: free")
	_free(s)


## Where its run under the ground ends (unit tests move no bodies: read the travel).
func _run_end(e: Enemy) -> Vector3:
	return e.global_position + e._travel.dir * float(e._travel.speed) * float(e._travel.left)


func test_it_climbs_out_beside_the_snare_and_stands_open() -> void:
	var s := _stalker(5.0)
	var e: Enemy = s[0]
	var pc: PlayerController = s[1]
	e._start_special()
	var end := _run_end(e)
	var d := Vector2(end.x - pc.global_position.x, end.z - pc.global_position.z).length()
	near(d, float(e.profile.grab_beside), 0.05, "it runs in to beside the snare")
	check(end.z > pc.global_position.z, "on its own side")
	_run(e, func(): return e._state == Enemy.State.EMERGE)
	eq(e._state, Enemy.State.EMERGE, "it tears up out of the ground")
	check(not e.buried and e.hit_radius() > 0.0, "and can be hit")
	near(e._timer, float(e.profile.grab_punish), 0.06, "open for grab_punish s")
	_free(s)


func test_a_wall_keeps_it_on_this_side() -> void:
	var s := _stalker(5.0)
	var e: Enemy = s[0]
	var pc: PlayerController = s[1]
	e.wall_probe = func(from: Vector3, _d, _l): return {"position": from + Vector3(0, 0, 1.2), "normal": Vector3.FORWARD}
	e._start_special()
	var end := _run_end(e)
	var d := Vector2(end.x - pc.global_position.x, end.z - pc.global_position.z).length()
	check(d < 1.2, "short of the wall behind the snare (%.2f)" % d)
	_free(s)


func test_no_chained_bind() -> void:
	var s := _stalker(5.0)
	var e: Enemy = s[0]
	var pc: PlayerController = s[1]
	var e2 := _enemy("Rootstalker", FAR + Vector3(4, 0, 0), pc)
	e2._set_buried(true)
	e._start_special()
	var now := e._now()
	check(not e2._special_ready(Vector3.ZERO), "a second stalker waits while a snare is out")
	pc.apply_status(Enums.Status.BIND, 0.0, false, 1.5)
	Enemy._grab_free_at.clear()
	check(not Enemy.grab_free(pc, now), "and never grabs a Bound player")
	pc.statuses.clear_debuffs(true)
	check(Enemy.grab_free(pc, now), "free again once Bind is over and the grace has run")
	Enemy._grab_free_at[pc.get_instance_id()] = now + 10.0
	check(not Enemy.grab_free(pc, now + 9.0), "the grace holds until its time")
	_free([e2])
	_free(s)


func test_up_top_it_rakes_then_sinks() -> void:
	var s := _stalker(1.6)
	var e: Enemy = s[0]
	e._set_buried(false)
	e._state = Enemy.State.MOVE
	e._special_cd = 5.0
	_run(e, func(): return e._state == Enemy.State.WINDUP, 20)
	eq(e._state, Enemy.State.WINDUP, "close by it winds up its rake")
	_run(e, func(): return e.buried, 200)
	check(e.buried, "after its string it sinks again")
	_free(s)


# --- Region 2's recipe set ------------------------------------------------------------------

func test_region_two_recipes_fit_the_budget_and_the_cast() -> void:
	var ids := Encounter.set_ids("gloamfen")
	check(ids.size() >= 13, "every question region 1 asks, asked by region 2's cast")
	for id in ids:
		check(Encounter.RECIPES.has(id), "%s exists" % id)
		check(String(id).begins_with("fen_"), "%s is region 2's" % id)
		for k in Encounter.kinds_of(id):
			check(k in CAST, "%s: %s is in region 2's cast" % [id, k])
		var r: Dictionary = Encounter.RECIPES[id]
		var lineups: Array = [r.waves] if r.has("waves") else r.pools
		for waves in lineups:
			for w in waves:
				check(Encounter.wave_cost(w) <= Encounter.BUDGET[0] + 0.01, "%s fits the Normal budget" % id)
	for kind in ["Rootstalker", "Gloomtoad", "Leechling", "Sporewing", "Hollowstump", "Bogmarshal"]:
		check(ids.any(func(id): return kind in Encounter.kinds_of(id)), "%s is used" % kind)


func test_region_two_rolls_a_bogmarshal() -> void:
	var rng := RandomNumberGenerator.new()
	var seen := false
	for i in 60:
		rng.seed = i
		var w: Array = Encounter.waves("fen_skirmish", rng, Enums.Mode.NORMAL)
		for e in w[0]:
			check(e.kind != "Warcaller", "never a Warcaller in region 2")
			if e.kind == "Bogmarshal":
				seen = true
				check(Encounter.wave_cost(w[0]) <= Encounter.BUDGET[0] + 0.5, "trimmed to the budget")
	check(seen, "a rolled commander is a Bogmarshal")
	rng.seed = 3
	var p := Encounter.pack("fen_warband", rng, Enums.Mode.NORMAL, Tuning.AFFINITY_WEIGHTS.swamp)
	check(p.commander, "the warband is always led")
	eq(p.commander_kind, "Bogmarshal", "by a Bogmarshal, which the field stands off its squad")
	check(p.underling in ["Warden", "Mender"], "with its underling")


func test_region_one_is_unchanged() -> void:
	var rng := RandomNumberGenerator.new()
	for id in ["warband", "skirmish", "colour_pack", "elite"]:
		eq(Encounter.commander_kind(id), "Warcaller")
		for i in 30:
			rng.seed = i
			for e in Encounter.waves(id, rng, Enums.Mode.HARD)[0]:
				check(e.kind != "Bogmarshal", "region 1 never rolls a Bogmarshal")
	rng.seed = 7
	eq(Encounter.pack("warband", rng, Enums.Mode.NORMAL).commander_kind, "Warcaller")


func test_the_bind_rule() -> void:
	for id in Encounter.set_ids("gloamfen"):
		var r: Dictionary = Encounter.RECIPES[id]
		if "Rootstalker" in Encounter.kinds_of(id):
			check(r.get("hazard", "") != "roots", "%s: no grasping roots with Rootstalkers" % id)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var w := Encounter.waves("fen_burrow_ambush", rng, Enums.Mode.NORMAL)
	check(not Encounter.roots_allowed(w, Enums.Mode.NORMAL), "no roots in a Rootstalker room on Normal")
	check(Encounter.roots_allowed(w, Enums.Mode.HARD), "Hard may combine them")
	check(Encounter.roots_allowed(Encounter.waves("fen_kill_zone", rng, Enums.Mode.NORMAL), Enums.Mode.NORMAL),
		"a room without Rootstalkers may have roots")


func test_the_set_has_the_regions_shape() -> void:
	var st := Encounter.recipe_set("gloamfen")
	eq(st.packs, ["fen_skirmish", "fen_kill_zone", "fen_crossfire", "fen_guard", "fen_burrow_ambush",
		"fen_swarm", "fen_warband"], "packs in the plan's route order")
	for ev in [&"elite", &"rockslide", &"burrow", &"colour"]:
		check(st.events.has(ev), "the field event %s has a recipe" % ev)
	eq(st.affinity, Tuning.AFFINITY_WEIGHTS.swamp, "colours lean Venom")
	var nest: Array = Encounter.RECIPES.fen_swarm.waves[0]
	eq(nest[0].get("style", ""), "hatch", "the nest's Leechlings hatch")


func test_a_rootstalker_never_comes_without_a_pack_to_pile_in() -> void:
	# A field pack is a recipe's first wave alone: wherever Rootstalkers come, someone else comes too.
	for id in Encounter.set_ids("gloamfen"):
		var r: Dictionary = Encounter.RECIPES[id]
		var lineups: Array = [r.waves] if r.has("waves") else r.pools
		for waves in lineups:
			for w in waves:
				if w.any(func(e): return e.kind == "Rootstalker"):
					check(w.any(func(e): return e.kind != "Rootstalker"), "%s: Rootstalkers come with a pack" % id)
