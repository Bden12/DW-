extends TestCase
## Step 26: floor hazards on Hard (GDD 14 rule 7). Shorter dead windows, the same warnings,
## a bigger share of max HP per hit (and Overload on top), and hazard cells that only exist on Hard.


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


func test_scaling_by_mode() -> void:
	eq(FloorHazard.dead_mult(Enums.Mode.NORMAL), 1.0, "Normal keeps its timings")
	eq(FloorHazard.share_mult(Enums.Mode.NORMAL), 1.0, "and its damage")
	near(FloorHazard.dead_mult(Enums.Mode.HARD), 0.8, 0.0001, "Hard: dead windows -20%")
	near(FloorHazard.share_mult(Enums.Mode.HARD), 1.5, 0.0001, "Hard: +50% share")
	near(FloorHazard.dead_mult(Enums.Mode.VERY_HARD), 0.8, 0.0001, "and above")
	near(FloorHazard.share_mult(Enums.Mode.VERY_HARD, 2), 1.5 * Difficulty.overload_dmg_mult(2), 0.0001,
		"Overload scales the share further")


func test_hard_shock_panel() -> void:
	var normal := FloorHazard.make(FloorHazard.Kind.SHOCK, Vector3.ZERO)
	var hard := FloorHazard.make(FloorHazard.Kind.SHOCK, Vector3.ZERO, Vector2(5, 5), 0.0, Enums.Mode.HARD)
	var t := FloorHazard.SHOCK_OFF * FloorHazard.HARD_DEAD_MULT + 0.05
	normal.advance(t, [])
	hard.advance(t, [])
	eq(normal.phase(), FloorHazard.Phase.OFF, "a Normal panel is still dead")
	eq(hard.phase(), FloorHazard.Phase.WARN, "a Hard panel already warns")
	hard.advance(FloorHazard.SHOCK_WARN - 0.1, [])
	eq(hard.phase(), FloorHazard.Phase.WARN, "and warns for just as long")
	# One zap each, on matching players: Hard takes half as much again (damage is rounded).
	var a := _player()
	var b := _player()
	normal.advance(FloorHazard.SHOCK_OFF + FloorHazard.SHOCK_WARN - t + 0.05, [a])
	hard.advance(0.15, [b])
	eq(normal.phase(), FloorHazard.Phase.LIVE)
	eq(hard.phase(), FloorHazard.Phase.LIVE)
	var lost_a := a.max_hp - a.hp
	var lost_b := b.max_hp - b.hp
	check(lost_a > 0.0, "the Normal panel zaps")
	near(lost_b, lost_a * FloorHazard.HARD_SHARE_MULT, 1.0, "the Hard panel zaps 50% harder")
	for n in [normal, hard, a, b]:
		n.free()


func test_hard_geyser_and_spore_trap() -> void:
	var vent := FloorHazard.make(FloorHazard.Kind.GEYSER, Vector3.ZERO, Vector2.ZERO, 0.0, Enums.Mode.HARD)
	near(vent.geyser_period(), FloorHazard.GEYSER_WARN + (FloorHazard.GEYSER_PERIOD - FloorHazard.GEYSER_WARN) * 0.8,
		0.0001, "only the quiet part of a vent's cycle shrinks")
	var pc := _player()
	vent.advance(vent.geyser_period() - FloorHazard.GEYSER_WARN + 0.05, [pc])
	eq(pc.hp, pc.max_hp, "the circle shows first")
	vent.advance(FloorHazard.GEYSER_WARN, [pc])
	near(pc.max_hp - pc.hp, FloorHazard.damage_for(pc, FloorHazard.GEYSER_DAMAGE * 1.5, Enums.Element.WATER), 1.0,
		"then it erupts for 15% on Hard")
	var trap := FloorHazard.make(FloorHazard.Kind.POISON, Vector3.ZERO, Vector2(5, 5), 0.0, Enums.Mode.HARD)
	near(trap.poison_rearm(), FloorHazard.POISON_REARM * 0.8, 0.0001, "a spore trap re-arms sooner")
	eq(own(FloorHazard.make(FloorHazard.Kind.POISON, Vector3.ZERO)).poison_rearm(), FloorHazard.POISON_REARM)
	for n in [vent, trap, pc]:
		n.free()


