extends TestCase
## Step 732 (docs/PLAN-armor-links.md row AL4): the signatures of Tide Mail, Cinder Coat, Storm Harness and Gloam Shroud, and the perks that no longer roll.

const FAR := Vector3(900, 0, 900)
const S := Enums.Status


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _piece(family: String, rolls: Array = [], perk := &"") -> GearItem:
	var g := GearItem.of_armor(SliceContent.armor(family))
	g.perk = perk
	for r in rolls:
		g.affixes.append({"kind": "pct", "key": r[0], "value": r[1]})
	return g


## A Cindrel with `weapon` whose family status never lands by itself, in this armor. Blows land at once.
func _player(core: GearItem, weapon := "Longblade", board: GearItem = null) -> PlayerController:
	for c in _root().get_children():
		if c is Projectile:
			c.free()
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	pc.weapon_item = GearItem.of_weapon(SliceContent.weapon(weapon))
	pc.weapon = pc.weapon_item.weapon
	pc.weapon.status_chance = 0.0
	for g in [core, board]:
		if g != null:
			pc.progress.inventory.add_gear(g)
			pc.progress.equipment.equip(g, pc.progress)
	pc.recompute_stats(true)
	own(pc)
	_root().add_child(pc)
	pc.model = null
	pc.global_position = FAR
	return pc


func _enemy(pc: PlayerController, aside := 0.0) -> Enemy:
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 11)
	e.max_hp = 100000.0
	e.hp = 100000.0
	own(e)
	_root().add_child(e)
	e.global_position = FAR + pc.forward() * (1.0 + e.hit_radius()) + Vector3(aside, 0, 0)
	return e


## How often the signature went off while `act` ran.
func _signed(pc: PlayerController, act: Callable) -> int:
	var was := pc.build.count(BuildEvents.SIGNATURE)
	act.call()
	return pc.build.count(BuildEvents.SIGNATURE) - was


## A blow that lands on all of these, unblocked.
func _blow(pc: PlayerController, foes: Array, heavy := false, pull := {}, damage := 100) -> void:
	pc.links.begin()
	for e in foes:
		pc.links.struck(e, {"damage": damage, "blocked": false})
	pc.links.over(heavy, false, pull)


## What the links still deal to `e` by themselves, its statuses aside.
func _lingering(pc: PlayerController, e: Enemy) -> float:
	var was := e.hp
	for i in 12:
		pc.links.tick(1.0)
	return was - e.hp


# --- One blow is one blow ----------------------------------------------------------------

func test_a_pack_or_a_pellet_gun_counts_one_blow() -> void:
	var pc := _player(_piece("Storm Harness"))
	var pack := [_enemy(pc), _enemy(pc, 0.6), _enemy(pc, -0.6)]
	eq(_signed(pc, func():
		for i in 4:
			_blow(pc, pack)), 0, "four swings into three enemies are four blows")
	eq(_signed(pc, func(): _blow(pc, pack)), 1, "the fifth goes off, once")
	var pull := {"seen": {}, "charged": false}
	eq(_signed(pc, func():
		for i in 8:
			_blow(pc, [pack[0]], false, pull)), 0, "eight pellets are one blow")
	eq(pc.links.blows, 1)


func test_a_real_scattergun_shot_is_one_blow() -> void:
	var pc := _player(_piece("Gloam Shroud"), "Scattergun")
	var e := _enemy(pc)
	check(pc.weapon.pellets > 1, "it fires pellets")
	pc.shoot()
	var rounds := 0
	for c in _root().get_children():
		if c is Projectile and c.on_hit.is_valid():
			c.on_hit.call(e)
			rounds += 1
	check(rounds > 1, "%d rounds landed" % rounds)
	eq(pc.links.blows, 1, "one pull, one blow")


func test_blocked_and_echoed_hits_do_not_count() -> void:
	var pc := _player(_piece("Storm Harness"))
	var e := _enemy(pc)
	pc.links.begin()
	pc.links.struck(e, {"damage": 5, "blocked": true})
	pc.links.over(false, false)
	pc.links.struck(e, {"damage": 50, "blocked": false})   # an echo: no blow is open
	pc.links.over(false, false)
	eq(pc.links.blows, 0)


func test_a_spell_counts_once_however_many_it_strikes() -> void:
	var pc := _player(_piece("Storm Harness"))
	var e := _enemy(pc)
	for i in 3:
		pc.links.spell_hit(e, 50.0, 7)
	eq(pc.links.blows, 1)
	pc.links.spell_hit(e, 50.0, 8)
	eq(pc.links.blows, 2)


