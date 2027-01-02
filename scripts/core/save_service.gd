class_name SaveService
## Save / load (GDD 13): one JSON file per slot holding everything on PlayerProgress.
## Items are stored by what they are (family + grade) plus their rolls, and rebuilt from
## SliceContent on load, so balance changes to the defs apply to old saves too.
## A save never holds a dungeon in progress: loading always starts you in camp. A Gate Disk's
## return point (GateReturn) is the one exception, and keeps only the run state, not the rooms.

## Raise it when an older game would lose something by loading and rewriting this save, and with every public build:
## a game refuses a save whose number is above its own (step 486).
const VERSION := 1
## Named after nothing that can change. user:// is fixed in project.godot; OldSave copies saves from the folder before it (step 537).
const DEFAULT_PATH := "user://save_0.json"
## Step 486 (PLAN-steam S8): beside the save. The new one is written to TMP and swapped in; the one before it stays as BACKUP;
## a damaged one is kept as BROKEN rather than written over.
const TMP := ".tmp"
const BACKUP := ".bak"
const BROKEN := ".broken"
enum State {NONE, OK, BROKEN, NEWER}
## Saves this run has written or read: path -> when the file was last changed, so an autosave needn't read the old one again.
static var _known := {}


static func _asc_to(p: PlayerProgress) -> Dictionary:
	var out := {}
	for form in p.ascendancy:
		if not p.ascendancy[form].is_empty():
			out[String(form)] = p.ascendancy[form].map(func(i): return String(i))
	return out


# --- Writing -----------------------------------------------------------------------------

static func to_dict(p: PlayerProgress) -> Dictionary:
	var inv := p.inventory
	var gear: Array = []
	for g in inv.gear:
		gear.append(_gear_to(g))
	var records := {}
	for id in p.dungeon_records:
		var r: Dictionary = p.dungeon_records[id]
		records[String(id)] = {"best_time": r.best_time if is_finite(r.best_time) else -1.0, "best_mode": r.best_mode}
	var trees := {}   # step 158 (B6): form id -> {node id: shards paid}
	for form in p.tree_nodes:
		if not p.tree_nodes[form].is_empty():
			var nodes := {}
			for id in p.tree_nodes[form]:
				nodes[String(id)] = int(p.tree_nodes[form][id])
			trees[String(form)] = nodes
	var tech := {}
	for t in p.tech.values:
		tech[str(t)] = p.tech.values[t]
	var eq := p.equipment
	var out := {
		"version": VERSION,
		"siege_aware": 1,
		"form": String(p.form_id),
		"level": p.level,
		"xp": p.xp,
		"mode": p.mode,
		"tech": tech,
		"tree_aware": 1,   # step 158: a save without it still holds Shardkeeper stat purchases, refunded on load
		"passive_trees": trees,
		"tree_version": Tuning.TREE_VERSION,   # step 241: older layouts are refunded in full on load
		"ascendancy": _asc_to(p),   # step 170 (B7): form -> node ids spent; the points earned come from feats
		"ascendancy_earned": Ascendancy.earned(p),
		"ordeals": p.ordeals.keys().reduce(func(a, k): a[String(k)] = int(p.ordeals[k]); return a, {}),   # step 571; a save without it is settled on load
		"old_feat_points": p.old_feat_points,
		"keystones_kept": p.keystones_kept,
		"minor_traits": p.minor_traits.keys().reduce(func(a, k): a[String(k)] = String(p.minor_traits[k]); return a, {}),
		"element_primary": String(p.element_primary),
		"shards_carried": p.shards_carried,
		"shards_banked": p.shards_banked,
		"gold": p.gold,
		"quests_done": _keys(p.quests_done),
		"kills": _string_keys(p.kills),
		"items_held": _string_keys(p.items_held),
		"locked_forms": _keys(p.locked_forms),
		"goals_claimed": _keys(p.goals_claimed),
		"steps_aware": 1,
		"quests_aware": QuestLog.CHAPTERS.size(),
		"jobs": Jobs.to_save(p), "job_swaps": p.job_swaps,   # step 467
		"goal_pinned": String(p.goal_pinned),   # step 383
		"coat": String(p.coat),   # step 468
		"trophy": String(p.trophy),   # step 470
		"relics_found": _keys(p.relics_found),   # step 206
		"schematics": _keys(p.schematics),   # step 223 (R3-18)
		"studied": _string_keys(p.studied),   # step 227 (R3-09)
		"proving_best": p.proving_best,
		"laser_run_best": p.laser_run_best.duplicate(),
		"laser_run_gold": p.laser_run_gold.duplicate(),
		"unique_pity": _string_keys(p.unique_pity),
		"overload_open": p.overload_open,   # step 400
		"deep": {"open": p.deep_open, "glass": p.deepglass, "best": p.deep_best,   # step 404
			"ranks": _string_keys(p.deep_ranks), "met": p.deep_met, "slots": _string_keys(p.deep_slots),   # step 409
			"seed": p.deep_seed, "held": p.deep_held.duplicate(), "moss": p.deep_moss, "record": p.deep_record.duplicate(), "dry": p.deep_dry},   # step 413, 446, 676
		"fault": {"key": p.fault_key, "best": p.fault_best, "time": p.fault_time, "timed": p.fault_timed, "pure": p.fault_pure, "warden": String(p.fault_warden), "tries": _tier_keys(p.chip_attempts),
			"weeks": _tier_keys(p.fault_weeks), "picks": p.seed_picks},   # steps 401, 410, 418
		"wagermarks": p.wagermarks,   # step 397 (GDD 23)
		"wager_best": p.wager_best.duplicate(),
		"wager_pending": _wager_to(p.wager_pending),
		"wager_pledge": {"prize": str(p.wager_pledge.get("prize", "")), "relic": str(p.wager_pledge.get("relic", ""))},   # step 736
		"wager_seen": _keys(p.wager_seen),
		"curio_visit": p.curio_visit,   # step 165 (B10)
		"curio_sold": p.curio_sold.duplicate(),
		"met_kinds": p.met_kinds.keys(),
		"met_hazards": p.met_hazards.keys(),
		"puzzles_solved": p.puzzles_solved.keys(),
		"dungeon_records": records,
		"modes_unlocked": p.modes_unlocked.duplicate(),   # step 341: always written, even empty, so it is never reseeded
		"gear": gear,
		"chips": _positive(inv.chip_counts),
		"chip_defs": _chip_defs_to(inv),
		"disks": _string_keys(inv.disk_counts),
		"materials": _string_keys(inv.materials),
		"spell_picks": p.spell_picks.map(func(id): return String(id)),
		"tools_owned": p.tools_owned.map(func(id): return String(id)),
		"tool_selected": String(p.tool_selected),
		"quick_slots": inv.camp_slots().map(func(id): return String(id)),
		"gate_return": p.gate_return,
		"fav_weapons": WeaponFavourites.slots(p).map(func(g): return -1 if g == null else inv.gear.find(g)),
		"loadouts": p.loadouts.map(func(l): return _loadout_to(l, inv)),
		"equipped": {
			"weapon": inv.gear.find(eq.weapon),
			"core": inv.gear.find(eq.core),
			"board": inv.gear.find(eq.board),
			"relic": String(eq.relic.id) if eq.relic else "",
			"relic2": String(eq.relic2.id) if eq.relic2 else "",   # step 153 (B5)
		},
	}
	if p.challenge != null:   # step 545: only a Challenge Run's own save has this
		out["challenge"] = p.challenge.to_dict()
	return out


