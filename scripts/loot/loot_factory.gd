class_name LootFactory
## Turns a LootRoller drop roll ({rarity, grade, prime, chip_slots, stat_roll, affixes})
## into a real item (GDD 07): a weapon, an armor piece, a chip or a disk.
## Returns {"type": "gear"|"chip"|"disk", "item": GearItem|ChipDef|DiskDef, "name": String, "color": Color}

const RARITY_COLORS := [Color(0.92, 0.92, 0.92), Color(0.35, 0.6, 1.0), Color(0.7, 0.35, 1.0),
	Color(1.0, 0.6, 0.15), Color(1.0, 0.2, 0.2)]


## `lean`: an affinity enemy's element (GDD 17 B). Its gear drops carry that resistance and its
## resistance chips lean to it, so the game hands you the answer to what's been hurting you.
## `armor`: family -> weight (ArmorPool.weights); empty is an even pick of the first six.
static func make(rng: RandomNumberGenerator, drop: Dictionary, mode: Enums.Mode,
		lean: Enums.Element = Enums.Element.NEUTRAL, lab: bool = false, armor: Dictionary = {}, want := "", family := "") -> Dictionary:
	match _pick_kind(rng) if want == "" else _gear_kind(rng, want):
		"weapon":
			var fams := SliceContent.FAMILIES
			var fam: String = family if family in fams else String(fams[rng.randi() % fams.size()])
			return _gear(rng, GearItem.of_weapon(SliceContent.weapon(fam, drop.grade)), drop, lean, mode)
		"armor":
			var fam := ArmorPool.pick(rng, armor)
			return _gear(rng, GearItem.of_armor(SliceContent.armor(fam, drop.grade)), drop, lean, mode)
		"chip":
			var c := random_chip(rng, mode, lean, lab)
			return {"type": "chip", "item": c, "name": c.display_name(), "color": Color(0.4, 1.0, 0.8)}
		_:
			var r := rng.randf()
			var id: StringName = &"hp_disk_a" if r < 0.6 else (&"mp_disk_a" if r < 0.9 else &"cure_disk")
			var d := SliceContent.disk(id)
			return {"type": "disk", "item": d, "name": d.display_name, "color": Color(0.5, 1.0, 0.5)}


## Step 720: `want` is "gear" (a weapon or armor, never a disk or a chip: what an event promises), "weapon" or "armor".
static func _gear_kind(rng: RandomNumberGenerator, want: String) -> String:
	if want != "gear":
		return want
	var w: float = Tuning.DROP_KIND_WEIGHTS.weapon
	return "weapon" if rng.randf() * (w + Tuning.DROP_KIND_WEIGHTS.armor) < w else "armor"


