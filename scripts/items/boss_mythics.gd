class_name BossMythics
extends RefCounted
## Step 735 (docs/PLAN-boss-mythics.md): Mythic gear only one boss drops. Each piece is an existing family with a fixed power of its own in
## place of the rolled perk, so a piece IS a boss Mythic when `GearItem.perk` is an id from ROWS: nothing else is saved on it. The ids are
## in no perk pool, which keeps them out of shops, rerolls, caches and ordinary loot; TestArena._boss_mythic is the one place that makes them.
## What the powers do in a fight is MythicPlay (`pc.myth`). Numbers: Tuning.BOSS_MYTHIC, BOSS_MYTHIC_DROP.

const ROWS := {
	&"bm_ninth_wave": {"boss": &"spire_leviathan", "family": "Tide Mail", "weapon": false, "name": "Hull of the Ninth Wave", "power": "Ninth Wave"},
	&"bm_breakwater": {"boss": &"spire_leviathan", "family": "Bulwark Board", "weapon": false, "name": "Breakwater Rig", "power": "Breakwater"},
	&"bm_three_wells": {"boss": &"spire_leviathan", "family": "Spear", "weapon": true, "name": "Wellpiercer", "power": "Three Wells"},
	&"bm_safe_tiles": {"boss": &"spire_leviathan", "family": "Greatblade", "weapon": true, "name": "Stormglass", "power": "Safe Tiles"},
	&"bm_high_dry": {"boss": &"spire_leviathan", "family": "Handcannon", "weapon": true, "name": "Brinelock", "power": "High and Dry"},
	&"bm_spout_brood": {"boss": &"spire_leviathan", "family": "Lobber", "weapon": true, "name": "Spoutmother", "power": "Spout Brood"},
	&"bm_borrowed_sac": {"boss": &"gloam_matriarch", "family": "Gloam Shroud", "weapon": false, "name": "Venomback Shroud", "power": "Borrowed Sac"},
	&"bm_lily_pads": {"boss": &"gloam_matriarch", "family": "Catalyst Board", "weapon": false, "name": "Lilypad Harness", "power": "Lily Pads"},
	&"bm_egg_clutch": {"boss": &"gloam_matriarch", "family": "Twinblades", "weapon": true, "name": "Clutchfangs", "power": "Egg Clutch"},
	&"bm_lash": {"boss": &"gloam_matriarch", "family": "Flail", "weapon": true, "name": "The Long Tongue", "power": "Lash"},
	&"bm_venom_weave": {"boss": &"gloam_matriarch", "family": "Scattergun", "weapon": true, "name": "Rainspitter", "power": "Venom Weave"},
	&"bm_spreading_gloom": {"boss": &"gloam_matriarch", "family": "Talons", "weapon": true, "name": "Gloomtrail Claws", "power": "Spreading Gloom"},
	&"bm_red_heat": {"boss": &"specimen_zero", "family": "Cinder Coat", "weapon": false, "name": "Containment Coat", "power": "Red Heat"},
	&"bm_locked_on": {"boss": &"specimen_zero", "family": "Longsight Board", "weapon": false, "name": "Emitter Array", "power": "Locked On"},
	&"bm_left_in": {"boss": &"specimen_zero", "family": "Lance", "weapon": true, "name": "Specimen Arm", "power": "Left In"},
	&"bm_prisms": {"boss": &"specimen_zero", "family": "Rifle", "weapon": true, "name": "Prismlock", "power": "Prisms"},
	&"bm_sweep": {"boss": &"specimen_zero", "family": "Burner", "weapon": true, "name": "The Clock Hand", "power": "Sweep"},
	&"bm_off_leash": {"boss": &"specimen_zero", "family": "Gauntlets", "weapon": true, "name": "Patient Hands", "power": "Off the Leash"},
}
const BOSS_NAMES := {&"spire_leviathan": "Spire Leviathan", &"gloam_matriarch": "Gloam Matriarch", &"specimen_zero": "Specimen Zero"}


static func has(id: StringName) -> bool:
	return ROWS.has(id)


static func is_on(g: GearItem) -> bool:
	return g != null and has(g.perk)


## A saved id this piece can carry.
static func valid(is_weapon: bool, family: String, id: StringName) -> bool:
	return has(id) and ROWS[id].weapon == is_weapon and ROWS[id].family == family


static func piece_name(id: StringName) -> String:
	return ROWS[id].name


static func display_name(id: StringName) -> String:
	return ROWS[id].power if has(id) else ""


static func value(id: StringName, key: String = "v") -> float:
	return float(Tuning.BOSS_MYTHIC.get(id, {}).get(key, 0.0))


