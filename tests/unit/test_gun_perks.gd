extends TestCase
## Step 520: guns fire `attack` too. Until then the perks and tree nodes that count attacks did nothing with a gun in hand.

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


## Winding Up and Apex Hunter are tree nodes: they count every attack, whatever you hold.
func test_the_attack_counting_nodes_count_shots() -> void:
	for row in [["Rifle", "haste_a", 4, 0.2], ["Scattergun", "haste_a", 4, 0.2], ["Rifle", "pa3", 5, 0.4], ["Launcher", "pa3", 5, 0.4]]:
		var pc := _player(row[0], "")
		pc.build.rules = [_node_rule(StringName(row[1]))]
		for n in row[2] * 2:
			pc.chip_dmg_t = 0.0
			pc.shoot()
			eq(pc.chip_dmg_v if pc.chip_dmg_t > 0.0 else 0.0, row[3] if (n + 1) % row[2] == 0 else 0.0, "%s %s, shot %d" % [row[0], row[1], n + 1])


## The buff reaches the shot that earned it: its rounds land after the pull.
func test_the_buffed_shot_hits_harder() -> void:
	var pc := _player("Rifle", "Overwatch")
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 11)
	own(e)
	(Engine.get_main_loop() as SceneTree).root.add_child(e)
	e.global_position = FAR + pc.forward() * 3.0
	var dealt := []
	for buff in [false, true]:
		pc.chip_dmg_t = 0.0
		if buff:
			for i in 5:
				pc.shoot()
		var sum := 0.0
		for i in 60:
			# Both passes get the same dice and the same tech: crits may leave it Exposed, and every hit teaches a little.
			pc.rng.seed = i
			pc.build.rng.seed = i
			pc.progress.tech.values[pc.weapon.type] = 100.0
			e.statuses.active.clear()
			e.max_hp = 1.0e6
			e.hp = 1.0e6
			pc.weapon_strike(e, 1.0, false)
			sum += 1.0e6 - e.hp
		dealt.append(sum)
	near(dealt[1] / dealt[0], 1.25, 0.01, "+25% on the round itself (damage is whole numbers)")


func test_one_pull_is_one_attack() -> void:
	for fam in WeaponPerks.families():
		if SliceContent.weapon(fam).ranged:
			var pc := _player(fam, "")
			pc.shoot()
			eq(pc.build.count(BuildEvents.ATTACK), 1, fam)


static func _node_rule(id: StringName) -> Dictionary:
	var t := Ascendancy.tree_for(&"pyrefang") if id == &"pa3" else PassiveTrees.for_form(&"pyrefang")
	var r = t.nodes[id].rule
	return r[0] if r is Array else r
