extends TestCase
## Step 67: commanders come more often and never alone. Every Warcaller brings one underling, a
## Warden (the commander takes no damage while it lives) or a Mender (heals the enemies near it
## every few seconds, loses a pulse when hit). Cost, budget, the shield, the pulse, the squad's
## breaking.

const FAR := Vector3(-900, 0, 900)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _enemy(kind: String, at: Vector3, target: Combatant, mode: Enums.Mode = Enums.Mode.NORMAL) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 5, Enums.Variant.NORMAL, 9, mode)
	_root().add_child(e)
	e.global_position = at
	e.target = target
	return e


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.free()
	for n in _root().get_children():
		if n is Tether or n is AttackTelegraph or (n is MeshInstance3D and n.mesh is TorusMesh):
			n.free()
	EnemyProfiles.clear_bonus()


func _hit(e: Enemy, dmg: int, extra: Dictionary = {}) -> void:
	var r := {"damage": dmg, "crit": false, "blocked": false}
	r.merge(extra)
	e.receive(r)


func _kinds(wave: Array) -> Array:
	return wave.map(func(en): return en.kind)


# --- Frequency and the roll --------------------------------------------------------------------

func test_frequency_and_recipes() -> void:
	near(Tuning.COMMANDER_CHANCE, 0.40, 0.0001, "commanders lead 40% of groups")
	for id in ["elite", "colour_pack", "skirmish", "crossfire", "guard", "rockslide", "pass"]:
		eq(Encounter.RECIPES[id].commander, "roll", "%s rolls a commander" % id)
	for id in ["swarm", "burrow_ambush", "treasure_trap"]:
		eq(Encounter.RECIPES[id].commander, "never", "%s never has one" % id)
	var rng := RandomNumberGenerator.new()
	rng.seed = 67
	var led := 0
	for i in 400:
		var w := Encounter.waves("elite", rng, Enums.Mode.NORMAL)
		if _kinds(w[0]).has("Warcaller"):
			led += 1
	check(led > 120 and led < 200, "about 40%% of elite packs have a commander (%d of 400)" % led)
	for id in ["swarm", "burrow_ambush", "treasure_trap"]:
		for i in 60:
			for w in Encounter.waves(id, rng, Enums.Mode.NORMAL):
				check(not _kinds(w).has("Warcaller"), "%s: no commander" % id)


func test_every_commander_has_exactly_one_underling() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6767
	var kinds := {"Warden": 0, "Mender": 0}
	var commanders := 0
	for id in Encounter.RECIPES:
		for mode in [Enums.Mode.NORMAL, Enums.Mode.HARD]:
			for i in 80:
				for wi in Encounter.waves(id, rng, mode).size():
					var wave: Array = Encounter.waves(id, rng, mode)[wi]
					var ks := _kinds(wave)
					var cmd := ks.filter(func(k): return EnemyProfiles.is_commander(k)).size()   # step 128: a Bogmarshal too
					check(cmd <= 1, "%s: at most one commander per group" % id)
					var under := ks.filter(func(k): return Encounter.role(k) == "underling")
					if cmd == 1:
						commanders += 1
						eq(under.size(), 1, "%s: a commander comes with one underling" % id)
						kinds[under[0]] = int(kinds.get(under[0], 0)) + 1
						var at := ks.find(ks.filter(func(k): return EnemyProfiles.is_commander(k))[0])
						eq(wave[at + 1].kind, under[0], "it stands right behind its commander")
					else:
						eq(under.size(), 0, "%s: no underling without a commander" % id)
	check(commanders > 100, "enough commanders rolled to judge the odds (%d)" % commanders)
	var pair := int(kinds.Warden) + int(kinds.Mender)   # step 395: an Overseer brings drones instead
	var share := float(kinds.Warden) / maxf(1.0, float(pair))
	check(share > 0.4 and share < 0.6, "50/50 Warden or Mender (%.2f Warden of %d)" % [share, pair])
	# Step 395: every recipe that says "always" really has its own commander, in its waves and its field pack.
	for id in Encounter.RECIPES:
		if Encounter.RECIPES[id].get("commander", "never") != "always":
			continue
		var lead := Encounter.commander_kind(id)
		eq(_kinds(Encounter.waves(id, rng, Enums.Mode.NORMAL)[0]).count(lead), 1, "%s brings one %s" % [id, lead])
		var led := Encounter.pack(id, rng, Enums.Mode.NORMAL)
		check(led.commander and led.commander_kind == lead and led.underling != "", "%s: its field pack is led by a %s" % [id, lead])
	# The warband always has one; its pack form reports it.
	var pk := Encounter.pack("warband", rng, Enums.Mode.NORMAL)
	check(pk.commander and pk.underling in ["Warden", "Mender"], "the warband's pack carries its underling")
	check(not pk.kinds.has("Warden") and not pk.kinds.has("Mender"), "and the ring itself has none")
	var spire: Array = Encounter.RECIPES.warband.waves[0].duplicate(true)
	Encounter.add_underling(spire, rng)
	Encounter.add_underling(spire, rng)
	eq(_kinds(spire).filter(func(k): return Encounter.role(k) == "underling").size(), 1, "added once, never doubled")


