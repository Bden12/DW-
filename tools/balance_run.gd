extends "res://tests/smoke_arena.gd"
## Balance readout (GDD 09 Balance pass, GDD 10): the whole smoke run (same bot, same checks), then
## a full Hard run of the Spire with the bot's best gear, printing one "BALANCE " JSON line that
## tools/balance_report.py turns into medians over several runs:
##   - time to kill per kind and rank (first hit to death), per area;
##   - damage taken per room as a share of the real max HP, all and untelegraphed;
##   - would-be knock-outs and HP disks used, for two players: the bot as it plays (never dodges)
##     and one who steps out of three-quarters of the telegraphs (GDD 09 target);
##   - player level entering each area, enemy levels met there;
##   - loot by rarity, grade and kind per area, plus gold, shards and XP gained.
##   tools/sh/render.sh is not needed: $GODOT --headless --path . --script res://tools/balance_run.gd -- --full
##   (without --full the smoke part stops in the Spire). `-- --spire` skips camp and field: it starts at the
##   gate as the last full run did (SmokeArena.SPIRE_ENTRY), plays the Normal Spire, then Hard.

const HARD_MAX_FRAMES := 70000
## The disks a player carries into a run: the 3 you start with plus the one bought in camp.
const RUN_DISKS := 4
## A player drinks a disk below this share of max HP.
const DISK_AT := 0.35
## The skilled player (GDD 09 Balance model): steps out of 3/4 of the telegraphs, and of the
## blows and shots it could guard, parries a quarter, guards half and eats a quarter.
## A single blow of this share of max HP or more is printed with what caused it.
const BIG_BLOW := 0.35
const DODGE_TAKEN := 0.25
const PARRIED := 0.25
const GUARDED := 0.5
## Floor traps sit still and keep a rhythm, so the skilled player steps out of 85% of them.
const TRAP_TAKEN := 0.15

var _seen := {}            # enemy instance id -> record
var _kills: Array = []     # finished records
var _hits: Dictionary = {} # area -> {all, plain, hp}
var _area_level := {}      # area -> player level on first entry
var _area_tech := {}       # area -> {weapon type name: tech} on first entry (GDD 04 tech pace)
var _enemy_levels := {}    # area -> [min, max]
var _loot: Array = []      # {area, type, rarity, grade, sell (gear)}
var _pickups_seen := {}
var _sims := {}            # name -> {pool, disks, kos: [], disks_used}
var _econ := {}            # area -> {gold, shards, xp}
var _last_econ := {}
var _last_level := 1
var _hard_done := false
var _hard_frames := 0
var _hard_dungeon: DrownedSpire
var _hard_record := {}
var _hard_time := {}
var _clock := 0.0
var _checkpoint: StringName = &""
var _normal_end := {}


func holds_bosses() -> bool:
	return false


func _process(delta: float) -> bool:
	var player: PlayerController = arena.player
	_clock += delta
	if frames == 1:
		player.damaged.connect(_on_hit_taken)
		_reset_sims()
	if phase == "hard_run":
		_hard_frames += 1
		frames -= 1   # the smoke run's cap doesn't count the extra run (frames or game time)
		_game_time -= delta
		if _hard_frames > HARD_MAX_FRAMES:
			print("BALANCE hard run timed out at waypoint %d" % _wp)
			_hard_done = true
			next_phase("done")
	var out: bool = super(delta)
	if out:
		return true
	_track(player)
	if phase == "hard_run":
		_hard_run(player)
	return false


func next_phase(p: String) -> void:
	if p == "done" and spire_only and _normal_end.is_empty():
		# --spire: the Normal Spire is over; set Hard up (its own phase), then the Hard run.
		# --normal-only: report here instead (a run for the Normal rooms and boss alone, half the time).
		_normal_end = {"level": arena.progress.level, "xp": arena.progress.xp, "tech": _tech_now()}
		if OS.get_cmdline_user_args().has("--normal-only"):
			_hard_done = true
		else:
			p = "hard"
	elif p == "done" and not _hard_done:
		_hard_done = true
		p = "hard_run"
	if p == "dungeon" or p == "hard_run":
		_reset_sims()   # a fresh run: full HP, a full set of disks
	if p == "disks":
		# The Normal clear is over: remember the level it left the player at.
		_normal_end = {"level": arena.progress.level, "xp": arena.progress.xp, "tech": _tech_now()}
	super(p)
	if p == "hard" and not _normal_end.is_empty():
		# The checks in between (Super Elite, summons, volatile...) hand out XP a player wouldn't
		# get: start Hard at the level the Normal clear left you, with your best gear on.
		var player: PlayerController = arena.player
		arena.progress.level = _normal_end.level
		arena.progress.xp = _normal_end.xp
		_last_level = _normal_end.level
		_equip_best(player)
		_apply_build(player)
		player.recompute_stats(true)
		print("BALANCE Hard starts at Lv %d, %s" % [arena.progress.level, player.weapon_item.full_name()])


