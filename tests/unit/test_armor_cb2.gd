extends TestCase
## Step 510 (docs/PLAN-armor-builds.md row CB2): Storm Harness, Gloam Shroud, and where the later armor families come from.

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



## How hard its strongest Poison stack bites.
func _dps(e: Enemy) -> float:
	return e.statuses.top_dps(S.POISON)


# --- Storm Harness ----------------------------------------------------------------------------

func test_storm_harness_is_the_thunder_crit_core() -> void:
	var a := SliceContent.armor("Storm Harness", Enums.Grade.GAMMA)
	eq(a.slot, ArmorDef.Slot.CORE)
	check(a.stats().get_res(Enums.Element.THUNDER) > 60.0, "resists Thunder")
	near(a.bonus_value(&"crit"), 0.03)   # step 732: halved, its signature pays instead
	near(_player("Storm Harness").progress.equipment.crit_bonus(), 0.02)


func test_live_wire() -> void:
	var pc := _player("Storm Harness", &"live_wire")
	var e := _enemy()
	var o := _enemy(Vector3(4, 0, 0))
	var before := o.hp
	pc.weapon_strike(e, 1.0, false, true)
	near(o.hp, before, 0.01, "not Shocked: no arc")
	e.apply_status(S.SHOCK)
	pc.weapon_strike(e, 1.0, false, true)
	check(o.hp < before, "a crit on a Shocked enemy arcs on")


func test_overcharge() -> void:
	var pc := _player("Storm Harness", &"overcharge")
	var r: Dictionary = ArmorPerks.rules(&"overcharge")[0]
	eq(r.every, 5)
	near(r.effect.v, 1.0)
	check(pc.build.rules.any(func(x): return x.get("every", 0) == 5 and x.source == ArmorPerks.SOURCE), "worn, it is on the bus")


func test_static_skin() -> void:
	var pc := _player("Storm Harness", &"static_skin")
	var e := _enemy()
	pc.receive({"damage": 5, "crit": false, "blocked": false}, e)
	check(e.statuses.has(S.SHOCK), "whoever hurts you is Shocked")


# --- Gloam Shroud -----------------------------------------------------------------------------

func test_festering() -> void:
	var pc := _player("Gloam Shroud", &"festering")
	for st in [S.POISON, S.BLEED, S.BURN]:
		var e := _enemy()
		pc.inflict(e, st, 100.0)
		var base := float(StatusEffects.cfg(st).duration) * StatusEffects.duration_mult(e.stats.get_res(StatusEffects.cfg(st).res))
		near(e.statuses.active[st].timers[0], base * (1.0 if st == S.BURN else 1.4), 0.01, Enums.STATUS_NAMES[st])


func test_contagion_on_a_kill_and_on_a_poison_kill() -> void:
	for by_poison in [true, false]:
		var pc := _player("Gloam Shroud", &"contagion")
		var e := _enemy()
		var o := _enemy(Vector3(5, 0, 0))
		e.set_meta(&"react_until", INF)   # step 597: the weapon's own Bleed would react now and then
		pc.inflict(e, S.POISON, 1000.0)
		var dps := _dps(e)
		e.hp = 1.0
		if by_poison:
			e._process(1.0)
		else:
			pc.weapon_strike(e, 1.0, false)
		check(e.is_dead(), "dead")
		near(_dps(o), dps, 0.01, "passed on (killed by poison: %s)" % by_poison)
		free_owned()
	var clean := _player("Gloam Shroud", &"contagion")
	var c := _enemy()
	var d := _enemy(Vector3(5, 0, 0))
	c.hp = 1.0
	clean.weapon_strike(c, 1.0, false)
	check(not d.statuses.has(S.POISON), "no Poison, nothing to pass on")


func test_harvest() -> void:
	var pc := _player("Gloam Shroud", &"harvest")
	var e := _enemy()
	e.set_meta(&"react_until", INF)   # step 597: the weapon's own Bleed would react now and then
	pc.inflict(e, S.POISON, 10000.0)
	pc.weapon_strike(e, 1.0, false)
	check(e.statuses.has(S.POISON), "a plain hit leaves it")
	var left := e.statuses.remaining_dot(S.POISON)
	var before := e.hp
	pc._finishing = true
	pc.weapon_strike(e, 1.0, false)
	check(before - e.hp >= left * 0.95, "the finisher dealt what was left")


# --- Where they come from ---------------------------------------------------------------------

func _cleared() -> PlayerProgress:
	var p := PlayerProgress.new()
	p.add_kill(&"spire_leviathan")
	return p