static func describe(id: StringName) -> String:
	var n := func(key: String) -> String: return str(snappedf(value(id, key), 0.1)).trim_suffix(".0")
	var pct := func(key: String) -> String: return str(snappedf(value(id, key) * 100.0, 0.1)).trim_suffix(".0") + "%"
	match id:
		&"bm_ninth_wave":
			return "Every blow you take or guard counts one, a parry %s. At %s, your next big blow (a finisher, a charged blow or spell, a gun's every %dth shot) sends out an %s m ring of water for %s of it, which Chills. Each enemy it hits wards you for %s of your HP, %s at most." % [
				n.call("parry"), n.call("need"), Tuning.BOSS_MYTHIC_SHOT, n.call("radius"), pct.call("v"), pct.call("ward"), pct.call("cap")]
		&"bm_breakwater":
			return "When a blow breaks your ward, the ward bursts %s m round you, for %s of your STR for each 1%% of your HP it was worth when whole. What it hits is Exposed for %s s." % [
				n.call("radius"), pct.call("v"), n.call("secs")]
		&"bm_three_wells":
			return "A charged thrust opens a well on the floor under the enemy (%s s, %s at most). Each finisher you land, wherever you land it, sends a spear of water up out of every well for %s of it." % [
				n.call("secs"), n.call("most"), pct.call("v")]
		&"bm_safe_tiles":
			return "A charged blow lights %s tiles round you for %s s. A blow you land from a lit tile calls lightning on the enemy for %s of it, Shocks it, and puts that tile out." % [
				n.call("most"), n.call("secs"), pct.call("v")]
		&"bm_high_dry":
			return "Every %sth shot is brine: where it hits, it leaves a %s m pool for %s s. An enemy in the pool takes +%s from your shots." % [
				n.call("every"), n.call("radius"), n.call("secs"), pct.call("v")]
		&"bm_spout_brood":
			return "A kill, or a charged shell that lands on open floor, leaves a spout pup of your own (%s s, %s at most). It spits at the nearest enemy for %s of a plain shell. A charged shell on a pup bursts them all, each for %s of that shell." % [
				n.call("secs"), n.call("most"), pct.call("v"), pct.call("burst")]
		&"bm_borrowed_sac":
			return "Your Poison fills a sac on your back. Once it has taken %s, the next blow worth over %s of your HP is cut by %s and the sac bursts: everything within %s m is Poisoned at full strength." % [
				n.call("need"), pct.call("over"), pct.call("v"), n.call("radius")]
		&"bm_lily_pads":
			return "A reaction of yours leaves a lily pad at the enemy's feet, on your side (%s s, %s at most). While you stand on a pad, damage over time can't touch you and your reactions deal %s more." % [
				n.call("secs"), n.call("most"), pct.call("v")]
		&"bm_egg_clutch":
			return "Each finisher lays an egg on the enemy (%s s, %s at most). A charged blow on it, or its death, hatches them all at once: each bursts %s m wide for %s of that blow, and Poisons." % [
				n.call("secs"), n.call("most"), n.call("radius"), pct.call("v")]
		&"bm_lash":
			return "A charged blow lashes out %s m in a line, for %s of it past your reach, and drags what it catches to your feet. A boss or an Elite stays put and you are pulled to it. Your next finisher within %s s hits %s harder." % [
				n.call("reach"), pct.call("hit"), n.call("secs"), pct.call("v")]
		&"bm_venom_weave":
			return "Your shots take turns. One is the usual cone. The next goes out as %s drops all round you: an enemy takes one, for %s of a whole shot, and it Poisons." % [n.call("drops"), pct.call("v")]
		&"bm_spreading_gloom":
			var rates: Array = Tuning.BOSS_MYTHIC[id].rates
			return "A finisher leaves a pool of gloom under the enemy (%s m, %s s, %s at most). Pools that touch join, and hurt more: %d%% of the finisher a second for one, %d%% for %s." % [
				n.call("radius"), n.call("secs"), n.call("most"), roundi(rates[0] * 100), roundi(rates[-1] * 100), n.call("most")]
		&"bm_red_heat":
			return "Each Burn you cause heats the coat. At %s you run hot for %s s: +%s damage dealt, +%s taken. Raise your guard to vent it early: %s m of coolant all round for %s of your STR, which Chills, and can react with the Burn." % [
				n.call("need"), n.call("secs"), pct.call("v"), pct.call("taken"), n.call("radius"), pct.call("vent")]
		&"bm_locked_on":
			return "Aim a gun at an enemy for %s s to lock an emitter on it (%s s), %s at most, on one enemy or several. Your next charged shot fires them all too, wherever it goes: each does %s of it." % [
				n.call("lock"), n.call("secs"), n.call("most"), pct.call("v")]
		&"bm_left_in":
			return "A charged thrust leaves the lance's tip in the enemy for %s s, one at a time. It stores %s of the damage your blows do there, then bursts for all of it, %s m wide." % [
				n.call("secs"), pct.call("v"), n.call("radius")]
		&"bm_prisms":
			return "A charged shot hangs a prism where it hits (%s s, %s at most). A shot that reaches an enemy past a prism splits there: on to the two nearest others for %s of it, walls or no walls, or back into a lone enemy for %s." % [
				n.call("secs"), n.call("most"), pct.call("v"), pct.call("lone")]
		&"bm_sweep":
			return "Keep fire held for %s s and the spray narrows to a beam %s m long, for %s more than the spray. You turn slowly while it burns. Letting go vents: %s s without fire, and a %s m scald round you for %s of a shot." % [
				n.call("hold"), n.call("reach"), pct.call("v"), n.call("vent"), n.call("radius"), pct.call("scald")]
		&"bm_off_leash":
			return "Each punch that lands makes you %s faster, up to %s. At the top, each finisher leaves a puddle that Shocks (%s m, %s s) for %s of it a second. A blow that gets through your guard, or %s s without a punch, puts you back to the start." % [
				pct.call("v"), pct.call("cap"), n.call("radius"), n.call("secs"), pct.call("puddle"), n.call("gap")]
	return ""