func _report() -> void:
	var out := {
		"build": String(BuildPresets.active), "stage": _flag_value("--stage"),
		"kills": _kills, "hits": _hits, "area_level": _area_level, "enemy_levels": _enemy_levels,
		"loot": _loot, "loot_sources": arena.loot.tally, "econ": _econ, "sims": _sims, "boss_time": boss_time, "hard_boss_time": _hard_time,
		"normal_run": run_record.get("time", -1.0), "hard_run": _hard_record.get("time", -1.0),
		"level_end": arena.progress.level, "normal_end_level": _normal_end.get("level", -1),
		"reactions": Reactions.tally, "area_tech": _area_tech, "normal_end_tech": _normal_end.get("tech", {}), "tech_end": _tech_now(),
	}
	print("BALANCE " + JSON.stringify(out))
	super()


## Tech per weapon type that has any (rounded), keyed by the type's name.
func _tech_now() -> Dictionary:
	var out := {}
	for t in Enums.WeaponType.values():
		var v: float = arena.progress.tech.get_tech(t)
		if v > 0.0:
			out[Enums.WeaponType.keys()[t]] = snappedf(v, 0.1)
	return out


# --- What area are we in? --------------------------------------------------------------------------

func _area() -> String:
	match phase:
		"field":
			for t in arena.field.triggers + arena.field.event_triggers:
				if t.is_sealed():
					return "field:ambush"
			return "field"
		"dungeon":
			return "N:" + _room_in(_first_dungeon)
		"hard":
			return "H:hidden"
		"hard_run":
			return "H:" + _room_in(_hard_dungeon)
	return ""


func _room_in(d) -> String:
	if not is_instance_valid(d) or d.is_queued_for_deletion():
		return "open"
	for r in d.rooms + d.secret_rooms:
		if r.is_sealed():
			return String(r.room_id)
	return "open"


# --- Per-frame tracking ----------------------------------------------------------------------------

func _track(player: PlayerController) -> void:
	var area := _area()
	Reactions.tally_area = area   # reactions and statuses landed on enemies, per area
	if area == "":
		return
	if not _area_level.has(area):
		_area_level[area] = arena.progress.level
		_area_tech[area] = _tech_now()
	if arena.progress.level > _last_level:
		# A level up refills HP in the game, so it refills the simulated players too.
		_last_level = arena.progress.level
		for s in _sims.values():
			s.pool = 1.0
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		var id: int = e.get_instance_id()
		if _seen.has(id):
			continue
		var rec := {"kind": e.kind, "v": e.get("variant"), "lv": e.level, "area": area, "hp": e.max_hp,
			"first": -1.0, "t": -1.0, "hits": 0, "top": 0.0}
		_seen[id] = rec
		var lv: Array = _enemy_levels.get(area, [999, 0])
		_enemy_levels[area] = [mini(lv[0], e.level), maxi(lv[1], e.level)]
		e.damaged.connect(func(_w, r):
			var dmg := float(r.get("damage", 0))
			if dmg > 0.0:
				rec.hits += 1   # hits to kill: every blow that did damage (step 45 C)
				rec.top = maxf(rec.top, dmg / maxf(rec.hp, 1.0))   # the biggest single blow, share of max HP
			if rec.first < 0.0 and dmg > 0.0:
				rec.first = _now())
		if e is SpireLeviathan:
			e.aimed_miss.connect(func(pl, r): if pl == arena.player: _on_hit_taken(pl, r, false))
		e.died.connect(func(_w):
			if rec.first >= 0.0 and rec.t < 0.0:
				rec.t = snappedf(_now() - rec.first, 0.01)
				_kills.append(rec))
	for n in arena.get_children():
		if n is Pickup and n.kind == Pickup.Kind.ITEM and not _pickups_seen.has(n.get_instance_id()):
			_pickups_seen[n.get_instance_id()] = true
			var l: Dictionary = n.loot
			var item = l.get("item")
			var row := {"area": area, "type": l.get("type", "?")}
			if item is GearItem:
				row.type = "weapon" if item.is_weapon() else "armor"
				row.rarity = int(item.rarity)
				row.grade = int(item.grade())
				row.sell = item.sell_price()   # step 198: what selling every dropped piece would add
			elif item is ChipDef:
				row.grade = int(item.grade)
			_loot.append(row)
	var p: PlayerProgress = arena.progress
	var now := {"gold": p.gold, "shards": p.shards_carried + p.shards_banked, "xp": _total_xp(p.level, p.xp)}
	if not _last_econ.is_empty():
		var key := area.get_slice(":", 0)
		var ec: Dictionary = _econ.get(key, {"gold": 0, "shards": 0, "xp": 0})
		for k in now:
			ec[k] += maxi(0, now[k] - _last_econ[k])
		_econ[key] = ec
	_last_econ = now
	# Shrines restore you: so do they for the simulated players.
	if phase in ["dungeon", "hard_run"]:
		var d = _first_dungeon if phase == "dungeon" else _hard_dungeon   # step 343: a sanctum is no DrownedSpire
		if is_instance_valid(d) and d.get("run") != null and d.run.checkpoint != _checkpoint:
			_checkpoint = d.run.checkpoint
			for s in _sims.values():
				s.pool = 1.0


