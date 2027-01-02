extends TestCase
## Step 733 (docs/PLAN-armor-links.md row AL4): the links of the Scout, Sage, Catalyst and Longsight Boards.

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


func _board(family: String) -> Dictionary:
	return Tuning.ARMOR_LINK[family]


func test_every_family_has_its_half() -> void:
	eq(Tuning.ARMOR_LINK.size(), SliceContent.ARMOR_FAMILIES.size())
	for fam in SliceContent.ARMOR_FAMILIES:
		var g := _piece(fam)
		check(ArmorLinks.of(g) and ArmorLinks.text(g) != "" and not ArmorLinks.text(g).contains("%s"), fam)
		check(ArmorLinks.ROLLS.has(fam), "%s says what its rolls do" % fam)


# --- Scout -----------------------------------------------------------------------------

func test_scout_hastens_and_crits_while_hastened() -> void:
	var pc := _player(_piece("Cinder Coat"), "Longblade", _piece("Scout Board"))
	var e := _enemy(pc)
	near(pc.build.mod(BuildEvents.MOD_CRIT_CHANCE, {"enemy": e}), 0.0)
	_blow(pc, [e], true)
	check(pc.statuses.has(S.HASTENED), "the signature hastens")
	near(pc.statuses.active[S.HASTENED].timers[0], _board("Scout Board").secs, 0.05)
	near(pc.build.mod(BuildEvents.MOD_CRIT_CHANCE, {"enemy": e}), _board("Scout Board").v, 0.0001)
	near(pc.build.mod(BuildEvents.MOD_CRIT_DMG, {"enemy": e}), _board("Scout Board").crit_dmg, 0.0001)


# --- Sage --------------------------------------------------------------------------------

func test_a_spell_sets_off_any_core_every_few_seconds() -> void:
	for fam in ["Bark Plate", "Tide Mail", "Cinder Coat", "Storm Harness", "Gloam Shroud", "Bloodrust Cage"]:
		var pc := _player(_piece(fam), "Staff", _piece("Sage Board"))
		var e := _enemy(pc)
		eq(_signed(pc, func(): pc.links.spell_hit(e, 1000.0, 1)), 1, fam)
		check(pc._next_spell.has("Sage Board"), "%s: and the next spell waits" % fam)
		eq(_signed(pc, func(): pc.links.spell_hit(e, 1000.0, 2)), 0, "%s: not again at once" % fam)
		pc.links.tick(_board("Sage Board").cd)
		eq(_signed(pc, func(): pc.links.spell_hit(e, 1000.0, 3)), 1, "%s: after its wait" % fam)
		free_owned()


func test_a_spell_by_bloodrust_takes_no_blood() -> void:
	var pc := _player(_piece("Bloodrust Cage"), "Staff", _piece("Sage Board"))
	var e := _enemy(pc)
	var was := pc.hp
	pc.links.spell_hit(e, 1000.0, 1)
	near(pc.hp, was)
	check(e.statuses.has(S.BLEED), "it Bleeds")


func test_a_parrys_spell_bonus_is_not_cut_down() -> void:
	var pc := _player(_piece("Bark Plate"), "Staff", _piece("Sage Board"))
	pc.links.parried(_enemy(pc))
	var v: float = pc._next_spell["Sage Board"].v
	near(v, _board("Sage Board").v * 2.0, 0.0001)
	pc.links.tick(2.0)
	pc.links.guarded()
	near(pc._next_spell["Sage Board"].v, v, 0.0001)


# --- Catalyst ------------------------------------------------------------------------------

func test_catalyst_needs_a_signature_then_a_reaction() -> void:
	var pc := _player(_piece("Cinder Coat"), "Longblade", _piece("Catalyst Board"))
	var e := _enemy(pc)
	e.apply_status(S.SHOCK, 0.0)
	pc.inflict(e, S.BURN, 100.0)
	near(pc.links.take_boost(), 0.0, 0.0001, "a reaction alone does nothing")
	Reactions.clock_override = Reactions.now() + 20.0
	e.apply_status(S.SHOCK, 0.0)
	_blow(pc, [e], true)   # the signature's own Burn reacts with the Shock
	near(pc.links._boost, _board("Catalyst Board").v, 0.0001, "armed before the signature's own Burn lands")
	eq(pc.links.ready, 0)
	Reactions.clock_override = -1.0


