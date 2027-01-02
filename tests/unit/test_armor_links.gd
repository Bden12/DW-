extends TestCase
## Step 724 (docs/PLAN-armor-links.md row AL3): Bark Plate and Bloodrust Cage, each with the Bulwark Board and the Siege Board.

const FAR := Vector3(900, 0, 900)
const S := Enums.Status


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _piece(family: String, rolls: Array = [], grade := Enums.Grade.ALPHA) -> GearItem:
	var g := GearItem.of_armor(SliceContent.armor(family, grade))
	for r in rolls:
		g.affixes.append({"kind": "pct", "key": r[0], "value": r[1]})
	return g


## A Cindrel with `weapon` that never crits by itself, in this armor. Blows land at once.
func _player(core: GearItem, board: GearItem, weapon := "Longblade") -> PlayerController:
	for c in _root().get_children():
		if c is Projectile:
			c.free()
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	pc.weapon_item = GearItem.of_weapon(SliceContent.weapon(weapon))
	pc.weapon = pc.weapon_item.weapon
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


func _enemy(pc: PlayerController) -> Enemy:
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 11)
	e.max_hp = 100000.0
	e.hp = 100000.0
	own(e)
	_root().add_child(e)
	e.global_position = FAR + pc.forward() * (1.0 + e.hit_radius())
	return e


func _guard(pc: PlayerController, e: Enemy, parry := false) -> void:
	pc.links.tick(Tuning.LINK_CD)
	pc.guarding = true
	pc._parry_t = 1.0 if parry else 0.0
	pc._window_caught = false
	pc.receive({"damage": 1, "crit": false, "blocked": false, "guardable": true}, e)
	pc.guarding = false
	pc._parry_t = 0.0


## The links' share on each blow that lands while `act` runs.
func _bonus(pc: PlayerController, act: Callable) -> Array:
	var got := []
	var hear := func(t, c):
		if t == BuildEvents.HIT:
			got.append(snappedf(pc.links.blow_bonus(pc._finishing or pc._charged_blow, pc._charged_blow, pc._shot if not pc._shot.is_empty() else pc.links.bolt), 0.001))
	pc.build.fired.connect(hear)
	act.call()
	pc.build.fired.disconnect(hear)
	return got


# --- Key stats ------------------------------------------------------------------------

func test_an_average_roll_is_worth_the_same_at_every_grade() -> void:
	for row in [["Bark Plate", Enums.Stat.DEF, 0.02], ["Bloodrust Cage", Enums.Stat.HP, 0.03], ["Siege Board", Enums.Stat.STR, 0.02]]:
		for grade in Enums.Grade.values():
			var g := _piece(row[0], [[row[1], row[2] * Tuning.AFFIX_PCT_GRADE_MULT[grade]]], grade)
			near(ArmorLinks.roll_bonus(g), Tuning.LINK_PER_ROLL, 0.001, "%s grade %d" % [row[0], grade])


func test_only_the_key_stat_counts_and_double_is_the_most() -> void:
	near(ArmorLinks.strength(_piece("Bark Plate", [[Enums.Stat.HP, 0.05], [Enums.Stat.STR, 0.05]])), 1.0)
	near(ArmorLinks.strength(_piece("Bark Plate", [[Enums.Stat.DEF, 0.2], [Enums.Stat.DEF, 0.2]])), 2.0)
	var g := _piece("Bark Plate")
	g.set_chip_slots(2)
	g.socket(ChipDef.make(ChipDef.Family.WARD, 3), 0)
	near(ArmorLinks.strength(g), 1.0, 0.0001, "a Ward chip is no roll")


# --- Bark -----------------------------------------------------------------------------

func test_bark_guard_and_parry_raise_a_ward_to_its_cap() -> void:
	var pc := _player(_piece("Bark Plate"), null)
	var e := _enemy(pc)
	_guard(pc, e)
	near(pc.barrier, pc.max_hp * 0.03, 0.01, "a guarded blow")
	pc.barrier = 0.0
	_guard(pc, e, true)
	near(pc.barrier, pc.max_hp * 0.06, 0.01, "a parry, twice that")
	for i in 4:
		_guard(pc, e, true)
	near(pc.barrier, pc.max_hp * 0.09, 0.01, "and no more than the cap")
	pc.barrier = pc.max_hp * 0.3
	_guard(pc, e, true)
	near(pc.barrier, pc.max_hp * 0.3, 0.01, "a bigger ward is never cut down")