## Game time (summed frame deltas, as the smoke run's boss fight times are).
func _now() -> float:
	return _clock


func _total_xp(level: int, xp: int) -> int:
	var t := xp
	for l in range(1, level):
		t += Leveling.xp_to_next(l)
	return t


## landed = false: a boss blow aimed at the bot that it walked out of (SpireLeviathan.aimed_miss).
## The bot never dodges on purpose, so it counts for the dodger and the skilled player (who step out
## of their own share of telegraphs), not for the bot's own figures.
func _on_hit_taken(_w, r: Dictionary, landed: bool = true) -> void:
	if r.get("heal", false):
		return
	var area := _area()
	if area == "":
		return
	var real_hp: float = arena.player.stats.hp
	var dmg := float(r.get("damage", 0))
	# Hazards hit for a share of max HP, and the immortal bot's max HP is huge: rescale. So does
	# the poison a spore cloud leaves (its ticks come from max HP too); a real tick, one frame of
	# a hit's damage over time, never comes near a whole real max HP.
	if r.get("hazard", false) or (r.get("dot", false) and dmg > real_hp):
		dmg = dmg / arena.player.max_hp * real_hp
	var h: Dictionary = _hits.get(area, {"all": 0.0, "plain": 0.0, "skilled": 0.0, "hp": real_hp, "n": 0})
	var plain: bool = not r.get("telegraphed", false)
	var skill := _skilled_share(r, plain)
	if not landed:
		h.missed = h.get("missed", 0.0) + dmg / real_hp
		h.dodge = h.get("dodge", 0.0) + dmg / real_hp * (1.0 if plain else DODGE_TAKEN)
		h.skilled = h.get("skilled", 0.0) + dmg / real_hp * skill
		_hits[area] = h
		_sim_hit("dodger", dmg / real_hp * (1.0 if plain else DODGE_TAKEN), area, real_hp)
		_sim_hit("skilled", dmg / real_hp * skill, area, real_hp)
		return
	h.all += dmg / real_hp
	h.n += 1
	h.hp = real_hp
	if plain:
		h.plain += dmg / real_hp
	h.skilled = h.get("skilled", 0.0) + dmg / real_hp * skill
	if r.get("hazard", false):
		h.trap = h.get("trap", 0.0) + dmg / real_hp
	# Step 385: which kind the skilled player's damage comes from, and the biggest single blow.
	var by: String = r.get("by", "trap" if r.get("hazard", false) else ("status" if r.get("dot", false) else "other"))
	if by == "status":
		by = "drain" if r.get("drain", false) else _worst_status()
	var src: Dictionary = h.get("by", {})
	var row: Array = src.get(by, [0.0, 0, 0.0])   # skilled share, hits, biggest blow
	src[by] = [row[0] + dmg / real_hp * skill, row[1] + 1, maxf(row[2], dmg / real_hp)]
	h.by = src
	if dmg / real_hp >= BIG_BLOW and not r.get("hazard", false):   # step 390: what makes one room a run spike
		_print_big(area, by, dmg / real_hp, r)
	_hits[area] = h
	_sim_hit("bot", dmg / real_hp, area, real_hp)
	_sim_hit("dodger", dmg / real_hp * (1.0 if plain else DODGE_TAKEN), area, real_hp)
	_sim_hit("skilled", dmg / real_hp * skill, area, real_hp)


