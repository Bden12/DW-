extends TestCase
## Step 304 (plan row R4-07): Ascended batch 2. Aurorawing (aurora curtains), Zenith Marshal (the aspect
## banner: Sun burns, Moon pulls, Star shocks and links), Starmote (a mote's death makes its neighbours flare).

const FAR := Vector3(-1450, 0, 1450)
const KINDS := ["Aurorawing", "Zenith Marshal", "Starmote"]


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
		if n is AttackTelegraph or n is AuroraCurtain or n is EggCluster or n is WarBanner:
			n.free()


func _lines() -> Array:
	return _root().get_children().filter(func(n): return n is AttackTelegraph and n.shape == AttackTelegraph.Shape.LINE)


# --- Data, profiles, assets -----------------------------------------------------------------------

func test_profiles_and_assets() -> void:
	var parents := {"Aurorawing": "Sporewing", "Zenith Marshal": "Bogmarshal", "Starmote": "Splicerling"}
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
			check(EnemyMoves.KEYS.has(mv[from]) or mv[from] == "tm_flare", "%s: move %s exists" % [k, mv[from]])
			check(EnemyMoves.KEYS.has(mv[from]), "%s: %s is keyed" % [k, mv[from]])
		for snd in EnemyProfiles.of(k).get("sounds", {}).values():
			check(SfxSynth.SOUNDS.has(snd), "%s: sound %s exists" % [k, snd])
		check(EnemyProfiles.family(k) == &"", "%s is Ascended, not an experiment (no Burn weakness, no lab unlock)" % k)
	for snd in ["aurora_chime", "zenith_drum", "zenith_chime", "star_drain", "star_flare"]:
		check(SfxSynth.SOUNDS.has(snd), "sound %s exists" % snd)
	check("au_draw" in EnemyMoves.HOLDS and "tm_flare" in EnemyMoves.HOLDS, "the draw and the flare are held tells")
	eq(Tuning.KIND_HP.get("Aurorawing"), Tuning.KIND_HP.get("Sporewing"), "Aurorawing is as frail as its parent")


# --- Aurorawing ---------------------------------------------------------------------------------

func test_curtain_chills_on_touch_only() -> void:
	var on := _player(FAR + Vector3(5, 0, 0))
	var off := _player(FAR + Vector3(5, 0, 3.0))
	var c := AuroraCurtain.place(_root(), FAR, Vector3.RIGHT, 10.0, 0.9, 6.0, 0.04, 0.9, 2.5, Enums.Element.WATER, Enums.Mode.NORMAL)
	var hp := on.hp
	c.advance(0.1, [on, off])
	check(on.statuses.has(Enums.Status.CHILL), "touching the curtain Chills")
	check(on.hp < hp, "and costs health")
	check(not off.statuses.has(Enums.Status.CHILL) and off.hp == off.max_hp, "three metres off is safe")
	var hp2 := on.hp
	c.advance(0.3, [on])
	eq(on.hp, hp2, "at most one touch per gap")
	c.advance(1.0, [on])
	check(on.hp < hp2, "and again after the gap")
	c.advance(10.0, [])
	check(c.is_queued_for_deletion(), "it goes after its time")
	_clean([on, off, c])


func test_aurorawing_draws_warned_curtains() -> void:
	var pc := _player(FAR + Vector3(0, 0, -9))
	var e := _enemy("Aurorawing", FAR, pc)
	e._aurora(1.2)
	var lines := _lines()
	eq(lines.size(), 2, "two warning lines on Normal")
	eq(_tree().get_nodes_in_group(AuroraCurtain.GROUP).size(), 0, "no curtain stands before its warning has filled")
	for t in lines:
		t.landed.emit(Vector3.ZERO, 0.0)
	var cs: Array = _tree().get_nodes_in_group(AuroraCurtain.GROUP)
	eq(cs.size(), 2, "two curtains stand once the lines have filled")
	check(not cs[0].covers(FAR + Vector3(0, 0, -9)) and not cs[1].covers(FAR + Vector3(0, 0, -9)), "the lane you stood in is clear")
	check(cs[0].covers(cs[0].start + cs[0].dir * 3.0), "a curtain covers its own line")
	eq(e.curtains_drawn, 2)
	_clean([e, pc])
	for c in _tree().get_nodes_in_group(AuroraCurtain.GROUP):
		c.free()


func test_hard_adds_a_third_curtain() -> void:
	var pc := _player(FAR + Vector3(0, 0, -9))
	var e := _enemy("Aurorawing", FAR, pc, Enums.Mode.HARD)
	e._aurora(1.2)
	eq(_lines().size(), 3, "three warning lines on Hard")
	_clean([e, pc])


func test_curtain_special_alternates_with_the_dive() -> void:
	var pc := _player(FAR + Vector3(0, 0, -9))
	var e := _enemy("Aurorawing", FAR, pc)
	e._start_special()
	check(_lines().size() == 1, "the first special is the dive (one line)")
	var n1 := _lines().size()
	e._start_special()
	check(_lines().size() >= n1 + 2, "the second draws curtains")
	_clean([e, pc])


# --- Zenith Marshal ---------------------------------------------------------------------------------

func _banner_for(e: Enemy, at: Vector3, aspect: String) -> WarBanner:
	var b := WarBanner.new()
	_root().add_child(b)
	b.global_position = at
	b.set_meta(&"aspect", aspect)
	b.set_meta(&"aspect_radius", 5.0)
	e.squad = Squad.new(e)
	e.squad.banner = weakref(b)
	return b