func test_guarded_blows_count_once_a_second() -> void:
	var pc := _player(_piece("Bark Plate"), null)
	var e := _enemy(pc)
	_guard(pc, e)
	var had := pc.barrier
	pc.guarding = true
	pc.receive({"damage": 1, "crit": false, "blocked": false, "guardable": true}, e)
	pc.guarding = false
	check(pc.barrier < had, "a second one at once only eats into it")


func test_def_rolls_raise_ward_and_cap() -> void:
	var pc := _player(_piece("Bark Plate", [[Enums.Stat.DEF, 0.02]]), null)
	_guard(pc, _enemy(pc), true)
	near(pc.barrier, pc.max_hp * 0.06 * 1.45, 0.01)
	near(pc.links.ward_cap(), 0.09 * 1.45, 0.0001)


func test_no_ward_when_your_tree_forbids_it() -> void:
	var pc := _player(_piece("Bark Plate"), _piece("Bulwark Board"))
	pc.build.add_rule({"mod": BuildEvents.LOCK_NO_BARRIER, "v": 1.0, "source": &"test"})
	_guard(pc, _enemy(pc), true)
	near(pc.barrier, 0.0)


# --- Bloodrust ------------------------------------------------------------------------

func test_bloodrust_charged_blow_costs_hits_and_bleeds() -> void:
	var pc := _player(_piece("Bloodrust Cage"), null)
	var e := _enemy(pc)
	pc.hp = pc.max_hp
	pc.charge_attack()
	near(pc.hp, pc.max_hp * 0.95, 0.01)
	var bled := e.statuses.has(S.BLEED)
	for i in 6:   # a blocked blow leaves none
		pc.charge_attack()
		bled = bled or e.statuses.has(S.BLEED)
	check(bled, "it bleeds")
	near(pc.build.mod(BuildEvents.MOD_HIT_DMG, {"enemy": e, "charged": true}), 0.15)
	near(pc.build.mod(BuildEvents.MOD_HIT_DMG, {"enemy": e, "charged": false}), 0.0)
	var strong := _player(_piece("Bloodrust Cage", [[Enums.Stat.HP, 0.03]]), null)
	near(strong.build.mod(BuildEvents.MOD_HIT_DMG, {"enemy": e, "charged": true}), 0.15 * 1.45, 0.0001, "an HP roll")


func test_its_bleed_is_a_weak_one() -> void:
	var dps := []
	for core in ["Bloodrust Cage", ""]:
		var pc := _player(_piece(core) if core != "" else null, null)
		var e := _enemy(pc)
		var ctx := {"enemy": e, "charged": true, "result": {"damage": 300, "blocked": false}}
		if core == "":
			pc.inflict(e, S.BLEED, 300.0)
		else:
			pc.build.fire(BuildEvents.CHARGED, ctx)
		dps.append(e.statuses.active[S.BLEED].dps[0])
	near(dps[0], dps[1] * 0.33, 0.01)


# --- Bulwark --------------------------------------------------------------------------

func test_bulwark_adds_to_barks_ward_and_a_finisher_spends_some() -> void:
	var pc := _player(_piece("Bark Plate"), _piece("Bulwark Board"))
	var e := _enemy(pc)
	_guard(pc, e, true)
	near(pc.barrier, pc.max_hp * 0.14, 0.01, "6% and 8%")
	pc._combo_index = 0
	eq(_bonus(pc, pc.swing), [0.0], "a plain blow leaves it")
	near(pc.barrier, pc.max_hp * 0.14, 0.01)
	pc._combo_index = pc.weapon.combo.size() - 1
	eq(_bonus(pc, pc.swing), [0.56], "8% of HP spent, 7% harder for each")
	near(pc.barrier, pc.max_hp * 0.06, 0.01, "the rest stays")


func test_everything_one_blow_strikes_gets_the_same() -> void:
	var pc := _player(_piece("Bark Plate"), _piece("Bulwark Board"))
	_enemy(pc)
	_enemy(pc)
	_guard(pc, _enemy(pc), true)
	pc._combo_index = pc.weapon.combo.size() - 1
	eq(_bonus(pc, pc.swing), [0.56, 0.56, 0.56])