# --- Who drops what --------------------------------------------------------------------------------------

static func bosses() -> Array:
	var out: Array = []
	for id in ROWS:
		if not out.has(ROWS[id].boss):
			out.append(ROWS[id].boss)
	return out


static func of_boss(boss: StringName) -> Array:
	return ROWS.keys().filter(func(id): return ROWS[id].boss == boss)


static func found_of(p: PlayerProgress, boss: StringName) -> int:
	return of_boss(boss).filter(func(id): return p.mythics_found.has(id)).size()


## The chance one kill of `boss` drops a piece. `part`: its breakable part was broken. `fault`: it was a Fault's Warden.
static func chance(p: PlayerProgress, boss: StringName, mode: Enums.Mode, part := false, fault := false) -> float:
	var t := Tuning.BOSS_MYTHIC_DROP
	var c := float(t.chance[int(mode)])
	if c <= 0.0 or of_boss(boss).is_empty():
		return 0.0
	c = c * (float(t.part) if part else 1.0) + float(t.miss) * int(p.mythic_misses.get(boss, 0))
	return minf(c * (float(t.fault) if fault else 1.0), 1.0)


## Which piece: one you have not found while there is one, or the one you marked (that one can repeat).
static func pick(rng: RandomNumberGenerator, p: PlayerProgress, boss: StringName) -> StringName:
	var all := of_boss(boss)
	var mark: StringName = p.mythic_marks.get(boss, &"")
	var pool := all.filter(func(id): return not p.mythics_found.has(id))
	if pool.is_empty():
		pool = all
	elif all.has(mark) and not pool.has(mark):
		pool.append(mark)
	var weight := func(id) -> int: return int(Tuning.BOSS_MYTHIC_DROP.mark) if id == mark else 1
	var r := rng.randi() % int(pool.reduce(func(n, id): return n + weight.call(id), 0))
	for id in pool:
		r -= weight.call(id)
		if r < 0:
			return id
	return pool[0]


## Rolls a kill: the piece it drops (now found), or &"". A miss raises this boss's next chance.
static func roll(rng: RandomNumberGenerator, p: PlayerProgress, boss: StringName, mode: Enums.Mode, part := false, fault := false) -> StringName:
	var c := chance(p, boss, mode, part, fault)
	if c <= 0.0:
		return &""
	if rng.randf() >= c:
		p.mythic_misses[boss] = int(p.mythic_misses.get(boss, 0)) + 1
		return &""
	var id := pick(rng, p, boss)
	p.mythics_found[id] = true
	p.mythic_misses[boss] = 0
	return id


## Marks `id` as the one you hunt from its boss, or takes the mark off it again.
static func toggle_mark(p: PlayerProgress, id: StringName) -> void:
	var boss: StringName = ROWS[id].boss
	if p.mythic_marks.get(boss, &"") == id:
		p.mythic_marks.erase(boss)
	else:
		p.mythic_marks[boss] = id


## Always Mythic, at the grade the kill's level and mode give.
static func roll_drop(rng: RandomNumberGenerator, level: int, mode: Enums.Mode, overload: int) -> Dictionary:
	var rarity := Enums.Rarity.MYTHIC
	return {"rarity": rarity, "grade": LootRoller.grade_for(rng, level, mode, overload), "prime": rng.randf() < Tuning.PRIME_CHANCE[mode],
		"chip_slots": LootRoller.chip_slots(rng, rarity), "stat_roll": LootRoller.stat_roll(rng, rarity), "affixes": Tuning.AFFIX_COUNT[rarity]}