func test_banner_aspects_cycle_and_tint() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6))
	var e := _enemy("Zenith Marshal", FAR, pc)
	var seen: Array = []
	for i in 4:
		var b := WarBanner.new()
		_root().add_child(b)
		e._give_aspect(b)
		seen.append(b.get_meta(&"aspect"))
	eq(seen, ["sun", "moon", "star", "sun"], "Sun, Moon, Star, then round again")
	check(not EnemyProfiles.of("Zenith Marshal").get("burrow_every", 0) > 0, "no burrow order")
	eq(EnemyProfiles.of("Zenith Marshal").field_style, "", "no spore field: the banner is its special")
	_clean([e, pc])


func test_sun_aspect_burns() -> void:
	var pc := _player(FAR + Vector3(0, 0, -2))
	var e := _enemy("Zenith Marshal", FAR, pc)
	_banner_for(e, FAR, "sun")
	eq(e.aspect(), "sun")
	e._aspect_hit(pc, 20.0)
	check(pc.statuses.has(Enums.Status.BURN), "a Sun blow burns")
	_clean([e, pc])


func test_moon_aspect_pulls_toward_the_striker() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6))
	var e := _enemy("Zenith Marshal", FAR, pc)
	_banner_for(e, FAR, "moon")
	e._aspect_hit(pc, 20.0)
	check(pc._shove.z > 0.5, "pulled toward the marshal (+z): %s" % pc._shove)
	var near := _player(FAR + Vector3(0, 0, -1.5))
	e._aspect_hit(near, 20.0)
	check(near._shove.length() < 1.0, "and never through it when already in reach: %s" % near._shove)
	_clean([e, pc, near])


func test_star_aspect_shocks_and_links() -> void:
	var pc := _player(FAR + Vector3(0, 0, -2))
	var a := _enemy("Zenith Marshal", FAR, pc)
	var b := _enemy("Zenith Marshal", FAR + Vector3(1, 0, 0), pc)
	_banner_for(a, FAR, "star")
	b.squad = a.squad
	a._aspect_hit(pc, 10.0)
	eq(pc.statuses.stacks(Enums.Status.SHOCK), 1, "one Shock from one Star blow")
	b._aspect_hit(pc, 10.0)
	# (the stacks may pass the Shock cap and jolt, which clears them: count the link itself)
	eq(b.aspect_links, 1)
	_clean([a, b, pc])


func test_no_aspect_when_the_banner_is_broken_or_far() -> void:
	var pc := _player(FAR + Vector3(0, 0, -2))
	var e := _enemy("Zenith Marshal", FAR, pc)
	var b := _banner_for(e, FAR, "sun")
	b.fall()
	eq(e.aspect(), "", "a broken banner gives nothing")
	var far := _enemy("Zenith Marshal", FAR + Vector3(20, 0, 0), pc)
	far.squad = e.squad
	var b2 := _banner_for(far, FAR, "sun")
	eq(far.aspect(), "", "outside the banner's reach gives nothing")
	far._aspect_hit(pc, 10.0)
	check(not pc.statuses.has(Enums.Status.BURN), "and no burn")
	_clean([e, far, pc, b, b2])


# --- Starmote ------------------------------------------------------------------------------------

func test_starmote_death_flares_neighbours_only() -> void:
	var pc := _player(FAR + Vector3(30, 0, 0))
	var a := _enemy("Starmote", FAR, pc)
	var b := _enemy("Starmote", FAR + Vector3(2.5, 0, 0), pc)
	var far := _enemy("Starmote", FAR + Vector3(12, 0, 0), pc)
	a.hp = 0.0
	a._on_died()
	check(b._flaring, "a neighbour within 4 m flares")
	check(not far._flaring, "one 12 m off does not")
	eq(b.flares, 1)
	_clean([a, b, far, pc])


func test_flare_blasts_those_inside_after_its_warning() -> void:
	var a := _enemy("Starmote", FAR, null)
	var b := _enemy("Starmote", FAR + Vector3(2.5, 0, 0), null)
	var near := _player(b.global_position + Vector3(0, 0, 1.0))
	var away := _player(b.global_position + Vector3(0, 0, 6.0))
	a.hp = 0.0
	a._on_died()
	var ring: Array = _root().get_children().filter(func(n): return n is AttackTelegraph)
	eq(ring.size(), 1, "one red ring")
	eq(near.hp, near.max_hp, "no damage before the ring fills")
	ring[0].landed.emit(b.global_position, float(EnemyProfiles.of("Starmote").flare_radius))
	check(near.hp < near.max_hp, "the blast hurts whoever stood in the ring")
	eq(away.hp, away.max_hp, "and not whoever stepped out")
	eq(b.flare_blasts, 1)
	_clean([a, b, near, away])


func test_a_mote_killed_in_its_fuse_never_blasts() -> void:
	var a := _enemy("Starmote", FAR, null)
	var b := _enemy("Starmote", FAR + Vector3(2.5, 0, 0), null)
	var pc := _player(b.global_position + Vector3(0, 0, 1.0))
	a.hp = 0.0
	a._on_died()
	var ring: Array = _root().get_children().filter(func(n): return n is AttackTelegraph)
	b.hp = 0.0
	b._on_died()
	ring[0].landed.emit(b.global_position, 1.9)
	eq(pc.hp, pc.max_hp, "killed during the fuse: no blast")
	eq(b.flare_blasts, 0)
	_clean([a, b, pc])


func test_starmote_drains_mp_without_conduction() -> void:
	var p: Dictionary = EnemyProfiles.of("Starmote")
	check(float(p.drain_mp) > 0.0, "it still drains MP")
	eq(float(p.conduct_time), 0.0, "but does not make you conductive")
	eq(EnemyProfiles.of("Starmote").pattern, "leech", "the Leechling's brain")


func test_husk_hatches_starmotes() -> void:
	var h := EggCluster.place_husk(_root(), FAR, 3, 1)
	eq(h.kind, "Starmote")
	eq(h.style, "husk")
	_clean([h])
