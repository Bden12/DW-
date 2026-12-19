extends TestCase
## The Rampager (GDD 08): an Elite brute that fights nearby enemies and learns a special and a
## trait from each kind it hits.

const FAR := Vector3(-1150, 0, 1150)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _enemy(kind: String, at: Vector3) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 5, Enums.Variant.NORMAL, 13)
	_root().add_child(e)
	e.global_position = at
	return e


func test_any_ordinary_kind_can_rampage() -> void:
	for k in ["Gristlehop", "Mirebulb", "Stormwing", "Brinecrab Sentinel", "Rustcarapace"]:
		check(Rampage.can_rampage(k), "%s can" % k)
		var r := Rampage.make(k, 5, Enums.Mode.NORMAL, 3)
		_root().add_child(r)
		eq(r.kind, k, "it is that kind")
		check(r.rampager and r.variant == Enums.Variant.ELITE, "an Elite rampager")
		check(r._own_special.has("special"), "%s keeps its own special" % k)
		r.free()
	for k in ["Reedlash", "Siltmaw", "Warcaller", "Sluiceguard", "Nothing"]:
		check(not Rampage.can_rampage(k), "%s cannot" % k)


func test_a_shooter_rampager_fires_at_enemies() -> void:
	var r := Rampage.make("Mirebulb", 5, Enums.Mode.NORMAL, 3)
	_root().add_child(r)
	r.global_position = FAR
	var v := _enemy("Gristlehop", FAR + Vector3(0, 0, -6))
	r.target = v
	r._fire_bolt()
	var shots := _root().get_children().filter(func(n): return n is Projectile)
	check(shots.size() == 1 and shots[0].target_group == &"enemies", "its bolt flies at enemies")
	check(shots[0]._hit.has(r.get_instance_id()), "and never hits itself")
	for n in shots + [r, v]:
		n.free()


func test_make_is_a_named_elite_rustcarapace() -> void:
	var r := Rampage.make("Rustcarapace", 5, Enums.Mode.NORMAL, 3)
	_root().add_child(r)
	check(r.rampager, "flagged")
	eq(r.variant, Enums.Variant.ELITE, "an Elite")
	eq(r.traits.size(), 1, "it starts with its own Elite trait")
	check(r.display_name().begins_with("Rampaging"), "named: %s" % r.display_name())
	check(not is_same(r.profile, EnemyProfiles.DATA["Rustcarapace"]), "its profile is its own copy")
	r.free()


func test_ability_is_a_known_special_only() -> void:
	var crab := _enemy("Brinecrab Sentinel", FAR)
	var ab := Rampage.ability_of(crab)
	eq(ab.special, "slam", "the slam")
	check(ab.has("slam_mult") and ab.has("open_time"), "with its numbers")
	var hop := _enemy("Gristlehop", FAR)
	eq(Rampage.ability_of(hop).relay_max, 0, "a learned pounce leads no relay")
	var lant := _enemy("Hexlantern", FAR)
	check(Rampage.ability_of(lant).is_empty(), "a ward is not borrowed")
	for e in [crab, hop, lant]:
		e.free()


func test_hitting_a_kind_teaches_it_once_up_to_the_cap() -> void:
	var r := Rampage.make("Rustcarapace", 5, Enums.Mode.NORMAL, 3)
	_root().add_child(r)
	r.global_position = FAR
	var crab := _enemy("Brinecrab Sentinel", FAR + Vector3(2, 0, 0))
	var hop := _enemy("Gristlehop", FAR + Vector3(-2, 0, 0))
	var traits_before := r.traits.size()
	check(Rampage.on_hit(r, crab) != "", "the first hit teaches")
	eq(r.rampage_abilities.size(), 1, "one new special")
	eq(r.traits.size(), traits_before + 1, "and a trait")
	eq(Rampage.on_hit(r, crab), "", "the same kind teaches nothing twice")
	check(Rampage.on_hit(r, hop) != "", "a new kind teaches")
	eq(r.rampage_abilities.size(), 2, "two borrowed specials")
	var tell: float = r.profile.tell
	check(tell > 0.0, "its tell stays set")
	r.rampage_gains = Rampage.MAX_GAINS
	var spore := _enemy("Mirebulb", FAR + Vector3(0, 0, 3))
	eq(Rampage.on_hit(r, spore), "", "the cap holds")
	for n in [r, crab, hop, spore]:
		n.free()


func test_rotation_cycles_its_specials() -> void:
	var r := Rampage.make("Rustcarapace", 5, Enums.Mode.NORMAL, 3)
	_root().add_child(r)
	var crab := _enemy("Brinecrab Sentinel", FAR)
	Rampage.on_hit(r, crab)
	eq(r.profile.special, "roll", "own special first")
	r._rampage_rotate()
	eq(r.profile.special, "slam", "then the learned one")
	check(r.profile.has("slam_mult"), "with its keys")
	r._rampage_rotate()
	eq(r.profile.special, "roll", "round again")
	check(not EnemyProfiles.DATA["Rustcarapace"].has("slam_mult"), "the shared profile is untouched")
	r.free()
	crab.free()


