class_name Shardkeeper
## The Shardkeeper (GDD 06): spend aether shards on stats and chip upgrades, or bank them.
## Spending takes carried shards first, then banked ones.


## Cost of the (times_bought + 1)-th purchase of a stat.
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


static func next_stat_cost(progress: PlayerProgress, stat: Enums.Stat) -> int:
	return stat_cost(progress.stat_buys.get(stat, 0))


## Buys one step of a stat (+10 HP, +5 MP, +1 of the rest). Returns false if short of shards.
static func buy_stat(progress: PlayerProgress, stat: Enums.Stat) -> bool:
	if not spend(progress, next_stat_cost(progress, stat)):
		return false
	progress.stat_buys[stat] = progress.stat_buys.get(stat, 0) + 1
	var s := progress.bought_stats
	s.set_stat(stat, s.get_stat(stat) + Tuning.STAT_BUY_AMOUNT[stat])
	return true


## What upgrading a chip costs: [shards, duplicates]. Empty if it can't go higher.
static func chip_upgrade_cost(c: ChipDef) -> Array:
	if c.grade >= Tuning.CHIP_UPGRADE_SHARDS.size():
		return []
	return [Tuning.CHIP_UPGRADE_SHARDS[c.grade], Tuning.CHIP_UPGRADE_DUPES]


## Fuses duplicates of a chip (from the bag) into one chip a grade higher.
## Returns the new chip, or null if the cost isn't met.
static func upgrade_chip(progress: PlayerProgress, id: StringName) -> ChipDef:
	var inv := progress.inventory
	var c: ChipDef = inv.chip_defs.get(id)
	if c == null:
		return null
	var cost := chip_upgrade_cost(c)
	if cost.is_empty() or inv.chip_count(id) < cost[1] or total(progress) < cost[0]:
		return null
	spend(progress, cost[0])
	inv.take_chip(id, cost[1])
	var up := ChipDef.make(c.family, c.grade + 1, c.element)
	inv.add_chip(up)
	return up