## A finished piece from a drop roll. The power goes on last: finish_gear rolls a perk of its own.
static func make(rng: RandomNumberGenerator, id: StringName, drop: Dictionary) -> GearItem:
	var row: Dictionary = ROWS[id]
	var g := GearItem.of_weapon(SliceContent.weapon(row.family, drop.grade)) if row.weapon else GearItem.of_armor(SliceContent.armor(row.family, drop.grade))
	g = LootFactory.finish_gear(rng, g, drop)
	g.perk = id
	return g


# --- Take it home (step 741, decision D1) ------------------------------------------------------------------
# Beat its boss with the piece on you and it rises to that mode's best grade. What you can't wear yet waits in
# PlayerProgress.mythic_rises (piece id -> the grade it is owed) and comes as soon as you can.

## The grade a kill in `mode` raises a boss's own pieces to, or -1 (Normal).
static func home_grade(mode: Enums.Mode, overload := 0) -> int:
	if mode == Enums.Mode.NORMAL:
		return -1
	return Enums.Grade.OMEGA if mode == Enums.Mode.NIGHTMARE and overload >= Tuning.BOSS_MYTHIC_OMEGA else int(Tuning.MODE_TOP_GRADE[mode])


static func worn(p: PlayerProgress) -> Array:
	return [p.equipment.weapon, p.equipment.core, p.equipment.board].filter(func(g): return is_on(g))


## `boss` fell with you wearing some of its pieces: each below the mode's grade is owed it. `settle` pays.
static func owe(p: PlayerProgress, boss: StringName, mode: Enums.Mode, overload := 0) -> void:
	var to := home_grade(mode, overload)
	for g: GearItem in worn(p):
		if ROWS[g.perk].boss == boss and int(g.grade()) < to:
			p.mythic_rises[g.perk] = maxi(to, int(p.mythic_rises.get(g.perk, 0)))


## Raises what you wear as far as it is owed and you can wear. Returns the pieces that rose.
static func settle(p: PlayerProgress) -> Array:
	var out: Array = []
	for g: GearItem in worn(p):
		var to := int(p.mythic_rises.get(g.perk, -1))
		var best := int(g.grade())
		while best < to and wearable(p, g, best + 1):
			best += 1
		if best > int(g.grade()):
			raise(g, best)
			out.append(g)
		if best >= to:
			p.mythic_rises.erase(g.perk)
	return out


## Could you wear this piece at `grade`?
static func wearable(p: PlayerProgress, g: GearItem, grade: int) -> bool:
	return Equipment.blocker(_base(g, grade), p) == ""


static func _base(g: GearItem, grade: int) -> GearItem:
	return GearItem.of_weapon(SliceContent.weapon(g.weapon.family, grade)) if g.is_weapon() else GearItem.of_armor(SliceContent.armor(g.armor.family, grade))


## The same piece at a higher grade: its roll, perks, chips, layers and levels stay, and each affix keeps its roll quality at the new size.
static func raise(g: GearItem, grade: int) -> void:
	var was := int(g.grade())
	var at := _base(g, grade)
	g.weapon = at.weapon
	g.armor = at.armor
	for a: Dictionary in g.affixes:
		match String(a.kind):
			"pct":
				a.value = snappedf(float(a.value) * Tuning.AFFIX_PCT_GRADE_MULT[grade] / Tuning.AFFIX_PCT_GRADE_MULT[was], 0.001)
			"res":
				a.value = roundf(float(a.value) * Tuning.ARMOR_GRADE_MULT[grade] / Tuning.ARMOR_GRADE_MULT[was])
			"crit":
				a.value = float(a.value) * (1.0 + grade * 0.25) / (1.0 + was * 0.25)
	if g.pure:
		for i in g.affixes.size():
			g.affixes[i] = PureCut.topped(g.affixes[i], grade)


## What the card and the collection page say about it ("" = nothing owed).
static func owed_text(p: PlayerProgress, id: StringName) -> String:
	if not p.mythic_rises.has(id):
		return ""
	return "Owed: it rises to %s as soon as you wear it and can use it at that grade." % Enums.GRADE_NAMES[int(p.mythic_rises[id])]


## "Hard Delta, Very Hard Epsilon, Nightmare Zeta, Overload 5 and up Omega".
static func home_text() -> String:
	var out: Array = []
	for mode in range(Enums.Mode.NORMAL + 1, Enums.Mode.size()):
		out.append("%s %s" % [Enums.MODE_NAMES[mode], Enums.GRADE_NAMES[home_grade(mode)]])
	return ", ".join(out) + ", Overload %d and up Omega" % Tuning.BOSS_MYTHIC_OMEGA