## Writes beside the old save, checks the copy, then swaps it in: a crash or a full disk at any moment leaves a whole save behind.
## False, with the old save untouched, if it can't be written or the one there is from a newer game.
static func save(p: PlayerProgress, path: String = DEFAULT_PATH) -> bool:
	var old := State.OK if _is_known(path) else state(path)
	if old == State.NEWER:
		push_warning("Save %s is from a newer version; left alone." % path)
		return false
	var text := JSON.stringify(to_dict(p), "\t")
	if not _write_checked(path + TMP, text):
		_remove(path + TMP)
		return false
	if old == State.BROKEN:
		set_aside(path)
	elif old == State.OK:
		_move(path, path + BACKUP)
	if not _move(path + TMP, path):
		return false   # the new one is still whole beside it: exists() puts it in place next time
	_known[path] = FileAccess.get_modified_time(path)
	return true


static func _write_checked(path: String, text: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Can't write save %s (%s)" % [path, FileAccess.get_open_error()])
		return false
	var data := text.to_utf8_buffer()
	f.store_buffer(data)
	f.close()
	if FileAccess.get_file_as_bytes(path) != data:
		push_warning("Save %s didn't write whole (disk full?)" % path)
		return false
	return true


static func _move(from: String, to: String) -> bool:
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(from), ProjectSettings.globalize_path(to)) == OK


static func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


static func _is_known(path: String) -> bool:
	return _known.has(path) and FileAccess.file_exists(path) and _known[path] == FileAccess.get_modified_time(path)


static func exists(path: String = DEFAULT_PATH) -> bool:
	if FileAccess.file_exists(path):
		return true
	# The game stopped between the two halves of a swap: the new save is whole, only not in place yet.
	return FileAccess.file_exists(path + TMP) and _state_of(path + TMP) == State.OK and _move(path + TMP, path)


## Starting over: the save and its backup both go.
static func erase(path: String = DEFAULT_PATH) -> void:
	for end in ["", TMP, BACKUP]:
		_remove(path + end)
	_known.erase(path)


## Keeps a damaged save beside the new one, for whoever may still want to rescue something from it.
static func set_aside(path: String = DEFAULT_PATH) -> void:
	if FileAccess.file_exists(path):
		_move(path, path + BROKEN)


## What is there: no save, a good one, a damaged one (or one that vanished and left its backup), or one from a newer game.
static func state(path: String = DEFAULT_PATH) -> State:
	if exists(path):
		return _state_of(path)
	return State.BROKEN if _state_of(path + BACKUP) == State.OK else State.NONE


static func _state_of(path: String) -> State:
	if not FileAccess.file_exists(path):
		return State.NONE
	return _judge(_read(path))


