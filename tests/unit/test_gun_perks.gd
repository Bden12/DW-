extends TestCase
## Step 520: the gun perks that count shots. Guns never fire `attack`, so Quick Draw and Overwatch did nothing.

const FAR := Vector3(5200, 0, 5200)


func _player(weapon: String, perk: String) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	pc.weapon_item = GearItem.of_weapon(SliceContent.weapon(weapon, Enums.Grade.ALPHA))
	for id in WeaponPerks.pool(weapon) + WeaponPerks.mastery(weapon):
		if WeaponPerks.display_name(id) == perk:
			pc.weapon_item.perk = id
	pc.weapon = pc.weapon_item.weapon
	pc._sync_chip_rules()
	own(pc)
	(Engine.get_main_loop() as SceneTree).root.add_child(pc)
	pc.model = null
	pc.global_position = FAR
	return pc


func test_quick_draw_hastens_on_every_sixth_shot() -> void:
	var pc := _player("Handcannon", "Quick Draw")
	for n in 12:
		pc.statuses.active.clear()
		pc.shoot(1.5 if n == 2 else 1.0)   # a charged shot is a shot too
		eq(pc.statuses.has(Enums.Status.HASTENED), n % 6 == 5, "shot %d, at nothing" % (n + 1))


func test_overwatch_buffs_on_every_fifth_shot() -> void:
	var pc := _player("Rifle", "Overwatch")
	for n in 10:
		pc.chip_dmg_t = 0.0
		pc.shoot()
		eq(pc.chip_dmg_v if pc.chip_dmg_t > 0.0 else 0.0, 0.25 if n % 5 == 4 else 0.0, "shot %d" % (n + 1))


func test_guns_still_fire_no_attack() -> void:
	var pc := _player("Rifle", "Overwatch")
	pc.shoot()
	eq([pc.build.count(BuildEvents.SHOT), pc.build.count(BuildEvents.ATTACK)], [1, 0], "the tree nodes that count attacks stay melee")


## A perk that waits for an event its own weapon never fires is a perk that does nothing.
func test_no_perk_waits_for_the_wrong_kind_of_attack() -> void:
	for fam in WeaponPerks.families():
		var never := BuildEvents.ATTACK if SliceContent.weapon(fam).ranged else BuildEvents.SHOT
		for id in WeaponPerks.pool(fam) + WeaponPerks.mastery(fam):
			check(WeaponPerks.rule(id).get("trigger", &"") != never, "%s: %s" % [fam, id])
