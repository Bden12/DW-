class_name Shardkeeper
## Shard costs at the Shardkeeper (GDD 06).


## Cost of the (times_bought + 1)-th +1 purchase of a stat.
static func stat_cost(times_bought: int) -> int:
	return roundi(Tuning.STAT_BUY_BASE * pow(times_bought + 1, Tuning.STAT_BUY_EXP))


## Shards lost on knock-out (carried, unbanked shards only).
static func ko_loss(carried: int) -> int:
	return floori(carried * Tuning.KO_SHARD_LOSS)