static func _judge(data: Variant) -> State:
	if typeof(data) != TYPE_DICTIONARY or not typeof(data.get("version")) in [TYPE_FLOAT, TYPE_INT] or int(data.version) < 1:
		return State.BROKEN
	return State.NEWER if int(data.version) > VERSION else State.OK


## Puts the backup back as the save (the backup stays too). False if there is none to use, or it can't be written.
static func restore(path: String = DEFAULT_PATH) -> bool:
	if _state_of(path + BACKUP) != State.OK or state(path) == State.NEWER:
		return false
	if not _write_checked(path + TMP, FileAccess.get_file_as_string(path + BACKUP)):
		_remove(path + TMP)
		return false
	set_aside(path)
	return _move(path + TMP, path)


# --- Reading -----------------------------------------------------------------------------

## The file's JSON, or null when it is damaged. (JSON.parse_string would log an engine error as well as the
## caller's own handling; a damaged save is an expected case here.)
static func _read(path: String) -> Variant:
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty() or bytes.has(0):
		return null   # empty, or the zeros a power cut leaves
	var json := JSON.new()
	return json.data if json.parse(bytes.get_string_from_utf8()) == OK else null


## Returns null if the file is missing, unreadable or from a newer game (`state` says which).
static func load_progress(path: String = DEFAULT_PATH) -> PlayerProgress:
	if not exists(path):
		return null
	var data = _read(path)
	if _judge(data) != State.OK:
		push_warning("Save %s is unreadable or from a newer version." % path)
		return null
	_known[path] = FileAccess.get_modified_time(path)
	return from_dict(data)


## What the title screen's Continue card shows, read straight from the file (no items rebuilt):
## {form, level, mode, gold, shards, best_time (INF if none), saved_at (unix s)}. Empty if there's
## no readable save.
static func summary(path: String = DEFAULT_PATH) -> Dictionary:
	if not exists(path):
		return {}
	var d = _read(path)
	if _judge(d) != State.OK:
		return {}
	var best := INF
	for id in d.get("dungeon_records", {}):
		var t := float(d.dungeon_records[id].get("best_time", -1.0))
		if t >= 0.0:
			best = minf(best, t)
	return {
		"form": StringName(d.get("form", "cindrel")),
		"level": int(d.get("level", 1)),
		"mode": int(d.get("mode", 0)),
		"gold": int(d.get("gold", 0)),
		"shards": int(d.get("shards_banked", 0)) + int(d.get("shards_carried", 0)),
		"best_time": best,
		"saved_at": FileAccess.get_modified_time(path),
		"challenge": d.get("challenge", {}),   # step 545: empty in a story save
	}