func test_spire_hard_only_cells() -> void:
	var normal := DrownedSpire.make_layout(Enums.Mode.NORMAL)
	var hard := DrownedSpire.make_layout(Enums.Mode.HARD)
	for l in [normal, hard]:
		eq(l.find("h").size() + l.find("u").size(), 0, "no raw Hard markers left in the layout")
	eq(hard.find("x").size(), normal.find("x").size() + 2, "two more shock panels on Hard")
	eq(hard.find("v").size(), normal.find("v").size() + 1, "one more geyser vent on Hard")
	for ch in ["x", "v"]:
		for cell in hard.find(ch):
			check(hard.is_floor(cell.x, cell.y) and not hard.is_room(cell.x, cell.y), "%s at %s is corridor" % [ch, cell])
	var dn := DrownedSpire.new()
	dn._build()
	var dh := DrownedSpire.new()
	dh.mode = Enums.Mode.HARD
	dh._build()
	eq(dh.hazards.size(), dn.hazards.size() + 3, "%d hazards on Hard, %d on Normal" % [dh.hazards.size(), dn.hazards.size()])
	check(dh.hazards.all(func(h): return h.mode == Enums.Mode.HARD), "every hazard knows it's on Hard")
	check(dn.hazards.all(func(h): return h.mode == Enums.Mode.NORMAL), "and on Normal")
	dn.free()
	dh.free()


func _drop(at: Vector3, item: Dictionary, collect: Callable) -> Pickup:
	var pk := Pickup.new()
	pk.kind = Pickup.Kind.ITEM
	pk.loot = item
	pk.on_collect = collect
	pk.position = at
	return pk


## Found by the bot run: stepping into the return portal before picking up the boss's drops lost
## them (the Spire is rebuilt), and the first clear's Prime drops only once. The portal now sweeps
## up whatever lies in the dungeon, as far as the bag allows.
func test_portal_sweeps_up_loot() -> void:
	var pc := _player()
	var inv := pc.progress.inventory
	var area := Rect2(-10, -10, 20, 20)
	var prime := SliceContent.prime_longblade()
	var take_gear := func(p, g): return p.progress.inventory.add_gear(g)
	var core := _drop(Vector3(2, 0, 3), {"type": "material", "name": "Prime Heart"},
		func(p): p.progress.inventory.add_material(&"prime_heart"); return true)
	var blade := _drop(Vector3(-1, 0, 2), {"type": "gear", "name": "Prime"}, take_gear.bind(prime))
	var far := _drop(Vector3(50, 0, 0), {"type": "material", "name": "elsewhere"},
		func(p): p.progress.inventory.add_material(&"far"); return true)
	var left := Pickup.sweep([core, blade, far], pc, area)
	eq(left.size(), 0, "nothing left behind")
	eq(inv.materials.get(&"prime_heart", 0), 1, "the Prime Heart came along")
	check(inv.gear.has(prime), "and so did the Prime")
	check(not inv.materials.has(&"far"), "loot outside the dungeon is left alone")
	check(core.is_queued_for_deletion() and blade.is_queued_for_deletion() and not far.is_queued_for_deletion(),
		"taken pickups are removed, the far one stays")
	# A full bag can't take gear: it's named so the player knows.
	while not inv.is_full():
		inv.gear.append(SliceContent.prime_longblade())
	var extra := _drop(Vector3.ZERO, {"type": "gear", "name": "Spare"}, take_gear.bind(GearItem.of_weapon(SliceContent.weapon("Longblade"))))
	eq(Pickup.sweep([extra], pc, area), ["Spare"] as Array[String], "a full bag names what it left")
	for n in [core, blade, far, extra, pc]:
		n.free()