## Step 390: everything that feeds one very big blow: who threw it, its trait and buffs, and what the player had left to stop it.
func _print_big(area: String, by: String, share: float, r: Dictionary) -> void:
	var p: PlayerController = arena.player
	var e := p._last_attacker as Enemy if is_instance_valid(p._last_attacker) else null
	var who := "attacker gone"
	if e:
		who = "%s Lv %d %s traits [%s] STR %d dmg x%.2f" % [e.kind, e.level, Enums.Variant.keys()[e.variant], EliteTraits.describe(e.traits),
			roundi(e.stats.strength), e.dmg_mult]
	print("BIG BLOW %s: %s took %d%% of HP (telegraphed %s, crit %s, blocked %s) | last attacker %s | player DEF %d SPI %d, statuses %s" % [area, by,
		roundi(share * 100.0), r.get("telegraphed", false), r.get("crit", false), r.get("blocked", false), who, roundi(p.stats.defense),
		roundi(p.stats.spirit), p.statuses.active.keys().map(func(k): return Enums.Status.keys()[k])])


## Step 390: which status a tick of damage over time mostly comes from.
func _worst_status() -> String:
	var active: Dictionary = arena.player.statuses.active
	var worst := "status"
	var most := 0.0
	for k in active:
		var sum := 0.0
		for d in active[k].dps:
			sum += d
		if sum > most:
			most = sum
			worst = "status %s" % String(Enums.Status.keys()[k]).to_lower()
	return worst


## The share of a hit the skilled player still takes: traps and telegraphs are mostly stepped out of;
## blows and shots are parried (nothing), guarded (a passive block already cut it, so the guard
## adds nothing then) or eaten; anything else (spells, poison ticks) lands as it is.
func _skilled_share(r: Dictionary, plain: bool) -> float:
	if r.get("hazard", false):
		return TRAP_TAKEN
	if not plain:
		return DODGE_TAKEN
	if not r.get("guardable", false):
		return 1.0
	var guard := 1.0 if r.get("blocked", false) else Tuning.GUARD_DAMAGE_MULT
	return GUARDED * guard + (1.0 - PARRIED - GUARDED)


# --- Simulated players: HP pool, disks, knock-outs -------------------------------------------------

func _reset_sims() -> void:
	for n in ["bot", "dodger", "skilled"]:
		_sims[n] = _sims.get(n, {"runs": []})
		var s: Dictionary = _sims[n]
		if s.has("pool"):
			s.runs.append({"kos": s.kos, "disks": s.disks_used})
		s.pool = 1.0
		s.disks = RUN_DISKS
		s.disks_used = 0
		s.kos = []


func _sim_hit(n: String, share: float, area: String, real_hp: float) -> void:
	var s: Dictionary = _sims[n]
	s.pool -= share
	if s.pool <= 0.0:
		s.kos.append(area)
		s.pool = 1.0   # back at the shrine with full HP
	elif s.pool < DISK_AT and s.disks > 0 and area.contains(":") and area.get_slice(":", 1) != "open":
		s.disks -= 1
		s.disks_used += 1
		s.pool = minf(1.0, s.pool + 450.0 / real_hp)


# --- The Hard run ----------------------------------------------------------------------------------