func test_new_families_wait_for_the_first_spire_clear() -> void:
	var p := PlayerProgress.new()
	eq(ArmorPool.open(null), ArmorPool.ORIGINAL)
	eq(ArmorPool.open(p), ArmorPool.ORIGINAL, "a new save")
	eq(ArmorPool.weights(p, RegionDef.by_key("gloamfen")), {}, "and nothing is weighted")
	var c := _cleared()
	check(RelicDef.slot2_open(c), "cleared")
	eq(ArmorPool.open(c), SliceContent.ARMOR_FAMILIES)
	for f in ArmorPool.ORIGINAL:
		check(SliceContent.ARMOR_FAMILIES.has(f), f)


## With no weights a seeded drop picks the family it always did.
func test_unweighted_pick_is_the_old_roll() -> void:
	var a := rng(510)
	var b := rng(510)
	for i in 50:
		eq(ArmorPool.pick(a), ArmorPool.ORIGINAL[b.randi() % 6])


func test_a_region_leans_to_its_two() -> void:
	var c := _cleared()
	for d in RegionDef.all():
		eq(d.armor.size(), 2, "%s names two" % d.key)
		var w := ArmorPool.weights(c, d)
		var r := rng(7)
		var got := {}
		for i in 4000:
			var f := ArmorPool.pick(r, w)
			got[f] = int(got.get(f, 0)) + 1
		var total := 0.0
		for f in w:
			total += w[f]
		for f in w:
			near(got.get(f, 0) / 4000.0, w[f] / total, 0.03, "%s: %s" % [d.key, f])
			eq(w[f], Tuning.ARMOR_FAVOURITE_WEIGHT if d.armor.has(f) else 1)


func test_drops_and_chests_follow_the_pool() -> void:
	var c := _cleared()
	var r := rng(11)
	var drop := {"rarity": Enums.Rarity.RARE, "grade": Enums.Grade.ALPHA, "stat_roll": 1.0, "prime": false, "chip_slots": 1, "affixes": 1}
	var seen := {}
	for i in 600:
		var m := LootFactory.make(r, drop, Enums.Mode.NORMAL, Enums.Element.NEUTRAL, false, ArmorPool.weights(c, RegionDef.by_key("gloamfen")))
		if m.type == "gear" and not m.item.is_weapon():
			seen[m.item.armor.family] = true
			check(ArmorPerks.valid(m.item.armor.family, m.item.perk), "a perk of its family")
	eq(seen.size(), SliceContent.ARMOR_FAMILIES.size(), "every open family drops")
	eq(BuildTargets.armor_families().size(), 6)
	eq(BuildTargets.armor_families(c).size(), SliceContent.ARMOR_FAMILIES.size())


func test_armory_stocks_what_is_open() -> void:
	eq(Shop.armory(false).entries.size(), 12)
	var s := Shop.armory(true, ArmorPool.open(_cleared()))
	eq(s.entries.size(), SliceContent.ARMOR_FAMILIES.size() * 3)
	for e in s.entries:
		check(e.group in ["Cores", "Boards"], "grouped, so the page asks which first")


## More armor families must not crowd statuses and weapon types off the Curio Trader's stall.
func test_curio_keeps_its_mix() -> void:
	var c := _cleared()
	var fresh := {}
	for v in 600:
		var a := BuildTargets.curio_theme(v)
		var b := BuildTargets.curio_theme(v, c)
		eq(a.kind, b.kind, "visit %d keeps its kind" % v)
		if a.kind != "afam":
			eq(a.id, b.id)
		elif not ArmorPool.ORIGINAL.has(b.name):
			fresh[b.name] = true
	check(fresh.size() >= SliceContent.ARMOR_FAMILIES.size() - 6, "the new families turn up")


func test_a_new_piece_survives_a_save() -> void:
	for fam in ["Storm Harness", "Gloam Shroud"]:
		var g := GearItem.of_armor(SliceContent.armor(fam, Enums.Grade.BETA), Enums.Rarity.EPIC, 1)
		g.perk = ArmorPerks.pool(fam)[0]
		var back := SaveService._gear_from(SaveService._gear_to(g))
		eq(back.armor.family, fam)
		eq(back.perk, g.perk)


## 30 rows and more would be one long list, so the page asks for cores or boards first.
func test_a_full_armory_is_split_in_two_pages() -> void:
	var pc := _player()
	var m := MenuScreen.new()
	own(m)
	var s := Shop.armory(true, ArmorPool.open(_cleared()))
	var first := GameMenus._buy_page(m, pc, s)
	eq(first.map(func(r): return String(r.text).get_slice("  ", 0)), ["Cores", "Boards"])
	var boards := s.entries.filter(func(e): return e.group == "Boards").size()
	check(GameMenus._buy_page(m, pc, s, "Boards").size() in [boards, boards + 1], "one page holds the boards alone")
	check(GameMenus._buy_page(m, pc, Shop.armory(false)).size() >= 12, "the early Armory is one list")
