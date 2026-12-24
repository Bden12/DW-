extends TestCase
## Step 510 (docs/PLAN-armor-builds.md row CB3): Catalyst Board and Siege Board.

const FAR := Vector3(900, 0, 900)
const S := Enums.Status


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


## A Cindrel with a Longblade that never crits by itself, wearing `perk` on a `family` piece ("" = nothing).
func _player(family: String = "", perk: StringName = &"") -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	if family != "":
		var g := GearItem.of_armor(SliceContent.armor(family))
		g.perk = perk
		pc.progress.inventory.add_gear(g)
		pc.progress.equipment.equip(g, pc.progress)
	pc._sync_chip_rules()
	own(pc)
	_root().add_child(pc)
	pc.global_position = FAR
	return pc


func _enemy(at: Vector3 = Vector3(2, 0, 0)) -> Enemy:
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 11)
	e.max_hp = 100000.0
	e.hp = 100000.0
	own(e)
	_root().add_child(e)
	e.global_position = FAR + at
	return e


## Listens to the player's bus: the triggers fired, in order.
func _heard(pc: PlayerController) -> Array:
	var got := []
	pc.build.fired.connect(func(t, _c): got.append(t))
	return got



func _react(pc: PlayerController, e: Enemy) -> void:
	pc.inflict(e, S.WEAKEN)
	eq(pc.inflict(e, S.EXPOSED, 200.0), "reaction")


func test_both_are_boards_with_their_bonus() -> void:
	var cat := SliceContent.armor("Catalyst Board", Enums.Grade.OMEGA)
	var siege := SliceContent.armor("Siege Board")
	eq([cat.slot, siege.slot], [ArmorDef.Slot.BOARD, ArmorDef.Slot.BOARD])
	near(cat.bonus_value(&"status_secs"), 0.16)
	near(siege.bonus_value(&"charge"), 0.08)
	near(_player("Siege Board").charge_needed(), _player("Sage Board").charge_needed() / 1.08, 0.001)
	check(GearItem.of_armor(cat).describe().contains("+16% longer"), "on the item page")


func test_volatile() -> void:
	var pc := _player("Catalyst Board", &"volatile")
	near(Reactions.burst_radius(pc), 6.0)
	Reactions.clock_override = 100.0
	var e := _enemy()
	var edge := _enemy(Vector3(2, 0, 5.5))
	var before := edge.hp
	_react(pc, e)
	check(edge.hp < before, "5.5 m away is in the burst")
	Reactions.clock_override = -1.0


func test_chain_lab() -> void:
	Reactions.clock_override = 100.0
	var pc := _player("Catalyst Board", &"chain_lab")
	var e := _enemy()
	_react(pc, e)
	near(float(e.get_meta(&"react_until")), 102.0, 0.001, "2 s for you")
	var plain := _player()
	var o := _enemy(Vector3(-20, 0, 0))
	_react(plain, o)
	near(float(o.get_meta(&"react_until")), 103.0, 0.001, "3 s without it")
	Reactions.clock_override = -1.0


func test_residue() -> void:
	Reactions.clock_override = 100.0
	var pc := _player("Catalyst Board", &"residue")
	_react(pc, _enemy())
	near(pc._take_next_hit().mult, 1.4, 0.0001, "one stronger blow")
	near(pc._take_next_hit().mult, 1.0, 0.0001, "and only one")
	Reactions.clock_override = -1.0


func test_braced() -> void:
	var pc := _player("Siege Board", &"braced")
	var open := pc.modify_incoming(100.0, {})
	pc._holding = true
	pc._hold = 0.3
	near(pc.modify_incoming(100.0, {}), open * 0.75, 0.01)


func test_breaker() -> void:
	var pc := _player("Siege Board", &"breaker")
	var e := _enemy()
	var m := func(charged): return pc.build.mod(BuildEvents.MOD_HIT_DMG, {"enemy": e, "charged": charged})
	near(m.call(true), 0.0, 0.0001, "a regular enemy")
	e.boss_rank = "boss"
	near(m.call(true), 0.25)
	near(m.call(false), 0.0, 0.0001, "charged blows only")


func test_aftershock() -> void:
	var pc := _player("Siege Board", &"aftershock")
	for charged in [false, true]:
		var e := _enemy()
		e.hp = 1.0
		pc._charged_blow = charged
		pc.weapon_strike(e, 1.0, false)
		check(e.is_dead(), "dead")
		eq(pc.build.mod(BuildEvents.MOD_CHARGE_READY) > 0.0, charged, "charged kill: %s" % charged)
	pc._charged_blow = false
