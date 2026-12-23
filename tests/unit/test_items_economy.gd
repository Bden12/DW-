extends TestCase
## Step 6: gear, chips, bag, equipment, shops, Shardkeeper, loot factory.


func _progress() -> PlayerProgress:
	var p := PlayerProgress.new()
	return p


func test_chip_values_and_ids() -> void:
	var c := ChipDef.make(ChipDef.Family.POWER, 1)
	near(c.value(), 0.08)   # step 152: a share of weapon damage now
	eq(c.id(), &"power_1")
	eq(ChipDef.make(ChipDef.Family.RESIST, 0, Enums.Element.FIRE).id(), &"resist_fire_0")
	eq(c.display_name(), "Power Chip Beta")
	var s := StatBlock.new()
	ChipDef.make(ChipDef.Family.RESIST, 2, Enums.Element.WATER).add_to(s)
	near(s.resistances[Enums.Element.WATER], 200.0)


func test_armor_scales_with_grade() -> void:
	var a := SliceContent.armor("Bark Plate")
	var b := SliceContent.armor("Bark Plate", Enums.Grade.BETA)
	near(b.stats().defense, a.stats().defense * 2.0)
	eq(b.level_required(), 8)
	eq(SliceContent.armor("Scout Board").slot, ArmorDef.Slot.BOARD)


func test_gear_stat_bonus_includes_roll_affixes_and_chips() -> void:
	var g := GearItem.of_armor(SliceContent.armor("Bark Plate"), Enums.Rarity.RARE, 2, 1.1)
	g.affixes.append({"kind": "pct", "key": Enums.Stat.STR, "value": 0.05})
	g.socket(ChipDef.make(ChipDef.Family.WARD), 0)
	var s := g.stat_bonus()
	near(s.defense, 26.0 * 1.1, 0.001, "Ward is a share now: not in the flat block")
	near(s.strength, 0.0)
	near(g.stat_pct().strength, 0.05)
	near(g.stat_pct().defense, 0.05, 0.0001, "Alpha Ward +5% DEF")
	near(s.resistances[Enums.Element.GROUND], 50.0, 0.001, "resistances are not rolled")


func test_weapon_atk_roll_and_prime() -> void:
	var w := SliceContent.weapon("Longblade")
	var g := GearItem.of_weapon(w, Enums.Rarity.COMMON, 0, 0.9)
	near(g.atk(), w.atk() * 0.9)
	g.prime = true
	near(g.atk(), w.atk() * 0.9 * PrimeUpgrade.atk_mult(0))


func test_chip_socket_rules() -> void:
	var armor := GearItem.of_armor(SliceContent.armor("Tide Mail"), Enums.Rarity.COMMON, 1)
	var elem := ChipDef.make(ChipDef.Family.ELEMENT, 0, Enums.Element.THUNDER)
	check(not armor.can_socket(elem, 0), "element chips are weapon only")
	check(not armor.can_socket(ChipDef.make(ChipDef.Family.POWER), 1), "no slot 1 on a 1-slot item")
	var w := GearItem.of_weapon(SliceContent.weapon("Rifle"), Enums.Rarity.EPIC, 3)
	check(w.can_socket(elem, 0), "weapon takes an element chip")
	w.socket(elem, 0)
	check(not w.can_socket(ChipDef.make(ChipDef.Family.ELEMENT, 0, Enums.Element.FIRE), 1), "one element chip per weapon")
	eq(w.hit_element()[0], Enums.Element.THUNDER)
	var old := w.socket(ChipDef.make(ChipDef.Family.KEEN), 0)
	eq(old, elem, "replacing returns the old chip")
	near(w.crit_bonus(), 0.03)


func test_bag_cap_chip_and_disk_stacks() -> void:
	var inv := Inventory.new()
	for i in Tuning.BAG_SIZE:
		check(inv.add_gear(GearItem.of_weapon(SliceContent.weapon("Longblade"))), "add %d" % i)
	check(not inv.add_gear(GearItem.of_weapon(SliceContent.weapon("Longblade"))), "bag full")
	check(inv.add_gear(SliceContent.prime_longblade()), "a full bag still takes the first clear's Prime (a one-time reward)")
	eq(inv.gear.size(), Tuning.BAG_SIZE + 1, "over the limit by the Prime")
	inv.add_chip(ChipDef.make(ChipDef.Family.POWER), 2)
	inv.add_chip(ChipDef.make(ChipDef.Family.POWER))
	eq(inv.chip_count(&"power_0"), 3)
	check(inv.take_chip(&"power_0", 3) != null, "take 3")
	eq(inv.chip_count(&"power_0"), 0)
	inv.add_disk(SliceContent.disk(&"hp_disk_a"), 2)
	inv.add_disk(SliceContent.disk(&"mp_disk_a"))
	eq(inv.quick_slots[0], &"hp_disk_a", "new disks fill quick slots")
	eq(inv.quick_slots[1], &"mp_disk_a")
	inv.set_quick_slot(3, &"hp_disk_a")
	eq(inv.quick_slots[0], &"", "a disk sits in one quick slot only")
	eq(inv.take_disk(&"hp_disk_a").kind, DiskDef.Kind.HP)
	eq(inv.disk_count(&"hp_disk_a"), 1)