func test_blood_pays_for_the_next_blows_ward() -> void:
	var pc := _player(_piece("Bloodrust Cage"), _piece("Bulwark Board"))
	_enemy(pc)
	eq(_bonus(pc, pc.charge_attack), [0.0], "nothing to spend on the first")
	near(pc.barrier, pc.max_hp * 0.04, 0.01, "its ward is still up after it")
	pc.links.tick(Tuning.LINK_CD)
	eq(_bonus(pc, pc.charge_attack), [0.28])
	near(pc.barrier, pc.max_hp * 0.04, 0.01, "spent, and raised again")


func test_a_miss_spends_nothing() -> void:
	var pc := _player(_piece("Bloodrust Cage"), _piece("Bulwark Board"))
	pc.barrier = pc.max_hp * 0.05
	pc.charge_attack()
	near(pc.barrier, pc.max_hp * 0.05, 0.01)


func test_a_gun_spends_it_on_its_charged_shot() -> void:
	var pc := _player(_piece("Bark Plate"), _piece("Bulwark Board"), "Rifle")
	var e := _enemy(pc)
	pc.barrier = pc.max_hp * 0.05
	var pull := {"charged": false, "aimed": false, "crit": false, "hit": false, "seen": {}, "load": 0, "stoke_go": false}
	pc._land_round(pull, func(): pc.weapon_strike(e, 1.0))
	near(pc.barrier, pc.max_hp * 0.05, 0.01, "a plain shot doesn't")
	pull = pull.merged({"charged": true, "seen": {}}, true)
	pc._land_round(pull, func(): pc.weapon_strike(e, 1.0))
	near(pc.barrier, 0.0)
	near(pull.link, 0.35, 0.001)


func test_a_timed_ward_gives_first() -> void:
	var pc := _player(null, null)
	pc.barrier = 10.0
	pc.raise_ward(50.0, 5.0)
	pc.spend_ward(30.0)
	near(pc.barrier, 20.0)
	pc._tick_ward(6.0)
	near(pc.barrier, 10.0, 0.001, "yours stays")
	pc.raise_ward(50.0, 5.0)
	pc.spend_ward(50.0)
	near(pc.barrier, 0.0)
	pc._tick_ward(6.0)
	near(pc.barrier, 0.0)


# --- Siege ----------------------------------------------------------------------------

func test_siege_fills_the_next_charge_and_hits_harder() -> void:
	var pc := _player(_piece("Bark Plate"), _piece("Siege Board"))
	var e := _enemy(pc)
	_guard(pc, e)
	near(pc.links.start(), 0.20)
	_guard(pc, e, true)
	near(pc.links.start(), 0.40, 0.0001, "two at the most")
	eq(_bonus(pc, pc.charge_attack), [0.30])
	near(pc.links.start(), 0.0, 0.0001, "used up")
	eq(_bonus(pc, pc.charge_attack), [0.0])


func test_blood_feeds_the_next_charge() -> void:
	var pc := _player(_piece("Bloodrust Cage"), _piece("Siege Board", [[Enums.Stat.STR, 0.02]]))
	_enemy(pc)
	eq(_bonus(pc, pc.charge_attack), [0.0])
	near(pc.links.start(), 0.20)
	eq(_bonus(pc, pc.charge_attack), [snappedf(0.15 * 1.45, 0.001)], "a STR roll makes it stronger")


func test_a_plain_blow_keeps_the_load() -> void:
	var pc := _player(_piece("Bark Plate"), _piece("Siege Board"))
	_guard(pc, _enemy(pc))
	pc._combo_index = pc.weapon.combo.size() - 1
	eq(_bonus(pc, pc.swing), [0.0], "a finisher is no charge")
	near(pc.links.start(), 0.20)


## Plays the attack button through the real input code.
func _frame(pc: PlayerController, attack: bool, guard: bool, secs: float) -> void:
	var act := PlayerInput.action(0, "attack")
	if attack != Input.is_action_pressed(act):
		if attack:
			Input.action_press(act)
		else:
			Input.action_release(act)
	pc.guarding = guard
	pc._read_attack(secs)


func test_a_guard_keeps_a_charge_only_with_siege() -> void:
	for board in ["Siege Board", "Bulwark Board"]:
		var pc := _player(_piece("Tide Mail"), _piece(board))
		var full := pc.charge_needed()
		pc._holding = true
		pc._hold = full * 0.6
		_frame(pc, true, true, 0.1)
		check(not pc._holding, "no charging behind the guard")
		_frame(pc, true, false, 0.0)
		near(pc._hold / full, 0.6 if board == "Siege Board" else 0.0, 0.001, board)
		Input.action_release(PlayerInput.action(0, "attack"))