func test_one_boost_is_one_blow() -> void:
	var pc := _player(_piece("Cinder Coat"), "Longblade", _piece("Catalyst Board"))
	var v: float = _board("Catalyst Board").v
	pc.links.ready = 2
	pc.links.reacted()
	near(pc.links.blow_bonus(false, false, {}), 0.0, 0.0001, "an echo is no blow")
	pc.links.begin()
	near(pc.links.blow_bonus(false, false, {}), v)
	near(pc.links.blow_bonus(false, false, {}), v, 0.0001, "all it strikes get it")
	pc.links.over(false, false)
	pc.links.begin()
	near(pc.links.blow_bonus(false, false, {}), 0.0, 0.0001, "the next one does not")
	pc.links.over(false, false)
	pc.links.reacted()
	var pull := {"seen": {}, "charged": false}
	for i in 3:
		pc.links.begin()
		near(pc.links.blow_bonus(false, false, pull), v, 0.0001, "every pellet of one pull")
		pc.links.over(false, false, pull)
	pc.links.ready = 1
	pc.links.reacted()
	Reactions.clock_override = Reactions.now() + _board("Catalyst Board").secs + 0.1
	near(pc.links.take_boost(), 0.0, 0.0001, "it doesn't wait for ever")
	Reactions.clock_override = -1.0


# --- Longsight -----------------------------------------------------------------------------

func test_longsight_marks_what_the_signature_touched_for_shots() -> void:
	var pc := _player(_piece("Tide Mail"), "Handcannon", _piece("Longsight Board"))
	var e := _enemy(pc)
	var far := _enemy(pc)
	far.global_position = FAR + pc.forward() * 30.0
	var early := {"seen": {}, "charged": false}
	near(pc.links.blow_bonus(false, false, early, e), 0.0)
	pc.links.parried(e)
	near(pc.links.blow_bonus(false, false, early, e), 0.0, 0.0001, "the shot that was already landing gets nothing")
	near(pc.links.blow_bonus(false, false, {"seen": {}}, e), _board("Longsight Board").v)
	near(pc.links.blow_bonus(false, false, {"seen": {}}, far), 0.0, 0.0001, "only what was marked")
	near(pc.links.blow_bonus(false, false, {}, e), 0.0, 0.0001, "a sword is no shot")
	Reactions.clock_override = Reactions.now() + _board("Longsight Board").secs + 0.1
	near(pc.links.blow_bonus(false, false, {"seen": {}}, e), 0.0, 0.0001, "a mark fades")
	Reactions.clock_override = -1.0


func test_every_core_marks_the_enemy_in_front_of_it() -> void:
	for fam in ["Bark Plate", "Tide Mail", "Cinder Coat", "Storm Harness", "Gloam Shroud", "Bloodrust Cage"]:
		var pc := _player(_piece(fam), "Handcannon", _piece("Longsight Board"))
		var e := _enemy(pc)
		match fam:
			"Bark Plate", "Tide Mail":
				pc.links.parried(e)
			"Cinder Coat":
				_blow(pc, [e], true)
			"Bloodrust Cage":
				_blow(pc, [e], true)
				pc.links.charged_landed()
			_:
				for i in 5:
					_blow(pc, [e])
		check(pc.links._shot_bonus(e, {"seen": {}}) > 0.0, fam)
		free_owned()


func test_the_cards_say_when_they_do_nothing() -> void:
	var sword := SliceContent.weapon("Longblade")
	check(not ArmorLinks.idle(_piece("Longsight Board"), _piece("Tide Mail"), sword).is_empty(), "no shots")
	check(ArmorLinks.idle(_piece("Longsight Board"), _piece("Tide Mail"), SliceContent.weapon("Rifle")).is_empty(), "a Rifle")
	check(not ArmorLinks.idle(_piece("Catalyst Board"), _piece("Bark Plate"), sword).is_empty(), "no status from Bark")
	check(not ArmorLinks.idle(_piece("Sage Board"), null, sword).is_empty(), "no core")
