class_name Equipment
extends RefCounted
## What one player has on (GDD 06): weapon, Armor Core, Armor Board and a relic.
## Equipped gear stays in the bag too; this only points at it.

var weapon: GearItem
var core: GearItem
var board: GearItem
var relic: RelicDef    ## slot 1 (type-locked; each weapon remembers its own, GearItem.relic_id)
var relic2: RelicDef   ## slot 2 (universal trigger relic; shared; needs RelicDef.slot2_open)


func pieces() -> Array[GearItem]:
	var out: Array[GearItem] = []
	for g in [weapon, core, board]:
		if g:
			out.append(g)
	return out


## Step 718: the same gear with `g` in its slot, for what a menu compares; nothing is put on.
func with(g: GearItem) -> Equipment:
	var e := Equipment.new()
	e.weapon = weapon
	e.core = core
	e.board = board
	e.relic = relic
	e.relic2 = relic2
	if g.is_weapon():
		e.weapon = g
	elif g.armor.slot == ArmorDef.Slot.CORE:
		e.core = g
	else:
		e.board = g
	return e


func is_equipped(g: GearItem) -> bool:
	return g != null and (g == weapon or g == core or g == board)


## Total stat bonus from all equipped pieces (armor, affixes, chips).
func stat_bonus() -> StatBlock:
	var s := StatBlock.new()
	for g in pieces():
		s = s.plus(g.stat_bonus())
	return s


## Step 152: the % added to each stat by "pct" affixes and Ward chips, as fractions in a StatBlock.
func stat_pct() -> StatBlock:
	var s := StatBlock.new()
	for g in pieces():
		s = s.plus(g.stat_pct())
	return s


## Form + bought stats + flat gear, then the gear's % on top: what the player really has (HP, MP, STR, ...).
## Step 158: `extra_pct` is the passive trees' share (PassiveTree.stat_pct), added to the gear's.
func total_stats(base: StatBlock, extra_pct: StatBlock = null) -> StatBlock:
	var flat := base.plus(stat_bonus())
	var pct := stat_pct()
	if extra_pct != null:
		pct = pct.plus(extra_pct)
	var out := StatBlock.new()
	for st in Enums.Stat.values():
		out.set_stat(st, flat.get_stat(st) * (1.0 + pct.get_stat(st)))
	out.resistances = flat.resistances.duplicate()
	return out


## Power chips: the share of weapon damage they add.
func power() -> float:
	var v := 0.0
	for g in pieces():
		v += g.chip_sum(ChipDef.Family.POWER) + g.glass_up("power")
	return v


## Focus chips: the share of spell power (and healing) they add.
func focus() -> float:
	var v := 0.0
	for g in pieces():
		v += g.chip_sum(ChipDef.Family.FOCUS) + g.glass_up("focus")
	return v


## Step 155: the utility spells worn gear grants (core, board, relic), no duplicates.
func granted_spells() -> Array[StringName]:
	var out: Array[StringName] = []
	for g in [core, board]:
		if g != null and g.spell != &"" and not out.has(g.spell):
			out.append(g.spell)
	if relic != null and SpellGrants.RELIC.has(relic.id) and not out.has(SpellGrants.RELIC[relic.id]):
		out.append(SpellGrants.RELIC[relic.id])
	return out


## Step 223: the summed value of the worn lab chips of this kind (Grounding, Plate Breaker; ChipTriggers).
func lab_chip(key: StringName) -> float:
	return ChipTriggers.passive_value(pieces(), key)


## Step 129: whether the worn core or board carries this perk (ArmorPerks).
func has_perk(id: StringName) -> bool:
	return (core != null and core.perk == id) or (board != null and board.perk == id)


## Step 128: swing and run speed share from a haste board (the Scout Board).
func haste() -> float:
	return chip_haste() + (board.armor.haste_bonus() if board != null and board.armor != null else 0.0)


## Step 152: the Haste chips' share, capped (Tuning.CHIP_HASTE_CAP).
func chip_haste() -> float:
	var v := 0.0
	for g in pieces():
		v += g.chip_sum(ChipDef.Family.HASTE) + g.glass_up("haste")
	return minf(v, Tuning.CHIP_HASTE_CAP)


## Step 169 (B11): the extra damage taken from every worn glass chip and perk (a share, 0.2 = +20%).
func glass_taken() -> float:
	var v := 0.0
	for g in pieces():
		v += g.glass_taken()
	return v


func crit_bonus() -> float:
	var v := 0.0
	for g in pieces():
		v += g.crit_bonus()
		if not g.is_weapon():
			v += g.armor.bonus_value(&"crit")   # step 507: a family's built-in crit
	return v


func leech() -> float:
	var v := 0.0
	for g in pieces():
		v += g.leech()
	return v


## Why a piece can't be worn right now ("" = it can).
static func blocker(g: GearItem, progress: PlayerProgress) -> String:
	if progress.challenge != null:   # step 545
		var why := progress.challenge.weapon_blocker(g, progress.equipment.weapon) if g.is_weapon() else progress.challenge.armor_blocker()
		if why != "":
			return why
	if g.is_weapon():
		if not progress.tech.can_equip(g.weapon.type, g.weapon.grade):
			return "needs %s tech %d (you have %d)" % [Enums.WEAPON_TYPE_NAMES[g.weapon.type],
				g.weapon.tech_required(), progress.tech.display(g.weapon.type)]
	elif progress.level < g.armor.level_required():
		return "needs Lv %d" % g.armor.level_required()
	return ""


## Puts a piece in its slot. Returns false (and changes nothing) if it can't be worn.
func equip(g: GearItem, progress: PlayerProgress) -> bool:
	if g == null or blocker(g, progress) != "":
		return false
	if g.is_weapon():
		weapon = g
	elif g.armor.slot == ArmorDef.Slot.CORE:
		core = g
	else:
		board = g
	return true


## Takes armor off. (The weapon slot can't be emptied.)
func unequip(g: GearItem) -> void:
	if g == core:
		core = null
	elif g == board:
		board = null