func _hard_run(player: PlayerController) -> void:
	if phase_frame == 0:
		return   # switched mid-frame: start on the next one
	if phase_frame == 1:
		if OS.get_environment("BALANCE_VERY_HARD") == "1":
			# P1: play the same run on Very Hard, as a player who has cleared Hard (about Lv 30).
			arena.progress.record_clear(DrownedSpire.ID, 900.0, Enums.Mode.HARD)
			arena.progress.level = maxi(arena.progress.level, 30)
			arena.set_mode(Enums.Mode.VERY_HARD)
		_clear_enemies()
		_hard_dungeon = arena.dungeon
		_route = _hard_dungeon.route()
		_wp = 0
		_boss_seen = null
		_portal_note = false
		_nav.clear()
		_equip_best(player)
		_apply_build(player)
		player.recompute_stats(true)
		arena.enter_dungeon(player)   # the gate leads to a place of its own now
		print("BALANCE hard run: Lv %d, %s, HP %d" % [arena.progress.level, player.weapon_item.full_name(), player.stats.hp])
		return
	var d := _hard_dungeon
	if not is_instance_valid(d) or d.is_queued_for_deletion():
		_hard_record = arena.last_result
		next_phase("done")
		return
	for r in d.rooms:
		if r.is_sealed() and r.room_id in [&"sluice", &"boss"]:
			_hard_time[r.room_id] = _hard_time.get(r.room_id, 0.0) + get_process_delta_time_safe()
			# The boss's openings (stranded, toppled): the balance report judges its damage per second
			# of the rest (step 47).
			if r.room_id == &"boss" and is_instance_valid(_boss_seen) and _boss_seen.is_open():
				_hard_time[&"boss_open"] = _hard_time.get(&"boss_open", 0.0) + get_process_delta_time_safe()
	if d.portal and _bag_full(player) and _junk(player) != null:
		player.progress.inventory.gear.erase(_junk(player))
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if e is SpireLeviathan:
			_boss_seen = e
	var nearest := _nearest_enemy(player, 22.0)
	if nearest:
		_fight(player, nearest)
		return
	for t in d.triggers:
		if t.logic.state == AmbushRoomState.State.SEALED and t.alive() > 0:
			for e in arena.get_tree().get_nodes_in_group(t.group_name()):
				if not e.is_dead():
					_fight(player, e)
					return
	var item := _nearest_item(player, 16.0)
	if item:
		var id := item.get_instance_id()
		_item_chase[id] = _item_chase.get(id, 0.0) + _last_delta
		_walk_to(player, item.global_position)
		return
	if d.portal:
		_walk_to(player, d.portal.global_position)
		return
	if _wp >= _route.size():
		return
	var wp: Dictionary = _route[_wp]
	if wp.get("action", "") == "jump":
		_wp = _jump_step(player, _route, _wp)   # smoke_arena's, shared with the jump gallery's JumpBot
		return
	if wp.get("action", "") == "hook":
		if _hook_bot.step(player, wp, _last_delta, _walk_to):
			_wp += 1
		return
	if _flat_dist(player.global_position, wp.at) > 0.8:
		_walk_to(player, wp.at)
		return
	match wp.get("action", ""):
		"chests":
			for c in d.chests:
				if not c.opened and _flat_dist(c.global_position, wp.at) < 12.0:
					player.global_position = c.global_position + Vector3(1.4, 0.1, 0)
					c.interact(player)
					return
		"secret":
			var w: BreakableWall = d.secret_walls[wp.mark]
			if not w.is_broken:
				w.strike()
				return
		"trial":
			if d.trial.state not in [Trial.State.WON, Trial.State.LOST]:
				return
			for c in d.chests:
				if not c.opened and _flat_dist(c.global_position, wp.at) < 12.0:
					player.global_position = c.global_position + Vector3(1.4, 0.1, 0)
					c.interact(player)
					return
		"lever":
			d.floodgate_lever.interact(player)
		"shortcut":
			d.shortcut_lever.interact(player)
		"shrine":
			d.shrine.interact(player)
		"shrine2":
			d.shrine2.interact(player)
		"door":
			if not d.key_door.is_open:
				d.key_door.interact(player)
				if not d.key_door.is_open:
					return
		"boss":
			if not _boss_seen or not _boss_seen.is_dead():
				return
	_wp += 1


## On Hard the bot plays like a player who has looted the Normal run: its best weapon in each
## family it cycles through, and its best armor.
func _cycle_weapons(player: PlayerController) -> void:
	if phase != "hard_run":
		super(player)
		return
	if frames % 900 != 1:
		return
	var fam: String = ["Longblade", "Double-Head Axe", "Handcannon"][_weapon_cycle % 3]
	_weapon_cycle += 1
	var best: GearItem = null
	for g in player.progress.inventory.weapons():
		if g.weapon.family == fam and Equipment.blocker(g, player.progress) == "" and (best == null or g.atk() > best.atk()):
			best = g
	if best:
		player.equip_weapon(best)


func _equip_best(player: PlayerController) -> void:
	var p := player.progress
	var blade: GearItem = null
	for g in p.inventory.weapons():
		if g.weapon.family == "Longblade" and Equipment.blocker(g, p) == "" and (blade == null or g.atk() > blade.atk()):
			blade = g
	if blade:
		player.equip_weapon(blade)
	for slot in [ArmorDef.Slot.CORE, ArmorDef.Slot.BOARD]:
		var best: GearItem = null
		for g in p.inventory.armor(slot):
			if Equipment.blocker(g, p) == "" and (best == null or g.stat_bonus().defense > best.stat_bonus().defense):
				best = g
		if best and not p.equipment.is_equipped(best):
			player.toggle_armor(best)
