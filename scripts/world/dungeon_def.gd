class_name DungeonDef
extends RefCounted
## One dungeon of a region that has several (docs/PLAN-region4.md row R4-01, step 302): region 4's three
## sanctums (Dawn, Moonwell, Starfall) and the Orrery Citadel. Plain data like RegionDef; regions 1-3 keep
## their single dungeon on RegionDef itself and leave `RegionDef.dungeons` empty.
##
## `key` is the bot's `--at` name (`sun`, `moon`, `star`, `citadel`). `records_id` / `mode_key` are saved
## (dungeon_records, mode_unlocked) and never renamed. A Royal's seal is a `quests_done` flag (`seal_flag`,
## the Gate Siege's `siege_flag` precedent), so old saves need no new field. `requires` lists the
## `quests_done` flags that must all be set before the dungeon opens.

var key := ""
var name := ""
## The dungeon's script (a DungeonBase subclass); null until its row builds it.
var dungeon_script: Script
## Base band; the region's `level_bonus` lifts it (RegionDef.dungeon_band_for_key).
var band := Vector2i(1, 15)
var records_id: StringName
var mode_key: StringName
## Set by clearing it (the Royal's death); empty on the citadel, whose clear is the region's end.
var seal_flag: StringName = &""
var requires: Array[StringName] = []
## What the door says while it is shut.
var shut_text := ""


## Open when every required flag is saved (old saves have none, so they stay shut).
func is_open(p: PlayerProgress) -> bool:
	if p == null:
		return requires.is_empty()
	for f in requires:
		if not p.quests_done.has(f):
			return false
	return true