func test_equipment_gates_and_totals() -> void:
	var p := _progress()
	var beta_blade := GearItem.of_weapon(SliceContent.weapon("Longblade", Enums.Grade.BETA))
	check(not p.equipment.equip(beta_blade, p), "Beta weapon needs tech")
	check(Equipment.blocker(beta_blade, p).begins_with("needs Slash tech"), "explains the tech gate")
	var beta_core := GearItem.of_armor(SliceContent.armor("Bark Plate", Enums.Grade.BETA))
	check(not p.equipment.equip(beta_core, p), "Beta armor needs Lv 8")
	p.level = 8
	check(p.equipment.equip(beta_core, p), "Lv 8 wears Beta")
	var board := GearItem.of_armor(SliceContent.armor("Scout Board"), Enums.Rarity.COMMON, 1)
	board.socket(ChipDef.make(ChipDef.Family.HASTE), 0)
	p.equipment.equip(board, p)
	var s := p.equipment.stat_bonus()
	near(s.defense, 52.0)
	near(s.speed, 8.0, 0.0001, "the Haste chip is a share now, not flat SPD")
	near(p.equipment.haste(), Tuning.ARMOR_HASTE[0] + Tuning.CHIP_VALUES.haste[0], 0.0001, "board haste + Alpha Haste chip")
	p.equipment.unequip(board)
	near(p.equipment.stat_bonus().speed, 0.0)
	near(p.equipment.haste(), 0.0)


func test_shop_buy_and_sell() -> void:
	var p := _progress()
	p.gold = 600
	var disks := Shop.disk_shop()
	eq(Shop.buy(p, disks.entries[0]), "")
	eq(p.gold, 100)
	eq(p.inventory.disk_count(&"hp_disk_a"), 1)
	var arms := Shop.arms_dealer()
	p.gold = 50
	check(Shop.buy(p, arms.entries[0]).begins_with("Not enough gold"), "too poor for a weapon")
	p.gold = 1000
	eq(Shop.buy(p, arms.entries[0]), "")
	var bought: GearItem = p.inventory.gear[0]
	eq(bought.chip_slots, 1)
	bought.socket(ChipDef.make(ChipDef.Family.POWER), 0)
	var gold := Shop.sell(p, bought)
	eq(gold, roundi(Tuning.PRICE_WEAPON[0] * Tuning.SELL_RATIO))
	eq(p.inventory.chip_count(&"power_0"), 1, "socketed chips come back on sale")
	check(not p.inventory.gear.has(bought), "a sold piece leaves the bag")
	eq(Shop.sell(p, bought), 0, "and can't be sold twice")
	var kept := GearItem.of_weapon(SliceContent.weapon("Rifle"))
	p.inventory.add_gear(kept)
	p.equipment.equip(kept, p)
	eq(Shop.sell(p, kept), 0, "equipped gear can't be sold")
	eq(Shop.armory().entries.size(), 12)
	eq(Shop.chip_shop().entries.size(), 7)


## Step 197: the camp gear shops stop at Tuning.SHOP_TOP_GRADE (Gamma), whatever is unlocked.
func test_shops_stop_at_gamma() -> void:
	eq(Tuning.SHOP_TOP_GRADE, Enums.Grade.GAMMA)
	for hard in [false, true]:
		for s in [Shop.arms_dealer(hard), Shop.armory(hard)]:
			var top := 0
			for e in s.entries:
				top = maxi(top, e.make.call().grade())
			eq(top, Enums.Grade.GAMMA if hard else Enums.Grade.BETA, "%s top grade (hard %s)" % [s.display_name, hard])
	var p := _progress()
	p.dungeon_records[&"drowned_spire"] = {"best_time": 600.0, "best_mode": Enums.Mode.NIGHTMARE}
	for e in Shop.curio(p).entries:
		check(e.make.call().grade() <= Enums.Grade.GAMMA, "the Curio Trader never sells past Gamma")


