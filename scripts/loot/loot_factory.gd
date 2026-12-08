class_name LootFactory
## Turns a LootRoller drop roll ({rarity, grade, prime, chip_slots, stat_roll, affixes})
## into a real item (GDD 07): a weapon, an armor piece, a chip or a disk.
## Returns {"type": "gear"|"chip"|"disk", "item": GearItem|ChipDef|DiskDef, "name": String, "color": Color}

const RARITY_COLORS := [Color(0.92, 0.92, 0.92), Color(0.35, 0.6, 1.0), Color(0.7, 0.35, 1.0),
	Color(1.0, 0.6, 0.15), Color(1.0, 0.2, 0.2)]


static func make(rng: RandomNumberGenerator, drop: Dictionary, mode: Enums.Mode) -> Dictionary:
	match _pick_kind(rng):
		"weapon":
			var fam: String = SliceContent.FAMILIES[rng.randi() % SliceContent.FAMILIES.size()]
			return _gear(rng, GearItem.of_weapon(SliceContent.weapon(fam, drop.grade)), drop)
		"armor":
			var fam: String = SliceContent.ARMOR_FAMILIES[rng.randi() % SliceContent.ARMOR_FAMILIES.size()]
			return _gear(rng, GearItem.of_armor(SliceContent.armor(fam, drop.grade)), drop)
		"chip":
			var c := random_chip(rng, mode)
			return {"type": "chip", "item": c, "name": c.display_name(), "color": Color(0.4, 1.0, 0.8)}
		_:
			var r := rng.randf()
			var id: StringName = &"hp_disk_a" if r < 0.6 else (&"mp_disk_a" if r < 0.9 else &"cure_disk")
			var d := SliceContent.disk(id)
			return {"type": "disk", "item": d, "name": d.display_name, "color": Color(0.5, 1.0, 0.5)}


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


static func _gear(rng: RandomNumberGenerator, g: GearItem, drop: Dictionary) -> Dictionary:
	g.rarity = drop.rarity
	g.stat_roll = drop.stat_roll
	g.prime = drop.prime and g.is_weapon()
	g.set_chip_slots(drop.chip_slots)
	for i in drop.affixes:
		g.affixes.append(roll_affix(rng, g.grade()))
	return {"type": "gear", "item": g, "name": g.full_name(), "color": RARITY_COLORS[g.rarity]}


## One bonus affix: a stat (60%), a resistance (30%) or crit (10%), scaled by grade.
static func roll_affix(rng: RandomNumberGenerator, grade: int) -> Dictionary:
	var scale: float = Tuning.ARMOR_GRADE_MULT[grade] * rng.randf_range(0.8, 1.2)
	var r := rng.randf()
	if r < 0.6:
		var stat: int = rng.randi() % Enums.Stat.size()
		var base: float = Tuning.AFFIX_STAT_BASE.hp if stat <= Enums.Stat.MP else Tuning.AFFIX_STAT_BASE.stat
		return {"kind": "stat", "key": stat, "value": roundf(base * scale)}
	if r < 0.9:
		return {"kind": "res", "key": 1 + rng.randi() % 5, "value": roundf(Tuning.AFFIX_STAT_BASE.res * scale)}
	return {"kind": "crit", "key": 0, "value": Tuning.AFFIX_STAT_BASE.crit * (1.0 + grade * 0.25)}


## Chip drops: Alpha on Normal; Hard and Very Hard can drop Beta and Gamma.
static func random_chip(rng: RandomNumberGenerator, mode: Enums.Mode) -> ChipDef:
	var grade := 0
	if mode == Enums.Mode.HARD:
		grade = 1 if rng.randf() < 0.3 else 0
	elif mode == Enums.Mode.VERY_HARD:
		grade = 2 if rng.randf() < 0.3 else 1
	var f: int = rng.randi() % ChipDef.Family.size()
	var e := Enums.Element.NEUTRAL
	if f == ChipDef.Family.RESIST or f == ChipDef.Family.ELEMENT:
		e = 1 + rng.randi() % 5
	return ChipDef.make(f, grade, e)