func test_a_kept_charge_never_turns_a_tap_into_a_charged_blow() -> void:
	var pc := _player(_piece("Bark Plate"), _piece("Siege Board"))
	_guard(pc, _enemy(pc), true)
	pc.links.keep(1.0)
	near(pc.links.start(), Tuning.LINK_START_MAX)
	near(pc.links.resumed(), 1.0, 0.0001, "held all along, it is still full")


# --- Any core, any board --------------------------------------------------------------

func test_boards_answer_to_the_signal_not_to_a_core() -> void:
	for board in ["Bulwark Board", "Siege Board"]:
		for core in ["Bark Plate", "Tide Mail", "Cinder Coat", "Storm Harness", "Gloam Shroud", "Bloodrust Cage"]:   # step 732: all six have one
			var pc := _player(_piece(core), _piece(board))
			pc.links.signature(1)
			check(pc.barrier > 0.0 or pc.links.start() > 0.0, "%s with %s" % [core, board])
	var src := FileAccess.get_file_as_string("res://scripts/player/link_play.gd")
	var boards := src.substr(src.find("# --- The boards"))
	for core in ["Bark Plate", "Tide Mail", "Cinder Coat", "Storm Harness", "Gloam Shroud", "Bloodrust Cage"]:
		check(boards != "" and not boards.contains('"%s"' % core), "no board names the %s" % core)


func test_every_old_perk_still_loads() -> void:
	for row in [["Bark Plate", &"deep_roots"], ["Bloodrust Cage", &"blood_price"], ["Siege Board", &"breaker"], ["Siege Board", &"braced"]]:
		check(ArmorPerks.valid(row[0], row[1]), "%s: %s" % row)


# --- Cards ----------------------------------------------------------------------------

func test_the_card_says_its_own_numbers() -> void:
	var t := _piece("Bark Plate", [[Enums.Stat.DEF, 0.02]]).describe()
	check(t.contains("4.4% of your HP, a parry 8.7%, up to 13") or t.contains("(at most once a second), a parry 8.7%"), t)
	check(t.contains("DEF affixes") and t.contains("now +45%"), "which rolls, and how far")
	for fam in Tuning.ARMOR_LINK:
		var words := ArmorLinks.text(_piece(fam))
		check(words != "" and not words.contains("{"), fam)


func test_the_card_says_when_it_does_nothing() -> void:
	var blade := SliceContent.weapon("Longblade")
	eq(ArmorLinks.idle(_piece("Siege Board"), _piece("Bark Plate"), blade), [])
	eq(ArmorLinks.idle(_piece("Siege Board"), _piece("Tide Mail"), blade), [], "step 732: every core has a signature")
	check(ArmorLinks.idle(_piece("Siege Board"), null, blade)[0].contains("no core"), "no core, no signature")
	check(ArmorLinks.idle(_piece("Cinder Coat"), null, SliceContent.weapon("Rifle"))[0].contains("charged shots"), "a gun has no finisher")
	check(ArmorLinks.idle(_piece("Bloodrust Cage"), null, SliceContent.weapon("Staff"))[0].contains("Staff"), "a staff lets a spell go")
	check(ArmorLinks.idle(_piece("Bulwark Board"), _piece("Bark Plate"), SliceContent.weapon("Rifle"))[0].contains("charged shot"), "a gun")
	check(ArmorLinks.idle(_piece("Bark Plate"), null, blade, true)[0].contains("tree"), "a tree without wards")


func test_the_comparison_shows_what_a_swap_does() -> void:
	var p := PlayerProgress.new()
	p.equipment.weapon = GearItem.of_weapon(SliceContent.weapon("Longblade"))
	p.equipment.core = _piece("Bark Plate")
	var rows := {}
	for r in ShopCompare.real_changes(p, SliceContent.form(&"cindrel"), _piece("Bloodrust Cage"), p.equipment.core):
		rows[r.label] = r
	check(rows["Bloodrust Cage's signature"].good and not rows["Bark Plate's signature"].good, "one gained, one lost")
	rows.clear()
	for r in ShopCompare.real_changes(p, SliceContent.form(&"cindrel"), _piece("Bark Plate", [[Enums.Stat.DEF, 0.02]]), p.equipment.core):
		rows[r.label] = r
	near(rows["Bark Plate's signature"].delta, 45.0, 0.01, "a better roll shows")