func test_sell_ratio_and_equipped_blockers() -> void:
	near(Tuning.SELL_RATIO, 0.25)
	near(Tuning.sell_ratio(Enums.Grade.BETA), Tuning.SELL_RATIO)
	near(Tuning.sell_ratio(Enums.Grade.GAMMA), Tuning.SELL_RATIO_HIGH)
	var p := _progress()
	var w := GearItem.of_weapon(SliceContent.weapon("Rifle"))
	check(Dismantle.gold(w) < w.sell_price(), "selling still beats dismantling")
	p.inventory.add_gear(w)
	eq(Shop.sell_blocker(p, w), "")
	p.equipment.equip(w, p)
	eq(Shop.sell_blocker(p, w), "Unequip first")
	eq(Dismantle.blocker(p, w), "Unequip first")
	eq(Shop.sell(p, w), 0)
	check(p.inventory.gear.has(w), "still in the bag")


func test_chips_return_and_confirm_line() -> void:
	var p := _progress()
	var w := GearItem.of_weapon(SliceContent.weapon("Rifle"))
	w.chip_slots = 2
	w.chips = [null, null]
	w.socket(ChipDef.make(ChipDef.Family.POWER), 0)
	w.socket(ChipDef.make(ChipDef.Family.POWER), 1)
	eq(Shop.chips_line(w), "2 chips will return to your bag.")
	p.inventory.add_gear(w)
	Shop.sell(p, w)
	eq(p.inventory.chip_count(&"power_0"), 2, "both chips back after a sale")
	var d := GearItem.of_weapon(SliceContent.weapon("Rifle"))
	d.chip_slots = 1
	d.chips = [null]
	d.socket(ChipDef.make(ChipDef.Family.POWER), 0)
	eq(Shop.chips_line(d), "1 chip will return to your bag.")
	p.inventory.add_gear(d)
	Dismantle.dismantle(p, d)
	eq(p.inventory.chip_count(&"power_0"), 3, "dismantling returns chips too")
	eq(Shop.chips_line(GearItem.of_weapon(SliceContent.weapon("Rifle"))), "")


func test_shardkeeper_bank_and_spend_order() -> void:
	var p := _progress()
	p.shards_carried = 30
	p.shards_banked = 100
	check(Shardkeeper.spend(p, 50), "spending works")
	eq(p.shards_carried, 0, "carried shards are spent first")
	eq(p.shards_banked, 80)
	check(not Shardkeeper.spend(p, 500), "can't overspend")
	p.shards_carried = 50
	eq(Shardkeeper.bank(p), 50)
	eq(p.shards_banked, 130)
	eq(Shardkeeper.ko_loss(p.shards_carried), 0, "banked shards are safe")
	eq(Shardkeeper.withdraw(p), 130, "withdraw returns the banked shards to the purse")
	eq(p.shards_carried, 130)
	eq(p.shards_banked, 0)


func test_chip_upgrade_fuses_duplicates() -> void:
	var p := _progress()
	p.inventory.add_chip(ChipDef.make(ChipDef.Family.KEEN), 2)
	p.shards_carried = 1000
	eq(Shardkeeper.upgrade_chip(p, &"keen_0"), null, "needs 3 duplicates")
	p.inventory.add_chip(ChipDef.make(ChipDef.Family.KEEN))
	var up := Shardkeeper.upgrade_chip(p, &"keen_0")
	check(up != null and up.grade == 1, "Alpha → Beta")
	eq(p.shards_carried, 500)
	eq(p.inventory.chip_count(&"keen_0"), 0)
	eq(p.inventory.chip_count(&"keen_1"), 1)
	check(Shardkeeper.chip_upgrade_cost(ChipDef.make(ChipDef.Family.KEEN, 3)).is_empty(), "Delta is the top")


func test_loot_factory_kinds_and_rolls() -> void:
	var r := rng(7)
	var roller := LootRoller.new()
	var kinds := {}
	for i in 600:
		for d in roller.roll_drops(r, "super_elite", 30, Enums.Mode.NORMAL):
			var item := LootFactory.make(r, d, Enums.Mode.NORMAL)
			kinds[item.type] = kinds.get(item.type, 0) + 1
			if item.type == "gear":
				var g: GearItem = item.item
				eq(g.affixes.size(), Tuning.AFFIX_COUNT[g.rarity], "affixes match rarity")
				eq(g.chips.size(), g.chip_slots)
				check(g.rarity >= Enums.Rarity.RARE, "Super Elite drops are Rare+ (step 203: the only enemy floor left)")
				check(not g.prime or g.is_weapon(), "only weapons are Prime")
			elif item.type == "chip":
				eq(item.item.grade, 0, "Normal mode drops Alpha chips")
	for k in ["gear", "chip", "disk"]:
		check(kinds.get(k, 0) > 0, "%s drops happen" % k)
	check(kinds.gear > kinds.chip and kinds.chip > 0, "gear is the most common drop")


func test_starter_kit() -> void:
	var p := _progress()
	SliceContent.starter_kit(p)
	eq(p.inventory.weapons().size(), 3)
	eq(p.equipment.weapon, p.inventory.gear[0])
	eq(p.inventory.disk_count(&"hp_disk_a"), 3)
	eq(p.gold, Tuning.START_GOLD)


