extends TestCase
## Step 511 (docs/PLAN-armor-builds.md row CB5): the HP cost and the Bloodrust Cage.

const FAR := Vector3(900, 0, 900)
const S := Enums.Status


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


## A Cindrel holding `weapon` and wearing `perk` on a `family` piece ("" = nothing). Blows land at once.
func _player(weapon: String, family: String = "", perk: StringName = &"") -> PlayerController:
	for c in _root().get_children():
		if c is Projectile:
			c.free()
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	pc.weapon_item = GearItem.of_weapon(SliceContent.weapon(weapon, Enums.Grade.ALPHA))
	pc.weapon = pc.weapon_item.weapon
	if family != "":
		var g := GearItem.of_armor(SliceContent.armor(family))
		g.perk = perk
		pc.progress.inventory.add_gear(g)
		pc.progress.equipment.equip(g, pc.progress)
	pc._sync_chip_rules()
	own(pc)
	_root().add_child(pc)
	pc.model = null
	pc.global_position = FAR
	return pc


## An enemy `metres` ahead of the player, to its edge.
func _enemy(pc: PlayerController, metres: float = 1.5, variant: Enums.Variant = Enums.Variant.NORMAL) -> Enemy:
	var e := Enemy.new()
	e.setup("Gristlehop", 5, variant, 11)
	e.max_hp = 100000.0
	e.hp = 100000.0
	own(e)
	_root().add_child(e)
	e.global_position = FAR + pc.forward() * (metres + e.hit_radius())
	return e


func test_bloodrust_is_strength_and_no_resistance() -> void:
	var a := SliceContent.armor("Bloodrust Cage")
	eq(a.slot, ArmorDef.Slot.CORE)
	near(a.base.strength, 6.0)
	for e in range(1, a.base.resistances.size()):
		near(a.base.resistances[e], 0.0)
	eq(a.bonus, &"")
	var r := rng(5)
	for i in 50:
		eq(SpellGrants.roll(r, "Bloodrust Cage"), &"", "carries no spell")
	check(LootFactory.affix_for(r, GearItem.of_armor(a)).has("kind"), "an affix rolls without a resistance to lean to")


func test_red_line_raises_weapons_and_spells() -> void:
	var pc := _player("Longblade", "Bloodrust Cage", &"red_line")
	for key in [BuildEvents.MOD_HIT_DMG, BuildEvents.MOD_SPELL_DMG]:
		pc.hp = pc.max_hp * 0.41
		near(pc.build.mod(key), 0.0, 0.0001, key)
		pc.hp = pc.max_hp * 0.39
		near(pc.build.mod(key), 0.25, 0.0001, key)


func test_blood_price_hits_harder_only_when_charged() -> void:
	var pc := _player("Longblade", "Bloodrust Cage", &"blood_price")
	_enemy(pc)
	var got := []
	pc.build.fired.connect(func(t, c): if t == BuildEvents.HIT: got.append(roundi(pc.build.mod(BuildEvents.MOD_HIT_DMG, c) * 100)))
	pc.charge_attack()
	pc.swing()
	eq(got, [30, 0], "15 from the Cage's signature, 15 from the perk (step 724)")


func test_blood_price_is_paid_once() -> void:
	for fam in ["Longblade", "Rifle", "Scattergun", "Launcher"]:
		for enemies in [0, 3]:   # a miss costs the same as three hits
			var pc := _player(fam, "Bloodrust Cage", &"blood_price")
			for i in enemies:
				_enemy(pc, 1.0)
			pc.hp = pc.max_hp
			pc.charge_attack()
			near(pc.hp, pc.max_hp * 0.92, 0.01, "%s, %d enemies" % [fam, enemies])
			if pc.weapon.ranged:
				pc.shoot()
			else:
				pc.swing()
			near(pc.hp, pc.max_hp * 0.92, 0.01, "%s: a plain blow is free" % fam)
			free_owned()


func test_blood_price_never_takes_the_last_hp() -> void:
	var pc := _player("Longblade", "Bloodrust Cage", &"blood_price")
	var e := _enemy(pc)
	pc.hp = 3.0
	pc.charge_attack()
	near(pc.hp, 1.0)
	check(e.hp < e.max_hp, "the blow still lands")
	var before := e.hp
	pc.charge_attack()
	near(pc.hp, 1.0)
	check(e.hp < before and not pc.is_dead(), "and again on 1 HP")
	pc.hp = 0.4
	near(pc.pay_hp(5.0), 0.0)
	near(pc.hp, 0.4, 0.0001, "it never gives HP back either")


func test_blood_price_is_not_a_hit() -> void:
	var pc := _player("Longblade", "Bloodrust Cage", &"blood_price")
	var taken := []
	pc.build.fired.connect(func(t, _c): if t == BuildEvents.TAKEN: taken.append(1))
	pc.progress.equipment.equip(_with_perk(pc, "Bulwark Board", &"second_wind"), pc.progress)
	pc._stoke = 3
	pc.barrier = 40.0
	pc.hp = 2.0
	pc.charge_attack()
	eq(taken, [], "nothing that reacts to being hurt")
	eq(pc._stoke, 3)
	near(pc.barrier, 40.0, 0.001, "the ward is untouched")
	check(pc._perk_ready(&"second_wind"), "Second Wind is still there")


func _with_perk(pc: PlayerController, family: String, perk: StringName) -> GearItem:
	var g := GearItem.of_armor(SliceContent.armor(family))
	g.perk = perk
	pc.progress.inventory.add_gear(g)
	return g


func test_cornered() -> void:
	for share in [0.5, 0.3]:
		var pc := _player("Longblade", "Bloodrust Cage", &"cornered")
		var e := _enemy(pc)
		e.hp = 1.0
		pc.hp = pc.max_hp * share
		pc.weapon_strike(e, 1.0, false)
		check(e.is_dead(), "dead")
		near(pc.barrier, pc.max_hp * 0.1 if share < 0.4 else 0.0, 0.01, "at %d%% HP" % roundi(share * 100))
		free_owned()


## Armor is complete: all 12 families exist, open and drop somewhere, each with a perk pool.
func test_all_twelve_families() -> void:
	eq(SliceContent.ARMOR_FAMILIES.size(), 12)
	for f in SliceContent.ARMOR_FAMILIES:
		check(SliceContent.ARMOR_LEAN.has(f) and not ArmorPerks.pool(f).is_empty(), f)
	for d in RegionDef.all():
		eq(ArmorPool.favourites(d).size(), 2, "%s: both favourites are built" % d.key)
