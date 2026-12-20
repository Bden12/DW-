extends TestCase
## Step 311 (plan row R4-06): Ascended batch 1. Cloudmaw (a breach that never shoves), Starshell Sentinel (a shell
## that reflects shots and that the Starhook's pull tears off), Skyrake (crossing dives on Hard).

const FAR := Vector3(-1450, 0, 1450)
const KINDS := ["Cloudmaw", "Starshell Sentinel", "Skyrake"]


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _enemy(kind: String, at: Vector3, target: Combatant, mode: Enums.Mode = Enums.Mode.NORMAL) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 40, Enums.Variant.NORMAL, 17, mode)
	_root().add_child(e)
	e.global_position = at
	e.target = target
	e.wall_probe = func(_f, _d, _l): return {}
	return e


func _clean(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.free()
	for n in _root().get_children():
		if n is AttackTelegraph or n is ShellPlate:
			n.free()


func _lines() -> Array:
	return _root().get_children().filter(func(n): return n is AttackTelegraph and n.shape == AttackTelegraph.Shape.LINE)


# --- Data, profiles, assets -----------------------------------------------------------------------

func test_profiles_and_assets() -> void:
	var parents := {"Cloudmaw": "Siltmaw", "Starshell Sentinel": "Brinecrab Sentinel", "Skyrake": "Gullrake"}
	for k in KINDS:
		eq(EnemyProfiles.DATA[k].base, parents[k], "%s evolves %s" % [k, parents[k]])
		var p: String = parents[k]
		check(SliceContent.ENEMIES[k].stats[0] > SliceContent.ENEMIES[p].stats[0], "%s has more HP than its parent" % k)
		check(Encounter.ROLES.has(k) and k in Encounter.REGION4_KINDS, "%s is a role and a region 4 kind" % k)
		eq(Encounter.role(k), Encounter.role(p), "%s keeps its parent's role" % k)
		check(ModelLibrary.has_recipe(ModelLibrary.id_for(k)), "%s has a rig" % k)
		check(ModelLibrary.art_path(ModelLibrary.id_for(k)) != "", "%s has a Blender model" % k)
		check(CompendiumText.ENEMY_TEXT.has(k), "%s has compendium text" % k)
		var mv: Dictionary = EnemyProfiles.of(k).moves
		for from in mv:
			check(EnemyMoves.KEYS.has(mv[from]), "%s: %s is keyed" % [k, mv[from]])
		for snd in EnemyProfiles.of(k).get("sounds", {}).values():
			check(SfxSynth.SOUNDS.has(snd), "%s: sound %s exists" % [k, snd])
		check(EnemyProfiles.family(k) == &"", "%s is Ascended, not an experiment" % k)
	for snd in ["cloud_shadow", "cloud_breach", "shell_reflect", "shell_tear", "shell_regrow"]:
		check(SfxSynth.SOUNDS.has(snd), "sound %s exists" % snd)
	for h in ["cm_gape", "sh_ready", "sh_torn", "sk_rear"]:
		check(h in EnemyMoves.HOLDS, "%s is a held tell" % h)
	eq(EnemyProfiles.of("Cloudmaw").heave_every, 0, "the Cloudmaw never heaves (a sideways fling)")
	check(EnemyProfiles.of("Cloudmaw").no_shove, "the Cloudmaw never shoves")


# --- Cloudmaw ---------------------------------------------------------------------------------------

func test_breach_inland_is_under_you() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6))
	var e := _enemy("Cloudmaw", FAR, pc)
	e.ground_probe = func(_p): return true
	var plan := Ascended1.breach_plan(e, pc.global_position)
	check(not plan.edge, "no edge near: an ordinary breach")
	check(plan.spot.distance_to(pc.global_position) < 0.01, "right under you")
	eq(plan.radius, float(e.profile.breach_radius) * e.scale.x)
	_clean([e, pc])


func test_breach_near_an_edge_is_bigger_and_toward_the_rim() -> void:
	var pc := _player(FAR + Vector3(8, 0, 0))
	var e := _enemy("Cloudmaw", FAR, pc)
	e.ground_probe = func(p): return p.x < FAR.x + 10.0   # the isle ends 2 m east of you
	var plan := Ascended1.breach_plan(e, pc.global_position)
	check(plan.edge, "an edge within the probe")
	check(plan.spot.x > pc.global_position.x, "the shadow is pulled toward the rim")
	check(plan.radius > float(e.profile.breach_radius) * e.scale.x, "and bigger")
	pc.global_position = FAR + Vector3(2, 0, 0)   # 8 m from the rim: well back
	check(not Ascended1.breach_plan(e, pc.global_position).edge, "stand back from the edge and it is the ordinary breach")
	_clean([e, pc])


func test_breach_is_warned_hurts_and_never_shoves() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6))
	var e := _enemy("Cloudmaw", FAR, pc)
	e.ground_probe = func(_p): return true
	e._surface(1.0)
	var circles := _root().get_children().filter(func(n): return n is AttackTelegraph)
	eq(circles.size(), 1, "a red shadow marks the spot")
	eq(e.breaches, 0, "nothing hits before the tell ends")
	var hp := pc.hp
	e._queued.call()
	eq(e.breaches, 1, "it breaches")
	check(pc.hp < hp, "and hurts whoever stayed in the shadow")
	eq(pc._shove, Vector3.ZERO, "and never shoves")
	_clean([e, pc])


func test_breach_misses_whoever_stepped_out() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6))
	var e := _enemy("Cloudmaw", FAR, pc)
	e.ground_probe = func(_p): return true
	e._surface(1.0)
	pc.global_position = FAR + Vector3(6, 0, -6)
	var hp := pc.hp
	e._queued.call()
	eq(pc.hp, hp, "stepping out of the shadow is safe")
	_clean([e, pc])