func test_bag_is_sixty_and_old_saves_keep_everything() -> void:
	eq(Tuning.BAG_SIZE, 60, "the bag holds 60")
	# A save written when the bag held 40 (capacity is not stored, so it simply gains room).
	var p := _progress()
	for i in 40:
		p.inventory.add_gear(GearItem.of_weapon(SliceContent.weapon("Longblade")))
	var d := SaveService.to_dict(p)
	var back := SaveService.from_dict(d)
	eq(back.inventory.gear.size(), 40, "all 40 items survive the load")
	check(not back.inventory.is_full(), "an old full bag now has room")
	for i in 20:
		check(back.inventory.add_gear(GearItem.of_weapon(SliceContent.weapon("Longblade"))), "room for %d more" % i)
	check(back.inventory.is_full(), "full at 60")
	check(not back.inventory.add_gear(GearItem.of_weapon(SliceContent.weapon("Longblade"))), "the 61st is refused")
	var back2 := SaveService.from_dict(SaveService.to_dict(back))
	eq(back2.inventory.gear.size(), 60, "a full 60 bag round-trips")


func test_bag_grows_with_highest_unlocked_mode() -> void:
	var p := PlayerProgress.new()
	eq(p.bag_size(), 60, "Normal: 60")
	var want := [60, 75, 90, 105]
	for m in range(1, Enums.MODE_NAMES.size()):
		p.unlock_after_master((m - 1) as Enums.Mode)   # step 341: the Sovereign opens each mode
		eq(p.bag_size(), want[m], "%s unlocked: %d" % [Enums.MODE_NAMES[m], want[m]])
		eq(p.inventory.capacity, want[m], "inventory capacity follows")
	# Switching the current mode back never shrinks it.
	p.mode = Enums.Mode.NORMAL
	eq(p.bag_size(), 105, "highest unlocked counts, not the current mode")


func test_old_full_bag_gains_room_on_unlock() -> void:
	var p := PlayerProgress.new()
	for i in 60:
		p.inventory.add_gear(GearItem.of_weapon(SliceContent.weapon("Longblade")))
	check(p.inventory.is_full(), "full at 60")
	p.unlock_after_master(Enums.Mode.NORMAL)
	check(not p.inventory.is_full(), "Hard unlocked: room again")
	var back := SaveService.from_dict(SaveService.to_dict(p))
	eq(back.inventory.capacity, 75, "capacity restored on load")
	check(back.inventory.add_gear(GearItem.of_weapon(SliceContent.weapon("Longblade"))), "61st fits")


## Step 198: selling has its own rarity curve and a lower share from Gamma up; nothing else moves.
func test_sell_curve_step198() -> void:
	for g in [Enums.Grade.ALPHA, Enums.Grade.BETA]:
		for r in [Enums.Rarity.COMMON, Enums.Rarity.RARE]:
			var w := GearItem.of_weapon(SliceContent.weapon("Rifle", g), r)
			eq(w.sell_price(), roundi(Tuning.PRICE_WEAPON[g] * Tuning.FODDER_RARITY_VALUE[r] * Tuning.SELL_RATIO),
				"Alpha/Beta Common and Rare keep the fodder rarity value")
	var epic := GearItem.of_weapon(SliceContent.weapon("Rifle", Enums.Grade.DELTA), Enums.Rarity.EPIC)
	eq(epic.sell_price(), roundi(Tuning.PRICE_WEAPON[3] * 3.0 * Tuning.SELL_RATIO_HIGH), "Delta Epic: x3 sell rarity, high-grade share")
	var myth := GearItem.of_armor(SliceContent.armor(SliceContent.ARMOR_FAMILIES[0], Enums.Grade.GAMMA), Enums.Rarity.MYTHIC)
	eq(myth.sell_price(), roundi(Tuning.PRICE_ARMOR[2] * 6.0 * Tuning.SELL_RATIO_HIGH))
	# Buy prices, dismantle shards and Prime fodder still use the full rarity values.
	eq(epic.price(), roundi(Tuning.PRICE_WEAPON[3] * 4.0))
	eq(Dismantle.shards(epic), roundi(Tuning.DISMANTLE_SHARDS[3] * 4.0))
	near(PrimeUpgrade.fodder_value(Enums.Grade.DELTA, Enums.Rarity.EPIC), Tuning.FODDER_GRADE_VALUE[3] * 4.0)
	for g in Enums.Grade.values():
		for r in Enums.Rarity.values():
			var x := GearItem.of_weapon(SliceContent.weapon("Rifle", g), r)
			check(Dismantle.gold(x) < x.sell_price() or x.sell_price() <= 1, "selling beats dismantling (%d/%d)" % [g, r])