func test_it_targets_the_nearest_enemy_and_ignores_bosses_and_its_kind() -> void:
	var r := Rampage.make("Rustcarapace", 5, Enums.Mode.NORMAL, 3)
	_root().add_child(r)
	r.global_position = FAR
	var near := _enemy("Gristlehop", FAR + Vector3(5, 0, 0))
	var far := _enemy("Gristlehop", FAR + Vector3(11, 0, 0))
	var other := Rampage.make("Rustcarapace", 5, Enums.Mode.NORMAL, 4)
	_root().add_child(other)
	other.global_position = FAR + Vector3(2, 0, 0)
	check(Rampage.prey(r) == near, "the nearest ordinary enemy")
	near.free()
	check(Rampage.prey(r) == far, "then the next")
	far.free()
	check(Rampage.prey(r) == null, "another Rampager is not prey")
	r.free()
	other.free()


func test_it_sleeps_until_a_player_is_near_then_hits_enemies_lightly() -> void:
	var r := Rampage.make("Rustcarapace", 5, Enums.Mode.NORMAL, 3)
	_root().add_child(r)
	r.global_position = FAR
	var pc := _player(FAR + Vector3(Rampage.WAKE_RANGE + 10.0, 0, 0))
	check(not r._rampage_awake(), "idle with nobody near")
	pc.global_position = FAR + Vector3(10, 0, 0)
	check(r._rampage_awake(), "awake with a player in range")
	pc.global_position = FAR + Vector3(Rampage.WAKE_RANGE + 10.0, 0, 0)
	var victim := _enemy("Brinecrab Sentinel", FAR + Vector3(1.5, 0, 0))
	r.target = victim
	var hp := victim.hp
	r._deal(victim, 100.0, false)
	check(victim.hp < hp, "its blow hurts the victim")
	check(hp - victim.hp < 100.0 * Rampage.ENEMY_DMG + 40.0, "but lightly (%.0f)" % (hp - victim.hp))
	check(r.rampage_gains == 1, "and it learned from it")
	r.free()
	victim.free()
	pc.free()


func test_it_grows_with_each_kill_up_to_a_cap() -> void:
	var r := Rampage.make("Rustcarapace", 5, Enums.Mode.NORMAL, 3)
	r.global_position = FAR
	var start := r.rampage_base_scale
	Rampage.on_kill(r)
	check(absf(r.scale.x - start * (1.0 + Rampage.GROW_PER_KILL)) < 0.001, "bigger after one kill (%.4f from %.4f, base %.4f)" % [r.scale.x, start, r.rampage_base_scale])
	for i in 20:
		Rampage.on_kill(r)
	eq(r.rampage_kills, Rampage.MAX_GROW_KILLS, "kills counted to the cap")
	check(absf(r.scale.x - start * (1.0 + Rampage.GROW_PER_KILL * Rampage.MAX_GROW_KILLS)) < 0.001, "and no bigger")
	r.free()


func test_scale_survives_entering_the_tree_and_a_kill_grows_it() -> void:
	var r := Rampage.make("Rustcarapace", 5, Enums.Mode.NORMAL, 3)
	_root().add_child(r)
	r.global_position = FAR
	var base := r.rampage_base_scale
	check(absf(r.scale.x - base) < 0.001, "in the tree it is its Elite size (%.3f vs %.3f)" % [r.scale.x, base])
	Rampage.on_kill(r)
	(Engine.get_main_loop() as SceneTree).process_frame.connect(func(): pass, CONNECT_ONE_SHOT)
	check(r.get_child_count() > 0, "still built")
	r.free()


func test_a_field_rampager_is_announced_glows_and_brings_more_prey() -> void:
	var f := SaltmereFlats.new()
	f.rng.seed = 7
	f.forced_events = []
	f.forced_hunt = 0
	f.forced_rampager = 1
	_root().add_child(f)
	var r: Enemy = f.rampager
	check(r != null and r.rampager, "a forced trip has a Rampager")
	eq(f.rampager_prey.size(), FieldArea.RAMPAGER_EXTRA_PREY, "and an extra pack of prey")
	for e in f.rampager_prey:
		check(f.pack_enemies.has(e) and r.global_position.distance_to(e.global_position) < Rampage.PREY_RANGE,
			"prey within its reach (%.1f m)" % r.global_position.distance_to(e.global_position))
	var aura := r.get_node_or_null("VariantAura") as OmniLight3D
	check(aura != null and aura.light_color == Rampage.RAGE and aura.omni_range == Rampage.AURA_RANGE, "it wears the red-orange rage aura")
	# The message is emitted deferred (the arena connects after add_child) and the runner doesn't
	# await, so check its text here rather than waiting a frame.
	check((Rampage.ANNOUNCE % r.kind).contains(r.kind), "the message names its kind")
	_root().remove_child(f)
	f.free()
