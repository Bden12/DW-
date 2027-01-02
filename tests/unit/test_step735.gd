extends TestCase
## Step 735 (docs/PLAN-boss-mythics.md, row BM1): the boss Mythics' odds, mark, saves and locks, and the Spire Leviathan's six powers.

const FAR := Vector3(1900, 0, 1900)
const LEV := &"spire_leviathan"
const HARD := Enums.Mode.HARD

var dice := rng(735)


func _piece(id: StringName) -> GearItem:
	return BossMythics.make(dice, id, BossMythics.roll_drop(dice, 60, HARD, 0))


func _player(ids: Array) -> PlayerController:
	var pr := PlayerProgress.new()
	pr.level = 60
	for id in ids:
		var g := _piece(id)
		g.prime = false   # only the power is measured here: no Prime, no implicit, no status of the family's own
		g.unique = &""
		if g.is_weapon():
			g.weapon.status_chance = 0.0
		pr.inventory.add_gear(g)
		if g.is_weapon():
			pr.equipment.weapon = g
		elif g.armor.slot == ArmorDef.Slot.CORE:
			pr.equipment.core = g
		else:
			pr.equipment.board = g
	var p := PlayerController.new()
	p.setup(pr, SliceContent.form(&"cindrel"))
	tree.root.add_child(p)
	own(p)
	p.set_physics_process(false)
	p.global_position = FAR
	if pr.equipment.weapon != null:
		p.equip_weapon(pr.equipment.weapon)
	p._sync_chip_rules()
	return p