static func _pick_kind(rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for k in Tuning.DROP_KIND_WEIGHTS:
		total += Tuning.DROP_KIND_WEIGHTS[k]
	var r := rng.randf() * total
	for k in Tuning.DROP_KIND_WEIGHTS:
		r -= Tuning.DROP_KIND_WEIGHTS[k]
		if r < 0.0:
			return k
	return "weapon"


static func _gear(rng: RandomNumberGenerator, g: GearItem, drop: Dictionary,
		lean: Enums.Element = Enums.Element.NEUTRAL, mode: Enums.Mode = Enums.Mode.NORMAL) -> Dictionary:
	g.rarity = drop.rarity
	g.stat_roll = drop.stat_roll
	g.prime = drop.prime and g.is_weapon()
	g.set_chip_slots(drop.chip_slots)
	for i in drop.affixes:
		g.affixes.append(roll_affix(rng, g.grade(), _lean_stats(g), _lean_res(g)))
	if not g.is_weapon():
		g.perk = ArmorPerks.roll(rng, g.armor.family)   # step 129: every dropped armor piece has a perk
		g.spell = SpellGrants.roll(rng, g.armor.family)   # step 155: some grant a utility spell
	else:
		g.perk = WeaponPerks.roll(rng, g.weapon.family)   # step 154: so does every dropped weapon
		if g.rarity >= Enums.Rarity.EPIC and rng.randf() < Tuning.MASTERY_SECOND_CHANCE:
			g.mastery.append(&"")   # rarely a second mastery slot
	if rng.randf() < Tuning.GLASS_PERK_CHANCE[mode]:   # step 169 (B11): Hard and up, a glass perk instead
		g.perk = GlassPerks.roll(rng, g.is_weapon())
	if g.rarity == Enums.Rarity.MYTHIC:   # step 405 (GDD 07 "3 + 1 unique")
		g.unique = Implicits.roll_unique(rng, g)
	if lean != Enums.Element.NEUTRAL and rng.randf() < Affinity.LEAN_GEAR:
		lean_affix(rng, g, lean)
	SocketMods.roll(rng, g)   # step 515: Zeta and Omega only
	return {"type": "gear", "item": g, "name": g.full_name(), "color": RARITY_COLORS[g.rarity]}


## Step 128: the stats an armor family's affixes lean to (none for weapons).
static func _lean_stats(g: GearItem) -> Array:
	return [] if g.is_weapon() else SliceContent.ARMOR_LEAN.get(g.armor.family, [])


## Public lean helpers (the Forge reroll uses the same family lean as a drop).
static func lean_stats_for(g: GearItem) -> Array:
	return _lean_stats(g)


static func lean_res_for(g: GearItem) -> int:
	return _lean_res(g)


## Step 165: finishes a bare piece of gear as a drop of `drop` would (perk, affixes, slots).
static func finish_gear(rng: RandomNumberGenerator, g: GearItem, drop: Dictionary) -> GearItem:
	return _gear(rng, g, drop)["item"]


## Step 128: the element an armor family resists (NEUTRAL, 0, when it has none).
static func _lean_res(g: GearItem) -> int:
	if g.is_weapon():
		return 0
	for e in range(1, g.armor.base.resistances.size()):
		if g.armor.base.resistances[e] > 0.0:
			return e
	return 0


## One bonus affix: a stat share (60%), a resistance (30%) or crit (10%), scaled by grade. Armor passes
## its family's lean: a stat or resistance affix then favours it (Tuning.AFFIX_FAMILY_LEAN).
static func roll_affix(rng: RandomNumberGenerator, grade: int, lean_stats: Array = [], lean_res: int = 0) -> Dictionary:
	var scale: float = Tuning.ARMOR_GRADE_MULT[grade] * rng.randf_range(Tuning.AFFIX_ROLL[0], Tuning.AFFIX_ROLL[1])
	var pscale: float = Tuning.AFFIX_PCT_GRADE_MULT[grade] * (scale / Tuning.ARMOR_GRADE_MULT[grade])   # same roll quality
	var r := rng.randf()
	if r < 0.6:
		var stat: int = rng.randi() % Enums.Stat.size()
		if not lean_stats.is_empty() and rng.randf() < Tuning.AFFIX_FAMILY_LEAN:
			stat = lean_stats[rng.randi() % lean_stats.size()]
		# Step 152 (GDD 22): a share of that stat, not a flat number, so it scales with the build.
		var base: float = Tuning.AFFIX_PCT_BASE.hp if stat <= Enums.Stat.MP else Tuning.AFFIX_PCT_BASE.stat
		return {"kind": "pct", "key": stat, "value": snappedf(base * pscale, 0.001)}
	if r < 0.9:
		var key := 1 + rng.randi() % 5
		if lean_res > 0 and rng.randf() < Tuning.AFFIX_FAMILY_LEAN:
			key = lean_res
		return {"kind": "res", "key": key, "value": roundf(Tuning.AFFIX_STAT_BASE.res * scale)}
	return {"kind": "crit", "key": 0, "value": Tuning.AFFIX_STAT_BASE.crit * (1.0 + grade * 0.25)}


## A new affix for `g`: its family's lean, and always top size on a Pure-cut piece (step 418).
static func affix_for(rng: RandomNumberGenerator, g: GearItem) -> Dictionary:
	var a := roll_affix(rng, g.grade(), _lean_stats(g), _lean_res(g))
	return PureCut.topped(a, g.grade()) if g.pure else a


## Makes sure gear resists `elem`: its first resistance affix turns to it, or (with none) it gains
## one, worth what a rolled resistance affix of its grade would be.
static func lean_affix(rng: RandomNumberGenerator, g: GearItem, elem: Enums.Element) -> void:
	for a in g.affixes:
		if a.kind == "res":
			a.key = int(elem)
			return
	var scale: float = Tuning.ARMOR_GRADE_MULT[g.grade()] * rng.randf_range(Tuning.AFFIX_ROLL[0], Tuning.AFFIX_ROLL[1])
	g.affixes.append({"kind": "res", "key": int(elem), "value": roundf(Tuning.AFFIX_STAT_BASE.res * scale)})


## Chip drops: Alpha on Normal; Hard and Very Hard can drop Beta and Gamma. `lean`: resistance and
## element chips pick that element more often (an affinity enemy's drops).
## Hard and Very Hard: the chance a chip drops one grade better than the mode's base grade.
const CHIP_BETTER_CHANCE := 0.3


static func random_chip(rng: RandomNumberGenerator, mode: Enums.Mode,
		lean: Enums.Element = Enums.Element.NEUTRAL, lab: bool = false) -> ChipDef:
	var grade := 0
	if mode == Enums.Mode.HARD:
		grade = 1 if rng.randf() < CHIP_BETTER_CHANCE else 0
	elif mode == Enums.Mode.NIGHTMARE:
		grade = 2
	elif mode == Enums.Mode.VERY_HARD:
		grade = 2 if rng.randf() < CHIP_BETTER_CHANCE else 1
	if lab and rng.randf() < Tuning.LAB_CHIP_SHARE:   # step 223 (R3-18): the lab band's own chips
		var lab_ids: Array = []
		for k in Tuning.TRIGGER_CHIPS:
			if Tuning.TRIGGER_CHIPS[k].get("lab", false):
				lab_ids.append(k)
		return ChipDef.make(ChipDef.Family.TRIGGER, grade, Enums.Element.NEUTRAL, lab_ids[rng.randi() % lab_ids.size()])
	if lab and rng.randf() < Tuning.LAB_RESIST_SHARE:   # and Fire / Thunder resistance, which the lasers want
		return ChipDef.make(ChipDef.Family.RESIST, grade, Enums.Element.FIRE if rng.randf() < 0.5 else Enums.Element.THUNDER)
	if rng.randf() < Tuning.TRIGGER_DROP_SHARE:   # step 152: a trigger chip (never a fusion-only one)
		var ids: Array = []
		for k in Tuning.TRIGGER_CHIPS:
			if Tuning.TRIGGER_CHIPS[k].drop:
				ids.append(k)
		return ChipDef.make(ChipDef.Family.TRIGGER, grade, Enums.Element.NEUTRAL, ids[rng.randi() % ids.size()])
	if rng.randf() < Tuning.GLASS_CHIP_CHANCE[mode]:   # step 169 (B11): glass, Hard and up only
		var keys: Array = Tuning.GLASS_CHIP_VALUES.keys()
		var gc := ChipDef.make(ChipDef.FAMILY_KEYS.find(keys[rng.randi() % keys.size()]), grade)
		gc.glass = true
		return gc
	var f := _plain_family(rng)
	var e := Enums.Element.NEUTRAL
	if f == ChipDef.Family.RESIST or f == ChipDef.Family.ELEMENT:
		e = (1 + rng.randi() % 5) as Enums.Element
		if lean != Enums.Element.NEUTRAL and rng.randf() < Affinity.LEAN_CHIP:
			e = lean
	return ChipDef.make(f, grade, e)


## A plain chip family, weighted by Tuning.CHIP_FAMILY_WEIGHT (Leech is rarer); Trigger is its own roll above.
static func _plain_family(rng: RandomNumberGenerator) -> int:
	var total := 0.0
	for f in ChipDef.Family.size() - 1:
		total += Tuning.CHIP_FAMILY_WEIGHT.get(ChipDef.FAMILY_KEYS[f], 1.0)
	var r := rng.randf() * total
	for f in ChipDef.Family.size() - 1:
		r -= Tuning.CHIP_FAMILY_WEIGHT.get(ChipDef.FAMILY_KEYS[f], 1.0)
		if r < 0.0:
			return f
	return ChipDef.Family.size() - 2