func test_knobs() -> void:
	near(float(Tuning.UNDERLING_ODDS.Warden) + float(Tuning.UNDERLING_ODDS.Mender), 1.0, 0.0001, "the odds sum to one")
	near(Tuning.WARDEN_STAGGER, 1.0, 0.0001)
	near(Tuning.MENDER_PULSE, 3.0, 0.0001)
	near(Tuning.MENDER_RADIUS, 6.0, 0.0001)
	near(Tuning.MENDER_HEAL, 0.04, 0.0001)
	near(Tuning.MENDER_BROKEN_MULT, 0.5, 0.0001)


# --- Cost and budget ---------------------------------------------------------------------------

func test_cost_and_budget() -> void:
	eq(Encounter.role("Warden"), "underling", "Warden's role")
	eq(Encounter.role("Mender"), "underling", "Mender's role")
	near(Encounter.cost_of("Warden"), 1.5, 0.001, "a Warden costs 1.5")
	near(Encounter.cost_of("Mender"), 1.1, 0.001, "a Mender, which never strikes, 1.1 (step 396)")
	var base: Array = Encounter.RECIPES.warband.waves[0].duplicate(true)
	var with: Array = base.duplicate(true)
	Encounter.add_underling(with, RandomNumberGenerator.new())
	var brought: Array = _kinds(with).filter(func(k): return Encounter.role(k) == "underling")
	near(Encounter.wave_cost(with) - Encounter.wave_cost(base), Encounter.cost_of(brought[0]), 0.001, "the underling adds its cost to the wave")
	check(Encounter.wave_cost(with) <= Encounter.budget(Enums.Mode.NORMAL) + 0.01,
		"the warband still fits the Normal budget (%.1f)" % Encounter.wave_cost(with))
	# On Hard the extras are added while the wave fits its grown budget: the underling is counted.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for i in 30:
		var w: Array = Encounter.waves("warband", rng, Enums.Mode.HARD)[0]
		check(Encounter.wave_cost(w) <= Encounter.budget(Enums.Mode.HARD) + 0.01,
			"Hard warband within the Hard budget (%.1f)" % Encounter.wave_cost(w))


func test_the_two_kinds_exist() -> void:
	for k in ["Warden", "Mender"]:
		check(SliceContent.ENEMIES.has(k), "%s has data" % k)
		var p := EnemyProfiles.of(k)
		check(p.get("no_squad", false) and p.get("underling", false), "%s takes no orders and binds itself" % k)
		check(ModelLibrary.has_recipe(ModelLibrary.id_for(k)), "%s has a model" % k)
		check(EnemyMoves.BASIC.has(k), "%s has its own move" % k)
	check(EnemyMoves.KEYS.has("wd_bolt") and EnemyMoves.KEYS.has("mn_pulse"), "their moves are keyed")
	check(EnemyMoves.CONTACT.has("wd_bolt") and EnemyMoves.CONTACT.has("mn_pulse"), "and land on a contact frame")
	var w := SliceContent.enemy_data("Warden")
	var m := SliceContent.enemy_data("Mender")
	var hx := SliceContent.enemy_data("Hexlantern")
	check(w.stats[0] < hx.stats[0] and m.stats[0] < hx.stats[0], "low HP")
	check(w.stats[2] < hx.stats[2] + 1 and m.stats[2] < hx.stats[2], "low damage")
	check(float(EnemyProfiles.of("Warden").bolt_speed) < 16.0, "the Warden's bolt is slow")


# --- The Warden's shield ------------------------------------------------------------------------