## A foe that takes blows and never acts or dies of them.
func _foe(off: Vector3) -> Enemy:
	var e := SliceContent.make_enemy("Gristlehop")
	e.setup("Gristlehop", 40, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
	tree.root.add_child(e)
	own(e)
	e.set_physics_process(false)
	e.global_position = FAR + off
	e.max_hp = 1.0e7
	e.hp = e.max_hp
	return e


func _lost(e: Enemy) -> float:
	var out := e.max_hp - e.hp
	e.hp = e.max_hp
	return out


func _near(a: float, b: float, label: String) -> void:
	check(absf(a - b) <= maxf(2.0, absf(b) * 0.02), "%s: %.1f, wanted %.1f" % [label, a, b])


## One plain blow, or a finisher or charged one, on `e`. Returns the damage of the blow itself.
func _blow(p: PlayerController, e: Enemy, finisher := false, charged := false) -> float:
	p._start_swing(0.1)
	p._finishing = finisher
	p._charged_blow = charged
	var r := p.weapon_strike(e, 1.0, false)
	p._finishing = false
	p._charged_blow = false
	return float(r.damage)


## The nth pull of a gun's trigger landing on `e`.
func _shot(p: PlayerController, e: Enemy, n: int, charged := false) -> float:
	p._shot = {"n": n, "charged": charged, "seen": {}, "hit": false}
	p._charged_blow = charged
	var r := p.weapon_strike(e, 1.0, false)
	p._shot = {}
	p._charged_blow = false
	return float(r.damage)


func _near01(a: float, b: float, label: String = "") -> void:
	check(absf(a - b) < 0.0001, "%s: %.4f, wanted %.4f" % [label, a, b])


# --- The pieces -------------------------------------------------------------------------------

func test_six_pieces_named_and_numbered() -> void:
	eq(BossMythics.of_boss(LEV).size(), 6, "the Leviathan has six")
	var n := {"board": 0, "core": 0, "weapon": 0}
	for id in BossMythics.of_boss(LEV):
		var g := _piece(id)
		eq(g.perk, id, "the power survives the drop's own rolls")
		eq(g.rarity, Enums.Rarity.MYTHIC)
		n["weapon" if g.is_weapon() else ("core" if g.armor.slot == ArmorDef.Slot.CORE else "board")] += 1
		check(g.full_name().contains(BossMythics.piece_name(id)) and g.full_name().contains(g.perk_name()), "%s goes by its name" % id)
		check(Tuning.BOSS_MYTHIC.has(id) and BossMythics.describe(id).length() > 40, "%s has numbers and a text" % id)
		check(not BossMythics.describe(id).contains("%s") and not BossMythics.describe(id).contains("%%"), "its text is filled in: " + String(id))
		check(BossUniques.bosses().has(BossMythics.ROWS[id].boss) and BossMythics.BOSS_NAMES.has(BossMythics.ROWS[id].boss), "%s drops from a real boss" % id)
	eq(n, {"board": 1, "core": 1, "weapon": 4})


func test_no_pool_and_no_forge_gives_or_takes_a_power() -> void:
	for id in BossMythics.ROWS:
		var g := _piece(id)
		var fam: String = BossMythics.ROWS[id].family
		check(not (WeaponPerks.pool(fam) if g.is_weapon() else ArmorPerks.pool(fam)).has(id), "%s is in no perk pool" % id)
		check(Reroll.targets(g).all(func(t): return t.kind != "perk"), "%s can't be rerolled" % id)
		check(Reroll.blocker(PlayerProgress.new(), g, {"kind": "perk"}) != "", "the Forge says why")
		Corruption.resolve(dice, g, "twist")
		eq(g.perk, id, "a Twist leaves the power")
		check(not LootFilter._may_take(PlayerProgress.new(), g), "the loot filter never takes it")
		g.implicit = Tuning.IMPLICITS.keys()[0]
		check(g.base_name().begins_with(BossMythics.piece_name(id)), "ascended, it keeps its own name")


func test_saves() -> void:
	var pr := PlayerProgress.new()
	for id in BossMythics.ROWS:
		pr.inventory.add_gear(_piece(id))
	pr.mythics_found = {&"bm_breakwater": true}
	pr.mythic_misses = {LEV: 4}
	pr.mythic_marks = {LEV: &"bm_three_wells"}
	var back := SaveService.from_dict(JSON.parse_string(JSON.stringify(SaveService.to_dict(pr))))
	eq(back.inventory.gear.map(func(g): return g.perk), BossMythics.ROWS.keys(), "every piece keeps its power")
	eq(back.mythics_found, {&"bm_breakwater": true})
	eq(back.mythic_misses, {LEV: 4})
	eq(back.mythic_marks, {LEV: &"bm_three_wells"})
	var old := SaveService.to_dict(PlayerProgress.new())
	old.erase("mythics")
	var p2 := SaveService.from_dict(JSON.parse_string(JSON.stringify(old)))
	check(p2 != null and p2.mythics_found.is_empty() and p2.mythic_misses.is_empty() and p2.mythic_marks.is_empty(), "an older save loads with none")
	check(not BossMythics.valid(true, "Longblade", &"bm_three_wells"), "a power loads on its own family only")


# --- The drop ----------------------------------------------------------------------------------

func test_odds() -> void:
	var pr := PlayerProgress.new()
	eq(BossMythics.chance(pr, LEV, Enums.Mode.NORMAL, true), 0.0, "Normal never")
	_near01(BossMythics.chance(pr, LEV, HARD), 0.03)
	_near01(BossMythics.chance(pr, LEV, HARD, true), 0.045)
	_near01(BossMythics.chance(pr, LEV, Enums.Mode.NIGHTMARE, false, true), 0.04, "a Warden at half")
	pr.mythic_misses[LEV] = 5
	_near01(BossMythics.chance(pr, LEV, HARD), 0.08, "+1% a miss")
	_near01(BossMythics.chance(pr, LEV, Enums.Mode.NIGHTMARE, false, true), 0.065, "+0.5% a miss in a Fault")
	eq(BossMythics.chance(pr, &"nobody", HARD), 0.0)


func test_no_repeats_until_all_are_found_but_the_mark_may() -> void:
	var pr := PlayerProgress.new()
	pr.mythic_misses[LEV] = 200   # certain
	for i in 6:
		pr.mythic_misses[LEV] = 200
		check(BossMythics.roll(dice, pr, LEV, HARD) != &"", "a piece")
		eq(pr.mythics_found.size(), i + 1, "a new one each time")
		eq(pr.mythic_misses[LEV], 0, "and the misses start again")
	eq(BossMythics.found_of(pr, LEV), 6)
	pr.mythics_found = {&"bm_high_dry": true}
	for i in 60:
		check(BossMythics.pick(dice, pr, LEV) != &"bm_high_dry", "not one you have")
	BossMythics.toggle_mark(pr, &"bm_high_dry")
	var hits := 0
	for i in 2000:
		hits += 1 if BossMythics.pick(dice, pr, LEV) == &"bm_high_dry" else 0
	check(absf(hits / 2000.0 - 0.5) < 0.05, "marked, it comes 5 times in 10 beside five others (%d)" % hits)
	BossMythics.toggle_mark(pr, &"bm_high_dry")
	check(pr.mythic_marks.is_empty(), "the mark comes off")


func test_a_miss_counts() -> void:
	var pr := PlayerProgress.new()
	var kills := 0
	while BossMythics.roll(dice, pr, LEV, HARD) == &"":
		kills += 1
		eq(pr.mythic_misses[LEV], kills)
	check(kills < 98, "it comes in the end")


# --- The powers -------------------------------------------------------------------------------

func test_ninth_wave() -> void:
	var p := _player([&"bm_ninth_wave"])
	var e := _foe(Vector3(0, 0, -2))
	var far := _foe(Vector3(0, 0, -7))
	var out := _foe(Vector3(0, 0, -14))
	_blow(p, e, true)
	_lost(e)
	eq(p.myth.wave, 0, "nothing stored, nothing sent")
	p.barrier = 0.0
	for i in 3:
		p.receive({"damage": 1, "crit": false, "blocked": false}, e)
	eq(p.myth.wave, 3, "a blow taken counts one")
	p.guarding = true
	p.receive({"damage": 5, "crit": false, "blocked": false, "guardable": true}, e)
	p.guarding = false
	eq(p.myth.wave, 4, "a guarded one counts one")
	p._parry_reward(e, FAR)
	eq(p.myth.wave, 7, "a parry three")
	p.myth.taken()
	p.receive({"damage": 1, "crit": false, "blocked": false, "dot": true}, e)
	eq(p.myth.wave, 8, "damage over time none")
	p.myth.parried()
	eq(p.myth.wave, 9, "and no more than nine")
	p.barrier = 0.0
	_lost(e)
	_blow(p, e)
	eq(p.myth.wave, 9, "a plain blow keeps it")
	_lost(e)
	var hit := _blow(p, e, true)
	eq(p.myth.wave, 0, "a finisher spends it")
	_near(_lost(far), hit * 1.5, "the ring does 150%")
	_near(_lost(e), hit * 2.5, "on the one you struck too")
	eq(_lost(out), 0.0, "and nothing past 8 m")
	check(far.statuses.has(Enums.Status.CHILL) and not out.statuses.has(Enums.Status.CHILL), "it Chills")
	_near(p.barrier, p.max_hp * 0.04, "2% ward for each of two")


func test_breakwater() -> void:
	var p := _player([&"bm_breakwater"])
	var e := _foe(Vector3(0, 0, -2))
	var out := _foe(Vector3(0, 0, -7))
	p.barrier = 0.0
	p.gain_barrier(p.max_hp * 0.10)
	p.receive({"damage": roundi(p.max_hp * 0.06), "crit": false, "blocked": false}, e)
	eq(_lost(e), 0.0, "a ward that holds does nothing")
	p.receive({"damage": roundi(p.max_hp * 0.06), "crit": false, "blocked": false}, e)
	_near(_lost(e), p.stats.strength * 0.30 * 10.0, "30% of STR for each 1% it was worth whole")
	eq(_lost(out), 0.0)
	check(e.statuses.has(Enums.Status.EXPOSED), "and Exposes")
	p.gain_barrier(p.max_hp * 0.10)
	p.spend_ward(p.max_hp * 0.05)
	p.receive({"damage": roundi(p.max_hp * 0.07), "crit": false, "blocked": false}, e)
	_near(_lost(e), p.stats.strength * 0.30 * 5.0 * e.statuses.taken_mult(), "what you spent is no longer in it")


func test_three_wells() -> void:
	var p := _player([&"bm_three_wells"])
	var e := _foe(Vector3(0, 0, -2))
	var other := _foe(Vector3(6, 0, 0))
	_blow(p, e, true)
	_lost(e)
	for i in 4:
		_blow(p, e, false, true)
	eq(p.myth.of(MythicPlay.WELLS).size(), 3, "three at most")
	p._start_swing(0.1)
	p._charged_blow = true
	p.weapon_strike(e, 1.0, false)
	p.weapon_strike(other, 1.0, false)
	p._charged_blow = false
	check(p.myth.of(MythicPlay.WELLS).all(func(s): return not s.covers(other)), "one well a blow, under the first it strikes")
	_lost(e)
	_lost(other)
	var hit := _blow(p, other, true)
	_near(_lost(e), hit * 0.45 * 3, "a finisher anywhere brings a spear out of each")
	_near(_lost(other), hit, "only on the wells")
	p.myth.tick(10.1)
	check(p.myth.spots.is_empty(), "they last 10 s")


func test_safe_tiles() -> void:
	var p := _player([&"bm_safe_tiles"])
	var e := _foe(Vector3(0, 0, -2))
	p.myth.charge_swung()
	var tiles := p.myth.of(MythicPlay.TILES)
	eq(tiles.size(), 3, "three tiles")
	_lost(e)
	_near(_blow(p, e), _lost(e), "a blow from between them is only a blow")
	p.global_position = tiles[0].global_position
	var hit := _blow(p, e)
	_near(_lost(e), hit * 1.9, "from a tile, 90% more as lightning")
	check(e.statuses.has(Enums.Status.SHOCK), "it Shocks")
	eq(p.myth.of(MythicPlay.TILES).size(), 2, "and the tile goes out")
	hit = _blow(p, e)
	_near(_lost(e), hit, "once")
	p.myth.charge_swung()
	eq(p.myth.of(MythicPlay.TILES).size(), 3, "a new charge lights three again, not six")


func test_high_and_dry() -> void:
	var p := _player([&"bm_high_dry"])
	var e := _foe(Vector3(0, 0, -6))
	_shot(p, e, 4)
	check(p.myth.spots.is_empty(), "the fourth shot is plain")
	eq(p.myth.hit_bonus(e), 0.0)
	_shot(p, e, 5)
	eq(p.myth.of(MythicPlay.BRINE).size(), 1, "the fifth leaves a pool")
	eq(p.myth.hit_bonus(e), 0.15, "+15% in it")
	e.global_position += Vector3(6, 0, 0)
	eq(p.myth.hit_bonus(e), 0.0, "none outside")


func test_spout_brood() -> void:
	var p := _player([&"bm_spout_brood"])
	var e := _foe(Vector3(0, 0, -6))
	var at := FAR + Vector3(0, 0, -3)
	p.myth.shell_landed(at, 3.0, {"charged": false, "seen": {}})
	p.myth.shell_landed(at, 3.0, {"charged": true, "seen": {1: true}})
	check(p.myth.spots.is_empty(), "only a charged shell on open floor")
	p.myth.shell_landed(at, 3.0, {"charged": true, "seen": {}})
	eq(p.myth.of(MythicPlay.PUPS).size(), 1)
	var weak := _foe(Vector3(0, 0, -4))
	weak.hp = 1.0
	_shot(p, weak, 1, true)
	eq(p.myth.of(MythicPlay.PUPS).size(), 2, "a kill leaves one")
	_lost(e)
	p.myth.tick(0.1)
	p.myth.shell_landed(at, 3.0, {"charged": true, "seen": {1: true}})
	check(p.myth.of(MythicPlay.PUPS).is_empty(), "a charged shell on a pup bursts them all")
	var near := [Vector3(0, 0, -3), Vector3(0, 0, -4)].filter(func(v): return (FAR + v).distance_to(e.global_position) <= 3.0 + e.hit_radius()).size()
	_near(_lost(e), p.myth.shell(e) * Tuning.CHARGE_MULT * 0.9 * near, "each for 90%% of it (%d in reach)" % near)
	check(near > 0, "the foe stood in one")


func test_a_pup_spits() -> void:
	var p := _player([&"bm_spout_brood"])
	var e := _foe(Vector3(0, 0, -6))
	p.myth.shell_landed(FAR + Vector3(0, 0, -3), 3.0, {"charged": true, "seen": {}})
	p.myth.tick(0.7)
	var shots := tree.root.find_children("*", "Projectile", true, false)
	check(not shots.is_empty(), "a pup spits at the nearest enemy")
	for s in shots:
		own(s)
		s.on_hit.call(e)
	_near(_lost(e), p.myth.shell(e) * 0.25, "for 25% of a plain shell")


## Rule 2: what a power makes sets nothing off.
func test_powers_set_nothing_off() -> void:
	var p := _player([&"bm_ninth_wave", &"bm_three_wells"])
	var e := _foe(Vector3(0, 0, -2))
	_blow(p, e, false, true)
	p.myth.wave = 9
	var n := {"hit": 0, "fired": {}}
	p.weapon_hit.connect(func(_a, _b, _c): n.hit += 1)
	p.build.fired.connect(func(t, _ctx): n.fired[t] = int(n.fired.get(t, 0)) + 1)
	_lost(e)
	var hit := _blow(p, e, true)
	check(_lost(e) > hit * 2.0, "the ring and the spear both hit")
	eq(n.hit, 1, "yet only the blow is a weapon hit")
	for t in [BuildEvents.HIT, BuildEvents.FINISHER]:
		eq(int(n.fired.get(t, 0)), 1, "%s fires for the blow alone" % t)
	check(not n.fired.has(BuildEvents.STATUS), "and the Chill is no status of yours to build on")


func test_swapping_the_weapon_clears_the_floor() -> void:
	var p := _player([&"bm_three_wells"])
	_blow(p, _foe(Vector3(0, 0, -2)), false, true)
	eq(p.myth.spots.size(), 1)
	var sword := GearItem.of_weapon(SliceContent.weapon("Longblade"))
	p.progress.inventory.add_gear(sword)
	p.progress.equipment.weapon = sword
	p._swing_cd = 0.0
	check(p.equip_weapon(sword), "the sword is in hand")
	p.myth.tick(0.1)
	check(p.myth.spots.is_empty(), "the wells go with the spear")


func test_the_compendium_marks() -> void:
	var pr := PlayerProgress.new()
	var c := Compendium.context(pr)
	var rows := CompendiumPages.mythic_entries(c)
	eq(rows.size(), BossMythics.ROWS.size() + 1, "how they drop, and a page a piece")
	rows[3].action.call()
	eq(pr.mythic_marks.size(), 1)
	check(CompendiumPages.mythic_entries(c)[3].tag.contains("MARKED"), "and the row says so")