static func from_dict(d: Dictionary) -> PlayerProgress:
	var p := PlayerProgress.new()
	var run := ChallengeRun.from_dict(d.get("challenge", {}))   # step 545: first, so gear is put on by the run's rules
	if run != null:
		run.bind(p)
	p.form_id = StringName(d.get("form", "cindrel"))
	p.level = int(d.get("level", 1))
	p.xp = int(d.get("xp", 0))
	p.mode = int(d.get("mode", 0)) as Enums.Mode
	for k in d.get("tech", {}):
		p.tech.values[int(k)] = float(d.tech[k])
	p.shards_carried = int(d.get("shards_carried", 0))
	p.shards_banked = int(d.get("shards_banked", 0))
	# Step 158 (B6): Shardkeeper stat buying is retired. A save from before (no "tree_aware") gets every
	# shard it spent there back in the bank, and the bought stats are dropped (the trees replace them).
	if not d.has("tree_aware"):
		var buys := {}
		for k in d.get("stat_buys", {}):
			buys[int(k)] = int(d.stat_buys[k])
		p.shards_banked += Shardkeeper.old_stat_refund(buys)
	var stale_layout := int(d.get("tree_version", 1)) < Tuning.TREE_VERSION   # step 241: the trees were rebuilt
	for form in d.get("passive_trees", {}):
		var owned := {}
		var t := PassiveTrees.for_form(StringName(form))
		if stale_layout and not ElementTree.is_element_form(StringName(form)):
			for id in d.passive_trees[form]:
				p.shards_banked += int(d.passive_trees[form][id])   # every shard back, nothing kept
			continue
		for id in d.passive_trees[form]:
			if t != null and t.nodes.has(StringName(id)):   # a node a later version dropped is refunded below
				owned[StringName(id)] = int(d.passive_trees[form][id])
			else:
				p.shards_banked += floori(int(d.passive_trees[form][id]) * Tuning.TREE_REFUND)
		if not owned.is_empty():
			p.tree_nodes[StringName(form)] = owned
	for form in d.get("ascendancy", {}):   # step 170: read with defaults; unknown nodes dropped, never more than the cap
		var at := Ascendancy.tree_for(StringName(form))
		var ids: Array = []
		for id in d.ascendancy[form]:
			if at != null and at.nodes.has(StringName(id)) and not ids.has(StringName(id)) and ids.size() < Ascendancy.MAX_POINTS:
				ids.append(StringName(id))
		if not ids.is_empty():
			p.ascendancy[StringName(form)] = ids
	for form in d.get("minor_traits", {}):
		if not FormTraits.minor(StringName(form), StringName(d.minor_traits[form])).is_empty():
			p.minor_traits[StringName(form)] = StringName(d.minor_traits[form])
	p.element_primary = StringName(d.get("element_primary", ""))   # step 167 (B14)
	if p.element_primary != &"" and not ElementTree.held_forms(p).has(p.element_primary):
		p.element_primary = &""
	p.gold = int(d.get("gold", 0))
	for q in d.get("quests_done", []):
		p.quests_done[StringName(q)] = true
	# A save from before the Gate Siege (GDD 19) counts as won: its gates are already open.
	if not d.has("siege_aware"):
		p.quests_done[GateSiege.FLAG] = true
	p.kills = _int_values(d.get("kills", {}))
	Jobs.from_save(p, d.get("jobs", []))   # step 467: older saves have none, and the board fills itself
	p.job_swaps = clampi(int(d.get("job_swaps", 1)), 0, 1)
	p.items_held = _int_values(d.get("items_held", {}))
	for f in d.get("locked_forms", []):
		p.locked_forms[StringName(f)] = true
	for id in d.get("dungeon_records", {}):
		var r: Dictionary = d.dungeon_records[id]
		var t := float(r.best_time)
		p.dungeon_records[StringName(id)] = {"best_time": t if t >= 0.0 else INF, "best_mode": int(r.best_mode)}
	# Step 341 (R4-26): the mode chain. A save without the list predates it: seed it once from the old Spire rule
	# (grandfathered); a save with the list, even an empty one, is trusted as it is.
	p.modes_unlocked = []
	if d.has("modes_unlocked"):
		for v in d.get("modes_unlocked", []):
			var m := int(v)
			if m > 0 and m < Enums.MODE_NAMES.size() and not p.modes_unlocked.has(m):
				p.modes_unlocked.append(m)
		p.modes_unlocked.sort()
	else:
		p.modes_unlocked = PlayerProgress.seed_modes_from_records(p.dungeon_records)
	# Step 400: a save from before it opens Overload if the Orrery Citadel was already cleared on Nightmare.
	p.overload_open = bool(d.get("overload_open",
		int(p.dungeon_records.get(SkyreachField.CITADEL_ID, {}).get("best_mode", -1)) >= OverloadLadder.BASE_MODE))
	p.refresh_bag()
	var fault = d.get("fault", {})   # step 401: older saves have none
	if fault is Dictionary:
		p.fault_key = maxi(int(fault.get("key", 0)), 0)
		p.fault_best = maxi(int(fault.get("best", 0)), 0)
		p.fault_time = maxf(float(fault.get("time", 0.0)), 0.0)
		p.fault_timed = maxi(int(fault.get("timed", 0)), 0)   # step 410: older saves have none
		p.fault_pure = bool(fault.get("pure", false))   # step 418
		p.fault_warden = StringName(str(fault.get("warden", "")))   # step 426
		var tries = fault.get("tries", {})   # step 436
		if tries is Dictionary:
			for t in tries:
				if int(t) > 0 and int(tries[t]) > 0:
					p.chip_attempts[int(t)] = int(tries[t])
		p.seed_picks = maxi(int(fault.get("picks", 0)), 0)   # step 439
		var weeks = fault.get("weeks", {})
		if weeks is Dictionary:
			for w in weeks:
				var r = weeks[w]
				if r is Dictionary and int(r.get("tier", 0)) > 0:
					p.fault_weeks[int(w)] = {"rules": int(r.get("rules", 1)), "tier": int(r.tier), "time": float(r.get("time", 0.0)), "level": int(r.get("level", 1)),
						"form": str(r.get("form", "")), "family": str(r.get("family", ""))}
	var deep = d.get("deep", {})   # step 404: older saves have none
	if deep is Dictionary:
		p.deep_open = bool(deep.get("open", false))
		p.deepglass = maxi(int(deep.get("glass", 0)), 0)
		p.deep_best = maxi(int(deep.get("best", 0)), 0)
		p.deep_met = bool(deep.get("met", false))
		var ranks: Variant = deep.get("ranks", {})
		if ranks is Dictionary:
			for id in ranks:
				p.deep_ranks[StringName(id)] = clampi(int(ranks[id]), 0, Tuning.DEEP_PRICES.size())
		var slots: Variant = deep.get("slots", {})
		if slots is Dictionary:
			for id in slots:
				p.deep_slots[StringName(id)] = int(slots[id])
		p.deep_moss = maxi(int(deep.get("moss", Tuning.DEEP_MOSS.start if p.deep_open else 0)), 0)   # step 413: older saves get the starting handful
		p.deep_seed = maxi(int(deep.get("seed", 0)), 0)
		p.deep_dry = maxi(int(deep.get("dry", 0)), 0)   # step 676: older saves have none
		var record = deep.get("record", {})      # step 446
		if record is Dictionary and int(record.get("depth", 0)) > DeepChart.LAST:
			p.deep_record = {"depth": int(record.depth), "day": str(record.get("day", "")), "form": str(record.get("form", "")),
				"weapon": str(record.get("weapon", "")), "level": int(record.get("level", 1))}
		var held: Variant = deep.get("held", [])
		if held is Array and p.deep_seed != 0:
			for id in held:
				if DeepChart.knows(p.deep_seed, int(id)) and not int(id) in p.deep_held:
					p.deep_held.append(int(id))
	p.wagermarks = maxi(int(d.get("wagermarks", 0)), 0)   # step 397: older saves have none
	var best = d.get("wager_best", [])
	for i in mini(best.size() if best is Array else 0, p.wager_best.size()):
		p.wager_best[i] = maxi(int(best[i]), 0)
	var left = d.get("wager_pending", {})
	if left is Dictionary and int(left.get("pot", 0)) > 0:
		p.wager_pending = {"pot": int(left.pot), "wave": int(left.get("wave", 0)), "mode": int(left.get("mode", 0)),
			"prize": _gear_from(left.prize) if left.get("prize") is Dictionary else null, "relic": StringName(str(left.get("relic", "")))}
	var named = d.get("wager_pledge", {})   # step 736: older saves have neither; what no longer exists is passed over (WagerSpoils)
	if named is Dictionary:
		p.wager_pledge = {"prize": str(named.get("prize", "")), "relic": str(named.get("relic", ""))}
	for rid in d.get("wager_seen", []):
		p.wager_seen[StringName(str(rid))] = true
	p.curio_visit = maxi(int(d.get("curio_visit", 0)), 0)
	for i in d.get("curio_sold", []):
		if not p.curio_sold.has(int(i)):
			p.curio_sold.append(int(i))
	for gid in d.get("goals_claimed", []):
		p.goals_claimed[StringName(gid)] = true
	if not d.has("steps_aware"):   # a save from before the First steps (step 454)
		Goals.settle_first_steps(p)
	if d.has("ordeals"):
		for id in d.ordeals:
			if not Ordeals.find(StringName(id)).is_empty():
				p.ordeals[StringName(id)] = clampi(int(d.ordeals[id]), 1, 2)
		p.old_feat_points = clampi(int(d.get("old_feat_points", 0)), 0, Ordeals.OLD_FEATS.size())
		p.keystones_kept = bool(d.get("keystones_kept", false))
	else:   # from before step 571: worked out once the counters and the trees are read
		Ordeals.settle(p, _had_keystone(d))
	QuestLog.settle(p, int(d.get("quests_aware", 0)))   # a save from before a chapter was written (steps 458, 476)
	p.goal_pinned = StringName(d.get("goal_pinned", ""))   # step 383: older saves pin nothing
	p.coat = StringName(d.get("coat", Coats.PLAIN))   # step 468
	p.trophy = StringName(d.get("trophy", Trophies.FIRST))   # step 470
	for sid in d.get("schematics", []):   # step 223: older saves have none; an unknown id is dropped
		if Schematics.DATA.has(StringName(sid)):
			p.schematics[StringName(sid)] = true
	p.proving_best = maxf(float(d.get("proving_best", 0.0)), 0.0)   # step 227: older saves have none
	# Step 295 (R3-22): laser run bests and first Golds; older saves have none.
	p.laser_run_best = {}
	var lrb = d.get("laser_run_best", {})
	if lrb is Dictionary:
		for k in lrb:
			p.laser_run_best[String(k)] = maxf(float(lrb[k]), 0.0)
	p.laser_run_gold = []
	var lrg = d.get("laser_run_gold", [])
	if lrg is Array:
		for k in lrg:
			p.laser_run_gold.append(String(k))
	for k in d.get("studied", {}):   # step 227: older saves have none; an unknown kind is dropped
		if LabStudy.all_lines().has(String(k)):
			p.studied[String(k)] = true
	for rid in d.get("relics_found", []):   # step 206: older saves have none
		p.relics_found[StringName(rid)] = true
	var pity: Dictionary = d.get("unique_pity", {})
	for k in pity:
		p.unique_pity[StringName(k)] = maxi(int(pity[k]), 0)
	for k in d.get("met_kinds", []):
		p.met_kinds[String(k)] = true
	for h in d.get("met_hazards", []):
		p.met_hazards[int(h)] = true
	for k in d.get("puzzles_solved", []):
		p.puzzles_solved[String(k)] = true
	var inv := p.inventory
	for gd in d.get("gear", []):
		var g := _gear_from(gd)
		if g:
			inv.gear.append(g)
	var chip_defs: Dictionary = d.get("chip_defs", {})
	for id in d.get("chips", {}):
		var cd: Dictionary = chip_defs.get(id, {})
		if not cd.is_empty():
			inv.add_chip(_chip_from(cd), int(d.chips[id]))
	DeepShop.sync(p)
	for id in d.get("disks", {}):
		inv.add_disk(SliceContent.disk(StringName(id)), int(d.disks[id]))
	inv.materials = _int_values(d.get("materials", {}))
	# Step 706: components, boss cores, graded Sapstones and a Prime's carried fodder points become today's materials.
	Materials.convert_old(p, d.get("gear", []).reduce(func(a, gd): return a + maxf(float(gd.get("prime_points", 0.0)), 0.0), 0.0))
	var qs: Array = d.get("quick_slots", [])
	for i in mini(qs.size(), Tuning.QUICK_SLOTS):
		inv.quick_slots[i] = StringName(qs[i])
	p.gate_return = GateReturn.sanitize(d.get("gate_return", {}))   # an older save has none
	var eqd: Dictionary = d.get("equipped", {})
	for slot in ["weapon", "core", "board"]:
		var i := int(eqd.get(slot, -1))
		if i >= 0 and i < inv.gear.size():
			p.equipment.equip(inv.gear[i], p)
	# Favourite weapons (C2). A save without the key is an old one: WeaponFavourites.seed puts the
	# weapon in hand in slot 1.
	if d.has("fav_weapons"):
		p.fav_seeded = true
		var fav: Array = d.fav_weapons
		for s in mini(fav.size(), WeaponFavourites.SLOTS):
			var gi := int(fav[s])
			if gi >= 0 and gi < inv.gear.size() and inv.gear[gi].is_weapon() and not p.fav_weapons.has(inv.gear[gi]):
				p.fav_weapons[s] = inv.gear[gi]
	var saved: Variant = d.get("loadouts", [])   # step 382; older saves have none
	if saved is Array:
		for s in mini(saved.size(), Loadouts.SLOTS):
			p.loadouts[s] = _loadout_from(saved[s], inv)
	p.tools_owned = []
	p.tool_selected = &""
	for tid in d.get("tools_owned", []):
		p.grant_tool(StringName(str(tid)))   # unknown ids drop; absent in saves before step 299
	var sel := StringName(str(d.get("tool_selected", "")))
	if sel in p.tools_owned:
		p.tool_selected = sel
	p.spell_picks = [&"", &""]
	var picks: Array = d.get("spell_picks", [])
	for i in mini(picks.size(), 2):
		p.spell_picks[i] = StringName(str(picks[i]))   # judged against the spells on offer when the slots are built
	# Relics (step 153, B5): slot 1 is the worn weapon's relic (an old save's single relic lands here, and the
	# weapon adopts it); a Cast relic from an old save moves to slot 2; the field is absent in old saves.
	for r in SliceContent.relics():
		if String(r.id) == eqd.get("relic", ""):
			if r.slot == 2:
				p.equipment.relic2 = r
			else:
				p.equipment.relic = r
		if String(r.id) == eqd.get("relic2", "") and r.slot == 2:
			p.equipment.relic2 = r
	return p