func test_commander_takes_no_damage_while_the_warden_lives() -> void:
	var pc := _player(FAR + Vector3(0, 0, 30))
	var c := _enemy("Warcaller", FAR, pc)
	var w := _enemy("Warden", FAR + Vector3(2, 0, 0), pc)
	check(not c.shielded(), "no shield before they are bound")
	Enemy.bind_underling(c, w)
	check(c.shielded() and w.leader_enemy() == c, "bound: the commander is shielded")
	check(c.ward_link != null and c.ward_link == w.ward_link, "a gold link joins them")
	var hp0 := c.hp
	_hit(c, 50)
	_hit(c, 50, {"dot": true})
	_hit(c, 50, {"hazard": true})
	_hit(c, 50, {"shared": true})
	eq(c.hp, hp0, "no hit, tick, hazard or shared damage gets through")
	c.hp = hp0 - 30.0
	var healer := _enemy("Mender", FAR + Vector3(0, 0, 3), pc)
	healer.mender_pulse()
	check(c.hp > hp0 - 30.0, "a Mender still heals a shielded commander")
	healer.free()
	c.hp = hp0
	# The link never breaks on range or time.
	c.global_position = FAR + Vector3(60, 0, 0)
	check(c.ward_link.tick(30.0), "the link holds at 60 m and after 30 s")
	check(c.shielded(), "and so does the shield")
	# A Hexlantern's tether into a shielded commander passes nothing and costs the partner nothing extra.
	var hx := _enemy("Hexlantern", FAR + Vector3(0, 0, 8), pc)
	var g := _enemy("Gristlehop", FAR + Vector3(0, 0, 10), pc)
	c.global_position = FAR + Vector3(2, 0, 9)
	var t := Tether.link(_root(), g, c, 0.5, 10.0)
	var hg := g.hp
	_hit(g, 40)
	near(hg - g.hp, 40.0, 1.01, "the tether shares nothing into a shielded commander")
	t.snap()
	# Killing the Warden lifts it: a burst, a stagger, then it takes damage.
	_hit(w, 99999)
	check(w.is_dead(), "the Warden dies")
	check(not c.shielded(), "the shield lifts")
	check(c._state == Enemy.State.DAZED, "the commander staggers")
	near(c._timer, Tuning.WARDEN_STAGGER, 0.05, "for about a second")
	_hit(c, 50)
	check(c.hp < hp0, "and now it takes damage")
	_free([c, w, hx, g, pc])


func test_shield_survives_only_while_the_warden_is_alive_by_any_means() -> void:
	var pc := _player(FAR + Vector3(0, 0, 30))
	var c := _enemy("Warcaller", FAR, pc)
	var w := _enemy("Warden", FAR + Vector3(2, 0, 0), pc)
	Enemy.bind_underling(c, w)
	check(c.shielded(), "shielded")
	w.free()   # unloaded, never killed: the commander must not stay immortal
	check(not c.shielded(), "a freed Warden lifts it too")
	_free([c, pc])


func test_underlings_bind_themselves_and_take_no_orders() -> void:
	var pc := _player(FAR + Vector3(0, 0, 30))
	var c := _enemy("Warcaller", FAR, pc)
	var w := _enemy("Warden", FAR + Vector3(3, 0, 0), pc)
	var m := _enemy("Mender", FAR + Vector3(-3, 0, 0), pc)
	w._bind_tick(1.0)
	check(c.shielded() and w.leader_enemy() == c, "a Warden placed beside a commander binds on its first tick")
	m._bind_tick(1.0)
	check(m.leader == null, "a commander has one underling only")
	c.squad.muster(_root().get_tree(), 5.0)
	check(not c.squad.has(w) and not c.squad.has(m), "underlings are never mustered: they take no orders")
	_free([c, w, m, pc])


func test_warden_keeps_behind_its_commander_and_takes_no_melee_slot() -> void:
	var pc := _player(FAR)
	var c := _enemy("Warcaller", FAR + Vector3(0, 0, -8), pc)
	var w := _enemy("Warden", FAR + Vector3(0, 0, -9), pc)
	Enemy.bind_underling(c, w)
	var spots := w._ally_positions()
	eq(spots.size(), 1, "it hides behind its commander alone")
	near((spots[0] as Vector3).distance_to(c.global_position), 0.0, 0.01)
	check(EnemyProfiles.of("Warden").pattern == "support", "support-style")
	check(not EnemyProfiles.of("Warden").has("reach"), "no melee blow, so no melee slot")
	_free([c, w, pc])


# --- The Mender ----------------------------------------------------------------------------------

