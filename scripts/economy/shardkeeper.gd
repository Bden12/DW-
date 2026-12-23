class_name Shardkeeper
## The Shardkeeper (GDD 06): spend aether shards on stats and chip upgrades, or bank them.
## Spending takes carried shards first, then banked ones.


## Cost of the (times_bought + 1)-th purchase of a stat. RETIRED in step 158: stat buying is gone (the passive
## trees replaced it); this price only works out the refund an older save gets back (`refund_old_stats`).
static func stat_cost(times_bought: int) -> int:
	return roundi(Tuning.STAT_BUY_BASE * pow(times_bought + 1, Tuning.STAT_BUY_EXP))


## Shards lost on knock-out (carried, unbanked shards only).
static func ko_loss(carried: int) -> int:
	return floori(carried * Tuning.KO_SHARD_LOSS)


static func total(progress: PlayerProgress) -> int:
	return progress.shards_carried + progress.shards_banked


static func spend(progress: PlayerProgress, amount: int) -> bool:
	if total(progress) < amount:
		return false
	var from_carried := mini(amount, progress.shards_carried)
	progress.shards_carried -= from_carried
	progress.shards_banked -= amount - from_carried
	return true


## Moves every carried shard into the bank. Returns how many.
static func bank(progress: PlayerProgress) -> int:
	var n := progress.shards_carried
	progress.shards_banked += n
	progress.shards_carried = 0
	return n


## Moves every banked shard back to the carried purse. Returns how many.
## (Carried shards risk a knock-out loss; this is the player's choice to take that risk.)
static func withdraw(progress: PlayerProgress) -> int:
	var n := progress.shards_banked
	progress.shards_carried += n
	progress.shards_banked = 0
	return n


## Step 158 (B6): what an older save's stat purchases cost, in full. `buys` is Enums.Stat -> times bought.
static func old_stat_refund(buys: Dictionary) -> int:
	var sum := 0
	for st in buys:
		for i in int(buys[st]):
			sum += stat_cost(i)
	return sum


## What upgrading a chip costs: [shards, duplicates]. Empty if it can't go higher.
static func chip_upgrade_cost(c: ChipDef) -> Array:
	if c.grade >= Tuning.CHIP_UPGRADE_SHARDS.size():
		return []
	return [Tuning.CHIP_UPGRADE_SHARDS[c.grade], Tuning.CHIP_UPGRADE_DUPES]


## Step 433: why this chip can't go up a grade yet, or "". Delta waits for Aether Faults, which it is made for.
static func chip_upgrade_lock(progress: PlayerProgress, c: ChipDef) -> String:
	if c.grade == Enums.Grade.GAMMA and not progress.overload_open:
		return "Delta chips open with Aether Faults: beat the Zenith Sovereign on Nightmare."
	return ""


## Fuses duplicates of a chip (from the bag) into one chip a grade higher.
## Returns the new chip, or null if the cost isn't met.
static func upgrade_chip(progress: PlayerProgress, id: StringName) -> ChipDef:
	var inv := progress.inventory
	var c: ChipDef = inv.chip_defs.get(id)
	if c == null:
		return null
	var cost := chip_upgrade_cost(c)
	if cost.is_empty() or chip_upgrade_lock(progress, c) != "" or inv.chip_count(id) < cost[1] or total(progress) < cost[0]:
		return null
	spend(progress, cost[0])
	inv.take_chip(id, cost[1])
	var up := c.at_grade(c.grade + 1)   # it stays glass (step 169) and keeps the copies' graft (step 433)
	inv.add_chip(up)
	return up


# --- Chip fusion (step 152, GDD 22) ----------------------------------------------------------

## The chip two chips fuse into, or null when there is no recipe. Order does not matter. A recipe is
## two chip families (Tuning.CHIP_RECIPES); Keen + an Element chip makes that element's crit chip.
## The result takes the lower grade of the two.
static func fusion_result(a: ChipDef, b: ChipDef) -> ChipDef:
	if a == null or b == null or a.family == ChipDef.Family.TRIGGER or b.family == ChipDef.Family.TRIGGER:
		return null
	if a.glass or b.glass:
		return null   # step 169: glass chips are not fusion material
	if a.level > 0 or b.level > 0:
		return null   # step 436: nor levelled ones, whose levels would be lost
	for r in Tuning.CHIP_RECIPES:
		var fa: String = ChipDef.FAMILY_KEYS[a.family]
		var fb: String = ChipDef.FAMILY_KEYS[b.family]
		if not ((fa == r[0] and fb == r[1]) or (fa == r[1] and fb == r[0])):
			continue
		var id: StringName = r[2]
		if String(id).ends_with("*"):
			var el: ChipDef = a if a.family == ChipDef.Family.ELEMENT else b
			id = StringName(String(id).trim_suffix("*") + ChipDef.ELEMENT_KEYS[el.element])
			if not Tuning.TRIGGER_CHIPS.has(id):
				return null
		return ChipDef.make(ChipDef.Family.TRIGGER, mini(a.grade, b.grade), Enums.Element.NEUTRAL, id)
	return null


static func fusion_cost(a: ChipDef, b: ChipDef) -> int:
	return Tuning.CHIP_FUSE_SHARDS[mini(a.grade, b.grade)]


## Fuses one chip of each id from the bag into the recipe's chip. Returns it, or null if there is no
## recipe, a chip is missing or the shards fall short (nothing is spent then).
static func fuse_chips(progress: PlayerProgress, id_a: StringName, id_b: StringName) -> ChipDef:
	var inv := progress.inventory
	var a: ChipDef = inv.chip_defs.get(id_a)
	var b: ChipDef = inv.chip_defs.get(id_b)
	var out := fusion_result(a, b)
	if out == null:
		return null
	var need := 2 if id_a == id_b else 1
	if inv.chip_count(id_a) < need or inv.chip_count(id_b) < (2 if id_a == id_b else 1):
		return null
	if not spend(progress, fusion_cost(a, b)):
		return null
	inv.take_chip(id_a)
	inv.take_chip(id_b)
	inv.add_chip(out)
	return out


## Every recipe the bag can show right now: [{a: id, b: id, result: ChipDef, cost: int}].
static func fusions_available(progress: PlayerProgress) -> Array:
	var inv := progress.inventory
	var ids := inv.chip_ids()
	var out: Array = []
	for i in ids.size():
		for j in range(i, ids.size()):
			var a: ChipDef = inv.chip_defs[ids[i]]
			var b: ChipDef = inv.chip_defs[ids[j]]
			var r := fusion_result(a, b)
			if r != null and (i != j or inv.chip_count(ids[i]) >= 2):
				out.append({"a": ids[i], "b": ids[j], "result": r, "cost": fusion_cost(a, b)})
	return out