# --- Starshell Sentinel ---------------------------------------------------------------------------

func test_shell_catches_shots_from_every_side_and_melee_by_the_claw() -> void:
	var pc := _player(FAR + Vector3(0, 0, -4))
	var e := _enemy("Starshell Sentinel", FAR, pc)
	var behind := FAR + Vector3(0, 0, 5)
	check(e.claw_guards(behind, true), "a shot from behind is caught by the shell")
	check(not e.claw_guards(behind, false), "a blade from behind finds the soft back")
	check(not Ascended1.shell_guards(e, false), "spells and blades are not the shell's business")
	_clean([e, pc])


func test_reflect_hurts_the_shooter_with_a_gap() -> void:
	var pc := _player(FAR + Vector3(0, 0, -4))
	var e := _enemy("Starshell Sentinel", FAR, pc)
	var hp := pc.hp
	check(Ascended1.reflect(e, pc), "the shot is thrown back")
	check(pc.hp < hp, "and costs the shooter health")
	var hp2 := pc.hp
	check(not Ascended1.reflect(e, pc), "not again inside the gap")
	eq(pc.hp, hp2)
	eq(e.reflects, 1)
	_clean([e, pc])


func test_pull_tears_the_shell_off_then_it_regrows() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6))
	var e := _enemy("Starshell Sentinel", FAR, pc)
	check(Ascended1.can_tear(e), "the shell is on")
	var at := pc.global_position
	check(Ascended1.tear_shell(e, pc), "the pull lands")
	eq(pc.global_position, at, "it moves the shell, never you")
	check(e.statuses.has(Enums.Status.EXPOSED), "the Sentinel is Exposed")
	check(not e.claw_guards(FAR + Vector3(0, 0, 5), true), "its shell no longer catches shots")
	check(not e.claw_guards(pc.global_position, false), "and its claw guard is down")
	check(not Ascended1.can_tear(e), "no second tear while it is off")
	eq(e.shell_tears, 1)
	check(_tree().get_nodes_in_group(ShellPlate.GROUP).size() >= 1, "a shell plate flies to you")
	Ascended1.tick(e, float(e.profile.shell_off) + 0.1)
	check(Ascended1.can_tear(e), "after shell_off s the shell is back")
	check(e.claw_guards(FAR + Vector3(0, 0, 5), true), "and catches shots again")
	_clean([e, pc])


func test_pull_pick_rules() -> void:
	var pc := _player(FAR)
	var face := Vector3(0, 0, -1)
	var shell := _enemy("Starshell Sentinel", FAR + Vector3(0, 0, -6), pc)
	var plain := _enemy("Gullrake", FAR + Vector3(0, 0, -4), pc)
	var cands := [plain, shell]
	check(Starhook.pick_pull(null, FAR, face, cands) == shell, "only a shell-bearer can be pulled, never an arbitrary enemy")
	shell.global_position = FAR + Vector3(0, 0, -20)
	check(Starhook.pick_pull(null, FAR, face, cands) == null, "out of range")
	shell.global_position = FAR + Vector3(8, 0, -2)
	check(Starhook.pick_pull(null, FAR, face, cands) == null, "outside the cone")
	shell.global_position = FAR + Vector3(0, 0, -6)
	Ascended1.tear_shell(shell, pc)
	check(Starhook.pick_pull(null, FAR, face, cands) == null, "a bare shell-bearer is not a target")
	_clean([shell, plain, pc])


func test_the_pull_is_gated_like_the_zip() -> void:
	var pc := _player(FAR)
	var shell := _enemy("Starshell Sentinel", FAR + Vector3(0, 0, -6), pc)
	check(not pc._try_pull(), "no Starhook, no pull")
	pc.progress.grant_tool(ToolItem.STARHOOK)
	pc.face(Vector3(0, 0, -1), 1.0, 1000.0)
	check(pc._try_pull(), "owning the Starhook, facing it in range")
	check(not pc._try_pull(), "and a cooldown before the next")
	eq(pc.global_position, FAR, "the player never moved")
	_clean([shell, pc])


# --- Skyrake ----------------------------------------------------------------------------------------

func test_skyrake_cross_on_hard_only() -> void:
	var pc := _player(FAR)
	var a := _enemy("Skyrake", FAR + Vector3(0, 0, -8), pc, Enums.Mode.HARD)
	var b := _enemy("Skyrake", FAR + Vector3(8, 0, 0), pc, Enums.Mode.HARD)
	a._rake(1.0)
	var p := Ascended1.cross_partner(a, 1.0)
	check(p == b, "the crossing Skyrake is the one at a right angle")
	check(b.raking and a.crosses == 1, "both dive")
	eq(_lines().size(), 2, "two red lines, drawn together")
	_clean([a, b, pc])
	var n := _player(FAR)
	var c := _enemy("Skyrake", FAR + Vector3(0, 0, -8), n, Enums.Mode.NORMAL)
	var d := _enemy("Skyrake", FAR + Vector3(8, 0, 0), n, Enums.Mode.NORMAL)
	check(Ascended1.cross_partner(c, 1.0) == null, "no cross on Normal")
	_clean([c, d, n])


func test_skyrake_needs_a_crossing_bearing() -> void:
	var pc := _player(FAR)
	var a := _enemy("Skyrake", FAR + Vector3(0, 0, -8), pc, Enums.Mode.HARD)
	var b := _enemy("Skyrake", FAR + Vector3(1.5, 0, -8), pc, Enums.Mode.HARD)   # almost the same bearing
	check(Ascended1.cross_partner(a, 1.0) == null, "a mate on nearly the same bearing would not cross")
	_clean([a, b, pc])