# --- Loadouts -----------------------------------------------------------------------------

## Gear is stored as bag indexes, like the favourites; -1 = empty, or gone (the name says which).
## Whether a save's form trees hold a keystone (step 571), in today's layout or one refunded on load.
static func _had_keystone(d: Dictionary) -> bool:
	for form in d.get("passive_trees", {}):
		if ElementTree.is_element_form(StringName(form)):
			continue
		var t := PassiveTrees.for_form(StringName(form))
		for id in d.passive_trees[form]:
			if String(id).begins_with("key") or t != null and t.nodes.has(StringName(id)) and t.nodes[StringName(id)].kind == PassiveTree.KEY:
				return true
	return false


static func _loadout_to(l: Variant, inv: Inventory) -> Variant:
	if l == null:
		return null
	var gear: Array = l.gear
	return {
		"gear": gear.map(func(g): return -1 if g == null else inv.gear.find(g)),
		"names": range(3).map(func(s): return gear[s].full_name() if gear[s] != null and inv.gear.has(gear[s]) else String(l.names[s])),
		"relic": String(l.relic),
		"relic2": String(l.relic2),
		"spells": l.spells.map(func(id): return String(id)),
	}


static func _loadout_from(v: Variant, inv: Inventory) -> Variant:
	if not v is Dictionary:
		return null
	var at: Array = v.get("gear", [])
	var names: Array = v.get("names", [])
	var gear: Array = [null, null, null]
	for s in 3:
		var i := int(at[s]) if s < at.size() else -1
		if i < 0 or i >= inv.gear.size():
			continue
		var g: GearItem = inv.gear[i]
		var fits := g.is_weapon() if s == 0 else (not g.is_weapon() and g.armor.slot == (ArmorDef.Slot.CORE if s == 1 else ArmorDef.Slot.BOARD))
		if fits:
			gear[s] = g
	return {
		"gear": gear,
		"names": range(3).map(func(s): return str(names[s]) if s < names.size() else ""),
		"relic": StringName(str(v.get("relic", ""))),
		"relic2": StringName(str(v.get("relic2", ""))),
		"spells": Array(v.get("spells", [])).map(func(id): return StringName(str(id))),
	}


