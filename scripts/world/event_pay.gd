class_name EventPay
extends RefCounted
## What finishing an event is worth (step 720, GDD 09 "What an event pays"). The prize is a piece of gear: a chest from
## DROP_TABLE `event` (one piece, Rare or better) or `event_rich` (the harder ones: nearly twice the Epics). Shards come on
## top, and grow with the enemies round them: an event's own numbers are what it pays in the first field.


## `n` shards as a place whose enemies stand at `level` pays them. Never less than `n`.
static func shards(n: int, level: int) -> int:
	return roundi(n * maxf(1.0, level / Tuning.EVENT_PAY_LEVEL))