# --- The cores ------------------------------------------------------------------------------

func test_tide_parry_drags_chills_and_catches() -> void:
	var pc := _player(_piece("Tide Mail"))
	var e := _enemy(pc)
	e.global_position = FAR + pc.forward() * 4.5
	var far := _enemy(pc)
	far.global_position = FAR + pc.forward() * 9.0
	var was := e.global_position.distance_to(FAR)
	eq(_signed(pc, func(): pc.links.parried()), 1)
	check(e.global_position.distance_to(FAR) < was - 1.0, "dragged in")
	check(e.statuses.has(S.CHILL) and LinkPlay.is_caught(e), "Chilled and caught")
	check(not LinkPlay.is_caught(far), "not one out of reach")
	var v: float = Tuning.ARMOR_LINK["Tide Mail"].v
	for m in [BuildEvents.MOD_HIT_DMG, BuildEvents.MOD_SPELL_DMG]:
		near(pc.build.mod(m, {"enemy": e}), v, 0.0001, "harder on what it caught")
		near(pc.build.mod(m, {"enemy": far}), 0.0)
	pc.links.guarded()
	eq(pc.build.count(BuildEvents.SIGNATURE), 1, "a plain guard is no parry")
	Reactions.clock_override = Reactions.now() + Tuning.ARMOR_LINK["Tide Mail"].secs + 0.1
	check(not LinkPlay.is_caught(e), "it lets go")
	Reactions.clock_override = -1.0


func test_tide_catches_a_boss_without_moving_it() -> void:
	var pc := _player(_piece("Tide Mail"))
	var e := _enemy(pc)
	e.boss_rank = "boss"
	e.global_position = FAR + pc.forward() * 4.0
	var at := e.global_position
	pc.links.parried()
	near(e.global_position.distance_to(at), 0.0, 0.001)
	check(LinkPlay.is_caught(e), "caught all the same")


func test_cinder_sears_on_finishers_and_charged_blows_only() -> void:
	var pc := _player(_piece("Cinder Coat"))
	var e := _enemy(pc)
	eq(_signed(pc, func(): _blow(pc, [e])), 0)
	check(not e.statuses.has(S.BURN), "a plain blow leaves none")
	var two := _enemy(pc, 0.6)
	eq(_signed(pc, func(): _blow(pc, [e, two], true, {}, 1000)), 1, "once a blow, not once an enemy")
	for x in [e, two]:
		near(x.statuses.top_dps(S.BURN), 1000.0 * float(Tuning.STATUSES[S.BURN].share) * Tuning.LINK_STATUS, 0.01, "a part of a full Burn")
	near(_lingering(pc, e), 1000.0 * float(Tuning.ARMOR_LINK["Cinder Coat"].v), 2.0)
	var gun := _player(_piece("Cinder Coat"), "Handcannon")
	var g := _enemy(gun)
	_blow(gun, [g], true, {"seen": {}, "charged": true})
	check(g.statuses.has(S.BURN), "a charged shot too")


func test_a_weak_burn_sets_off_a_whole_reaction() -> void:
	var dealt := []
	for share in [1.0, 0.25]:
		var pc := _player(_piece("Bark Plate"))
		var e := _enemy(pc)
		e.apply_status(S.SHOCK, 0.0)
		var was := e.hp
		eq(pc.inflict(e, S.BURN, 1000.0, false, true, -1.0, share), "reaction")
		dealt.append(was - e.hp)
	near(dealt[0], dealt[1], 1.0, "Overload is as strong from a weak Burn")


func test_storm_bolt_strikes_leaps_and_shocks() -> void:
	var pc := _player(_piece("Storm Harness"))
	var e := _enemy(pc)
	var other := _enemy(pc, 2.0)
	for i in 4:
		_blow(pc, [e], false, {}, 1000)
	var was := [e.hp, other.hp]
	_blow(pc, [e], false, {}, 6000)
	var row: Dictionary = Tuning.ARMOR_LINK["Storm Harness"]
	near(was[0] - e.hp, 10000.0 * float(row.v), 2.0, "sized by all five blows, not by the last")
	near(was[1] - other.hp, 10000.0 * float(row.v) * float(row.leap), 2.0, "and half of it on one more")
	check(e.statuses.has(S.SHOCK) and other.statuses.has(S.SHOCK), "both Shocked")
	near(pc.links.dealt, 0.0, 0.001, "the count starts over")