# --- Pieces ------------------------------------------------------------------------------

## Step 736: a pot left at a break, its prize written as any gear is.
static func _wager_to(left: Dictionary) -> Dictionary:
	if left.is_empty():
		return {}
	var g: GearItem = left.get("prize")
	return {"pot": int(left.get("pot", 0)), "wave": int(left.get("wave", 0)), "mode": int(left.get("mode", 0)),
		"prize": _gear_to(g) if g != null else null, "relic": str(left.get("relic", ""))}


static func _gear_to(g: GearItem) -> Dictionary:
	var chips: Array = []
	for c in g.chips:
		chips.append({} if c == null else _chip_to(c))
	return {
		"kind": "weapon" if g.is_weapon() else "armor",
		"family": g.weapon.family if g.is_weapon() else g.armor.family,
		"grade": g.weapon.grade if g.is_weapon() else g.armor.grade,
		"rarity": g.rarity,
		"stat_roll": g.stat_roll,
		"prime": g.prime,
		"prime_level": g.prime_level,
		"prime_choice": g.prime_choice.duplicate(),   # step 160 (B9)
		"chip_slots": g.chip_slots,
		"socket_mods": g.socket_mods.map(func(m): return String(m)),   # step 515
		"relic": String(g.relic_id),   # step 153 (B5): the slot-1 relic this weapon remembers
		"chips": chips,
		"affixes": g.affixes,
		"rerolls": g.rerolls,   # step 165 (B10)
		"masterwork": g.masterwork,   # step 205
		"warped": g.warped,   # step 169 (B11)
		"implicit": String(g.implicit), "unique": String(g.unique),   # step 405
		"aetherforged": g.aetherforged, "pure": g.pure,   # steps 410, 418
		"bought": g.bought,
		"locked": g.locked,
		"new": g.is_new,   # step 377
		"perk": String(g.perk),
		"wperk": String(g.perk) if g.is_weapon() else "",
		"mastery": g.mastery.map(func(m): return String(m)),
		"spell": String(g.spell),
	}