func test_mender_pulse_heals_enemies_in_range() -> void:
	var pc := _player(FAR + Vector3(0, 0, 30))
	var m := _enemy("Mender", FAR, pc)
	var near_one := _enemy("Rustcarapace", FAR + Vector3(4, 0, 0), pc)
	var far_one := _enemy("Rustcarapace", FAR + Vector3(8, 0, 0), pc)
	var c := _enemy("Warcaller", FAR + Vector3(0, 0, 5), pc)
	for e in [near_one, far_one, c]:
		e.hp = e.max_hp * 0.5
	var n0 := near_one.hp
	var c0 := c.hp
	var healed := m.mender_pulse()
	eq(healed, 2, "the one in range and the commander")
	near(near_one.hp - n0, near_one.max_hp * Tuning.MENDER_HEAL, 1.0, "4% of max HP")
	near(c.hp - c0, c.max_hp * Tuning.MENDER_HEAL, 1.0, "the commander is healed too")
	near(far_one.hp, far_one.max_hp * 0.5, 0.01, "7+ m away: nothing")
	var pop := _root().get_children().filter(func(n): return n is Label3D and n.text.begins_with("+"))
	check(pop.size() >= 1, "the heal shows as '+' numbers")
	# A ring is visible.
	check(_root().get_children().any(func(n): return n is MeshInstance3D and n.mesh is TorusMesh), "a gold ring goes out")
	# Full-health enemies are left alone; it cannot overheal.
	near_one.hp = near_one.max_hp
	eq(m.mender_pulse(), 1, "only the commander still needs it")
	_free([m, near_one, far_one, c, pc])


func test_mender_clock_and_interruption() -> void:
	var pc := _player(FAR + Vector3(0, 0, 30))
	var m := _enemy("Mender", FAR, pc)
	var a := _enemy("Rustcarapace", FAR + Vector3(3, 0, 0), pc)
	a.hp = a.max_hp * 0.4
	m._pulse_t = Tuning.MENDER_PULSE
	var h0 := a.hp
	m._mender_tick(Tuning.MENDER_PULSE - 0.1)
	eq(a.hp, h0, "no pulse before its time")
	m._mender_tick(0.2)
	check(a.hp > h0, "a pulse every %.0f s" % Tuning.MENDER_PULSE)
	# Hit: it loses the next pulse, then pulses again.
	var h1 := a.hp
	_hit(m, 1)
	check(m._skip_pulse, "a hit marks the next pulse lost")
	m._mender_tick(Tuning.MENDER_PULSE + 0.1)
	eq(a.hp, h1, "the pulse is skipped")
	check(not m._skip_pulse, "and only the one")
	m._mender_tick(Tuning.MENDER_PULSE + 0.1)
	check(a.hp > h1, "the next one lands")
	# Jolted likewise.
	var h2 := a.hp
	m._on_jolt(0.0)
	check(m._skip_pulse, "a jolt marks it too")
	m._state = Enemy.State.MOVE
	m._mender_tick(Tuning.MENDER_PULSE + 0.1)
	eq(a.hp, h2, "skipped")
	# A DoT tick does not count as a hit.
	_hit(m, 1, {"dot": true})
	check(not m._skip_pulse, "a burn tick does not interrupt")
	_free([m, a, pc])


func test_broken_squad_warden_flees_and_mender_halves() -> void:
	var pc := _player(FAR + Vector3(0, 0, 6))
	var c := _enemy("Warcaller", FAR + Vector3(0, 0, -6), pc)
	var m := _enemy("Mender", FAR + Vector3(2, 0, -6), pc)
	var w := _enemy("Warden", FAR + Vector3(30, 0, 0), pc)
	var a := _enemy("Rustcarapace", FAR + Vector3(3, 0, -6), pc)
	Enemy.bind_underling(c, m)
	a.hp = a.max_hp * 0.5
	var h0 := a.hp
	m.mender_pulse()
	var full := a.hp - h0
	a.hp = h0
	c.hp = 0.0
	c._on_died()   # the commander falls
	check(m.orphaned, "the Mender knows its commander fell")
	m.mender_pulse()
	near(a.hp - h0, full * Tuning.MENDER_BROKEN_MULT, 1.01, "it heals at half rate")
	check(not m.is_dead(), "and keeps at it until killed")
	# A Warden (bound elsewhere) flees when its commander dies.
	var c2 := _enemy("Warcaller", FAR + Vector3(0, 0, -20), pc)
	Enemy.bind_underling(c2, w)
	c2.hp = 0.0
	c2._on_died()
	check(w.orphaned, "the Warden is orphaned")
	var before := w.global_position.distance_to(pc.global_position)
	w._blink_cd = 99.0
	w._pattern_support(pc.global_position - w.global_position, before, 0.1)
	check(w.velocity.length() > 0.1 and w.velocity.dot(pc.global_position - w.global_position) < 0.0, "it runs from you")
	_free([c, m, w, a, c2, pc])