func test_gloam_leaves_venom_every_fifth_blow() -> void:
	var pc := _player(_piece("Gloam Shroud"))
	var e := _enemy(pc)
	for i in int(Tuning.ARMOR_LINK["Gloam Shroud"].every):
		check(not e.statuses.has(S.POISON), "not yet: %d" % i)
		_blow(pc, [e], false, {}, 1000)
	check(e.statuses.has(S.POISON), "now")
	e.statuses.active.erase(S.POISON)   # a reaction used it up
	near(_lingering(pc, e), 5000.0 * float(Tuning.ARMOR_LINK["Gloam Shroud"].v), 6.0, "the venom is still all there")


func test_key_rolls_make_each_signature_stronger() -> void:
	for row in [["Tide Mail", Enums.Stat.SPI, 0.02], ["Cinder Coat", Enums.Stat.STR, 0.02], ["Storm Harness", Enums.Stat.SPD, 0.02], ["Gloam Shroud", Enums.Stat.HP, 0.03]]:
		var plain := _piece(row[0])
		var fed := _piece(row[0], [[row[1], row[2]]])
		check(ArmorLinks.value(fed, "v") > ArmorLinks.value(plain, "v") * 1.3, row[0])
		check(ArmorLinks.text(fed) != ArmorLinks.text(plain), "%s: the card shows it" % row[0])


func test_reworked_perks_add_to_the_signature() -> void:
	var pc := _player(_piece("Cinder Coat", [], &"kindle"))
	var e := _enemy(pc)
	_blow(pc, [e], true, {}, 1000)
	near(_lingering(pc, e), 1000.0 * Tuning.ARMOR_LINK["Cinder Coat"].v * (1.0 + Tuning.PERK[&"kindle"].v), 2.0)
	var pu := _player(_piece("Tide Mail", [], &"undertow"))
	var far := _enemy(pu)
	far.global_position = FAR + pu.forward() * 7.0
	pu.links.parried()
	check(LinkPlay.is_caught(far), "it reaches further")


func test_the_one_you_parried_is_caught_from_any_distance() -> void:
	var pc := _player(_piece("Tide Mail"), "Handcannon")
	var far := _enemy(pc)
	far.global_position = FAR + pc.forward() * 11.0
	pc.links.parried(far)
	check(LinkPlay.is_caught(far), "a gun fights from further off than the tide reaches")


# --- No longer rolls, still works -------------------------------------------------------------

func test_a_retired_perk_stays_on_an_owned_piece() -> void:
	for fam in ArmorPerks.RETIRED:
		for id in ArmorPerks.RETIRED[fam]:
			check(not ArmorPerks.pool(fam).has(id), "%s no longer rolls %s" % [fam, id])
			var g := _piece(fam, [], id)
			eq(SaveService._gear_from(SaveService._gear_to(g)).perk, id, "%s keeps %s over a save" % [fam, id])
			check(ArmorPerks.INFO.has(id) and Tuning.PERK.has(id), "it still has its words and numbers")
	check(not ArmorPerks.valid("Tide Mail", &"deep_roots"), "only on the family that had it")


func test_every_perk_that_ever_rolled_still_loads() -> void:
	# The pools as they were at step 724. A perk that leaves one without going to RETIRED fails here.
	var was := {"Bark Plate": [&"rooted", &"bulwark_stance", &"thornbark", &"last_stand", &"deep_roots", &"groundbreaker", &"insulated"],
		"Tide Mail": [&"ebb", &"undertow", &"tidewall", &"still_water", &"riptide", &"cleansing_flow", &"insulated"],
		"Cinder Coat": [&"kindle", &"stoke", &"flashpoint", &"ember_trail", &"overheat", &"firebrand", &"insulated"],
		"Scout Board": [&"slipstream", &"afterimage", &"tailwind", &"hit_and_run", &"momentum", &"skirmisher"],
		"Sage Board": [&"arcane_echo", &"leyline", &"quickcast", &"mana_shield", &"spellweave", &"wellspring"],
		"Bulwark Board": [&"second_wind", &"bloodwell", &"lifebloom", &"overflow", &"heartguard", &"endurance"],
		"Storm Harness": [&"live_wire", &"overcharge", &"static_skin", &"insulated"], "Gloam Shroud": [&"festering", &"contagion", &"harvest", &"insulated"],
		"Bloodrust Cage": [&"red_line", &"blood_price", &"cornered", &"insulated"], "Catalyst Board": [&"volatile", &"chain_lab", &"residue"],
		"Siege Board": [&"braced", &"breaker", &"aftershock"], "Longsight Board": [&"steady_hand", &"point_blank", &"spotter"]}
	for fam in was:
		for id in was[fam]:
			check(ArmorPerks.valid(fam, id), "%s: %s" % [fam, id])