## Step 129: an armor piece's perk. An unknown id loads as none; a dropped piece from a save made
## before perks (no "perk" key) rolls one once, and the next save keeps it.
static func _perk_from(d: Dictionary, g: GearItem) -> StringName:
	if d.has("perk"):
		var id := StringName(str(d.perk))
		return id if ArmorPerks.valid(g.armor.family, id) or GlassPerks.valid(false, id) or DeepGear.valid(false, g.armor.family, id) else &""
	if g.bought:
		return &""
	var rng := RandomNumberGenerator.new()
	Sim.reseed(rng)
	return ArmorPerks.roll(rng, g.armor.family)


## Step 154: a weapon's rolled perk ("wperk"; an unknown id loads as none; a dropped weapon from a save
## made before weapon perks rolls one once) and its picked mastery slots (unknown ids load as no pick).
static func _weapon_perk_from(d: Dictionary, g: GearItem) -> StringName:
	if d.has("wperk"):
		var id := StringName(str(d.wperk))
		return id if WeaponPerks.valid_rolled(g.weapon.family, id) or GlassPerks.valid(true, id) or DeepGear.valid(true, g.weapon.family, id) else &""
	if g.bought:
		return &""
	var rng := RandomNumberGenerator.new()
	Sim.reseed(rng)
	return WeaponPerks.roll(rng, g.weapon.family)


static func _mastery_from(d: Dictionary, g: GearItem) -> Array:
	var out: Array = []
	for m in d.get("mastery", []):
		var id := StringName(str(m))
		out.append(id if WeaponPerks.valid_mastery(g.weapon.family, id) and not out.has(id) else &"")
		if out.size() >= 2:
			break
	if out.is_empty():
		out.append(&"")
	return out


static func _gear_from(d: Dictionary) -> GearItem:
	var grade := int(d.get("grade", 0)) as Enums.Grade
	var rarity := int(d.get("rarity", 0)) as Enums.Rarity
	var slots := int(d.get("chip_slots", 0))
	var roll := float(d.get("stat_roll", 1.0))
	var g: GearItem
	if d.get("kind", "weapon") == "weapon":
		if not SliceContent.FAMILIES.has(d.family):
			return null
		g = GearItem.of_weapon(SliceContent.weapon(d.family, grade), rarity, slots, roll)
	else:
		if not SliceContent.ARMOR_FAMILIES.has(d.family):
			return null
		g = GearItem.of_armor(SliceContent.armor(d.family, grade), rarity, slots, roll)
	g.prime = bool(d.get("prime", false)) and g.is_weapon()
	g.prime_level = int(d.get("prime_level", 0))
	g.prime_choice = _prime_choice_from(d.get("prime_choice", null))
	g.bought = bool(d.get("bought", false))
	g.relic_id = StringName(d.get("relic", "")) if g.is_weapon() else &""
	g.locked = bool(d.get("locked", false))
	g.is_new = bool(d.get("new", false))   # step 377: older saves have none
	g.rerolls = maxi(int(d.get("rerolls", 0)), 0)   # step 165 (B10): older saves have none
	g.masterwork = clampi(int(d.get("masterwork", 0)), 0, Tuning.MASTERWORK_MAX)   # step 205: older saves have none
	g.warped = bool(d.get("warped", false))   # step 169 (B11): older saves have none
	g.aetherforged = bool(d.get("aetherforged", false)) and rarity == Enums.Rarity.MYTHIC   # step 410: older saves have none
	g.pure = bool(d.get("pure", false)) and rarity == Enums.Rarity.MYTHIC   # step 418
	# Step 405: an unknown or wrong-slot id loads as none. A Mythic from before uniques rolls its one now, once.
	var imp := StringName(str(d.get("implicit", "")))
	g.implicit = imp if Implicits.valid(g, imp) else &""
	g.set_chip_slots(slots)   # the Overfull has room for a sixth
	var mods: Array = d.get("socket_mods", [])   # step 515: older saves have none, unknown ids load as plain
	for i in mini(mods.size(), g.chip_slots):
		var mod := StringName(str(mods[i]))
		g.socket_mods[i] = mod if SocketMods.has(mod) else &""
	var uni := StringName(str(d.get("unique", "")))
	g.unique = uni if Implicits.valid(g, uni, true) else &""
	if rarity == Enums.Rarity.MYTHIC and not d.has("unique"):
		var urng := RandomNumberGenerator.new()
		Sim.reseed(urng)
		g.unique = Implicits.roll_unique(urng, g)
	if not g.is_weapon():
		g.perk = _perk_from(d, g)
		var sid := StringName(str(d.get("spell", "")))
		g.spell = sid if SpellGrants.valid_for(g.armor.family, sid) else &""   # unknown ids load as none
	else:
		g.perk = _weapon_perk_from(d, g)
		g.mastery = _mastery_from(d, g)
	var chips: Array = d.get("chips", [])
	for i in mini(chips.size(), g.chip_slots):
		var c: Dictionary = chips[i]
		if not c.is_empty():
			g.chips[i] = _chip_from(c)
	for a in d.get("affixes", []):
		g.affixes.append(_affix_from(a, g.grade()))
	return g


## Step 152 (Builds B3, GDD 22): a flat "stat" affix from an older save becomes the nearest share ("pct"),
## keeping its roll quality (how far it sat from the grade's base number, clamped to the roll range). The kind
## itself says which is which, so loading twice never converts twice. Resistance and crit affixes are unchanged.
## Step 160 (B9): a Prime's chosen effects. Missing or malformed (every save before this step) = nothing
## chosen, which plays as the effect the weapon always had.
static func _prime_choice_from(v) -> Array:
	var out := [-1, -1, -1]
	if v is Array:
		for i in mini(v.size(), 3):
			out[i] = clampi(int(v[i]), -1, 1)
	return out


static func _affix_from(a: Dictionary, grade: int) -> Dictionary:
	var kind := str(a.kind)
	var key := int(a.key)
	var value := float(a.value)
	if kind == "stat":
		var flat: float = Tuning.AFFIX_STAT_BASE.hp if key <= Enums.Stat.MP else Tuning.AFFIX_STAT_BASE.stat
		var factor := clampf(value / (flat * Tuning.ARMOR_GRADE_MULT[grade]), 0.8, 1.2)
		var pct_base: float = Tuning.AFFIX_PCT_BASE.hp if key <= Enums.Stat.MP else Tuning.AFFIX_PCT_BASE.stat
		return {"kind": "pct", "key": key, "value": snappedf(pct_base * Tuning.AFFIX_PCT_GRADE_MULT[grade] * factor, 0.001)}
	return {"kind": kind, "key": key, "value": value}


static func _chip_defs_to(inv: Inventory) -> Dictionary:
	var out := {}
	for id in inv.chip_defs:
		if inv.chip_counts.get(id, 0) <= 0:
			continue
		var c: ChipDef = inv.chip_defs[id]
		out[String(id)] = _chip_to(c)
	return out


static func _chip_to(c: ChipDef) -> Dictionary:
	var d := {"family": c.family, "grade": c.grade, "element": c.element}
	if c.graft != &"":
		d["graft"] = String(c.graft)
		d["graft_grade"] = c.graft_grade
	if c.trig != &"":
		d["trig"] = String(c.trig)
	if c.glass:
		d["glass"] = true   # step 169 (B11)
	if c.level > 0:
		d["level"] = c.level   # step 436
	return d


static func _chip_from(d: Dictionary) -> ChipDef:
	var g := int(d.grade)   # a grade this version doesn't know loads as Gamma (step 433)
	var c := ChipDef.make(int(d.family), g if g < Tuning.CHIP_GRADES else int(Enums.Grade.GAMMA), int(d.element), StringName(str(d.get("trig", ""))))
	c.glass = bool(d.get("glass", false)) and ChipDef.glass_family(c.family)   # step 169 (B11)
	if c.grade == Enums.Grade.DELTA:
		c.level = clampi(int(d.get("level", 0)), 0, Tuning.CHIP_LEVEL_TOP)   # step 436
	if d.has("graft") and Sapstones.GRAFTS.has(StringName(d.graft)):
		c.graft = StringName(d.graft)
		c.graft_grade = clampi(int(d.get("graft_grade", 0)), 0, 2)
	return c


static func _keys(d: Dictionary) -> Array:
	return d.keys().map(func(k): return String(k))


## Step 436: a table keyed by a number, as JSON wants it.
static func _tier_keys(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[str(k)] = d[k]
	return out


static func _string_keys(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[String(k)] = d[k]
	return out


static func _positive(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		if d[k] > 0:
			out[String(k)] = d[k]
	return out


static func _int_values(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[StringName(k)] = int(d[k])
	return out
